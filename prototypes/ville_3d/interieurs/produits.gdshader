shader_type spatial;
// Emballages fictifs : aplats, bandeau, pastille et lignes d'écriture illisibles.
// Aucune marque : le dessin est tiré au sort. COLOR : couleur du produit.
// INSTANCE_CUSTOM : rgb seconde couleur, a motif et variante.
// UV2.x : 0 étiquette, 1 métal ou bouchon, 2 plastique ou liquide, 3 contenu en vrac.
render_mode specular_schlick_ggx;
varying flat vec4 second;
varying flat vec3 premiere;

float hacher(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	second = INSTANCE_CUSTOM;
	premiere = COLOR.rgb;
}

float bande(float v, float a, float b, float flou) {
	return smoothstep(a - flou, a + flou, v) * (1.0 - smoothstep(b - flou, b + flou, v));
}

void fragment() {
	vec3 c = premiere;
	vec3 clair = vec3(0.80, 0.76, 0.66);
	float zone = UV2.x;
	float variante = fract(second.a * 7.0);
	ROUGHNESS = 0.42;
	SPECULAR = 0.45;
	if (zone < 0.5) {
		vec2 p = vec2(fract(UV.x), UV.y);
		float flou = clamp(fwidth(UV.y) * 0.7, 0.002, 0.2);
		float net = 1.0 - smoothstep(0.03, 0.12, fwidth(UV.y));
		int motif = int(second.a * 7.0);
		if (motif == 0) {
			c = mix(c, second.rgb, bande(p.y, 0.30, 0.72, flou));
		} else if (motif == 1) {
			c = mix(c, second.rgb, smoothstep(-flou, flou, p.y - 0.35 - p.x * 0.35));
		} else if (motif == 2) {
			c = mix(c, second.rgb, 1.0 - smoothstep(0.30 - flou, 0.30 + flou, length((p - vec2(0.5, 0.45)) * vec2(1.0, 1.1))));
		} else if (motif == 3) {
			c = mix(c, second.rgb, 1.0 - smoothstep(0.24 - flou, 0.24 + flou, p.y));
			c = mix(c, clair, bande(p.y, 0.26, 0.29, flou));
		} else if (motif == 4) {
			c = mix(c, clair, bande(p.x, 0.12, 0.88, flou) * bande(p.y, 0.22, 0.80, flou));
			c = mix(c, second.rgb, bande(p.x, 0.12, 0.88, flou) * bande(p.y, 0.62, 0.80, flou));
		}
		// Un « nom » et deux lignes : des blocs, jamais des lettres.
		float x = p.x * (9.0 + 4.0 * variante);
		float gros = step(0.22, hacher(vec2(floor(x), variante * 91.0))) * step(0.12, fract(x)) * bande(p.x, 0.18, 0.82, 0.004);
		vec3 encre = dot(c, vec3(0.33)) > 0.33 ? c * 0.18 : clair;
		c = mix(c, encre, gros * bande(p.y, 0.40, 0.52, flou) * net);
		float fin = step(0.3, hacher(vec2(floor(p.x * 34.0), floor(p.y * 26.0) + variante * 17.0))) * bande(p.x, 0.25, 0.75, 0.004);
		c = mix(c, encre, fin * bande(fract(p.y * 13.0), 0.25, 0.6, 0.1) * bande(p.y, 0.56, 0.70, flou) * 0.7 * net);
	} else if (zone < 1.5) {
		c = mix(vec3(0.46, 0.46, 0.44), second.rgb, step(0.5, variante) * 0.8);
		METALLIC = 0.55 * (1.0 - step(0.5, variante));
		ROUGHNESS = 0.38;
	} else if (zone < 2.5) {
		ROUGHNESS = 0.14;
		SPECULAR = 0.6;
		c *= 0.82 + 0.18 * UV.y;
	} else {
		// Riz, haricots, farine : un grain serré, visible de près seulement.
		float net = 1.0 - smoothstep(0.004, 0.02, fwidth(UV.x));
		c = second.rgb * mix(0.92, 0.70 + 0.45 * hacher(floor(UV * vec2(150.0, 60.0))), net);
		ROUGHNESS = 0.9;
	}
	// Poussière de rue sur le dessus des emballages.
	vec3 haut = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	ALBEDO = mix(c, vec3(0.34, 0.27, 0.20), smoothstep(0.5, 1.0, haut.y) * 0.22 * step(zone, 2.5));
}
