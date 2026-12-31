extends "res://mission.gd"
## Mission décrite par des données (reglages/missions.gd). Même contrat que
## mission.gd : le téléphone, le carnet et le repère ne voient pas de différence.
const Passants = preload("res://reglages/passants.gd")
var fiche: Dictionary = {}
var parcours: Array = []         ## identifiants des étapes déjà faites, dans l'ordre
var bonus := 0
var primes: Array = []           ## réponses dont le supplément est déjà compté : "étape/réponse"
var en_choix := ""               ## étape dont on attend la réponse
var localiser := Callable()      ## (id de passant) -> Vector3, INF s'il est absent
var nommer := Callable()         ## (id de passant) -> nom affiché
var sac = null                   ## inventaire.gd ; sans lui, aucun objet n'est exigé

func _init(donnees: Dictionary) -> void:
    identifiant = donnees.id
    regler(donnees)

func regler(donnees: Dictionary) -> void:
    fiche = donnees.duplicate(true)
    textes = {"titre":fiche.titre,"contact":fiche.contact,"recompense":fiche.recompense,"rayon":fiche.rayon,"appel":fiche.appel,"manque":fiche.manque,"choix_1":"","choix_2":""}
    lieux.clear()
    for e in fiche.etapes:
        lieux[e.id] = {"id":e.id,"nom":e.but,"but":e.but,"texte":e.message,"x":Passants.x_de(e.trottoir,e.cote),"z":e.z}
    match stage:
        "incoming": note = textes.manque if reportee else textes.appel
        "completed": pass
        "choice":
            if lieux.has(en_choix) and not etape(en_choix).choix.is_empty():
                _presenter_choix()
            else:
                _suivre("suivante",en_choix)
        _:
            # Étape supprimée pendant la mission : reprendre à la première pas encore faite.
            if lieux.has(stage):
                note = lieux[stage].texte
            else:
                _commencer(_premiere_a_faire())

func etape(id: String) -> Dictionary:
    for e in fiche.etapes:
        if e.id==id:
            return e
    return {}

func _premiere_a_faire() -> String:
    for e in fiche.etapes:
        if not e.id in parcours:
            return e.id
    return ""

func _commencer(id: String) -> void:
    en_choix = ""
    if id.is_empty():
        finish("fin")
        return
    stage = id
    note = lieux[id].texte

## Cette mission s'adresse-t-elle à ce protagoniste ?
func pour(character: int) -> bool:
    return fiche.qui in ["tous",str(character)]

func accept(character: int) -> bool:
    if stage!="incoming" or fiche.etapes.is_empty() or not pour(character):
        return false
    owner = character
    reportee = false
    _commencer(fiche.etapes[0].id)
    return true

func target_position() -> Vector3:
    if not lieux.has(stage):
        return Vector3.INF
    var qui: String = etape(stage).personne
    if not qui.is_empty() and localiser.is_valid():
        var la: Vector3 = localiser.call(qui)
        if la.is_finite():
            return Vector3(la.x,0,la.z)
    return super()

func interact(character: int, position: Vector3) -> bool:
    replique = {}
    if character!=owner or not lieux.has(stage):
        return false
    var but := target_position()
    if Vector2(position.x-but.x,position.z-but.z).length()>float(textes.rayon):
        return false
    var e := etape(stage)
    var refaite: bool = e.id in parcours   # retour en arrière : les objets ont déjà changé de main
    if sac!=null and not refaite:
        for objet in [e.get("exige",""),e.donne]:
            if not objet.is_empty() and not sac.possede(owner,objet):
                note = "Il te manque : %s." % sac.nom(objet)
                return false
        if not e.recoit.is_empty() and not sac.possede(owner,e.recoit) and not sac.recevoir(owner,e.recoit):
            note = "Ton sac est plein. Pose quelque chose d'abord."
            return false
        if not e.donne.is_empty():
            sac.retirer(owner,e.donne)
    if not e.replique.is_empty():
        replique = {"qui":nommer.call(e.personne) if not e.personne.is_empty() and nommer.is_valid() else fiche.contact,"texte":e.replique,"id":e.personne}
    if not refaite:
        parcours.append(e.id)
    if e.choix.is_empty():
        _suivre(e.suite,e.id)
    else:
        en_choix = e.id
        _presenter_choix()
    return true

func _presenter_choix() -> void:
    stage = "choice"
    var e := etape(en_choix)
    note = e.question if not e.question.is_empty() else e.message
    for i in 2:
        textes["choix_%d" % (i+1)] = e.choix[i].texte if i<e.choix.size() else ""

func _suivre(suite: String, depuis: String) -> void:
    var ids: Array = fiche.etapes.map(func(e): return e.id)
    if suite=="fin":
        finish("fin")
    elif ids.has(suite):
        _commencer(suite)
    elif not ids.has(depuis):
        _commencer(_premiere_a_faire())
    else:
        var rang := ids.find(depuis)+1
        _commencer(ids[rang] if rang<ids.size() else "")

func choose(character: int, option: int) -> bool:
    if stage!="choice" or character!=owner or option<1 or option>etape(en_choix).choix.size():
        return false
    var c: Dictionary = etape(en_choix).choix[option-1]
    outcome = c.id
    var prime := "%s/%s" % [en_choix,c.id]
    if not prime in primes:
        primes.append(prime)
        bonus += int(c.bonus)
    _suivre(c.suite,en_choix)
    if not c.resultat.is_empty():
        note = c.resultat+(" + "+montant(reward) if stage=="completed" and reward>0 else "")
    return true

func reponses() -> Array:
    return etape(en_choix).choix.map(func(c): return c.texte) if stage=="choice" else []

func finish(result: String) -> void:
    if stage=="completed":
        return
    stage = "completed"
    if outcome.is_empty():
        outcome = result
    reward = maxi(0,int(textes.recompense)+bonus)
    note = str(fiche.texte_fin)+(" + "+montant(reward) if reward>0 else "")

func etapes() -> Array:
    var res := []
    for id in parcours:
        if lieux.has(id) and id!=stage:
            res.append([lieux[id].but,true])
    if stage=="choice":
        res.append(["Répondre au téléphone",false])
    elif lieux.has(stage):
        res.append([lieux[stage].but,false])
    return res

func snapshot() -> Dictionary:
    return super().merged({"parcours":parcours.duplicate(),"bonus":bonus,"primes":primes.duplicate(),"en_choix":en_choix})

func restore(d: Dictionary) -> bool:
    var s: Variant = d.get("stage")
    var chemin: Variant = d.get("parcours")
    if not s is String or not (s in ["incoming","completed"] or lieux.has(s) or (s=="choice" and lieux.has(d.get("en_choix","")) and not etape(d.en_choix).choix.is_empty())):
        return false
    if not _etat_lisible(d) or not chemin is Array or not chemin.all(func(v): return v is String) or not (d.get("bonus") is int or d.get("bonus") is float):
        return false
    var comptees: Variant = d.get("primes",[])
    if not comptees is Array or not comptees.all(func(v): return v is String):
        return false
    parcours = chemin.duplicate()
    primes = comptees.duplicate()
    bonus = int(d.bonus)
    en_choix = d.get("en_choix","")
    _reprendre(d)
    if stage=="choice":
        var garde := note
        _presenter_choix()
        note = garde
    return true
