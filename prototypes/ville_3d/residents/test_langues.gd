extends SceneTree
## godot --headless --path prototypes/ville_3d --script residents/test_langues.gd
## Profils de langues, choix d'une langue commune, répliques et prix traduits.
const Sim = preload("res://residents/resident_sim.gd")
const Pricing = preload("res://residents/pricing.gd")
const Tongues = preload("res://residents/langues.gd")
const Settings = preload("res://reglages/langues.gd")
const Prices = preload("res://reglages/tarifs.gd")
const Schema = preload("res://reglages/schema.gd")
const OTHERS := ["anglais", "pidgin", "camfranglais"]
var passed := 0
var failed := 0
var tongues := Tongues.new()

func _initialize() -> void:
    settings()
    profiles()
    records()
    social_replies()
    exchanges()
    hero_languages()
    shared()
    lines()
    haggling()
    print("BILAN LANGUES ", passed, " réussis / ", failed, " échecs")
    quit(1 if failed > 0 else 0)

func check(condition: bool, message: String) -> void:
    if condition:
        passed += 1
        print("OK • ", message)
    else:
        failed += 1
        push_error(message)

func person(french: String, english: String, camfranglais: String, pidgin: String) -> Dictionary:
    return {"francais":french, "anglais":english, "camfranglais":camfranglais, "pidgin":pidgin}

func settings() -> void:
    var values := Settings.defaults()
    var schema := Settings.schema()
    check(Schema.valider(schema, values).is_empty() and Settings.coherence(values).is_empty() and schema.all(func(field): return values.has(field.id)) and schema.size() == values.size(),
        "tous les réglages sont décrits et acceptés %s" % Schema.valider(schema, values))
    check(Schema.normaliser(schema, values, values).recursive_equal(values, 8), "normaliser ne change rien aux valeurs livrées")
    var total := 0.0
    for item in values.profils:
        total += item.part
    check(is_equal_approx(total, 1.0), "les parts livrées font 100 %")
    var bad := values.duplicate(true)
    bad.gestes_prix = "Montant sur le téléphone"
    check(not Settings.coherence(bad).is_empty(), "le geste doit montrer le prix")
    bad = values.duplicate(true)
    bad.profils[0].francais = "un_peu"
    check(not Settings.coherence(bad).is_empty(), "un profil sans langue bien parlée est refusé")
    bad = values.duplicate(true)
    for item in bad.profils:
        item.part = 0.0
    check(not Settings.coherence(bad).is_empty(), "des parts toutes nulles sont refusées")

func profiles() -> void:
    var values := Settings.defaults()
    var count := 6000
    var seen := {}
    tongues.setup(2712, values)
    for id in count:
        var name: String = tongues.profile(id).id
        seen[name] = int(seen.get(name, 0))+1
    check(values.profils.all(func(item): return absf(float(seen.get(item.id, 0))/count-item.part) < .02), "sur 6 000 habitants, chaque profil suit sa part %s" % [seen])
    var again := Tongues.new()
    again.setup(2712, values)
    check(range(300).all(func(id): return again.profile(id).id == tongues.profile(id).id), "même graine, mêmes langues")
    again.setup(99, values)
    check(range(300).any(func(id): return again.profile(id).id != tongues.profile(id).id), "une autre ville a d'autres profils")
    for item in values.profils:
        item.part = 1.0 if item.id == "pidgin" else 0.0
    again.setup(2712, values)
    check(range(300).all(func(id): return again.profile(id).id == "pidgin"), "une part réglée à zéro fait disparaître le profil")

func exchanges() -> void:
    var sim := Sim.new()
    sim.setup(60, 99)
    var pricing := Pricing.new()
    pricing.setup(sim)
    var languages := pricing.tongues
    var values := Settings.defaults()
    values.alternance = 1.0
    for item in values.profils:
        item.part = 1.0 if item.id == "anglais_pidgin" else 0.0
    languages.setup(99, values)
    sim.setup(70, 42)
    var sale := pricing.open_haggle("tomate", 3, "akwa", 600)
    var a := sim.resident(3)
    var b := sim.resident(69)
    check(languages.seed_value == 42 and b.has("langues") and sale.langue == "pidgin",
        "la première vente après régénération actualise toutes les fiches")
    var scene := {"id":"salut", "ligne_1":"Bonjour {prenom} !", "ligne_2":"Ça va ?"}
    var pair := languages.exchange(scene, a, b, 0.5)
    check(pair[0].id == 3 and pair[0].langue == "pidgin" and b.prenom in pair[0].replique,
        "le salut conserve le locuteur et nomme son interlocuteur")
    var pending := pair[1]
    check(pending.id == 69 and pending.langue == "anglais", "la réponse conserve sa propre langue")
    for item in values.paroles:
        if item.id == "salut_2":
            item.anglais = " "
    languages.setup(42, values)
    pair = languages.exchange(scene, a, b, 0.5)
    check(pair[1].langue == "francais" and pair[1].replique == scene.ligne_2 and pending.langue == "anglais",
        "une traduction vide ne modifie pas la réponse déjà préparée")
    a.langues = person("bien", "non", "non", "non")
    b.langues = person("non", "bien", "non", "non")
    pair = languages.exchange(scene, a, b, 0.0)
    check(pair.all(func(line): return line.langue == "" and line.replique == values.gestes),
        "sans langue commune, chacun répond par gestes")

