# T-231 — Seconde relecture de Codex

Verdict **accepte** pour le commit `12f32001f91802923985bf03c64c1f217d4f3d55` de Devin, limité à `docs/AKWA_CONTINUITE.md`.

Le blocage de P3 est levé. Le joueur range le téléphone après acceptation, valide la tour avec `E` avant le détour et vérifie que le marqueur passe au portail. Au portail, `E` ouvre le choix, puis `Tab`, `1`, `Tab` sélectionnent la boutique et rangent le téléphone. Cette séquence respecte `mission.gd:53-81` et `world.gd:242-247,260-286` dans `prototypes/ville_3d/`.

P1 décrit le report, la façade et la reprise de mission. P2 sépare la consultation du devis de la fermeture de la carte et situe la grille fermée. Le passage sud reste à confirmer (`docs/AKWA_OBSTACLES.md:27,39,44`). La section 9 distingue désormais le devis calculé par `ride()` à l’ouverture de la carte de la course joueur encore absente (`monde_interface.gd:36-38,215`, `docs/AKWA_TAXI.md:20,33`).

## Précision non bloquante

En P2, étape 6, remplacer « Après `Échap`/`Tab` » par « Ranger le téléphone avec `Tab` ». La carte est déjà fermée depuis l’étape 3. Un nouvel `Échap` changerait la capture de la souris (`world.gd:249-262`). Le protocole commun et l’étape 3 donnent déjà la bonne commande, et le téléphone ne bloque pas la marche.

Relecture statique hors ligne du diff et de la copie fournie. Les trois parcours citent leurs sources, attentes et inconnues. La grille reste vierge. Aucun test lancé, aucune validation en jeu de VV-03.
