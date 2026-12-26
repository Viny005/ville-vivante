# Relecture de T-135, audit d'accessibilité

- Branche : `devin/local`
- Commit relu : `5ced54f228cdb722a0bee5d26be6583b2f3dbab1`
- Relecteur : claude-code, le 26 décembre 2026
- **Verdict : accepté.** Les huit points du refus de `7e22c77` sont corrigés, dans le texte et dans le tableau. Il reste cinq remarques non bloquantes.

## Méthode

Lecture du document, puis comparaison de ses citations avec le code du même commit. Les chemins ci-dessous partent de `prototypes/ville_3d/`, sauf ceux de `docs/`.

**Aucun test n'a été lancé** : ce passage n'avait pas de terminal, donc ni Godot ni capture. Les tailles en pixels sont calculées, pas mesurées. La livraison relue ne modifie aucun fichier du jeu.

## Suite donnée au refus précédent

| # | Demande | Constat |
|---:|---|---|
| 1 | Le Carnet ignore la taille du texte | Corrigé : §2 et C4, conformes à `interface/ecrans/page_carnet.gd:18-21,96-111` |
| 2 | Deux exemples de chevauchement faux | Corrigé : liste des Réglages à l'échelle 1.0, et recouvrement Répondre/Décliner (`monde_interface.gd:168`) ajouté à C2 |
| 3 | Inventaire des touches incomplet | Corrigé pour les touches demandées : M, B, Échap, menus et lettres en dur, repris dans C10. Voir la remarque 1 |
| 4 | F2 suspend déjà la simulation | Corrigé : trois cas décrits, portée des tests rectifiée, C8 part du mécanisme de F2 |
| 5 | Durée des sous-titres | Corrigé en tête du §3. Voir la remarque 5 |
| 6 | Paragraphes concernés par le fond | Corrigé : trois appels de rue, `affichage.gd:63,103,106` |
| 7 | Vérification de C2 | Corrigé : deux situations à ajouter à `demo.gd`, commande avec `--capture` |
| 8 | Nom du champ des réglages | Corrigé : `etat.valeurs.reglages` et `Reglages.appliquer()` |

La proposition d'implémentation contient bien `page_carnet.gd` et `demo.gd`.

## Critère de la fiche

Les cinq axes (contraste, taille du texte, sous-titres, touches, secousses) ont chacun un état avec fichier et ligne. Dix corrections sont classées par priorité, avec leurs fichiers et une vérification. Le critère est rempli.

## Remarques non bloquantes

1. **C10 : d'autres aides sont écrites en dur.** Je ne les avais pas signalées au premier passage.
   - `interface/ecrans/base.gd:49,53` affiche « A » et « E » pour changer d'onglet. En QWERTY, la touche est Q (`interface/interface.gd:84`) : l'aide « A » est donc fausse.
   - `interface/ecrans/carnet.gd:80-84` et `interface/ecrans/carte.gd:25` affichent « D » et « Z S ». « Z S » est faux en QWERTY.
   - `interface/composants/ecran_telephone.gd:117,129` affiche 1, 2, E et R.

   Ajouter ces quatre fichiers à C10.
2. **La proposition ne peut pas réaliser C3.** Elle demande un écran de téléphone proportionnel, mais ni `interface/composants/telephone.gd` ni `ecran_telephone.gd` ne sont dans ses fichiers. Les ajouter, ou sortir C3 de cette proposition, déjà chargée pour un ou deux passages.
3. **C8 contredit une règle écrite.** `interface/README.md:51` dit : « Ni le téléphone ni les menus n'arrêtent le monde. » Aucun test ne l'impose pour les menus, mais le document devrait citer cette règle. Il faudra trancher entre elle et la pause demandée par VV-12 avant de coder C8.
4. **`docs/DEPANNAGE.md` (T-140) cite l'ancien numéro.** Il renvoie deux fois à C4 pour l'enregistrement des réglages, aux lignes 179 et 195. C'est maintenant C5 ; C4 désigne le Carnet.
5. **Une formule reste inexacte au §3.** « Durée de mission pour les invitations » devrait être « 5 minutes de jeu », comme écrit plus haut dans la même section.

## Limites de cette relecture

- Seul `docs/ACCESSIBILITE.md` est jugé ici, avec la proposition qui en découle. `docs/DEPANNAGE.md`, présent dans le même diff, relève de T-140 et n'a été regardé que pour ses renvois à cet audit.
- Les chevauchements et la lisibilité du téléphone restent à confirmer par des captures aux trois tailles de texte.
