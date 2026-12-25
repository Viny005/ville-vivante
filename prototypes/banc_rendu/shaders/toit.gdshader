shader_type spatial;
// Toits : tôle ondulée rouillée pour les petites emprises, dalle béton sinon.
uniform sampler2D bruit_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
global uniform float vv_humidite;
varying vec3 monde;
void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	float tole = COLOR.b;
	float a = COLOR.r * 6.2831;
	vec2 p = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * monde.xz;
	float g = texture(bruit_tex, monde.xz * 0.05 + COLOR.r).r;
	float f = texture(bruit_tex, p * vec2(0.6, 0.07)).r;
	float rouille = smoothstep(0.42 + 0.25 * COLOR.r, 0.62 + 0.25 * COLOR.r, g * 0.5 + f * 0.5);
	vec3 t = mix(vec3(.42, .43, .43), vec3(.26, .11, .05), rouille);
	// Dalle béton : taches d'humidité étalées, jamais de contour net.
	float taches = texture(bruit_tex, monde.xz * 0.013 + COLOR.r).r * 0.6 + g * 0.4;
	vec3 b = mix(vec3(.25, .24, .215), vec3(.09, .088, .08), smoothstep(.25, .8, taches)) * mix(0.85, 1.12, COLOR.r);
	ALBEDO = mix(b, t, tole) * mix(1.0, 0.6, vv_humidite);
	METALLIC = tole * (1.0 - rouille) * 0.7;
	ROUGHNESS = mix(mix(0.92, mix(0.45, 0.85, rouille), tole), 0.25, vv_humidite * 0.7);
	NORMAL_MAP = vec3(0.5 + 0.3 * sin(p.x * 60.0) * tole * smoothstep(60.0, 20.0, length(VERTEX)), 0.5, 1.0);
}
