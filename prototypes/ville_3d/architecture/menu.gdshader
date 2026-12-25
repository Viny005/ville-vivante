shader_type spatial;
// Petites pièces réunies en une seule surface : garde-corps, climatiseurs, linge,
// articles, portes. COLOR porte la couleur (racine carrée du linéaire),
// UV la rugosité et la part métallique.
global uniform float vv_humidite;
varying vec3 monde;
void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 c = COLOR.rgb * COLOR.rgb;
	ALBEDO = c * mix(1.0, 0.8, vv_humidite);
	ROUGHNESS = mix(UV.x, UV.x * 0.5, vv_humidite);
	METALLIC = UV.y;
}