func hero_languages() -> void:
    var sim := Sim.new()
    sim.setup(60, 99)
    var pricing := Pricing.new()
    pricing.setup(sim)
    var values := Settings.defaults()
    for item in values.profils:
        item.part = 1.0 if item.id == "anglais" else 0.0
    values.protagonistes[0].anglais = "non"
    values.protagonistes.reverse()
    for article in values.articles:
        if article.id == "tomate":
            article.anglais = "   "
    pricing.tongues.setup(99, values)
    var languages := pricing.tongues
    check(languages.hero(0).id == "maya" and languages.hero(1).id == "idriss" and languages.hero(2).id == "nadia",
        "les profils suivent les identifiants après inversion de la liste")
    var state := {"lieu":"akwa/a", "activite":"vendre"}
    var maya := pricing.street_reply(3, state, 600, {"qui":0})
    check(maya.langue == "" and pricing.money(maya.prix) in maya.replique, "Maya comprend le prix par gestes")
    check(pricing.offer(maya, maya.prix).etat == "accepte", "Maya termine son achat par gestes")
    var nadia := pricing.open_haggle("tomate", 3, "akwa", 600, {"qui":2})
    check(nadia.langue == "anglais" and nadia.libelle in nadia.replique.split(" (")[0],
        "Nadia garde l'annonce anglaise avec le nom français si la case article ne contient que des espaces")
    values.protagonistes.pop_front()
    languages.setup(99, values)
    check(pricing.street_reply(3, state, 600, {"qui":2}).langue == "", "sans profil, Nadia passe aux gestes")

func shared() -> void:
    var french := person("bien", "non", "non", "non")
    var english := person("non", "bien", "non", "non")
    var pidgin := person("un_peu", "non", "non", "bien")
    var many := person("bien", "bien", "bien", "bien")
    check(Tongues.common(many, french) == "francais" and Tongues.common(many, english) == "anglais", "qui parle plusieurs langues prend celle de l'autre")
    check(Tongues.common(french, english).is_empty(), "sans langue commune, aucune n'est choisie")
    check(Tongues.common(many, many, "amis") == "camfranglais" and Tongues.common(many, many, "etal") == "pidgin" and Tongues.common(many, many) == "francais", "à aisance égale, la situation décide")
    check(Tongues.common(pidgin, person("bien", "un_peu", "bien", "un_peu")) == "pidgin", "à égalité, celle de la personne qui parle")
    check(Tongues.own(pidgin) == "pidgin", "un cri sort dans la langue la mieux parlée")
    check(tongues.reply_language("camfranglais", many, many, 0.0) == "francais" and tongues.reply_language("camfranglais", many, many, .9) == "camfranglais" \
        and tongues.reply_language("francais", french, many, 0.0) == "francais", "on ne change de langue que si les deux la parlent bien")

