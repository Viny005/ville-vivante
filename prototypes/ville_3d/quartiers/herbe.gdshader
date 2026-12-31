shader_type spatial;
render_mode cull_disabled, diffuse_burley;
global uniform float vv_vent;
varying float nuance;
void vertex() {
	vec3 pied = MODEL_MATRIX[3].xyz;
	nuance = fract(sin(dot(pied.xz, vec2(12.9, 78.2))) * 43758.5);
	VERTEX.xz += UV.y * UV.y * 0.05 * (0.3 + vv_vent) * vec2(sin(TIME * 1.7 + pied.x), cos(TIME * 1.3 + pied.z));
}
void fragment() {
	vec3 vert = mix(vec3(0.060, 0.105, 0.022), vec3(0.150, 0.140, 0.045), nuance * nuance);
	ALBEDO = vert * mix(0.55, 1.35, UV.y);
	ROUGHNESS = 0.8;
	BACKLIGHT = vert * 0.7;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
