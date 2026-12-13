"""
Grand Prix : monoplace low-poly générée par code (Blender 5.x).

Usage :
    blender -b -P generer_voiture.py -- --out monoplace.glb
    # ou, avec le module bpy de PyPI :
    python generer_voiture.py --out monoplace.glb

Conventions (voir LISEZMOI.md) :
- Unités : mètres. Blender est Z-haut ; l'export glTF convertit en Y-haut.
- Avant de la voiture vers -Y dans Blender, donc vers +Z en glTF/Godot
  (Godot : Vector3.MODEL_FRONT = +Z). La gauche du pilote est +X.
- Origine de la voiture : au sol, au milieu de l'empattement.
- Chaque pièce est un objet séparé, enfant direct de "Car", avec son origine
  sur son point d'attache (pivot). Les roues ont leur origine sur leur axe.
- Les métadonnées de chaque pièce (propriétés personnalisées Blender)
  partent dans les "extras" glTF.
"""

import math
import os
import sys

import bpy  # à importer avant bmesh (module bpy de PyPI)
import bmesh
from mathutils import Vector

# ---------------------------------------------------------------------------
# Configuration : tout ce qui définit la voiture est ici.
# ---------------------------------------------------------------------------

CONFIG = {
    # Couleurs d'écurie en sRGB (0..1). Deux matériaux séparés, faciles à changer.
    "team": {
        "primary": (0.02, 0.48, 0.50),    # bleu-vert
        "secondary": (0.97, 0.76, 0.10),  # jaune
    },
    # Essieux : la liste pilote roues et suspensions. Pour une six-roues,
    # il suffira d'ajouter un essieu (ex. "F2") : rien d'autre à changer.
    # y = position longitudinale (négatif = avant), track = voie (entraxe des roues).
    "axles": [
        {"id": "F", "y": -1.80, "track": 1.62, "radius": 0.330, "width": 0.30,
         "steer": True, "driven": False},
        {"id": "R", "y": 1.80, "track": 1.56, "radius": 0.345, "width": 0.40,
         "steer": False, "driven": True},
    ],
    "wheel_segments": 14,
    # Masses indicatives (kg) pour la physique de casse, pas pour la dynamique.
    "mass": {
        "Monocoque": 60, "Nose": 8, "FrontWing": 9, "RearWing": 10,
        "Sidepod": 12, "EngineCover": 6, "RollHoop": 4, "Floor": 18,
        "Gearbox": 40, "Mirror": 0.5, "Driver": 5, "Cockpit": 1,
        "Wheel": 12, "Suspension": 4,
    },
}

# ---------------------------------------------------------------------------
# Matériaux
# ---------------------------------------------------------------------------


def srgb_to_linear(c):
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)


MATERIAL_DEFS = {
    # nom : (couleur sRGB, rugosité, métallique)
    "Team_Primary": (None, 0.45, 0.0),
    "Team_Secondary": (None, 0.45, 0.0),
    "Carbon": ((0.10, 0.10, 0.11), 0.6, 0.0),
    "Tyre": ((0.06, 0.06, 0.06), 0.9, 0.0),
    "Rim": ((0.55, 0.56, 0.58), 0.35, 0.6),
    "Suspension": ((0.18, 0.18, 0.20), 0.5, 0.2),
    "Intake": ((0.02, 0.02, 0.02), 0.9, 0.0),
    "Cockpit": ((0.03, 0.03, 0.035), 0.8, 0.0),
    "Helmet": ((0.92, 0.92, 0.90), 0.3, 0.0),
    "Visor": ((0.05, 0.07, 0.10), 0.1, 0.3),
}


def make_materials():
    mats = {}
    for name, (color, rough, metal) in MATERIAL_DEFS.items():
        if name == "Team_Primary":
            color = CONFIG["team"]["primary"]
        elif name == "Team_Secondary":
            color = CONFIG["team"]["secondary"]
        lin = srgb_to_linear(color) + (1.0,)
        m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
        m.use_nodes = True
        bsdf = m.node_tree.nodes.get("Principled BSDF")
        bsdf.inputs["Base Color"].default_value = lin
        bsdf.inputs["Roughness"].default_value = rough
        bsdf.inputs["Metallic"].default_value = metal
        m.diffuse_color = lin
        mats[name] = m
    return mats


