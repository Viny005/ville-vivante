extends RefCounted
## Langues parlées par les habitants, et leurs répliques dans chaque langue.
## Décision de Merveil, 27/12/2026 : certains ne parlent que le français,
## l'anglais, le camfranglais ou le pidgin, d'autres en parlent plusieurs.
## Les parts sont des estimations de jeu : aucun chiffre propre à Douala n'a été
## trouvé. Les traductions sont écrites pour le jeu et pas encore relues à Douala.
## La version française reste à sa place : tarifs.gd, vie_rue.gd et social.json.
const CLE := "langues"
const TITRE := "Langues des habitants"
const LANGUES := {"francais":"Français", "anglais":"Anglais", "camfranglais":"Camfranglais", "pidgin":"Pidgin"}
const NIVEAUX := {"non":"Non", "un_peu":"Un peu", "bien":"Bien"}

static func defaults() -> Dictionary:
    return {
        "traduction":"anglais_pidgin", "alternance":.25,
        "gestes":"(par gestes) Bonjour.", "gestes_refus":"(d'un signe de la main) Non.", "gestes_prix":"(le prix écrit sur son téléphone) {prix}",
        "profils":[
            _profil("francais", "Français seul", .34, "bien", "non", "non", "non"),
            _profil("anglais", "Anglais seul", .04, "non", "bien", "non", "non"),
            _profil("camfranglais", "Camfranglais d'abord", .08, "un_peu", "non", "bien", "non"),
            _profil("pidgin", "Pidgin d'abord", .08, "un_peu", "non", "non", "bien"),
            _profil("francais_camfranglais", "Français et camfranglais", .20, "bien", "non", "bien", "non"),
            _profil("francais_pidgin", "Français et pidgin", .16, "bien", "non", "non", "bien"),
            _profil("anglais_pidgin", "Anglais et pidgin", .04, "un_peu", "bien", "non", "bien"),
            _profil("toutes", "Les quatre", .06, "bien", "bien", "bien", "bien")
        ],
        "protagonistes":[
            _heros("maya", "Maya"), _heros("idriss", "Idriss"), _heros("nadia", "Nadia")
        ],
        "aborder":[
            _dit("occupe_0", "Sorry, I am in the middle of work.", "Sorry, I dey for work now.", "Pardon, je suis en plein boulot."),
            _dit("occupe_1", "Please, come back a bit later.", "Abeg, come back small time.", "Pardon, back un peu après."),
            _dit("occupe_2", "Not right now, I can't.", "Now now, I no fit.", "Là là, je ne peux pas, gars."),
            _dit("presse_0", "Sorry, I am late!", "Sorry, I don late!", "Pardon, je suis en retard, je go !"),
            _dit("presse_1", "See you later, my taxi is waiting.", "We go see after, taxi di wait me.", "On se voit après, le taco m'attend."),
            _dit("neutre_0", "Good day. Are you well?", "Good day. You dey fine?", "Bonjour. Ça va un peu ?"),
            _dit("neutre_1", "Good day. We are here.", "Good day. We dey.", "On est là, on pousse."),
            _dit("neutre_2", "Good day, have a nice day.", "Good day, make your day fine.", "Bonjour, bonne journée hein."),
            _dit("neutre_3", "How is it going? All well?", "How na? Body fine?", "C'est comment ? Ça dit quoi ?"),
            _dit("ami_0", "There you are! Sit down for a while.", "Ah, you don come! Sidon small.", "Ah, te voilà ! Assieds-toi un peu, mola."),
            _dit("ami_1", "My friend, what's new? Come, let's talk.", "My friend, wetin dey? Come make we talk.", "Mon pot, on dit quoi ? Viens, on cause."),
            _dit("ami_2", "You had forgotten us! Have a seat.", "You too, you don forget we! Take place.", "Toi aussi, tu nous as laissés ! Prends place, tara."),
            _dit("mefiant_0", "I have nothing to say to you.", "I no get anything for tell you.", "Je n'ai rien à te dire, gars."),
            _dit("mefiant_1", "I have heard about you. Leave me alone.", "Dem don tell me about you. Leave me.", "On m'a donné ton toli. Laisse-moi tranquille."),
            _dit("vendre_0", "Good day, come closer! How much do you want to buy?", "Good day, come near! You want buy for how much?", "Bonjour, approche ! Tu prends pour combien ?"),
            _dit("vendre_1", "Customer, look! Fresh from this morning.", "Customer, look! E fresh, na for this morning.", "Asso, regarde ! C'est frais de ce matin."),
            _dit("vendre_2", "Come and see first, we will agree.", "Come see first, we go arrange.", "Viens d'abord voir, on va gérer."),
            _dit("attendre_0", "Where to? We discuss the price first.", "We di go for where? Make we talk price first.", "On go où ? On discute le prix d'abord."),
            _dit("attendre_1", "It is quiet today. And you, how is business?", "Today dey quiet. And you, how market?", "C'est calme aujourd'hui. Et toi, ça donne ?"),
            _dit("pluie_0", "Take shelter, it is going to last.", "Hide for inside, rain go last.", "Mets-toi à l'abri, ça va durer."),
            _dit("pluie_1", "This rain has no mercy.", "This rain no get pity.", "La pluie-là n'a pas pitié."),
            _dit("coupure_0", "The power is gone. What can we do?", "Light don go. We go do how?", "Le courant est parti. On va faire comment ?"),
            _dit("coupure_1", "They cut it again. Come, let's talk while we wait.", "Dem don cut light again. Come make we talk.", "Ils ont encore coupé. Viens, on cause en attendant."),
            _dit("excuses", "It's fine, it happens. Just be careful.", "E don pass. Just take care.", "C'est bon, ça arrive. Fais seulement attention.")
        ],
        "reactions":[
            _dit("fuir_0", "Please, let's leave this place!", "Abeg, make we commot for here!", "Pardon, on comot d'ici !"),
            _dit("observer_0", "What is happening over there?", "Wetin dey happen for there?", "Il se passe quoi là-bas ?"),
            _dit("protester_0", "Hey! Can't you look where you are going?", "Eh! You no di look for your front?", "Ékié ! Tu ne regardes pas devant toi ?"),
            _dit("protester_1", "What are you doing?", "You di do how so?", "Mais gars, tu fais comment comme ça ?"),
            _dit("filmer_0", "Wait, I am filming.", "Wait, I di film.", "Attends, je filme."),
            _dit("appeler_0", "Hello? Come quickly, there is a problem here.", "Hello? Come quick quick, problem dey for here.", "Allô ? Venez vite, il y a un problème ici."),
            _dit("s_interposer_0", "Calm down! We can talk.", "Wuna calm down! We fit talk.", "Calmez-vous ! On peut causer."),
            _dit("aider_0", "Let us through! Give them some air.", "Make road! Give yi air.", "Laissez passer ! Donnez-lui de l'air."),
            _dit("aider_1", "Courage! We are here, it will be all right.", "Ashia! We dey here, e go better.", "Assia ! On est là, ça va aller."),
            _dit("remercier_0", "Thank you, God bless you.", "Thank you, God go bless you.", "Merci hein, que Dieu te bénisse."),
            _dit("remercier_1", "Thank you, you really helped me.", "Thank you, you don help me well well.", "Merci, tu as vraiment géré.")
        ],
        "vente":[
            _dit("annonce", "{adresse}, {article}: {prix}.", "{adresse}, {article}, na {prix}.", "{adresse}, {article}, c'est {prix}."),
            _dit("contre", "That is not the price, {adresse}. Do you want to ruin me? Give {prix}.", "That one no be price, {adresse}. You want kill me? Bring {prix}.", "Ce n'est pas le prix, {adresse}. Je wanda ! Donne {prix}."),
            _dit("contre_2", "Add a little, {adresse}. {prix}, and we are done.", "Add small, {adresse}. {prix}, we don finish.", "Ajoute un peu, {adresse}. {prix}, et on n'en parle plus."),
            _dit("dernier", "Last price: {prix}. Below that, I lose.", "Last price: {prix}. For under, I di lose.", "Dernier prix : {prix}. En dessous, je perds mon nkap."),
            _dit("accepte", "All right, take it. {prix}. Only because it is you.", "Okay, take. {prix}. Na because na you.", "C'est bon, prends. {prix}. C'est parce que c'est toi."),
            _dit("vexe", "Come on! That price does not even pay the transport.", "You too! That money no fit pay transport sef.", "Toi aussi ! À ce prix-là, même le taco, ça ne paie pas."),
            _dit("depart", "Fine, try elsewhere. You will be back.", "Okay, go look for other side. You go come back.", "Bon, va d'abord voir ailleurs. Tu vas back."),
            _dit("rappel", "Hey, {adresse}! Come back. {prix}, we can agree.", "Eh, {adresse}! Come back. {prix}, we go arrange.", "Eh, {adresse} ! Reviens. {prix}, on gère ça."),
            _dit("fixe", "Fixed price here, {adresse}. {prix}.", "For here na fixed price, {adresse}. {prix}.", "Ici, c'est prix fixe, {adresse}. {prix}."),
            _dit("refus_vente", "I am not selling any more. Leave my stall alone.", "I no di sell again. Leave my market.", "Je ne vends plus. Laisse mon étal tranquille."),
            _dit("moto", "Where to? {article} is {prix}.", "We di go for where? {article}, na {prix}.", "On go où ? {article}, c'est {prix}."),
            _dit("moto_pluie", "In this rain? {article}, pay {prix}. Take it or leave it.", "For this rain? {article}, pay {prix}. You go or you leave.", "Avec la pluie-là ? {article}, donne {prix}. On go ou tu laisses."),
            _dit("client_ami", "my friend", "customer", "asso"),
            _dit("client_jeune", "my brother", "my brother", "mon frère"),
            _dit("cliente_jeune", "my sister", "my sister", "ma sœur"),
            _dit("client_aise", "boss", "boss", "patron")
        ],
        "articles":[
            _dit("beignet", "puff-puff, each", "puff-puff, one one", ""), _dit("plat_rue", "street food, per plate", "chop for road, one plate", ""),
            _dit("plat_restaurant", "a meal, per plate", "chop, one plate", ""), _dit("poisson_braise", "grilled fish, per dish", "roast fish, one plate", ""),
            _dit("biere_50", "50 cl beer, per bottle", "small beer, one bottle", ""), _dit("biere_65", "65 cl beer, per bottle", "big beer, one bottle", ""),
            _dit("tomate", "tomatoes, per kilo", "tomato, one kilo", ""), _dit("plantain", "plantain, per bunch", "plantain, one bunch", ""),
            _dit("maquereau", "mackerel, per kilo", "mackerel, one kilo", ""), _dit("riz", "rice, per kilo", "rice, one kilo", ""),
            _dit("poulet", "chicken, per kilo", "fowl, one kilo", ""), _dit("huile", "oil, per litre", "oil, one litre", ""),
            _dit("oeuf", "eggs, each", "egg, one one", ""), _dit("tresses", "braids, no extensions", "plaiting, no extension", ""),
            _dit("coupe_homme", "a man's haircut", "barbing", ""), _dit("crevaison", "motorbike puncture repair", "bike tyre repair", ""),
            _dit("couture", "alterations, per item", "sewing, one cloth", "")
        ],
        "recits":[
            _dit("rendez_vous", "Around {heure}, I am meeting {prenom} {lieu}.", "For {heure}, I di meet {prenom} {lieu}.", "Vers {heure}, je retrouve {prenom} {lieu}."),
            _dit("couple", "{prenom} and I are serious now.", "Me and {prenom}, e don serious.", "{prenom} et moi, maintenant c'est le vrai ndolo."),
            _dit("rupture", "{prenom} and I are over. We say hello, that's all.", "Me and {prenom} don finish. We di greet, na all.", "{prenom} et moi, c'est fini. On se salue, c'est tout."),
            _dit("amitie", "{prenom} and I are inseparable.", "Me and {prenom}, we dey together all time.", "Avec {prenom}, c'est ton pied, mon pied."),
            _dit("dispute", "Things are a bit tense with {prenom} right now.", "Me and {prenom}, palaver dey small.", "Avec {prenom}, ça chauffe un peu en ce moment."),
            _dit("lieu_bar", "at the bar", "for bar", ""), _dit("lieu_etal", "at the grilled fish stall", "for roast fish side", ""),
            _dit("lieu_snack", "at the snack bar", "for snack", ""), _dit("lieu_terrain", "at the football pitch", "for ball field", ""),
            _dit("lieu_rue", "outside", "for outside", ""), _dit("lieu_berge", "by the water", "for waterside", ""),
            _dit("lieu_culte", "at choir practice", "for choir", "")
        ],
        "paroles":[
            _dit("salut_1", "{prenom}! What's new?", "{prenom}! How na?", "{prenom} ! Ça dit quoi ?"), _dit("salut_2", "We are fine. How is the family?", "We dey. Family dey fine?", "On est là, on pousse. Et la famille ?"),
            _dit("pluie_1", "Come under the shelter, it is pouring.", "Come for under, rain di fall plenty.", "Viens sous l'abri, ça tombe fort."), _dit("pluie_2", "And I have just washed my clothes!", "And I just wash my clothes!", "Et moi qui viens de laver mes habits !"),
            _dit("boire_un_verre_1", "One more?", "We take one again?", "On jong encore une ?"), _dit("boire_un_verre_2", "The last one. I work tomorrow.", "Last one. Tomorrow I get work.", "La dernière. Demain je travaille."),
            _dit("manger_poisson_1", "Who is this pepper meant to kill?", "This pepper want kill who?", "Le piment-là, c'est pour tuer qui ?"), _dit("manger_poisson_2", "Eat it with the miondo, it goes down well.", "Chop am with miondo, e go pass.", "Tchop avec le miondo, ça passe."),
            _dit("regarder_match_1", "What did that referee see?", "That referee see wetin?", "L'arbitre-là a vu quoi ?"), _dit("regarder_match_2", "Calm down, there is time left.", "Calm down, time still dey.", "Calme-toi, il reste du temps."),
            _dit("jouer_ludo_1", "You counted six, I saw five.", "You count six, I see five.", "Tu as compté six, j'ai vu cinq."), _dit("jouer_ludo_2", "Look at the die properly before you speak.", "Look the dice well before you talk.", "Regarde bien le dé avant de parler."),
            _dit("discuter_dehors_1", "Did you hear about the neighbour?", "You don hear for the neighbour?", "Tu as le toli du voisin ?"), _dit("discuter_dehors_2", "Tell me, slowly.", "Tell me, small small.", "Raconte d'abord, doucement."),
            _dit("dispute_1", "You promised me, {prenom}.", "You promise me, {prenom}.", "Tu m'avais promis, {prenom}."), _dit("dispute_2", "We will talk when you are calm.", "We go talk when you don calm.", "On en reparle quand tu seras calme.")
        ]
    }

