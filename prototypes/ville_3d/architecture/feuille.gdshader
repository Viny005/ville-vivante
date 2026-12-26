shader_type spatial;
// Feuilles du kit : chacune est un quadrilatère (base, pointe, deux côtés).
// La lumière est prise par le houppier entier, la teinte varie feuille à feuille.
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec3 teinte : source_color = vec3(0.2, 0.3, 0.1);
uniform vec3 centre = vec3(0.0, 5.0, 0.0);   // milieu du houppier, repère du modèle
uniform vec3 rayon = vec3(3.0);
uniform float gonflement : hint_range(0.0, 1.0) = 0.7;
uniform float separees : hint_range(0.0, 1.0) = 1.0; // 0 : grandes feuilles continues
uniform float detail : hint_range(0.0, 1.0) = 1.0;
global uniform float vv_vent;
global uniform float vv_humidite;
varying flat vec3 tirage;
varying float profondeur;
varying float nervure;
varying float bout;

void vertex() {
	float n = float(VERTEX_ID / 4) * separees + floor(MODEL_MATRIX[3].z);
	tirage = fract(sin(vec3(n, n + 17.3, n + 41.7)) * vec3(43758.5453, 22578.1459, 19642.3490));
	tirage = mix(vec3(0.35, 0.0, 0.0), tirage, separees);
	vec3 dehors = (VERTEX - centre) / rayon;
	profondeur = clamp(length(dehors), 0.0, 1.0);
	int rang = VERTEX_ID % 4;
	nervure = (rang == 2 ? 1.0 : rang == 3 ? -1.0 : 0.0) * separees;
	bout = rang == 1 ? 1.0 : rang == 0 ? 0.0 : 0.5;
	if (detail > 0.5) {
		NORMAL = normalize(mix(NORMAL * sign(dot(NORMAL, dehors + vec3(0.0, 0.3, 0.0)) + 0.0001), normalize(dehors + vec3(0.0, 0.35, 0.0)), gonflement));
		vec3 monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float t = TIME * (1.1 + vv_vent * 1.6);
		float balance = sin(t + monde.x * 0.7 + monde.z * 0.5) * 0.04;
		float frisson = sin(t * 6.0 + tirage.x * 40.0) * 0.014 * bout * separees;
		VERTEX += vec3(1.0, 0.4, 0.5) * (balance + frisson) * (0.3 + 1.4 * vv_vent) * profondeur;
	}
}

void fragment() {
	vec3 c = teinte;
	float creux = 1.0;
	if (detail > 0.5) {
		c *= mix(vec3(0.50, 0.60, 0.52), vec3(1.05, 0.98, 0.80), tirage.x);
		// Quelques feuilles jaunes ou brunies, jeunes pousses plus claires au bord.
		c = mix(c, vec3(0.30, 0.20, 0.035), step(0.965, tirage.y) * separees);
		c = mix(c, c * vec3(1.25, 1.20, 0.9), step(0.75, tirage.z) * smoothstep(0.7, 1.0, profondeur));
		c *= mix(1.35, 1.0, smoothstep(0.0, 0.10, abs(nervure)) * separees + (1.0 - separees));
		creux = mix(0.18, 1.0, smoothstep(0.40, 1.0, profondeur));
	}
	// Sans l'inversion automatique des faces arrière : la normale est déjà celle du houppier.
	NORMAL = detail > 0.5 && !FRONT_FACING ? -NORMAL : NORMAL;
	ALBEDO = c * mix(1.0, 0.8, vv_humidite);
	ROUGHNESS = mix(0.62, 0.36, vv_humidite);
	SPECULAR = 0.25;
	AO = creux;
	AO_LIGHT_AFFECT = 0.7;
	BACKLIGHT = c * vec3(0.34, 0.38, 0.12) * creux;
}
