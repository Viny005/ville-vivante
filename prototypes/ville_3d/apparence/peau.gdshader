shader_type spatial;
render_mode diffuse_burley;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
render_mode sss_mode_skin;
#endif
// Peau : pores à l'échelle réelle, pellicule de sébum par zones, lumière diffusée.
// Le grain disparaît de lui-même au loin, par les mipmaps de la texture.
#include "res://apparence/couleurs.gdshaderinc"
uniform sampler2D couleur : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap;
uniform sampler2D pores : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable; // xy pente, z creux, w nuance
uniform float repetition = 58.0;
uniform float grain : hint_range(0, 2) = 1.0;
// Carnation propre à chaque personne, sans matière de plus.
instance uniform float carnation : hint_range(.5, 1.5) = 1.0;
uniform float brillance : hint_range(0, 2) = 1.0;
// Eau sur la peau, propre à chaque personne : 0 sèche, .3 moite, 1 trempée.
uniform sampler2D gouttes : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float repetition_gouttes = 29.0;
instance uniform float moiteur : hint_range(0, 1) = 0.0;
// Blanc là où les cheveux sont serrés : la peau y est à l'ombre et ne reflète rien.
uniform sampler2D ombre_cheveux : hint_default_black, filter_linear_mipmap;
// Jour renvoyé par le sol et les façades claires : sans lui, un visage à l'ombre se
// perd dans le noir. Vient surtout d'en bas ; nul la nuit. Réglé par matieres.gd.
uniform float renvoi : hint_range(0, 2) = 0.0;

void fragment() {
    vec3 base = vers_lumiere(texture(couleur, UV).rgb, OUTPUT_IS_SRGB);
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
    // Le film brille d'abord par plaques, puis des perles se forment, les petites avant les grosses.
    float film = moiteur * smoothstep(-.10, .45, moiteur + (large.w - .5) * 1.4);
    vec4 perle = texture(gouttes, UV * repetition_gouttes);
    float pres_perle = 1.0 - smoothstep(.015, .06, length(fwidth(UV * repetition_gouttes)));
    float perles = perle.z * smoothstep(perle.w, perle.w + .06, moiteur * 1.25 - .28) * pres_perle;
    // Peau mouillée un peu plus sombre ; une perle laisse passer la lumière, elle n'assombrit pas.
    base *= (1.0 - .10 * film) * (1.0 + .45 * perles);
    float sous = texture(ombre_cheveux, UV).r;
    vec3 terne = mix(base, vec3(dot(base, vec3(.3, .6, .1))), .40) * vec3(.60, .62, .66);
    base = mix(base, terne, smoothstep(.0, .70, sous));
    // Dès les premières mèches, plus de point brillant : un reflet étalé et faible. Sans
    // aucun reflet, la peau paraîtrait orangée.
    float voile = smoothstep(.0, .30, sous);
    ALBEDO = vers_sortie(base * mix(vec3(1.0), vec3(carnation), vec3(.85, 1.0, 1.08)), OUTPUT_IS_SRGB);
    // L'eau comble les pores ; chaque perle a son propre relief.
    pente = mix(pente * grain * (1.0 - .45 * film), (perle.xy - .5) * .75, perles);
    NORMAL_MAP = vec3(r.xy + pente, r.z);
    NORMAL_MAP_DEPTH = 1.0;
    ROUGHNESS = clamp(rugosite * 1.04 + (large.w - .5) * .22 * grain - .06 * (brillance - 1.0), .28, .9);
    ROUGHNESS = mix(mix(ROUGHNESS, .34, film * .75), .12, perles);
    ROUGHNESS = mix(ROUGHNESS, .95, voile);
    vec3 dehors = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
    // Au loin, la figure allégée prend le relais sans ce détail.
    float proche = 1.0 - smoothstep(8.0, 12.0, length(VERTEX));
    // Une peau foncée en a le plus besoin ; une peau claire se lit déjà, elle rosirait.
    float valeur = dot(base, vec3(.3, .6, .1));
    float besoin = mix(1.0, .45, smoothstep(.02, .16, valeur * carnation));
    // Comme une ambiance de plus : même teinte que la peau, dans les deux moteurs de rendu.
    EMISSION = ALBEDO * besoin * (.62 - .38 * dehors.y) * (1.0 - .6 * sous) * proche * renvoi;
    SPECULAR = .42 * (1.0 - creux * .30) * (1.0 - .45 * voile);
    // Seconde couche, plus nette et faible : le sébum.
    CLEARCOAT = mix(.05 * brillance * (1.0 - creux), .55, max(film * .6, perles)) * (1.0 - voile);
    CLEARCOAT_ROUGHNESS = mix(.58, .20, max(film, perles));
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
    SSS_STRENGTH = .09;
#endif
}
