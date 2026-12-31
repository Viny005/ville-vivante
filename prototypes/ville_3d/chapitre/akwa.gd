extends RefCounted
## Chapitre d'Akwa : « Les promesses de la ville », acte I (docs/CHAPITRE_AKWA.md).
## Uniquement des données. Elles entrent dans les valeurs par défaut de F2
## (reglages/registre.gd) : missions, passants et objets se modifient ensuite
## dans leurs pages habituelles, comme le reste.
## Les textes n'ont pas encore été relus par un habitant d'Akwa ni par un
## locuteur du pidgin.

## À FIXER PAR CHATGPT (économie). Zéro = aucun montant décidé, rien n'est versé.
## Récompense de chaque mission, puis supplément du choix « on parle de ma part ».
const MONTANTS := {"promesse_fermetures":0,"promesse_chambre":0,"monsieur_grace":0,"table_du_soir":0}
const SUPPLEMENT_MA_PART := 0
const TOUS_LES_JOURS := [0,1,2,3,4,5,6]

## Mission d'origine : mêmes étapes, seuls deux textes et l'objet « Clés » changent.
const TEXTES_MISSION := {
    "appel":"C'est Béa. Tu as fait bon voyage ? Ta chambre, on en parle vite. Mais une cliente tourne devant la mauvaise porte. Tu m'aides à la guider ?",
    "texte_choix":"La cliente est là. Samuel te glisse que quelqu'un a visité ta chambre ce matin. Et Béa ne veut plus de clientes perdues. Que proposes-tu ?"}
const CLES_AU_DEPART := "Portail et cour"   ## la clé de la chambre se gagne à la fin du chapitre

static func _p(id: String, nom: String, modele: String, haut: String, bas: String, trottoir: String, cote: String, z: float, reponse: String) -> Dictionary:
    return {"id":id,"nom":nom,"haut":haut,"bas":bas,"peau":"#68432f","reponse":reponse,"modele":modele,"trottoir":trottoir,"cote":cote,"debut":z,"fin":z,"bassine":false}

static func passants() -> Array:
    return [
        _p("bea","Béa","passante_estelle","#c97d58","#333b47","est","facades",9.0,"Bonjour ! Si c'est pour une retouche, il faut attendre un peu."),
        _p("samuel","Samuel","passant_armand","#548476","#353a32","est","chaussee",12.0,"Good morning. Di stairs dey for my back."),
        _p("louise","Louise","ngo_vendeuse","#b4b085","#44484b","ouest","facades",30.0,"Bonjour, entre voir. Regarder ne coûte rien."),
        _p("lise","Lise","passante_sandrine","#8d687b","#3d4850","ouest","facades",-30.0,"Salut ! Cette fois, je suis devant la bonne porte."),
        _p("odile","La mère Odile","ngo_vendeuse","#806f5d","#4b413b","est","facades",14.0,"Bonjour, mon enfant. On salue d'abord, c'est bien."),
        _p("grace","Grace","passante_nadine","#b77856","#4b413b","ouest","facades",-50.0,"Good morning! Sorry, my French is very small."),
        _p("rose","Tantine Rose","passante_claudine","#ad8d58","#54433c","est","facades",-36.0,"Bonsoir ! Le feu n'est pas encore prêt, mais assieds-toi.")]

static func _o(id: String, nom: String, forme: String, etat: String, texte: String, poids: float) -> Dictionary:
    return {"id":id,"nom":nom,"forme":forme,"etat":etat,"texte":texte,"poids":poids,"depart":"nulle_part","donner":false,"trottoir":"est","cote":"facades","z":0.0}

