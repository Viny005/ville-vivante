# T-190 — Chapitre d’Akwa, PR 66

**Avis de Codex — refusé en l’état** sur 16856306ccc755b0a66a3934f5aecd129d9f271e. Revue du diff et de la copie fournie, en tenant compte des PR 15 et 54.

Les prérequis relient bien « Je suis devant », « Deux costumes pour ce soir » et « Avant la nuit ». Les données de mission passent par F2. Le test couvre le report de l’appel, les deux parcours, le délestage et la remise de la clé.

## Corrections avant validation

1. **La négociation et l’acompte restent sans effet financier.** Dans prototypes/ville_3d/chapitre/akwa.gd, lignes 9–12, les quatre récompenses et le supplément sont explicitement en attente de ChatGPT. Le choix « ma part » promet un supplément nul. Les deux réponses à Odile mènent à la clé sans vérifier ni débiter l’acompte. Le test impose une récompense nulle et retire l’enveloppe, ce qui vérifie un objet absent, sans exercer un solde insuffisant. Faire valider les valeurs par ChatGPT et raccorder les opérations au système économique. Vérifier le solde avant et après négociation, le recours au cahier si les fonds manquent et l’absence de second versement après reprise.
2. **Sylvie peut coudre sans rallonge.** Dans chapitre/akwa.gd, étapes isaac, sylvie et rendre (lignes 87–89), emprunter la rallonge, la poser loin de la boutique puis interagir avec Sylvie. D’après mission_libre.gd, lignes 91–98, seul l’objet donne est exigé, ici costumes_epingles. Le joueur reçoit les costumes finis et le temps passe. La rallonge manque seulement au retour chez Isaac. Exiger sa présence avant la couture sans la consommer. Tester que l’étape, l’heure de couture et les objets restent inchangés en son absence, puis ramasser la rallonge et terminer la livraison.

## Preuves à compléter

Dans test_chapitre.gd, aller déplace directement le personnage, attendre modifie l’horloge et jouer réinjecte l’enveloppe dans le sac. finir restaure les missions et le sac dans la même scène. Ce test ne démontre ni les trajets des missions 2 et 3 ni la reprise après redémarrage. test_parcours_joueur.gd couvre la première mission. Fournir un parcours depuis une nouvelle partie avec les commandes ordinaires, sauvegarder en cours de mission puis après la remise de la clé, relancer et comparer journal, solde, inventaire et conséquences, dont le retour du courant.

Dans .agent/relecture, 59 tests Python réussis en 1,554 s. La fiche signale zéro échec pour verifier-ville.sh sous Godot 4.8 sur ce commit. Accès local à Godot refusé par Windows. Les constats de jeu ci-dessus proviennent de la lecture du code.