shader_type spatial;
// Façades de Douala : une matière répétable, puis trois salissures qui ont une cause.
// COLOR.r vaut 1 sous les dalles et 0 au pied du panneau (peint dans les modèles).
uniform sampler2D couleur : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : repeat_enable, filter_linear_mipmap;
uniform sampler2D salissure : repeat_enable, filter_linear_mipmap;
uniform vec3 teinte : source_color = vec3(1.0);
uniform float encrassement : hint_range(0.0, 1.0) = 0.55;
uniform float humidite : hint_range(0.0, 1.0) = 0.0;
uniform float ecaillage : hint_range(0.0, 1.0) = 1.0;
// 0 : sol à la hauteur 0 du monde. 1 : COLOR.g donne la hauteur au-dessus du terrain, / 4 m.
uniform float sol_en_relief = 0.0;
// Part du dessin de la texture remplacée par sa couleur moyenne.
uniform float attenuation : hint_range(0.0, 1.0) = 0.0;
uniform float detail : hint_range(0.0, 1.0) = 1.0;   // 0 : aspect simple, moins de lectures
uniform float force_relief : hint_range(0.0, 1.5) = 0.55;
uniform float grain_matiere : hint_range(0.0, 1.0) = 1.0; // 0 : peinture lisse, 1 : matière brute
uniform vec3 fond = vec3(0.6);                        // couleur moyenne de la texture
varying float hauteur;

void vertex() {
	hauteur = mix((MODEL_MATRIX * vec4(VERTEX, 1.0)).y, COLOR.g * 4.0, sol_en_relief);
}

void fragment() {
	vec3 brute = texture(couleur, UV).rgb;
	vec3 o = texture(orm, UV).rgb;
	// Le relief s'efface au loin : il scintillait et noircissait les murs.
	float force = force_relief * smoothstep(55.0, 6.0, length(VERTEX));
	float pan = 1.0;
	if (detail > 0.5) {
		// Seconde lecture, tournée et plus grande : la répétition disparaît.
		vec2 uv2 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * UV * 0.37 + 0.29;
		vec3 large = texture(salissure, UV * 0.023 + vec2(0.11, 0.53)).rgb;
		brute = mix(brute, texture(couleur, uv2).rgb, smoothstep(0.30, 0.70, large.g) * 0.65 * ecaillage);
		// La peinture couvre la matière ; elle passe au soleil par grands pans.
		brute = mix(fond, brute, grain_matiere);
		pan = mix(0.88, 1.10, large.r);
	}
	vec3 c = brute * teinte * pan;
	// Sur de grands murs nus, les cloques de l'enduit ne doivent pas dessiner un motif.
	// Sans effet demandé (Akwa), la texture n'est pas lue une deuxième fois.
	float lisse = max(attenuation, 0.80 * sol_en_relief * ecaillage);
	if (lisse > 0.0) {
		c = mix(c, textureLod(couleur, UV, 5.0).rgb * teinte, lisse);
	}
	float coule = texture(salissure, UV * vec2(0.45, 0.31)).r;
	float tache = texture(salissure, UV * 0.071 + vec2(0.31, 0.07)).g;
	float grain = texture(salissure, UV * 0.53).b;
	c *= mix(1.0, 0.84, tache * encrassement);
	// Peinture écaillée jusqu'au ciment.
	float nu = smoothstep(1.02, 1.06, tache * 0.75 + grain * 0.42 - 0.24 * sol_en_relief) * ecaillage * encrassement;
	c = mix(c, vec3(0.27, 0.25, 0.21), nu * mix(1.0, 0.55, sol_en_relief));
	// Eau noire sous les dalles.
	float eau = coule * smoothstep(0.05, 1.0, COLOR.r) * encrassement;
	// Longues coulures verticales des saisons des pluies.
	if (sol_en_relief * ecaillage > 0.0) {
		float longue = smoothstep(0.25, 0.70, texture(salissure, UV * vec2(0.83, 0.045) + vec2(0.0, 0.4)).r);
		eau = max(eau, longue * sqrt(COLOR.r) * encrassement * 1.9 * sol_en_relief * ecaillage);
	}
	c = mix(c, vec3(0.055, 0.050, 0.040), eau * 0.55);
	// Terre rouge projetée par la pluie sur le premier mètre.
	float terre = smoothstep(1.15, 0.05, hauteur + (grain - 0.5) * 0.9);
	c = mix(c, vec3(0.20, 0.085, 0.040), terre * 0.60 * encrassement * (1.0 - 0.7 * attenuation));
	c *= mix(1.0, 0.66, humidite);
	ALBEDO = c;
	// En façade à l'ombre, l'occlusion des cloques et des pores ferait des points noirs.
	AO = mix(o.r, 1.0, max(attenuation, 0.85 * sol_en_relief * ecaillage));
	ROUGHNESS = mix(clamp(o.g + nu * 0.2 + eau * 0.1, 0.0, 1.0), 0.38, humidite * 0.75);
	METALLIC = o.b * (1.0 - terre);
	NORMAL_MAP = texture(relief, UV).rgb;
	// Le crépi en relief ne doit pas grésiller de loin ni en lumière rasante.
	NORMAL_MAP_DEPTH = mix(force, mix(0.55 - 0.45 * attenuation, 0.12, smoothstep(6.0, 45.0, length(VERTEX))), sol_en_relief);
}
