# Ambiance sonore de Ville Vivante

Les dix enregistrements de `prototypes/ville_3d/sons/fichiers/` pèsent **1 585 522 octets** hors métadonnées Godot. Ils couvrent la rue, le marché, la foule, le moteur et le passage de moto-taxi, un klaxon, le coq, le chien, les insectes et la pluie forte. Les prises proviennent des aperçus publics de Freesound. Aucune ne vient de Douala.

Dans la version complète de référence (PR 51, `8e6c7099`), les **33 Ogg pèsent 2 972 970 octets**, dont ces dix remplacements et 23 sons de synthèse. Additionner les octets du registre une seule fois par chemin distinct. Les pistes du marché et de la ville combinent plusieurs sources.

## Contrôle avant diffusion

Le montage superpose les voix et utilise un filtrage automatique. L’écoute humaine des mixages finaux reste à faire. Écouter au casque chaque piste isolée, en priorité `marche.ogg`, `foule.ogg` et `ville.ogg`, y compris les raccords de boucle. Consigner le fichier, son empreinte, la date et les éventuels passages reconnaissables. Pour toute voix identifiable, documenter son autorisation ou remplacer le passage puis réécouter.

Après intégration du système sonore T-129, vérifier dans F2 « Sons et ambiance » les volumes de la rue et de la circulation. Tester le marché ouvert, une moto en mouvement, le klaxon, le coq à l’aube et le chien de nuit. Les remplacements gardent les noms et paramètres d’import de la PR 51.

Après chaque remontage, vérifier que les chemins du registre utilisent `/` sur tous les systèmes, que les anciennes fiches de synthèse ne référencent plus ces fichiers et que chaque source indique la taille et le SHA-256 du mixage final.

## Crédits à reprendre dans le jeu

- `marche` : « AMBTraf Ambience market hawker traffic near road BY SKY SOUND LIBRARY » par SFXAFRIK, https://freesound.org/people/SFXAFRIK/sounds/582962/, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), modifié
- `marche`, `foule` : « Market in Africa, in the small village of Diafarabé (Mali) » par felix.blume, https://freesound.org/people/felix.blume/sounds/173153/, CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/), modifié
- `ville` : « African Town : BAMAKO » par felix.blume, https://freesound.org/people/felix.blume/sounds/176385/, CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/), modifié
- `ville` : « traffic heavy dense close city big street center throaty mopeds horns Casablanca, Morocco MS » par kyles, https://freesound.org/people/kyles/sounds/451118/, CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/), modifié
- `moteur_moto` : « Jerry Honda 125 Kickstart & ride off » par 3bagbrew, https://freesound.org/people/3bagbrew/sounds/574322/, CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/), modifié
- `moto_passage` : « Passing motorcycle » par JanIsAGuy, https://freesound.org/people/JanIsAGuy/sounds/432804/, CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/), modifié
- `klaxon_1` : « car horn » par keweldog, https://freesound.org/people/keweldog/sounds/182474/, CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/), modifié
- `coq` : « Rooster Crow 3 » par BenjaminNelan, https://freesound.org/people/BenjaminNelan/sounds/435506/, CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/), modifié
- `chien` : « Dogs barking far with echo in a small village at night » par felix.blume, https://freesound.org/people/felix.blume/sounds/705299/, CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/), modifié
- `insectes` : « Night in Haiti: crickets, dogs, some sounds of the city far away » par felix.blume, https://freesound.org/people/felix.blume/sounds/395939/, CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/), modifié
- `pluie_forte` : « Rain on Corrugated Iron » par Benboncan, https://freesound.org/people/Benboncan/sounds/132823/, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), modifié
