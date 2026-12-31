shader_type sky;
render_mode use_half_res_pass;
// Ciel tropical humide : dégradé, voile de chaleur, nuages éclairés par LIGHT0.
uniform sampler2D bruit_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float couverture : hint_range(0.0, 1.0) = 0.45;
uniform float nuit : hint_range(0.0, 1.0) = 0.0;
uniform float dore : hint_range(0.0, 1.0) = 0.0;
uniform vec2 vent = vec2(0.004, 0.002);

float densite(vec2 p) {
	float d = texture(bruit_tex, p * 0.11).r * 0.52;
	d += texture(bruit_tex, p * 0.29 + 0.3).r * 0.28;
	d += texture(bruit_tex, p * 0.83 + 0.7).r * 0.14;
	d += texture(bruit_tex, p * 2.1).r * 0.06;
	return d;
}

vec4 nuages(vec3 dir, vec3 soleil) {
	if (dir.y < 0.015) { return vec4(0.0); }
	vec2 p = dir.xz / (dir.y + 0.12) + TIME * vent;
	float d = densite(p);
	float seuil = mix(0.66, 0.24, couverture);
	float masque = smoothstep(seuil, seuil + 0.16, d);
	masque = max(masque, smoothstep(0.85, 1.0, couverture));
	// Auto-ombrage : densité un peu plus loin vers le soleil.
	float vers = densite(p + normalize(soleil.xz + 0.001) * 0.16);
	float lumiere = clamp(0.62 + (d - vers) * 3.2, 0.12, 1.0);
	float epais = smoothstep(seuil, seuil + 0.38, d);
	vec3 clair = mix(vec3(1.0, .98, .94), vec3(1.0, .60, .33), dore);
	vec3 sombre = mix(vec3(.44, .48, .54), vec3(.32, .25, .30), dore);
	vec3 c = mix(sombre, clair, lumiere * (1.0 - epais * 0.55));
	// Ciel bouché : diffus et clair, c'est lui qui éclaire la rue sous la pluie.
	c = mix(c, vec3(.98, 1.03, 1.08) * mix(0.72, 1.15, lumiere), smoothstep(.65, 1.0, couverture) * 0.85);
	return vec4(c, masque * smoothstep(0.015, 0.16, dir.y));
}

void sky() {
	vec3 dir = EYEDIR;
	vec3 soleil = LIGHT0_ENABLED ? LIGHT0_DIRECTION : vec3(0.0, 1.0, 0.0);
	float h = max(dir.y, 0.0);
	float mu = max(dot(dir, soleil), 0.0);
	vec3 zenith = mix(vec3(.11, .25, .52), vec3(.16, .20, .36), dore);
	vec3 horizon = mix(vec3(.66, .72, .76), vec3(.95, .52, .27), dore * (0.45 + 0.55 * mu));
	vec3 c = mix(horizon, zenith, 1.0 - exp(-h * 3.4));
	c += vec3(1.0, .82, .58) * (pow(mu, 10.0) * 0.18 + pow(mu, 220.0) * 0.8) * (1.0 - couverture * 0.7);
	c = mix(c, vec3(.95, 1.0, 1.04), smoothstep(.7, 1.0, couverture) * 0.85);
	if (AT_CUBEMAP_PASS) {
		vec4 k = nuages(dir, soleil);
		c = mix(c, k.rgb, k.a);
	} else if (AT_HALF_RES_PASS) {
		vec4 k = nuages(dir, soleil);
		COLOR = k.rgb;
		ALPHA = k.a;
	} else {
		if (LIGHT0_ENABLED && dot(dir, soleil) > 0.99996) { c += LIGHT0_COLOR * 60.0 * (1.0 - couverture); }
		c = mix(c, HALF_RES_COLOR.rgb, HALF_RES_COLOR.a);
	}
	// Halo urbain orangé près de l'horizon la nuit.
	vec3 noir = mix(vec3(.030, .022, .018), vec3(.004, .006, .012), smoothstep(0.0, 0.5, h));
	c = mix(c, noir + c * 0.012, nuit);
	c = mix(c, vec3(.16, .14, .12) * (1.0 - nuit * 0.95), smoothstep(0.0, -0.08, dir.y));
	if (!AT_HALF_RES_PASS) { COLOR = c; }
}
