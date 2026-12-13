"""
Rendus de contrôle de la monoplace (Cycles CPU, sans GPU).

Usage :
    blender -b -P rendre_vues.py -- --out rendus/
    python rendre_vues.py --out rendus/

Produit des vues 3/4 avant, 3/4 arrière, côté, dessus, face et une vue éclatée
qui montre chaque pièce séparée. Le quadrillage au sol est au pas de 0,5 m.
"""

import math
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import generer_voiture as gen  # noqa: E402


def setup_scene():
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 48
    sc.cycles.use_denoising = True
    sc.render.resolution_x, sc.render.resolution_y = 1400, 800
    sc.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.get("World") or bpy.data.worlds.new("World")
    sc.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.75, 0.80, 0.86, 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.9
    sun = bpy.data.objects.new("Soleil", bpy.data.lights.new("Soleil", "SUN"))
    sun.data.energy = 3.5
    sun.data.angle = math.radians(8)
    sun.rotation_euler = (math.radians(40), math.radians(-15), math.radians(-35))
    sc.collection.objects.link(sun)

    # Sol + quadrillage 0,5 m (rendu seulement, pas dans le .glb)
    ground_mat = bpy.data.materials.new("Sol")
    ground_mat.use_nodes = True
    ground_mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.55, 0.56, 0.57, 1)
    line_mat = bpy.data.materials.new("Grille")
    line_mat.use_nodes = True
    line_mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.35, 0.36, 0.38, 1)
    mats = {"Sol": ground_mat, "Grille": line_mat}
    mb = gen.MeshBuilder()
    mb.box((0, 0, -0.01), (14, 14, 0.02), "Sol")
    for i in range(-12, 13):
        mb.box((i * 0.5, 0, 0.001), (0.012, 12, 0.002), "Grille")
        mb.box((0, i * 0.5, 0.001), (12, 0.012, 0.002), "Grille")
    mb.to_object("Sol", mats, (0, 0, 0), None, {})


def camera(name, loc, target, ortho=None, lens=50):
    cam = bpy.data.objects.new(name, bpy.data.cameras.new(name))
    cam.location = loc
    d = Vector(target) - Vector(loc)
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    if ortho:
        cam.data.type = "ORTHO"
        cam.data.ortho_scale = ortho
    else:
        cam.data.lens = lens
    cam.data.clip_end = 100
    bpy.context.scene.collection.objects.link(cam)
    return cam


def render(cam, path):
    sc = bpy.context.scene
    sc.camera = cam
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    print("Rendu :", path)


def explode(factor=0.55):
    """Écarte chaque pièce du centre de la voiture, le long de sa position."""
    keep = {"Monocoque", "Cockpit", "Driver"}
    for o in bpy.data.objects:
        if o.parent and o.parent.name == "Car" and o.name not in keep:
            p = o.location.copy()
            d = Vector((p.x * 1.6, p.y * 0.5, max(p.z - 0.25, 0) * 1.5 + 0.15))
            o.location = p + d * factor


def main(argv):
    out = argv[argv.index("--out") + 1] if "--out" in argv else "rendus"
    out = os.path.abspath(out)
    os.makedirs(out, exist_ok=True)
    gen.build_car()
    setup_scene()
    t = (0, 0, 0.35)
    views = [
        ("1_trois_quarts_avant", camera("c1", (-5.2, -6.2, 2.6), t, lens=45)),
        ("2_trois_quarts_arriere", camera("c2", (5.0, 6.4, 2.4), t, lens=45)),
        ("3_cote", camera("c3", (12, 0, 0.5), (0, 0, 0.5), ortho=6.4)),
        ("4_dessus", camera("c4", (0, 0, 12), (0, 0, 0), ortho=6.4)),
        ("5_face", camera("c5", (0, -12, 0.5), (0, 0, 0.5), ortho=3.6)),
    ]
    # Vue de dessus : avant de la voiture vers la gauche de l'image.
    views[3][1].rotation_euler = (0, 0, math.radians(90))
    for name, cam in views:
        render(cam, os.path.join(out, name + ".png"))
    explode()
    render(camera("c6", (-6.0, -7.0, 3.8), (0, 0, 0.4), lens=40),
           os.path.join(out, "6_vue_eclatee.png"))


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    main(args)
