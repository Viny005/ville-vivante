extends PanelContainer
## Atelier de réglages local, ouvert volontairement par F2. Les pages « monde »
## (personnages, rencontres, météo) sont écrites ici ; toutes les autres sont
## construites depuis les schémas de res://reglages/, sans code d'affichage propre.
signal apply_requested(draft: Dictionary)
signal close_requested
const Config = preload("res://game_config.gd")
const Rendu = preload("res://rendu.gd")
const Visuels = preload("res://reglages_visuels.gd")
const Registre = preload("res://reglages/registre.gd")
const Schema = preload("res://reglages/schema.gd")
const VV = preload("res://interface/style.gd")
const EVENT_TITLES := ["Indication dans le quartier d'affaires","Service de jour","Invitation en soirée","Retour de nuit","Rue sombre","Livraison du week-end","Rencontre unique"]
const JOURS := ["L","M","M","J","V","S","D"]
const LARGEUR := 640.0
var name_fields: Array[LineEdit] = []
var duration_fields: Dictionary = {}
var weather_fields: Dictionary = {}
var graphics_fields: Dictionary = {}
var architecture_fields: Dictionary = {}
var sign_fields: Array[LineEdit] = []
var event_fields: Array[Dictionary] = []
var visual_fields: Dictionary = {}
var lecteurs: Dictionary = {}        ## module -> fonction qui relit la page
## Pages propres à l'atelier ; celles des modules viennent de Registre.
const PAGES := {"protagonistes":"Personnages principaux","temps":"Temps et rythme","meteo":"Météo et ambiance","graphismes":"Graphismes","rue":"Rue et enseignes","modeles":"Modèles détaillés","rencontres":"Rencontres spontanées"}
var pages: Dictionary = {}           ## clé -> VBoxContainer
var entrees: Dictionary = {}         ## clé -> bouton du sommaire
var page := "protagonistes"
var form: VBoxContainer              ## page en cours de construction
var zone_pages: VBoxContainer
var sommaire: VBoxContainer
var recherche: LineEdit
var titre_page: Label
var feedback: Label
var bilan: Label
var defilement: ScrollContainer
var draft: Dictionary
var base: Dictionary                 ## configuration active, pour signaler ce qui a changé
var closing: Button
var _en_attente := false
var _references: Array[Dictionary] = []   ## [{noeud, remplir}] : listes de choix à tenir à jour
var _construction := false

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    theme = _theme()
    var fond := StyleBoxFlat.new()
    fond.bg_color = Color(VV.NUIT,.965)
    fond.content_margin_left = 64
    fond.content_margin_right = 64
    fond.content_margin_top = 40
    fond.content_margin_bottom = 34
    add_theme_stylebox_override("panel",fond)
    var stack := VBoxContainer.new()
    stack.add_theme_constant_override("separation",18)
    add_child(stack)
    var tete := HBoxContainer.new()
    stack.add_child(tete)
    var titre := _texte("Atelier","enseigne",54)
    titre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    tete.add_child(titre)
    recherche = LineEdit.new()
    recherche.placeholder_text = "Chercher un réglage"
    recherche.custom_minimum_size.x = 420
    recherche.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    recherche.clear_button_enabled = true
    recherche.text_changed.connect(_filtrer)
    tete.add_child(recherche)
    var corps := HBoxContainer.new()
    corps.size_flags_vertical = Control.SIZE_EXPAND_FILL
    corps.add_theme_constant_override("separation",56)
    stack.add_child(corps)
    sommaire = VBoxContainer.new()
    sommaire.custom_minimum_size.x = 440
    sommaire.add_theme_constant_override("separation",2)
    corps.add_child(sommaire)
    var droite := VBoxContainer.new()
    droite.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    droite.add_theme_constant_override("separation",14)
    corps.add_child(droite)
    titre_page = _texte("","enseigne",40,VV.TAXI)
    droite.add_child(titre_page)
    defilement = ScrollContainer.new()
    defilement.size_flags_vertical = Control.SIZE_EXPAND_FILL
    defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    defilement.follow_focus = true
    droite.add_child(defilement)
    zone_pages = VBoxContainer.new()
    zone_pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    defilement.add_child(zone_pages)
    feedback = _texte("","gras",26,VV.LATERITE)
    feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    stack.add_child(feedback)
    var actions := HBoxContainer.new()
    actions.add_theme_constant_override("separation",16)
    stack.add_child(actions)
    var save := _bouton("Enregistrer",_submit)
    _colorer(save,VV.TAXI,VV.NUIT)
    actions.add_child(save)
    closing = _bouton("Fermer sans appliquer",func(): close_requested.emit())
    actions.add_child(closing)
    bilan = _texte("","texte",24,VV.GRIS)
    bilan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    actions.add_child(bilan)
    actions.add_child(_bouton("Rétablir cette page",_retablir_page))
    actions.add_child(_bouton("Tout rétablir",func(): _remplir(Config.defaults())))
    hide()

