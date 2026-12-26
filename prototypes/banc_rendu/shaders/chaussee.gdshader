shader_type spatial;
// Sol urbain en coordonnées monde : asphalte, trottoir ou terre selon les textures.
// L'eau est pilotée par les paramètres globaux vv_*, communs à toute la ville.
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normale_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bruit_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 teinte : source_color = vec3(0.75);
uniform vec3 poussiere : source_color = vec3(0.42, 0.25, 0.15);
uniform float quantite_poussiere : hint_range(0.0, 1.0) = 0.35;
uniform float echelle = 0.32;
uniform float rugosite_seche : hint_range(0.0, 1.0) = 0.9;
uniform float porosite : hint_range(0.0, 1.0) = 0.6;
uniform float fissures : hint_range(0.0, 1.0) = 0.6;
global uniform float vv_humidite;
global uniform float vv_flaques;
global uniform float vv_pluie;

varying vec3 monde;

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

// Impacts de gouttes : anneaux qui s'élargissent, une cellule = une goutte.
vec2 ondes(vec2 p, float t) {
	vec2 cellule = floor(p);
	vec2 somme = vec2(0.0);
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			vec2 c = cellule + vec2(float(i), float(j));
			vec2 h = hash2(c);
			float age = fract(t + h.x * 7.0);
			vec2 d = p - c - hash2(c + floor(t + h.x * 7.0));
			float r = length(d) + 0.0001;
			float onde = sin((r - age * 0.9) * 38.0) * smoothstep(0.12, 0.0, abs(r - age * 0.9));
			somme += d / r * onde * (1.0 - age);
		}
	}
	return somme;
}

void fragment() {
	vec2 p = monde.xz;
	vec3 base = texture(albedo_tex, p * echelle).rgb;
	// Seconde lecture tournée : casse la répétition visible.
	vec3 base2 = texture(albedo_tex, mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * echelle * 0.37).rgb;
	float grand = texture(bruit_tex, p * 0.011).r;
	float moyen = texture(bruit_tex, p * 0.071).r;
	float fin = texture(bruit_tex, p * 0.43).r;
	vec3 couleur = mix(base, base2, 0.45) * teinte;
	couleur = mix(vec3(dot(couleur, vec3(0.333))), couleur, 0.7);
	couleur *= mix(0.72, 1.18, moyen);
	// Reprises de goudron aux bords francs.
	float reprise = smoothstep(0.60, 0.615, texture(bruit_tex, p * 0.027 + 0.37).r) * fissures;
	couleur *= mix(1.0, 0.62, reprise);
	// Fissures : crête d'un bruit déformé.
	float crete = abs(texture(bruit_tex, p * 0.045 + fin * 0.012).r - 0.5);
	float fissure = (1.0 - smoothstep(0.0, 0.006, crete)) * fissures * smoothstep(0.42, 0.6, grand);
	couleur *= 1.0 - fissure * 0.75;
	float sable = smoothstep(0.42, 0.78, grand * 0.55 + fin * 0.45) * quantite_poussiere;
	couleur = mix(couleur, poussiere * mix(0.8, 1.2, fin), sable);

	float creux = smoothstep(0.42, 0.62, grand * 0.62 + moyen * 0.38 + fissure * 0.05);
	float flaque = smoothstep(1.0 - vv_flaques, 1.12 - vv_flaques, creux) * step(0.001, vv_flaques);
	float mouille = clamp(vv_humidite * (0.75 + 0.5 * moyen), 0.0, 1.0);
	couleur *= mix(1.0, mix(0.8, 0.38, porosite), max(mouille, flaque));
	couleur = mix(couleur, couleur * vec3(0.62, 0.52, 0.42), flaque * 0.6);
	ALBEDO = couleur;
	ROUGHNESS = mix(mix(rugosite_seche, 0.28 + 0.16 * fin, mouille), 0.03, flaque);
	SPECULAR = mix(0.5, 0.35, flaque);

	vec3 n = texture(normale_tex, p * echelle).xyz;
	vec2 rides = vec2(0.0);
	if (vv_pluie > 0.01 && flaque > 0.01) {
		float loin = smoothstep(28.0, 8.0, length(VERTEX));
		rides = ondes(p * 5.0, TIME * 1.7) * 0.10 * vv_pluie * loin;
	}
	n.xy = mix(n.xy, vec2(0.5) + rides, flaque);
	NORMAL_MAP = n;
	// Le relief s'efface au loin : sinon il scintille avec l'anticrénelage temporel.
	float relief = 0.25 * smoothstep(45.0, 6.0, length(VERTEX));
	NORMAL_MAP_DEPTH = mix(mix(relief, relief * 0.5, mouille), 1.0, flaque);
}
