shader_type spatial;
render_mode diffuse_burley;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
render_mode sss_mode_skin;
#endif
// Peau : pores à l'échelle réelle, pellicule de sébum par zones, lumière diffusée.
// Le grain disparaît de lui-même au loin, par les mipmaps de la texture.
uniform sampler2D couleur : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap;
uniform sampler2D pores : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable; // xy pente, z creux, w nuance
uniform float repetition = 58.0;
uniform float grain : hint_range(0, 2) = 1.0;
// Carnation propre à chaque personne, sans matière de plus.
instance uniform float carnation : hint_range(.5, 1.5) = 1.0;
uniform float brillance : hint_range(0, 2) = 1.0;

void fragment() {
    vec3 base = texture(couleur, UV).rgb;
    vec3 r = texture(relief, UV).rgb;
    float rugosite = texture(orm, UV).g;
    vec4 fin = texture(pores, UV * repetition);
    vec4 large = texture(pores, UV * repetition * .21 + .37);
    // Un détail plus fin que quelques pixels ne ferait que des taches : il s'efface.
    float pas = length(fwidth(UV * repetition));
    float pres = 1.0 - smoothstep(.015, .07, pas);
    float moyen = 1.0 - smoothstep(.02, .10, pas);
    vec2 pente = (fin.xy - .5) * .85 * pres + (large.xy - .5) * .45 * moyen;
    float creux = clamp(fin.z * grain, 0.0, 1.0) * pres;
    large.w = mix(.5, large.w, moyen);
    // Marbrures : ni plus claires ni plus foncées en moyenne.
    base *= 1.0 + (large.w - .5) * vec3(.16, .22, .24) * grain;
    base *= 1.0 - creux * .16;
    ALBEDO = base * mix(vec3(1.0), vec3(carnation), vec3(.85, 1.0, 1.08));
    NORMAL_MAP = vec3(r.xy + pente * grain, r.z);
    NORMAL_MAP_DEPTH = 1.0;
    ROUGHNESS = clamp(rugosite * 1.04 + (large.w - .5) * .22 * grain - .06 * (brillance - 1.0), .28, .9);
    SPECULAR = .42 * (1.0 - creux * .30);
    // Seconde couche, plus nette et faible : le sébum.
    CLEARCOAT = .05 * brillance * (1.0 - creux);
    CLEARCOAT_ROUGHNESS = .58;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
    SSS_STRENGTH = .09;
#endif
}
