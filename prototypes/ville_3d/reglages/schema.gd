extends RefCounted
## Contrat commun des réglages modifiables : l'atelier F2 affiche et valide
## tout module décrit par ces champs, sans code propre à chaque domaine.
##
## Champ : {"id", "titre", "type", "aide" facultatif, ...}
##   texte   : max (longueur), vide (autorise un texte vide), majuscules
##   nombre  : min, max, pas, entier (vrai par défaut)
##   pourcent: valeur de 0 à 1, saisie de 0 à 100
##   heure   : minute du jour, saisie HH:MM
##   bool, couleur (#rrggbb)
##   choix   : choix = {clé: libellé}
##   jours   : liste d'entiers, 0 = lundi
##   reference: désigne une ligne d'une autre liste par son « id ». liste = nom du
##             champ liste, module = module qui la contient (sinon la page elle-même),
##             options = {clé: libellé} de choix fixes placés avant les lignes
##   liste   : champs, nom (champ servant de titre), ajout (vrai : ajouter et
##             supprimer), min_lignes, max_lignes. Chaque ligne garde un « id » stable.

static func _est_nombre(v: Variant) -> bool:
    return (v is int or v is float) and is_finite(float(v))

static func _identifiant(v: Variant) -> bool:
    return v is String and v.length()>0 and v.length()<=40 and v.is_valid_identifier()

## Retourne "" ou un message qui nomme le réglage fautif. « ou » reçoit alors
## le chemin du champ, pour que l'atelier l'affiche au bon endroit.
static func valider(champs: Array, valeurs: Variant, ou: Array = []) -> String:
    if not valeurs is Dictionary:
        return "Données de réglage illisibles."
    for c in champs:
        if not valeurs.has(c.id):
            continue   # un champ absent reprend sa valeur par défaut
        var v: Variant = valeurs[c.id]
        var faute := _faute(c,v,ou)
        if not faute.is_empty():
            ou.push_front(c.id)
            return faute
    return ""

static func _faute(c: Dictionary, v: Variant, ou: Array) -> String:
    match c.type:
        "texte":
            if not v is String or v.length()>int(c.get("max",280)) or (v.strip_edges().is_empty() and not c.get("vide",false)):
                return "%s : 1 à %d caractères." % [c.titre,int(c.get("max",280))]
            for i in v.length():
                if v.unicode_at(i)<32 or v.unicode_at(i)==127:
                    return "%s : pas de retour à la ligne." % c.titre
        "nombre":
            if not _est_nombre(v) or float(v)<float(c.min) or float(v)>float(c.max) or (c.get("entier",true) and float(v)!=floorf(float(v))):
                return "%s : entre %s et %s." % [c.titre,str(c.min),str(c.max)]
        "pourcent":
            if not _est_nombre(v) or float(v)<0 or float(v)>1:
                return "%s : entre 0 et 100 %%." % c.titre
        "heure":
            if not _est_nombre(v) or float(v)<0 or float(v)>1439 or float(v)!=floorf(float(v)):
                return "%s : heure attendue, de 00:00 à 23:59." % c.titre
        "bool":
            if not v is bool:
                return "%s : oui ou non." % c.titre
        "couleur":
            if not v is String or v.length()!=7 or not v.begins_with("#") or not v.is_valid_html_color():
                return "%s : couleur invalide." % c.titre
        "choix":
            if not v is String or not c.choix.has(v):
                return "%s : choix inconnu." % c.titre
        "reference":
            if not v is String or not (c.get("options",{}).has(v) or _identifiant(v)):
                return "%s : choix invalide." % c.titre
        "jours":
            var vus := {}
            if not v is Array or v.is_empty() or v.size()>7:
                return "%s : au moins un jour." % c.titre
            for j in v:
                if not _est_nombre(j) or float(j)!=floorf(float(j)) or float(j)<0 or float(j)>6 or vus.has(int(j)):
                    return "%s : jours invalides." % c.titre
                vus[int(j)] = true
        "liste":
            if not v is Array or v.size()<int(c.get("min_lignes",0)) or v.size()>int(c.get("max_lignes",40)):
                return "%s : de %d à %d lignes." % [c.titre,int(c.get("min_lignes",0)),int(c.get("max_lignes",40))]
            var ids := {}
            for i in v.size():
                if not v[i] is Dictionary or not _identifiant(v[i].get("id")) or ids.has(v[i].id):
                    return "%s : identifiant absent ou en double." % c.titre
                ids[v[i].id] = true
                var faute := valider(c.champs,v[i],ou)
                if not faute.is_empty():
                    ou.push_front(v[i].id)
                    return "%s, %s" % [str(v[i].get(c.get("nom","id"),v[i].id)),faute]
        _:
            return "%s : type de réglage inconnu." % c.titre
    return ""

