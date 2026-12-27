extends "res://sons/ambiance.gd"
## Même ambiance sonore, dosée selon la zone où l'on se trouve : fond propre à chaque
## zone, passage progressif, heure et pluie. Réglages : reglages/zones_sonores.gd, touche F2.
## Guide : docs/AMBIANCES_PAR_ZONE.md.
const Zones = preload("res://reglages/zones_sonores.gd")
const FICHIERS := "res://ambiances/fichiers/"
const PASSAGE := 2.5                    ## secondes pour rejoindre un nouveau mélange, même après un saut
## Moments de la journée entre lesquels la vie d'une zone varie peu à peu.
const MOMENTS := [[0,"nuit"],[270,"nuit"],[420,"matin"],[780,"jour"],[1170,"soir"],[1440,"nuit"]]
const DOSES := {"foule":"voix","marche":"marche","pluie_fine":"pluie","pluie_forte":"pluie","insectes":"nature","grenouilles":"nature","oiseaux":"nature"}

var zones: Dictionary = Zones.defaults()
var melange := {}                       ## profil -> part de 0 à 1, somme égale à 1 ; vide hors de toute zone
var _fonds := {}
var _doses := {}
var _animaux := 1.0

func installer(world: Node3D) -> void:
    for nom: String in Zones.FONDS:
        if COUCHES.has(nom):
            continue
        var lecteur := AudioStreamPlayer.new()
        lecteur.stream = load(FICHIERS+nom+".ogg")
        lecteur.stream.loop = true
        lecteur.volume_db = MUET
        add_child(lecteur)
        _fonds[nom] = lecteur
    super(world)
    for nom in _fonds:
        _fonds[nom].bus = FAMILLES.circulation
    for nom in _couches:
        _couches[nom].set_meta("couche",nom)

func regler(donnees: Dictionary) -> void:
    zones = monde.configuration.data.modules.get(Zones.CLE,Zones.defaults())
    super(donnees)

func avancer(delta: float) -> void:
    var voulu := parts(quartier(),monde.actor().global_position,zones) if zones.actif else {}
    melange = rapprocher(melange,voulu,delta/PASSAGE)
    _doses = doser(melange,monde.game_minute()%1440,zones)
    super(delta)
    if reglages.actif:
        for nom in _fonds:
            _doser(_fonds[nom],niveaux.ville*_doses.get(nom,0.0),COUCHES.ville[1])

func quartier() -> String:
    var nom: Variant = monde.get("quartier")
    return "akwa" if nom==null else str(nom)

# --- Calculs sans effet de bord ------------------------------------------------

## Part de chaque profil à cet endroit, somme égale à 1. Sur une limite commune, moitié-moitié.
## Une zone « dessus » prend sa part d'abord ; les autres se partagent le reste.
static func parts(ou: String, position: Vector3, r: Dictionary) -> Dictionary:
    var couches := [{},{}]
    for z in r.zones:
        if z.quartier!=ou:
            continue
        # Distance à la limite : négative dedans, positive dehors.
        var x := maxf(z.ouest-position.x,position.x-z.est)
        var y := maxf(z.nord-position.z,position.z-z.sud)
        var ecart := Vector2(x,y).length() if x>0 and y>0 else maxf(x,y)
        var poids := clampf(.5-ecart/float(r.fondu),0,1)
        var couche: Dictionary = couches[int(z.dessus)]
        if poids>couche.get(z.profil,0.0):
            couche[z.profil] = poids
    var dessous := _somme(couches[0])
    var dessus := _somme(couches[1])
    var res := {}
    if dessous+dessus<=0.0:
        return res
    var part := 1.0 if dessous==0.0 else minf(dessus,1.0)
    for i in 2:
        for profil in couches[i]:
            res[profil] = res.get(profil,0.0)+(part*couches[i][profil]/dessus if i==1 else (1.0-part)*couches[i][profil]/dessous)
    return res

