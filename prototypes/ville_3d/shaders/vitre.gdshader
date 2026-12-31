shader_type spatial;
// Vitre opaque avec une pièce simulée derrière : pas de transparence à trier,
// et les reflets d'écran restent actifs. Chaque vitre a sa pièce et son heure.
render_mode specular_schlick_ggx;

uniform sampler2D taches_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 teinte : source_color = vec3(0.33, 0.42, 0.45);
global uniform float vv_nuit;
global uniform float vv_vitres;     // part des pièces éclairées la nuit
global uniform float vv_salissure;
global uniform vec3 vv_courant;     // bureaux, commerces, habitat : 1 = électricité

varying vec3 monde;
varying flat vec3 axe_n;
varying flat vec3 axe_t;
varying flat vec3 centre;
varying flat vec2 demi;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	centre = MODEL_MATRIX[3].xyz;
	axe_n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	axe_t = abs(axe_n.y) > 0.7 ? vec3(1.0, 0.0, 0.0) : cross(vec3(0.0, 1.0, 0.0), axe_n);
	float large = abs(axe_t.x) > 0.5 ? length(MODEL_MATRIX[0].xyz) : length(MODEL_MATRIX[2].xyz);
	demi = vec2(large, length(MODEL_MATRIX[1].xyz)) * 0.5;
}

void fragment() {
	vec3 d = monde - centre;
	vec2 p = vec2(dot(d, axe_t), d.y);
	vec3 vue = normalize(monde - CAMERA_POSITION_WORLD);
	vec3 r = vec3(dot(vue, axe_t), vue.y, max(-dot(vue, axe_n), 0.02));
	float boutique = 1.0 - step(3.0, centre.y);
	vec3 graine = floor(centre * 7.0);
	float tirage = hash(graine);

	// Rayon contre les six faces de la pièce.
	vec2 piece = demi + vec2(0.35, 0.30);
	float fond = mix(3.2, 4.5, boutique);
	vec2 t2 = (sign(r.xy) * piece - p) / (r.xy + sign(r.xy) * 0.0001);
	float tz = fond / r.z;
	float t = min(min(t2.x, t2.y), tz);
	vec3 q = vec3(p, 0.0) + r * t;
	vec3 mur = mix(vec3(0.42, 0.38, 0.31), vec3(0.30, 0.38, 0.38), hash(graine + 3.0));
	vec3 c = mur;
	if (t == t2.y) {
		c = r.y > 0.0 ? vec3(0.55) : vec3(0.20, 0.16, 0.13);
	}
	// Rayonnages au fond des boutiques, meubles bas à l'étage.
	if (t == tz) {
		vec2 g = q.xy * vec2(4.5, 3.2);
		float article = hash(vec3(floor(g * vec2(1.0 + floor(3.0 * hash(vec3(floor(g.y)))), 1.0)), tirage));
		vec3 marchandise = 0.03 + 0.20 * vec3(hash(vec3(article, 1.0, 2.0)), hash(vec3(article, 3.0, 4.0)), hash(vec3(article, 5.0, 6.0)));
		marchandise *= step(0.16, fract(g.y)) * 0.8 + 0.2;
		c = mix(mix(c, vec3(0.10, 0.075, 0.055), step(q.y, -demi.y * 0.35) * step(0.4, hash(graine + floor(q.x * 1.2)))), marchandise, boutique);
	}
	c *= mix(1.0, 0.35, clamp(q.z / fond, 0.0, 1.0) * (1.0 - vv_nuit));
	// Rideaux.
	float rideau = (1.0 - boutique) * step(0.55, tirage) * smoothstep(-0.02, 0.02, abs(p.x) / demi.x - mix(0.15, 0.8, hash(graine + 9.0)));
	float plis = 0.75 + 0.25 * sin(p.x * 46.0 + sin(p.x * 13.0) * 2.0);
	c = mix(c, vec3(0.50, 0.46, 0.38) * plis, rideau * 0.92);

	float secteur = centre.z < -28.0 ? vv_courant.x : (centre.z > 27.0 ? vv_courant.z : vv_courant.y);
	float allume = step(1.0 - vv_vitres * mix(1.0, 1.7, boutique), hash(graine + 5.0)) * secteur * vv_nuit;
	vec3 lampe = mix(vec3(1.0, 0.72, 0.42), vec3(0.80, 0.93, 1.0), step(0.5, hash(graine + 7.0)));
	float jour = (1.0 - vv_nuit) * 0.12;
	float poussiere = texture(taches_tex, monde.zy * 0.35).g * vv_salissure;
	EMISSION = c * (vec3(jour) * mix(vec3(1.0), teinte * 2.0, 0.6) + lampe * allume * mix(0.55, 0.22, clamp(q.z / fond, 0.0, 1.0)));
	ALBEDO = mix(teinte * 0.05, vec3(0.20, 0.17, 0.13), poussiere * 0.16);
	ROUGHNESS = 0.04 + poussiere * 0.16;
	SPECULAR = 0.65;
	METALLIC = 0.0;
	// Verre jamais parfaitement plan : le reflet ondule un peu.
	vec2 onde = texture(taches_tex, monde.zy * 0.13 + centre.xz).rg - 0.5;
	vec3 n = normalize(axe_n + axe_t * onde.x * 0.02 + vec3(0.0, onde.y * 0.02, 0.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
