shader_type spatial;
render_mode diffuse_burley, cull_disabled;
// Tissu : fils visibles de près et duvet qui accroche la lumière rasante.
#include "res://apparence/couleurs.gdshaderinc"
uniform sampler2D couleur : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D trame : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable; // xy pente, z creux, w nuance
// 1 : le bas du vêtement est un jean, qui reste bleu.
uniform float garde_jean = 0.0;
uniform float teinte_gris = 0.0;
uniform float decolore = 1.0;   // un pagne garde des couleurs plus vives qu'un tee-shirt
uniform float repetition = 46.0;
uniform float grain : hint_range(0, 2) = 1.0;
uniform float duvet : hint_range(0, 1) = .35;
uniform float rugosite = .88;
uniform float force_relief = 1.0;
// Propres à chaque personne, sans matière de plus : couleur tournée, plus ou moins claire.
instance uniform float virage : hint_range(-3.15, 3.15) = 0.0;
instance uniform float passe : hint_range(0, 1) = 0.0; // couleur passée par le soleil et les lavages
instance uniform float clarte : hint_range(.5, 1.5) = 1.0;

/// Tourne la teinte sans toucher aux gris, aux peaux de cuir ni au bleu des jeans.
vec3 virer(vec3 c) {
    float haut = max(c.r, max(c.g, c.b));
    float vif = smoothstep(.25, .55, (haut - min(c.r, min(c.g, c.b))) / max(haut, .001));
    float jean = smoothstep(-.01, .02, c.b - c.r) * step(c.g, c.b + .002);
    float s = sin(virage), k = cos(virage);
    vec3 t = c * k + cross(vec3(.57735), c) * s + vec3(.57735) * dot(vec3(.57735), c) * (1.0 - k);
    t = mix(max(t, vec3(.004)), vec3(dot(c, vec3(.33))) * vec3(1.05, 1.0, .93), passe * decolore);
    // Costumes gris : légère teinte bleue, brune ou bordeaux.
    vec3 gris = c * mix(vec3(1.0), 1.0 + vec3(cos(virage), cos(virage - 2.09), cos(virage + 2.09)), teinte_gris);
    return mix(gris, t, vif * (1.0 - jean * garde_jean)) * clarte;
}

void fragment() {
    vec3 base = vers_lumiere(texture(couleur, UV).rgb, OUTPUT_IS_SRGB);
    if (virage != 0.0 || clarte != 1.0) { base = virer(base); }
    vec3 r = texture(relief, UV).rgb;
    vec4 fil = texture(trame, UV * repetition);
    // Fils plus fins qu'un pixel : les effacer plutôt que de laisser un moirage.
    float net = grain * (1.0 - smoothstep(.22, .50, length(fwidth(UV * repetition)) * 30.0));
    base *= 1.0 - fil.z * .24 * net;
    base *= 1.0 + (fil.w - .5) * .14 * net;
    float rase = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
    ALBEDO = vers_sortie(base + (base * .8 + .035) * rase * duvet, OUTPUT_IS_SRGB);
    NORMAL_MAP = vec3(r.xy + (fil.xy - .5) * .50 * net, r.z);
    NORMAL_MAP_DEPTH = force_relief;
    ROUGHNESS = rugosite;
    SPECULAR = .22;
}
