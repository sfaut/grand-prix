# Bilan de l'exploration « Grand Prix » — partie 2 : rubrique 5 (fichiers produits)

## 5. Fichiers produits

Branche `cloud-exploration` du dépôt https://github.com/sfaut/grand-prix. Les dossiers `node_modules/` et `dist/` ne sont pas versionnés : `npm install` et `npm run build` les recréent. Le build mono-fichier du configurateur (`configurateur/configurateur.html`, environ 720 Ko) n'est pas versionné non plus : `npm run build` produit son équivalent, `dist/index.html`.

### 5.1 Arborescence

```
.
├── archive/
│   ├── generateur-blender/
│   │   ├── rendus/
│   │   │   ├── 1_trois_quarts_avant.png
│   │   │   ├── 2_trois_quarts_arriere.png
│   │   │   ├── 3_cote.png
│   │   │   ├── 4_dessus.png
│   │   │   ├── 5_face.png
│   │   │   └── 6_vue_eclatee.png
│   │   ├── LISEZMOI.md
│   │   ├── generer_voiture.py
│   │   ├── monoplace.glb
│   │   └── rendre_vues.py
│   └── LISEZMOI.md
├── configurateur/
│   ├── modeles/
│   │   ├── prototype-01.json
│   │   └── six-roues.json
│   ├── outils/
│   │   ├── generer-glb.ts
│   │   └── rendus.mjs
│   ├── rendus/
│   │   ├── arriere.png
│   │   ├── cote.png
│   │   ├── dessus.png
│   │   ├── eclatee.png
│   │   ├── face.png
│   │   ├── prototype-01.glb
│   │   ├── six-roues.png
│   │   └── trois-quarts.png
│   ├── src/
│   │   ├── composants/
│   │   │   ├── Curseur.vue
│   │   │   ├── PanneauCasse.vue
│   │   │   ├── PanneauFichiers.vue
│   │   │   ├── PanneauForme.vue
│   │   │   └── PanneauLivree.vue
│   │   ├── modele/
│   │   │   ├── export.ts
│   │   │   ├── generateur.ts
│   │   │   ├── maillage.ts
│   │   │   └── parametres.ts
│   │   ├── vue/
│   │   │   └── visionneuse.ts
│   │   ├── App.vue
│   │   ├── env.d.ts
│   │   ├── main.ts
│   │   ├── plateforme.ts
│   │   └── style.css
│   ├── LISEZMOI.md
│   ├── index.html
│   ├── package-lock.json
│   ├── package.json
│   ├── tsconfig.json
│   └── vite.config.ts
├── docs/
│   └── game-design.md
├── .gitignore
└── README.md
```

