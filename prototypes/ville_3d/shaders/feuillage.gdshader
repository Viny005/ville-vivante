shader_type spatial;
// Feuilles en cartes découpées : vent, translucidité, teinte propre à chaque touffe.
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D couleur_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D normale_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 teinte = vec3(1.0);
uniform float palme = 0.0;          // 1 : folioles pleines, sans texture
uniform float souplesse = 1.0;
global uniform float vv_vent;
global uniform float vv_humidite;

varying flat float hasard;
varying vec3 monde;

void vertex() {
	vec3 origine = MODEL_MATRIX[3].xyz;
	hasard = fract(sin(dot(origine, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * (1.1 + vv_vent * 1.6);
	float balance = sin(t + monde.x * 0.7 + monde.z * 0.5) + 0.45 * sin(t * 2.7 + monde.y * 2.1 + hasard * 6.28);
	float frisson = sin(t * 7.0 + (VERTEX.x + VERTEX.z) * 9.0 + hasard * 20.0);
	vec3 pousse = vec3(1.0, 0.25, 0.4) * (balance * 0.045 + frisson * 0.012 * (1.0 + vv_vent)) * (0.35 + 1.4 * vv_vent) * souplesse * COLOR.r;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(pousse, 0.0)).xyz;
}

void fragment() {
	vec4 c = texture(couleur_tex, UV);
	if (palme > 0.5) {
		c = vec4(mix(vec3(0.050, 0.105, 0.022), vec3(0.115, 0.17, 0.045), abs(UV.x - 0.5) * 2.0), 1.0);
		c.rgb = mix(c.rgb, vec3(0.22, 0.16, 0.06), smoothstep(0.80, 1.0, UV.y) * 0.7);
	} else {
		NORMAL_MAP = texture(normale_tex, UV).xyz;
		NORMAL_MAP_DEPTH = 0.7;
	}
	c.rgb *= teinte * 0.72 * mix(vec3(0.80, 0.84, 0.80), vec3(1.16, 1.08, 0.86), hasard);
	ALBEDO = c.rgb * mix(1.0, 0.8, vv_humidite);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ROUGHNESS = mix(0.55, 0.40, vv_humidite);
	SPECULAR = 0.35;
	BACKLIGHT = c.rgb * vec3(0.55, 0.60, 0.22);
	AO = COLOR.g;
	AO_LIGHT_AFFECT = 0.5;
}