# --- Apparence -------------------------------------------------------------

func _boite(c: Color, marge: float = 14.0) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = c
    s.set_corner_radius_all(6)
    s.content_margin_left = marge
    s.content_margin_right = marge
    s.content_margin_top = 8
    s.content_margin_bottom = 8
    return s

func _theme() -> Theme:
    var t := Theme.new()
    t.default_font = VV.police("texte")
    t.default_font_size = 25
    var champ := _boite(Color(1,1,1,.09))
    var actif := _boite(Color(1,1,1,.09))
    actif.draw_center = false
    actif.border_color = VV.TAXI
    actif.set_border_width_all(3)
    for genre in ["LineEdit","Button","OptionButton","ColorPickerButton"]:
        t.set_stylebox("normal",genre,champ)
        t.set_stylebox("read_only",genre,champ)
        t.set_stylebox("hover",genre,_boite(Color(1,1,1,.17)))
        t.set_stylebox("pressed",genre,_boite(Color(1,1,1,.22)))
        t.set_stylebox("focus",genre,actif)
        t.set_color("font_color",genre,VV.CRAIE)
    t.set_color("font_placeholder_color","LineEdit",Color(VV.CRAIE,.5))
    t.set_color("font_color","Label",VV.CRAIE)
    t.set_stylebox("focus","CheckButton",actif)
    t.set_color("font_color","CheckButton",VV.CRAIE)
    t.set_stylebox("panel","PopupMenu",_boite(Color("#242a28")))
    return t

func _texte(contenu: String, police: String = "texte", corps: int = 25, couleur: Color = VV.CRAIE) -> Label:
    var n := Label.new()
    n.text = contenu
    n.add_theme_font_override("font",VV.police(police))
    n.add_theme_font_size_override("font_size",corps)
    n.add_theme_color_override("font_color",couleur)
    return n

func _bouton(contenu: String, action: Callable) -> Button:
    var b := Button.new()
    b.text = contenu
    b.add_theme_font_override("font",VV.police("gras"))
    if action.is_valid():
        b.pressed.connect(action)
    return b

func _colorer(b: Button, fond: Color, encre: Color) -> void:
    b.add_theme_stylebox_override("normal",_boite(fond,24))
    b.add_theme_stylebox_override("hover",_boite(fond.lightened(.2),24))
    b.add_theme_stylebox_override("pressed",_boite(fond.darkened(.1),24))
    for etat in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
        b.add_theme_color_override(etat,encre)

# --- Lignes de réglage -----------------------------------------------------

func _label(parent: Control, message: String, size: int = 25) -> Label:
    var n := _texte(message,"gras" if size>25 else "texte",size,VV.CRAIE if size>25 else VV.GRIS)
    n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    parent.add_child(n)
    return n

func _ligne(parent: Control, titre: String, control: Control, aide: String = "") -> void:
    var l := HBoxContainer.new()
    l.add_theme_constant_override("separation",24)
    l.set_meta("titre",titre)
    parent.add_child(l)
    var gauche := VBoxContainer.new()
    gauche.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    gauche.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    gauche.add_theme_constant_override("separation",-4)
    l.add_child(gauche)
    var t := _texte(titre)
    t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    gauche.add_child(t)
    if not aide.is_empty():
        gauche.add_child(_texte(aide,"texte",20,VV.GRIS))
    control.custom_minimum_size.x = LARGEUR
    control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    l.add_child(control)

func _field(parent: Control, title: String, value: String, limit: int = 280, aide: String = "") -> LineEdit:
    var control := LineEdit.new()
    control.text = value
    control.max_length = limit
    control.text_changed.connect(func(_v): _change())
    _ligne(parent,title,control,aide)
    return control

func _number(parent: Control, title: String, value: float, lo: float, hi: float, step: float = 1.0, aide: String = "") -> SpinBox:
    var control := SpinBox.new()
    control.min_value = lo
    control.max_value = hi
    # Les flèches avancent de « step », mais toute valeur fine reste saisissable :
    # sinon une valeur existante serait arrondie à la simple ouverture de la page.
    control.step = 1.0 if step>=1.0 else .01
    control.custom_arrow_step = step
    control.value = value
    control.value_changed.connect(func(_v): _change())
    _ligne(parent,title,control,aide)
    return control