static func _somme(valeurs: Dictionary) -> float:
    return valeurs.values().reduce(func(a,b): return a+b,0.0)

## Avance vers le mélange voulu. Entrer dans la première zone, ou quitter la dernière, est immédiat.
static func rapprocher(actuel: Dictionary, voulu: Dictionary, pas: float) -> Dictionary:
    if actuel.is_empty() or voulu.is_empty():
        return voulu
    var res := {}
    var ecart := 0.0
    for profil in actuel.keys()+voulu.keys():
        ecart = maxf(ecart,absf(voulu.get(profil,0.0)-actuel.get(profil,0.0)))
    var part := 1.0 if ecart<=pas else pas/ecart
    for profil in actuel.keys()+voulu.keys():
        var valeur := lerpf(actuel.get(profil,0.0),voulu.get(profil,0.0),part)
        if valeur>0.0:
            res[profil] = valeur
    return res

## Vie d'une zone à cette minute, de 0 à 1.
static func vie(profil: Dictionary, minute: int) -> float:
    for i in range(1,MOMENTS.size()):
        if minute<=MOMENTS[i][0]:
            var part := inverse_lerp(MOMENTS[i-1][0],MOMENTS[i][0],minute)
            return lerpf(profil[MOMENTS[i-1][1]],profil[MOMENTS[i][1]],part)
    return profil.nuit

## Dose de chaque fond et de chaque réglage de profil. Vide : ambiance d'origine, sans zone.
static func doser(parts_zones: Dictionary, minute: int, r: Dictionary) -> Dictionary:
    var res := {}
    if parts_zones.is_empty():
        return res
    for cle in Zones.FONDS.keys()+["voix","marche","pluie","nature","klaxons","motos","animaux"]:
        res[cle] = 0.0
    for p in r.profils:
        var part: float = parts_zones.get(p.id,0.0)
        var anime := part*vie(p,minute)
        # Fonds sans rapport entre eux : on additionne les puissances, pour un passage sans creux.
        res[p.fond] += part*pow(p.niveau*vie(p,minute),2)
        for cle in ["voix","marche","klaxons","motos"]:
            res[cle] += anime*p[cle]
        for cle in ["pluie","nature","animaux"]:
            res[cle] += part*p[cle]
    for fond in Zones.FONDS:
        res[fond] = sqrt(res[fond])
    return res

# --- Branchement sur l'ambiance d'origine ----------------------------------------

func lire_contexte(joueur: Vector3) -> Dictionary:
    var c := super(joueur)
    c.secteur_reel = c.secteur
    c.zones = true
    # Le marché s'entend selon la zone sonore, pas seulement dans le secteur des commerces.
    if _doses.get("marche",0.0)>0.0:
        c.secteur = "commerces"
        c.ouvert = monde.conditions.conditions("commerces",c.minute).open
    return c

func _placer(joueur: Vector3, c: Dictionary) -> void:
    var reel := c.duplicate()
    reel.secteur = c.secteur_reel
    super(joueur,reel)

func _doser(lecteur: Node, part: float, plein: float) -> void:
    if lecteur.has_meta("couche"):
        var nom: String = lecteur.get_meta("couche")
        part *= _doses.get(DOSES.get(nom,nom),1.0)
    super(lecteur,part,plein)

func _evenements(joueur: Vector3, c: Dictionary, delta: float) -> void:
    if _doses.is_empty() or not c.has("zones"):
        super(joueur,c,delta)
        return
    var general := reglages
    reglages = general.duplicate()
    reglages.klaxons *= _doses.klaxons
    reglages.motos *= _doses.motos
    _animaux = _doses.animaux
    super(joueur,c,delta)
    _animaux = 1.0
    reglages = general

func _jouer(nom: String, ou: Vector3, famille: String, niveau: float) -> void:
    if nom in ["chien","coq"] and _hasard.randf()>=_animaux:
        return
    super(nom,ou,famille,niveau)

func _tout_arreter() -> void:
    super()
    for nom in _fonds:
        _fonds[nom].stop()
