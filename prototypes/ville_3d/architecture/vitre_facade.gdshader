shader_type spatial;
// Fenêtres du kit : verre, rideau ou jalousie, pièce sombre derrière.
// Chaque fenêtre est un quadrilatère de quatre sommets consécutifs (vérifié par
// test_architecture.gd) : son rang donne un tirage propre à chaque logement.
render_mode specular_schlick_ggx;
uniform vec3 lumiere : source_color = vec3(1.0, 0.77, 0.52);
uniform float allumage : hint_range(0.0, 1.0) = 0.0;
uniform float detail : hint_range(0.0, 1.0) = 1.0;
uniform float trame : hint_range(0.0, 1.0) = 0.0;   // 1 : mur-rideau, trame de 1,7 m sur 3,4 m
global uniform float vv_humidite;
global uniform float vv_vitres;
varying flat vec3 tirage_fenetre;
varying vec2 coin_fenetre;    // 0 à 1 dans la fenêtre, origine en bas à gauche
varying vec3 oeil;    // direction du regard dans le repère du bâtiment

vec3 hacher(float n) {
	return fract(sin(vec3(n, n + 17.3, n + 41.7)) * vec3(43758.5453, 22578.1459, 19642.3490));
}

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	tirage_fenetre = hacher(float(VERTEX_ID / 4) * 1.37 + floor(o.x) * 0.71 + floor(o.z) * 2.13);
	int rang = VERTEX_ID % 4;
	coin_fenetre = vec2(rang == 1 || rang == 2 ? 1.0 : 0.0, rang == 1 || rang == 3 ? 1.0 : 0.0);
	vec3 camera = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	oeil = VERTEX - camera;
}

void fragment() {
	vec3 tirage = tirage_fenetre;
	vec2 coin = coin_fenetre;
	if (trame > 0.5) {
		vec2 grille = UV * 2.0 / vec2(1.7, 3.4);
		vec2 cellule = floor(grille);
		coin = vec2(grille.x - cellule.x, 1.0 - (grille.y - cellule.y));
		// Bureaux : pas de jalousies ni de rideaux de couleur, des stores clairs.
		tirage = hacher(dot(cellule, vec2(1.37, 7.31))) * vec3(1.0, 1.0, 0.70);
	}
	vec3 fond = vec3(0.008, 0.014, 0.018);
	vec3 lueur = lumiere * 0.6;
	float rugosite = 0.07;
	float occupe = step(tirage.y, clamp(vv_vitres * 1.6, 0.0, 1.0));
	if (detail > 0.5) {
		vec3 regard = normalize(oeil);
		vec2 pente = regard.xy / max(-regard.z, 0.15);
		// Pièce : mur du fond à 3 m, plus clair près du plafonnier.
		vec2 loin = coin + pente * vec2(1.4, 1.3);
		float mur = smoothstep(1.7, 0.2, distance(loin, vec2(0.5, 1.05)));
		vec3 piece = mix(vec3(0.42, 0.33, 0.22), vec3(0.30, 0.38, 0.36), step(0.5, tirage.z));
		fond = piece * 0.035 * (0.4 + mur);
		lueur = lumiere * piece * (0.35 + 1.5 * mur);
		// Rideau : deux pans plus ou moins tirés, 12 cm derrière le verre.
		vec2 pres = coin + pente * vec2(0.06, 0.055);
		float ouverture = tirage.x * 0.46;
		float bord = abs(pres.x - 0.5);
		float tissu = smoothstep(ouverture - 0.01, ouverture + 0.01, bord) * step(0.18, tirage.z);
		float pli = 0.62 + 0.38 * sin(pres.x * 70.0 + sin(pres.y * 3.0 + tirage.x * 9.0) * 1.3);
		vec3 etoffe = trame > 0.5 || tirage.y < 0.3 ? vec3(0.50, 0.44, 0.33) : tirage.y < 0.55 ? vec3(0.34, 0.10, 0.07)
			: tirage.y < 0.8 ? vec3(0.13, 0.22, 0.29) : vec3(0.42, 0.33, 0.12);
		fond = mix(fond, etoffe * pli * 0.32, tissu);
		lueur = mix(lueur, lumiere * etoffe * pli * 0.9, tissu);
		// Jalousies : lames de verre dépoli, une fenêtre sur quatre environ.
		if (tirage.z > 0.74) {
			float lame = fract(UV.y * 2.0 * 9.0);
			float net = smoothstep(30.0, 8.0, length(VERTEX));
			fond = mix(fond, vec3(0.10, 0.13, 0.13), 0.55) * mix(1.0, mix(1.25, 0.25, smoothstep(0.82, 0.95, lame)), net);
			lueur *= 0.7;
			NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(0.0, 0.28 * net, 0.0, 0.0)).xyz);
			rugosite = 0.24;
		}
		// Poussière dans le bas du vitrage, lavée par la pluie.
		float poussiere = smoothstep(0.35, 0.0, coin.y) * 0.35 * (1.0 - vv_humidite);
		fond = mix(fond, vec3(0.16, 0.12, 0.085), poussiere);
		rugosite = mix(rugosite, 0.5, poussiere);
	}
	ALBEDO = fond;
	ROUGHNESS = rugosite;
	SPECULAR = 0.8;
	EMISSION = lueur * allumage * occupe * 1.6;
}