func _flag(parent: Control, title: String, checked: bool, aide: String = "") -> CheckButton:
    var control := CheckButton.new()
    control.button_pressed = checked
    control.alignment = HORIZONTAL_ALIGNMENT_LEFT
    control.text = "Oui" if checked else "Non"
    control.toggled.connect(func(v):
        control.text = "Oui" if v else "Non"
        _change())
    _ligne(parent,title,control,aide)
    return control

func _choix(parent: Control, title: String, options: Dictionary, value: String, aide: String = "") -> OptionButton:
    var control := OptionButton.new()
    for key in options:
        control.add_item(options[key])
        control.set_item_metadata(control.item_count-1,key)
        if key==value:
            control.select(control.item_count-1)
    control.item_selected.connect(func(_i): _change())
    _ligne(parent,title,control,aide)
    return control

func _days(parent: Control, title: String, value: Array) -> HBoxContainer:
    var control := HBoxContainer.new()
    for i in 7:
        var b := Button.new()
        b.text = JOURS[i]
        b.toggle_mode = true
        b.button_pressed = value.has(i)
        b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        b.add_theme_stylebox_override("pressed",_boite(VV.TAXI))
        b.add_theme_color_override("font_pressed_color",VV.NUIT)
        b.toggled.connect(func(_v): _change())
        control.add_child(b)
    _ligne(parent,title,control)
    return control

func _read_days(control: HBoxContainer) -> Array:
    return range(7).filter(func(i): return control.get_child(i).button_pressed)

func _time_string(minute: int) -> String:
    return "%02d:%02d" % [int(minute/60.0),minute%60]

func _parse_time(value: String) -> int:
    var parts := value.strip_edges().split(":")
    if parts.size()!=2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
        return -1
    var hour := int(parts[0])
    var minute := int(parts[1])
    return hour*60+minute if hour>=0 and hour<=23 and minute>=0 and minute<=59 else -1

# --- Pages construites depuis un schéma ------------------------------------

## Crée le contrôle d'un champ et retourne la fonction qui relit sa valeur.
## « portee » contient les lecteurs des niveaux au-dessus, de la page à la ligne.
func _champ(parent: Control, c: Dictionary, valeur: Variant, portee: Array) -> Callable:
    var aide: String = c.get("aide","")
    match c.type:
        "texte":
            var n := _field(parent,c.titre,valeur,int(c.get("max",280)),aide)
            return func(): return n.text
        "nombre":
            var n := _number(parent,c.titre,valeur,c.min,c.max,c.get("pas",1),aide)
            return func(): return n.value
        "pourcent":
            var n := _number(parent,c.titre+" (%)",valeur*100.0,0,100,.1,aide)
            return func(): return n.value/100.0
        "heure":
            var n := _field(parent,c.titre,_time_string(valeur),5,aide)
            return func(): return _parse_time(n.text)
        "bool":
            var n := _flag(parent,c.titre,valeur,aide)
            return func(): return n.button_pressed
        "couleur":
            var n := ColorPickerButton.new()
            n.color = Color(valeur)
            n.edit_alpha = false
            n.custom_minimum_size.y = 46
            n.color_changed.connect(func(_v): _change())
            _ligne(parent,c.titre,n,aide)
            return func(): return "#"+n.color.to_html(false)
        "choix":
            var n := _choix(parent,c.titre,c.choix,valeur,aide)
            return func(): return n.get_selected_metadata()
        "reference":
            return _reference(parent,c,valeur,portee)
        "jours":
            var n := _days(parent,c.titre,valeur)
            return func(): return _read_days(n)
        "liste":
            return _liste(parent,c,valeur,portee)
    return func(): return valeur

func _champs(parent: Control, champs: Array, valeurs: Dictionary, portee: Array = []) -> Callable:
    var lire := {}
    for c in champs:
        lire[c.id] = _champ(parent,c,valeurs.get(c.id,c.get("defaut")),portee+[lire])
    return func():
        var res := {}
        for id in lire:
            res[id] = lire[id].call()
        return res

