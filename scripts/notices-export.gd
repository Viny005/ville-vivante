extends SceneTree
## Rassemble les notices à joindre au jeu : godot --headless --script scripts/notices-export.gd -- sortie.txt projet

func _initialize() -> void:
	var arguments := OS.get_cmdline_user_args()
	var projet := arguments[1]
	var t := "VILLE VIVANTE : CRÉDITS ET LICENCES\n\nCarte : © OpenStreetMap contributors, Overture Maps Foundation. Données sous ODbL 1.0,\nhttps://opendatacommons.org/licenses/odbl/1-0/\nPersonnages : MakeHuman et ses contributeurs, CC0 1.0. Objets : Khronos glTF Sample Assets, CC0 1.0.\n"
	for fichier in ["interface/icones/LICENCE-Phosphor-MIT.txt","interface/polices/OFL-NotoSans.txt","interface/polices/OFL-Ojuju.txt","interface/polices/OFL-Mynerve.txt"]:
		var texte := FileAccess.get_file_as_string(projet.path_join(fichier))
		if texte.is_empty():
			printerr("ERROR: notice absente : ",fichier)
			quit(1)
			return
		t += "\n\n===== %s =====\n\n%s" % [fichier.get_file(),texte]
	t += "\n\n===== Godot Engine =====\n\n"+Engine.get_license_text()+"\n\n===== Composants de Godot Engine =====\n"
	for composant: Dictionary in Engine.get_copyright_info():
		t += "\n"+str(composant.name)+"\n"
		for partie: Dictionary in composant.parts:
			t += "  © "+"\n  © ".join(PackedStringArray(partie.copyright))+"\n  Licence : "+str(partie.license)+"\n"
	var licences := Engine.get_license_info()
	for nom: String in licences:
		t += "\n\n===== %s =====\n\n%s" % [nom,licences[nom]]
	var sortie := FileAccess.open(arguments[0],FileAccess.WRITE)
	if sortie==null or not sortie.store_string(t):
		quit(1)
		return
	sortie.close()
	quit()
