shader_type spatial;
// Matière commune du décor : bitume, béton, enduit, métal, tôle, terre, écorce.
// Conçu pour les cubes unité mis à l'échelle de city.gd : aucune UV nécessaire,
// la texture est posée en mètres et les arêtes sont adoucies par le calcul.
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D couleur_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normale_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// R occlusion, V rugosité, B usure (écaille, rouille, sable).
uniform sampler2D orm_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D taches_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 teinte = vec3(1.0);
uniform vec3 fond = vec3(0.6);           // couleur moyenne de la peinture intacte
uniform float echelle = 0.4;             // répétitions par mètre
uniform float contraste : hint_range(0.0, 1.0) = 1.0; // 0 : couleur moyenne unie
uniform float relief : hint_range(0.0, 2.0) = 1.0;
uniform float peint : hint_range(0.0, 1.0) = 0.0;     // 1 : l'usure garde sa propre couleur
uniform float usure : hint_range(0.0, 1.0) = 0.5;
uniform float metal : hint_range(0.0, 1.0) = 0.0;
uniform float brillance : hint_range(-0.6, 0.6) = 0.0;
uniform float porosite : hint_range(0.0, 1.0) = 0.6;
uniform float facade : hint_range(0.0, 1.0) = 0.0;    // coulures et soubassement
uniform float chaussee : hint_range(0.0, 1.0) = 0.0;  // flaques
uniform float marquage : hint_range(0.0, 1.0) = 0.0;  // peinture routière
uniform float arrondi = 0.015;                        // rayon des arêtes, en mètres
uniform vec4 creux[16];                               // x, z, rayon x, rayon z
uniform int nombre_creux = 0;

global uniform float vv_humidite;
global uniform float vv_flaques;
global uniform float vv_pluie;
global uniform float vv_salissure;

varying vec3 monde;
varying vec2 pose;
varying vec3 local_m;
varying flat vec3 taille;
varying flat vec3 face;
varying flat vec3 axe_t;
varying flat vec3 axe_b;
varying vec3 axe_n;
varying flat mat3 repere;

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	taille = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	repere = mat3(MODEL_MATRIX[0].xyz / taille.x, MODEL_MATRIX[1].xyz / taille.y, MODEL_MATRIX[2].xyz / taille.z);
	local_m = VERTEX * taille;
	face = abs(NORMAL);
	axe_n = normalize(repere * (NORMAL / taille));
	vec3 haut = abs(axe_n.y) > 0.7 ? vec3(0.0, 0.0, -1.0) : vec3(0.0, 1.0, 0.0);
	axe_b = normalize(haut - axe_n * dot(haut, axe_n));
	axe_t = cross(axe_b, axe_n);
	pose = vec2(dot(monde, axe_t), -dot(monde, axe_b));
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
			somme += d / r * sin((r - age * 0.9) * 38.0) * smoothstep(0.12, 0.0, abs(r - age * 0.9)) * (1.0 - age);
		}
	}
	return somme;
}