static func _profil(id: String, title: String, share: float, french: String, english: String, camfranglais: String, pidgin: String) -> Dictionary:
    return {"id":id, "nom":title, "part":share, "francais":french, "anglais":english, "camfranglais":camfranglais, "pidgin":pidgin}

## Même départ pour les trois : à Merveil de les distinguer dans F2.
static func _heros(id: String, title: String) -> Dictionary:
    return {"id":id, "nom":title, "francais":"bien", "anglais":"un_peu", "camfranglais":"bien", "pidgin":"un_peu"}

static func _dit(id: String, english: String, pidgin: String, camfranglais: String) -> Dictionary:
    return {"id":id, "anglais":english, "pidgin":pidgin, "camfranglais":camfranglais, "statut":"ecrit"}

static func schema() -> Array:
    var levels := []
    for language in LANGUES:
        levels.append({"id":language, "titre":LANGUES[language], "type":"choix", "choix":NIVEAUX, "defaut":"bien" if language == "francais" else "non"})
    return [
        {"id":"traduction", "titre":"Traduction française sous les répliques", "type":"choix", "choix":{"aucune":"Aucune", "anglais_pidgin":"Pour l'anglais et le pidgin", "toutes":"Pour le camfranglais aussi"}},
        {"id":"alternance", "titre":"Chance de répondre dans une autre langue commune", "type":"pourcent"},
        _t("gestes", "Sans langue commune : salut"), _t("gestes_refus", "Sans langue commune : refus"), _t("gestes_prix", "Sans langue commune : prix ({prix})"),
        {"id":"profils", "titre":"Profils de langues (parts estimées, aucun relevé pour Douala)", "type":"liste", "nom":"nom", "ajout":true, "min_lignes":1, "champs":[
            {"id":"nom", "titre":"Nom", "type":"texte", "max":60}, {"id":"part", "titre":"Part des habitants (estimation)", "type":"pourcent"}]+levels},
        {"id":"protagonistes", "titre":"Langues des protagonistes", "type":"liste", "nom":"nom", "champs":[{"id":"nom", "titre":"Nom", "type":"texte", "max":40}]+levels},
        _lines("aborder", "Quand on aborde quelqu'un"), _lines("reactions", "Réactions à un incident"),
        _lines("vente", "Vente ({adresse}, {article}, {prix})"), _lines("articles", "Noms des articles"),
        _lines("recits", "Confidences et lieux ({prenom}, {lieu}, {heure})"), _lines("paroles", "Échanges entendus ({prenom})")
    ]