# ---------------------------------------------------------------------------
# Construction de maillages (coordonnées monde, origine replacée ensuite)
# ---------------------------------------------------------------------------


class MeshBuilder:
    def __init__(self):
        self.verts = []
        self.faces = []      # (indices, nom_materiau)

    def v(self, p):
        self.verts.append(Vector(p))
        return len(self.verts) - 1

    def face(self, idx, mat):
        self.faces.append((list(idx), mat))

    # Lofte des anneaux de points 3D (même nombre de points par anneau).
    def loft(self, rings, mat, cap_start=None, cap_end=None, closed=True):
        ids = [[self.v(p) for p in ring] for ring in rings]
        n = len(rings[0])
        last = n if closed else n - 1
        for a, b in zip(ids, ids[1:]):
            for j in range(last):
                k = (j + 1) % n
                self.face((a[j], a[k], b[k], b[j]), mat)
        if cap_start:
            self.face(list(reversed(ids[0])), cap_start)
        if cap_end:
            self.face(ids[-1], cap_end)
        return ids

    def box(self, center, size, mat):
        cx, cy, cz = center
        sx, sy, sz = (s / 2 for s in size)
        ring = lambda y: [(cx - sx, y, cz - sz), (cx + sx, y, cz - sz),
                          (cx + sx, y, cz + sz), (cx - sx, y, cz + sz)]
        self.loft([ring(cy - sy), ring(cy + sy)], mat, mat, mat)

    # Poutre de section rectangulaire entre deux points (bras de suspension...).
    def beam(self, p1, p2, w, h, mat):
        p1, p2 = Vector(p1), Vector(p2)
        d = (p2 - p1).normalized()
        up = Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((1, 0, 0))
        side = d.cross(up).normalized()
        up = side.cross(d).normalized()
        offs = [(-w, -h), (w, -h), (w, h), (-w, h)]
        ring = lambda p: [p + side * (a / 2) + up * (b / 2) for a, b in offs]
        self.loft([ring(p1), ring(p2)], mat, mat, mat)

    def to_object(self, name, mats, origin, parent, props):
        origin = Vector(origin)
        mesh = bpy.data.meshes.new(name)
        mat_names = []
        for _, m in self.faces:
            if m not in mat_names:
                mat_names.append(m)
        mesh.from_pydata([p - origin for p in self.verts], [],
                         [f for f, _ in self.faces])
        for m in mat_names:
            mesh.materials.append(mats[m])
        for poly, (_, m) in zip(mesh.polygons, self.faces):
            poly.material_index = mat_names.index(m)
            poly.use_smooth = False  # facettes plates, style années 90
        # Normales vers l'extérieur.
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(mesh)
        bm.free()
        mesh.update()
        obj = bpy.data.objects.new(name, mesh)
        obj.location = origin
        obj.parent = parent
        for k, val in props.items():
            obj[k] = val
        bpy.context.scene.collection.objects.link(obj)
        return obj


# Profils de section ---------------------------------------------------------


def oct_ring(y, hw, zb, zt, x0=0.0):
    """Section octogonale symétrique (coque, nez, capot)."""
    h = zt - zb
    return [
        (x0 - hw * 0.70, y, zb), (x0 + hw * 0.70, y, zb),
        (x0 + hw, y, zb + h * 0.22), (x0 + hw, y, zt - h * 0.30),
        (x0 + hw * 0.60, y, zt), (x0 - hw * 0.60, y, zt),
        (x0 - hw, y, zt - h * 0.30), (x0 - hw, y, zb + h * 0.22),
    ]