static func objets() -> Array:
    return [
        _o("argent_bea","Enveloppe de Béa","enveloppe","L'argent des fermetures","Ce n'est pas ton argent. Béa a noté la somme.",0.05),
        _o("glissieres_blanches","Fermetures blanches","colis","Un petit sachet de Louise","Pas la couleur prévue, mais elles sont là.",0.2),
        _o("glissieres_noires","Fermetures noires","colis","Achetées à Claudine","La couleur demandée par la troupe.",0.2),
        _o("costumes_epingles","Costumes épinglés","colis","Deux costumes à finir","Les épingles tiennent encore. Ne pas courir avec.",1.6),
        _o("costumes_finis","Costumes finis","colis","Deux costumes de scène","Pour Lise, devant la tour bleue.",1.6),
        _o("rallonge","Rallonge d'Isaac","colis","À rendre ce soir","Isaac veut la revoir avec sa prise.",0.8),
        _o("mot_grace","Mot pour le gardien","enveloppe","Le bon nom, bien écrit","« Madame Grace », et pas « Monsieur ».",0.05),
        _o("bidon_vide","Bidon vide","bouteille","Pour le réchaud de Rose","Il sent encore le pétrole.",0.4),
        _o("bidon_plein","Bidon de pétrole","bouteille","Pour le réchaud de Rose","Bien fermé. À porter debout.",2.2),
        _o("rechaud_louise","Réchaud de Louise","colis","Prêté pour la soirée","Louise veut le revoir propre.",3.0),
        _o("plat_paul","Plat du père Paul","colis","Poisson et bâtons de manioc","Il arrive chaud, ou il n'arrive pas.",0.9),
        _o("cle_chambre","Clé de la chambre","cles","La chambre de la cour","Il faut tirer la porte en tournant.",0.05)]

## Une étape du chapitre se passe toujours auprès de quelqu'un.
static func _e(id: String, but: String, personne: String, message: String, replique: String, suite: String, plus: Dictionary = {}) -> Dictionary:
    return {"id":id,"but":but,"message":message,"personne":personne,"trottoir":"est","cote":"facades","z":0.0,"recoit":"","donne":"","exige":"","replique":replique,"question":"","suite":suite,"choix":[]}.merged(plus,true)

static func _c(id: String, texte: String, resultat: String, suite: String, bonus: int = 0) -> Dictionary:
    return {"id":id,"texte":texte,"resultat":resultat,"suite":suite,"bonus":bonus}

static func _m(id: String, titre: String, contact: String, qui: String, apres: String, debut: int, fin: int, textes: Dictionary, etapes: Array) -> Dictionary:
    return {"id":id,"titre":titre,"active":true,"contact":contact,"qui":qui,"apres":apres,"jours":TOUS_LES_JOURS.duplicate(),"debut":debut,"fin":fin,
        "recompense":MONTANTS[id],"rayon":2.4,"etapes":etapes}.merged(textes)

