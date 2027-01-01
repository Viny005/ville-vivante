shader_type spatial;
// Trottoir en ciment, bordures ébréchées et caniveau couvert de dalles à fentes.
// Une dalle manquante montre le fond du caniveau : l'intérieur est calculé par le
// shader, sans creuser le sol ni toucher aux collisions.
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://routes/commun.gdshaderinc"

uniform sampler2D couleur_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normale_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D taches_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D dalles_tex : filter_nearest, repeat_disable; // 1 = dalle manquante, 1 ligne par côté
uniform bool detail = true;
const vec3 SABLE = vec3(0.335, 0.262, 0.172);
const float CANIVEAU = 5.32;  // bord côté rue, en mètres depuis l'axe
const float LARGEUR = 0.62;
const float DALLE = 0.5;
const float FOND = 0.42;
const float RANGS = 348.0;

varying vec3 monde;
varying vec4 secteur;

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 p = poids_secteurs(monde.z);
	secteur = etat[0] * p.x + etat[1] * p.y + etat[2] * p.z;
}

// Le choix des dalles manquantes est fait par chaussee.gd : rien n'est recalculé ici.
bool ouverte(float rang, float gauche) {
	return texelFetch(dalles_tex, ivec2(int(clamp(rang, 0.0, RANGS - 1.0)), int(gauche)), 0).r > 0.5;
}