def pod_ring(y, xi, xo, zb, zt, s):
    """Section de ponton : bord intérieur droit, angle extérieur chanfreiné."""
    c = min(0.12, (xo - xi) * 0.4, (zt - zb) * 0.4)
    pts = [(xi, zb), (xo - 0.04, zb), (xo, zb + 0.04),
           (xo, zt - c), (xo - c, zt), (xi, zt)]
    return [(s * x, y, z) for x, z in pts]


def foil_ring(x, le, top, te, bot):
    """Profil d'aile (losange) dans le plan Y-Z, à l'abscisse x."""
    return [(x, le[0], le[1]), (x, top[0], top[1]),
            (x, te[0], te[1]), (x, bot[0], bot[1])]


def interp_sections(sections, y):
    for a, b in zip(sections, sections[1:]):
        if a[0] <= y <= b[0]:
            t = (y - a[0]) / (b[0] - a[0])
            return tuple(a[i] + (b[i] - a[i]) * t for i in range(4))
    raise ValueError(y)


# ---------------------------------------------------------------------------
# Pièces
# ---------------------------------------------------------------------------

# (y, demi-largeur, bas, haut) de la monocoque
MONO_SECTIONS = [
    (-1.50, 0.150, 0.14, 0.48),
    (-1.10, 0.200, 0.10, 0.57),
    (-0.65, 0.270, 0.07, 0.64),
    (-0.20, 0.340, 0.06, 0.58),
    (0.30, 0.380, 0.06, 0.60),
    (0.60, 0.370, 0.06, 0.66),
]


def part_props(part, attach_to, mass_key, **extra):
    p = {"part": part, "attach_to": attach_to, "breakable": True,
         "detachable": True, "health": 100.0,
         "mass_kg": float(CONFIG["mass"][mass_key])}
    p.update(extra)
    return p


def build_monocoque(mats, root):
    mb = MeshBuilder()
    rings = [oct_ring(*s) for s in MONO_SECTIONS]
    mb.loft(rings, "Team_Primary", "Carbon", "Carbon")
    props = part_props("monocoque", "", "Monocoque")
    props.update(breakable=False, detachable=False)
    return mb.to_object("Monocoque", mats, (0, -0.4, 0.30), root, props)


def build_cockpit(mats, root):
    """Ouverture du cockpit (fond noir posé sur la coque)."""
    mb = MeshBuilder()
    rings = []
    for y in (-0.55, -0.20, 0.25):
        _, hw, _, zt = interp_sections(MONO_SECTIONS, y)
        w = hw * 0.55
        rings.append([(-w, y, zt - 0.03), (w, y, zt - 0.03),
                      (w, y, zt + 0.006), (-w, y, zt + 0.006)])
    mb.loft(rings, "Cockpit", "Cockpit", "Cockpit")
    props = part_props("cockpit", "Monocoque", "Cockpit")
    props.update(breakable=False, detachable=False)
    return mb.to_object("Cockpit", mats, (0, -0.15, 0.58), root, props)


def build_driver(mats, root):
    """Casque du pilote : sphère low-poly + visière."""
    mb = MeshBuilder()
    c = Vector((0, -0.05, 0.66))
    r = 0.13
    lat, lon = 5, 8
    rings = []
    for i in range(1, lat):
        a = math.pi * i / lat
        rings.append([c + Vector((r * math.sin(a) * math.cos(2 * math.pi * j / lon),
                                  r * math.sin(a) * math.sin(2 * math.pi * j / lon),
                                  r * math.cos(a))) for j in range(lon)])
    ids = mb.loft(rings, "Helmet")
    top, bot = mb.v(c + Vector((0, 0, r))), mb.v(c - Vector((0, 0, r)))
    for j in range(lon):
        k = (j + 1) % lon
        mb.face((top, ids[0][j], ids[0][k]), "Helmet")
        mb.face((bot, ids[-1][k], ids[-1][j]), "Helmet")
    # visière vers l'avant (-Y)
    mb.box((0, c.y - r * 0.92, c.z + 0.01), (0.15, 0.03, 0.05), "Visor")
    props = part_props("driver", "Cockpit", "Driver")
    props.update(breakable=False, detachable=False)
    return mb.to_object("Driver", mats, (0, -0.05, 0.55), root, props)


