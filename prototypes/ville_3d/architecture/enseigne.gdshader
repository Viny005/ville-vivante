shader_type spatial;
// Panneau d'enseigne : tôle peinte, cadre, bandeau, couleur passée et poussière.
uniform vec3 teinte : source_color = vec3(0.5);
uniform sampler2D salissure : repeat_enable, filter_linear_mipmap;
uniform float detail : hint_range(0.0, 1.0) = 1.0;
global uniform float vv_salissure;
global uniform float vv_humidite;
varying vec3 place;
varying vec3 vers;
varying vec2 coin;
void vertex() {
	place = VERTEX;
	vers = NORMAL;
	int rang = VERTEX_ID % 4;
	coin = vec2(rang == 1 || rang == 2 ? 1.0 : 0.0, rang == 1 || rang == 3 ? 1.0 : 0.0);
}
void fragment() {
	vec3 c = teinte;
	float rugosite = 0.5;
	if (detail > 0.5) {
		vec3 t = texture(salissure, place.xy * vec2(0.23, 0.31)).rgb;
		float coulure = texture(salissure, vec2(place.x * 0.9, place.y * 0.07)).r;
		c = mix(c, vec3(dot(c, vec3(0.3, 0.6, 0.1))) * 1.25 + 0.03, 0.22 + 0.22 * t.g);
		if (vers.z > 0.5) {
			vec2 bord = min(coin, 1.0 - coin) * vec2(3.0, 0.66);
			c = mix(c, c * 0.45, step(0.10, coin.y) * step(coin.y, 0.17));
			c = mix(vec3(0.30, 0.29, 0.27), c, smoothstep(0.022, 0.030, min(bord.x, bord.y)));
		}
		c = mix(c, vec3(0.10, 0.075, 0.05), smoothstep(0.45, 0.9, coulure) * 0.6 * vv_salissure * smoothstep(0.0, 0.8, coin.y));
		rugosite = mix(0.42, 0.75, t.g);
	}
	ALBEDO = c;
	ROUGHNESS = mix(rugosite, 0.2, vv_humidite);
}
