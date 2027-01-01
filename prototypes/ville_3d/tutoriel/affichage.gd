extends Control
## Bandeau discret en haut à gauche, sans menu bloquant ni capture de souris.
## Suit la charte visuelle commune de res://interface/style.gd (polices, couleurs,
## échelle d'accessibilité et contraste fort).

const VV = preload("res://interface/style.gd")
const Parcours = preload("res://tutoriel/parcours.gd")

const ICONES := {
	"marche": "sneaker-move",
	"telephone": "phone",
	"carte": "map-trifold",
	"rencontre": "chat-circle-text",
	"termine": "check",
	"passe": "check",
}

var donnees: Dictionary = {}
var masque: bool = false
var _rect_dernier: Rect2 = Rect2()

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	focus_mode = FOCUS_NONE

func actualiser(nouvelles_donnees: Dictionary, est_masque: bool = false) -> void:
	donnees = nouvelles_donnees
	masque = est_masque
	visible = not masque and not donnees.is_empty()
	if not visible:
		_rect_dernier = Rect2()
	queue_redraw()

## Retourne le rectangle occupé à l'écran (pour les tests de non-chevauchement HUD).
func rect_occupe() -> Rect2:
	if not visible or donnees.is_empty():
		return Rect2()
	return _calculer_rect()

func _calculer_rect() -> Rect2:
	var e := VV.echelle_texte
	var vue := size if size.x > 100.0 and size.y > 100.0 else Vector2(1920.0, 1080.0)
	var marge_x := 28.0
	var marge_y := 20.0
	var largeur := clampf(500.0 * e, 360.0, maxf(360.0, vue.x - 470.0))
	var interieur := largeur - 44.0
	var texte: String = str(donnees.get("texte", ""))
	var hauteur_texte := 0.0
	if not texte.is_empty():
		hauteur_texte = VV.police("texte").get_multiline_string_size(
			texte, HORIZONTAL_ALIGNMENT_LEFT, interieur, VV.taille(20)
		).y
	var hauteur := 48.0 * e + hauteur_texte + 18.0 * e
	var etat: String = str(donnees.get("etat", ""))
	if etat == Parcours.ETAT_ACTIF:
		if float(donnees.get("progression", -1.0)) >= 0.0:
			hauteur += 12.0 * e
		hauteur += 42.0 * e
		if _passer_sur_deuxieme_ligne(interieur, e):
			hauteur += 24.0 * e
	return Rect2(marge_x, marge_y, largeur, hauteur)

func _ligne_passer() -> String:
	var raccourci := "Croix gauche" if bool(donnees.get("mode_manette", false)) else "F8"
	return "%s  %s" % [raccourci, str(donnees.get("libelle_passer", "Passer les conseils"))]

func _largeur_touche(touche_str: String, e: float) -> float:
	if touche_str.is_empty():
		return 0.0
	var cote := 28.0 * e
	return maxf(cote, VV.largeur(touche_str, "gras", 28.0 * 0.6) + cote * 0.6)

func _passer_sur_deuxieme_ligne(interieur: float, e: float) -> bool:
	var touche_str: String = str(donnees.get("touche", ""))
	if touche_str.is_empty():
		return false
	var l_touche := _largeur_touche(touche_str, e)
	var l_passer := VV.largeur(_ligne_passer(), "texte", 16)
	return l_touche + l_passer + 20.0 > interieur

