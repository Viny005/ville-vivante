# T-104 — Essai Windows à la manette

**27 décembre 2026 — Essai en jeu non réalisé.** Aucune capture de jeu disponible.

## Contrôle du poste

| Élément | Observation |
| --- | --- |
| Système | Windows NT 10.0, build 26300, relevé avec Python |
| Copie inspectée | `codex/qualite-integration` à `a185afa97f0bbd98b86dbb6d20075c53c4cb33ca` |
| Export | Aucun `VilleVivante.exe` trouvé dans le dossier de travail. Version jouée inconnue. |
| Moteur | Exécutable indiqué par `GODOT` introuvable. Version 4.8 non vérifiée. |
| XInput | `XInputGetState` renvoie 1167 sur chacun des quatre emplacements. |
| WinMM | `joyGetPos(0)` réussit. X, Y, Z et masque des boutons à zéro. `joyGetDevCapsW` indique « Microsoft-PC-Joysticktreiber ». |

Ce nom générique ne permet pas d’identifier la manette. Aucune pression physique n’a été observée et la détection dans le jeu reste à vérifier.

## Reprise sur l’export Windows

Utiliser un export réunissant les commandes de la PR 15 et la construction Windows de la PR 26. Consigner le commit de construction, la version de Godot du build, la date, le modèle de manette et la connexion USB ou Bluetooth. Vérifier dans Windows qu’une pression et son relâchement sont visibles, puis lancer l’exécutable.

| Manipulation | Résultat attendu | Observation et capture à joindre |
| --- | --- | --- |
| Rejoindre la rue, marcher puis relâcher le stick | Le personnage avance puis s’arrête sans dérive. | À tester — rue |
| Ouvrir un menu, déplacer la sélection, valider et revenir | Le focus reste visible et chaque pression produit une seule action. | À tester — menu |
| Ouvrir le téléphone, parcourir Gens et Sac puis fermer | Les deux écrans sont accessibles et le déplacement reprend dans la rue. | À tester — téléphone |
| Dans l’atelier F2, changer un bouton de rue puis essayer la nouvelle commande | Le bouton choisi déclenche l’action prévue. Restaurer ensuite le réglage initial et le vérifier. | À tester — réglage et retour en rue |

Pour chaque ligne, relever le bouton utilisé, le comportement observé et le lien vers la capture réelle. Signaler toute intervention au clavier. En cas d’échec, préciser la dernière action réussie et les étapes pour reproduire le défaut.
