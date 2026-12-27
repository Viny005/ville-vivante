# Chapitre d'Akwa : « Reprendre pied »

Tâche T-199, 27 décembre 2026. Première version, incomplète : voir le point de reprise à la fin.

> **Fiction originale.** Personnages et lieux inventés. **Aucune réplique n'a été relue par un habitant de Douala.** Les missions 2 et 3 n'ont pas encore été jouées dans le moteur.

C'est l'acte I des « Promesses de la ville » (`CAHIER_DES_CHARGES.md`), pas une campagne concurrente. Merveil a laissé le choix de l'histoire et demande une histoire principale, des missions secondaires et du jeu libre.

## Qui, et quel problème

**Maya** (premier protagoniste, nom modifiable dans F2) revient à Douala après des années à Bafoussam, où elle tenait les comptes d'une boutique. Elle descend du car avec un sac et peu d'argent. Béa, couturière à Akwa et amie de la famille, lui a trouvé une chambre dans la cour où elle a son atelier.

**Le problème du jour :** un homme a visité la chambre le matin et propose six mois d'avance. La mère Odile, qui gère la cour, veut la réponse de Maya avant la nuit. Pour garder la chambre, Maya doit aider Béa, qui a deux costumes de scène à livrer le soir même.

**Ce qui ouvre la suite :** l'homme n'a pas regardé la chambre. Il mesurait la cour. Tout l'enjeu de la campagne, l'avenir de cette cour, commence là.

## Les trois missions

| | Actions | Choix du joueur | Ce qui change |
|---|---|---|---|
| 1. « Je suis devant. » (existe) | Guider une cliente perdue, vérifier le portail | Corriger les tickets ou envoyer une photo | Rencontre de Béa, Lise et Samuel ; la chambre est convoitée |
| 2. Deux costumes pour ce soir | Voir Béa, prendre son enveloppe, chercher des fermetures, payer, rapporter | Négocier sa part ou non ; blanches chez Louise ou noires chez Claudine, vendeuse ambulante | Béa se remet à coudre ; la couleur choisie est gardée |
| 3. Avant la nuit (dès 15 h 30) | Trouver comment coudre sans courant, livrer Lise, parler à la mère Odile, prendre la clé | Machine à pédale de Paul, ou rallonge d'Isaac et groupe de Sylvie ; payer par parts ou tenir les comptes de la cour | Une chambre, un engagement à tenir, la suite de l'histoire |

Textes proposés pour la mission 1, sans changer ses étapes :

- Appel : « Tu es bien arrivée ? Ta chambre, on en parle vite. Mais une cliente tourne devant la mauvaise porte. Tu m'aides à la guider ? »
- Question finale : « La cliente est là. Samuel te glisse que quelqu'un a visité ta chambre ce matin. Et Béa ne veut plus de clientes perdues. Que proposes-tu ? »

## Refus, reprise, manque d'argent

- **Refus :** « Plus tard » laisse l'appel dans le carnet. Aucun compte à rebours, aucun échec définitif. Si Maya attend le lendemain, la mère Odile attend aussi.
- **Manque d'argent :** l'enveloppe de Béa ne suffit pas chez Louise, qui note le reste dans son cahier. Pour la chambre, tenir les comptes ne demande aucun argent.
- **Reprise :** chaque étape est gardée par le moteur de la PR 15. Le raccord à la sauvegarde reste à ChatGPT (T-189).

**Montants à fixer par ChatGPT**, à zéro dans l'annexe : récompenses des missions 2 et 3, supplément de « ma part », contenu de l'enveloppe, part versée pour la chambre. La récompense de la mission 1 ne change pas.

## Personnages

Nouveaux passants à placer : Béa, Samuel, Lise, Louise, la mère Odile. Déjà dans la rue : Claudine, Paul, Isaac, Sylvie. Idriss et Nadia restent jouables ; leur rôle dans l'histoire est à écrire.

Merveil veut que chacun ait ses langues (français, anglais, camfranglais, pidgin, une ou plusieurs). **À faire :** les répliques de l'annexe sont toutes en français.

## Ce que le moteur ne sait pas encore faire (pour T-190)

1. Réserver la mission 1 au premier protagoniste : aujourd'hui n'importe lequel peut l'accepter.
2. Débiter un vrai achat : l'enveloppe le remplace en attendant le portefeuille.
3. Déclencher la coupure de courant avec la mission 3. L'appel parle seulement de la cour, pour rester vrai sans elle.
4. Retirer « Chambre et cour » des clés de départ de Maya, puisqu'elle gagne la clé à la fin.
5. Faire passer du temps pendant la couture, et montrer les costumes finis.
6. Parler à un autre protagoniste comme à un passant.

