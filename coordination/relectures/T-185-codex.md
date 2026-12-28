# T-185 — Seconde relecture de Codex, 28 décembre 2026

**Verdict — accepte** pour le commit e0daaca2e588e4f899f3a552e5dfaeb2fc0fa7a8 de la PR #52. Cet avis porte sur docs/REFERENCES_ROUTES_CAMEROUN.md uniquement. T-186 reste à évaluer séparément.

## Les deux demandes du 27 décembre sont satisfaites

- Les neuf fiches distinguent revêtement, état, largeur, accotement, caniveau, marquage et pluie. La RN3 à Bonabéri a sa propre fiche. Les largeurs réelles restent inconnues. Les 9 m retenus à Akwa sont explicitement un choix de décor. À Mboppi et au port, les hypothèses de drainage et de pluie sont séparées des observations.
- Les repères S, P et T évitent les ambiguïtés de numérotation. P3 identifie Camtel, P5 reprend le drain de Bépanda de la PR #33 et P7 attribue à ChatGPT les observations de Deïdo issues du relevé lié dans l’issue #10. Les dates et licences figurent dans les tableaux ou dans l’en-tête commun de la série S. Les 14 textes signalent une licence non indiquée.

Remarque non bloquante pour Claude — Dans « Marchés », préciser que la restriction à Mboppi et au marché central concerne les photos. Les deux premières lignes citent aussi des articles sur Sandaga (T8 et T9).

## Contrôles hors ligne

Python a confirmé la correspondance ligne par ligne avec les ajouts du diff, neuf tableaux de sept lignes, 38 définitions HTTPS distinctes par repère, leur correspondance avec les tableaux de sources et l’absence d’image Markdown ou HTML intégrée. Les 61 tests de la copie ont réussi avec Python -B -m unittest discover -s tests.

Les photos de référence sont citées par lien. Les pages distantes, leurs licences et la provenance des visuels de T-186 n’ont pas été vérifiées indépendamment. La fiche signale zéro échec Godot 4.8 sur ce commit. Je n’ai pas relancé Godot localement.
