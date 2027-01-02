extends RefCounted
## Règle de qualité graphique au premier lancement selon la carte graphique.
## Script pur (sans Node3D ni scène) : testable sans carte graphique et sans
## affichage, puis appelé par rendu.gd lors de l'installation sur le monde.

const QUALITE_BASSE := 0
const QUALITE_MOYENNE := 1
const CHEMIN_CONFIG := "user://ville_vivante_config.json"

## Motifs de repli lorsque le pilote ne fournit pas le type matériel
## (ex. rendu Compatibility / OpenGL où Godot renvoie DEVICE_TYPE_OTHER).
const MOTIFS_LOGICIEL := [
	"llvmpipe",
	"lavapipe",
	"swiftshader",
	"microsoft basic render",
	"software",
]
const MOTIFS_DEDIES := [
	"geforce",
	"rtx",
	"gtx",
	"quadro",
	"tesla",
	"radeon rx",
	"radeon pro",
	"radeon r9",
	"radeon r7",
	"radeon hd 7",
	"radeon hd 8",
	"arc a",
	"arc(tm) a",
	"arc b",
	"arc(tm) b",
]
const MOTIFS_INTEGRES := [
	"iris",
	"uhd graphics",
	"hd graphics",
	"intel(r) graphics",
	"intel graphics",
	"intel(r) arc(tm) graphics",
	"intel arc graphics",
	"mesa intel",
	"radeon(tm) graphics",
	"radeon graphics",
	"vega",
	"610m",
	"660m",
	"680m",
	"740m",
	"760m",
	"780m",
	"880m",
	"890m",
	"apple m",
	"adreno",
	"mali",
]


## Détermine si l'adaptateur décrit est une carte graphique intégrée.
## Utilise en priorité RenderingDevice.DeviceType (Vulkan/D3D12/Metal), puis un
## repli par nom uniquement si le type vaut DEVICE_TYPE_OTHER hors headless.
static func est_carte_integree(
	type_carte: int,
	nom_carte: String = "",
	pilote_affichage: String = ""
) -> bool:
	if pilote_affichage.strip_edges().to_lower() == "headless":
		return false
	if type_carte == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU:
		return true
	if type_carte in [
		RenderingDevice.DEVICE_TYPE_DISCRETE_GPU,
		RenderingDevice.DEVICE_TYPE_VIRTUAL_GPU,
		RenderingDevice.DEVICE_TYPE_CPU,
	]:
		return false
	var nom := nom_carte.strip_edges().to_lower()
	if nom.is_empty():
		return false
	for motif in MOTIFS_LOGICIEL:
		if motif in nom:
			return false
	for motif in MOTIFS_DEDIES:
		if motif in nom:
			return false
	for motif in MOTIFS_INTEGRES:
		if motif in nom:
			return true
	return false


## Interroge le moteur actif sur la carte graphique courante.
static func carte_integree_active() -> bool:
	return est_carte_integree(
		int(RenderingServer.get_video_adapter_type()),
		RenderingServer.get_video_adapter_name(),
		DisplayServer.get_name()
	)


## Vrai tant qu'aucun fichier de réglages F2 n'a été enregistré par le joueur.
static func premier_lancement(chemin_config: String = CHEMIN_CONFIG) -> bool:
	return not FileAccess.file_exists(chemin_config)


## Vrai uniquement hors mode --verify et avant tout enregistrement F2.
static func doit_appliquer_premier_lancement(
	mode_test: bool,
	chemin_config: String = CHEMIN_CONFIG
) -> bool:
	return not mode_test and premier_lancement(chemin_config)


## Au premier lancement seulement, une carte intégrée reçoit la qualité basse.
## Dès qu'un profil F2 existe, le choix du joueur est toujours conservé.
static func qualite_depart(
	qualite_actuelle: int,
	est_premier_lancement: bool,
	integree: bool
) -> int:
	if est_premier_lancement and integree:
		return QUALITE_BASSE
	return qualite_actuelle


## Retourne une copie des réglages graphiques avec la qualité adaptée au premier
## lancement, sans modifier les autres champs.
static func appliquer_premier_lancement(
	valeurs: Dictionary,
	est_premier_lancement: bool,
	integree: bool
) -> Dictionary:
	var resultat := valeurs.duplicate(true)
	var actuelle := int(resultat.get("qualite", QUALITE_MOYENNE))
	resultat["qualite"] = qualite_depart(actuelle, est_premier_lancement, integree)
	return resultat