## Ce qui vient de la vie réelle

| Constat | Usage | Source |
|---|---|---|
| À Douala, des bailleurs demandent plusieurs mois d'avance, parfois six ou douze ; la pratique est contestée | L'offre concurrente | [Africanews, 2018](https://www.africanews.com/2018/06/26/cameroon-high-rent-advance-crippling-young-working-youths/), [Cameroon Tribune, 2019](https://cameroon-tribune.cm/article.html/27505/fr.html/details_2) |
| En novembre 2026, les coupures font reporter des commandes et perdre des clients aux artisans | La machine arrêtée | [KOACI, 24/11/2026](https://www.koaci.com/article/2026/11/24/afrique/societe/cameroun-penurie-delectricite-les-petits-metiers-a-lepreuve-des-coupures-intempestives_202976.html), qui ne cite pas les couturiers |
| Au marché central, beaucoup de couturiers travaillent sur d'anciennes machines à pédale | La solution de Paul | [La Plume de l'Aigle, 2022](https://laplumedelaigle.com/marche-central-de-douala-immersion-dans-le-business-du-rafistolage-des-vetements/) |

Inventés, sans source : la cour, la troupe, le crédit chez Louise, les emplacements des commerces (T-198 doit les vérifier). Aucune vidéo n'a été regardée.

## Annexe : missions 2 et 3, au format de la PR 15

Pour F2 (`reglages/missions.gd`, `passants.gd`, `objets.gd`). Placer ces missions avant « L'objet égaré », pour qu'elles sonnent en premier.

```json
{
 "passants_a_ajouter": [
  {
   "id": "bea",
   "nom": "Béa",
   "modele": "passante_estelle",
   "trottoir": "est",
   "cote": "facades",
   "debut": 9.0,
   "fin": 9.0,
   "reponse": "Bonjour ! Si c'est pour une retouche, il faut attendre un peu.",
   "haut": "#c97d58",
   "bas": "#333b47",
   "peau": "#68432f",
   "bassine": false
  },
  {
   "id": "samuel",
   "nom": "Samuel",
   "modele": "passant_armand",
   "trottoir": "est",
   "cote": "chaussee",
   "debut": 11.5,
   "fin": 11.5,
   "reponse": "Bonjour. L'escalier, c'est derrière moi.",
   "haut": "#548476",
   "bas": "#353a32",
   "peau": "#68432f",
   "bassine": false
  },
  {
   "id": "louise",
   "nom": "Louise",
   "modele": "ngo_vendeuse",
   "trottoir": "ouest",
   "cote": "facades",
   "debut": 30.0,
   "fin": 30.0,
   "reponse": "Bonjour, entre voir. Regarder ne coûte rien.",
   "haut": "#b4b085",
   "bas": "#44484b",
   "peau": "#68432f",
   "bassine": false
  },
  {
   "id": "lise",
   "nom": "Lise",
   "modele": "passante_sandrine",
   "trottoir": "ouest",
   "cote": "facades",
   "debut": -30.0,
   "fin": -30.0,
   "reponse": "Salut ! Cette fois, je suis devant la bonne porte.",
   "haut": "#8d687b",
   "bas": "#3d4850",
   "peau": "#68432f",
   "bassine": false
  },
  {
   "id": "odile",
   "nom": "La mère Odile",
   "modele": "ngo_vendeuse",
   "trottoir": "est",
   "cote": "facades",
   "debut": 13.5,
   "fin": 13.5,
   "reponse": "Bonjour, mon enfant. On salue d'abord, c'est bien.",
   "haut": "#806f5d",
   "bas": "#4b413b",
   "peau": "#68432f",
   "bassine": false
  }
 ],
 "objets_a_ajouter": [
  {
   "id": "argent_bea",
   "nom": "Enveloppe de Béa",
   "forme": "enveloppe",
   "etat": "L'argent des fermetures",
   "texte": "Ce n'est pas ton argent. Béa a noté la somme.",
   "poids": 0.05,
   "depart": "nulle_part",
   "donner": false,
   "trottoir": "est",
   "cote": "facades",
   "z": 0.0
  },
  {
   "id": "glissieres_blanches",
   "nom": "Fermetures blanches",
   "forme": "colis",
   "etat": "Un petit sachet de Louise",
   "texte": "Pas la couleur prévue, mais elles sont là.",
   "poids": 0.2,
   "depart": "nulle_part",
   "donner": false,
   "trottoir": "est",
   "cote": "facades",
   "z": 0.0
  },
  {
   "id": "glissieres_noires",
   "nom": "Fermetures noires",
   "forme": "colis",
   "etat": "Achetées à Claudine",
   "texte": "La couleur demandée par la troupe.",
   "poids": 0.2,
   "depart": "nulle_part",
   "donner": false,
   "trottoir": "est",
   "cote": "facades",
   "z": 0.0
  },
  {
   "id": "costumes_epingles",
   "nom": "Costumes épinglés",
   "forme": "colis",
   "etat": "Deux costumes à finir",
   "texte": "Les épingles tiennent encore. Ne pas courir avec.",
   "poids": 1.6,
   "depart": "nulle_part",
   "donner": false,
   "trottoir": "est",
   "cote": "facades",
   "z": 0.0
  },
  {
   "id": "costumes_finis",
   "nom": "Costumes finis",
   "forme": "colis",
   "etat": "Deux costumes de scène",
   "texte": "Pour Lise, devant la tour bleue.",
   "poids": 1.6,
   "depart": "nulle_part",
   "donner": false,
   "trottoir": "est",
   "cote": "facades",
   "z": 0.0
  },
  {
   "id": "rallonge",
   "nom": "Rallonge d'Isaac",
   "forme": "colis",
   "etat": "À rendre ce soir",
   "texte": "Isaac veut la revoir avec sa prise.",
   "poids": 0.8,
   "depart": "nulle_part",
   "donner": false,
   "trottoir": "est",
   "cote": "facades",
   "z": 0.0
  },
  {
   "id": "cle_chambre",
   "nom": "Clé de la chambre",
   "forme": "cles",
   "etat": "La chambre de la cour",
   "texte": "Il faut tirer la porte en tournant.",
   "poids": 0.05,
   "depart": "nulle_part",
   "donner": false,
   "trottoir": "est",
   "cote": "facades",
   "z": 0.0
  }
 ],
 "missions": [
  {
   "id": "promesse_fermetures",
   "titre": "Deux costumes pour ce soir",
   "active": true,
   "contact": "Béa",
   "qui": "0",
   "apres": "origine",
   "jours": [
    0,
    1,
    2,
    3,
    4,
    5,
    6
   ],
   "debut": 480,
   "fin": 1140,
   "appel": "Il me faut deux costumes prêts ce soir, et je n'ai plus une seule fermeture. Passe me voir au portail, je t'explique.",
   "manque": "Appel manqué de Béa. Elle attend toujours ses fermetures.",
   "recompense": 0,
   "rayon": 2.4,
   "texte_fin": "Béa s'est remise à coudre. Pour la chambre, la mère Odile veut ta réponse ce soir.",
   "etapes": [
    {
     "id": "commande",
     "but": "Voir Béa au portail",
     "message": "Je suis en bas, à côté de Samuel.",
     "personne": "bea",
     "trottoir": "est",
     "cote": "facades",
     "z": 0.0,
     "recoit": "argent_bea",
     "donne": "",
     "replique": "Huit costumes, dont deux pour ce soir. Et toi, la mère Odile veut ta réponse avant la nuit. On s'aide ?",
     "question": "Tu vas m'acheter les fermetures ? Noires, si possible.",
     "suite": "suivante",
     "choix": [
      {
       "id": "tout_de_suite",
       "texte": "J'y vais tout de suite",
       "resultat": "Merci ! Va chez Louise, en face, un peu plus bas.",
       "suite": "mercerie",
       "bonus": 0
      },
      {
       "id": "ma_part",
       "texte": "J'y vais, mais on parle de ma part",
       "resultat": "Toi aussi ! Bon. Un petit plus si tout est prêt ce soir. Va chez Louise, en face, un peu plus bas.",
       "suite": "mercerie",
       "bonus": 0
      }
     ]
    },
    {
     "id": "mercerie",
     "but": "Demander des fermetures à Louise",
     "message": "Chez Louise, sur le trottoir d'en face, un peu plus bas.",
     "personne": "louise",
     "trottoir": "est",
     "cote": "facades",
     "z": 0.0,
     "recoit": "",
     "donne": "",
     "replique": "Les noires ? Finies depuis samedi. J'ai des blanches. Sinon Claudine en vend dans sa bassine, si tu la trouves.",
     "question": "Alors, Louise en a ?",
     "suite": "suivante",
     "choix": [
      {
       "id": "blanches",
       "texte": "Il y a des blanches, je les prends",
       "resultat": "Blanches... Bon, prends. Je trouverai une idée.",
       "suite": "payer",
       "bonus": 0
      },
      {
       "id": "noires",
       "texte": "Je cherche Claudine, elle a des noires",
       "resultat": "Elle marche vers la tour bleue, à cette heure. Ne la rate pas.",
       "suite": "ambulante",
       "bonus": 0
      }
     ]
    },
    {
     "id": "payer",
     "but": "Payer Louise",
     "message": "Règle Louise avec l'enveloppe.",
     "personne": "louise",
     "trottoir": "est",
     "cote": "facades",
     "z": 0.0,
     "recoit": "glissieres_blanches",
     "donne": "argent_bea",
     "replique": "Il manque un peu. C'est pour Béa ? J'écris dans le cahier, elle passera demain.",
     "question": "",
     "suite": "suivante",
     "choix": []
    },
    {
     "id": "rendre_blanches",
     "but": "Apporter les fermetures à Béa",
     "message": "Je suis toujours au portail.",
     "personne": "bea",
     "trottoir": "est",
     "cote": "facades",
     "z": 0.0,
     "recoit": "",
     "donne": "glissieres_blanches",
     "replique": "Du blanc sur du noir... On dira que c'est le style. Donne, je commence.",
     "question": "",
     "suite": "fin",
     "choix": []
    },
    {
     "id": "ambulante",
     "but": "Trouver Claudine et sa bassine",
     "message": "Claudine porte une bassine sur la tête, du côté de la tour bleue.",
     "personne": "claudine",
     "trottoir": "est",
     "cote": "facades",
     "z": 0.0,
     "recoit": "glissieres_noires",
     "donne": "argent_bea",
     "replique": "Des noires, oui. Essaie d'abord la glissière. Tu paies après.",
     "question": "",
     "suite": "suivante",
     "choix": []
    },
    {
     "id": "rendre_noires",
     "but": "Apporter les fermetures à Béa",
     "message": "Je suis toujours au portail.",
     "personne": "bea",
     "trottoir": "est",
     "cote": "facades",
     "z": 0.0,
     "recoit": "",
     "donne": "glissieres_noires",
     "replique": "Noires ! Tu as marché pour ça, hein ? Tes chaussures me l'ont dit avant toi.",
     "question": "",
     "suite": "fin",
     "choix": []
    }
   ]
  },
  {
   "id": "promesse_chambre",
   "titre": "Avant la nuit",
   "active": true,
   "contact": "Béa",
   "qui": "0",
   "apres": "promesse_fermetures",
   "jours": [
    0,
    1,
    2,
    3,
    4,
    5,
    6
   ],
   "debut": 930,
   "fin": 1260,
   "appel": "Le courant est parti dans la cour, et ma machine avec. Les deux costumes sont presque finis. Viens vite, on va trouver.",
   "manque": "Appel manqué de Béa. Les costumes attendent, et la mère Odile aussi.",
   "recompense": 0,
   "rayon": 2.4,
   "texte_fin": "Tu as une chambre à Akwa. Reste à savoir qui veut la cour, et pourquoi.",
   "etapes": [
    {
     "id": "atelier",
     "but": "Rejoindre Béa au portail",
     "message": "Je suis au portail, avec les costumes sur le bras.",
     "personne": "bea",
     "trottoir": "est",
     "cote": "facades",
     "z": 0.0,
     "recoit": "costumes_epingles",
     "donne": "",
     "replique": "Tout est épinglé. Il reste dix minutes de machine. Mais il me faut une machine qui marche !",
     "question": "Le père Paul coud à la pédale. Sylvie a un groupe à la boutique, mais il faut une rallonge. On fait comment ?",
     "suite": "suivante",
     "choix": [
      {
       "id": "pedale",
       "texte": "Je vais voir le père Paul",
       "resultat": "Il est assis devant le snack, en face. Salue-le bien, c'est lui qui m'a appris.",
       "suite": "paul",
       "bonus": 0
      },
      {
       "id": "groupe",
       "texte": "Je trouve une rallonge pour Sylvie",
       "resultat": "Demande à Isaac, vers la boulangerie. Il en a toujours une.",
       "suite": "isaac",
       "bonus": 0
      }
     ]
    },
    {
     "id": "paul",
     "but": "Faire coudre les costumes par Paul",
     "message": "Le père Paul est assis en face, près de Nadine.",
     "personne": "paul",
     "trottoir": "est",
     "cote": "facades",
     "z": 0.0,
     "recoit": "costumes_finis",
     "donne": "costumes_epingles",
     "replique": "La pédale ne connaît pas le délestage. Donne. Et dis à Béa que sa couture est droite, maintenant.",
     "question": "",
     "suite": "livrer",
     "choix": []
    },
    {
     "id": "isaac",
     "but": "Emprunter la rallonge d'Isaac",
     "message": "Isaac est en face, entre la boulangerie et les pièces détachées.",
     "personne": "isaac",
     "trottoir": "est",
     "cote": "facades",
     "z": 0.0,
     "recoit": "rallonge",
     "donne": "",
     "replique": "Prends, mais elle revient ce soir. La dernière, on me l'a rendue sans la prise.",
     "question": "",
     "suite": "suivante",
     "choix": []
    },
    {
     "id": "sylvie",
     "but": "Brancher la machine chez Sylvie",
     "message": "Je descends avec la machine. Retrouve-moi chez Sylvie, à la boutique.",
     "personne": "sylvie",
     "trottoir": "est",
     "cote": "facades",
     "z": 0.0,
     "recoit": "costumes_finis",
     "donne": "costumes_epingles",
     "replique": "Branchez là, près des chargeurs. Et moi, qui me fait ma robe de dimanche ?",
     "question": "",
     "suite": "suivante",
     "choix": []
    },
    {
     "id": "rendre",
     "but": "Rendre la rallonge à Isaac",
     "message": "Isaac attend sa rallonge. Ne le fais pas courir.",
     "personne": "isaac",
     "trottoir": "est",
     "cote": "facades",
     "z": 0.0,
     "recoit": "",
     "donne": "rallonge",
     "replique": "Avec la prise ! Toi, je te prête encore.",
     "question": "",
     "suite": "suivante",
     "choix": []
    },
    {
     "id": "livrer",
     "but": "Porter les costumes à Lise",
     "message": "Lise est devant la tour bleue. Elle répète ce soir.",
     "personne": "lise",
     "trottoir": "est",
     "cote": "facades",
     "z": 0.0,
     "recoit": "",
     "donne": "costumes_finis",
     "replique": "Deux, et bien droits ! Les six autres, c'est toujours pour vendredi. Dis-le à Béa avant qu'elle respire.",
     "question": "",
     "suite": "suivante",
     "choix": []
    },
    {
     "id": "chambre",
     "but": "Parler à la mère Odile",
     "message": "La mère Odile est près du portail. Vas-y, je t'ai déjà annoncée.",
     "personne": "odile",
     "trottoir": "est",
     "cote": "facades",
     "z": 0.0,
     "recoit": "",
     "donne": "",
     "replique": "Béa m'a parlé de toi. Le monsieur de ce matin propose six mois d'avance. Toi, tu proposes quoi ?",
     "question": "Dis-lui ce que tu peux tenir. Pas plus.",
     "suite": "suivante",
     "choix": [
      {
       "id": "acompte",
       "texte": "Une part ce soir, le reste chaque mois",
       "resultat": "Elle a dit oui ! Elle a écrit la date dans son cahier. Elle n'oublie jamais une date.",
       "suite": "cle",
       "bonus": 0
      },
      {
       "id": "cahier",
       "texte": "Je tiens les comptes de la cour",
       "resultat": "Elle a dit oui ! Son cahier a trois ans de retard. Assia, hein.",
       "suite": "cle",
       "bonus": 0
      }
     ]
    },
    {
     "id": "cle",
     "but": "Prendre la clé auprès de Samuel",
     "message": "Samuel garde la clé. Va avant qu'elle change d'avis.",
     "personne": "samuel",
     "trottoir": "est",
     "cote": "facades",
     "z": 0.0,
     "recoit": "cle_chambre",
     "donne": "",
     "replique": "Tire la porte en tournant. Le monsieur de ce matin, lui, n'a pas regardé la chambre. Il mesurait la cour.",
     "question": "",
     "suite": "fin",
     "choix": []
    }
   ]
  }
 ]
}
```

## Point de reprise

Travail mis en pause par Merveil le 27 décembre 2026 au matin.

1. Jouer l'annexe dans le jeu, sur la branche de la PR 15. Le script `essai_chapitre.gd` est écrit (dossier du projet `chapitre-akwa/`), mais son premier lancement a été arrêté sans donner de résultat.
2. Donner ses langues à chaque personnage, selon `PARLER_DOUALA.md` (PR 50), puis reprendre les répliques.
3. Lire les précisions données de vive voix par Merveil ce matin, puis écrire les missions secondaires, le jeu libre et les façons de gagner de l'argent, avec des gains selon la difficulté. Calculs à ChatGPT.
4. Montrer le Cameroun du soir : nuit, maquis, saison.
5. Ouvrir la PR et demander la relecture de ChatGPT.