def build_nose(mats, root):
    mb = MeshBuilder()
    secs = [(-1.50, 0.150, 0.14, 0.48), (-2.00, 0.110, 0.18, 0.40),
            (-2.50, 0.070, 0.20, 0.32), (-2.86, 0.035, 0.22, 0.27)]
    rings = [oct_ring(*s) for s in reversed(secs)]
    mb.loft(rings, "Team_Primary", "Team_Secondary", None)
    # bande de couleur secondaire sur le dessus
    return mb.to_object("Nose", mats, (0, -1.50, 0.31), root,
                        part_props("nose", "Monocoque", "Nose"))


def build_front_wing(mats, root):
    mb = MeshBuilder()
    span = 0.84
    main = lambda x: foil_ring(x, (-2.98, 0.090), (-2.84, 0.118),
                               (-2.62, 0.100), (-2.84, 0.074))
    flap = lambda x: foil_ring(x, (-2.72, 0.130), (-2.62, 0.170),
                               (-2.50, 0.235), (-2.63, 0.142))
    mb.loft([main(-span), main(span)], "Team_Secondary", "Team_Secondary", "Team_Secondary")
    for s in (-1, 1):  # volets séparés de part et d'autre du nez
        mb.loft([flap(s * 0.12), flap(s * span)], "Team_Secondary",
                "Team_Secondary", "Team_Secondary")
        mb.box((s * 0.865, -2.73, 0.17), (0.02, 0.54, 0.26), "Team_Primary")  # dérive
        mb.beam((s * 0.045, -2.66, 0.23), (s * 0.07, -2.78, 0.11), 0.018, 0.06,
                "Carbon")  # pylône
    return mb.to_object("FrontWing", mats, (0, -2.72, 0.21), root,
                        part_props("front_wing", "Nose", "FrontWing"))


def build_rear_wing(mats, root):
    mb = MeshBuilder()
    span = 0.49
    main = lambda x: foil_ring(x, (1.98, 0.780), (2.10, 0.825),
                               (2.26, 0.835), (2.10, 0.770))
    flap = lambda x: foil_ring(x, (2.24, 0.870), (2.32, 0.910),
                               (2.46, 0.975), (2.33, 0.885))
    beam_w = lambda x: foil_ring(x, (2.06, 0.400), (2.15, 0.430),
                                 (2.30, 0.450), (2.16, 0.395))
    for f, mat in ((main, "Team_Secondary"), (flap, "Team_Secondary"),
                   (beam_w, "Carbon")):
        mb.loft([f(-span), f(span)], mat, mat, mat)
    for s in (-1, 1):
        mb.box((s * 0.505, 2.22, 0.66), (0.025, 0.56, 0.68), "Team_Primary")
    mb.box((0, 2.12, 0.60), (0.03, 0.14, 0.40), "Carbon")  # mât central
    return mb.to_object("RearWing", mats, (0, 2.10, 0.40), root,
                        part_props("rear_wing", "Gearbox", "RearWing"))


def build_sidepod(mats, root, side):
    s = 1 if side == "L" else -1
    mb = MeshBuilder()
    rings = [pod_ring(-0.45, 0.30, 0.74, 0.08, 0.46, s),
             pod_ring(-0.25, 0.30, 0.76, 0.07, 0.48, s),
             pod_ring(0.60, 0.33, 0.71, 0.07, 0.45, s),
             pod_ring(1.10, 0.30, 0.53, 0.09, 0.35, s),
             pod_ring(1.50, 0.20, 0.28, 0.12, 0.25, s)]
    mb.loft(rings, "Team_Primary", "Intake", "Carbon")
    name = f"Sidepod_{side}"
    return mb.to_object(name, mats, (s * 0.34, 0.20, 0.27), root,
                        part_props("sidepod", "Monocoque", "Sidepod", side=side))


