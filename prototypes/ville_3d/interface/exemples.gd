extends RefCounted
## Données d'exemple de la visionneuse et des planches. Le jeu ne charge jamais ce fichier.
## Prix des trajets : calculés par residents/pricing.gd de jour, sources dans docs/TARIFS_ET_NEGOCIATION.md.
const CARNET := {
    "missions":[
        {"titre":"« Je suis devant. »","lieu":"Béa, Akwa","gain":1500,"suivie":true},
        {"titre":"Préparer l'expo artisanale","lieu":"Akwa, quand tu veux","gain":1500},
        {"titre":"Repas des voisins","lieu":"Deïdo, dimanche","gain":500},
        {"titre":"L'entretien d'un proche","lieu":"Bonanjo, lundi 09:00","gain":0},
        {"titre":"L'objet égaré","lieu":"New Bell","gain":1000}],
    "suivie":{"titre":"Béa et la cliente","etapes":[["Décrocher",true],["Trouver la tour vitrée",true],["Demander à Samuel, au portail noir",false],["Lui envoyer une photo ou refaire les tickets ?",false]],
        "note":"Lise cherche l'atelier. Elle dit « devant », mais devant quoi ?","croquis":true,"photo":"le portail noir"},
    "comptes":[["lun","Report",0,5000],["lun","Taxi Deïdo",-350,4650],["lun","Beignets haricots",-500,4150],["mar","Crédit téléphone",-500,3650],["mar","Nadia, course",1500,5150],["mer","Eau",-50,5100],["mer","Njangi",-2000,3100],["mer","Monnaie de Samuel",500,3600],["jeu","Taxi Akwa",-350,3250]],
    "dettes":[["Lise me doit",1000,false],["Je dois à Tonton, vendredi",2500,true]],
    "njangi":{"membres":8,"part":2000,"mon_tour":5,"passes":3}}
const GENS := [
    {"nom":"Toi","x":-277,"z":-553},
    {"nom":"Samuel","x":-620,"z":-980,"lien":2,"role":"Gardien, avenue King Akwa","ou":"Au portail noir jusqu'à 20:00","memoire":["Tu l'as salué ce matin.","Tu lui as rendu sa monnaie, 500 F."],
        "rumeur":"Il a entendu l'histoire du pare-brise. Il en a parlé à Lise et à Béa. Mama Odile le saura ce soir."},
    {"nom":"Béa","x":-420,"z":1500,"lien":3},{"nom":"Lise","x":380,"z":-1330,"lien":1},{"nom":"Nadia","x":1300,"z":-2050,"lien":3},
    {"nom":"Maya","x":2100,"z":-700,"lien":4},{"nom":"Mama Odile","x":900,"z":820,"lien":2},{"nom":"Tonton Ebelle","x":-1900,"z":-2450,"lien":4}]
const LIENS := {"fils":[[0,1,2],[0,2,3],[0,3,1],[0,4,3],[0,5,4],[0,6,2],[0,7,4],[1,2,1],[1,3,2],[1,6,1],[4,5,2],[2,6,2],[4,7,1]],"rumeur":[[1,3],[1,2],[1,6],[2,6]]}
const SAC := {"poids_course":12.0,"pres":"","objets":[
    {"id":"tickets","nom":"Tickets de Béa","etat":"5 tickets, adresse imprécise","poids":0.02,"forme":"tickets","texte":"« Je suis devant », dit la cliente. L'adresse du ticket ne nomme aucun repère.","usages":["Montrer à Samuel","Corriger au stylo"]},
    {"id":"telephone","nom":"Téléphone","etat":"Batterie 18 %, écran fêlé","poids":0.2,"forme":"telephone"},
    {"id":"batterie","nom":"Batterie de secours","etat":"À moitié pleine","poids":0.3,"forme":"batterie"},
    {"id":"eau","nom":"Eau","etat":"Encore 0,3 L","poids":0.4,"forme":"bouteille"},
    {"id":"torche","nom":"Torche","etat":"Pour les délestages","poids":0.25,"forme":"torche"},
    {"id":"cles","nom":"Clés","etat":"Chambre et cour","poids":0.05,"forme":"cles"},
    {"id":"avocats","nom":"Avocats","etat":"Mûrs, à manger aujourd'hui","poids":0.6,"forme":"avocats"},
    {"id":"bar","nom":"Bar du Wouri","etat":"Frais jusqu'à ce soir","poids":1.4,"forme":"poisson"},
    {"id":"carnet","nom":"Carnet","etat":"Missions et comptes","poids":0.2,"forme":"carnet"},
    {"id":"radio","nom":"Petite radio","etat":"Capte la FM","poids":0.9,"forme":"radio"},
    {"id":"monnaie","nom":"Monnaie","etat":"250 F en pièces","poids":0.05,"forme":"monnaie"}]}
