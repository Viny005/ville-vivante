# Essai du jeu sous Windows avec une vraie manette (T-104)

**État : essai non fait.** Le passage du 27 décembre 2026 n'avait ni terminal, ni écran de jeu, ni manette. Ce document est la fiche à remplir. Il ne prouve encore rien sur le fonctionnement du jeu.

## Avant de commencer

Il faut une personne devant l'ordinateur, avec une manette. Un test automatique qui simule des boutons ne remplace pas cet essai.

Il faut aussi une version du jeu qui réunit :

| Élément | Où il se trouve | État le 27 décembre |
|---|---|---|
| Prise en charge de la manette | PR 15 (T-015), `21bcafb` | en attente de relecture |
| Fabrication de `VilleVivante.exe` | PR 26 (T-102) | tâche validée, fusion en attente |

La branche `claude-code/local` ne contient ni l'une ni l'autre : `world.gd` n'y associe que des touches du clavier. Un essai de manette sur cette branche échouerait forcément et n'apprendrait rien.

Version à essayer : un `.exe` fabriqué par GitHub depuis un commit qui contient les deux PR. À défaut, la PR 15 lancée avec Godot 4.8, en l'indiquant dans le rapport : le critère « sous Windows avec le `.exe` » reste alors à vérifier.

## Fiche de l'essai

| À noter | Valeur |
|---|---|
| Date et personne qui essaie | à remplir (prénom ou pseudonyme, le dépôt est public) |
| Commit exact et origine du fichier | à remplir |
| `.exe` ou Godot, avec la version | à remplir |
| Version de Windows (`winver`) | à remplir |
| Processeur, mémoire, carte graphique et pilote | à remplir |
| Écran : définition et mise à l'échelle | à remplir |
| Manette : marque, modèle, câble ou Bluetooth | à remplir |
| Autre logiciel de manette actif, comme Steam | à remplir |
| Qualité affichée dans F2 | à remplir |

Le Gestionnaire des tâches, onglet Performance, donne le processeur, la mémoire et la carte graphique. Ne pas publier le nom de l'ordinateur, le compte Windows ni un numéro de série.

## Déroulé

Compter les échecs sans les corriger pendant l'essai. Si Windows ou l'antivirus bloque le fichier, ne pas contourner le blocage : noter le message exact et s'arrêter.

Résultat possible : **réussi**, **échec** ou **non essayé**. Pour un échec, écrire ce qui se passe réellement.

### Démarrage

| N° | Action | Attendu | Résultat |
|---|---|---|---|
| 1 | Ouvrir le jeu, manette déjà branchée | La rue d'Akwa s'affiche, sans message d'erreur | non essayé |
| 2 | Ouvrir F2 et chercher les boutons de la rue | Les boutons sont affichés et réglables ; recopier la liste dans le rapport | non essayé |

### Rue, avec la manette seulement

| N° | Action | Attendu | Résultat |
|---|---|---|---|
| 3 | Lâcher les deux sticks 10 secondes | Ni le personnage ni la caméra ne bougent | non essayé |
| 4 | Marcher dans les quatre directions et en diagonale | Le personnage suit le stick | non essayé |
| 5 | Courir, puis relâcher | Il court, puis reprend la marche | non essayé |
| 6 | Tourner la caméra en marchant | Mouvement continu, sens correct, limites en haut et en bas | non essayé |
| 7 | Saluer un passant proche | Une réponse s'affiche | non essayé |
| 8 | Changer de protagoniste | La caméra et les commandes passent à l'autre personnage | non essayé |

### Téléphone, menus et atelier

| N° | Action | Attendu | Résultat |
|---|---|---|---|
| 9 | Ouvrir et ranger le téléphone | Le jeu continue pendant ce temps | non essayé |
| 10 | Accepter l'appel de mission, puis faire un choix | Une pression donne une seule action | non essayé |
| 11 | Ouvrir la carte, le carnet, Gens et Sac | Tout se parcourt et se ferme sans clavier ni souris | non essayé |
| 12 | Naviguer dans un menu | Le personnage ne marche pas derrière le menu | non essayé |
| 13 | Dans F2, changer un bouton, enregistrer, relancer le jeu | Le nouveau bouton marche encore ; l'ancien ne fait plus l'action | non essayé |

Avant l'étape 13, copier le profil F2 pour le remettre à la fin.

### Branchement et changement d'appareil

| N° | Action | Attendu | Résultat |
|---|---|---|---|
| 14 | Débrancher la manette en marchant | Le personnage s'arrête ; le clavier et la souris marchent | non essayé |
| 15 | La rebrancher | Elle marche sans relancer le jeu | non essayé |
| 16 | Passer sur une autre fenêtre avec un stick poussé, puis revenir | Le personnage ne continue pas seul au retour | non essayé |
| 17 | Lancer le jeu sans manette, puis la brancher | Elle est reconnue | non essayé |
| 18 | Jouer 15 minutes, puis quitter | Ni blocage ni fermeture inattendue | non essayé |

Ces attendus sont des propositions. Pour les boutons exacts, la liste affichée dans F2 fait foi.

## Captures

Prendre l'image avec `Win + Maj + S`, en gardant seulement la fenêtre du jeu. Aucune image créée ou retouchée. Trois au moins :

1. la rue pendant un déplacement à la manette ;
2. le téléphone ou un menu parcouru à la manette ;
3. la page F2 avec les boutons.

Une capture ne montre pas quel appareil est utilisé. Ajouter si possible une photo de la manette devant l'écran, sans visage ni information personnelle.

Ajouter ces images à la tâche, par exemple sous `docs/visuels/essai-windows-*.jpg` : ce chemin n'est pas encore réservé.

## Défauts constatés

Aucun relevé, puisque l'essai n'a pas eu lieu.

| Étape | Ce qui se passe | Se reproduit | Capture |
|---|---|---|---|
| à remplir | | | |

## Quand la tâche est-elle finie ?

- La fiche est remplie, avec le matériel et le commit exact.
- Chaque étape a un résultat réel ; une étape non essayée est expliquée.
- Les captures sont jointes.
- Chaque échec est transmis au responsable du code concerné.

Le rapport peut être terminé même si le jeu a des défauts : la tâche demande un essai fidèle, pas un essai sans échec.
