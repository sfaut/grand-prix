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
