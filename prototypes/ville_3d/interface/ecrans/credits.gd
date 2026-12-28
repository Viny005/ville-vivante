extends "base.gd"
## Crédits et licences. Les textes sont dans ce script : les fichiers .txt et .md
## ne sont pas copiés dans le jeu exporté. controles() les compare aux originaux.
## S'ouvre depuis Réglages ; gauche et droite changent de rubrique, haut et bas défilent.

## Mention de copyright du projet, à recopier de RESSOURCES_TIERCES.md (PR 20).
## Vide, rien n'est affiché et controles() le signale : ne pas inventer de titulaire.
const COPYRIGHT := ""
const CARTE := "© OpenStreetMap contributors, Overture Maps Foundation"
const POLICES := {
    "Ojuju":"Copyright 2024 The Ojuju Project Authors (https://github.com/jobosonchisa/ojuju)",
    "NotoSans":"Copyright 2022 The Noto Project Authors (https://github.com/notofonts/latin-greek-cyrillic)",
    "Mynerve":"Copyright 2022 The Mynerve Project Authors (https://github.com/carolinashort/MyNerve)"
}
const MIT_PHOSPHOR := """MIT License

Copyright (c) 2023 Phosphor Icons

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE."""
const OFL := """SIL OPEN FONT LICENSE Version 1.1 - 26 February 2007
-----------------------------------------------------------

PREAMBLE
The goals of the Open Font License (OFL) are to stimulate worldwide
development of collaborative font projects, to support the font creation
efforts of academic and linguistic communities, and to provide a free and
open framework in which fonts may be shared and improved in partnership
with others.

The OFL allows the licensed fonts to be used, studied, modified and
redistributed freely as long as they are not sold by themselves. The
fonts, including any derivative works, can be bundled, embedded,
redistributed and/or sold with any software provided that any reserved
names are not used by derivative works. The fonts and derivatives,
however, cannot be released under any other type of license. The
requirement for fonts to remain under this license does not apply
to any document created using the fonts or their derivatives.

DEFINITIONS
"Font Software" refers to the set of files released by the Copyright
Holder(s) under this license and clearly marked as such. This may
include source files, build scripts and documentation.

"Reserved Font Name" refers to any names specified as such after the
copyright statement(s).

"Original Version" refers to the collection of Font Software components as
distributed by the Copyright Holder(s).

"Modified Version" refers to any derivative made by adding to, deleting,
or substituting -- in part or in whole -- any of the components of the
Original Version, by changing formats or by porting the Font Software to a
new environment.

"Author" refers to any designer, engineer, programmer, technical
writer or other person who contributed to the Font Software.

PERMISSION & CONDITIONS
Permission is hereby granted, free of charge, to any person obtaining
a copy of the Font Software, to use, study, copy, merge, embed, modify,
redistribute, and sell modified and unmodified copies of the Font
Software, subject to the following conditions:

1) Neither the Font Software nor any of its individual components,
in Original or Modified Versions, may be sold by itself.

2) Original or Modified Versions of the Font Software may be bundled,
redistributed and/or sold with any software, provided that each copy
contains the above copyright notice and this license. These can be
included either as stand-alone text files, human-readable headers or
in the appropriate machine-readable metadata fields within text or
binary files as long as those fields can be easily viewed by the user.

3) No Modified Version of the Font Software may use the Reserved Font
Name(s) unless explicit written permission is granted by the corresponding
Copyright Holder. This restriction only applies to the primary font name as
presented to the users.

4) The name(s) of the Copyright Holder(s) or the Author(s) of the Font
Software shall not be used to promote, endorse or advertise any
Modified Version, except to acknowledge the contribution(s) of the
Copyright Holder(s) and the Author(s) or with their explicit written
permission.

5) The Font Software, modified or unmodified, in part or in whole,
must be distributed entirely under this license, and must not be
distributed under any other license. The requirement for fonts to
remain under this license does not apply to any document created
using the Font Software.

TERMINATION
This license becomes null and void if any of the above conditions are
not met.

DISCLAIMER
THE FONT SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO ANY WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT
OF COPYRIGHT, PATENT, TRADEMARK, OR OTHER RIGHT. IN NO EVENT SHALL THE
COPYRIGHT HOLDER BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY,
INCLUDING ANY GENERAL, SPECIAL, INDIRECT, INCIDENTAL, OR CONSEQUENTIAL
DAMAGES, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
FROM, OUT OF THE USE OR INABILITY TO USE THE FONT SOFTWARE OR FROM
OTHER DEALINGS IN THE FONT SOFTWARE."""