void fragment() {
	float loin = length(VERTEX);
	vec4 large = texture(taches_tex, monde.xz * 0.043);
	vec4 moyen = texture(taches_tex, monde.xz * 0.21 + 0.37);
	vec3 brut = texture(couleur_tex, monde.xz * 0.42 + monde.y * 0.42).rgb / vec3(0.129, 0.121, 0.105);
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float haut = step(0.7, n.y);
	float a = abs(monde.x);
	float gauche = step(monde.x, 0.0);
	vec3 couleur = vec3(0.195, 0.180, 0.152) * mix(vec3(1.0), brut, 0.60);
	float rugosite = 0.92, noir = 0.0, eau = 0.0, ombre = 1.0;
	bool vide = false;

	if (COLOR.g > 0.5) {
		// Grille ou tampon en fonte posé sur la chaussée.
		vec2 g = UV2;
		bool rond = COLOR.b > 0.5;
		if (rond && length(g) > 1.0) { discard; }
		float jour = rond ? max(step(0.84, length(g)) * step(length(g), 0.9), 0.55 * step(length(g), 0.8) * step(0.5, abs(fract(g.x * 4.0) - 0.5) + abs(fract(g.y * 4.0) - 0.5))) : step(0.42, abs(fract(g.y * 5.0) - 0.5) + 0.18) * step(abs(g.x), 0.86);
		couleur = mix(vec3(0.075, 0.066, 0.056) * mix(0.8, 1.2, moyen.g), vec3(0.006), jour);
		rugosite = 0.6;
	} else if (haut > 0.5 && COLOR.r > 0.5) {
		// Coulées de ciment d'âges différents, joints irréguliers.
		float coulee = floor(monde.z / 2.6 + 0.3 * large.r);
		float ton = hash2(vec2(coulee, gauche + 3.0)).x;
		couleur *= mix(0.80, 1.14, ton) * mix(0.82, 1.10, large.g);
		float joint = smoothstep(0.022, 0.006, (1.0 - fract(monde.z / 2.6 + 0.3 * large.r)) * 2.6);
		float bande = a - CANIVEAU;
		if (bande > 0.0 && bande < LARGEUR) {
			float rang = floor((monde.z + 87.0) / DALLE);
			float dans = fract((monde.z + 87.0) / DALLE);
			if (ouverte(rang, gauche)) {
				vec3 d = normalize(monde - CAMERA_POSITION_WORLD);
				float t_fond = FOND / max(-d.y, 0.001);
				float t_x = (((d.x * (gauche > 0.5 ? -1.0 : 1.0)) > 0.0 ? LARGEUR - bande : bande)) / max(abs(d.x), 0.001);
				float t = min(t_fond, t_x);
				// Le regard file sous les dalles manquantes jusqu'à la première dalle en place.
				float pas_z = DALLE / max(abs(d.z), 0.001);
				float t_z = (d.z > 0.0 ? 1.0 - dans : dans) * pas_z;
				for (int i = 1; i <= int(RANGS) && t_z < t; i++) {
					if (!ouverte(rang + float(i) * sign(d.z), gauche)) {
						t = t_z;
					}
					t_z += pas_z;
				}
				vec3 p = monde + d * t;
				float prof = clamp((monde.y - p.y) / FOND, 0.0, 1.0);
				vec3 mur = vec3(0.105, 0.092, 0.070) * mix(0.6, 1.2, texture(taches_tex, vec2(p.z + p.x, p.y) * 0.6).g);
				vec3 boue = mix(vec3(0.018, 0.016, 0.012), vec3(0.090, 0.066, 0.040), smoothstep(0.45, 0.7, texture(taches_tex, p.xz * 0.7).r));
				couleur = (t == t_fond ? boue : mur) * mix(0.75, 0.16, prof);
				eau = t == t_fond ? 0.8 : 0.0;
				vide = true;
				ombre = mix(0.8, 0.25, prof);
			} else {
				// Dalle préfabriquée : ton propre, joint et fente d'écoulement.
				vec2 h = hash2(vec2(rang, gauche));
				couleur *= mix(0.74, 1.10, h.x);
				float fente = step(abs(dans - 0.5), 0.034) * step(abs(bande - LARGEUR * 0.5 - (h.y - 0.5) * 0.06), 0.17);
				float bords = max(smoothstep(0.028, 0.012, min(dans, 1.0 - dans)), smoothstep(0.022, 0.008, min(bande, LARGEUR - bande)));
				noir = max(fente, bords * 0.8);
			}
		} else {
			noir = joint * 0.7;
		}
		// Terre et sable : contre les murs, derrière la bordure, par plaques.
		float terre = smoothstep(8.35, 9.35, a + (moyen.g - 0.5) * 1.3) + 0.55 * smoothstep(5.15, 4.75, a + (moyen.r - 0.5) * 0.5);
		terre += smoothstep(0.62, 0.86, large.r * 0.55 + moyen.r * 0.45 + 0.22 * secteur.z) * 0.9;
		terre = clamp(terre * (0.2 + 0.8 * secteur.z), 0.0, 0.85);
		if (!vide) {
			couleur = mix(couleur, SABLE * mix(0.72, 1.05, moyen.b), terre);
			couleur *= 1.0 - 0.40 * smoothstep(0.62, 0.82, moyen.b) * (1.0 - terre); // taches grasses
			couleur = mix(couleur, vec3(0.012, 0.011, 0.009), noir * 0.92);
		}
	} else {
		// Bordure : pied noirci par l'eau du caniveau, arête claire.
		couleur *= mix(0.68, 1.12, smoothstep(0.0, 0.085, monde.y + (moyen.g - 0.5) * 0.05)) * mix(0.75, 1.1, COLOR.b);
		couleur = mix(couleur, SABLE * 0.8, 0.35 * secteur.z * smoothstep(0.45, 0.7, large.r) * haut);
		couleur *= COLOR.a;
		// Cause probable : l'éclairage indirect a des cases de 20 cm. Sans cette pente, une face de
		// 9 cm devient presque noire dans le jeu.
		n = normalize(n + vec3(0.0, 1.2 * (1.0 - haut), 0.0));
		float joint_bloc = min(fract(monde.z), 1.0 - fract(monde.z));
		couleur *= 1.0 - 0.75 * smoothstep(0.012, 0.004, joint_bloc);
	}

	float mouille = clamp(vv_humidite * (0.7 + 0.6 * moyen.g), 0.0, 1.0);
	float flaque = 0.0;
	if (haut > 0.5 && vv_flaques > 0.001 && !vide && noir < 0.5) {
		float seuil = mix(1.06, 0.60, vv_flaques);
		flaque = smoothstep(seuil, seuil + 0.055, 0.60 * large.g + 0.40 * large.r);
	}
	couleur *= mix(1.0, 0.50, max(mouille, flaque) * (1.0 - eau));
	rugosite = mix(rugosite, rugosite * 0.42, mouille * haut);
	rugosite = mix(rugosite, 0.05, max(flaque, eau));
	if (detail && loin < 45.0 && haut > 0.5 && !vide) {
		vec2 pente = (texture(normale_tex, monde.xz * 0.42).xy * 2.0 - 1.0) * vec2(1.0, -1.0);
		n = normalize(n + vec3(pente.x, 0.0, pente.y) * smoothstep(45.0, 6.0, loin) * (1.0 - max(flaque, eau)) * (1.0 - 0.6 * mouille));
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = couleur;
	ROUGHNESS = rugosite;
	SPECULAR = 0.4;
	AO = ombre;
	AO_LIGHT_AFFECT = 1.0;
}
