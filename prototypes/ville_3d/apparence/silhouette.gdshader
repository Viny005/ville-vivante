shader_type spatial;
render_mode diffuse_burley, cull_disabled;
// Personne vue de loin : une seule matière pour la peau, les cheveux et les vêtements.
// COLOR : rouge peau, vert tissu, bleu jean gardé (1) ou costume (.5), alpha décoloration.
#include "res://apparence/couleurs.gdshaderinc"
uniform sampler2D couleur : source_color, filter_linear_mipmap;
uniform float varie = 1.0;
instance uniform float carnation : hint_range(.5, 1.5) = 1.0;
instance uniform float virage : hint_range(-3.15, 3.15) = 0.0;
instance uniform float passe : hint_range(0, 1) = 0.0;
instance uniform float clarte : hint_range(.5, 1.5) = 1.0;

// Mêmes calculs que tissu.gdshader, pour garder les couleurs au changement de figure.
vec3 virer(vec3 c, float garde_jean, float teinte_gris, float decolore) {
    float haut = max(c.r, max(c.g, c.b));
    float vif = smoothstep(.25, .55, (haut - min(c.r, min(c.g, c.b))) / max(haut, .001));
    float jean = smoothstep(-.01, .02, c.b - c.r) * step(c.g, c.b + .002);
    float s = sin(virage), k = cos(virage);
    vec3 t = c * k + cross(vec3(.57735), c) * s + vec3(.57735) * dot(vec3(.57735), c) * (1.0 - k);
    t = mix(max(t, vec3(.004)), vec3(dot(c, vec3(.33))) * vec3(1.05, 1.0, .93), passe * decolore);
    vec3 gris = c * mix(vec3(1.0), 1.0 + vec3(cos(virage), cos(virage - 2.09), cos(virage + 2.09)), teinte_gris);
    return mix(gris, t, vif * (1.0 - jean * garde_jean)) * clarte;
}

void fragment() {
    vec4 t = texture(couleur, UV);
    vec3 base = vers_lumiere(t.rgb, OUTPUT_IS_SRGB);
    if (COLOR.g * varie > .5 && (virage != 0.0 || clarte != 1.0)) {
        float jean = step(.75, COLOR.b);
        base = virer(base, jean, .30 * step(.25, COLOR.b) * (1.0 - jean), COLOR.a);
    }
    ALBEDO = vers_sortie(base * mix(vec3(1.0), mix(vec3(1.0), vec3(carnation), vec3(.85, 1.0, 1.08)), COLOR.r * varie), OUTPUT_IS_SRGB);
    ALPHA = t.a;
    ALPHA_SCISSOR_THRESHOLD = .4;
    ROUGHNESS = mix(.86, .56, COLOR.r);
    SPECULAR = mix(.22, .42, COLOR.r);
}
