# T-202 — Relecture de la PR 55 par Codex

**Verdict — refusé** sur `f6af61f3c74eac6079b3bd9ba9b28d5de0aeb73f`. Deux critères restent à couvrir. Les chemins ci-dessous partent de `prototypes/ville_3d/`.

## 1. La fiche ne donne ni les langues ni les niveaux

`residents/population.gd:119` construit la fiche et `residents/resident_sim.gd:52` la renvoie telle quelle. Le profil se calcule séparément dans `pricing.tongues.profile(id)`. Un lecteur de `sim.resident(id)` ne peut donc pas connaître les langues de cet habitant.

Exposer les quatre niveaux dans la fiche en réutilisant le calcul actuel. Tester le même identifiant avant et après avoir imposé dans F2 le profil anglais seul. Vérifier que la fiche et le dialogue utilisent les mêmes niveaux après reconfiguration.

## 2. La langue choisie se perd dans les échanges de rue

Dans `residents/resident_sim.gd:592`, la parole contient la clé, le texte et les valeurs. Dans `residents/street_cast.gd:261`, le salut rendu se réduit à une chaîne. Aux lignes 529–531, même si la réponse change de langue, la file _answer ne conserve que l’identifiant, le texte et le délai. Le consommateur ne peut pas retrouver la langue réellement utilisée, notamment si une traduction vide entraîne un retour au français.

Conserver la langue sur chaque réplique rendue, y compris les réactions et la réponse différée. Distinguer les gestes du français. Tester une alternance forcée entre deux bilingues, une traduction vide et deux interlocuteurs sans langue commune. Vérifier les champs de langue indépendamment du texte affiché.

## Contrôles et limites

Le diff montre un tirage par graine et identifiant, des parts estimatives configurables dans F2, un choix commun par aisance et des gestes pour le salut et le prix. Les tests de rue vérifient surtout le texte affiché.

Dans la copie fournie, 59 tests Python réussis. Windows a refusé le lancement de Godot avant import. La fiche rapporte zéro échec pour verifier-ville.sh sur ce commit. Les deux tests Godot de langues n’ont pas été reproduits localement. Le guide docs/PARLER_DOUALA.md référencé par la PR 50 est absent des deux arbres locaux. Sa conformité reste à vérifier.