# Carnet de souvenirs

Depuis le projet ville_3d, lancer res://succes/ville.tscn. F6 affiche ou range le carnet. Échap le range aussi. F2 ouvre l’atelier, page « Succès et souvenirs ». Les textes sont ceux du profil actif. La progression est commune aux protagonistes et aux parties de cette installation, dans user://souvenirs_v1.cfg.

Décrocher, examiner la tour puis le portail. Choisir la photo ou passer à la boutique pour les tickets. Refaire la mission dans une nouvelle partie avec l’autre fin pour atteindre 5/5. Les entrées acquises suivent leur ordre de découverte. Les cinq clés de textes.gd restent stables même si les titres changent.

Le lanceur inscrit la page avant la création de GameConfig. La scène principale seule ne le fait pas. Pour une intégration permanente, inscrire le module dans le registre commun avant toute lecture de profil et monter le panneau sur la ville existante. Enregistrer depuis une version sans ce module risque de supprimer les libellés personnalisés.

Test autonome avec Godot 4.8 depuis le dossier du projet

    godot --headless --quit-after 120 --script res://succes/test_succes.gd

Ajouter « -- --disque » pour vérifier aussi le remplacement du fichier dans un environnement où user:// est accessible. Le test utilise un nom temporaire distinct du carnet du joueur.

Le test ouvre aussi la ville avec un carnet en mémoire. Il vérifie F6, le premier succès pendant la lecture, Échap et la priorité de l’atelier F2. La création de la ville peut prendre quelques minutes.

Si un carnet existant contient une clé de succès inconnue ou une liste de format incompatible, les entrées reconnues restent consultables. Aucun nouveau succès ne sera enregistré avant le chargement d’un carnet compatible. Les doublons comptent une seule fois.
