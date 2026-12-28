# Démarches de rue et dépenses en FCFA

Le prototype reste isolé. Pour le raccorder, rendre demarche_rue.gd accessible dans le projet Godot ville_3d lors de l’intégration. Les deux projets ont des racines res:// distinctes.

1. Dans monde_interface.gd, conserver standing.quote pour l’affichage du carnet. Dans _demande, figer le protagoniste, le quartier, game_minute() et poche(player_index) au moment de la confirmation. Sérialiser les demandes jusqu’à la fin de l’écriture.
2. Exécuter standing.resolve sur une copie indépendante du monde, y compris police, population et simulation des souvenirs. Cette méthode modifie déjà ces trois systèmes. Ne jamais la lancer sur le monde actif avant validation.
3. Appeler Rue.preparer(depenses, player_index, solde, clock_anchor_minute, offre) avec l’offre résolue sur la copie. Un dictionnaire vide annule toute la copie. Le tarif et la durée viennent des règles existantes, y compris se_presenter sans argent. Aucun réglage supplémentaire.
4. Enregistrer ensemble les conséquences, les dépenses par protagoniste, la mission et la nouvelle ancre dans la sauvegarde du monde. Attendre la confirmation durable avant de publier la copie. En cas d’échec conserver le monde actif et le carnet ouvert. Remplacer les deux incréments actuels par les valeurs préparées. Puis rafraîchir la lumière et le HUD. Le champ argent sert au contrôle de l’affichage, sans second débit. Au chargement recalculer la poche depuis la mission et les dépenses.
5. Vérifier après redémarrage qu’une démarche payante change une seule poche et que le temps et la police correspondent au même instant. Simuler une panne avant publication puis une corruption du principal et vérifier le miroir avec la suite de f00958a.

Le SaveStore Python local conserve la version précédente dans .bak. Son état de mission à portefeuille unique ne suffit pas à persister la rue. Le test de panne Python vérifie uniquement la rotation locale. Le test Godot couvre la préparation en mémoire.

Depuis la racine du dépôt sous PowerShell

    python -B -X utf8 -m unittest tests.test_save_store prototypes.economie_prive.test_panne_rue
    & $env:GODOT --headless --quit-after 120 --path prototypes/economie_prive --script test_demarche_rue.gd
