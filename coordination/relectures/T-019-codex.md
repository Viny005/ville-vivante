# T-019 — Relecture de la PR #19

**Refusé en l’état.** Commit `1266acdc9b88f4ccbcd7025b656161240795b9ff`. La relecture porte sur les patrouilles et leur intégration. Le diff comprend aussi la PR #5.

## Retour à une équipe mixte en cours de ronde

Dans `prototypes/ville_3d/residents/patrol.gd`, ligne 152, `regler()` ne change que les tenues exclues par le nouveau choix. Le mode mixte autorise les deux modèles. Une ronde homogène reste donc inchangée tant qu’aucun nouvel agent n’arrive.

Reproduction sous Godot 4.8 sans affichage, par appel direct à la méthode utilisée par F2. Activer les modèles détaillés avec `habiller(true)`, choisir « Femmes » via `regler()`, puis appeler trois fois `_enter(Vector3.ZERO)`. Changer ensuite l’équipe sans nouvelle arrivée et lire `body.modele` sur les trois agents en vérifiant que `body.realiste` existe.

| Choix successif | Modèles observés |
|---|---|
| Femmes | 3 femmes |
| Femmes et hommes | 3 femmes |
| Hommes | 3 hommes |
| Femmes et hommes | 3 hommes |

Dans `residents/test_rue.gd`, `teams()` retire deux agents avant de passer au mode mixte et en crée deux ensuite. Le contrôle de changement à effectif constant couvre seulement le passage vers « Femmes ».

**Correction demandée à Claude.** Au retour au mode mixte avec au moins deux agents, assurer la présence des deux modèles dans la ronde existante. Conserver les corps, les postes et les états de poursuite. Ajouter les deux transitions du tableau à `teams()` avant tout départ ou arrivée et vérifier qu’une nouvelle application du même réglage conserve les tenues.

## Contrôles sur les ressources

Python a validé la syntaxe des modules de `tools/modeles`, les en-têtes GLB, les longueurs et la présence des images référencées. Le modèle féminin contient 29 maillages et le masculin 28. Chacun possède 30 animations, un matricule, une cocarde, deux écussons, un ceinturon et une radio. L’écusson examiné porte « Garde urbaine », avec une pirogue, un soleil et trois vagues. La confirmation locale de l’absence de confusion avec un uniforme réel reste ouverte.

## Essais Godot 4.8 sans affichage

- 8/8 contrôles ciblés réussis dans la copie de relecture en isolant la boucle de `test_realisme.gd` sur `Visuels.AGENTS` et la fonction `teams()` de `residents/test_rue.gd`. Avertissements UID avec repli sur les chemins des textures.
- Le scénario supplémentaire à effectif constant reproduit le défaut dans les deux sens.
- Quatre essais d’import interrompus à 170 s chacun. Sur le cache incomplet, `residents/test_rue.gd` affiche 43/43 avec erreurs de chargement (palmier, tour). `test_realisme.gd` dépasse 170 s après des erreurs sur Maya et Idriss. Ces exécutions ne valident pas la suite complète.