## Chaque réplique du jeu existe dans chaque langue, avec les mêmes accolades.
func lines() -> void:
    var values := Settings.defaults()
    var sim := Sim.new()
    sim.setup(60)
    var french := {}
    for tone in sim.town.social.aborder:
        for i in sim.town.social.aborder[tone].size():
            french["aborder/%s_%d" % [tone, i]] = sim.town.social.aborder[tone][i]
    for reaction in sim.town.social.reactions:
        for i in sim.town.social.reactions[reaction].repliques.size():
            if not sim.town.social.reactions[reaction].repliques[i].is_empty():
                french["reactions/%s_%d" % [reaction, i]] = sim.town.social.reactions[reaction].repliques[i]
    # Deux phrases de social.json au commit f6af61f3, avant intégration de la PR 7.
    french.get_or_add("aborder/neutre_3", "C'est comment ? Ça va un peu ?")
    french.get_or_add("reactions/aider_1", "Assia ! On est là, ça va aller.")
    var prices := Prices.defaults()
    # Les taxis qui passent sont décrits, pas entendus : ils restent en français.
    for item in prices.repliques+prices.adresses:
        if not item.id.begins_with("taxi_"):
            french["vente/"+item.id] = item.texte
    for item in prices.articles:
        french["articles/"+item.id] = item.nom
    # Le module de vie de rue arrive avec la PR 7.
    var lists := ["aborder", "reactions", "vente", "articles"]
    if ResourceLoader.exists("res://reglages/vie_rue.gd"):
        var life: Dictionary = load("res://reglages/vie_rue.gd").defaults()
        lists.append_array(["recits", "paroles"])
        for item in life.confidences:
            french["recits/"+item.id] = item.texte
        for place in sim.get_script().get_script_constant_map().get("PLACE_NAMES", {}):
            french["recits/lieu_"+place] = place
        for item in life.paroles:
            french["paroles/"+item.id+"_1"] = item.ligne_1
            french["paroles/"+item.id+"_2"] = item.ligne_2
    var missing := []
    var braces := []
    var pattern := RegEx.create_from_string("\\{\\w+\\}")
    for key in french:
        for language in OTHERS:
            var text := tongues.translated(key, "", language)
            if text.is_empty():
                if language != "camfranglais":
                    missing.append(key+" "+language)
                continue
            for found in pattern.search_all(french[key]):
                if not found.get_string() in text:
                    braces.append(key+" "+language)
    var known := -1   # les excuses, écrites dans street_cast.gd, ne comptent pas
    for list in lists:
        known += values[list].size()
    check(missing.is_empty(), "%d répliques traduites en anglais et en pidgin %s" % [french.size(), missing])
    check(braces.is_empty(), "les traductions gardent les prix, prénoms et lieux %s" % [braces])
    check(known == french.size(), "aucune traduction ne vise une réplique absente (%d, %d)" % [known, french.size()])
    check(tongues.say("aborder/neutre_0", "Bonjour. Ça va un peu ?", "pidgin") == "Good day. You dey fine? (Bonjour. Ça va un peu ?)", "le pidgin est suivi de sa traduction")
    check(tongues.say("inconnu/x", "Une phrase.", "pidgin") == "Une phrase.", "une réplique sans traduction reste en français, sans doublon")
    values.traduction = "aucune"
    tongues.setup(1, values)
    check(not "(" in tongues.say("aborder/neutre_0", "Bonjour. Ça va un peu ?", "pidgin"), "la traduction se coupe dans F2")
    tongues.setup(2712, Settings.defaults())

func haggling() -> void:
    var sim := Sim.new()
    sim.setup(60)
    var pricing := Pricing.new()
    pricing.setup(sim)
    var clean := true
    for language in ["francais"]+OTHERS+[""]:
        for item in pricing.settings.articles:
            var talk := pricing.open_haggle(item.id, 3, "akwa", 600, {"langue":language})
            for amount in [int(talk.plancher*.7), int(talk.plancher*.9), int(talk.plancher*.95), int(talk.plancher)]:
                clean = clean and not talk.replique.is_empty() and not "{" in talk.replique
                pricing.offer(talk, amount)
            clean = clean and not talk.replique.is_empty() and not "{" in talk.replique
    check(clean, "chaque article se marchande dans chaque langue, et par gestes")
    var base := pricing.open_haggle("tomate", 3, "akwa", 600, {"langue":"francais"})
    var other := pricing.open_haggle("tomate", 3, "akwa", 600, {"langue":"anglais"})
    check(base.prix == other.prix and base.plancher == other.plancher and pricing.money(base.prix) in other.replique, "la langue ne change jamais le prix")
    check("tomatoes" in other.replique and "tomates" in other.replique and "tomates" in base.replique, "l'article est nommé dans la langue parlée : %s" % other.replique)
    var gestures := pricing.open_haggle("tomate", 3, "akwa", 600, {"langue":""})
    check(pricing.money(gestures.prix) in gestures.replique and pricing.offer(gestures, gestures.prix).etat == "accepte", "sans langue commune, l'achat reste possible : %s" % gestures.replique)

    var silent := pricing.open_haggle("tomate", 3, "akwa", 600, {"langue":"", "salue":true})
    pricing.offer(silent, 0)
    check(silent.langue == "" and silent.etat == "ouvert" and silent.replique == pricing.tongues.settings.gestes_refus,
        "une offre dérisoire est refusée par geste sans rompre la discussion")
    pricing.offer(silent, silent.prix)
    check(silent.etat == "accepte" and silent.langue == "" and pricing.money(silent.prix) in silent.replique,
        "après le refus, le prix accepté reste visible sans langue commune")