static func _t(id: String, title: String) -> Dictionary:
    return {"id":id, "titre":title, "type":"texte", "max":120}

## Une case vide reprend la version française.
static func _lines(id: String, title: String) -> Dictionary:
    var fields := []
    for language in ["anglais", "pidgin", "camfranglais"]:
        fields.append({"id":language, "titre":LANGUES[language]+" (vide : français)", "type":"texte", "max":200, "vide":true})
    fields.append({"id":"statut", "titre":"Relecture", "type":"choix", "choix":{"ecrit":"Écrite pour le jeu, à faire relire", "relu":"Relue à Douala"}})
    return {"id":id, "titre":title, "type":"liste", "nom":"id", "champs":fields}

## Chacun parle bien au moins une langue, et un profil au moins est présent.
static func coherence(values: Dictionary) -> String:
    if "{prix}" not in str(values.gestes_prix):
        return "Sans langue commune : gardez {prix} pour afficher le montant."
    var total := 0.0
    for person in values.profils+values.protagonistes:
        if not LANGUES.keys().any(func(language): return person[language] == "bien"):
            return "%s : au moins une langue parlée bien." % person.nom
        total += float(person.get("part", 0.0))
    return "Profils de langues : au moins une part au-dessus de zéro." if total <= 0.0 else ""
