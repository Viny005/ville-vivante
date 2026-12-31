extends "base.gd"
## Planche de référence : cinq écrans du téléphone.
const Telephone = preload("../composants/telephone.gd")
var pages := ["accueil","appel","monisawa","kongossa","taxi"]
var appareils := []

func construire() -> void:
    var fond := TextureRect.new()
    fond.texture = VV.ressource("objets/natte_couleur.webp")
    fond.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    fond.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    fond.modulate = Color(.34,.36,.36)
    add_child(fond)
    fond.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    for i in pages.size():
        var t := Telephone.new()
        t.etat = etat
        t.libre = true
        t.inclinaison = Vector3(84,0,[-3,2,0,-2,3][i])
        t.size = Vector2(600,900)
        t.position = Vector2(-70+i*366,86)
        add_child(t)
        t.sortie = 1.0
        t.montrer(pages[i])
        appareils.append(t)
