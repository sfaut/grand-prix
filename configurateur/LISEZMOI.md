# Configurateur de monoplace (v0.2)

Application Vue 3 + Vite + TypeScript + Three.js. Elle remplace le script Blender de la v0.1 :
le générateur TypeScript (`src/modele/generateur.ts`) est désormais **la seule source** du modèle.

- En ligne, sans installation : https://claude.ai/artifact/XfZEbqZbQPMcFz83EqYp2y
- En local : `npm install` puis `npm run dev` (ou ouvrir `dist/index.html` après `npm run build`).

## Le fichier de paramètres (JSON)
Une voiture = un JSON (`src/modele/parametres.ts` décrit tous les champs, `modeles/` contient deux exemples).
Un JSON partiel est accepté : les champs absents prennent la valeur par défaut.
- `axles` : liste d'essieux (position, voie, rayon, largeur, directeur, moteur). Ajouter `F2` = six roues.
- `chassis`, `nose`, `frontWing`, `rearWing`, `sidepods`, `engineCover`, `airbox`, `floor`, `options` : formes.
- `palette` : 10 couleurs, une par matériau exporté (`Team_Primary`, `Team_Secondary`, `Team_Accent`, `Carbon`, `Rim`, `Tyre`, `Suspension`, `Helmet`, `Visor`, `Dark`).
- `livery` : 21 zones de livrée, chacune pointe vers une couleur de la palette.
- `breakage` : par type de pièce (28 types) : `breakable`, `detachable`, `health`, `mass_kg`, `aero_loss` (part d'appui perdue), `debris`.

## Outils en ligne de commande
- `npm run glb -- modeles/six-roues.json sortie.glb` : génère le .glb avec Node seul.
- `npm run rendus -- modeles/six-roues.json rendus/` : captures des 5 vues + vue éclatée + .glb, via Chrome sans interface (`npm run build` d'abord ; variable `CHROME` pour le chemin du navigateur).

## Le .glb
- Mètres, Y vers le haut, avant de la voiture vers +Z, gauche du pilote vers +X, origine au sol au milieu de l'empattement.
- Hiérarchie de pièces : chaque pièce est enfant de celle qui la porte, avec son origine sur son point d'attache.
  Exemples : `Monocoque > Nose > FrontWing > FrontWing_Main_L > FrontWing_Flap_L1`,
  `Monocoque > Suspension_F_L > Upright_F_L (pivot de direction) > Wheel_F_L (axe de rotation X)`.
- Chaque nœud porte ses réglages de casse en extras glTF (`part`, `attach_to`, `breakable`, `detachable`, `health`, `mass_kg`, `aero_loss`, `debris`, plus `axle`, `side`, `radius`, `width`, `steer`, `driven` pour les roues).
  Le nœud racine `Car` porte aussi le JSON complet (`params_json`).
- Dans la page publiée, l'export donne un .zip (le .glb et le .json) : la plateforme n'autorise pas le téléchargement direct d'un .glb.