static func missions() -> Array:
    return [
        _m("promesse_fermetures","Deux costumes pour ce soir","Béa","0","origine",480,1140,{
            "appel":"Il me faut deux costumes prêts ce soir, et je n'ai plus une seule fermeture. Passe me voir au portail, je t'explique.",
            "manque":"Appel manqué de Béa. Elle attend toujours ses fermetures.",
            "texte_fin":"Béa s'est remise à coudre. Pour la chambre, la mère Odile veut ta réponse ce soir."},[
            _e("commande","Voir Béa au portail","bea","Je suis en bas, à côté de Samuel.","Huit costumes, dont deux pour ce soir. Et toi, la mère Odile veut ta réponse avant la nuit. On s'aide ?","suivante",{"recoit":"argent_bea","question":"Tu vas m'acheter les fermetures ? Noires, si possible.","choix":[
                _c("tout_de_suite","J'y vais tout de suite","Merci ! Va chez Louise, en face, un peu plus bas.","mercerie"),
                _c("ma_part","J'y vais, mais on parle de ma part","Toi aussi ! Bon. Un petit plus si tout est prêt ce soir. Va chez Louise, en face, un peu plus bas.","mercerie",SUPPLEMENT_MA_PART)]}),
            _e("mercerie","Demander des fermetures à Louise","louise","Chez Louise, sur le trottoir d'en face, un peu plus bas.","Les noires ? Finies depuis samedi. J'ai des blanches. Sinon Claudine en vend dans sa bassine, si tu la trouves.","suivante",{"question":"Alors, Louise en a ?","choix":[
                _c("blanches","Il y a des blanches, je les prends","Blanches... Bon, prends. Je trouverai une idée.","payer"),
                _c("noires","Je cherche Claudine, elle a des noires","Elle marche vers la tour bleue, à cette heure. Ne la rate pas.","ambulante")]}),
            _e("payer","Payer Louise","louise","Règle Louise avec l'enveloppe.","Il manque un peu. C'est pour Béa ? J'écris dans le cahier, elle passera demain.","suivante",{"recoit":"glissieres_blanches","donne":"argent_bea"}),
            _e("rendre_blanches","Apporter les fermetures à Béa","bea","Je suis toujours au portail.","Du blanc sur du noir... On dira que c'est le style. Donne, je commence.","fin",{"donne":"glissieres_blanches"}),
            _e("ambulante","Trouver Claudine et sa bassine","claudine","Claudine porte une bassine sur la tête, du côté de la tour bleue.","Black one dey. Try am first, my sister. You pay after.","suivante",{"recoit":"glissieres_noires","donne":"argent_bea"}),
            _e("rendre_noires","Apporter les fermetures à Béa","bea","Je suis toujours au portail.","Noires ! Tu as marché pour ça, hein ? Tes chaussures me l'ont dit avant toi.","fin",{"donne":"glissieres_noires"})]),
        _m("promesse_chambre","Avant la nuit","Béa","0","promesse_fermetures",930,1260,{
            "appel":"Le courant est parti dans la cour, et ma machine avec. Les deux costumes sont presque finis. Viens vite, on va trouver.",
            "manque":"Appel manqué de Béa. Les costumes attendent, et la mère Odile aussi.",
            "texte_fin":"Tu as une chambre à Akwa. Mais l'homme du matin ne regardait pas la chambre : il mesurait toute la cour."},[
            _e("atelier","Rejoindre Béa au portail","bea","Je suis au portail, avec les costumes sur le bras.","Tout est épinglé. Il reste dix minutes de machine. Mais il me faut une machine qui marche !","suivante",{"recoit":"costumes_epingles","question":"Le père Paul coud à la pédale. Sylvie a un groupe à la boutique, mais il faut une rallonge. On fait comment ?","choix":[
                _c("pedale","Je vais voir le père Paul","Il est assis devant le snack, en face. Salue-le bien, c'est lui qui m'a appris.","paul"),
                _c("groupe","Je trouve une rallonge pour Sylvie","Demande à Isaac, vers la boulangerie. Il en a toujours une.","isaac")]}),
            _e("paul","Faire coudre les costumes par Paul","paul","Le père Paul est assis en face, près de Nadine.","La pédale ne connaît pas le délestage. Donne. Et dis à Béa que sa couture est droite, maintenant.","livrer",{"recoit":"costumes_finis","donne":"costumes_epingles"}),
            _e("isaac","Emprunter la rallonge d'Isaac","isaac","Isaac est en face, entre la boulangerie et les pièces détachées.","Prends, mais ça rentre ce soir. La dernière fois, on m'a rendu ça sans la prise. J'ai wanda.","suivante",{"recoit":"rallonge"}),
            _e("sylvie","Brancher la machine chez Sylvie","sylvie","Je descends avec la machine. Retrouve-moi chez Sylvie, à la boutique.","Plug it there, near the chargers. Et ma robe de dimanche, c'est pour quand ?","suivante",{"recoit":"costumes_finis","donne":"costumes_epingles","exige":"rallonge"}),
            _e("rendre","Rendre la rallonge à Isaac","isaac","Isaac attend sa rallonge. Ne le fais pas courir.","Avec la prise ! Voilà quelqu'un. On est ensemble.","suivante",{"donne":"rallonge"}),
            _e("livrer","Porter les costumes à Lise","lise","Lise est devant la tour bleue. Elle répète ce soir.","Deux, et bien droits ! Je wanda. Les six autres, c'est toujours pour vendredi. Dis-le à Béa avant qu'elle respire.","suivante",{"donne":"costumes_finis"}),
            _e("chambre","Parler à la mère Odile","odile","La mère Odile est près du portail. Vas-y, je t'ai déjà annoncée.","Béa m'a parlé de toi. Le monsieur de ce matin propose six mois d'avance. Toi, tu proposes quoi ?","suivante",{"question":"Dis-lui ce que tu peux tenir. Pas plus.","choix":[
                _c("acompte","Une part ce soir, le reste chaque mois","Elle a dit oui ! Elle a écrit la date dans son cahier. Elle n'oublie jamais une date.","cle"),
                _c("cahier","Je tiens les comptes de la cour","Elle a dit oui ! Son cahier a trois ans de retard. Assia, hein.","cle")]}),
            _e("cle","Prendre la clé auprès de Samuel","samuel","Samuel garde la clé. Va avant qu'elle change d'avis.","Pull di door small when you turn di key. Dat man for morning, e no look di room. E di measure di whole compound.","fin",{"recoit":"cle_chambre"})]),
        _m("monsieur_grace","Monsieur Grace","Sylvie","tous","promesse_chambre",480,1020,{
            "appel":"Il y a une dame devant les bureaux d'en face. Elle parle anglais, le gardien parle français, et chacun parle plus fort. Tu peux aller voir ?",
            "manque":"Appel manqué de Sylvie. La dame est toujours devant les bureaux.",
            "texte_fin":"Grace a commencé son travail. Demain, elle veut apprendre à dire bonjour."},[
            _e("rencontre","Aller voir la dame devant les bureaux","grace","Elle est en face, après la tour bleue.","I start work here today. The man says no, no, no. I don't understand why!","suivante",{"question":"Alors, elle veut quoi ?","choix":[
                _c("sylvie","Tu peux venir traduire ?","J'ai des clients ! Passe à la boutique, je t'explique.","traduire"),
                _c("marcel","Je lui montre la liste du bureau","Bonne idée. Demande à Marcel, il connaît le gardien.","liste")]}),
            _e("traduire","Passer chez Sylvie","sylvie","Je suis à la boutique.","On attend un monsieur ! They wrote « Monsieur Grace » on the list. Prends ce mot, j'ai mis « Madame ».","remettre",{"recoit":"mot_grace"}),
            _e("liste","Demander à Marcel","marcel","Marcel est à côté de Sylvie.","« Monsieur Grace »... Voilà le problème, on attend un monsieur. Je corrige, donnez-lui ce mot.","suivante",{"recoit":"mot_grace"}),
            _e("remettre","Donner le mot à Grace","grace","Elle attend toujours devant les bureaux.","Monsieur? Me? Ha! Thank you. Tomorrow you teach me « bonjour ». The real one.","fin",{"donne":"mot_grace"})]),
        _m("table_du_soir","La table du soir","Tantine Rose","tous","origine",1020,1320,{
            "appel":"Les magasins ferment, moi j'ouvre. Mais mon réchaud est à sec et les premiers clients ont déjà faim. Tu passes ?",
            "manque":"Appel manqué de Tantine Rose. Sa table attend son feu.",
            "texte_fin":"La table de Rose est ouverte. Le soir, il y a toujours une place pour toi."},[
            _e("table","Rejoindre Tantine Rose","rose","Je m'installe devant les magasins fermés, côté est.","Les bancs sont là, le poisson est là, les clients aussi. Il manque juste le feu !","suivante",{"recoit":"bidon_vide","question":"On allume avec quoi ?","choix":[
                _c("petrole","Je remplis le bidon","Isaac en garde toujours un peu. Il est en face.","isaac"),
                _c("rechaud","Je demande un réchaud à Louise","Essaie. Mais dis-lui que je le lave, sinon elle refuse.","louise")]}),
            _e("isaac","Remplir le bidon chez Isaac","isaac","Isaac est en face, vers la boulangerie.","C'est pour Tantine Rose ? Tiens. Mais garde-moi un bout de poisson, le ventre n'a pas de patron.","suivante",{"recoit":"bidon_plein","donne":"bidon_vide"}),
            _e("allumer","Rapporter le pétrole à Rose","rose","Je suis devant les magasins fermés.","Voilà ! Recule un peu, ça prend vite.","servir",{"donne":"bidon_plein"}),
            _e("louise","Emprunter le réchaud de Louise","louise","Chez Louise, en face, plus bas.","La dernière fois, il est revenu noir. Dis à Rose que je passe la main dessus demain.","suivante",{"recoit":"rechaud_louise","donne":"bidon_vide"}),
            _e("installer","Porter le réchaud à Rose","rose","Je suis devant les magasins fermés.","Elle t'a parlé de la marmite noire, non ? Elle en parle depuis deux ans. Pose ça là.","suivante",{"donne":"rechaud_louise"}),
            _e("servir","Prendre le premier plat","rose","Reste là une seconde.","Le premier plat, c'est pour le père Paul. Et je sais combien il y a de morceaux.","suivante",{"recoit":"plat_paul"}),
            _e("porter","Porter le plat au père Paul","paul","Il est assis en face, devant le snack.","Encore chaud. Vous n'avez pas couru, mais vous n'avez pas traîné. Merci, mon enfant.","fin",{"donne":"plat_paul"})])]

