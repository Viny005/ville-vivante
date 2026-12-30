extends "base.gd"
## T-123. Le parent gère le retour et transmet les directions à naviguer().
const ACCUEIL := """Ville Vivante
Copyright (c) 2026 Merveil Kamadjou. Tous droits réservés.

Carte de Douala
© OpenStreetMap contributors, Overture Maps Foundation
Overture Maps 2026-12-16.0 • Google Open Buildings, Microsoft ML Buildings et TomTom
Données de la carte sous ODbL 1.0
https://opendatacommons.org/licenses/odbl/1-0/

Personnages • MakeHuman et ses contributeurs (CC0 1.0)
Objets • Khronos glTF Sample Assets (CC0 1.0, hors logos et marques)

Les ressources tierces conservent leurs licences respectives."""

var titres := ["Crédits et licences", "Phosphor 2.1.1 • MIT", "Ojuju • OFL 1.1",
    "Noto Sans • OFL 1.1", "Mynerve • OFL 1.1", "Godot Engine • MIT",
    "Godot • Composants", "Godot • Licences des composants"]
var page := 0
var titre := Label.new()
var lecture := RichTextLabel.new()
var progression := Label.new()

func construire() -> void:
    var fond := ColorRect.new()
    fond.color = VV.NUIT
    add_child(fond)
    fond.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    var colonne := VBoxContainer.new()
    add_child(colonne)
    colonne.set_anchors_and_offsets_preset(PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 48)
    colonne.add_theme_constant_override("separation", 20)
    colonne.add_child(titre)
    titre.add_theme_font_override("font", VV.police("gras"))
    titre.add_theme_color_override("font_color", VV.TAXI)
    titre.add_theme_font_size_override("font_size", roundi(36 * VV.echelle_texte))
    titre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    colonne.add_child(lecture)
    lecture.size_flags_vertical = SIZE_EXPAND_FILL
    lecture.add_theme_font_override("normal_font", VV.police("texte"))
    lecture.add_theme_font_size_override("normal_font_size", roundi(26 * VV.echelle_texte))
    lecture.add_theme_color_override("default_color", VV.CRAIE)
    var pied := HBoxContainer.new()
    colonne.add_child(pied)
    var aide := Label.new()
    aide.size_flags_horizontal = SIZE_EXPAND_FILL
    aide.text = "← →  Rubrique       ↑ ↓  Défilement       Échap  Retour"
    aide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    aide.add_theme_font_size_override("font_size", roundi(22 * VV.echelle_texte))
    pied.add_child(aide)
    progression.add_theme_font_size_override("font_size", roundi(22 * VV.echelle_texte))
    progression.add_theme_color_override("font_color", VV.TAXI)
    pied.add_child(progression)
    var barre := lecture.get_v_scroll_bar()
    barre.changed.connect(_progression)
    barre.value_changed.connect(_progression.unbind(1))
    afficher()

func _progression() -> void:
    var barre := lecture.get_v_scroll_bar()
    var fin := barre.max_value - barre.page
    progression.text = ""
    if fin > 0:
        progression.text = "Fin" if barre.value >= fin else "%d %%" % floori(100 * barre.value / fin)

func afficher() -> void:
    titre.text = "%d / %d    %s" % [page + 1, titres.size(), titres[page]]
    if page < 5:
        lecture.text = [ACCUEIL, PHOSPHOR, OJUJU, NOTO, MYNERVE][page]
    elif page == 5:
        lecture.text = "https://godotengine.org/license/\n\n" + Engine.get_license_text()
    else:
        var blocs := PackedStringArray()
        if page == 6:
            for composant in Engine.get_copyright_info():
                blocs.append(composant.name)
                for partie in composant.parts:
                    blocs.append("\n".join(partie.files))
                    blocs.append("\n".join(partie.copyright) + "\n" + partie.license)
        else:
            var licences := Engine.get_license_info()
            for nom in licences:
                blocs.append(nom + "\n" + licences[nom])
        lecture.text = "\n\n".join(blocs)
    lecture.get_v_scroll_bar().value = 0

# Test autonome à appeler sur un écran déjà ajouté à l'arbre de scène.
func tester_credits() -> bool:
    var sources := ["icones/LICENCE-Phosphor-MIT.txt", "polices/OFL-Ojuju.txt",
        "polices/OFL-NotoSans.txt", "polices/OFL-Mynerve.txt"]
    if not ACCUEIL.contains("Copyright (c) 2026 Merveil Kamadjou") or not ACCUEIL.contains(
            "© OpenStreetMap contributors, Overture Maps Foundation"):
        return false
    var barre := lecture.get_v_scroll_bar()
    for i in 8:
        await get_tree().process_frame
        await get_tree().process_frame
        if page != i or barre.value != 0 or lecture.size.y <= 0 or lecture.text.is_empty():
            return false
        if i in range(1, 5):
            var source := FileAccess.get_file_as_string("res://interface/" + sources[i - 1])
            if lecture.text != source.replace("\r", "").replace(" \n", "\n").strip_edges():
                return false
        elif i == 5 and not lecture.text.contains(Engine.get_license_text()):
            return false
        elif i == 6:
            for composant in Engine.get_copyright_info():
                if not lecture.text.contains(composant.name):
                    return false
        elif i == 7:
            for texte in Engine.get_license_info().values():
                if not lecture.text.contains(texte):
                    return false
        if barre.max_value > barre.page:
            while barre.value < barre.max_value - barre.page:
                var avant := barre.value
                naviguer(Vector2i.DOWN)
                if barre.value <= avant:
                    return false
            if progression.text != "Fin":
                return false
            naviguer(Vector2i.UP)
            if barre.value >= barre.max_value - barre.page:
                return false
        naviguer(Vector2i.RIGHT)
    naviguer(Vector2i.LEFT)
    return page == 7

func naviguer(sens: Vector2i) -> void:
    if sens.x != 0:
        page = posmod(page + sens.x, titres.size())
        afficher()
    elif sens.y != 0:
        lecture.get_v_scroll_bar().value += sens.y * lecture.size.y * 0.7

# Copies embarquées pour les exports qui excluent les fichiers .txt.
const MYNERVE := """Copyright 2022 The Mynerve Project Authors (https://github.com/carolinashort/MyNerve)

This Font Software is licensed under the SIL Open Font License, Version 1.1.
This license is copied below, and is also available with a FAQ at:
https://scripts.sil.org/OFL


-----------------------------------------------------------
SIL OPEN FONT LICENSE Version 1.1 - 26 February 2007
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

const NOTO := """Copyright 2022 The Noto Project Authors (https://github.com/notofonts/latin-greek-cyrillic)

This Font Software is licensed under the SIL Open Font License, Version 1.1.
This license is copied below, and is also available with a FAQ at:
https://scripts.sil.org/OFL


-----------------------------------------------------------
SIL OPEN FONT LICENSE Version 1.1 - 26 February 2007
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

const OJUJU := """Copyright 2024 The Ojuju Project Authors (https://github.com/jobosonchisa/ojuju)

This Font Software is licensed under the SIL Open Font License, Version 1.1.
This license is copied below, and is also available with a FAQ at:
https://openfontlicense.org


-----------------------------------------------------------
SIL OPEN FONT LICENSE Version 1.1 - 26 February 2007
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

const PHOSPHOR := """MIT License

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