## Choix d'une ligne d'une autre liste. Les propositions suivent les saisies en
## cours : un passant ajouté sur sa page peut être choisi sans enregistrer.
func _reference(parent: Control, c: Dictionary, valeur: String, portee: Array) -> Callable:
    var n := OptionButton.new()
    n.set_meta("valeur",valeur)
    var remplir := func():
        n.clear()
        for cle in c.get("options",{}):
            n.add_item(c.options[cle])
            n.set_item_metadata(n.item_count-1,cle)
        for l in _lignes_visees(c,portee):
            n.add_item(str(l.get(c.get("nom","nom"),l.id)))
            n.set_item_metadata(n.item_count-1,l.id)
        for i in n.item_count:
            if n.get_item_metadata(i)==n.get_meta("valeur"):
                n.select(i)
                return
        n.add_item("Introuvable, à choisir")
        n.set_item_metadata(n.item_count-1,n.get_meta("valeur"))
        n.select(n.item_count-1)
    n.get_popup().about_to_popup.connect(func(): remplir.call())
    n.item_selected.connect(func(i):
        n.set_meta("valeur",n.get_item_metadata(i))
        _change())
    _references.append({"noeud":n,"remplir":remplir})
    _ligne(parent,c.titre,n,c.get("aide",""))
    return func(): return n.get_meta("valeur")

func _lignes_visees(c: Dictionary, portee: Array) -> Array:
    if c.has("module"):
        return (lecteurs[c.module].call() if lecteurs.has(c.module) else draft.modules.get(c.module,{})).get(c.liste,[])
    for i in range(portee.size()-1,-1,-1):
        if portee[i].has(c.liste):
            return portee[i][c.liste].call()
    return []

func _remplir_references() -> void:
    _references = _references.filter(func(r): return is_instance_valid(r.noeud) and r.noeud.is_inside_tree())
    for r in _references:
        r.remplir.call()

func _liste(parent: Control, c: Dictionary, lignes: Array, portee: Array) -> Callable:
    var titre := _label(parent,c.titre,30)
    titre.custom_minimum_size.y = 62
    titre.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
    var zone := VBoxContainer.new()
    zone.add_theme_constant_override("separation",6)
    parent.add_child(zone)
    var etat: Array = []    # [{id, lire}]
    for l in lignes:
        _ajouter_ligne(zone,c,l,etat,false,portee)
    if c.get("ajout",false):
        parent.add_child(_bouton("Ajouter",func():
            if etat.size()>=int(c.get("max_lignes",40)):
                error("%s : %d lignes au plus." % [c.titre,int(c.max_lignes)])
                return
            var neuve := Schema.vierge(c.champs)
            neuve["id"] = Schema.nouvel_id(etat)
            _ajouter_ligne(zone,c,neuve,etat,true,portee)
            _remplir_references()
            _change()))
    return func(): return etat.map(func(e): return e.lire.call().merged({"id":e.id}))

## Titre d'une ligne : son champ « nom », ou ses deux premiers champs quand la
## liste n'a que des identifiants.
func _titre_ligne(c: Dictionary, l: Dictionary) -> String:
    if c.get("nom","id")!="id":
        return str(l[c.nom])
    var morceaux := []
    for f in c.champs.slice(0,2):
        morceaux.append(str(f.choix.get(l[f.id],"") if f.type=="choix" else l[f.id]))
    return ", ".join(morceaux)

func _ajouter_ligne(zone: Control, c: Dictionary, l: Dictionary, etat: Array, ouvert: bool, portee: Array) -> void:
    var bloc := VBoxContainer.new()
    bloc.set_meta("ligne",l.id)
    zone.add_child(bloc)
    var tete := HBoxContainer.new()
    bloc.add_child(tete)
    var b := _bouton(_titre_ligne(c,l),Callable())
    b.toggle_mode = true
    b.button_pressed = ouvert
    b.alignment = HORIZONTAL_ALIGNMENT_LEFT
    b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    tete.add_child(b)
    var marge := MarginContainer.new()
    marge.add_theme_constant_override("margin_left",28)
    marge.add_theme_constant_override("margin_bottom",18)
    marge.visible = ouvert
    bloc.add_child(marge)
    var champs := VBoxContainer.new()
    champs.add_theme_constant_override("separation",8)
    marge.add_child(champs)
    var entree := {"id":l.id,"lire":_champs(champs,c.champs,l,portee)}
    b.toggled.connect(func(v):
        marge.visible = v
        b.text = _titre_ligne(c,entree.lire.call()))
    etat.append(entree)
    if c.get("ajout",false):
        tete.add_child(_bouton("Supprimer",func():
            if etat.size()<=int(c.get("min_lignes",0)):
                error("%s : garder au moins %d ligne." % [c.titre,int(c.min_lignes)])
                return
            etat.erase(entree)
            bloc.queue_free()
            _change()))