def build_engine_cover(mats, root):
    mb = MeshBuilder()
    secs = [(0.50, 0.36, 0.12, 0.86), (0.90, 0.30, 0.14, 0.74),
            (1.40, 0.20, 0.16, 0.58), (1.95, 0.11, 0.18, 0.42)]
    mb.loft([oct_ring(*s) for s in secs], "Team_Primary", "Carbon", "Carbon")
    return mb.to_object("EngineCover", mats, (0, 0.55, 0.45), root,
                        part_props("engine_cover", "Monocoque", "EngineCover"))


def build_roll_hoop(mats, root):
    """Arceau de sécurité + prise d'air au-dessus du pilote."""
    mb = MeshBuilder()
    secs = [(0.12, 0.10, 0.60, 0.98), (0.30, 0.14, 0.60, 0.97),
            (0.56, 0.16, 0.60, 0.88)]
    mb.loft([oct_ring(*s) for s in secs], "Team_Secondary", "Intake", "Team_Secondary")
    return mb.to_object("RollHoop", mats, (0, 0.30, 0.62), root,
                        part_props("roll_hoop", "Monocoque", "RollHoop"))


def build_gearbox(mats, root):
    mb = MeshBuilder()
    mb.box((0, 1.92, 0.29), (0.22, 0.56, 0.24), "Carbon")
    props = part_props("gearbox", "Monocoque", "Gearbox")
    props.update(detachable=False)
    return mb.to_object("Gearbox", mats, (0, 1.65, 0.29), root, props)


def build_floor(mats, root):
    """Fond plat + diffuseur (support futur pour l'effet de sol)."""
    mb = MeshBuilder()
    t = 0.02
    sec = [(-0.75, 0.25, 0.030), (-0.45, 0.72, 0.030), (1.30, 0.72, 0.030),
           (1.55, 0.50, 0.030), (1.70, 0.50, 0.040), (2.15, 0.50, 0.170)]
    rings = [[(-hw, y, z), (hw, y, z), (hw, y, z + t), (-hw, y, z + t)]
             for y, hw, z in sec]
    mb.loft(rings, "Carbon", "Carbon", "Carbon")
    return mb.to_object("Floor", mats, (0, 0.40, 0.04), root,
                        part_props("floor", "Monocoque", "Floor"))


def build_mirror(mats, root, side):
    s = 1 if side == "L" else -1
    mb = MeshBuilder()
    base = (s * 0.28, -0.52, 0.60)
    head = (s * 0.44, -0.56, 0.68)
    mb.beam(base, head, 0.015, 0.015, "Carbon")
    mb.box((s * 0.47, -0.56, 0.69), (0.11, 0.03, 0.05), "Team_Primary")
    return mb.to_object(f"Mirror_{side}", mats, base, root,
                        part_props("mirror", "Monocoque", "Mirror", side=side))


def build_wheel(mats, root, axle, side):
    s = 1 if side == "L" else -1
    r, w, n = axle["radius"], axle["width"], CONFIG["wheel_segments"]
    cx = s * axle["track"] / 2
    center = Vector((cx, axle["y"], r))
    mb = MeshBuilder()

    def ring(x, rad):
        return [center + Vector((x, rad * math.cos(2 * math.pi * i / n),
                                 rad * math.sin(2 * math.pi * i / n)))
                for i in range(n)]

    rr = r * 0.60      # rayon de la jante
    inset = 0.035      # retrait de la jante
    hw = w / 2
    # flanc ext. -> bande de roulement -> flanc int. (pneu)
    ids = mb.loft([ring(hw, rr), ring(hw, r), ring(-hw, r), ring(-hw, rr)], "Tyre")
    # cuvettes de jante des deux côtés
    for x, sgn in ((hw, -1), (-hw, 1)):
        rim = mb.loft([ring(x, rr), ring(x + sgn * inset, rr)], "Rim")
        mb.face(rim[-1], "Rim")
    props = {"part": "wheel", "attach_to": f"Suspension_{axle['id']}_{side}",
             "breakable": False, "detachable": True, "health": 100.0,
             "mass_kg": float(CONFIG["mass"]["Wheel"]), "axle": axle["id"],
             "side": side, "radius": r, "width": w,
             "steer": axle["steer"], "driven": axle["driven"]}
    return mb.to_object(f"Wheel_{axle['id']}_{side}", mats, center, root, props)


