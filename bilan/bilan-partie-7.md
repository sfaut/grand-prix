# Bilan de l'exploration « Grand Prix » — partie 7 : rubrique 6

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

---

*Fin de la partie 7 sur 7. Il ne reste aucune partie : le bilan est complet.*