# --- Sommaire --------------------------------------------------------------

func _page(cle: String, titre: String) -> void:
    form = VBoxContainer.new()
    form.add_theme_constant_override("separation",10)
    form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    zone_pages.add_child(form)
    pages[cle] = form
    var b := _bouton(titre,func(): montrer(cle))
    b.set_meta("titre",titre)
    b.alignment = HORIZONTAL_ALIGNMENT_LEFT
    b.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
    sommaire.add_child(b)
    entrees[cle] = b

func montrer(cle: String) -> void:
    if not pages.has(cle):
        return
    page = cle
    for k in pages:
        pages[k].visible = k==cle
        var c: Color = VV.TAXI if k==cle else VV.CRAIE
        for etat in ["font_color","font_hover_color","font_focus_color"]:
            entrees[k].add_theme_color_override(etat,c)
    titre_page.text = entrees[cle].get_meta("titre")
    defilement.scroll_vertical = 0

## Chaque mot cherché réduit le sommaire aux pages qui contiennent le réglage.
func _filtrer(mots: String) -> void:
    var cible := mots.strip_edges().to_lower()
    var premiere := ""
    for cle in pages:
        var trouve: bool = cible.is_empty() or entrees[cle].get_meta("titre").to_lower().contains(cible)
        trouve = _surligner(pages[cle],cible) or trouve
        entrees[cle].visible = trouve
        if trouve and premiere.is_empty():
            premiere = cle
    if not premiere.is_empty() and not entrees[page].visible:
        montrer(premiere)

func _surligner(noeud: Node, cible: String) -> bool:
    var oui := false
    for enfant in noeud.get_children():
        if enfant.has_meta("titre"):
            var ici: bool = not cible.is_empty() and enfant.get_meta("titre").to_lower().contains(cible)
            enfant.modulate = VV.TAXI if ici else Color.WHITE
            oui = oui or ici
        elif enfant.get_child_count()>0 and not (enfant is LineEdit or enfant is SpinBox):
            var dedans := _surligner(enfant,cible)
            if dedans and enfant.has_meta("ligne"):
                enfant.get_child(0).get_child(0).button_pressed = true
            oui = oui or dedans
    return oui

func _change() -> void:
    if _construction or _en_attente:
        return
    _en_attente = true
    _comparer.call_deferred()

## Une pastille signale chaque page modifiée depuis la dernière application.
func _comparer() -> void:
    _en_attente = false
    if base.is_empty():
        return
    var actuel := collect()
    var n := 0
    for cle in pages:
        var differe: bool = JSON.stringify(_extrait(actuel,cle))!=JSON.stringify(_extrait(base,cle))
        entrees[cle].text = entrees[cle].get_meta("titre")+("  •" if differe else "")
        n += 1 if differe else 0
    bilan.text = "" if n==0 else "1 page modifiée, pas encore enregistrée" if n==1 else "%d pages modifiées, pas encore enregistrées" % n

func _extrait(d: Dictionary, cle: String) -> Variant:
    match cle:
        "protagonistes": return d.names
        "temps": return [int(d.day_minutes),int(d.probe_gap),int(d.global_gap),int(d.speaker_gap)]
        "meteo": return Array(d.weather.keys()).map(func(k): return snappedf(float(d.weather[k]),.0001) if d.weather[k] is float else d.weather[k])
        "graphismes": return _arrondir(Rendu.normaliser(d.graphics))
        "rue": return _arrondir(d.architecture)
        "modeles": return _arrondir(d.visuals)
        "rencontres": return d.events.map(func(e): return [e.enabled,e.zone,int(e.start),int(e.end),e.days,int(e.gap),snappedf(e.chance,.0001),e.unique,e.dark,e.open,e.line,e.accept,e.decline])
    for m in Registre.modules():
        if m.CLE==cle:
            var v: Dictionary = d.modules.get(cle,{})
            return _arrondir(Schema.normaliser(m.schema(),m.defaults(),v))
    return null

func _arrondir(v: Variant) -> Variant:
    if v is float:
        return snappedf(v,.0001)
    if v is Array:
        return v.map(_arrondir)
    if v is Dictionary:
        var res := {}
        for k in v:
            res[k] = _arrondir(v[k])
        return res
    return v