(Le dossier `bilan/`, qui contient ce bilan, n'est pas repris ci-dessous.)

### 5.2 Fichiers binaires

Ils ne peuvent pas figurer dans un bloc de code. Ils sont dans la branche `cloud-exploration` et se régénèrent ainsi :

| Fichier | Taille | Rôle et régénération |
| --- | --- | --- |
| `configurateur/rendus/arriere.png` | 174 701 octets | Idem. |
| `configurateur/rendus/cote.png` | 136 911 octets | Idem. |
| `configurateur/rendus/dessus.png` | 162 945 octets | Idem. |
| `configurateur/rendus/eclatee.png` | 195 178 octets | Vue éclatée  même commande. |
| `configurateur/rendus/face.png` | 140 458 octets | Idem. |
| `configurateur/rendus/prototype-01.glb` | 199 496 octets | Modèle v0.2 de `modeles/prototype-01.json`. Régénérer : `npm run glb -- modeles/prototype-01.json rendus/prototype-01.glb` dans `configurateur/`. |
| `configurateur/rendus/six-roues.png` | 187 003 octets | Vue trois-quarts de `modeles/six-roues.json` : `npm run rendus -- modeles/six-roues.json dossier/`  puis renommer `trois-quarts.png`. |
| `configurateur/rendus/trois-quarts.png` | 182 728 octets | Capture du configurateur (prototype-01). Régénérer : `npm run build` puis `npm run rendus -- modeles/prototype-01.json rendus/` (Chrome requis  variable `CHROME` pour son chemin). La commande écrit aussi `rendus/monoplace.glb`. |
| `archive/generateur-blender/monoplace.glb` | 109 016 octets | Modèle v0.1 généré par Blender. Régénérer : `blender -b -P generer_voiture.py -- --out monoplace.glb` dans `archive/generateur-blender/`. |
| `archive/generateur-blender/rendus/1_trois_quarts_avant.png` | 1 338 394 octets | Rendu de contrôle v0.1. Régénérer : `blender -b -P rendre_vues.py -- --out rendus/` dans `archive/generateur-blender/`. |
| `archive/generateur-blender/rendus/2_trois_quarts_arriere.png` | 1 172 226 octets | Idem. |
| `archive/generateur-blender/rendus/3_cote.png` | 1 065 663 octets | Idem. |
| `archive/generateur-blender/rendus/4_dessus.png` | 1 240 522 octets | Idem. |
| `archive/generateur-blender/rendus/5_face.png` | 1 107 488 octets | Idem. |
| `archive/generateur-blender/rendus/6_vue_eclatee.png` | 1 362 613 octets | Idem. |

### 5.3 Fichiers texte, contenu intégral

- `README.md`
- `.gitignore`
- `docs/game-design.md`
- `configurateur/LISEZMOI.md`
- `configurateur/index.html`
- `configurateur/modeles/prototype-01.json`
- `configurateur/modeles/six-roues.json`
- `configurateur/outils/generer-glb.ts`
- `configurateur/outils/rendus.mjs`
- `configurateur/package-lock.json`
- `configurateur/package.json`
- `configurateur/src/App.vue`
- `configurateur/src/composants/Curseur.vue`
- `configurateur/src/composants/PanneauCasse.vue`
- `configurateur/src/composants/PanneauFichiers.vue`
- `configurateur/src/composants/PanneauForme.vue`
- `configurateur/src/composants/PanneauLivree.vue`
- `configurateur/src/env.d.ts`
- `configurateur/src/main.ts`
- `configurateur/src/modele/export.ts`
- `configurateur/src/modele/generateur.ts`
- `configurateur/src/modele/maillage.ts`
- `configurateur/src/modele/parametres.ts`
- `configurateur/src/plateforme.ts`
- `configurateur/src/style.css`
- `configurateur/src/vue/visionneuse.ts`
- `configurateur/tsconfig.json`
- `configurateur/vite.config.ts`
- `archive/LISEZMOI.md`
- `archive/generateur-blender/LISEZMOI.md`
- `archive/generateur-blender/generer_voiture.py`
- `archive/generateur-blender/rendre_vues.py`

### `README.md`

2149 octets.

````markdown
# Grand Prix

Jeu de course de monoplaces original, développé en solo avec **Godot 4**.

Une carrière de pilote dans une F1 d'une réalité alternative : un championnat où les écuries suivent des voies techniques très différentes, inspirées de ce qui a existé (six roues, turbo, effet de sol…). Le ton est sérieux, la priorité est une physique de voiture crédible (transfert de masse, transmission, pneus), avec un mode arcade et un mode simulation dans le même jeu, et du multijoueur en local comme en ligne.

**Inspirations, dans l'esprit seulement :** Super Monaco GP, Formula One Grand Prix (1991), Virtua Racing et Horizon Chase Turbo. Aucun nom, circuit, visuel ni son n'en est repris.

## Liens

- Game design document : [docs/game-design.md](docs/game-design.md) (export Markdown ; la version de référence, commentable, est la [Claude Doc en ligne](https://claude.ai/artifact/DKsEx2JuDkGom9JBsgt5Z8)).
- Configurateur de monoplace en ligne : https://claude.ai/artifact/XfZEbqZbQPMcFz83EqYp2y

## Arborescence

```
.
├── README.md
├── docs/
│   └── game-design.md       Game design document (v0.1)
├── configurateur/           Configurateur 3D de monoplace (Vue 3 + Vite + TypeScript + Three.js)
│   ├── src/                 Application et générateur du modèle (source unique du modèle 3D)
│   ├── modeles/             Voitures décrites en JSON (prototype-01, six-roues)
│   ├── outils/              Génération du .glb et des rendus en ligne de commande
│   └── rendus/              Captures et .glb d'exemple
└── archive/
    └── generateur-blender/  Ancien générateur Python/Blender (abandonné)
```

## Configurateur

```sh
cd configurateur
npm install
npm run dev                                         # interface web
npm run glb -- modeles/six-roues.json sortie.glb    # .glb en ligne de commande
```

Le `.glb` exporté (mètres, Y vers le haut, avant vers +Z, pièces cassables hiérarchisées avec leurs réglages en extras glTF) s'importe directement dans Godot 4. Détails dans [configurateur/LISEZMOI.md](configurateur/LISEZMOI.md).
````

### `.gitignore`

399 octets.

```gitignore
# Dépendances et builds
node_modules/
dist/
dist-ssr/
*.local

# Build mono-fichier du configurateur (republié en ligne, régénérable par `npm run build`)
configurateur/configurateur.html

# Godot
.godot/
*.import
export_presets.cfg
.mono/

# Python
__pycache__/
*.pyc
.venv/

# Blender
*.blend1
*.blend2

# Système et éditeurs
.DS_Store
Thumbs.db
.idea/
.vscode/
*.swp

# Secrets
.env
.env.*
```

### `docs/game-design.md`

45302 octets.

```markdown
# Grand Prix — Game design document (v0.1)

13 décembre 2026 · Sébastien

> Export Markdown de la Claude Doc, qui reste la version de référence : https://claude.ai/artifact/DKsEx2JuDkGom9JBsgt5Z8

## Vision et piliers

Grand Prix (titre de travail) est un jeu de course de monoplaces original : une carrière de pilote qui commence dans une petite écurie et se termine, si le joueur le mérite, au volant de la meilleure voiture du plateau. L'esprit vient des jeux de F1 du début des années 90 (carrière, rivalités, sensation de vitesse) et de la 3D polygonale lisible de l'époque, sans reprendre aucun nom, circuit, personnage, visuel ni musique existant.

Cinq piliers guident chaque décision :

1. **La vitesse se ressent.** Caméra basse, bruit de moteur qui monte, décor qui défile, 60 images par seconde minimum.
2. **Le volant se mérite.** On ne choisit pas sa voiture, on la gagne en battant des rivaux et en signant avec de meilleures écuries.
3. **Deux profondeurs, un seul jeu.** Le mode arcade se prend en main en 30 secondes ; le mode simulation ajoute pneus, carburant, stands, réglages et dégâts sans changer de jeu.
4. **Lisible avant d'être beau.** 3D low-poly à aplats de couleurs : chaque voiture, virage et panneau se lit d'un coup d'œil, même sur l'écran portable de la Switch.
5. **On joue à plusieurs.** Écran partagé en local et courses en ligne, avec classements.

**Public visé (hypothèse) :** joueurs de 25 à 50 ans nostalgiques des courses arcade, et amateurs de F1 qui veulent de la stratégie sans la complexité d'une simulation officielle.

### Inspirations

Ces jeux inspirent l'esprit et des mécaniques, jamais les noms, circuits, pilotes, visuels ou sons.

| Jeu | Ce qu'on en retient |
| --- | --- |
| Super Monaco GP | Carrière, duels contre des rivaux, transferts vers de meilleures écuries, sensation de vitesse |
| Formula One Grand Prix | Simulation fidèle, réglages détaillés, aides au pilotage activables une par une, arrêts au stand et stratégie |
| Virtua Racing | 3D polygonale lisible, choix de caméras, nervosité arcade |
| Horizon Chase Turbo | Hommage rétro modernisé : couleurs vives, décors stylisés très lisibles, sensation de vitesse, prise en main immédiate, écran partagé |

La liste reste ouverte.

## Univers : une F1 d'une réalité alternative

Le jeu se déroule dans une réalité alternative où l'équivalent de la F1, le championnat du Grand Prix (titre de travail), a gardé un règlement technique ouvert. Les écuries y défendent des philosophies très différentes, inspirées de solutions qui ont réellement existé ou été essayées en course automobile.

### Un règlement qui fixe des limites, pas des solutions

La Commission du Grand Prix, instance fictive, impose une masse minimale, un débit maximal de carburant, des dimensions maximales et des normes de sécurité. Tout le reste est libre : nombre de roues, suralimentation, transmission, aérodynamique. Pour équilibrer le plateau, la Commission ajuste chaque saison quelques paramètres, par exemple +15 kg pour la transmission intégrale ou un débit réduit pour la turbine. Elle peut aussi interdire une solution jugée dangereuse.

### Technologies inspirées du réel

| Technologie | Inspiration réelle | Avantage | Contrepartie |
| --- | --- | --- | --- |
| Six roues | Monoplace à quatre petites roues avant des années 70 | Plus de surface de freinage et d'adhérence à l'avant | Masse, usure des petits pneus |
| Turbocompresseur | Moteurs turbo des années 80 | Puissance élevée | Temps de réponse, consommation, fiabilité |
| Effet de sol à jupes | Voitures-ailes de la fin des années 70 | Appui énorme sans traînée | Perte d'appui brutale si la voiture se soulève |
| Transmission intégrale | Essais de quatre roues motrices de la fin des années 60 | Motricité, surtout sous la pluie | Masse, sous-virage, complexité |
| Turbine à gaz | Monoplaces à turbine essayées en course à la fin des années 60 | Puissance très douce, fiabilité | Temps de réponse énorme, consommation |
| Boîte à variation continue | Boîte testée en F1 au début des années 90 | Moteur toujours à son meilleur régime | Vitesse de pointe limitée, son monotone |
| Moteur V12 | Moteurs atmosphériques de grande cylindrée | Puissance linéaire, son | Masse, consommation |

### Le ton

L'univers reste sérieux : chaque technologie obéit à la même physique que les autres, avec des avantages et des défauts réalistes, sans bonus magique ni gadget. L'originalité vient de l'histoire alternative et des choix techniques, pas d'effets fantaisistes. L'humour reste dans le décor et les clichés nationaux, jamais dans la conduite.

## Carrière : championnat, rivaux et transferts

Le joueur gagne sa place dans les meilleures écuries en battant, course après course, des rivaux désignés ; c'est le cœur du jeu.

### Structure d'une saison

- **16 manches** par saison (hypothèse ; 8 en mode « saison courte »), sur 16 circuits fictifs.
- Chaque week-end : essais libres (optionnels), qualifications, course. 28 pilotes sont engagés mais 22 seulement prennent le départ : les 6 plus lents des qualifications ne sont pas qualifiés. Pour un joueur qui débute en fond de grille, se qualifier est déjà un objectif. En arcade, les qualifications se résument à un tour lancé.
- Barème de points sur les 10 premiers, plus 1 point pour le meilleur tour. Championnat pilotes et championnat constructeurs.
- La carrière dure autant de saisons que le joueur veut ; un « titre » est l'objectif, pas une fin obligatoire.

### Rivaux

Avant chaque course, le joueur peut défier un pilote mieux classé. Battre son rival plusieurs fois (par exemple 2 courses sur 3) lui fait gagner sa réputation et peut lui ouvrir le baquet de ce rival. Perdre trop souvent contre un pilote d'une petite écurie fait baisser sa cote. Les rivaux ont un caractère (agressif, régulier, sous pression…) qui change leur comportement en piste.

### Réputation et offres de contrat

- **Réputation** (0 à 100) : monte avec les résultats, les victoires en duel, les dépassements propres ; baisse avec les abandons, les accrochages provoqués, les défaites contre plus petit que soi.
- **Fenêtres de transfert** : à mi-saison et en fin de saison. Les écuries dont le niveau d'exigence est inférieur à la réputation du joueur font une offre (durée, statut premier ou second pilote, objectifs).
- **Objectifs d'écurie** : chaque contrat fixe un objectif (« finir dans les points 6 fois »). Ne pas le tenir peut entraîner un renvoi vers une écurie plus faible.
- **Coéquipier** : premier adversaire à battre, il détermine le statut de premier pilote et l'accès aux meilleures évolutions.

### Développement de la voiture

Chaque écurie a un niveau par domaine : moteur, châssis, aérodynamique, fiabilité, stands. Les points du championnat constructeurs alimentent un budget qui fait évoluer la voiture entre les courses. Ce développement est automatique : le joueur est pilote, il ne gère pas l'écurie. Changer d'écurie reste le moyen le plus rapide d'avoir une meilleure voiture ; faire progresser une petite écurie est un défi pour les joueurs fidèles.

### Fin de carrière (hypothèse)

Pas de vieillissement du pilote dans la v1. Un mode « Légende » après le premier titre propose de recommencer en bas de la grille avec un bonus cosmétique.

## Modes de jeu

Arcade et simulation sont deux réglages du même moteur de jeu : la carrière, les circuits et le multijoueur existent dans les deux. Le joueur choisit son niveau au début de la carrière et peut activer chaque système séparément (mode « Personnalisé »).

| Système | Arcade | Simulation |
| --- | --- | --- |
| Aides au pilotage | Freinage et anti-patinage actifs, trajectoire idéale affichée | Désactivées par défaut, activables une par une |
| Boîte de vitesses | Automatique | Manuelle (palettes), automatique possible |
| Usure des pneus | Non | Oui, selon gomme, style et température |
| Carburant et poids | Non, réservoir infini | Oui, la voiture s'allège en brûlant le carburant |
| Arrêts au stand | Non (sauf réparation légère) | Oui : pneus, carburant, aileron avant |
| Réglages de la voiture | 3 préréglages (vitesse, équilibre, appui) | Réglages complets (voir plus bas) |
| Dégâts | Visuels, sans effet durable | Mécaniques et persistants, abandon possible |
| Collisions | Pardonnantes, retour en piste rapide | Physiques, pénalités de course |
| Longueur de course | 5 tours (réglable) | 25 %, 50 % ou 100 % de la distance |
| Météo | Visuelle | Influence l'adhérence et le choix des pneus |

### Autres modes

- **Course rapide** : un circuit, une écurie, on roule.
- **Entraînement** : séance libre aux règles de la simulation (pneus, carburant, dégâts), avec rembobinage illimité. On y travaille ses trajectoires, ses points de freinage et ses réglages avant un week-end de carrière : télémétrie du tour, comparaison avec son meilleur tour ou un fantôme, réglages modifiables sans repasser par le stand.
- **Contre-la-montre** : fantôme du meilleur tour, classements en ligne par circuit.
- **Championnat libre** : une saison sans progression, avec l'écurie de son choix.
- **Défis** (hypothèse, après la v1) : scénarios courts, par exemple « gagner avec un pneu crevé au dernier tour ».

### Options de course

- **Répartition des performances** : plateau réaliste (les écuries de tête devant), toutes les voitures égales, ou niveaux tirés au hasard. L'option « égales » sert aussi aux parties en ligne équitables.
- **Temps accéléré** pendant les séances d'essais et de qualifications, pour sauter les moments où le joueur est au stand.
- **Après un abandon**, au choix : simuler la fin de course en accéléré, ou la regarder depuis le cockpit d'un autre pilote.

### Multijoueur

- **Local** : écran partagé à 2 joueurs sur toutes les plateformes, 4 joueurs sur PC et consoles de salon (hypothèse à valider selon les performances Switch). Autre option locale, à tour de rôle sur une seule machine : chaque joueur pilote sa voiture pendant un nombre de tours défini, puis l'IA prend le relais pendant qu'un autre joueur conduit ; en qualifications, chacun passe à son tour.
- **En ligne** : courses jusqu'à 12 pilotes humains, complétées par l'IA pour remplir une grille de 22. Salons privés avec code, et parties rapides classées.
- **Championnat entre amis** : une saison asynchrone ou par soirées, résultats stockés côté serveur.
- **Cross-play** : souhaité entre PC, Mac et navigateur ; avec les consoles, il dépend des règles de chaque fabricant (à confirmer).

| Plateforme | Local (écran partagé) | En ligne, pour le joueur | En ligne, pour le studio |
| --- | --- | --- | --- |
| PC, Mac, Linux | Gratuit | Gratuit | Nos serveurs ; services Steam optionnels (amis, invitations) |
| Navigateur | Gratuit | Gratuit | WebSocket ou WebRTC vers nos serveurs |
| Switch | Gratuit | Abonnement Nintendo Switch Online (environ 20 $ par an) | Services Nintendo obligatoires, certification |
| PS5 | Gratuit | PS Plus Essential (environ 80 $ par an) pour un jeu payant | Services PlayStation obligatoires, certification |
| Xbox | Gratuit | Abonnement Game Pass d'entrée de gamme (environ 60 $ par an) pour un jeu payant | Services Xbox obligatoires, certification |

Sur consoles, un jeu gratuit (free-to-play) échappe en général à l'abonnement. Le cross-play est aujourd'hui accepté par les trois fabricants, à condition de respecter leurs règles (comptes, amis, contrôle parental). Prix relevés en [février 2026](https://www.vice.com/en/article/ps-plus-xbox-game-pass-and-nintendo-switch-online-compared-prices-perks-and-the-best-deals/), à revérifier avant la sortie.

## Conduite et systèmes de simulation

La physique vise le « crédible et jouable » : une voiture qui réagit au poids, aux pneus et à l'appui, sans la complexité d'une simulation professionnelle. Tous les chiffres ci-dessous sont des hypothèses de départ, à régler en test.

### Physique du véhicule, priorité du projet

- Modèle à 4 roues avec transfert de masse (freinage, accélération, virage) et appui aérodynamique qui croît avec la vitesse.
- Jouable à la manette (priorité, Switch oblige), au clavier et au volant (retour de force sur PC).
- Aspiration derrière une voiture et perte d'appui dans l'air sale : les dépassements se préparent.

Une seule physique sert les deux modes : l'arcade ne simplifie pas les lois, elle ajoute des aides (anti-blocage, anti-patinage, stabilité, braquage assisté). La voiture se comporte donc pareil partout, et un joueur arcade qui retire ses aides découvre la simulation sans changer de jeu.

> *Schéma « un pas de simulation » (7 étapes, une boucle) : visible dans la [version en ligne](https://claude.ai/artifact/DKsEx2JuDkGom9JBsgt5Z8).*

Freiner, accélérer ou tourner déplace la masse ; la charge de chaque roue change son adhérence au pas suivant.

**Masse et inertie.** La masse totale additionne la voiture, le pilote et le carburant, chacun à sa position. Le centre de gravité et la répartition avant-arrière bougent quand le réservoir se vide. L'inertie en lacet décide de la vitesse à laquelle la voiture pivote : une six-roues ou une V12, plus longues ou plus lourdes, tournent moins vite.

**Transfert de masse.** C'est le cœur du pilotage :

- au freinage, la charge passe sur l'avant : l'avant mord, l'arrière s'allège et peut décrocher si l'on braque trop tôt ;
- à l'accélération, la charge passe sur l'arrière : motricité en hausse, avant plus léger, sous-virage en sortie ;
- en virage, les roues extérieures se chargent ; les barres anti-roulis répartissent ce report entre l'avant et l'arrière, ce qui règle l'équilibre ;
- l'ampleur dépend de la hauteur du centre de gravité, de l'empattement et de la voie ; sa vitesse dépend des ressorts et des amortisseurs, simulés roue par roue.

**Pneus.** L'adhérence de chaque pneu dépend de sa charge, de son glissement, de sa température, de son usure, de sa pression et de son carrossage. Elle croît moins vite que la charge : doubler la charge ne double pas l'adhérence, ce qui rend l'équilibre de la voiture décisif. Un pneu partage son adhérence entre freinage, accélération et virage : freiner fort en braquant fait sortir de la limite. Modèle visé : une courbe de pneu simplifiée de type Pacejka, réglée par gomme.

**Transmission.** Courbe de couple par moteur, temps de réponse du turbo ou de la turbine, boîte de vitesses et différentiel autobloquant réglable. Trois architectures existent :

- **propulsion** (la plupart des écuries) : survirage possible en sortie de virage, pneus arrière sollicités ;
- **intégrale** : couple réparti entre les deux essieux, motricité supérieure sous la pluie, mais masse en plus et sous-virage ;
- **traction avant** : écartée, car irréaliste sur une monoplace de cette puissance ; l'univers peut le mentionner comme un échec historique.

**Aérodynamique.** Appui et traînée croissent avec le carré de la vitesse, avec une répartition avant-arrière réglable par les ailerons. L'effet de sol dépend de la hauteur de caisse et du tangage : au freinage, le nez plonge et l'appui change. Derrière une autre voiture, l'aspiration réduit la traînée mais l'air perturbé réduit l'appui.

**Freins.** Répartition avant-arrière réglable, température des disques (freins froids ou surchauffés moins efficaces), blocage de roue avec méplat. Pas d'anti-blocage en simulation.

**Piste et suspension.** Bosses, vibreurs et compressions sont modélisés ; une voiture trop basse touche le sol et perd de l'appui ou casse. Les traces de gomme et la pluie changent l'adhérence locale.

**Adhérence par zone.** Chaque portion de circuit a son revêtement : asphalte lisse, bosselé, raccords de chaussée en ville, peinture glissante sous la pluie. Cette adhérence de base s'ajoute aux traces de gomme.

**Pneus sales.** Après un passage dans l'herbe, le gravier ou sur un vibreur sale, les pneus perdent de l'adhérence pendant quelques virages, le temps que la gomme se nettoie. Une sortie de piste coûte donc plus que le temps perdu sur le moment.

**Moteur.** Le surrégime use le moteur en simulation : rater ses passages de rapports ou rétrograder trop tôt réduit sa durée de vie, jusqu'à la casse.

### Sous-virage et survirage

L'équilibre de la voiture se résume à une question : quel essieu atteint sa limite d'adhérence le premier ?

- **Sous-virage** : l'avant glisse le premier. La voiture « tire tout droit », le volant semble léger, on braque plus sans que la voiture tourne davantage.
- **Survirage** : l'arrière glisse le premier. L'arrière part vers l'extérieur, la voiture pivote et il faut contre-braquer ; sans correction, c'est le tête-à-queue.

Les causes viennent toutes de la physique décrite plus haut :

| Cause | Tend vers le sous-virage | Tend vers le survirage |
| --- | --- | --- |
| Transfert de masse | Accélérer en virage (l'avant s'allège) | Freiner en braquant, lever le pied en courbe (l'arrière s'allège) |
| Aérodynamique | Trop d'appui à l'arrière par rapport à l'avant | Trop d'appui à l'avant ; perte d'appui arrière dans l'air perturbé |
| Barres anti-roulis et ressorts | Avant raide | Arrière raide |
| Différentiel autobloquant | Très bloqué en entrée de virage | Très bloqué à l'accélération |
| Pneus | Pneus avant usés, froids ou surchauffés | Pneus arrière usés, froids ou surchauffés |
| Transmission | Intégrale | Propulsion avec beaucoup de puissance |
| Carburant | Réservoir plein si le réservoir est en avant du centre | Voiture allégée en fin de course si l'arrière perd de la charge |

Le joueur le ressent sans regarder d'indicateur : crissement des pneus avant ou arrière, volant qui s'allège au sous-virage, vibration de la manette du côté de l'essieu qui glisse, caméra qui suit le pivot au survirage. En simulation, le style compte : freiner en ligne droite et accélérer progressivement calment la voiture. En arcade, l'aide de stabilité corrige l'essentiel. Le tableau de diagnostic des réglages, plus bas, indique comment corriger chaque cas.

**Ressenti.** Le joueur doit sentir la physique : vibrations de manette et retour de force selon la charge et le glissement, crissement des pneus qui monte avant la limite, caméra qui plonge au freinage et roule en virage.

**Mise en œuvre (hypothèse).** La simulation tourne à pas fixe, 240 fois par seconde, indépendamment de l'affichage. C'est aussi ce que demande le multijoueur. Le véhicule intégré de Godot est trop simple pour cet objectif : un modèle sur mesure est prévu, avec un rayon par roue, le modèle de pneu ci-dessus et les suspensions. Le moteur physique de Godot ne gère que les collisions. Une page de télémétrie en jeu (charges, glissements, températures) servira à régler la physique et à l'expliquer aux joueurs en mode Entraînement.

### Pneus

- 3 gommes sèches (tendre, médium, dure) et 2 pluie (intermédiaire, pluie). En qualifications s'ajoute un pneu très adhérent qui ne tient que 2 ou 3 tours, avec un nombre de trains limité par séance : chaque tentative compte.
- Usure de 0 à 100 % : l'adhérence baisse progressivement, puis chute nettement après un seuil (la « falaise »).
- Température : pneus froids en sortie de stand, surchauffe si le joueur glisse trop. Blocages de roue créent un méplat (vibration, perte d'adhérence).
- Crevaison possible après contact ou usure extrême.

### Carburant et poids

- Le ravitaillement en course est autorisé, dans l'esprit des années 90 : le joueur choisit la quantité de carburant au départ et à chaque arrêt.
- Chaque kilo coûte du temps : de l'ordre de 0,03 s au tour par kilo (hypothèse inspirée des ordres de grandeur réels). Un réservoir plein rend la voiture plus lente et plus lourde au freinage.
- Consommation selon le mode moteur (économie, normal, attaque) choisi en course. Panne sèche = abandon.

### Arrêts au stand

- Changement de pneus, ravitaillement, remplacement de l'aileron avant, réparations légères.
- Durée calculée : base de l'écurie (niveau « stands ») + carburant ajouté + réparations. Risque d'erreur de l'équipe, plus élevé dans les petites écuries. Les deux voitures d'une écurie partagent le même stand : si le coéquipier est déjà en train de s'arrêter, il faut attendre, et un voyant prévient que le stand est occupé.
- Limitation de vitesse dans la voie des stands ; dépassement = pénalité.
- L'ingénieur radio propose une stratégie (1 ou 2 arrêts) que le joueur peut modifier en course.

### Ingénieur copilote

L'ingénieur radio peut aussi annoncer la route, comme un copilote : virage à venir, sa difficulté et la vitesse conseillée (« gauche serré, 90 »).

- Annonce vocale courte, doublée d'un pictogramme en haut de l'écran (sens, difficulté de 1 à 6, vitesse conseillée).
- Arcade : activé par défaut, c'est l'aide principale pour découvrir un circuit.
- Simulation : désactivé par défaut ; s'il est activé, la vitesse conseillée tient compte de l'usure des pneus, du carburant et de la pluie.
- Les annonces se règlent : virages seulement, virages et vitesse, ou rien. Elles s'effacent devant les messages urgents (dégâts, drapeaux, stand).
- Les annonces sont placées à la main sur chaque circuit dans l'éditeur, pour être justes et bien tombées.

### Réglages

| Réglage | Effet principal |
| --- | --- |
| Ailerons avant et arrière | Appui contre vitesse de pointe |
| Rapports de boîte | Accélération contre vitesse de pointe |
| Suspensions et barres anti-roulis | Stabilité, vibreurs, sous- ou survirage |
| Hauteur de caisse | Appui contre risque de toucher le sol |
| Carrossage et pression des pneus | Adhérence en virage contre usure |
| Répartition de freinage | Stabilité au freinage, blocages |

Un « assistant de réglage » traduit les retours du joueur (« la voiture sous-vire en entrée de virage ») en changements concrets, pour ne pas réserver les réglages aux experts.

Principe : chaque réglage doit avoir un effet net, facile à ressentir et à expliquer. La liste est plus riche que dans les jeux de référence, donc l'assistant et le tableau ci-dessous sont indispensables.

| Symptôme | Cause probable | Correction principale | Autres pistes |
| --- | --- | --- | --- |
| Sous-virage en entrée de virage | Avant surchargé ou pneus avant saturés | Plus d'aileron avant | Freinage plus tôt, barre avant plus souple |
| Sous-virage en sortie de virage | Avant allégé à l'accélération | Différentiel moins bloqué à l'accélération | Moins d'aileron arrière, accélérer plus progressivement |
| Survirage au freinage | Arrière allégé, trop de frein à l'arrière | Répartition de freinage vers l'avant | Freiner en ligne droite, barre arrière plus souple |
| Survirage à l'accélération | Trop de couple pour les pneus arrière | Plus d'aileron arrière | Rapports plus longs en sortie, différentiel plus ouvert, anti-patinage en arcade |
| Lente en ligne droite | Trop d'appui ou rapports trop courts | Moins d'aileron | Rapports plus longs |
| Peu de reprise en sortie de virage lent | Rapports trop longs | Rapports plus courts | Gomme plus tendre si les roues patinent |
| Roues avant qui bloquent | Trop de frein à l'avant | Répartition vers l'arrière | Freiner plus tôt et moins fort |
| Instable sur les bosses et vibreurs | Suspension trop raide ou trop basse | Suspension plus souple | Hauteur de caisse plus haute |
| Pneus qui s'usent trop vite | Gomme trop tendre ou voiture qui glisse | Gomme plus dure | Corriger l'équilibre, ajuster le carrossage |

**Réglages par circuit.** Chaque circuit garde deux réglages distincts, l'un pour les qualifications et l'autre pour la course, sauvegardés automatiquement. Le joueur se constitue ainsi une bibliothèque de réglages, qu'il peut partager en ligne et noter (avec l'API et le classement contre-la-montre).

**Direction.** L'angle de braquage maximal se règle selon le périphérique : réduit à la manette pour éviter les coups de volant brutaux, complet au volant. Ce réglage est indépendant des aides.

### Dégâts et crashs

En simulation, une erreur se paie. Les dégâts touchent des pièces précises : aileron avant (perte d'appui), suspension (voiture qui tire d'un côté), moteur (perte de puissance, casse possible), boîte (rapports perdus). Un choc fort à haute vitesse entraîne l'abandon. Pas de retour en arrière (rembobinage) en carrière simulation ; il reste disponible en arcade, en mode Entraînement et dans les modes hors carrière.

### Règles de course

Drapeaux (jaune, bleu, noir) et voiture de sécurité encadrent la course. Les pénalités se règlent sur trois niveaux, puis règle par règle en mode Personnalisé, pour choisir entre plaisir et rigueur.

| Infraction | Aucune | Indulgent | Strict |
| --- | --- | --- | --- |
| Couper un virage pour gagner du temps | Rien | Avertissement, puis perte de vitesse automatique quelques secondes | Tour annulé en qualifications ; 3 avertissements = 5 s de pénalité |
| Accrochage provoqué | Rien | Avertissement si choc fort | 5 à 10 s selon la gravité, ou drive-through |
| Excès de vitesse dans les stands | Rien | Bridage automatique de la vitesse | Drive-through |
| Ignorer les drapeaux bleus | Rien | Avertissement | 5 s, puis drive-through en cas de récidive |
| Dépassement sous drapeau jaune | Rien | Avertissement, rendre la place | Drive-through si la place n'est pas rendue |
| Faux départ | Rien | Rien | Drive-through |
| Conduite dangereuse répétée | Rien | Rien | Drapeau noir, disqualification |

- Par défaut : Indulgent en arcade, Strict en simulation.
- Une pénalité en secondes se purge au prochain arrêt : la voiture reste immobile X secondes avant que les mécaniciens ne commencent. Si le joueur ne s'arrête plus, les secondes s'ajoutent à son temps final et le classement est recalculé à l'arrivée. L'interface affiche la pénalité en attente (« +5 s ») à côté de la position. Un drive-through oblige à traverser la voie des stands à vitesse limitée, sans s'arrêter, dans les 3 tours.
- En ligne, l'hôte d'un salon privé choisit le niveau ; les parties classées imposent Strict.
- L'arbitrage tient compte du fautif : un joueur poussé par un autre n'est pas pénalisé. C'est le point le plus délicat, à affiner en test.

## Contenu : écuries, pilotes, circuits

Tout le contenu est inventé : 14 écuries, 28 pilotes et 16 circuits fictifs, sans licence ni ressemblance volontaire avec des noms réels. Les noms ci-dessous sont des propositions de travail, à vérifier (marques déposées) avant toute sortie.

### Écuries

Chaque écurie a un pays d'origine qui justifie son nom et son caractère, et un concept technique qui change la conduite. Le championnat étant fictif, son règlement autorise des solutions disparues ou jamais vues en F1 réelle.

| Écurie | Pays | Couleurs | Niveau | Concept technique | Effet en conduite | Exigence (réputation) |
| --- | --- | --- | --- | --- | --- | --- |
| Orsini Corse | Italie | Rouge sombre | Top | Moteur V12 | Puissance et son superbes, consommation élevée | 85 |
| Halvorsen Motorsport | Norvège | Argent, bleu | Top | Voiture équilibrée, très fiable | Facile à piloter, peu d'abandons | 80 |
| Eisenhardt Motorenbau | Allemagne | Noir, jaune | Haut de grille | Moteur lourd et puissant | Vitesse de pointe record, freinages longs | 75 |
| Kestrel GP | Royaume-Uni | Vert anglais | Haut de grille | Aileron avant large en cuillère | Très précise en virage lent, lente en ligne droite | 70 |
| Tamura Engineering | Japon | Blanc, rouge | Haut de grille | Turbo à fort temps de réponse | Puissance brutale en sortie de virage, patinage | 65 |
| Brightwater Racing | États-Unis | Bleu marine, blanc, rouge | Milieu | Six roues (quatre petites roues avant) | Freinage et adhérence avant énormes, usure rapide des pneus avant, plus lourde | 50 |
| Monteverde | Brésil | Vert, jaune | Milieu | Suspension souple, stands rapides | À l'aise sur les bosses et en ville | 45 |
| Alpenblitz | Suisse | Rouge, blanc | Milieu | Boîte à variation continue, sans rapports | Accélération idéale, vitesse de pointe limitée | 45 |
| Calder Works | Écosse | Bleu roi, blanc | Milieu | Effet de sol à jupes | Appui énorme, décrochage brutal au-delà de la limite, sensible aux vibreurs | 40 |
| Écurie Beauregard | France | Bleu ciel | Milieu | Châssis très léger et étroit | Vive et nerveuse, fragile au contact | 35 |
| Aurelia Sport | Espagne | Rouge, or | Fond de grille | Jeune écurie, gros budget de développement | Progresse vite au fil de la saison | 25 |
| Southern Cross Racing | Australie | Vert, or | Fond de grille | Transmission intégrale | Motricité record sous la pluie et en sortie de virage lent, plus lourde, sous-vireuse | 20 |
| Nordlys Racing | Danemark | Turquoise | Fond de grille | Turbine à gaz | Puissance très douce mais temps de réponse énorme, grosse consommation, très fiable | 15 |
| Fénix Libre | Mexique | Orange, noir | Fond de grille | Voiture de l'an passé | Point de départ du joueur, sans point fort | 0 |

Les concepts se compensent selon les circuits : la six-roues brille à Port-Lumière, la V12 à Coral Sunset. Un événement de carrière peut faire interdire un concept par le règlement entre deux saisons, ce qui rebat les cartes (hypothèse).

### Pilotes

27 pilotes IA (plus le joueur), chacun avec une nationalité, un niveau (vitesse, régularité, défense, gestion des pneus) et un caractère. Quelques rivaux « fil rouge » reviennent tout au long de la carrière : le champion en titre arrogant, le vétéran loyal qui devient mentor, le jeune prodige recruté en même temps que le joueur.

### Circuits

16 circuits imaginaires, chacun dans un pays dont il joue les clichés avec humour (décor, public, ambiance sonore), et avec son propre défi de pilotage :

| Circuit (travail) | Pays | Clichés du décor | Type | Défi |
| --- | --- | --- | --- | --- |
| Port-Lumière | France (Riviera) | Yachts, casino, terrasses de café | Rue, port de plaisance | Murs proches, aucun droit à l'erreur |
| Capital Boulevard | Royaume-Uni | Bus à étage, cabines rouges, crachin | Rue, centre-ville | Freinages violents, piste grasse |
| Vallée de Brenn | Autriche | Chalets, alpages, vaches à cloches | Montagne, dénivelé | Virages aveugles en descente |
| Colline del Vino | Italie | Vignobles, cyprès, tifosi en rouge | Rapide, vallonné | Grandes courbes à fond |
| Schwarzwaldring | Allemagne | Forêt sombre, coucous, chopes de bière | Très long tour | Météo qui change d'un secteur à l'autre |
| Highland Loch | Écosse | Lochs, château, cornemuses | Rapide, bosselé | Brume, virages rapides en aveugle |
| Fjordring | Norvège | Fjords, aurores boréales, crépuscule | Technique | Froid, pneus difficiles à chauffer |
| Atlantic Bay | Portugal | Falaises, phares, azulejos | Côte, vent | Rafales en ligne droite (hypothèse) |
| Coral Sunset Speedway | États-Unis | Ambiance retrowave Miami, bord de mer avec palmiers et coucher de soleil nuageux, au loin bâtiments illuminés. Façades Art déco pastel rose et turquoise, enseignes au néon violet et cyan, longue ligne droite le long du front de mer, voitures décapotables et patineurs sur la promenade, flamants roses dans la lagune, maîtres-nageurs dans leurs tours colorées. Course en fin d'après-midi qui se termine de nuit, avec de la synthwave sur la radio de l'ingénieur au tour de chauffe | Rapide, plat | Aspiration, réglages à faible appui |
| Lakeside Park | Canada | Érables rouges, lac, élans | Parc, arbres | Pluie fréquente |
| Desierto Rojo | Mexique | Cactus, mariachis en tribune, nuit étoilée | Désert, nuit | Chaleur, usure des pneus |
| Autódromo Rio Verde | Brésil | Samba en tribune, végétation tropicale | Sens antihoraire, bosselé | Orages soudains, chaleur humide |
| Kurokawa Ring | Japon | Cerisiers en fleur, mont Fuji en arrière-plan, grande roue, temples | Technique | Enchaînements de virages lents |
| Dragon Harbour | Chine (port fictif) | Gratte-ciel, lanternes, néons, spectacles de drones (dragon et autres figures mythiques) | Rue, nuit | Chicanes serrées, reflets sur la piste |
| Raja Grand Circuit | Inde | Palais, éléphants de parade, couleurs vives | Mixte | Mousson, pluie torrentielle |
| Coral Coast | Australie | Plage, surfeurs, kangourous | Bord de mer | Sable soulevé sur la piste, adhérence variable |

Les clichés restent bienveillants et caricaturaux, jamais moqueurs envers les habitants. Chaque circuit existe aussi en tracé inversé ou court pour le contre-la-montre et le multijoueur.

## Direction artistique, caméra, son, interface

Le style est une 3D low-poly moderne : peu de polygones, aplats de couleurs franches, éclairage propre, aucune texture photo. Ce choix sert trois buts à la fois : lisibilité, performances sur Switch et navigateur, et coût de production compatible avec une petite équipe.

### Visuel

- Voitures de 1 500 à 3 000 triangles (hypothèse), livrées en couleurs unies par écurie (1 ou 2 couleurs, rarement 3), numéros bien lisibles.
- Décors stylisés : tribunes, arbres et bâtiments géométriques, panneaux de distance de freinage très visibles.
- Effets sobres : étincelles, fumée de pneus, gerbes d'eau sous la pluie, flou de vitesse léger. Les traces de gomme s'accumulent dès les qualifications et restent d'un tour à l'autre : elles dessinent la trajectoire et marquent les points de freinage, une aide visuelle discrète. La trajectoire gommée accroche aussi un peu plus que le reste de la piste en simulation (hypothèse) : les temps baissent au fil du week-end, sortir de la trajectoire pour dépasser coûte de l'adhérence (débris de gomme hors trajectoire), et sous la pluie les traces restent visibles mais la trajectoire gommée devient glissante : il faut chercher l'adhérence à côté.
- Un filtre optionnel « rétro » (résolution basse, couleurs limitées) pour le clin d'œil, sans en faire le style par défaut.

### Caméra

Quatre vues, changeables à tout moment : cockpit (rétroviseurs utiles), capot, poursuite proche, poursuite haute. Le champ de vision s'élargit avec la vitesse pour renforcer la sensation.

### Son

- Moteur synthétisé selon le régime et la charge, différent par motoriste (3 sons de moteur).
- Radio de l'ingénieur courte et utile (« pneus avant à 70 % », « boîte ce tour »).
- Musique originale énergique dans les menus et les replays, coupée par défaut en course (réglable).

### Interface en course

Rapport engagé, vitesse, position, écart avec le pilote devant et derrière, tour. En simulation s'ajoutent : usure et température des 4 pneus, carburant restant en tours, état des pièces. Mini-carte du circuit avec les positions. Un « avertisseur de rival » montre où est le rival du week-end.

## Plateformes et moteur

Recommandation : **Godot 4 en GDScript**, avec Unity comme plan B si une sortie console est visée avant fin 2027. Godot couvre PC, Mac, Linux et navigateur aujourd'hui, gratuitement, et ses outils de portage consoles deviennent gratuits pour les développeurs agréés courant 2027, ce qui coïncide avec le calendrier réaliste d'un jeu de cette taille.

| Critère | Godot 4 | Unity 6 | Unreal Engine 5 | Web natif (Three.js ou Babylon.js + Vue) |
| --- | --- | --- | --- | --- |
| PC Windows, Mac, Linux | Oui | Oui | Oui (Mac plus lourd) | Via navigateur ou emballage type Electron |
| Navigateur | Oui (WebGL 2), mais **pas en C#** : GDScript uniquement | Oui, WebGPU prêt pour la production depuis Unity 6.6 (septembre 2026), repli WebGL 2 | Non, pas d'export web officiel | Oui, c'est sa cible |
| Switch, PS5, Xbox | Outils donnés à la fondation Godot en décembre 2026, gratuits pour les studios agréés, déploiement courant 2027 (Switch en cours) ; sinon prestataire payant | Oui, support officiel et mature | Oui, mais très lourd pour la Switch | Non |
| Coût | Gratuit, licence MIT, aucune redevance | Gratuit sous 200 000 $ de revenus ou de financement, puis Pro à environ 2 310 $ par an et par siège | Gratuit jusqu'à 1 M$ de revenus, puis 5 % de redevance | Gratuit |
| Adapté au low-poly léger | Très bien | Très bien | Surdimensionné | Bien, mais tout le reste est à construire (physique, audio, outils) |
| Courbe d'apprentissage pour un développeur PHP/Vue | Douce (GDScript proche de Python) | Moyenne (C#) | Raide (C++ ou Blueprints) | Douce côté langage, mais beaucoup de moteur à écrire |
| Multijoueur | API réseau intégrée, WebSocket et WebRTC pour le navigateur, serveur sans affichage possible | Netcode for GameObjects, nombreux services tiers | Très complet, pensé pour serveurs dédiés | À faire soi-même |

### Pourquoi Godot

- Il coche PC, Mac et navigateur dès maintenant, et les consoles arrivent sans redevance au moment où le jeu en aura besoin.
- Un style low-poly tourne très bien avec le moteur de rendu « Compatibilité », le même sur navigateur et sur Switch.
- GDScript est rapide à apprendre, et c'est la seule option qui garde l'export navigateur ouvert (le C# web n'est pas encore pris en charge).
- Aucun risque de changement de licence : le moteur est open source.

### Quand préférer Unity

Si un éditeur ou un portage Switch est prévu avant 2028, Unity est le choix le plus sûr : ses exports Switch, PlayStation, Xbox et web (WebGPU) sont matures aujourd'hui. L'abonnement Pro ne devient obligatoire qu'au-delà de 200 000 $ de revenus.

### Pourquoi pas Vue et Three.js pour le jeu

Vue seul ne fait pas de 3D : c'est Three.js qui ferait le jeu, Vue servant aux menus et à l'interface (ou via TresJS, qui pilote Three.js en composants Vue). Ce duo ferait un très bon jeu navigateur, mais il faudrait écrire soi-même la physique de véhicule, l'audio moteur, les outils de circuits, et les consoles resteraient hors d'atteinte. Leur place est ailleurs : le site du jeu, les classements, le tableau de bord des championnats en ligne (section suivante).

### Accès aux consoles

Quel que soit le moteur, publier sur Switch, PlayStation ou Xbox demande d'être agréé par chaque fabricant (programme développeur, kits, certification). C'est une démarche administrative à lancer tôt, souvent facilitée par un éditeur.

Sources (consultées le 13 décembre 2026) : [don des outils consoles à Godot](https://godotengine.org/article/godot-foundation-receives-donation-of-console-porting-technology-from-w4-games), [état du C# web dans Godot](https://forum.godotengine.org/t/is-there-an-update-on-exporting-c-projects-to-web/128821), [tarifs Unity](https://unity.com/runtime-fee), [Unity 6.6 et WebGPU](https://alternativeto.net/news/2026/9/unity-6-6-adds-webgpu-build-analysis-and-coreclr-prep/), [licence Unreal](https://www.unrealengine.com/en-US/license). L'absence d'export web officiel d'Unreal vient de mes connaissances, non vérifiée ici.

## Services en ligne avec Rust ou Go, Vue, MySQL et DuckDB

Le backend, en Rust ou en Go (à trancher), sert tout ce qui n'est pas la course en temps réel : comptes, championnats en ligne, classements, fantômes et site du jeu. La course elle-même tourne sur un serveur de jeu dédié, qui échange les positions des voitures plusieurs dizaines de fois par seconde. Ce serveur peut être un Godot sans affichage, qui réutilise la physique du jeu, ou être écrit lui aussi en Rust ou en Go.

> *Schéma « architecture en ligne » (6 composants) : visible dans la [version en ligne](https://claude.ai/artifact/DKsEx2JuDkGom9JBsgt5Z8).*

Les clients envoient les résultats à l'API ; le serveur de course aussi, ce qui permet de vérifier les résultats déclarés par les joueurs.

| Composant | Rôle | Techno |
| --- | --- | --- |
| Serveur de course | Synchronise les voitures pendant une course en ligne, fait autorité sur les collisions et le classement | Godot sans affichage (headless) |
| API | Comptes, salons, championnats entre amis, classements contre-la-montre, stockage des fantômes, matchmaking simple | Rust ou Go |
| Base principale | Joueurs, saisons, résultats, classements | MySQL 8 |
| Analyses | Télémétrie des tours (temps par secteur, choix de pneus, abandons) pour équilibrer l'IA, les écuries et les circuits | DuckDB sur des fichiers Parquet exportés ; ClickHouse si la télémétrie devient massive et consultée en direct |
| Site | Présentation du jeu, classements publics, suivi des championnats entre amis, outils d'administration | Vue 3 |

### Points d'attention

- **Consoles** : chaque fabricant impose ses propres services (comptes, amis, matchmaking) et ses règles de cross-play ; l'API devra s'y raccorder.
- **Triche** : les temps du contre-la-montre doivent être accompagnés du fantôme pour être rejoués et contrôlés.
- **Hébergement** : le serveur de course demande des machines proches des joueurs (latence) ; l'API et le site se contentent d'un hébergement web classique.

### Mesure de la latence

La latence des joueurs est mesurée en permanence pour placer les serveurs au bon endroit et former des parties jouables.

- **Avant la partie** : le jeu teste le ping vers chaque région de serveurs et rejoint la plus proche ; le salon affiche le ping de chaque joueur.
- **Pendant la course** : le serveur enregistre pour chaque joueur le ping, ses variations (gigue) et les paquets perdus, par exemple chaque seconde.
- **Après** : ces mesures rejoignent la télémétrie (DuckDB, ou ClickHouse si le volume grandit) avec la région et la plateforme.
- **Usages** : choisir où ouvrir de nouveaux serveurs, apparier les joueurs par ping dans les parties classées, repérer les courses où la latence explique des accrochages avant d'appliquer une pénalité.

## Périmètre de la première version et étapes

La première version jouable vise une boucle complète sur peu de contenu : 1 voiture bien réglée, 2 circuits, une mini-saison de 4 courses avec un changement d'écurie possible, en arcade et en simulation, sur PC et navigateur.

1. **Prototype de conduite** : une voiture, un circuit, physique arcade puis simulation, caméra et son moteur. Critère de passage : rouler est amusant à la manette sans aucun autre contenu.
2. **Course complète** : 21 adversaires IA, départ, drapeaux, pneus, carburant, arrêts au stand, dégâts.
3. **Boucle de carrière** : mini-saison, rivaux, réputation, offres de contrat, 4 écuries.
4. **Multijoueur** : écran partagé à 2, puis course en ligne avec serveur dédié et API.
5. **Contenu et finition** : 10 écuries, 16 circuits, menus, accessibilité, version navigateur publique.
6. **Consoles** : agrément des fabricants, portage, certification.

### Hypothèses prises dans ce document

- Développeur seul (décidé), d'où le low-poly, un moteur gratuit et un périmètre par étapes : PC et navigateur d'abord, en ligne et consoles ensuite. Le contenu complet (14 écuries, 16 circuits) représente plusieurs années de travail solo ; des modèles 3D achetés ou sous-traités, et un éditeur de circuits interne, réduiront ce délai.
- Saison de 16 courses, 28 pilotes engagés et 22 voitures au départ, 12 joueurs humains maximum en ligne.
- Écran partagé à 4 joueurs possible sur les consoles de salon, à confirmer sur Switch.
- Pas de licence officielle : tout le contenu est inventé.
- Modèle économique (décidé) : jeu payant à 10 €, mises à jour gratuites, sans microtransactions. Les ventes doivent venir du bouche-à-oreille, porté par la compétition (classements, contre-la-montre), le multijoueur et la rejouabilité. Sur consoles, un jeu payant impose l'abonnement en ligne du fabricant pour jouer en ligne.

### Questions ouvertes

- La version navigateur sert-elle de démo gratuite (un circuit, une écurie, classement contre-la-montre ouvert) pour lancer l'effet boule de neige ?
- Règlement propre au championnat (à définir) : pas de copie d'une époque, mais un univers cohérent qui mêle simulation et fun (ravitaillement, concepts techniques exotiques, évolutions de règlement entre saisons). Quelles règles d'abord ?
- Le joueur reste pilote uniquement pour commencer (décidé). Une gestion d'écurie (budget, développement) viendra-t-elle plus tard, dans une mise à jour gratuite ?
- Multijoueur en ligne (décidé) : il peut arriver après la première sortie, mais le code le prévoit dès le départ. Concrètement : simulation à pas fixe ; entrées des joueurs séparées de l'état de la course ; même en solo, la course tourne sur un serveur local, ce que l'écran partagé utilise aussi ; voitures IA et humaines pilotées par la même interface ; un format d'état commun aux replays, aux fantômes et au réseau. Aucune date n'est fixée pour la mise à jour en ligne.
```

### `configurateur/LISEZMOI.md`

2452 octets.

```markdown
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
```

### `configurateur/index.html`

1067 octets.

```html
<!DOCTYPE html>
<html lang="fr">
<head>
<meta charset="UTF-8" />
<meta name="viewport" content="width=device-width, initial-scale=1" />
<title>Configurateur de monoplace</title>
<meta name="claude:search" content="Configurateur 3D de monoplace low-poly pour un jeu de course. On règle la forme du nez, des ailerons, des pontons et des essieux, la livrée et ses palettes de couleurs, et la casse de chaque pièce, puis on exporte un fichier .glb pour Godot. Vue 3D pivotante avec vue éclatée, comme un éditeur de véhicule ou un garage de jeu vidéo." />
<link rel="artifact-thumbnail" href="thumb.png" />
<link rel="preconnect" href="https://fonts.googleapis.com" />
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin />
<link href="https://fonts.googleapis.com/css2?family=Chakra+Petch:wght@600;700&family=Inter:wght@400;600;700&display=swap" rel="stylesheet" />
</head>
<body>
<div id="app"><p style="padding:24px;font:16px system-ui">Chargement du configurateur…</p></div>
<script type="module" src="/src/main.ts"></script>
</body>
</html>
```

### `configurateur/modeles/prototype-01.json`

6754 octets.

```json
{
  "format": 2,
  "name": "Prototype 01",
  "axles": [
    {
      "id": "F",
      "y": -1.8,
      "track": 1.62,
      "radius": 0.33,
      "width": 0.3,
      "steer": true,
      "driven": false
    },
    {
      "id": "R",
      "y": 1.8,
      "track": 1.56,
      "radius": 0.345,
      "width": 0.4,
      "steer": false,
      "driven": true
    }
  ],
  "chassis": {
    "width": 0.38,
    "height": 0.64
  },
  "nose": {
    "length": 1.36,
    "tipHeight": 0.245,
    "tipWidth": 0.08,
    "coneLength": 0.3
  },
  "frontWing": {
    "span": 1.73,
    "chord": 0.36,
    "height": 0.09,
    "flaps": 1,
    "flapAngle": 18,
    "endplateHeight": 0.26
  },
  "rearWing": {
    "height": 0.78,
    "span": 0.98,
    "chord": 0.28,
    "flaps": 1,
    "flapAngle": 14,
    "endplateLength": 0.56,
    "beamWing": true
  },
  "sidepods": {
    "width": 0.76,
    "height": 0.48,
    "frontY": -0.45,
    "rearY": 1.5,
    "undercut": 0.2
  },
  "engineCover": {
    "height": 0.86,
    "fin": false
  },
  "airbox": {
    "height": 0.98,
    "style": "airbox"
  },
  "floor": {
    "width": 0.72,
    "diffuserHeight": 0.17
  },
  "options": {
    "mirrors": true,
    "deflectors": true,
    "driver": true,
    "wheelSegments": 14
  },
  "palette": {
    "name": "Lagune",
    "colors": {
      "carbon": "#1b1c1f",
      "rim": "#8c9096",
      "tyre": "#101010",
      "suspension": "#2c2e33",
      "visor": "#11161d",
      "dark": "#08090a",
      "primary": "#0a7a80",
      "secondary": "#f7c21a",
      "accent": "#f4f4f0",
      "helmet": "#f2f2ee"
    }
  },
  "livery": {
    "monocoque": "primary",
    "noseBody": "primary",
    "noseCone": "secondary",
    "frontWingMain": "secondary",
    "frontWingFlaps": "secondary",
    "frontWingEndplates": "primary",
    "rearWingMain": "secondary",
    "rearWingFlaps": "secondary",
    "rearWingEndplates": "primary",
    "rearWingBeam": "carbon",
    "sidepods": "primary",
    "sidepodTops": "accent",
    "engineCover": "primary",
    "engineFin": "secondary",
    "airbox": "secondary",
    "mirrors": "primary",
    "deflectors": "carbon",
    "floor": "carbon",
    "helmet": "helmet",
    "helmetStripe": "secondary",
    "rims": "rim"
  },
  "breakage": {
    "monocoque": {
      "breakable": false,
      "detachable": false,
      "health": 1000,
      "mass_kg": 60,
      "aero_loss": 0,
      "debris": 0
    },
    "cockpit": {
      "breakable": false,
      "detachable": false,
      "health": 1000,
      "mass_kg": 1,
      "aero_loss": 0,
      "debris": 0
    },
    "driver": {
      "breakable": false,
      "detachable": false,
      "health": 1000,
      "mass_kg": 5,
      "aero_loss": 0,
      "debris": 0
    },
    "mirror": {
      "breakable": true,
      "detachable": true,
      "health": 10,
      "mass_kg": 0.5,
      "aero_loss": 0,
      "debris": 2
    },
    "deflector": {
      "breakable": true,
      "detachable": true,
      "health": 25,
      "mass_kg": 1.5,
      "aero_loss": 0.03,
      "debris": 3
    },
    "nose": {
      "breakable": true,
      "detachable": true,
      "health": 120,
      "mass_kg": 6,
      "aero_loss": 0.05,
      "debris": 4
    },
    "nose_cone": {
      "breakable": true,
      "detachable": true,
      "health": 40,
      "mass_kg": 2,
      "aero_loss": 0.01,
      "debris": 4
    },
    "front_wing": {
      "breakable": true,
      "detachable": true,
      "health": 80,
      "mass_kg": 2,
      "aero_loss": 0.05,
      "debris": 2
    },
    "front_wing_main": {
      "breakable": true,
      "detachable": true,
      "health": 50,
      "mass_kg": 2.5,
      "aero_loss": 0.12,
      "debris": 4
    },
    "front_wing_flap": {
      "breakable": true,
      "detachable": true,
      "health": 20,
      "mass_kg": 0.8,
      "aero_loss": 0.04,
      "debris": 2
    },
    "front_wing_endplate": {
      "breakable": true,
      "detachable": true,
      "health": 15,
      "mass_kg": 0.6,
      "aero_loss": 0.02,
      "debris": 2
    },
    "sidepod": {
      "breakable": true,
      "detachable": true,
      "health": 90,
      "mass_kg": 10,
      "aero_loss": 0.02,
      "debris": 5
    },
    "roll_hoop": {
      "breakable": false,
      "detachable": false,
      "health": 500,
      "mass_kg": 4,
      "aero_loss": 0,
      "debris": 0
    },
    "engine_cover": {
      "breakable": true,
      "detachable": true,
      "health": 60,
      "mass_kg": 6,
      "aero_loss": 0.02,
      "debris": 4
    },
    "engine_fin": {
      "breakable": true,
      "detachable": true,
      "health": 15,
      "mass_kg": 0.5,
      "aero_loss": 0,
      "debris": 2
    },
    "floor": {
      "breakable": true,
      "detachable": false,
      "health": 200,
      "mass_kg": 14,
      "aero_loss": 0.15,
      "debris": 6
    },
    "diffuser": {
      "breakable": true,
      "detachable": true,
      "health": 60,
      "mass_kg": 4,
      "aero_loss": 0.12,
      "debris": 4
    },
    "gearbox": {
      "breakable": false,
      "detachable": false,
      "health": 400,
      "mass_kg": 40,
      "aero_loss": 0,
      "debris": 0
    },
    "rear_wing": {
      "breakable": true,
      "detachable": true,
      "health": 100,
      "mass_kg": 3,
      "aero_loss": 0.1,
      "debris": 3
    },
    "rear_wing_main": {
      "breakable": true,
      "detachable": true,
      "health": 60,
      "mass_kg": 3,
      "aero_loss": 0.15,
      "debris": 4
    },
    "rear_wing_flap": {
      "breakable": true,
      "detachable": true,
      "health": 30,
      "mass_kg": 1,
      "aero_loss": 0.06,
      "debris": 2
    },
    "rear_wing_endplate": {
      "breakable": true,
      "detachable": true,
      "health": 25,
      "mass_kg": 1.2,
      "aero_loss": 0.03,
      "debris": 2
    },
    "rear_wing_beam": {
      "breakable": true,
      "detachable": true,
      "health": 30,
      "mass_kg": 1,
      "aero_loss": 0.03,
      "debris": 2
    },
    "suspension": {
      "breakable": true,
      "detachable": true,
      "health": 150,
      "mass_kg": 0,
      "aero_loss": 0,
      "debris": 0
    },
    "wishbone": {
      "breakable": true,
      "detachable": true,
      "health": 60,
      "mass_kg": 1.5,
      "aero_loss": 0,
      "debris": 2
    },
    "pushrod": {
      "breakable": true,
      "detachable": true,
      "health": 40,
      "mass_kg": 0.6,
      "aero_loss": 0,
      "debris": 1
    },
    "upright": {
      "breakable": true,
      "detachable": true,
      "health": 120,
      "mass_kg": 3,
      "aero_loss": 0,
      "debris": 1
    },
    "wheel": {
      "breakable": false,
      "detachable": true,
      "health": 200,
      "mass_kg": 12,
      "aero_loss": 0,
      "debris": 0
    }
  }
}
```

---

*Fin de la partie 2 sur 7. Il reste des parties : la rubrique 5 continue en partie 3.*
