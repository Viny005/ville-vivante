shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Trait de pluie : ruban vertical orienté vers la caméra.
uniform float opacite = 0.22;
varying float proche;
void vertex() {
	vec3 centre = MODEL_MATRIX[3].xyz;
	vec3 axe = normalize(MODEL_MATRIX[1].xyz);
	vec3 cote = normalize(cross(axe, CAMERA_POSITION_WORLD - centre));
	// Une goutte collée à l'objectif deviendrait une barre blanche.
	proche = smoothstep(1.2, 3.5, distance(CAMERA_POSITION_WORLD, centre));
	vec3 p = centre + cote * VERTEX.x + axe * VERTEX.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() {
	ALBEDO = vec3(.62, .66, .70);
	ALPHA = opacite * proche * smoothstep(0.0, 0.5, UV.x) * smoothstep(1.0, 0.5, UV.x) * smoothstep(0.0, 0.3, UV.y) * smoothstep(1.0, 0.7, UV.y);
}
