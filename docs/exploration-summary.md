# Bilan de l'exploration « Grand Prix »

Bilan rédigé le 13 décembre 2026, à la fin de la phase d'exploration menée dans un projet Claude Code sur claude.ai/code. Il est conservé en français, tel quel, comme trace de cette phase.

> **Note de réorganisation.** Ce bilan décrit le dépôt tel qu'il était au commit `e035811` (branche `cloud-exploration`, depuis fusionnée et supprimée). Depuis, le dépôt a été réorganisé et traduit en anglais : le configurateur est dans `tools/car-configurator/`, l'archive Blender a été retirée (toujours disponible au commit `52daebc`), et la rubrique 5 du bilan d'origine (copie intégrale des fichiers, parties 2 à 6) a été supprimée, les fichiers étant dans le dépôt. Le bilan complet d'origine reste consultable au commit `e035811`, dossier `bilan/`.

## 1. Objectif

**Grand Prix** (titre de travail) est un jeu vidéo de course de monoplaces original, de type Formule 1, développé par une seule personne.

- **Le jeu.** Une carrière de pilote dans une F1 d'une réalité alternative : le joueur débute dans la plus petite écurie et gagne sa place dans les meilleures en battant des rivaux désignés, course après course. Le ton est sérieux. Les écuries défendent des philosophies techniques très différentes, inspirées de solutions qui ont réellement existé (six roues, turbo, effet de sol à jupes, transmission intégrale, turbine à gaz, boîte à variation continue, V12).
- **Priorité du projet.** Une physique de voiture réaliste et ressentie : transfert de masse, pneus, transmission, aérodynamique, sous-virage et survirage.
- **Deux profondeurs, un seul jeu.** Un mode arcade qui se prend en main en 30 secondes et un mode simulation (pneus, carburant, stands, réglages, dégâts), sur la même physique.
- **Inspirations, dans l'esprit et les mécaniques seulement :** Super Monaco GP (carrière, rivaux, transferts), Formula One Grand Prix de 1991 (simulation, réglages, aides activables), Virtua Racing (3D polygonale lisible, caméras), Horizon Chase Turbo (rétro modernisé, couleurs vives, écran partagé). Aucun nom, circuit, pilote, visuel, son ni musique n'en est repris. La liste reste ouverte.
- **Pour qui (hypothèse).** Joueurs de 25 à 50 ans nostalgiques des courses arcade des années 90, et amateurs de F1 qui veulent de la stratégie sans la complexité d'une simulation officielle.
- **Plateformes.** PC (Windows, Mac, Linux) et navigateur d'abord ; consoles (Switch, PlayStation 5, Xbox) plus tard.
- **Modèle économique (décidé).** Jeu payant à 10 €, mises à jour gratuites, aucune microtransaction. Les ventes doivent venir du bouche-à-oreille, porté par la compétition (classements, contre-la-montre), le multijoueur et la rejouabilité.
- **Équipe.** Un développeur seul, dont la pile habituelle est PHP, Vue, MySQL et DuckDB. Il a installé Godot et Blender sur sa machine.

Le détail complet de la vision figure dans le game design document, reproduit intégralement en partie 2 (fichier `docs/game-design.md`).

---

## 2. Décisions prises

Chaque décision indique son statut : **décidé** (validé par le développeur), **recommandé** (proposé, pas encore validé formellement) ou **hypothèse** (valeur de départ à confirmer en test).

### 2.1 Technologies

