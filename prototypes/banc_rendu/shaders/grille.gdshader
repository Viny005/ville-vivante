shader_type spatial;
// Garde-corps en fer : barreaux découpés dans un simple rectangle. UV en mètres.
render_mode cull_disabled;
uniform float ecart = 0.14;
void fragment() {
	float barre = abs(fract(UV.x / ecart) - 0.5) * ecart;
	// Au loin, une trame plus large remplace les barreaux trop fins pour un pixel.
	float demi = max(0.009, fwidth(UV.x) * 0.35);
	if (barre > demi && UV.y > 0.03) { discard; }
	ALBEDO = vec3(0.035, 0.034, 0.03);
	ROUGHNESS = 0.55;
	METALLIC = 0.3;
}