func _draw() -> void:
	if masque or donnees.is_empty():
		_rect_dernier = Rect2()
		return
	var r := _calculer_rect()
	_rect_dernier = r
	var e := VV.echelle_texte
	var etat: String = str(donnees.get("etat", ""))
	var accent: Color = VV.WOURI if etat in [Parcours.ETAT_TRANSITION, Parcours.ETAT_TERMINE] else (
		VV.GRIS if etat == Parcours.ETAT_PASSE else VV.TAXI
	)

	# Fond lisible sans masquer la rue : renforcé si le réglage « contraste fort » est actif.
	var boite := StyleBoxFlat.new()
	boite.bg_color = Color(VV.NUIT, 0.92 if VV.contraste_fort else 0.76)
	boite.set_corner_radius_all(10)
	boite.set_border_width_all(1)
	boite.border_color = Color(accent, 0.42)
	boite.shadow_size = 10
	boite.shadow_color = Color(0, 0, 0, 0.32)
	boite.draw(get_canvas_item(), r)

	# Trait d'accentuation à gauche.
	draw_rect(Rect2(r.position.x, r.position.y + 8.0, 5.0, r.size.y - 16.0), accent)

	var x := r.position.x + 22.0
	var y := r.position.y + 30.0 * e
	var id_etape: String = str(donnees.get("id", ""))
	var nom_icone: String = "check" if etat == Parcours.ETAT_TRANSITION else str(ICONES.get(id_etape, "check"))
	VV.icone(self, nom_icone, Vector2(x + 13.0 * e, y - 8.0 * e), 26.0 * e, accent, false)

	var titre: String = str(donnees.get("titre", ""))
	VV.texte(self, Vector2(x + 34.0 * e, y), titre, "enseigne", 26, accent, 0, false)

	# Indicateur d'avancement (pastilles + compteur texte pour l'accessibilité).
	var total: int = maxi(1, int(donnees.get("total", 4)))
	var etapes: Array = donnees.get("etapes", Parcours.ORDRE)
	var acquis: Dictionary = donnees.get("acquis", {})
	var droite := r.end.x - 16.0
	var compteur := "%d/%d" % [int(donnees.get("acquis_total", 0)), total]
	var l_compteur := VV.texte(self, Vector2(droite, y - 2.0 * e), compteur, "gras", 17, VV.GRIS, 2, false)
	var px := droite - l_compteur - 14.0
	for i in range(etapes.size() - 1, -1, -1):
		var eid: String = str(etapes[i])
		var fait: bool = bool(acquis.get(eid, false))
		var courant: bool = eid == id_etape and etat == Parcours.ETAT_ACTIF
		var centre := Vector2(px, y - 8.0 * e)
		if fait:
			draw_circle(centre, 5.0 * e, VV.WOURI, true, -1, true)
		elif courant:
			draw_circle(centre, 5.5 * e, VV.TAXI, true, -1, true)
		else:
			draw_arc(centre, 4.5 * e, 0.0, TAU, 16, Color(VV.CRAIE, 0.45), 1.8, true)
		px -= 15.0 * e

	y += 12.0 * e
	var texte: String = str(donnees.get("texte", ""))
	var largeur_texte := r.size.x - 44.0
	var h_texte := VV.paragraphe(self, Vector2(x, y + 16.0 * e), texte, "texte", 20, largeur_texte, VV.CRAIE, 0, false)
	y += h_texte + 16.0 * e

	if etat == Parcours.ETAT_ACTIF:
		var prog: float = float(donnees.get("progression", -1.0))
		if prog >= 0.0:
			var barre := Rect2(x, y, largeur_texte, 5.0 * e)
			draw_rect(barre, Color(VV.CRAIE, 0.18))
			draw_rect(Rect2(barre.position, Vector2(barre.size.x * clampf(prog, 0.0, 1.0), barre.size.y)), VV.TAXI)
			y += 12.0 * e
		var touche_str: String = str(donnees.get("touche", ""))
		var ligne_passer := _ligne_passer()
		if not touche_str.is_empty():
			VV.touche(self, Vector2(x, y), touche_str, 28.0)
			if _passer_sur_deuxieme_ligne(largeur_texte, e):
				VV.texte(self, Vector2(x, y + 48.0 * e), ligne_passer, "texte", 16, VV.GRIS, 0, false)
			else:
				VV.texte(self, Vector2(droite, y + 20.0 * e), ligne_passer, "texte", 16, VV.GRIS, 2, false)
		else:
			VV.texte(self, Vector2(x, y + 20.0 * e), ligne_passer, "texte", 16, VV.GRIS, 0, false)
