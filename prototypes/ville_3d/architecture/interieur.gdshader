shader_type spatial;
// Intérieur des boutiques : murs peints à soubassement, sol carrelé, étagères
// garnies au fond et tube au plafond. Tout est calculé, sans texture.
uniform float allumage : hint_range(0.0, 1.0) = 0.0;
uniform float boutique : hint_range(0.0, 1.0) = 1.0;
uniform float detail : hint_range(0.0, 1.0) = 1.0;
varying vec3 place;
varying vec3 vers;
varying vec2 coin;
varying flat vec3 tirage;

vec3 hacher(vec2 p) {
	float n = dot(p, vec2(127.1, 311.7));
	return fract(sin(vec3(n, n + 17.3, n + 41.7)) * vec3(43758.5453, 22578.1459, 19642.3490));
}

void vertex() {
	place = VERTEX;
	vers = NORMAL;
	int rang = VERTEX_ID % 4;
	coin = vec2(rang == 1 || rang == 2 ? 1.0 : 0.0, rang == 1 || rang == 3 ? 1.0 : 0.0);
	tirage = hacher(vec2(float(VERTEX_ID / 16), floor(MODEL_MATRIX[3].z)));
}

void fragment() {
	vec3 peinture = tirage.x < 0.3 ? vec3(0.52, 0.47, 0.36) : tirage.x < 0.55 ? vec3(0.30, 0.45, 0.47)
		: tirage.x < 0.8 ? vec3(0.36, 0.48, 0.35) : vec3(0.52, 0.36, 0.29);
	vec3 c = peinture;
	float ombre = 1.0;
	float net = smoothstep(45.0, 12.0, length(VERTEX));
	ROUGHNESS = 0.8;
	if (detail > 0.5) {
		if (vers.y > 0.5) {
			vec2 dalle = fract(place.xz / 0.4);
			float joint = max(step(dalle.x, 0.03), step(dalle.y, 0.03)) * net;
			c = mix(vec3(0.34, 0.30, 0.25), vec3(0.12), joint);
			ROUGHNESS = 0.35;
		} else if (vers.y < -0.5) {
			c = vec3(0.46, 0.45, 0.41);
		} else {
			c = mix(peinture * vec3(0.42, 0.40, 0.42), peinture, smoothstep(1.08, 1.10, place.y));
			ombre = smoothstep(-0.1, 0.35, place.y) * mix(0.75, 1.0, smoothstep(0.0, 0.10, min(coin.x, 1.0 - coin.x)));
			if (boutique > 0.5 && vers.z > 0.5 && tirage.y < 0.8 && place.y > 0.55 && place.y < 2.35 && abs(coin.x - 0.5) < 0.44) {
				// Étagères : planches tous les 36 cm, articles de largeur variable.
				float h = (place.y - 0.55) / 0.36;
				float etage = floor(h);
				float y = fract(h);
				float pas = mix(0.09, 0.20, hacher(vec2(etage, tirage.z * 50.0)).x);
				float x = place.x / pas;
				vec3 h3 = hacher(vec2(floor(x), etage + tirage.y * 31.0));
				float haut = 0.42 + 0.40 * h3.x;
				float dedans = step(0.10, y) * step(y, haut) * step(0.06, fract(x)) * step(fract(x), 0.94) * step(0.12, h3.y);
				vec3 article = mix(vec3(0.45, 0.36, 0.25), 0.10 + 0.55 * hacher(vec2(h3.z * 40.0, 3.0)), 0.6);
				float etiquette = step(0.30, y / haut) * step(y / haut, 0.62);
				article = mix(article, vec3(0.55, 0.52, 0.45), etiquette * 0.55);
				vec3 rayon = mix(vec3(0.035, 0.030, 0.025), article * (0.65 + 0.35 * sin(fract(x) * PI)), dedans);
				rayon = mix(rayon, vec3(0.30, 0.21, 0.13), step(y, 0.08));
				c = mix(vec3(0.15, 0.13, 0.11), rayon, mix(0.55, 1.0, net));
				ombre *= mix(1.0, 0.55, smoothstep(haut, 1.0, y));
			}
		}
	}
	// Tube fluorescent au milieu du plafond.
	float distance_tube = length(vec2(place.y - 2.7, (place.z + 1.2) * 0.8));
	float recu = 1.0 / (0.55 + distance_tube * distance_tube * 0.55);
	ALBEDO = c;
	AO = ombre;
	AO_LIGHT_AFFECT = 0.4;
	SPECULAR = 0.3;
	EMISSION = c * vec3(1.0, 0.90, 0.74) * recu * ombre * allumage * 1.5;
}
