shader_type spatial;
// Façade urbaine paramétrique. UV en mètres (x le long du mur, y depuis le sol).
// UV2 = longueur du mur, hauteur du mur. COLOR = graine, étages / 20, donne sur rue, alpha libre.
// Sert de façade d'arrière-plan : les bâtiments repères doivent être modélisés.
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D enduit_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D enduit_normale : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bruit_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float hauteur_etage = 3.1;
uniform float largeur_travee = 3.3;
uniform float retrait = 0.16;
global uniform float vv_humidite;
global uniform float vv_nuit;

varying vec3 vue_mur;
// Constantes par mur : interpolées, elles feraient basculer le tirage d'un pixel à l'autre.
varying flat vec3 mur_id;
varying flat vec2 mur_taille;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }

vec3 palette(float g) {
	// Enduits fanés : crème, ocre, vert d'eau, bleu passé, rose, blanc cassé, béton nu.
	int i = int(g * 7.0) % 7;
	vec3 c[7] = {vec3(.74,.67,.53), vec3(.66,.47,.27), vec3(.50,.60,.52), vec3(.45,.55,.63),
		vec3(.67,.48,.42), vec3(.76,.74,.69), vec3(.47,.46,.44)};
	return c[i];
}

void vertex() {
	mur_id = COLOR.rgb;
	mur_taille = UV2;
	vec3 u = normalize(cross(vec3(0.0, 1.0, 0.0), NORMAL));
	TANGENT = u;
	BINORMAL = vec3(0.0, 1.0, 0.0);
	vec3 oeil = CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 nm = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	vec3 um = normalize(MODEL_NORMAL_MATRIX * u);
	vue_mur = vec3(dot(oeil, um), oeil.y, dot(oeil, nm));
}