const TRAJET := {"itineraire":"akwa_bonapriso","arrivee":"Atelier de Béa","detail":"Bonapriso, 3,6 km par Bonanjo","choix":1,"moyens":[
    ["À pied","51 min","Gratuit","sneaker-move",""],
    ["Taxi partagé","18 min","350 F","taxi","Il faut héler au bord de l'avenue. Le chauffeur peut refuser la direction ou discuter le prix."],
    ["Moto-taxi","11 min","250 F","motorcycle","Le prix se discute avant de monter."],
    ["Dépôt","14 min","1 700 F","car-profile","Le taxi n'est que pour toi."]]}
const EN_CE_MOMENT := [["lightning-slash","Délestage à Akwa jusqu'à 12:35"],["cloud-rain","Pluie attendue vers 13:00"],["users-three","Marché plein à New Bell"]]
const POPULATION := {"niveau":3,"nom":"Tendue","rue":"Un attroupement se forme.","motif":"Dégradation","retour":"T'excuser, aider quelqu'un, ou t'éloigner un moment.","reste_min":110}
const POLICE := {"niveau":2,"nom":"Signalé","rue":"Une patrouille pose des questions sur toi.","motif":"Dégradation","retour":"Dédommager ou te présenter au poste.","reste_min":170,"alerte_dans_min":-1}
const REPUTATION := {"valeur":-34,"libelle":"Mal vu","motif":"Dégradation","retour":"Aider, rendre service, laisser passer les jours.","reste_min":-1}
const REPUTATIONS := {"Akwa":-34,"Deïdo":38,"New Bell":6,"Bonapriso":72}
const DEMARCHES := [
    {"id":"excuses","nom":"M'excuser","cout":0,"duree":2,"possible":false,"raison":"Cette démarche ne suffit plus."},
    {"id":"dedommagement","nom":"Dédommager","cout":10000,"duree":20,"possible":true,"raison":""},
    {"id":"mediation","nom":"Demander à un aîné","cout":0,"duree":240,"possible":false,"raison":"Personne ne se porte garant de toi."},
    {"id":"se_presenter","nom":"Aller au poste","cout":5000,"duree":120,"possible":true,"raison":""}]
const FIL := [
    {"de":"elle","texte":"Tu es où ? La cliente est déjà là.","heure":"11:31"},
    {"de":"moi","texte":"J'arrive, je suis à Akwa.","heure":"11:33"},
    {"de":"elle","vocal":"0:14","heure":"11:34"},
    {"de":"elle","texte":"Elle me dit « je suis devant ». Moi aussi je suis devant. On ne se voit pas.","heure":"11:38"},
    {"de":"moi","texte":"Devant quoi ? Demande-lui ce qu'elle voit.","heure":"11:40"},
    {"de":"elle","texte":"Une tour bleue.","heure":"11:42"}]
const RAGOTS := [
    {"qui":"Mama Odile","quand":"il y a 4 min","texte":"On dit qu'un gars en t-shirt bleu a cassé le pare-brise de la voiture grise et il est parti à pied.","portee":"312 personnes, Akwa et New Bell","toi":true,"photo":"pare-brise"},
    {"qui":"Le Voisin du 5e","quand":"18:20","texte":"Délestage encore. Qui a une torche à prêter à la cour ?","portee":"41 personnes, Akwa"},
    {"qui":"Atelier Béa","quand":"17:05","texte":"Nouveaux tickets, avec le bon repère cette fois. Demandez le portail noir.","portee":"88 personnes, Bonapriso"}]

## Partie d'exemple complète, à passer à etat.definir().
static func partie() -> Dictionary:
    return {"commandes":["demarche","suivre","y_aller","secousses","langue","appeler","poser","accueil"],"onglets":["Carte","Carnet","Gens","Sac","Réglages"],"nom":"Idriss","argent":{"poche":3250,"mobile":18400,"banque":126000},
        "carnet":CARNET,"gens":GENS,"sac":SAC,"liens":LIENS,"trajet":TRAJET,"en_ce_moment":EN_CE_MOMENT}
