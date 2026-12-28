extends RefCounted
## Règles de conduite sans affichage ni physique. Modèle de jeu à deux essieux,
## pas une simulation de sécurité routière. Avant local +Z, gauche +X, donc un
## braquage positif tourne à gauche. Vitesses en m/s, angles en radians.
const EMPATTEMENT := 2.64
const ANGLE_MAX := .61
const LATERAL := 6.5                   ## m/s² tenus en virage sur sol sec
const ROUE_LIBRE := 1.2                ## m/s² perdus sans accélérer
const ZONE_MORTE := .15
const DEMI_LONGUEUR := 2.18
const DEMI_LARGEUR := .92

## Stick ou gâchette : rien au centre, puis une réponse progressive.
static func stick(valeur: float) -> float:
	var force := minf(absf(valeur),1.0)
	return 0.0 if force<=ZONE_MORTE else signf(valeur)*(force-ZONE_MORTE)/(1.0-ZONE_MORTE)

static func direction(cap: float) -> Vector3:
	return Vector3(sin(cap),0,cos(cap))

## gaz et frein de 0 à 1. Le frein gardé à l'arrêt engage la marche arrière.
## forme : 1 pour une voiture intacte, moins si elle est abîmée.
static func vitesse(v: float, gaz: float, frein: float, main: bool, r: Dictionary, forme: float, adherence: float, delta: float) -> float:
	var freinage := float(r.freinage)*adherence
	if main:
		return move_toward(v,0.0,freinage*.8*delta)
	if gaz>0.0 and frein>0.0:
		return move_toward(v,0.0,freinage*frein*delta)
	if gaz>0.0:
		if v<-.05:
			return move_toward(v,0.0,freinage*gaz*delta)
		var pointe := float(r.vitesse)/3.6*forme
		var cible := pointe*gaz
		if v>cible:
			return move_toward(v,cible,ROUE_LIBRE*delta)
		return move_toward(v,cible,float(r.reprise)*forme*(1.0-.6*clampf(v/pointe,0.0,1.0))*delta)
	if frein>0.0:
		if v>.05:
			return move_toward(v,0.0,freinage*frein*delta)
		return move_toward(v,-float(r.marche_arriere)/3.6*frein,float(r.reprise)*.7*delta)
	return move_toward(v,0.0,ROUE_LIBRE*delta)

## Plus on va vite, moins les roues tournent : la voiture ne part pas en toupie.
static func angle_max(v: float, adherence: float) -> float:
	return ANGLE_MAX if absf(v)<.1 else minf(ANGLE_MAX,atan(EMPATTEMENT*LATERAL*adherence/(v*v)))

static func braquage(angle: float, voulu: float, v: float, adherence: float, maniabilite: float, delta: float) -> float:
	var cible := clampf(voulu,-1.0,1.0)*angle_max(v,adherence)
	return move_toward(angle,cible,(3.2 if absf(cible)<absf(angle) else 1.6)*maniabilite*delta)

## Rotation de la voiture pendant ce pas.
static func lacet(v: float, angle: float, delta: float) -> float:
	return v/EMPATTEMENT*tan(angle)*delta

## Trajet du centre : c'est l'essieu arrière qui suit la direction des roues.
static func deplacement(cap: float, v: float, tourne: float, delta: float) -> Vector3:
	return direction(cap)*v*delta+(direction(cap+tourne)-direction(cap))*EMPATTEMENT*.5

## Mètres libres jusqu'à la première personne, du côté où va la voiture
## (sens 1 : avant, -1 : arrière). Une personne contre le flanc ne bloque pas.
static func ecart_personnes(repere: Transform3D, sens: float, points: Array) -> float:
	var ecart := INF
	var inverse := repere.affine_inverse()
	for point: Vector3 in points:
		var local := inverse*point
		var devant := local.z*sens
		if absf(local.x)>DEMI_LARGEUR+.35 or absf(local.y)>1.8 or devant<DEMI_LONGUEUR-.6:
			continue
		ecart = minf(ecart,maxf(0.0,devant-DEMI_LONGUEUR-.45))
	return ecart

## Vitesse la plus haute qui permet encore de s'arrêter avant l'écart donné.
static func vitesse_sure(ecart: float, freinage: float) -> float:
	return sqrt(2.0*.7*freinage*maxf(0.0,ecart))