void fragment() {
	float loin = length(VERTEX);
	vec2 uv = pose * echelle;
	vec3 brute = texture(couleur_tex, uv).rgb;
	vec3 orm = texture(orm_tex, uv).rgb;
	vec3 grain = texture(normale_tex, uv).xyz * 2.0 - 1.0;
	vec4 large = texture(taches_tex, pose * 0.043);
	vec4 moyen = texture(taches_tex, pose * 0.21 + 0.37);
	// Relecture tournée, plus grande : la répétition ne se voit plus.
	vec2 uv2 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * uv * 0.41 + 0.29;
	float melange = smoothstep(0.35, 0.65, large.g) * (1.0 - facade);
	brute = mix(brute, texture(couleur_tex, uv2).rgb, melange * 0.7);
	orm = mix(orm, texture(orm_tex, uv2).rgb, melange * 0.7);

	brute = mix(fond, brute, contraste);

	// Usure : présente par plaques, et réglable.
	float niveau = usure * vv_salissure * 1.6;
	float plaque = smoothstep(1.0 - niveau * 0.75, 1.08 - niveau * 0.75, large.r * 0.65 + moyen.g * 0.35);
	float abime = orm.b * plaque;
	vec3 intact = mix(brute, fond, orm.b * peint) * teinte;
	vec3 couleur = mix(intact, brute, abime * peint);
	couleur *= mix(0.86, 1.12, large.g);
	float rugosite = clamp(orm.g + brillance * (1.0 - abime), 0.04, 1.0);
	float cavite = mix(1.0, orm.r, 0.8);

	// Peinture routière, mangée par le trafic.
	float trace = marquage * smoothstep(0.30, 0.46, moyen.b * 0.6 + large.a * 0.4 + 0.12);
	couleur = mix(couleur, vec3(0.50, 0.48, 0.42) * mix(0.75, 1.0, moyen.g), trace);

	// Façades : coulures sous les rebords, éclaboussures de latérite en bas.
	float sous_rebord = taille.y * 0.5 - local_m.y;
	float mur = facade * (1.0 - step(0.7, abs(axe_n.y)));
	float filets = texture(taches_tex, vec2(pose.x * 0.55, pose.y * 0.045)).a;
	float coulure = mur * smoothstep(3.6, 0.0, sous_rebord) * smoothstep(0.50, 0.78, filets + 0.10 * moyen.g);
	couleur = mix(couleur, couleur * vec3(0.36, 0.35, 0.31), coulure * vv_salissure);
	float bas = mur * smoothstep(1.15, 0.0, monde.y + (moyen.g - 0.5) * 0.9);
	couleur = mix(couleur, vec3(0.19, 0.115, 0.07), bas * vv_salissure * 0.75);
	rugosite = mix(rugosite, 0.95, max(coulure, bas) * 0.6);

	// Eau. Les surfaces tournées vers le ciel se mouillent entièrement.
	float vers_ciel = smoothstep(0.4, 0.8, axe_n.y);
	float mouille = clamp(vv_humidite * (0.7 + 0.6 * moyen.g) * mix(0.35 + 0.5 * bas + 0.4 * coulure, 1.0, vers_ciel), 0.0, 1.0);
	float flaque = 0.0;
	if (chaussee > 0.0 && vv_flaques > 0.001) {
		float profondeur = 0.60 * large.g + 0.40 * large.r;
		// L'eau gagne d'abord le caniveau, à 4,5 m de l'axe de la rue.
		profondeur += 0.16 * smoothstep(3.0, 4.4, abs(monde.x)) * step(abs(monde.z), 86.0);
		for (int i = 0; i < nombre_creux; i++) {
			vec2 e = (monde.xz - creux[i].xy) / max(creux[i].zw, vec2(0.01));
			profondeur = max(profondeur, 1.15 - 0.55 * length(e) + (moyen.g - 0.5) * 0.35);
		}
		float seuil = mix(1.02, 0.535, vv_flaques);
		flaque = smoothstep(seuil, seuil + 0.055, profondeur) * vers_ciel * chaussee;
	}
	couleur *= mix(1.0, mix(0.85, 0.42, porosite), max(mouille, flaque));
	rugosite = mix(rugosite, rugosite * mix(0.75, 0.24, vers_ciel), mouille);
	rugosite = mix(rugosite, 0.03, flaque);
	couleur = mix(couleur, couleur * vec3(0.70, 0.60, 0.48), flaque * 0.6);

	// Relief : s'efface au loin pour ne pas scintiller.
	float force = relief * smoothstep(60.0, 8.0, loin) * (1.0 - 0.7 * mouille) * (1.0 - 0.5 * trace);
	vec2 pente = grain.xy * force;
	if (flaque > 0.01) {
		vec2 rides = vv_pluie > 0.01 ? ondes(monde.xz * 5.0, TIME * 1.7) * 0.10 * vv_pluie * smoothstep(28.0, 8.0, loin) : vec2(0.0);
		pente = mix(pente, rides, flaque);
	}
	vec3 n = normalize(axe_n);
	// Arêtes adoucies : accrochent la lumière comme un vrai bord.
	if (arrondi > 0.0) {
		vec3 demi = taille * 0.5;
		vec3 rayon = min(vec3(arrondi), demi * 0.6);
		vec3 bord = (1.0 - smoothstep(vec3(0.0), rayon, demi - abs(local_m))) * (1.0 - face) * smoothstep(30.0, 6.0, loin);
		n = normalize(n + repere * (bord * sign(local_m)) * 0.8 * (1.0 - flaque));
	}
	n = normalize(n + axe_t * pente.x + axe_b * pente.y);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = couleur;
	ROUGHNESS = rugosite;
	METALLIC = metal * (1.0 - abime);
	SPECULAR = mix(0.5, 0.35, flaque);
	AO = mix(cavite, 1.0, flaque);
	AO_LIGHT_AFFECT = 0.25;
}
