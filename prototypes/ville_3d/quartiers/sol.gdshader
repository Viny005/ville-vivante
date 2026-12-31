shader_type spatial;
// Terrain de quartier : latérite battue, bitume usé, herbe, flaques. Les masques
// viennent du relevé : R passage, V goudron, B creux, A herbe.
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D masque_tex : filter_linear, repeat_disable;
uniform sampler2D canal_tex : filter_linear, repeat_disable;
uniform sampler2D terre_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D terre_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D terre_orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D goudron_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D goudron_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D goudron_orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D taches_tex : filter_linear_mipmap, repeat_enable;
uniform float etendue = 341.0;
uniform float demi = 170.0;
uniform float humidite : hint_range(0.0, 1.0) = 0.0;
uniform float flaques : hint_range(0.0, 1.0) = 0.0;
global uniform float vv_pluie;
varying vec3 monde;

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, -1.0);
}

vec2 hash2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

vec2 ondes(vec2 p, float t) {
	vec2 cellule = floor(p), somme = vec2(0.0);
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			vec2 c = cellule + vec2(float(i), float(j));
			vec2 h = hash2(c);
			float age = fract(t + h.x * 7.0);
			vec2 d = p - c - hash2(c + floor(t + h.x * 7.0));
			float r = length(d) + 0.0001;
			somme += d / r * sin((r - age * 0.9) * 38.0) * smoothstep(0.12, 0.0, abs(r - age * 0.9)) * (1.0 - age);
		}
	}
	return somme;
}

void fragment() {
	vec2 ou = (monde.xz + demi + 0.5) / etendue;
	if (texture(canal_tex, ou).r * 10.2 < 1.45) {
		discard;
	}
	vec4 m = texture(masque_tex, ou);
	float loin = length(VERTEX);
	vec4 large = texture(taches_tex, monde.xz * 0.031);
	vec4 moyen = texture(taches_tex, monde.xz * 0.17 + 0.37);
	vec4 fin = texture(taches_tex, monde.xz * 0.71 + 0.11);
	// Les creux du relevé sont au mètre : les adoucir et casser leurs bords droits.
	vec2 flou = (moyen.rg - 0.5) * 3.0;
	float creux = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 o = vec2(i < 2 ? -1.1 : 1.1, i % 2 == 0 ? -1.1 : 1.1);
		creux += 0.25 * texture(masque_tex, ou + (o + flou) / etendue).b;
	}
	vec2 uv = monde.xz * 0.25;
	vec2 uv2 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * uv * 0.37 + 0.29;
	float melange = smoothstep(0.35, 0.65, large.g);
	vec3 terre = mix(texture(terre_color, uv).rgb, texture(terre_color, uv2).rgb, 0.25 + 0.5 * melange);
	vec3 orm = texture(terre_orm, uv).rgb;
	vec3 relief = texture(terre_normal, uv).xyz;
	// Le passage tasse et éclaircit la terre ; les cours restent plus brunes.
	terre = mix(terre * vec3(0.80, 0.78, 0.78), terre * vec3(1.04, 1.04, 1.06), m.r);
	// La latérite sèche est poudreuse et délavée, plus rouge là où elle est fraîche.
	float gris = dot(terre, vec3(0.3, 0.6, 0.1));
	// Photos de Douala : beige à ocre clair ; l'ocre vif reste rare.
	terre = mix(terre, vec3(gris) * vec3(1.42, 1.16, 0.84), 0.62 + 0.26 * smoothstep(0.30, 0.6, large.r));
	// Rigoles creusées par le ruissellement.
	float rigole = smoothstep(0.10, 0.02, abs(texture(taches_tex, monde.xz * vec2(0.052, 0.047)).r - 0.5)) * (0.4 + 0.6 * m.r);
	terre *= 1.0 - 0.30 * rigole;
	terre *= mix(0.80, 1.14, moyen.g) * mix(0.90, 1.08, fin.r);

	// Goudron rongé par les bords et par plaques.
	vec3 noir = texture(goudron_color, monde.xz * 0.5).rgb * vec3(1.55, 1.45, 1.32);
	float tenue = m.g * 1.5 - 0.42 + (moyen.r - 0.5) * 0.9 + (fin.g - 0.5) * 0.35;
	float goudron = smoothstep(0.42, 0.52, tenue);
	float poussiere = smoothstep(0.55, 0.15, m.g * 0.7 + moyen.b * 0.3) * 0.7 + 0.22 * fin.b;
	noir = mix(noir, terre * 0.75, clamp(poussiere, 0.0, 0.75));
	vec3 couleur = mix(terre, noir, goudron);
	orm = mix(orm, texture(goudron_orm, monde.xz * 0.5).rgb, goudron);
	relief = mix(relief, texture(goudron_normal, monde.xz * 0.5).xyz, goudron);

	// Tapis d'herbe rase sous les touffes.
	float herbe = smoothstep(0.42, 0.72, m.a * 0.75 + (fin.g - 0.5) * 0.7 + (moyen.r - 0.4) * 0.3) * (1.0 - goudron);
	couleur = mix(couleur, vec3(0.055, 0.075, 0.022) * mix(0.7, 1.5, fin.r), herbe * 0.82);
	float rugosite = mix(orm.g, 0.95, herbe);

	// Eau dans les creux des ruelles.
	float mouille = clamp(humidite * (0.75 + 0.5 * moyen.g), 0.0, 1.0);
	float fond = creux * 0.62 + large.g * 0.28 + moyen.g * 0.22 - herbe * 0.3;
	float seuil = mix(1.05, 0.44, flaques);
	float flaque = smoothstep(seuil, seuil + 0.05, fond) * step(0.02, flaques);
	couleur *= mix(1.0, 0.50, max(mouille, flaque));
	couleur = mix(couleur, vec3(0.085, 0.045, 0.024), flaque * 0.75 * (1.0 - goudron));
	rugosite = mix(rugosite, rugosite * 0.45, mouille);
	rugosite = mix(rugosite, 0.04, flaque);
	vec2 pente = (relief.xy * 2.0 - 1.0) * 0.6 * smoothstep(55.0, 8.0, loin) * (1.0 - 0.5 * mouille);
	vec2 rides = vv_pluie > 0.01 ? ondes(monde.xz * 5.0, TIME * 1.7) * 0.10 * vv_pluie * smoothstep(28.0, 8.0, loin) : vec2(0.0);
	pente = mix(pente, rides, flaque);
	NORMAL_MAP = vec3(pente * 0.5 + 0.5, 1.0);
	ALBEDO = couleur;
	ROUGHNESS = rugosite;
	AO = mix(orm.r, 1.0, flaque);
	SPECULAR = mix(0.4, 0.5, flaque);
}