| Sujet | Choix | Statut | Raison | Solutions écartées |
| --- | --- | --- | --- | --- |
| Moteur du jeu | **Godot 4** | Recommandé (Godot installé) | Gratuit, licence MIT, aucune redevance ; couvre PC, Mac, Linux et navigateur dès aujourd'hui ; ses outils de portage consoles deviennent gratuits pour les studios agréés courant 2027 ; le moteur de rendu « Compatibilité » convient au low-poly sur navigateur et Switch | **Unity 6** : plan B si une sortie console doit arriver avant 2028 (exports consoles et WebGPU matures ; gratuit sous 200 000 $ de revenus). **Unreal Engine 5** : écarté (pas d'export web officiel, surdimensionné, lourd sur Switch). **Vue + Three.js pour le jeu** : écarté (physique, audio, outils de circuits à tout écrire, consoles inaccessibles) ; gardé pour le site et les outils |
| Langage du jeu | **GDScript** | Recommandé | Proche de Python, vite appris ; seule option qui garde l'export navigateur (le C# n'est pas pris en charge en web par Godot) | C# (pas d'export web) |
| Physique du véhicule | **Modèle maison**, le moteur physique de Godot ne servant qu'aux collisions | Recommandé | Le véhicule intégré de Godot (`VehicleBody3D`) est trop simple pour l'objectif de réalisme | `VehicleBody3D` de Godot |
| Modélisation de la monoplace | **Configurateur web maison** : Vue 3 + Vite + TypeScript + Three.js, voiture décrite en JSON, export `.glb` | Décidé | Source unique et paramétrique du modèle ; réglable sans Blender ; génère aussi bien depuis l'interface que depuis la ligne de commande (Node) ; Claude peut écrire les JSON | **Générateur Python pour Blender** (v0.1) : abandonné le 13/12/2026, archivé dans `archive/generateur-blender/` |
| Build du configurateur | Vite + `vite-plugin-singlefile` (un seul fichier HTML), `vue-tsc` pour le typage, `tsx` pour les outils Node, `playwright-core` + Chrome sans interface pour les rendus | Décidé | Un fichier HTML ouvrable sans serveur et publiable tel quel | — |
| Format d'échange 3D | **glTF binaire (`.glb`)** : mètres, Y vers le haut, avant de la voiture vers +Z, gauche du pilote vers +X, origine au sol au milieu de l'empattement | Décidé | Import natif dans Godot 4 ; +Z correspond à `Vector3.MODEL_FRONT` de Godot | — |
| Backend (plus tard) | **Rust ou Go** (à trancher) | Décidé sur le principe | Demande explicite du développeur | **PHP : exclu**, à ne plus proposer |
| Base principale | **MySQL 8** | Recommandé | Pile connue du développeur | — |
| Analyses | **DuckDB** sur des fichiers Parquet exportés | Recommandé | Suffisant pour la télémétrie d'un jeu indépendant, sans serveur | **ClickHouse** (question posée par le développeur) : gardé en réserve, seulement si la télémétrie devient massive et consultée en direct |
| Site, classements, administration | **Vue 3** | Recommandé | Pile connue | — |
| Serveur de course en ligne | **Godot sans affichage (headless)**, qui réutilise la physique du jeu | Recommandé | Une seule physique pour le client et le serveur | Serveur réécrit en Rust ou Go (possible, mais double la physique) |

### 2.2 Architecture

- **Simulation à pas fixe de 240 Hz** (hypothèse sur la fréquence, principe recommandé), indépendante de l'affichage. Elle sert à la fois la stabilité de la physique et le multijoueur.
- **Multijoueur prévu dès le départ (décidé), même s'il sort après la première version** : entrées des joueurs séparées de l'état de la course ; même en solo, la course tourne sur un serveur local, que l'écran partagé utilise aussi ; voitures IA et humaines pilotées par la même interface ; un format d'état commun aux replays, aux fantômes et au réseau.
- **Services en ligne** (plus tard) : un serveur de course dédié fait autorité sur les collisions et le classement ; une API en Rust ou Go gère comptes, salons, championnats entre amis, classements et fantômes ; MySQL pour les données, DuckDB pour la télémétrie, Vue 3 pour le site. Les temps du contre-la-montre sont envoyés avec leur fantôme pour être rejoués et vérifiés (anti-triche). La latence est mesurée avant, pendant et après chaque course (ping, gigue, pertes) pour placer les serveurs et apparier les joueurs.
- **Modèle 3D de la voiture** : une hiérarchie de pièces cassables. Chaque pièce est l'enfant de celle qui la porte, avec son origine sur son point d'attache (par exemple `Monocoque > Nose > FrontWing > FrontWing_Main_L > FrontWing_Flap_L1` et `Monocoque > Suspension_F_L > Upright_F_L > Wheel_F_L`). Chaque nœud porte ses réglages de casse en extras glTF (`part`, `attach_to`, `breakable`, `detachable`, `health`, `mass_kg`, `aero_loss`, `debris`, et pour les roues `axle`, `side`, `radius`, `width`, `steer`, `driven`). Le nœud racine `Car` porte aussi le JSON complet (`params_json`). 53 pièces, 10 matériaux, 21 zones de livrée, 28 types de pièces cassables.
- **Livrée** : 10 matériaux nommés (`Team_Primary`, `Team_Secondary`, `Team_Accent`, `Carbon`, `Rim`, `Tyre`, `Suspension`, `Helmet`, `Visor`, `Dark`) ; changer leur couleur dans Godot repeint l'écurie entière.
- **Essieux en liste** : une six-roues s'obtient en ajoutant un essieu `F2` au JSON, sans autre changement de code.

### 2.3 Mécaniques de jeu

**Physique (priorité majeure, décidé sur le principe).**