var choix := 0
var rubriques := []
var defilement: ScrollContainer
var colonne: VBoxContainer

## [[rubrique, [[est_un_titre, texte], ...]], ...]
static func contenu() -> Array:
    var projet := []
    if not COPYRIGHT.is_empty():
        projet.append([true,COPYRIGHT])
    projet.append([false,"Une ville inspirée de Douala. Les personnages, les commerces et les plaques sont fictifs."])
    projet.append([false,"Animations, véhicules, coiffures tressées, motifs de wax et matières de la ville : créés pour le projet."])
    projet.append([false,"Les autres rubriques citent les travaux d'autres auteurs présents dans le jeu, avec leurs licences."])
    var carte := [
        [true,CARTE],
        [false,"© contributeurs OpenStreetMap. Données Overture Maps 2026-12-16.0, qui réunissent OpenStreetMap, Google Open Buildings, Microsoft ML Buildings et quelques tronçons TomTom."],
        [false,"Données OpenStreetMap sous Open Database License (ODbL) 1.0 :\nhttps://opendatacommons.org/licenses/odbl/1-0/\nhttps://www.openstreetmap.org/copyright"],
        [false,"Modifications : projection locale et simplification. Les hauteurs des bâtiments sont inventées."]]
    var modeles := [
        [true,"Personnages : MakeHuman, CC0 1.0"],
        [false,"Corps, visages, peaux, yeux et cils : Data Collection AB, Joel Palmius, Jonas Hauquier.\nVêtements et chaussures : MakeHuman, Margaret Toigo, Elvaerwyn, culturalibre, RehmanPolanski, aethelraed, mindfront, wdg.\nSquelette : données mpfb2 du paquet anny."],
        [true,"Objets : Khronos glTF Sample Assets, CC0 1.0"],
        [false,"WaterBottle, Avocado, BarramundiFish et BoomBox, textures réduites."],
        [true,"Plaques des véhicules"],
        [false,"Caractères dessinés avec la police DejaVu Sans Bold, licence libre Bitstream Vera et DejaVu."],
        [false,"CC0 1.0 : https://creativecommons.org/publicdomain/zero/1.0/"]]
    var polices := []
    for nom in POLICES:
        polices.append([true,"Noto Sans" if nom=="NotoSans" else str(nom)])
        polices.append([false,POLICES[nom]])
    polices.append([false,"These fonts are licensed under the SIL Open Font License, Version 1.1.\nhttps://openfontlicense.org"])
    polices.append([false,OFL])
    var moteur := [[true,"Ce jeu utilise Godot Engine"],[false,"https://godotengine.org/license"],[false,Engine.get_license_text()]]
    return [["Ville Vivante",projet],["Carte",carte],["Modèles",modeles],
        ["Icônes",[[true,"Phosphor Icons 2.1.1"],[false,MIT_PHOSPHOR]]],
        ["Polices",polices],["Godot",moteur],["Composants",_composants()]]

## Bibliothèques incluses dans le moteur, telles que Godot les déclare lui-même.
static func _composants() -> Array:
    var blocs := []
    for composant in Engine.get_copyright_info():
        blocs.append([true,str(composant.name)])
        for partie in composant.parts:
            var lignes := PackedStringArray()
            for titulaire in partie.copyright:
                lignes.append("© "+str(titulaire))
            lignes.append("Licence : "+str(partie.license))
            blocs.append([false,"\n".join(lignes)])
    var licences: Dictionary = Engine.get_license_info()
    for nom in licences:
        blocs.append([true,"Texte de la licence "+str(nom)])
        blocs.append([false,str(licences[nom])])
    return blocs

