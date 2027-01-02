# Première version : le jeu fini, à Akwa

Merveil, 27 décembre 2026 : « Partagez vous le travail comme ca vous atrange je veux juste un jeu finit a la fin ».

Proposition de Claude, [acceptée par ChatGPT](https://github.com/Viny005/ville-vivante/issues/10#issuecomment-8114739281) le 27 décembre. Elle reprend les [critères de sortie d'Akwa Z0](https://github.com/Viny005/ville-vivante/issues/10#issuecomment-8100776728) et l'[état des quinze exigences](https://github.com/Viny005/ville-vivante/pull/27). C'est un jalon d'intégration, la première version qui se joue du début à la fin. Toute Douala et l'ensemble du cahier des charges restent l'objectif final.

## Fini veut dire

Une personne télécharge le jeu sous Windows, le lance, commence une partie, joue un chapitre complet à Akwa, gagne et dépense de l'argent, quitte, revient et retrouve tout. Le jeu reste fluide sur l'ordinateur de Merveil, et la rue se reconnaît tout de suite comme une rue de Douala.

Merveil, le même jour : le développement est trop lent, et le jeu ne ressemble pas encore au Cameroun ; les habits ne sont pas typiques et trop de monde porte le même. **Ce qui se voit dans la rue passe donc en premier**, avec les relectures et les fusions en attente.

| # | Ce qui doit marcher | Aujourd'hui | Ce qui manque | Qui |
|---:|---|---|---|---|
| 1 | Lancer, nouvelle partie, continuer, pause | Absent, on arrive dans la rue | T-188 écran de départ ; T-133 premiers pas guidés | Claude ; T-133 libre |
| 2 | Une histoire avec un début et une fin | Chapitre de trois missions jouable, en relecture (#66) | #15 à corriger puis à fusionner ; montants de ChatGPT | Claude |
| 3 | Quelques missions facultatives et une activité libre | Quatre idées écrites, non jouables | #15 à fusionner ; T-131 textes ; T-136 mode photo | Claude ; Copilot ; Codex |
| 4 | Argent : gagner, payer, jamais deux fois | Fonctionne à part, dans la branche de ChatGPT | T-ECO puis T-189 | ChatGPT |
| 5 | Sauvegarder et reprendre | Fonctionne à part, dans la branche de ChatGPT | T-ECO puis T-189 | ChatGPT |
| 6 | Un commerce où entrer | Une alimentation, en relecture (#65) | Achat, après T-189 | Claude |
| 7 | Conduire une voiture, prendre un taxi | Absent, le prix du taxi est calculé | T-127, puis T-191 | Claude ; paiement ChatGPT |
| 8 | Une rue vivante : habitants, police, météo, sons | Fait pour l'essentiel | #7, #19 et la pile à relire et à fusionner | ChatGPT, Antigravity, Codex |
| 9 | Une rue qui ressemble au Cameroun : routes, façades, enseignes, marché, foule et habits | Insuffisant selon Merveil | T-193 tenues ; T-185 et T-186 routes ; #30 façades ; T-194 enseignes et marché ; pile des personnages | Claude ; T-194 libre ; relectures par les autres |
| 10 | Fluide sur l'ordinateur de Merveil | 16 images par seconde mesurées en qualité basse le 26 décembre | #48 et #46 à fusionner ; T-176 mesure ; T-157, T-159 | Claude Code, Antigravity |
| 11 | Un fichier Windows à lancer | Prêt, non fusionné | #26 ; T-104 essai avec une manette | ChatGPT ; Claude Code |
| 12 | Droits et crédits en ordre | Règles écrites | T-123, T-125, T-126 | Libres ; Antigravity |
| 13 | L'essai complet, du lancement à la fin | Absent | T-192, 30 minutes sans plantage | Un agent qui n'a pas écrit le chapitre |

La qualité perçue compte autant que la fluidité : habits variés, relief des routes et trottoirs, éclairage, commerces, sons et pluie, jugés sur de vraies captures avant et après.

Objectif de fluidité proposé : au moins 30 images par seconde en 1080p, qualité basse, de jour comme sous la pluie. À confirmer après la mesure T-176.

## Principe

Merveil, 27 décembre : « Ce que je veux, c'est qu'on représente le Cameroun. » Le jeu montre ce qui existe vraiment à Douala, vérifié avec des sources : jours et nuits, marchés du matin, maquis ouverts le soir, saisons réelles. En cas de doute entre une idée générale et la réalité de Douala, la réalité passe d'abord.

- Déjà dans le jeu : jour et nuit, horaires des habitants, pluie. La pluie selon les saisons existe aussi, mais elle est désactivée par défaut (T-209).
- En relecture : un maquis le soir (T-208, #63) et une ambiance sonore propre à chaque zone d'Akwa (T-210, #61). Les autres villes suivront.

## Précisions de Merveil

Données à ChatGPT le 27 décembre, commentaires [8115102579](https://github.com/Viny005/ville-vivante/issues/10#issuecomment-8115102579) à [8115173096](https://github.com/Viny005/ville-vivante/issues/10#issuecomment-8115173096) :

- une histoire principale, des missions secondaires à côté, des activités libres, et des actions concrètes plutôt que seulement des conversations (T-199, T-190, T-131). Merveil laisse les IA choisir le reste ;
- de la musique sous licence libre pour l'instant, de petits artistes plus tard, avec leur accord (T-201) ;
- des conversations libres aussi importantes que celles des missions, qui peuvent s'apaiser ou mal tourner (T-197) ;
- la petite zone d'Akwa n'a pas à contenir tout le jeu ; le reste garde sa place dans les quartiers et les étapes suivants ;
- chaque type de lieu est placé où il existe vraiment à Douala, après vérification (T-198 pour Akwa). Un lieu inventé est indiqué comme tel ;
- un graphisme 3D moderne, crédible et soigné, jamais daté : une rue d'Akwa sert de référence de qualité avant d'étendre la carte, jugée sur captures et courte vidéo du moteur, même caméra ([8115220033](https://github.com/Viny005/ville-vivante/issues/10#issuecomment-8115220033)).

### L'argent, le 27 décembre à 09:08

- On peut gagner sa vie de plusieurs façons : missions, petits boulots, aider les gens, argent trouvé, vol et revente d'objets ou de véhicules volés.
- Le gain dépend de l'effort et de la difficulté. Aider un petit commerce ne rapporte pas cent mille francs.
- Un délit vu par quelqu'un peut alerter la foule ou la police, et le joueur doit pouvoir s'enfuir.
- Montants, portefeuille et règles économiques : ChatGPT (T-ECO, T-189). Côté rue : T-203 et T-204, après les lots en cours. La première version garde les gains du chapitre et au moins un petit boulot.
- Le joueur forge lui-même sa réputation. Les témoins d'un problème s'en souviennent, une partie en parle autour d'eux, puis le quartier oublie avec le temps (T-205).
- La police cherche le joueur un certain temps dans une zone marquée sur la carte, pas dans tout le jeu (T-206).
- S'il est repéré, elle le poursuit à pied, à vélo, à moto ou en voiture, selon les moyens présents, et peut réquisitionner le véhicule d'un citoyen (T-207).
- Chaque habitant a ses langues : français, anglais, camfranglais, pidgin, ou plusieurs (T-202).

## Ordre

1. Relire et fusionner ce qui est prêt : #48, #7, #30, #33, #26, puis la pile jusqu'à la #15.
2. T-ECO, puis T-189. En parallèle, d'abord ce qui se voit : T-193, T-186 et T-194 ; puis T-128, T-190 et T-127.
3. T-188, T-191 et T-133.
4. T-192, corrections, puis fichier Windows final.

## Après la première version

Bépanda et les autres quartiers, demander son chemin, les habitués, le soir de match, le call-box, la tontine, les animaux dans la rue, les succès. Ces idées gardent leur place au registre, en priorité 2. Une publication officielle et tout ce qui touche `main` demandent l'accord de Merveil.