def build_suspension(mats, root, axle, side):
    """Triangles sup./inf., biellette de poussée et porte-moyeu."""
    s = 1 if side == "L" else -1
    r, y = axle["radius"], axle["y"]
    x_in = s * 0.12
    x_out = s * (axle["track"] / 2 - axle["width"] / 2 + 0.02)
    mb = MeshBuilder()
    t = 0.028
    for z_in, z_out in ((0.22, r - 0.11), (0.40, r + 0.11)):
        out = (x_out, y, z_out)
        mb.beam((x_in, y - 0.22, z_in), out, t, t * 0.6, "Suspension")
        mb.beam((x_in, y + 0.22, z_in), out, t, t * 0.6, "Suspension")
    mb.beam((x_out * 0.97, y + 0.02, r - 0.09), (s * 0.14, y + 0.05, 0.46),
            0.022, 0.022, "Suspension")  # biellette
    mb.box((x_out + s * 0.02, y, r), (0.04, 0.09, 0.26), "Suspension")  # porte-moyeu
    props = {"part": "suspension", "attach_to": "Monocoque" if axle["id"].startswith("F")
             else "Gearbox", "breakable": True, "detachable": True, "health": 100.0,
             "mass_kg": float(CONFIG["mass"]["Suspension"]),
             "axle": axle["id"], "side": side}
    return mb.to_object(f"Suspension_{axle['id']}_{side}", mats, (x_in, y, 0.31),
                        root, props)


# ---------------------------------------------------------------------------
# Assemblage
# ---------------------------------------------------------------------------


def clear_scene():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for coll in (bpy.data.meshes, bpy.data.materials, bpy.data.cameras,
                 bpy.data.lights):
        for item in list(coll):
            coll.remove(item)


def build_car():
    clear_scene()
    mats = make_materials()
    root = bpy.data.objects.new("Car", None)
    bpy.context.scene.collection.objects.link(root)
    axles = CONFIG["axles"]
    ys = [a["y"] for a in axles]
    root["wheelbase_m"] = max(ys) - min(ys)
    root["axles"] = [a["id"] for a in axles]
    root["front"] = "+Z (glTF/Godot)"

    build_monocoque(mats, root)
    build_cockpit(mats, root)
    build_driver(mats, root)
    build_nose(mats, root)
    build_front_wing(mats, root)
    build_rear_wing(mats, root)
    build_engine_cover(mats, root)
    build_roll_hoop(mats, root)
    build_gearbox(mats, root)
    build_floor(mats, root)
    for side in ("L", "R"):
        build_sidepod(mats, root, side)
        build_mirror(mats, root, side)
        for axle in axles:
            build_wheel(mats, root, axle, side)
            build_suspension(mats, root, axle, side)
    return root


def export_glb(path):
    bpy.ops.export_scene.gltf(
        filepath=path, export_format="GLB", export_yup=True,
        export_extras=True, export_apply=False, export_cameras=False,
        export_lights=False, use_selection=False)


def stats():
    tris = 0
    for o in bpy.data.objects:
        if o.type == "MESH":
            tris += sum(len(p.vertices) - 2 for p in o.data.polygons)
    xs, ys, zs = [], [], []
    for o in bpy.data.objects:
        if o.type == "MESH":
            for v in o.data.vertices:
                p = o.matrix_world @ v.co
                xs.append(p.x); ys.append(p.y); zs.append(p.z)
    return {"triangles": tris,
            "largeur": round(max(xs) - min(xs), 3),
            "longueur": round(max(ys) - min(ys), 3),
            "hauteur": round(max(zs) - min(zs), 3)}


def main(argv):
    out = "monoplace.glb"
    if "--out" in argv:
        out = argv[argv.index("--out") + 1]
    build_car()
    export_glb(os.path.abspath(out))
    print("Export :", out, stats())


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    main(args)
