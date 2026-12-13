# Monoplace low-poly v0.1 (cassable)

Fichiers :
- `monoplace.glb` : le modèle, à glisser dans le dossier du projet Godot 4.
- `generer_voiture.py` : script Blender qui génère et exporte la voiture. Tout se règle dans `CONFIG` en haut du fichier.
- `rendre_vues.py` : rendus de contrôle (Cycles CPU), dans `rendus/`. Quadrillage au sol : 0,5 m.

Régénérer : `blender -b -P generer_voiture.py -- --out monoplace.glb`
(ou `pip install bpy` puis `python generer_voiture.py --out monoplace.glb`). Testé avec Blender 5.3.

## Conventions
- Mètres, Y vers le haut (glTF/Godot). Avant de la voiture vers **+Z** (Vector3.MODEL_FRONT de Godot), gauche du pilote vers **+X**.
- Origine de la voiture : au sol, au milieu de l'empattement.
- Dimensions : 5,50 m de long, 1,96 m de large, 0,99 m de haut, empattement 3,60 m, voies 1,62 m (AV) et 1,56 m (AR).
- 781 faces (1 662 triangles), facettes plates, aucune texture.

## Pièces (toutes enfants directes de `Car`)
| Nœud | Pivot (origine) | Fixée à |
|---|---|---|
| Monocoque | centre de la coque | (pièce de base) |
| Cockpit, Driver | ouverture du cockpit / siège | Monocoque |
| Nose | jonction nez-coque | Monocoque |
| FrontWing | point d'attache des pylônes sous le nez | Nose |
| RearWing | mât central sur la boîte | Gearbox |
| EngineCover | haut de la boîte | Monocoque |
| RollHoop (arceau + prise d'air) | base de l'arceau | Monocoque |
| Sidepod_L / Sidepod_R | flanc de la coque | Monocoque |
| Mirror_L / Mirror_R | pied du rétroviseur | Monocoque |
| Floor (fond plat + diffuseur) | centre du fond | Monocoque |
| Gearbox | centre de la boîte | Monocoque |
| Suspension_F_L, _F_R, _R_L, _R_R | ancrage intérieur des triangles | Monocoque (AV), Gearbox (AR) |
| Wheel_F_L, _F_R, _R_L, _R_R | axe de la roue (rotation autour de X) | Suspension du même coin |

Chaque pièce porte des métadonnées (extras glTF) : `part`, `attach_to`, `breakable`, `detachable`, `health`, `mass_kg`, et pour les roues `axle`, `side`, `radius`, `width`, `steer`, `driven`. Les versions récentes de Godot 4 les importent en métadonnée `extras` sur le nœud (`node.get_meta("extras")`) ; à vérifier sur ta version, sinon un petit script d'import suffit.

## Matériaux
`Team_Primary` (bleu-vert) et `Team_Secondary` (jaune) portent la livrée : changer leur couleur dans Godot repeint toute l'écurie. Les autres : `Carbon`, `Tyre`, `Rim`, `Suspension`, `Intake`, `Cockpit`, `Helmet`, `Visor`.

## Plus tard : concepts exotiques
Les roues et suspensions sont générées depuis la liste `CONFIG["axles"]`. Une six-roues = ajouter un essieu (ex. `{"id": "F2", "y": -1.2, ...}`) : il produit `Wheel_F2_L`, `Suspension_F2_L`, etc. sans autre changement. Le fond plat est déjà une pièce à part pour l'effet de sol.

> **Remplacé (13/12/2026)** par le configurateur web : voir `../../configurateur/`. Ce script Blender n'est plus maintenu.