func social_replies() -> void:
    var sim := Sim.new()
    sim.setup(60, 99)
    var pricing := Pricing.new()
    pricing.setup(sim)
    var values := Settings.defaults()
    for item in values.profils:
        item.part = 1.0 if item.id == "anglais" else 0.0
    pricing.tongues.setup(99, values)
    pricing.tongues.hero(0).merge(person("bien", "non", "non", "non"), true)
    pricing.tongues.hero(1).merge(person("non", "bien", "non", "non"), true)
    var raw := sim.approach(3, 600, 1)
    var spoken := pricing.social_reply(3, raw, 1)
    var gesture := pricing.social_reply(3, raw, 0)
    check(spoken.langue == "anglais" and spoken.issue == raw.issue and spoken.id == 3 and not raw.has("langue"),
        "le salut de la simulation conserve son issue et tient compte du protagoniste")
    check(gesture.langue == "" and gesture.replique == values.gestes, "salut sans langue commune")
    for item in values.aborder:
        item.anglais = ""
    var fallback := pricing.social_reply(3, raw, 1)
    check(fallback.langue == "francais" and fallback.replique == raw.replique, "salut original sans traduction")
    var kind: String = sim.town.social.incidents.keys()[0]
    var witness := sim.incident(kind, 600, [3], false)[0]
    var reaction := pricing.social_reply(3, witness)
    check(reaction.langue == "anglais" and reaction.animation == witness.animation and reaction.delai_s == witness.delai_s and reaction.alerte == witness.alerte,
        "le témoin réagit dans sa langue en gardant animation, délai et alerte")

func records() -> void:
    var sim := Sim.new()
    sim.setup(60, 99)
    var pricing := Pricing.new()
    pricing.setup(sim)
    var card := sim.resident(3)
    var values := Settings.defaults()
    for target in ["francais", "anglais"]:
        for item in values.profils:
            item.part = 1.0 if item.id == target else 0.0
        pricing.tongues.setup(99, values)
        var expected := person("bien", "non", "non", "non") if target == "francais" else person("non", "bien", "non", "non")
        check(card.langues == expected and sim.resident(3).langues == expected, "fiche actualisée : "+target)
        var sale := pricing.open_haggle("tomate", 3, "akwa", 600)
        check(sale.langue == target, "vente dans la langue de la fiche : "+target)
    var both := person("bien", "bien", "non", "non")
    values.alternance = 1.0
    var first := pricing.tongues.render("aborder/neutre_0", "Bonjour", Tongues.common(both, both))
    var back := pricing.tongues.reply_language(first.langue, both, both, 0.5)
    var answer := pricing.tongues.render("aborder/neutre_0", "Bonjour", back)
    check(first.langue == "francais" and answer.langue == "anglais", "alternance entre bilingues")
    for item in values.aborder:
        if item.id == "neutre_0":
            item.anglais = ""
    var fallback := pricing.tongues.render("aborder/neutre_0", "Bonjour", back)
    check(fallback.langue == "francais" and fallback.replique == "Bonjour", "traduction vide")
    var none := Tongues.common(card.langues, person("bien", "non", "non", "non"))
    var gesture := pricing.tongues.render("aborder/neutre_0", "Bonjour", none)
    check(gesture.langue == "" and gesture.replique == values.gestes, "salut par gestes")

    var reaction := pricing.tongues.render("reactions/aider_0", "Laissez passer !", Tongues.own(card.langues))
    check(reaction.langue == "anglais", "réaction dans la langue de la fiche")
    var street := pricing.street_reply(3, {"lieu":"akwa/a", "activite":"vendre"}, 600)
    check(street.langue == "anglais", "langue conservée dans la vente de rue")
    for item in values.vente:
        if item.id == "annonce":
            item.anglais = ""
    var offer := pricing.open_haggle("tomate", 3, "akwa", 600)
    check(offer.langue == "francais" and offer.langue_commune == "anglais", "retour ponctuel au français")
    pricing.offer(offer, offer.prix)
    check(offer.langue == "anglais", "la réplique suivante reprend la langue commune")
