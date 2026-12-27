shader_type spatial;
// Matière unique du marché. Couleur des sommets : racine carrée de teinte x
// lumière ambiante, alpha = rugosité (tools/marche/etals.py).
render_mode cull_disabled;
uniform sampler2D couleur : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D normale : hint_normal, repeat_disable, filter_linear_mipmap_anisotropic;
global uniform float vv_humidite;
void fragment() {
	vec3 teinte = COLOR.rgb * COLOR.rgb;
	ALBEDO = texture(couleur, UV).rgb * teinte * mix(1.0, 0.82, vv_humidite * COLOR.a);
	NORMAL_MAP = texture(normale, UV).rgb;
	NORMAL_MAP_DEPTH = 0.7;
	ROUGHNESS = mix(COLOR.a, COLOR.a * 0.45, vv_humidite);
	SPECULAR = 0.45;
}
