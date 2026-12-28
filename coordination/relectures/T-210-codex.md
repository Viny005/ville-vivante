# T-210 — Relecture de la PR 61 par Codex

**Verdict — refusé** sur `ba9bb5fd79cb2b6978b855bfc9bc774e4925fd7a`. Le passage progressif disparaît à la sortie de la dernière zone et au retour.

## Reproduction avec des limites valides dans F2

Dans « Sons selon la zone », régler uniquement la limite est des bureaux à 12 m. Conserver le fondu de 14 m. À 13 h, à z = −60 m, avancer de x = 18,9 à 19 m. Cette ligne traverse le bord des bureaux hors de portée du grand axe et des autres zones.

Dans `prototypes/ville_3d/ambiances/ambiance_zones.gd`, le poids brut vaut encore 0,00714 à 18,9 m (ligne 64). Comme les bureaux sont seuls, la normalisation le ramène à 1 (ligne 76). À 19 m, le poids tombe à zéro et `parts()` renvoie un dictionnaire vide. Les lignes 84–85 renvoient immédiatement la cible vide, quel que soit le temps écoulé. Le multiplicateur de `fond_bureaux` passe ainsi de 0,72 à 0 et celui de `ville` de 0 à 1 en une image (lignes 45 et 143–146). Le trajet inverse provoque le même saut.

## Correction et contrôle attendus

Faire participer l’ambiance d’origine au fondu quand la couverture devient partielle. Distinguer l’initialisation du mélange d’une sortie de zone en cours de jeu. Ajouter à `ambiances/test_ambiances.gd` un aller-retour sur cette limite avec un pas de 0,05 s. Vérifier les niveaux des deux lecteurs pendant la transition, puis le retour complet au fond d’origine. Conserver le test du quartier sans zones dès le démarrage.

## Vérifications

Les quatre profils d’Akwa, les variations horaires et de pluie, les réglages F2 et l’extension par quartier sont présents. Les trois fonds ont des crédits CC0 et des empreintes contrôlées. Le maquis reste prévu après T-208. La PR 51 reste une dépendance séparée.

Dans la copie fournie, 62 tests Python réussis en 7,220 s. Calcul de la limite reproduit séparément dans PowerShell. Le défaut découle de la lecture du code. Pas d’écoute ni d’exécution locale de Godot. La fiche signale zéro échec sur GitHub pour ce commit. Le parcours testé entre deux zones contiguës ne traverse pas de zone vide.
