shader_type spatial;
render_mode diffuse_burley, cull_disabled;
// Tissu : fils visibles de près et duvet qui accroche la lumière rasante.
uniform sampler2D couleur : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D trame : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable; // xy pente, z creux, w nuance
uniform float repetition = 46.0;
uniform float grain : hint_range(0, 2) = 1.0;
uniform float duvet : hint_range(0, 1) = .35;
uniform float rugosite = .88;
uniform float force_relief = 1.0;

void fragment() {
    vec3 base = texture(couleur, UV).rgb;
    vec3 r = texture(relief, UV).rgb;
    vec4 fil = texture(trame, UV * repetition);
    // Fils plus fins qu'un pixel : les effacer plutôt que de laisser un moirage.
    float net = grain * (1.0 - smoothstep(.22, .50, length(fwidth(UV * repetition)) * 30.0));
    base *= 1.0 - fil.z * .24 * net;
    base *= 1.0 + (fil.w - .5) * .14 * net;
    float rase = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
    ALBEDO = base + (base * .8 + .035) * rase * duvet;
    NORMAL_MAP = vec3(r.xy + (fil.xy - .5) * .50 * net, r.z);
    NORMAL_MAP_DEPTH = force_relief;
    ROUGHNESS = rugosite;
    SPECULAR = .22;
}