- Une seule physique pour les deux modes : l'arcade ne simplifie pas les lois, elle ajoute des aides (anti-blocage, anti-patinage, stabilité, braquage assisté). Raison : un joueur arcade qui retire ses aides découvre la simulation sans changer de jeu. Écarté : deux physiques séparées.
- Masse et inertie (voiture, pilote, carburant à leur position ; centre de gravité qui bouge quand le réservoir se vide).
- Transfert de masse au freinage, à l'accélération et en virage, avec ressorts, amortisseurs et barres anti-roulis simulés roue par roue.
- Pneus : courbe simplifiée de type **Pacejka** réglée par gomme ; adhérence selon charge, glissement, température, usure, pression, carrossage ; adhérence partagée entre freinage, accélération et virage.
- Transmission : **propulsion** (la plupart des écuries) ou **intégrale** ; courbes de couple, temps de réponse du turbo ou de la turbine, différentiel autobloquant réglable. Écartée : la **traction avant**, irréaliste sur une monoplace de cette puissance.
- Aérodynamique en carré de la vitesse, effet de sol selon la hauteur de caisse et le tangage, aspiration et air perturbé derrière une autre voiture.
- Sous-virage et survirage émergent de la physique, ressentis par le son, les vibrations et la caméra.
- Freins avec température et méplats ; bosses, vibreurs et talonnage ; **adhérence par zone** de circuit ; **pneus sales** après une sortie ; **surrégime** qui use le moteur.
- Jouable d'abord à la manette (Switch oblige), puis clavier et volant à retour de force.

**Course et carrière (décidé, sauf mention).**

- Joueur **pilote seulement** en v1 : le développement de la voiture est automatique. Une gestion d'écurie pourrait venir plus tard.
- Carrière : rivaux désignés (les battre 2 courses sur 3 ouvre leur baquet), réputation de 0 à 100, offres de contrat à mi-saison et en fin de saison, objectifs d'écurie, coéquipier comme premier adversaire.
- **16 circuits**, **14 écuries** avec pays d'origine et clichés nationaux bienveillants assumés, **28 pilotes engagés et 22 au départ** (les 6 plus lents des qualifications ne se qualifient pas).
- Concepts techniques exotiques par écurie : six roues, turbo, effet de sol, intégrale (4x4), turbine, boîte à variation continue (CVT), V12, châssis ultra-léger, etc. Un règlement fictif fixe des limites (masse, débit de carburant, dimensions) et non des solutions.
- **Ravitaillement en course** autorisé, dans l'esprit des années 90.
- **Ingénieur radio qui sert de copilote** : annonce des virages (sens, difficulté de 1 à 6, vitesse conseillée), activé par défaut en arcade.
- **Mode Entraînement** avec rembobinage illimité, télémétrie et comparaison avec un fantôme.
- **Pénalités paramétrables** sur trois niveaux (Aucune, Indulgent, Strict), puis règle par règle.
- Les **12 idées tirées des manuels de Formula One Grand Prix (1991)** sont intégrées au GDD, sans y être étiquetées une à une. Celles qui en viennent vraisemblablement : aides activables une par une, réglages par circuit séparés pour qualifications et course, pneus de qualification limités, stand partagé entre coéquipiers, temps accéléré pendant les essais, choix après un abandon, répartition des performances réglable, multijoueur local à tour de rôle, angle de braquage selon le périphérique.
- Multijoueur : écran partagé (2 joueurs partout, 4 sur PC et consoles de salon), en ligne jusqu'à 12 humains complétés par l'IA, championnat entre amis.

### 2.4 Style visuel