func construire() -> void:
    onglet = "Réglages"
    var azerty: bool = etat.lire("reglages").clavier==0
    aides = [["Q D" if azerty else "A D","Rubrique"],["Z S" if azerty else "W S","Défiler"],["Échap","Retour"]]
    var fond := ColorRect.new()
    fond.color = Color(VV.NUIT,.95)
    fond.mouse_filter = MOUSE_FILTER_IGNORE
    add_child(fond)
    fond.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    defilement = ScrollContainer.new()
    defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    add_child(defilement)
    defilement.set_anchors_preset(PRESET_FULL_RECT)
    defilement.offset_left = 520
    defilement.offset_top = 180
    defilement.offset_right = -64
    defilement.offset_bottom = -130
    colonne = VBoxContainer.new()
    colonne.size_flags_horizontal = SIZE_EXPAND_FILL
    colonne.add_theme_constant_override("separation",18)
    defilement.add_child(colonne)
    rubriques = contenu()
    _remplir()

func _remplir() -> void:
    for ancien in colonne.get_children():
        colonne.remove_child(ancien)
        ancien.queue_free()
    for bloc in rubriques[choix][1]:
        var l := Label.new()
        l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
        l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        l.add_theme_font_override("font",VV.police("gras" if bloc[0] else "texte"))
        l.add_theme_font_size_override("font_size",VV.taille(31 if bloc[0] else 26))
        l.add_theme_color_override("font_color",VV.TAXI if bloc[0] else VV.CRAIE)
        l.text = bloc[1]
        colonne.add_child(l)
    defilement.scroll_vertical = 0

func naviguer(sens: Vector2i) -> void:
    if sens.x!=0:
        choix = posmod(choix+sens.x,rubriques.size())
        _remplir()
    elif sens.y!=0:
        defilement.scroll_vertical += roundi(sens.y*defilement.size.y*.8)

func dessiner(c: Control) -> void:
    for i in rubriques.size():
        VV.texte(c,Vector2(64,226+i*76),rubriques[i][0],"gras" if i==choix else "texte",34,VV.TAXI if i==choix else VV.CRAIE)

## Pour les tests, depuis les sources : liste des défauts, vide si tout est présent.
static func controles() -> Array:
    var defauts := []
    var tout := ""
    for rubrique in contenu():
        for bloc in rubrique[1]:
            tout += str(bloc[1])+"\n"
    if COPYRIGHT.is_empty():
        defauts.append("copyright du projet à recopier de RESSOURCES_TIERCES.md")
    var dossier := VV.dossier()
    if _net(FileAccess.get_file_as_string(dossier+"/icones/LICENCE-Phosphor-MIT.txt"))!=_net(MIT_PHOSPHOR):
        defauts.append("notice MIT différente de icones/LICENCE-Phosphor-MIT.txt")
    for nom in POLICES:
        var original := _net(FileAccess.get_file_as_string(dossier+"/polices/OFL-%s.txt" % nom))
        if not original.begins_with(POLICES[nom]) or not original.ends_with(_net(OFL)):
            defauts.append("notice OFL différente de polices/OFL-%s.txt" % nom)
    if Engine.get_license_text().is_empty() or not Engine.get_license_text() in tout:
        defauts.append("licence de Godot absente")
    if Engine.get_copyright_info().is_empty() or Engine.get_license_info().is_empty():
        defauts.append("composants de Godot absents")
    # Toute attribution exigée par le registre du dépôt doit être lisible en jeu.
    var chemin := ProjectSettings.globalize_path("res://").path_join("../../ressources/registre.json").simplify_path()
    var registre: Variant = JSON.parse_string(FileAccess.get_file_as_string(chemin))
    if registre is Dictionary:
        for fiche in registre.ressources:
            if fiche.get("attribution_requise",false) and not str(fiche.get("attribution","")) in tout:
                defauts.append("attribution absente : "+str(fiche.id))
    else:
        defauts.append("ressources/registre.json illisible")
    return defauts

## Texte sans fins de ligne Windows ni espaces en bout de ligne.
static func _net(texte: String) -> String:
    var lignes := PackedStringArray()
    for ligne in texte.split("\n"):
        lignes.append(ligne.strip_edges())
    return "\n".join(lignes).strip_edges()
