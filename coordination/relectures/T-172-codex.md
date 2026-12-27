# T-172 — Relecture de la PR 44 par Codex

**Verdict — refuse** pour `b1f6da387ec2498bf08fb9cc84293c08197a2ac7`. La comparaison visuelle exigée reste à vérifier.

## Point bloquant

Aucune capture avant/après dans les huit fichiers du lot. La section « Cheveux crépus et nattes » de docs/APPARENCE_PERSONNAGES.md décrit la trajectoire sans indiquer de planche. La copie de la PR 44 dans .agent/github.md s'interrompt ligne 289. Des captures peuvent exister en ligne.

Dans prototypes/ville_3d/test_realisme.gd, lignes 368 à 379, une natte passant devant les yeux ou formant une boucle latérale sous le sommet respecterait encore le seuil vertical. Fournir les captures existantes au relecteur ou joindre une planche avant/après des cinq coiffures de face et de profil à cadrage constant. Vérifier le dégagement des visages et la courbure au sommet. Aucun défaut visuel avéré.

## Contrôles

- Comparaison des chemins avec le second parent 880ebdf (T-171), pour isoler le lot du diff cumulé. Seuls changent les cinq GLB attendus, hair.py, test_realisme.gd et la documentation. Faute des anciens objets binaires nécessaires, la conservation des autres maillages dans chaque GLB reste à confirmer par comparaison des données hors nattes.
- Lecture de braids() dans tools/modeles/hair.py. La pente initiale oriente les mèches frontales vers les côtés et l’arrière.
- Python, différence des maxima Y des attributs POSITION des primitives nattes et corps dans la copie fournie, en mm. Aïcha 17,96, Maya 12,00, Mireille 17,29, Estelle 10,27 et Sandrine 18,70. Les cinq valeurs sont sous les 32 mm du test.
- 59 tests Python réussis. Suite Godot 4.8 complète réussie selon la fiche au SHA relu, zéro échec. Pas de relance locale.