- **3D low-poly moderne (décidé)** : aplats de couleurs franches, éclairage propre, aucune texture photo. Raisons : lisibilité, performances sur Switch et navigateur, coût de production compatible avec un développeur seul. Écartés : réalisme photo (coût), pixel art 2D.
- Voitures de 1 500 à 3 000 triangles (hypothèse), livrées en couleurs unies, numéros lisibles.
- Effets sobres (étincelles, fumée, gerbes d'eau, traces de gomme qui dessinent la trajectoire).
- Filtre « rétro » optionnel, pas par défaut.
- Quatre caméras : cockpit, capot, poursuite proche, poursuite haute.

---

## 3. Questions ouvertes

| Question | Options envisagées | Penchant actuel |
| --- | --- | --- |
| Choix final du moteur | Godot 4 en GDScript ; Unity 6 en C# | Godot, sauf si une sortie console est visée avant 2028 |
| Sortie console avant 2028 ? | Oui (Unity, ou Godot avec un prestataire de portage payant) ; non (Godot et ses outils consoles gratuits à partir de 2027) | Non tranché. L'agrément de chaque fabricant est à demander tôt, quel que soit le moteur |
| Langage du backend | Rust ; Go | Non tranché ; PHP exclu |
| Serveur de course en ligne | Godot sans affichage (même physique) ; serveur Rust ou Go | Godot sans affichage |
| Télémétrie | DuckDB sur Parquet ; ClickHouse | DuckDB tant que le volume le permet |
| Règlement du championnat | À rédiger : un univers cohérent qui mêle simulation et plaisir (ravitaillement, concepts exotiques, évolution des règles entre saisons, interdiction possible d'un concept) | Quelles règles écrire d'abord ? |
| Version navigateur comme démo gratuite | Démo (un circuit, une écurie, contre-la-montre classé) pour lancer le bouche-à-oreille ; ou version complète payante | Non tranché |
| Gestion d'écurie | Jamais ; mise à jour gratuite après la v1 | Pilote seulement en v1 (décidé) |
| Date du multijoueur en ligne | À la sortie ; mise à jour ultérieure | Après la sortie, mais prévu dans le code dès le départ |
| Écran partagé à 4 sur Switch | Oui ; 2 seulement | À valider selon les performances |
| Cross-play avec les consoles | Selon les règles de chaque fabricant | À confirmer |
| Valeurs de la physique | Fréquence de 240 Hz, 0,03 s au tour par kilo de carburant, courbes de pneus | À régler en test |
| Noms des écuries, pilotes et circuits | Les noms du GDD sont des propositions de travail | À vérifier (marques déposées) avant toute sortie |
| Premier prototype | Circuit en 8 avec un pont, voiture pilotable, un tour en IA, vues cockpit et arrière | Pas encore commencé |

---

## 4. Ressources

### 4.1 Déjà en local chez le développeur

- **`assets/monoplace.glb`** : modèle de la monoplace déjà présent dans le projet local. Ce bilan ne peut pas dire de quelle version il s'agit. Pour le savoir, ouvrir le fichier dans Godot ou un visualiseur glTF : la version du configurateur (v0.2) a un nœud racine `Car` qui porte `params_json` dans ses extras, et des pièces imbriquées (`Monocoque > Nose > FrontWing > …`) ; la version Blender (v0.1) a toutes ses pièces en enfants directs de `Car`, sans `params_json`.
- Godot et Blender installés.

### 4.2 Fichiers produits pendant l'exploration

Tous sont dans la branche `cloud-exploration` du dépôt https://github.com/sfaut/grand-prix et, pour les fichiers texte, reproduits intégralement en rubrique 5.

| Fichier | Rôle |
| --- | --- |
| `docs/game-design.md` | Game design document v0.1, export Markdown |
| `configurateur/` | Configurateur 3D de monoplace, source unique du modèle |
| `configurateur/modeles/prototype-01.json`, `six-roues.json` | Deux voitures d'exemple |
| `configurateur/rendus/*.png`, `prototype-01.glb` | Captures et modèle générés par le configurateur (binaires) |
| `archive/generateur-blender/` | Ancien générateur Blender, abandonné (scripts, `.glb` et rendus) |

### 4.3 Liens

| Ressource | Lien | Remarque |
| --- | --- | --- |
| Game design document (Claude Doc, version de référence commentable) | https://claude.ai/artifact/DKsEx2JuDkGom9JBsgt5Z8 | Contient deux schémas absents de l'export Markdown : « un pas de simulation » (7 étapes en boucle) et « architecture en ligne » (6 composants) |
| Configurateur publié | https://claude.ai/artifact/XfZEbqZbQPMcFz83EqYp2y | Les modèles et palettes enregistrés dans la page publiée vivent dans sa base partagée (collections `cars` et `palettes`) ; en local, le configurateur utilise le `localStorage` du navigateur. Dans la page publiée, l'export donne un `.zip` (le `.glb` et le `.json`), la plateforme n'autorisant pas le téléchargement direct d'un `.glb` |
| Dépôt Git | https://github.com/sfaut/grand-prix, branche `cloud-exploration` | — |

### 4.4 Références consultées (13 décembre 2026)

- Don des outils de portage consoles à la fondation Godot : https://godotengine.org/article/godot-foundation-receives-donation-of-console-porting-technology-from-w4-games
- État du C# en export web dans Godot : https://forum.godotengine.org/t/is-there-an-update-on-exporting-c-projects-to-web/128821
- Tarifs Unity : https://unity.com/runtime-fee
- Unity 6.6 et WebGPU : https://alternativeto.net/news/2026/9/unity-6-6-adds-webgpu-build-analysis-and-coreclr-prep/
- Licence Unreal : https://www.unrealengine.com/en-US/license
- Abonnements en ligne des consoles (prix de février 2026) : https://www.vice.com/en/article/ps-plus-xbox-game-pass-and-nintendo-switch-online-compared-prices-perks-and-the-best-deals/

### 4.5 Versions des outils utilisés

Configurateur : Vue 3.5, Three.js 0.187, Vite 8, TypeScript 6, vue-tsc 3, tsx 4, playwright-core 1.66, fflate 0.8 (versions exactes dans `package.json` et `package-lock.json`, rubrique 5). Générateur Blender : testé avec Blender 5.3.

---

## 5. Fichiers produits

Rubrique retirée lors de la réorganisation : voir la note en tête de ce bilan.

---

## 6. Prochaines étapes

Par ordre de priorité. Les étapes 1 à 6 forment le premier prototype ; les suivantes reprennent le découpage du GDD (rubrique « Périmètre de la première version et étapes »).

1. **Valider le moteur.** Confirmer Godot 4 en GDScript, ou basculer sur Unity si une sortie console avant 2028 devient un objectif. Tout le reste en dépend.
2. **Mettre en place le projet local.** Créer le projet Godot 4 (moteur de rendu « Compatibilité », pour garder le navigateur et la Switch en vue), un dépôt Git local, et y placer le configurateur (par exemple dans `outils/configurateur/`) en recopiant les fichiers de la rubrique 5. Vérifier qu'il tourne : `npm install`, `npm run dev`, puis `npm run glb -- modeles/prototype-01.json ../../assets/monoplace.glb`.
3. **Importer la monoplace dans Godot.** Identifier la version de `assets/monoplace.glb` (rubrique 4.1), la remplacer au besoin par un export du configurateur, puis vérifier dans Godot : orientation (avant vers +Z), échelle en mètres, hiérarchie des pièces, matériaux de livrée, et lecture des extras glTF (`node.get_meta("extras")` selon la version de Godot ; sinon un petit script d'import `EditorScenePostImport` qui recopie les extras en métadonnées).
4. **Poser l'architecture de simulation dès le prototype.** Une boucle à pas fixe (240 Hz visés) dans `_physics_process` ou un accumulateur maison ; un état de course séparé des entrées ; une interface « pilote » commune au joueur et à l'IA ; un format d'état sérialisable (pour replays, fantômes et réseau plus tard). C'est bon marché maintenant et très coûteux à ajouter ensuite.
5. **Écrire la physique de conduite maison**, par couches, en jouant à la manette à chaque étape :
   1. une roue par rayon (raycast) avec ressort et amortisseur, charge par roue ;
   2. pneu de type Pacejka simplifié (longitudinal et latéral, adhérence partagée) ;
   3. moteur, boîte, différentiel, propulsion ;
   4. transfert de masse et barres anti-roulis ;
   5. appui et traînée aérodynamiques ;
   6. aides de l'arcade (anti-patinage, anti-blocage, stabilité) branchées par-dessus ;
   7. page de télémétrie de débogage (charges, glissements, vitesses de roue).
6. **Construire le circuit de test et le premier tour d'IA** : un circuit en 8 avec un pont, la voiture pilotable, un adversaire IA qui suit une trajectoire, et deux caméras (cockpit et poursuite arrière). Critère de passage du GDD : rouler est amusant à la manette sans aucun autre contenu.
7. **Rédiger le règlement du championnat** (masse minimale, débit de carburant, dimensions, ravitaillement, pénalités, règles d'équilibrage des concepts exotiques). Il conditionne les paramètres des 14 écuries.
8. **Course complète** : 21 adversaires IA, départ, drapeaux, pneus, carburant, arrêts au stand, dégâts (en s'appuyant sur les réglages de casse du `.glb`).
9. **Boucle de carrière** : mini-saison de 4 courses, rivaux, réputation, offres de contrat, 4 écuries.
10. **Multijoueur** : écran partagé à 2, puis course en ligne avec serveur dédié et API (choisir Rust ou Go à ce moment-là).
11. **Contenu et finition** : 10 puis 14 écuries, 16 circuits, menus, accessibilité, version navigateur publique (trancher entre démo gratuite et version complète).
12. **Consoles** : demander tôt l'agrément des fabricants (démarche administrative longue), puis portage et certification.

Dès qu'un modèle de voiture définitif est validé, réfléchir aussi à un éditeur de circuits interne : avec 16 circuits à produire seul, c'est le poste de contenu le plus coûteux.
