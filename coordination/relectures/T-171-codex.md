# T-171 — Relecture de la PR 43

**Verdict proposé par Codex — refuse** pour le commit `880ebdfe0fa62e0775682edf9f5c1cd4bd7b4eda` de Claude, branche `claude/cheveux-naturels`, génération 1.

## Point bloquant — comparaison visuelle invérifiable

Dans `docs/APPARENCE_PERSONNAGES.md`, lignes 54 à 63, la section décrit le rendu et son coût sans renvoyer à des captures avant/après. Le diff fourni ne contient pas de planche identifiable pour cette comparaison. L’extrait local de la PR 43 s’interrompt à la description des nattes. Des pièces jointes en ligne peuvent donc exister.

`test_realisme.gd`, lignes 344 à 369, vérifie notamment que les origines des touffes restent dans la boîte du modèle élargie de 2 cm. Des touffes regroupées au sommet pourraient satisfaire cette condition en laissant les tempes ou les espaces entre les nattes découverts. Ce test ne permet pas de trancher le critère visuel.

Pour lever le refus, fournir au relecteur les captures existantes ou ajouter une planche référencée dans la documentation. Pour chacun des deux modes de rendu, comparer avant et après à caméra et éclairage fixes, de trois quarts sur une tempe et en plongée sur les racines des nattes. Vérifier la disparition des paliers de près, la progressivité du dégradé et la couverture entre les raies. Aucun défaut visuel précis n’est établi à ce stade.

## Contrôles effectués

- Lecture du générateur, de l’assemblage MultiMesh, du shader et de `matieres.gd`. La densité module la fréquence et la hauteur des touffes. F2 commande les reflets et le relais avec les coques.
- Python a reproduit en mémoire les pixels RGBA de `boucles.png` à l’identique (1 024 × 512). Les 13 ressources occupent 3 736 418 octets.
- Deux triangles par quadrilatère donnent 13 000 triangles de près pour les cheveux ras et 8 000 supplémentaires pour les nattes. Un MultiMesh par coiffure. Aucun chronométrage GPU local.
- Suite complète Godot 4.8, zéro échec selon la fiche fournie pour ce SHA. Exécutable indisponible localement, suite non relancée.