## Ne refait que la page affichée : les saisies des autres pages, même encore
## invalides, restent telles quelles.
func _retablir_page() -> void:
    var neuf := Config.defaults()
    match page:
        "protagonistes": draft.names = neuf.names
        "temps":
            for k in ["day_minutes","probe_gap","global_gap","speaker_gap"]:
                draft[k] = neuf[k]
        "meteo": draft.weather = neuf.weather
        "graphismes": draft.graphics = neuf.graphics
        "rue": draft.architecture = neuf.architecture
        "modeles": draft.visuals = neuf.visuals
        "rencontres": draft.events = neuf.events
        _: draft.modules[page] = neuf.modules[page]
    _construction = true
    for child in pages[page].get_children():
        pages[page].remove_child(child)
        child.queue_free()
    feedback.text = ""
    _garnir(page)
    _remplir_references()
    _construction = false
    _filtrer(recherche.text)
    _comparer()

# --- Contenu ---------------------------------------------------------------

## Ouvre un brouillon à partir de la configuration active.
func populate(data: Dictionary) -> void:
    base = data.duplicate(true)
    recherche.text = ""
    _remplir(data)

func _remplir(data: Dictionary) -> void:
    _construction = true
    draft = data.duplicate(true)
    for zone in [zone_pages,sommaire]:
        for child in zone.get_children():
            zone.remove_child(child)
            child.queue_free()
    pages.clear()
    entrees.clear()
    lecteurs.clear()
    feedback.text = ""
    for cle in PAGES:
        _page(cle,PAGES[cle])
        _garnir(cle)
    for m in Registre.modules():
        _page(m.CLE,m.TITRE)
        _garnir(m.CLE)
    _remplir_references()
    montrer(page if pages.has(page) else "protagonistes")
    _construction = false
    _filtrer(recherche.text)
    _comparer()

## Construit les champs d'une page à partir du brouillon.
func _garnir(cle: String) -> void:
    form = pages[cle]
    match cle:
        "protagonistes":
            name_fields.clear()
            for i in draft.names.size():
                name_fields.append(_field(form,"Protagoniste %d" % (i+1),draft.names[i],40))
        "temps":
            duration_fields.clear()
            duration_fields["day_minutes"] = _number(form,"Durée réelle d'une journée (minutes)",draft.day_minutes,15,240)
            duration_fields["probe_gap"] = _number(form,"Intervalle de tirage (minutes du jeu)",draft.probe_gap,1,1440)
            duration_fields["global_gap"] = _number(form,"Repos global entre rencontres (minutes du jeu)",draft.global_gap,0,10080)
            duration_fields["speaker_gap"] = _number(form,"Repos d'un même passant (minutes du jeu)",draft.speaker_gap,0,10080)
        "meteo":
            weather_fields.clear()
            weather_fields["mode"] = _choix(form,"Météo du monde",{"auto":"Automatique","clear":"Ciel dégagé","rain":"Pluie","storm":"Orage"},draft.weather.mode)
            weather_fields["seed"] = _number(form,"Graine de génération",draft.weather.seed,0,1000000)
            weather_fields["episode_minutes"] = _number(form,"Durée d'un épisode (minutes du jeu)",draft.weather.episode_minutes,30,720)
            var captions := {"rain_chance":"Chance de pluie par épisode (%)","storm_chance":"Chance d'orage si pluie (%)","intensity":"Intensité maximale (%)","wetness":"Humidité du sol (%)","wind":"Vent (%)","traffic_factor":"Vitesse relative des voitures sous forte pluie (%)"}
            for field in captions:
                weather_fields[field] = _number(form,captions[field],draft.weather[field]*100.0,40 if field=="traffic_factor" else 0,100,.1)
            weather_fields["fog"] = _number(form,"Brouillard supplémentaire (×1000)",draft.weather.fog*1000.0,0,30,.1)
            weather_fields["max_drops"] = _number(form,"Budget maximal de gouttes",draft.weather.max_drops,0,800)
            weather_fields["rain_visible"] = _flag(form,"Afficher les gouttes",draft.weather.rain_visible)
            weather_fields["puddles"] = _flag(form,"Afficher les flaques",draft.weather.puddles)
            weather_fields["start_day"] = _number(form,"Jour de l'année au départ (1 à 365)",draft.weather.start_day,1,365)
            weather_fields["season"] = _flag(form,"Pluies selon les saisons de Douala",draft.weather.season,"Remplace la chance de pluie")
        "graphismes":
            graphics_fields.clear()
            for key in Rendu.OPTIONS:
                graphics_fields[key] = _flag(form,Rendu.OPTIONS[key].titre,draft.graphics[key])
            for key in Rendu.CHAMPS:
                var champ: Dictionary = Rendu.CHAMPS[key]
                var facteur: float = champ.get("affichage",1.0)
                graphics_fields[key] = _number(form,champ.titre,draft.graphics[key]*facteur,champ.min*facteur,champ.max*facteur,champ.pas)
        "rue":
            architecture_fields.clear()
            sign_fields.clear()
            architecture_fields["detailed"] = _flag(form,"Bâtiments et arbres détaillés",draft.architecture.detailed,"Au prochain lancement")
            architecture_fields["grime"] = _number(form,"Usure des façades (%)",draft.architecture.grime*100.0,0,100,1)
            for i in draft.architecture.signs.size():
                sign_fields.append(_field(form,"Enseigne %d" % (i+1),draft.architecture.signs[i],32))
        "modeles":
            visual_fields.clear()
            _populate_visuals()
        "rencontres":
            event_fields.clear()
            _label(form,"Des heures identiques signifient toute la journée. La probabilité ne s'applique qu'aux tirages possibles.")
            for i in draft.events.size():
                _rencontre(i)
        _:
            for m in Registre.modules():
                if m.CLE==cle:
                    lecteurs[cle] = _champs(form,m.schema(),draft.modules[cle])

