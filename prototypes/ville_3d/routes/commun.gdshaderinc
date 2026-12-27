// Partagé par la chaussée et les trottoirs : état par secteur et gouttes de pluie.
global uniform float vv_humidite;
global uniform float vv_flaques;
global uniform float vv_pluie;

// Une ligne par secteur, du nord au sud : bureaux, commerces, habitat.
uniform vec4 etat[3];     // usure, nids-de-poule, sable, marquage restant
uniform float ouverts[3]; // dalles de caniveau manquantes

// Mêmes limites que city_conditions.gd, avec un passage progressif de 12 m.
vec3 poids_secteurs(float z) {
	float sud = smoothstep(21.0, 33.0, z);
	float nord = 1.0 - smoothstep(-34.0, -22.0, z);
	return vec3(nord, 1.0 - nord - sud, sud);
}

vec2 hash2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

vec2 ondes(vec2 p, float t) {
	vec2 cellule = floor(p), somme = vec2(0.0);
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			vec2 c = cellule + vec2(float(i), float(j));
			vec2 h = hash2(c);
			float age = fract(t + h.x * 7.0);
			vec2 d = p - c - hash2(c + floor(t + h.x * 7.0));
			float r = length(d) + 0.0001;
			somme += d / r * sin((r - age * 0.9) * 38.0) * smoothstep(0.12, 0.0, abs(r - age * 0.9)) * (1.0 - age);
		}
	}
	return somme;
}
