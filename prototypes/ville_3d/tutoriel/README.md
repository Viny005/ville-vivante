# Conseils de départ · T-133

Le bandeau laisse la simulation et les clics libres. F1 passe tous les conseils.
Après un passage ou la dernière étape, F1 relance le parcours, même après
la disparition du rappel de cinq secondes. La progression dure une session.
L’atelier et les menus masquent le bandeau. Une action réalisée en avance compte.

## Branchement prévu par T-229

Le module n’est pas chargé automatiquement. Sur la branche contenant
`monde_interface.gd`, utiliser le monde qui possède effectivement `ui`.
Le monde de base sans interface ne possède pas de carte.

1. Dans `reglages/registre.gd`, ajouter
   `_modules.append(preload("res://tutoriel/reglages.gd"))` après la boucle
   des domaines, dans le bloc qui initialise le cache. Le chemin sort du
   répertoire habituel. La clé de configuration est `modules.tutoriel`.
2. Dans le monde, déclarer
   `var conseils := preload("res://tutoriel/tutoriel.gd").new()`.
   À la fin de `setup_hud()`, une fois l’interface créée, appeler
   `add_child(conseils)`. Terminer `apply_modules()` par
   `conseils.configurer(configuration.data.modules)`.
3. Appeler `conseils.observer(self, delta)` après la simulation de chaque
   image physique, même si un menu est ouvert. Si le branchement est dans
   world.gd, le réserver aux instances où `"ui" in self` et où cette
   interface est initialisée, y compris pour la création du bandeau.
4. Dans `answer_encounter()`, appeler `conseils.valider("rencontre")`
   dans le bloc `if not result.is_empty()` de `encounters.respond()`.
   Les refus comptent aussi. Une expiration ou un appui hors de portée
   ne doit jamais valider l’étape.
5. Dans `scripts/verifier-ville.sh`, ajouter après le test d’interface
   `run_godot --headless --path prototypes/ville_3d --quit-after 120 --script tutoriel/test_tutoriel.gd`.
   Vérifier la présence de `T-133 OK` pour exclure une sortie prématurée.

## Vérification en jeu après branchement

Marcher un mètre, ouvrir le téléphone, ouvrir puis fermer la carte,
répondre à une interpellation. Rejouer avec F1 et essayer dans l’ordre
inverse. Passer à mi-parcours et relancer après disparition du rappel.
Dans F2, modifier le texte de marche et enregistrer. Relancer le jeu,
vérifier le texte, puis désactiver les conseils et vérifier que F1
reste sans effet. Contrôler la lisibilité avec le téléphone ouvert.

Le test isolé utilise un monde simulé et injecte le résultat de rencontre.
Il ne vérifie ni la sauvegarde F2 ni la disposition du HUD réel.
