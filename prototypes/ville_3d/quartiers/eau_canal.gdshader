shader_type spatial;
// Eau lente et trouble du canal, chargée de latérite.
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D vagues_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D taches_tex : filter_linear_mipmap, repeat_enable;
varying vec3 monde;
void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = monde.xz;
	vec3 a = texture(vagues_tex, p * 0.35 + TIME * vec2(0.012, 0.02)).xyz * 2.0 - 1.0;
	vec3 b = texture(vagues_tex, p.yx * 0.22 - TIME * vec2(0.015, 0.008)).xyz * 2.0 - 1.0;
	vec4 t = texture(taches_tex, p * 0.09 + TIME * vec2(0.0015, 0.003));
	float ecume = smoothstep(0.50, 0.66, t.g * 0.6 + texture(taches_tex, p * 0.6 + TIME * 0.004).r * 0.4);
	ALBEDO = mix(vec3(0.042, 0.036, 0.020), vec3(0.13, 0.12, 0.075), ecume * 0.7);
	ROUGHNESS = mix(0.10, 0.75, ecume);
	SPECULAR = 0.35;
	NORMAL_MAP = vec3((a.xy + b.xy) * 0.16 + 0.5, 1.0);
}
