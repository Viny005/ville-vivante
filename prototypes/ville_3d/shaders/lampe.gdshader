shader_type spatial;
// Diffuseur de lampadaire : s'allume la nuit, sauf coupure dans son secteur.
global uniform float vv_nuit;
global uniform vec3 vv_courant;
varying flat float courant;

void vertex() {
	float z = MODEL_MATRIX[3].z;
	courant = z < -28.0 ? vv_courant.x : (z > 27.0 ? vv_courant.z : vv_courant.y);
}

void fragment() {
	ALBEDO = vec3(0.70, 0.67, 0.58);
	ROUGHNESS = 0.35;
	EMISSION = vec3(1.0, 0.74, 0.42) * 14.0 * vv_nuit * courant;
}
