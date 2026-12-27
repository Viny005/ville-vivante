extends RefCounted
## Sons originaux calculés au lancement : aucun fichier, aucune licence.
## Provisoires : à remplacer par de vrais enregistrements libres (voir T-195).
const TAUX := 11025

static func fabriquer() -> Dictionary:
	return {"vuvuzela":_vuvuzela(),"klaxon":_klaxon(),"clameur":_foule(3.0,170.0,300.0,.5),
		"deception":_foule(1.8,250.0,150.0,.22),"musique":_musique()}

static func _flux(valeurs: PackedFloat32Array, boucle := false) -> AudioStreamWAV:
	var octets := PackedByteArray()
	octets.resize(valeurs.size()*2)
	for i: int in valeurs.size():
		octets.encode_s16(i*2,int(clampf(valeurs[i],-1.0,1.0)*32000.0))
	var flux := AudioStreamWAV.new()
	flux.format = AudioStreamWAV.FORMAT_16_BITS
	flux.mix_rate = TAUX
	flux.stereo = false
	flux.data = octets
	if boucle:
		flux.loop_mode = AudioStreamWAV.LOOP_FORWARD
		flux.loop_begin = 0
		flux.loop_end = valeurs.size()
	return flux

static func _enveloppe(t: float, duree: float, montee: float, chute: float) -> float:
	return clampf(t/montee,0.0,1.0)*clampf((duree-t)/chute,0.0,1.0)

static func _vuvuzela() -> AudioStreamWAV:
	var duree := 1.6
	var res := PackedFloat32Array()
	res.resize(int(duree*TAUX))
	var phase := 0.0
	for i: int in res.size():
		var t := float(i)/TAUX
		phase += TAU*(233.0+2.5*sin(t*31.0))/TAUX
		var v := sin(phase)+.9*sin(phase*2.0)+.75*sin(phase*3.0)+.55*sin(phase*4.0)+.35*sin(phase*5.0)
		res[i] = v*.2*_enveloppe(t,duree,.07,.25)
	return _flux(res)

static func _klaxon() -> AudioStreamWAV:
	var duree := .42
	var res := PackedFloat32Array()
	res.resize(int(duree*TAUX))
	for i: int in res.size():
		var t := float(i)/TAUX
		var v := sin(TAU*405.0*t)+sin(TAU*510.0*t)+.45*sin(TAU*1215.0*t)+.45*sin(TAU*1530.0*t)
		res[i] = v*.25*_enveloppe(t,duree,.012,.05)
	return _flux(res)

## Voix mêlées dont la hauteur glisse, plus un souffle de foule. Aucun mot.
static func _foule(duree: float, de: float, vers: float, souffle: float) -> AudioStreamWAV:
	var hasard := RandomNumberGenerator.new()
	hasard.seed = 4021
	var res := PackedFloat32Array()
	res.resize(int(duree*TAUX))
	var phases := PackedFloat32Array([0,0,0,0,0])
	var ecarts := PackedFloat32Array([.82,.95,1.0,1.13,1.31])
	var grave := 0.0
	var aigu := 0.0
	for i: int in res.size():
		var t := float(i)/TAUX
		var base := lerpf(de,vers,clampf(t/(duree*.45),0.0,1.0))
		var voix := 0.0
		for k: int in 5:
			phases[k] += TAU*base*ecarts[k]*(1.0+.015*sin(t*(21.0+k*3.0)))/TAUX
			voix += sin(phases[k])+.6*sin(phases[k]*3.0)
		var bruit := hasard.randf_range(-1.0,1.0)
		aigu += (bruit-aigu)*.42
		grave += (bruit-grave)*.12
		res[i] = (voix*.055+(aigu-grave)*souffle)*_enveloppe(t,duree,.18,duree*.5)
	return _flux(res)

## Quatre secondes en boucle à 120 à la minute : grosse caisse, maracas, cloche, basse.
static func _musique() -> AudioStreamWAV:
	var hasard := RandomNumberGenerator.new()
	hasard.seed = 77
	var res := PackedFloat32Array()
	res.resize(4*TAUX)
	var cloche: Array[int] = [0,3,6,10,12]
	var basse: Array[float] = [98.0,98.0,130.8,146.8,98.0,146.8,130.8,110.0]
	for i: int in res.size():
		var t := float(i)/TAUX
		var temps := fmod(t,.5)
		var pas := int(t/.125)%16
		var dans_pas := fmod(t,.125)
		var v := .5*sin(TAU*(52.0+60.0*exp(-temps*38.0))*temps)*exp(-temps*11.0)
		v += .10*hasard.randf_range(-1.0,1.0)*exp(-dans_pas*(40.0 if pas%2==1 else 75.0))
		if pas in cloche:
			v += .13*(sin(TAU*812.0*dans_pas)+.6*sin(TAU*1204.0*dans_pas))*exp(-dans_pas*30.0)
		v += .24*sin(TAU*basse[int(t/.5)%8]*temps)*exp(-temps*5.0)*clampf(temps/.01,0.0,1.0)
		res[i] = v
	return _flux(res,true)