## Ne garde que les champs du schéma, complète avec les valeurs par défaut et
## rend aux entiers leur type (JSON ne connaît que les nombres à virgule).
static func normaliser(champs: Array, defauts: Dictionary, valeurs: Dictionary) -> Dictionary:
    var res := {}
    for c in champs:
        var v: Variant = valeurs.get(c.id,defauts.get(c.id))
        match c.type:
            "nombre": v = int(v) if c.get("entier",true) else float(v)
            "heure": v = int(v)
            "pourcent": v = float(v)
            "texte": v = v.strip_edges().to_upper() if c.get("majuscules",false) else v.strip_edges()
            "jours":
                v = v.map(func(j): return int(j))
                v.sort()
            "liste": v = _lignes(c,defauts.get(c.id,[]),v)
        res[c.id] = v
    return res

static func _lignes(c: Dictionary, defauts: Array, lignes: Array) -> Array:
    var modele := {}
    for d in defauts:
        modele[d.id] = d
    var vus := {}
    var res := []
    for l in lignes:
        var base: Dictionary = modele.get(l.id,vierge(c.champs))
        var n := normaliser(c.champs,base,l)
        n["id"] = l.id
        vus[l.id] = true
        res.append(n)
    # Une ligne livrée plus tard apparaît aussi dans un ancien profil, si la
    # liste est fixe. Dans une liste libre, son absence est un choix.
    if not c.get("ajout",false):
        for d in defauts:
            if not vus.has(d.id):
                res.append(d.duplicate(true))
        res = res.filter(func(l): return modele.has(l.id))
    return res

static func vierge(champs: Array) -> Dictionary:
    var res := {}
    for c in champs:
        if c.has("defaut"):
            res[c.id] = c.defaut
            continue
        match c.type:
            "texte": res[c.id] = "" if c.get("vide",false) else "À écrire"
            "nombre": res[c.id] = c.min
            "pourcent": res[c.id] = 0.0
            "heure": res[c.id] = 480
            "bool": res[c.id] = false
            "couleur": res[c.id] = "#808080"
            "choix": res[c.id] = c.choix.keys()[0]
            "reference": res[c.id] = c.get("options",{"":""}).keys()[0]
            "jours": res[c.id] = [0,1,2,3,4,5,6]
            "liste": res[c.id] = []
    return res

## Lignes visées par une référence : dans un autre module, sinon dans la liste la
## plus proche en remontant de la ligne vers la page.
static func lignes_visees(c: Dictionary, portee: Array, modules: Dictionary) -> Array:
    if c.has("module"):
        return modules.get(c.module,{}).get(c.liste,[])
    for i in range(portee.size()-1,-1,-1):
        if portee[i].has(c.liste):
            return portee[i][c.liste]
    return []

## Après validation : chaque référence désigne une ligne qui existe encore.
static func references(champs: Array, valeurs: Dictionary, portee: Array, modules: Dictionary, ou: Array = []) -> String:
    var ici := portee+[valeurs]
    for c in champs:
        if c.type=="reference" and not c.get("options",{}).has(valeurs[c.id]):
            var visee: String = valeurs[c.id]
            if not lignes_visees(c,ici,modules).any(func(l): return l.id==visee):
                ou.push_front(c.id)
                return "%s : ce qui était choisi n'existe plus." % c.titre
        elif c.type=="liste":
            for l in valeurs[c.id]:
                var faute := references(c.champs,l,ici,modules,ou)
                if not faute.is_empty():
                    ou.push_front(l.id)
                    ou.push_front(c.id)
                    return "%s, %s" % [str(l.get(c.get("nom","id"),l.id)),faute]
    return ""

static func nouvel_id(lignes: Array) -> String:
    var n := lignes.size()+1
    while lignes.any(func(l): return l.id=="ligne_%d" % n):
        n += 1
    return "ligne_%d" % n
