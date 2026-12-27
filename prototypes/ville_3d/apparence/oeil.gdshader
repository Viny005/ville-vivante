shader_type spatial;
render_mode diffuse_burley;
// Globe opaque : blanc jamais pur, ombre des paupières, iris qui capte la lumière.
// La cornée est la même surface, dessinée ensuite par cornee.gdshader.
uniform sampler2D couleur : source_color, filter_linear_mipmap_anisotropic;
uniform float eclat : hint_range(0, 2) = 1.0;

// Le mode Compatibility calcule sur les couleurs telles qu'affichées, Forward+ sur la
// lumière réelle. Tout est calculé ici en lumière réelle, puis rendu dans l'espace attendu.
vec3 vers_lumiere(vec3 c, bool affichee) { return affichee ? pow(c, vec3(2.2)) : c; }
vec3 vers_sortie(vec3 c, bool affichee) { return affichee ? pow(max(c, vec3(0.0)), vec3(1.0 / 2.2)) : c; }

void fragment() {
    vec4 t = texture(couleur, UV);
    if (t.a < .5) { discard; }
    t.rgb = vers_lumiere(t.rgb, OUTPUT_IS_SRGB);
    float clair = dot(t.rgb, vec3(.33));
    float blanc = smoothstep(.055, .10, clair);
    // Hauteur sur le globe, -1 à 1, lue dans la texture et non dans le monde : l'ombre
    // reste sous la paupière du haut quand la tête penche. Un œil de chaque côté de la diagonale.
    float haut = clamp(((UV.x > UV.y ? .28 : .677) - UV.y) * 2.7, -1.0, 1.0);
    float ombre = mix(.34, 1.0, 1.0 - smoothstep(-.12, .62, haut)) * mix(.62, 1.0, smoothstep(-.80, -.30, haut));
    // La texture d'origine n'a pas de pupille : iris presque noir et uni. Elle est
    // dessinée ici, avec les fibres de l'iris et son anneau sombre au bord.
    vec2 d = (UV - (UV.x > UV.y ? vec2(.7046, .2983) : vec2(.2890, .7107))) / .111;
    float r = length(d);
    // Blanc de l'œil : jamais la zone la plus claire du visage, et plus sombre et plus
    // rose vers les coins, là où le globe tourne sous les paupières.
    vec3 globe = t.rgb * mix(vec3(1.30, 1.21, 1.12), vec3(.80, .66, .58), smoothstep(1.0, 2.1, abs(d.x)));
    float a = atan(d.y, d.x);
    float fibres = sin(a * 31.0 + sin(a * 7.0) * 2.0 + r * 3.0) * .5 + sin(a * 53.0 - r * 5.0) * .3 + sin(a * 13.0 + 1.7) * .4;
    fibres *= 1.0 - smoothstep(.02, .12, fwidth(r));
    vec3 iris = mix(vec3(.030, .014, .007), vec3(.068, .034, .017), 1.0 - smoothstep(.42, .95, r)) * (1.0 + .30 * fibres);
    iris *= mix(1.0, .22, smoothstep(.80, 1.0, r));
    iris *= mix(1.0, 1.3, 1.0 - smoothstep(-.35, .25, haut));
    float flou = max(fwidth(r), .04);
    iris = mix(vec3(.0015), iris, smoothstep(.36 - flou, .36 + flou, r));
    // L'iris, transparent en vrai, garde plus de lumière que le blanc sous la paupière.
    ALBEDO = vers_sortie(mix(iris * mix(ombre, 1.0, .5), globe * ombre, blanc), OUTPUT_IS_SRGB);
    AO = ombre;
    ROUGHNESS = mix(.6, .34, blanc);
    SPECULAR = mix(.0, .45, blanc) * ombre * eclat;
}
