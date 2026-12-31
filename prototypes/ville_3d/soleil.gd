extends RefCounted
## Course réelle du soleil à Douala et teintes associées. La pluie, l'humidité et
## le brouillard restent décidés par weather.gd ; ce fichier ne traite que l'astre.
const LATITUDE := 4.05
const LONGITUDE := 9.70
const FUSEAU := 1.0
const JOURS_MOIS: Array[int] = [31,28,31,30,31,30,31,31,30,31,30,31]
## Jours de pluie par mois : climatsetvoyages.com, consulté le 25 décembre 2026.
const JOURS_DE_PLUIE: Array[int] = [5,9,15,18,21,23,27,30,26,24,12,5]

## Hauteur et azimut en degrés (0 = nord, 90 = est). minute : heure locale 0-1439.
static func position(jour_annee: int, minute: int) -> Dictionary:
	var g := TAU*(float(jour_annee-1)+(float(minute)/60.0-12.0)/24.0)/365.0
	var equation := 229.18*(0.000075+0.001868*cos(g)-0.032077*sin(g)-0.014615*cos(2.0*g)-0.040849*sin(2.0*g))
	var declinaison := 0.006918-0.399912*cos(g)+0.070257*sin(g)-0.006758*cos(2.0*g)+0.000907*sin(2.0*g)-0.002697*cos(3.0*g)+0.00148*sin(3.0*g)
	var angle := deg_to_rad((float(minute)+equation+4.0*LONGITUDE-60.0*FUSEAU)/4.0-180.0)
	var lat := deg_to_rad(LATITUDE)
	var est := -cos(declinaison)*sin(angle)
	var nord := cos(lat)*sin(declinaison)-sin(lat)*cos(declinaison)*cos(angle)
	var haut := sin(lat)*sin(declinaison)+cos(lat)*cos(declinaison)*cos(angle)
	return {"hauteur":rad_to_deg(asin(clampf(haut,-1.0,1.0))),"azimut":fposmod(rad_to_deg(atan2(est,nord)),360.0)}

## Rotation d'une DirectionalLight3D : nord = -Z, est = +X. La nuit, elle sert de lune.
static func rotation(astre: Dictionary) -> Vector3:
	return Vector3(-maxf(float(astre.hauteur),3.0) if float(astre.hauteur)>-6.0 else -42.0,180.0-float(astre.azimut),0)

## 1 quand le soleil frôle l'horizon, 0 en plein jour et en pleine nuit.
static func crepuscule(hauteur: float) -> float:
	return smoothstep(-7.0,1.0,hauteur)*(1.0-smoothstep(4.0,22.0,hauteur))

static func couleur(hauteur: float) -> Color:
	if hauteur<-6.0:
		return Color("#8fa3c8")
	return Color("#ff9d5c").lerp(Color("#fff1da"),smoothstep(0.0,28.0,hauteur))

static func mois(jour_annee: int) -> int:
	var reste := posmod(jour_annee-1,365)
	for i in JOURS_MOIS.size():
		if reste<JOURS_MOIS[i]:
			return i
		reste -= JOURS_MOIS[i]
	return 11

## Chance de pluie d'un épisode, telle qu'un jour ait la fréquence observée ce mois-là.
static func chance_par_episode(jour_annee: int, episode_minutes: int) -> float:
	var m := mois(jour_annee)
	var jour := minf(.97,float(JOURS_DE_PLUIE[m])/JOURS_MOIS[m])
	return 1.0-pow(1.0-jour,float(episode_minutes)/1440.0)
