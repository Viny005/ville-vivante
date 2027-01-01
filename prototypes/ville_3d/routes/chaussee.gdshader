shader_type spatial;
// Goudron d'Akwa : gris-brun poussiéreux, sable au bord, fissures ensablées,
// reprises, nids-de-poule, peinture mangée. Repères : docs/REFERENCES_ROUTES_CAMEROUN.md
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://routes/commun.gdshaderinc"

uniform sampler2D etat_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D couleur_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normale_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D taches_tex : filter_linear_mipmap, repeat_enable;
uniform bool detail = true; // faux en qualité basse
const vec3 SABLE = vec3(0.335, 0.262, 0.172);

varying vec3 monde;
varying vec4 secteur;

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 p = poids_secteurs(monde.z);
	secteur = etat[0] * p.x + etat[1] * p.y + etat[2] * p.z;
}

float trou_en(vec2 uv, float seuil) {
	return smoothstep(0.0, 0.24, texture(etat_tex, uv).r - seuil);
}

void fragment() {
	float loin = length(VERTEX);
	float u = UV2.x;                 // mètres depuis l'axe de la voie
	float cote = abs(u);
	vec4 e = texture(etat_tex, UV);
	vec4 large = texture(taches_tex, monde.xz * 0.043);
	vec4 moyen = texture(taches_tex, monde.xz * 0.21 + 0.37);
	vec3 brut = texture(couleur_tex, monde.xz * 0.5).rgb / vec3(0.025, 0.023, 0.019);
	if (detail) {
		// Relecture tournée, plus grande : la répétition ne se voit plus.
		vec2 uv2 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * monde.xz * 0.21 + 0.29;
		brut = mix(brut, texture(couleur_tex, uv2).rgb / vec3(0.025, 0.023, 0.019), 0.6 * smoothstep(0.35, 0.65, large.g));
	}
	float usure = secteur.x;

	// Les roues polissent et nettoient deux bandes par voie ; l'huile goutte entre elles.
	float roues = exp(-pow((cote - 1.45) / 0.38, 2.0)) + exp(-pow((cote - 2.95) / 0.38, 2.0));
	float huile = exp(-pow((cote - 2.2) / 0.30, 2.0)) * smoothstep(0.35, 0.75, moyen.r);
	vec3 couleur = vec3(0.094, 0.088, 0.079) * mix(vec3(1.0), brut, 0.32) * mix(0.84, 1.14, large.g);
	couleur *= mix(0.92, 1.16, usure) * (1.0 - 0.10 * roues) * (1.0 - 0.22 * huile);
	float rugosite = 0.90 - 0.10 * roues;

	// Reprises : noires quand elles sont récentes, délavées ensuite.
	float reprise = (e.g - 0.5) * clamp(usure * 1.7, 0.0, 1.0);
	couleur *= 1.0 + reprise * (reprise < 0.0 ? 1.5 : 0.8);

	// Poussière sableuse, amassée contre la bordure.
	float amas = smoothstep(3.55, 4.55, cote + (moyen.g - 0.5) * 1.5 + (large.r - 0.5) * 0.9) * COLOR.r;
	float sable = clamp(e.b * secteur.z * 1.25 + amas * (0.25 + 0.75 * secteur.z) - 0.25 * roues * e.b, 0.0, 0.92);
	couleur = mix(couleur, SABLE * mix(0.82, 1.12, moyen.r), sable * mix(0.75, 1.0, amas));

	// Fissures : creuses et noires, ou remplies de sable.
	float fissure = smoothstep(0.72 - 0.75 * usure, 0.95 - 0.75 * usure, e.a);
	couleur = mix(couleur, mix(vec3(0.030, 0.028, 0.025), SABLE * 0.95, smoothstep(0.42, 0.72, moyen.b * 0.6 + secteur.z * 0.4)), fissure * mix(0.55, 0.85, moyen.g));

	// Nids-de-poule : couche de base à nu, ou pouzzolane versée pour les combler.
	float seuil_trou = 1.0 - pow(max(secteur.y, 0.0), 0.6);
	float trou = secteur.y > 0.001 ? smoothstep(0.0, 0.24, e.r - seuil_trou) : 0.0;
	vec2 pente_trou = vec2(0.0);
	if (trou > 0.0 && detail && loin < 40.0) {
		vec2 pas = vec2(0.03 / 10.24, 0.03 / 178.0);
		pente_trou = vec2(trou_en(UV + vec2(pas.x, 0.0), seuil_trou), trou_en(UV + vec2(0.0, pas.y), seuil_trou)) - trou;
	}
	float pouzzolane = smoothstep(0.52, 0.60, large.a);
	vec3 fond = mix(vec3(0.150, 0.118, 0.082), vec3(0.060, 0.036, 0.030), pouzzolane) * mix(vec3(1.0), brut, 0.8);
	couleur = mix(couleur, fond, smoothstep(0.15, 0.7, trou));
	couleur *= 1.0 - 0.45 * smoothstep(0.0, 0.25, trou) * smoothstep(0.75, 0.25, trou); // lèvre dans l'ombre
	rugosite = mix(rugosite, 0.96, max(trou, sable));

	// Peinture routière restante. COLOR.g vaut 1 sur la rue principale.
	float dessin = step(cote, 0.065) * step(abs(mod(UV2.y + 83.5, 7.0) - 3.5), 1.6);
	float traverse = min(abs(UV2.y + 47.0), abs(UV2.y - 64.0));
	dessin = max(dessin * step(2.6, traverse), step(traverse, 1.35) * step(abs(mod(u + 0.465, 0.93) - 0.465), 0.27) * step(cote, 4.2));
	float reste = moyen.b * 0.6 + large.a * 0.4 - 0.10 * roues - 0.12 * (1.0 - brut.g * 0.7);
	float peinture = dessin * COLOR.g * smoothstep(0.80 - secteur.w * 0.8, 0.98 - secteur.w * 0.8, reste) * (1.0 - trou) * (1.0 - 0.8 * fissure);
	couleur = mix(couleur, vec3(0.44, 0.42, 0.37) * mix(0.75, 1.0, moyen.g), peinture * (1.0 - 0.6 * sable) * 0.88);

	// Eau : d'abord les trous, puis le fil d'eau contre la bordure, puis les creux.
	float mouille = clamp(vv_humidite * (0.75 + 0.5 * moyen.g), 0.0, 1.0);
	float flaque = 0.0;
	if (vv_flaques > 0.001) {
		float profondeur = 0.60 * large.g + 0.40 * large.r + 0.55 * trou + 0.17 * smoothstep(3.1, 4.4, cote) * COLOR.r;
		float seuil = mix(1.02, 0.535, vv_flaques);
		flaque = smoothstep(seuil, seuil + 0.055, profondeur);
	}
	couleur *= mix(1.0, 0.48, max(mouille, flaque));
	couleur = mix(couleur, vec3(0.052, 0.036, 0.022), flaque * (0.35 + 0.5 * max(sable, trou)));
	rugosite = mix(rugosite, rugosite * 0.30, mouille * (1.0 - 0.4 * sable));
	rugosite = mix(rugosite, 0.03, flaque);

	vec2 pente = vec2(0.0);
	if (loin < 60.0) {
		pente = (texture(normale_tex, monde.xz * 0.5).xy * 2.0 - 1.0) * vec2(1.0, -1.0);
		pente *= (0.65 + 0.7 * trou - 0.45 * sable) * smoothstep(60.0, 8.0, loin) * (1.0 - 0.6 * mouille);
	}
	pente += pente_trou * 2.2;
	if (flaque > 0.01) {
		vec2 rides = vv_pluie > 0.01 && loin < 28.0 ? ondes(monde.xz * 5.0, TIME * 1.7) * 0.10 * vv_pluie * smoothstep(28.0, 8.0, loin) : vec2(0.0);
		pente = mix(pente, rides, flaque);
	}
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz + vec3(pente.x, 0.0, pente.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = couleur;
	ROUGHNESS = rugosite;
	SPECULAR = mix(0.42, 0.35, flaque);
	AO = 1.0 - 0.45 * trou * (1.0 - flaque);
	AO_LIGHT_AFFECT = 0.4;
}
