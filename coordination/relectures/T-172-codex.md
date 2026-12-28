# T-172 — Nattes couchées — avis favorable

PR 44 de Claude, commit `53fddbf55ae4ca5f32b276932c9358c17bdda425`. Les deux réserves de la première revue sont levées.

La planche `docs/visuels/personnages-vehicules/nattes-avant-apres.jpg` montre Maya et Estelle en Compatibility et Forward+. Les arches au sommet ont disparu et les mèches frontales suivent les côtés du crâne sans masquer les yeux. Les captures après correction datent de `b1f6da3`. Depuis ce commit, seuls la documentation et les visuels ont changé.

## Comparaison avec T-171 (`3612535`)

Les cinq GLB fournis sont identiques aux fichiers du commit relu. Comparaison Python des descriptions de maillages, des indices et des attributs de sommets. Dans chaque fichier, seul le maillage suffixé `_nattes` diffère. Les 40 autres sont inchangés.

Écart entre les maxima Y des positions des nattes et du corps, en millimètres.

| Modèle | Avant | Après |
|---|---:|---:|
| Aïcha | 83,11 | 17,96 |
| Maya | 46,99 | 12,00 |
| Mireille | 50,83 | 17,29 |
| Estelle | 51,38 | 10,27 |
| Sandrine | 68,16 | 18,70 |

Le seuil de 32 mm ajouté à `test_realisme.gd` détecte les cinq anciens cas et accepte les cinq corrections. Il contrôle la hauteur uniquement. Le dégagement du visage a été vérifié visuellement sur les deux modèles illustrés. Dans `hair.py`, `braids()` dirige les mèches frontales vers l’arrière et écarte les points proches du visage.

Dans `.agent/relecture`, les 59 tests Python passent. La fiche de la PR 44 rapporte zéro échec pour la suite complète Godot 4.8 sur le SHA relu. Suite Godot non relancée localement.