## Vérifie toutes les règles sans carte graphique ni écriture sur le disque.
static func verifier() -> Dictionary:
	var erreurs: Array[String] = []
	var bilan := {"reussis": 0, "echecs": 0, "erreurs": erreurs}
	var controler := func(ok: bool, libelle: String) -> void:
		if ok:
			bilan["reussis"] = int(bilan["reussis"]) + 1
		else:
			bilan["echecs"] = int(bilan["echecs"]) + 1
			erreurs.append(libelle)

	# 1. Classification par type matériel (Vulkan / D3D12 / Metal).
	controler.call(
		est_carte_integree(RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU, "Intel(R) Iris(R) Xe Graphics", "Windows"),
		"DEVICE_TYPE_INTEGRATED_GPU reconnu comme carte intégrée"
	)
	controler.call(
		est_carte_integree(RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU, "", "Windows"),
		"DEVICE_TYPE_INTEGRATED_GPU suffit même sans nom"
	)
	controler.call(
		not est_carte_integree(RenderingDevice.DEVICE_TYPE_DISCRETE_GPU, "NVIDIA GeForce RTX 4060", "Windows"),
		"DEVICE_TYPE_DISCRETE_GPU jamais classé intégré"
	)
	controler.call(
		not est_carte_integree(RenderingDevice.DEVICE_TYPE_DISCRETE_GPU, "Intel(R) Iris(R) Xe Graphics", "Windows"),
		"DEVICE_TYPE_DISCRETE_GPU prime sur le nom"
	)
	controler.call(
		not est_carte_integree(RenderingDevice.DEVICE_TYPE_VIRTUAL_GPU, "VirtIO GPU", "Linux"),
		"DEVICE_TYPE_VIRTUAL_GPU non classé intégré"
	)
	controler.call(
		not est_carte_integree(RenderingDevice.DEVICE_TYPE_CPU, "llvmpipe", "Linux"),
		"DEVICE_TYPE_CPU non classé intégré"
	)
	controler.call(
		not est_carte_integree(RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU, "Intel(R) Iris(R) Xe Graphics", "headless"),
		"mode headless jamais classé carte intégrée"
	)

	# 2. Repli par nom lorsque le type vaut DEVICE_TYPE_OTHER (ex. OpenGL).
	for nom_integre in [
		"Intel(R) Iris(R) Xe Graphics",
		"Intel(R) UHD Graphics 620",
		"Intel(R) Arc(TM) Graphics",
		"AMD Radeon(TM) Graphics",
		"AMD Radeon(TM) 780M",
		"AMD Radeon Vega 8 Graphics",
		"Apple M2",
	]:
		controler.call(
			est_carte_integree(RenderingDevice.DEVICE_TYPE_OTHER, nom_integre, "Windows"),
			"repli OTHER intégré : %s" % nom_integre
		)
	for nom_non_integre in [
		"",
		"NVIDIA GeForce RTX 4060",
		"NVIDIA GeForce GTX 1660",
		"AMD Radeon RX 7600",
		"AMD Radeon RX Vega 64",
		"Intel(R) Arc(TM) A770 Graphics",
		"Mesa Intel(R) Arc(tm) A770 Graphics (DG2)",
		"llvmpipe (LLVM 18.1.3, 256 bits)",
		"Microsoft Basic Render Driver",
	]:
		controler.call(
			not est_carte_integree(RenderingDevice.DEVICE_TYPE_OTHER, nom_non_integre, "Windows"),
			"repli OTHER non intégré : %s" % (nom_non_integre if not nom_non_integre.is_empty() else "(vide)")
		)

	# 3. Premier lancement seulement ; choix F2 toujours gardé.
	controler.call(
		qualite_depart(QUALITE_MOYENNE, true, true) == QUALITE_BASSE,
		"premier lancement sur carte intégrée -> qualité basse (0)"
	)
	controler.call(
		qualite_depart(QUALITE_MOYENNE, true, false) == QUALITE_MOYENNE,
		"premier lancement sur carte dédiée -> qualité moyenne (1)"
	)
	for choix_joueur in [0, 1, 2, 3]:
		controler.call(
			qualite_depart(choix_joueur, false, true) == choix_joueur,
			"lancement suivant sur carte intégrée : choix F2=%d gardé" % choix_joueur
		)
		controler.call(
			qualite_depart(choix_joueur, false, false) == choix_joueur,
			"lancement suivant sur carte dédiée : choix F2=%d gardé" % choix_joueur
		)

	# 4. Application sur un dictionnaire complet sans altérer les autres clés.
	var base := {"qualite": QUALITE_MOYENNE, "exposition": 1.25, "actif": true}
	var premier := appliquer_premier_lancement(base, true, true)
	controler.call(
		premier.qualite == QUALITE_BASSE and is_equal_approx(float(premier.exposition), 1.25) and premier.actif and base.qualite == QUALITE_MOYENNE,
		"appliquer_premier_lancement baisse la qualité sans muter l'entrée ni les autres clés"
	)
	var deja_regle := appliquer_premier_lancement({"qualite": 2, "exposition": 1.25, "actif": true}, false, true)
	controler.call(
		deja_regle.qualite == 2 and is_equal_approx(float(deja_regle.exposition), 1.25),
		"appliquer_premier_lancement préserve un choix F2 existant"
	)

	# 5. Détection de présence de fichier et garde mode --verify.
	controler.call(
		premier_lancement("res://__fichier_absent_t159__.json") and not premier_lancement("res://project.godot"),
		"premier_lancement distingue fichier absent et fichier existant"
	)
	controler.call(
		doit_appliquer_premier_lancement(false, "res://__fichier_absent_t159__.json")
		and not doit_appliquer_premier_lancement(true, "res://__fichier_absent_t159__.json")
		and not doit_appliquer_premier_lancement(false, "res://project.godot"),
		"doit_appliquer_premier_lancement respecte --verify et la présence du profil"
	)

	return bilan