func _rencontre(i: int) -> void:
    var event: Dictionary = draft.events[i]
    var b := _bouton(EVENT_TITLES[i],Callable())
    b.toggle_mode = true
    b.alignment = HORIZONTAL_ALIGNMENT_LEFT
    var bloc := VBoxContainer.new()
    bloc.set_meta("ligne",event.id)
    form.add_child(bloc)
    var tete := HBoxContainer.new()
    b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    tete.add_child(b)
    bloc.add_child(tete)
    var marge := MarginContainer.new()
    marge.add_theme_constant_override("margin_left",28)
    marge.add_theme_constant_override("margin_bottom",18)
    marge.visible = false
    bloc.add_child(marge)
    b.toggled.connect(func(v): marge.visible = v)
    var zone_champs := VBoxContainer.new()
    zone_champs.add_theme_constant_override("separation",8)
    marge.add_child(zone_champs)
    var controls := {}
    controls["enabled"] = _flag(zone_champs,"Activer cette rencontre",event.enabled)
    controls["zone"] = _choix(zone_champs,"Secteur",{"bureaux":"Bureaux","commerces":"Commerces","cour":"Habitat"},event.zone)
    controls["start"] = _field(zone_champs,"Début",_time_string(event.start),5)
    controls["end"] = _field(zone_champs,"Fin",_time_string(event.end),5)
    controls["days"] = _days(zone_champs,"Jours",event.days)
    controls["gap"] = _number(zone_champs,"Délai de répétition (minutes du jeu)",event.gap,0,525600)
    controls["chance"] = _number(zone_champs,"Probabilité par tirage (%)",event.chance*100.0,0,100,.1)
    controls["unique"] = _flag(zone_champs,"Une seule fois dans la partie",event.unique)
    controls["dark"] = _flag(zone_champs,"Seulement dans une zone sombre la nuit",event.dark)
    controls["open"] = _flag(zone_champs,"Seulement si le secteur est ouvert",event.open)
    controls["line"] = _field(zone_champs,"Interpellation",event.line)
    controls["accept"] = _field(zone_champs,"Réponse après acceptation",event.accept)
    controls["decline"] = _field(zone_champs,"Réponse après refus",event.decline)
    event_fields.append(controls)

func _populate_visuals() -> void:
    var visuals: Dictionary = draft.visuals
    visual_fields["people"] = _flag(form,"Personnages détaillés",visuals.people)
    visual_fields["vehicles"] = _flag(form,"Véhicules détaillés",visuals.vehicles)
    visual_fields["drivers"] = _flag(form,"Conducteurs visibles",visuals.drivers)
    visual_fields["distance"] = _number(form,"Distance d'affichage des véhicules détaillés (m)",visuals.distance,0,150)
    visual_fields["glass_threshold"] = _number(form,"Dégâts avant bris des vitres (%)",visuals.glass_threshold*100.0,10,100)
    visual_fields["protagonists"] = []
    for i in visuals.protagonists.size():
        visual_fields.protagonists.append(_choix(form,"Apparence du protagoniste %d" % (i+1),Visuels.ADULTES,visuals.protagonists[i]))

