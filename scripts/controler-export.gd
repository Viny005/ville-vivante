extends SceneTree
## Contrôle du paquet exporté, sans le dossier du projet :
## godot --headless --main-pack VilleVivante.exe --script scripts/controler-export.gd -- liste.txt
## liste.txt : un chemin res:// attendu par ligne. Chaque fichier est ouvert, pas seulement cherché.

func _initialize() -> void:
	var liste := FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]).split("\n",false)
	var echecs := 0
	var comptes := {}
	for chemin: String in liste:
		var genre := chemin.get_extension()
		var ok := false
		if genre in ["json","bin","txt"]:
			ok = not FileAccess.get_file_as_bytes(chemin).is_empty()
		else:
			ok = ResourceLoader.exists(chemin) and load(chemin)!=null
		if ok:
			comptes[genre] = int(comptes.get(genre,0))+1
		else:
			echecs += 1
			print("ÉCHEC • absent ou illisible : ",chemin)
	print("RÉSULTAT • paquet : %d fichiers lus, %d échecs %s" % [liste.size()-echecs,echecs,comptes])
	quit(1 if echecs>0 or liste.is_empty() else 0)