## Valeurs livrées avec le jeu pour une page de F2, chapitre compris. Les missions
## du chapitre passent avant les autres : leur appel sonne en premier.
static func completer(cle: String, defauts: Dictionary) -> Dictionary:
    match cle:
        "mission": defauts.merge(TEXTES_MISSION,true)
        "passants": defauts.personnes.append_array(passants())
        "objets":
            for o in defauts.objets:
                if o.id=="cles":
                    o.etat = CLES_AU_DEPART
            defauts.objets.append_array(objets())
        "missions": defauts.missions = missions()+defauts.missions
    return defauts

## Un profil enregistré avant le chapitre le reçoit une fois, sans perdre ses
## propres lignes. Ensuite la page « Chapitre d'Akwa » existe dans le profil : ce
## que le joueur supprime reste supprimé. Sans place pour tout, rien n'est ajouté.
static func reprendre(valeurs: Dictionary, livres: Dictionary, places: Dictionary) -> Dictionary:
    if valeurs.has("chapitre"):
        return valeurs
    var res := valeurs.duplicate(true)
    var utiles := {}
    for m in missions():
        for e in m.etapes:
            utiles[e.personne] = true
    for page in [["passants","personnes"],["objets","objets"],["missions","missions"]]:
        var cle: String = page[0]
        if not res.has(cle):
            continue   # page absente : elle prendra les valeurs livrées
        if not res[cle] is Dictionary or not res[cle].get(page[1]) is Array:
            return valeurs   # profil abîmé : la validation dira où
        var siennes: Array = res[cle][page[1]]
        var ids := siennes.map(func(l): return l.get("id") if l is Dictionary else null)
        var notres: Array = {"passants":passants(),"objets":objets(),"missions":missions()}[cle].map(func(l): return l.id)
        var ajouts: Array = livres[cle][page[1]].filter(func(l): return not l.id in ids and (l.id in notres or (cle=="passants" and utiles.has(l.id))))
        if siennes.size()+ajouts.size()>int(places[cle]):
            return sans(valeurs,livres)
        res[cle][page[1]] = ajouts+siennes if cle=="missions" else siennes+ajouts
    return res

## Les mêmes réglages sans rien du chapitre.
static func sans(valeurs: Dictionary, livres: Dictionary = {}) -> Dictionary:
    var res := valeurs.duplicate(true)
    for page in [["passants","personnes",passants()],["objets","objets",objets()],["missions","missions",missions()]]:
        if not res.has(page[0]):
            if livres.is_empty():
                continue
            res[page[0]] = livres[page[0]].duplicate(true)
        if not res[page[0]] is Dictionary or not res[page[0]].get(page[1]) is Array:
            continue
        var ids: Array = page[2].map(func(l): return l.id)
        res[page[0]][page[1]] = res[page[0]][page[1]].filter(func(l): return not l is Dictionary or not l.get("id") in ids)
    return res
