extends RefCounted
## Ce qu'on porte par-dessus sa tenue : gilet, casque et bottes de chantier, blouson de
## moto-taxi, imperméable sous la pluie. Affichage seulement. Fiche : docs/TENUES_DOUALA.md.
const Matieres = preload("res://apparence/matieres.gd")
const DOSSIER := "res://apparence/accessoires/%s_%s.res"
const PORTEE := 45.0   ## mètres : au-delà, la pièce ne se distingue plus
const CHANTIER := ["macon","docker"]
## Couleurs relevées sur les photos ou courantes ; aucune n'est réservée à un corps réel.
const COULEURS := {
    "gilet":["#e8571c","#e8571c","#c8d42a"],"casque":["#e3b51f","#e9e6dc","#e3b51f","#d8661f"],
    "bottes":["#23251f","#2f3a2a","#23251f"],"blouson":["#2c3f55","#4a4d50","#5a2a2c","#3d4a34","#26262a"],
    "impermeable":["#d9b22a","#2f5f8f","#3c6b4a","#7d8488"]}
const FIXES := {"bandes":["#c9ccc8",.32],"garniture":["#17191c",.6]}
const RUGOSITES := {"gilet":.75,"casque":.35,"bottes":.5,"blouson":.72,"impermeable":.42}
## Pièces de la tenue qui disparaissent dessous.
const CACHE := {"casque":["_casquette","_foulard"],"impermeable":["_casquette","_foulard","_nattes","_sac"],"gilet":["_sac"],"blouson":["_sac"]}
static var _matieres: Dictionary = {}

## Pièces d'une personne, d'après son métier, son numéro et le temps qu'il fait.
static func choisir(r: Dictionary, dimanche: bool, mouille: bool) -> Array[String]:
    var pieces: Array[String] = []
    if r.mineur:
        return pieces
    var part := fposmod(int(r.id)*.7548777,1.0)
    if mouille and Matieres.valeurs.habits_pluie and part<.7:
        pieces.append("impermeable")
        return pieces
    if not Matieres.valeurs.habits_travail or dimanche:
        return pieces
    var metier: String = r.get("metier","")
    if metier in CHANTIER:
        pieces.assign(["gilet","casque","bottes"])
    elif metier=="mototaxi" and part<.75:
        pieces.append("blouson")
    return pieces

static func existe(modele: String, piece: String) -> bool:
    return ResourceLoader.exists(DOSSIER % [modele,piece])

## Pose les pièces taillées pour ce modèle et retire les autres ; renvoie celles qui sont portées.
static func equiper(personne: Node3D, modele: String, pieces: Array, numero: int) -> Array[String]:
    var squelette: Skeleton3D = personne.squelette
    for ancienne in squelette.get_children():
        if ancienne.has_meta("accessoire"):
            squelette.remove_child(ancienne)
            ancienne.queue_free()
    var portees: Array[String] = []
    for piece: String in pieces:
        if not existe(modele,piece):
            continue
        var maille := MeshInstance3D.new()
        maille.name = "Accessoire_"+piece
        maille.set_meta("accessoire",true)
        maille.mesh = load(DOSSIER % [modele,piece])
        maille.skin = maille.mesh.get_meta("attaches")
        maille.visibility_range_end = PORTEE
        for i in maille.mesh.get_surface_count():
            maille.set_surface_override_material(i,_matiere(maille.mesh.surface_get_name(i),piece,numero))
        squelette.add_child(maille)
        maille.skeleton = NodePath("..")
        portees.append(piece)
    for maille: MeshInstance3D in squelette.find_children("*","MeshInstance3D",true,false):
        if maille.has_meta("accessoire"):
            continue
        # Les couches plutôt que la visibilité, que matieres.gd règle selon la distance.
        var dessous := portees.any(func(piece): return CACHE.get(piece,[]).any(func(nom): return nom in String(maille.name)))
        maille.layers = 0 if dessous else 1
    return portees

static func _matiere(surface: String, piece: String, numero: int) -> StandardMaterial3D:
    var couleur: String = FIXES[surface][0] if FIXES.has(surface) else COULEURS[piece][posmod(numero*7+3,COULEURS[piece].size())]
    var cle := surface+couleur
    if not _matieres.has(cle):
        var matiere := StandardMaterial3D.new()
        matiere.albedo_color = Color(couleur)
        matiere.roughness = FIXES[surface][1] if FIXES.has(surface) else RUGOSITES[piece]
        matiere.cull_mode = BaseMaterial3D.CULL_DISABLED
        _matieres[cle] = matiere
    return _matieres[cle]
