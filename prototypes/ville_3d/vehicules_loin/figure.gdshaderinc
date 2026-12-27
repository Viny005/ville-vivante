// Commun à la carrosserie et aux vitres des véhicules vus de loin.
// CUSTOM0 : rôle de la pièce, métal (ou opacité), axe de rotation y et z (ou zone de la vitre).
// Rôle +0,5 : la pièce suit le pédalier et non les roues.
uniform float angle_roues = 0.0;
uniform float angle_pedalier = 0.0;

vec3 couleur_sommet(vec3 c) {
    return OUTPUT_IS_SRGB ? c : mix(pow((c + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), c * (1.0 / 12.92), lessThan(c, vec3(0.04045)));
}

vec3 tourner(vec3 v, float a) {
    return vec3(v.x, v.y * cos(a) - v.z * sin(a), v.y * sin(a) + v.z * cos(a));
}