void fragment() {
	float graine = mur_id.r;
	float etages = max(1.0, round(mur_id.g * 20.0));
	float rue = step(0.5, mur_id.b);
	vec2 m = UV;
	float grand = texture(bruit_tex, vec2(m.x * 0.035 + graine * 7.0, m.y * 0.035)).r;
	float fin = texture(bruit_tex, m * 0.31 + graine).r;
	float coulure = texture(bruit_tex, vec2(m.x * 0.42 + graine * 3.0, m.y * 0.022)).r;

	vec3 mur = texture(enduit_tex, m * 0.28).rgb;
	// L'enduit ne fournit que le grain ; la teinte vient de la palette.
	mur = mix(vec3(0.62), vec3(dot(mur, vec3(.333))) * 1.5, 0.35) * 1.45 * palette(graine);
	mur *= mix(0.78, 1.12, grand);
	// Écailles de peinture laissant voir le ciment.
	mur = mix(mur, vec3(0.36, 0.34, 0.31), smoothstep(0.63, 0.67, fin * 0.55 + grand * 0.45));
	float rugosite = 0.88;
	float metal = 0.0;
	vec3 emission = vec3(0.0);
	float proche = smoothstep(40.0, 8.0, length(VERTEX));
	vec3 n = mix(vec3(0.5, 0.5, 1.0), texture(enduit_normale, m * 0.28).xyz, 0.6 * proche);

	float niveau = floor(m.y / hauteur_etage);
	float y = m.y - niveau * hauteur_etage;
	float travees = max(1.0, floor(mur_taille.x / (largeur_travee + graine)));
	float pas = mur_taille.x / travees;
	float colonne = floor(m.x / pas);
	float x = m.x - colonne * pas;
	float tirage = hash(vec2(colonne + graine * 91.0, niveau + graine * 17.0));
	bool rdc = niveau < 0.5;
	bool plein = mur_taille.x < 1.8 || niveau >= etages;

	vec2 centre = vec2(pas * 0.5, 1.60);
	vec2 demi = vec2(min(0.70 + graine * 0.45, pas * 0.38), 0.72);
	if (rdc && rue > 0.5) {
		centre.y = 1.30;
		demi = vec2(pas * 0.5 - 0.22, 1.27);
	} else if (rdc && tirage > 0.6) {
		centre.y = 1.08;
		demi = vec2(0.46, 1.06);
	}
	// Retrait de la baie : le plan du vitrage est décalé selon l'angle de vue.
	vec2 q = vec2(x, y) - centre;
	bool dans_baie = !plein && all(lessThan(abs(q), demi));
	float ombre = 1.0;
	if (dans_baie) {
		vec3 v = normalize(vue_mur);
		vec2 fond = q - v.xy / max(v.z, 0.12) * retrait;
		if (any(greaterThan(abs(fond), demi))) {
			mur *= 0.62; // tableau de la baie
			ombre = 0.7;
		} else {
			ombre = smoothstep(0.0, 0.35, demi.y - fond.y) * 0.65 + 0.35;
			bool rideau = rdc && (rue > 0.5 || tirage > 0.6) && tirage < 0.72;
			if (rideau) {
				// Rideau métallique ou porte en tôle, peint et rouillé.
				float lame = fract(fond.y * 11.0);
				vec3 peinture = mix(palette(fract(tirage * 5.3)) * 0.62, vec3(.10,.22,.30), step(.5, fract(tirage * 9.1)));
				float rouille = smoothstep(0.52, 0.75, fin * 0.6 + coulure * 0.4 + (1.0 - (fond.y + demi.y)) * 0.12);
				mur = mix(peinture, vec3(.25,.11,.05), rouille);
				// Relief des lames, effacé quand une lame devient plus fine qu'un pixel.
				float net = 1.0 - smoothstep(0.15, 0.45, fwidth(fond.y * 11.0));
				n = vec3(0.5, 0.5 + 0.32 * cos(lame * 6.2831) * net, 1.0);
				rugosite = mix(0.42, 0.85, rouille);
				metal = 0.25 * (1.0 - rouille);
			} else {
				vec2 a = abs(fond);
				bool cadre = a.x > demi.x - 0.055 || a.y > demi.y - 0.055 || a.x < 0.025;
				bool grille = !rdc && tirage > 0.35 && (abs(fract(fond.x * 7.5) - 0.5) > 0.455 || abs(fract(fond.y * 2.6) - 0.5) > 0.482);
				if (cadre || grille) {
					mur = grille ? vec3(.10,.10,.09) : mix(vec3(.55,.54,.5), vec3(.20,.12,.07), step(.5, graine));
					rugosite = 0.5;
				} else {
					// Pièce sombre, rideau éventuel, reflet laissé au moteur.
					float tissu = step(0.55, fract(tirage * 13.7)) * step(fond.x * sign(tirage - .5), demi.x * 0.2);
					vec3 dedans = mix(vec3(.012,.014,.015), palette(fract(tirage * 3.1)) * 0.22, tissu);
					mur = dedans * (0.8 + 0.3 * sin(fond.x * 60.0) * tissu);
					rugosite = 0.06 + 0.12 * fin;
					n = vec3(0.5, 0.5, 1.0);
					float allume = step(1.0 - 0.42 * vv_nuit, fract(tirage * 27.3)) * step(0.01, vv_nuit);
					vec3 lampe = mix(vec3(1.0, .62, .30), vec3(.72, .88, 1.0), step(.55, fract(tirage * 7.7)));
					emission = lampe * allume * mix(0.9, 0.35, tissu) * (0.45 + 0.55 * smoothstep(-demi.y, demi.y, fond.y));
				}
			}
		}
	} else {
		// Coulures noires des saisons des pluies : sous l'acrotère et les appuis.
		float haut = mur_taille.y - m.y;
		float sale = smoothstep(4.5, 0.0, haut) * smoothstep(0.40, 0.70, coulure);
		float sous_appui = (abs(q.x) < demi.x + 0.1 && q.y < -demi.y && !rdc && !plein) ? smoothstep(-demi.y - 1.0, -demi.y, q.y) : 0.0;
		sale = max(sale, sous_appui * smoothstep(0.42, 0.62, coulure));
		mur = mix(mur, vec3(.075,.072,.060), sale * 0.78);
		// Éclaboussures de latérite au pied du mur.
		mur = mix(mur, vec3(.33,.17,.09), smoothstep(0.9, 0.0, m.y + fin * 0.5) * 0.65);
		// Bandeau de plancher.
		if (y < 0.16 && niveau > 0.5) { mur *= 0.86; }
	}
	float mouille = vv_humidite * (dans_baie ? 0.2 : 0.7);
	ALBEDO = mur * mix(1.0, 0.62, mouille);
	ROUGHNESS = mix(rugosite, rugosite * 0.55, mouille);
	METALLIC = metal;
	EMISSION = emission;
	AO = ombre;
	AO_LIGHT_AFFECT = 0.55;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = 0.8;
}
