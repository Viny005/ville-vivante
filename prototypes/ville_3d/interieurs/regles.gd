extends RefCounted
## Ouverture et lumière du commerce, sans nœud ni affichage.
## « conditions » est l'objet de city_conditions.gd : les coupures viennent de lui seul.
const SECTEUR := "commerces"  ## horaires
const RESEAU := "cour"         ## courant : secteur de la rue où se trouve le local
const JOURS := ["lundi","mardi","mercredi","jeudi","vendredi","samedi","dimanche"]
const AVANT_FERMETURE := 30   ## minutes pendant lesquelles la vendeuse prévient

static func heures(reglages: Dictionary, conditions) -> Array[int]:
	if bool(reglages.suivre_secteur):
		var profil: Dictionary = conditions.profiles[SECTEUR]
		return [int(profil.open_min),int(profil.close_min)]
	return [int(reglages.ouverture),int(reglages.fermeture)]

static func etat(reglages: Dictionary, conditions, minute: int) -> Dictionary:
	var local: Dictionary = conditions.conditions(RESEAU,minute)
	var courant := bool(local.get("power",false))
	var plage := heures(reglages,conditions)
	var t := minute%1440
	var jour := int(minute/1440.0)%7
	var motif := ""
	if not jour in reglages.jours:
		motif = "jour"
	elif t<plage[0] or t>=plage[1]:
		motif = "horaire"
	elif not courant and str(reglages.coupure)=="ferme":
		motif = "coupure"
	return {"ouvert":motif.is_empty(),"motif":motif,"courant":courant,
		"lampe":not courant and str(reglages.coupure)=="lampe",
		"bientot_ferme":motif.is_empty() and t>=plage[1]-AVANT_FERMETURE}

static func heure(minute: int) -> String:
	return "%02d:%02d" % [int(minute/60.0)%24,minute%60]

## Ce que dit le panneau posé à côté du rideau.
static func panneau(reglages: Dictionary, conditions, minute: int) -> String:
	var maintenant := etat(reglages,conditions,minute)
	var plage := heures(reglages,conditions)
	if bool(maintenant.ouvert):
		return "Ouvert jusqu'à %s." % heure(plage[1])
	if str(maintenant.motif)=="coupure":
		var fin: int = conditions.event_end(RESEAU,"power",minute)
		return "Fermé pendant la coupure. Retour du courant prévu à %s." % heure(fin)
	var aujourdhui := int(minute/1440.0)
	for ecart: int in 8:
		var jour := (aujourdhui+ecart)%7
		if not jour in reglages.jours or (ecart==0 and minute%1440>=plage[0]):
			continue
		var quand := "" if ecart==0 else " demain" if ecart==1 else " "+str(JOURS[jour])
		return "Fermé. Ouvre%s à %s." % [quand,heure(plage[0])]
	return "Fermé."
