# T-171 — Seconde relecture de la PR 43

**Verdict Codex — accepte** le commit `3612535b0503042e55a72e8ffdf8ab855c4e326c` de Claude sur `claude/cheveux-naturels`, génération 1.

Le refus précédent portait sur l’absence de comparaison vérifiable. Entre `880ebdf` et ce commit, Git confirme que seuls la planche et sept lignes de documentation ont été ajoutées. Les captures « après » de `880ebdf` correspondent donc toujours au code et aux ressources examinés.

## Comparaison visuelle

La planche `docs/visuels/personnages-vehicules/cheveux-avant-apres.jpg`, référencée dans `docs/APPARENCE_PERSONNAGES.md` dès la ligne 56, compare cinq vues à cadrage constant. J’ai comparé les lignes 1 et 2 pour Compatibility, puis 3 et 4 pour Forward+.

- Colonnes 1 à 3, le contour des cheveux courts est continu, sans palier apparent. Les boucles se raréfient sur la tempe et le front. Un reflet de peau subsiste à la lisière, surtout en plongée.
- Colonnes 4 et 5, les touffes garnissent les espaces autour des pieds des nattes de Maya et d’Estelle dans les deux modes. Les raies restent dégagées. En gros plan, certaines touffes paraissent isolées près du front, surtout en Compatibility. Réserve esthétique mineure à surveiller en mouvement.

## Vérifications et portée

- Python et Pillow ont décodé la planche de 2 430 × 1 944 pixels. Les 13 ressources de coiffure ont chacune un GLB correspondant et totalisent 3 736 418 octets.
- À deux triangles par touffe, les 6 500 touffes remplacent les 18 090 triangles annoncés des coques par 13 000 triangles de près. Les 4 000 touffes sous les nattes ajoutent 8 000 triangles. Un MultiMesh par coiffure. Le coût vérifié porte sur la géométrie et le stockage. Le temps GPU reste inconnu.
- `test_realisme.gd` contrôle notamment le rattachement à la tête, la distance de relais et les réglages F2. La fiche de la PR 43 rapporte zéro échec pour la suite complète Godot 4.8 sur ce SHA. Accès local à Godot refusé, suite non relancée.

Avis limité à T-171. L’intégration avec les dépendances reste à vérifier sur la version commune.
