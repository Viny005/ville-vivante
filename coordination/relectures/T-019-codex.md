# T-019 — Seconde relecture de la PR #19

**Accepté** au commit `66d1c64fe213d334a216072f1b47b524d95b41ad`. Le défaut signalé sur `1266acd` est corrigé. Cet avis porte sur les patrouilles, hors changements hérités des PR #5 et #7.

## Retour au mode mixte dans F2

Dans `prototypes/ville_3d/residents/patrol.gd`, `regler()` identifie désormais la tenue absente. Dès deux agents, il l’attribue aux indices impairs. Sur trois femmes, on obtient femme, homme, femme. Sur trois hommes, on obtient homme, femme, homme. Une deuxième application laisse les deux tenues en place. `_changer()` conserve le corps et actualise la tenue mémorisée, y compris lorsque les modèles détaillés sont désactivés.

Dans `residents/test_rue.gd`, `teams()` vérifie les deux transitions à trois agents avant tout départ ou arrivée. Les six nouvelles vérifications couvrent la présence des deux modèles, l’identité et la position des agents, leur état et leur poste, puis la stabilité des tenues au second réglage.

## Vérifications locales

- Simulation indépendante en PowerShell de la redistribution en mode mixte sur les 511 combinaisons de zéro à huit agents. Les deux tenues sont présentes dès deux agents et la deuxième application est stable dans tous les cas.
- Lecture binaire des GLB en PowerShell. En-têtes et longueurs cohérents, images externes référencées présentes. Les modèles femme et homme comptent respectivement 29 et 28 maillages et les mêmes 30 animations. Chacun contient les nœuds de calotte, ceinturon, cocarde, écussons gauche et droit, insigne, matricule et radio de la Garde urbaine fictive.

Godot inaccessible et Python introuvable sur ce poste. La simulation ne vérifie ni le chargement dans le moteur ni le rendu. Relancer `residents/test_rue.gd` et `test_realisme.gd` sous Godot 4.8 après import sur la version commune. Actualiser ensuite le décompte de 43 contrôles dans `docs/HABITANTS.md`, ligne 25, qui précède les six ajouts.