func _collect_visuals() -> Dictionary:
    return {"people":visual_fields.people.button_pressed,"vehicles":visual_fields.vehicles.button_pressed,
        "drivers":visual_fields.drivers.button_pressed,"distance":visual_fields.distance.value,
        "glass_threshold":visual_fields.glass_threshold.value/100.0,
        "protagonists":visual_fields.protagonists.map(func(control): return control.get_selected_metadata())}

func collect() -> Dictionary:
    var result := draft.duplicate(true)
    for i in name_fields.size():
        result.names[i] = name_fields[i].text
    for key in duration_fields:
        result[key] = int(duration_fields[key].value)
    result.weather.mode = weather_fields.mode.get_selected_metadata()
    for field in ["seed","episode_minutes","max_drops"]:
        result.weather[field] = int(weather_fields[field].value)
    for field in ["rain_chance","storm_chance","intensity","wetness","wind","traffic_factor"]:
        result.weather[field] = weather_fields[field].value/100.0
    result.weather.fog = weather_fields.fog.value/1000.0
    result.weather.start_day = int(weather_fields.start_day.value)
    result.architecture.detailed = architecture_fields.detailed.button_pressed
    result.architecture.grime = architecture_fields.grime.value/100.0
    for i in sign_fields.size():
        result.architecture.signs[i] = sign_fields[i].text
    for field in ["rain_visible","puddles","season"]:
        result.weather[field] = weather_fields[field].button_pressed
    for key in Rendu.OPTIONS:
        result.graphics[key] = graphics_fields[key].button_pressed
    for key in Rendu.CHAMPS:
        result.graphics[key] = graphics_fields[key].value/float(Rendu.CHAMPS[key].get("affichage",1.0))
    result.visuals = _collect_visuals()
    for i in event_fields.size():
        var controls: Dictionary = event_fields[i]
        var event: Dictionary = result.events[i]
        event.zone = controls.zone.get_selected_metadata()
        event.start = _parse_time(controls.start.text)
        event.end = _parse_time(controls.end.text)
        event.days = _read_days(controls.days)
        event.gap = int(controls.gap.value)
        event.chance = controls.chance.value/100.0
        for flag in ["enabled","unique","dark","open"]:
            event[flag] = controls[flag].button_pressed
        for field in ["line","accept","decline"]:
            event[field] = controls[field].text
    for cle in lecteurs:
        result.modules[cle] = lecteurs[cle].call()
    return result

## Manette : la croix passe d'un réglage à l'autre (navigation de Godot), LB et RB
## changent de page, Start enregistre. Les textes demandent un clavier.
func _input(event: InputEvent) -> void:
    if not is_visible_in_tree() or not event is InputEventJoypadButton or not event.pressed:
        return
    var actuel := get_viewport().gui_get_focus_owner()
    var pris := true
    match event.button_index:
        JOY_BUTTON_LEFT_SHOULDER: _page_voisine(-1)
        JOY_BUTTON_RIGHT_SHOULDER: _page_voisine(1)
        JOY_BUTTON_START: _submit()
        JOY_BUTTON_B: close_requested.emit()
        JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT:
            var boite: Node = actuel.get_parent() if actuel!=null else null
            if boite is SpinBox:
                boite.value += boite.custom_arrow_step*(1 if event.button_index==JOY_BUTTON_DPAD_RIGHT else -1)
            else:
                pris = false
        _:
            pris = false
            if actuel==null:
                _premier_reglage()
    if pris:
        get_viewport().set_input_as_handled()

func _page_voisine(sens: int) -> void:
    var cles: Array = pages.keys().filter(func(k): return entrees[k].visible)
    if not cles.is_empty():
        montrer(cles[posmod(cles.find(page)+sens,cles.size())])
        _premier_reglage()

func _premier_reglage() -> void:
    var cible: Control = pages[page].find_next_valid_focus()
    if cible!=null:
        cible.grab_focus()

func _submit() -> void:
    apply_requested.emit(collect())

## chemin : module, champ, ligne... tel que rempli par la validation. La page
## fautive s'ouvre, la ligne se déplie.
func error(message: String, chemin: Array = []) -> void:
    feedback.text = message
    if chemin.is_empty() or not pages.has(chemin[0]):
        return
    montrer(chemin[0])
    for id in chemin.slice(1):
        for bloc in pages[chemin[0]].find_children("*","VBoxContainer",true,false):
            if bloc.get_meta("ligne","")==str(id):
                bloc.get_child(0).get_child(0).button_pressed = true
