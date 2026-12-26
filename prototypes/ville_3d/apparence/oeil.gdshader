shader_type spatial;
render_mode diffuse_burley;
// Globe opaque : blanc jamais pur, ombre des paupières, iris qui capte la lumière.
// La cornée est la même surface, dessinée ensuite par cornee.gdshader.
uniform sampler2D couleur : source_color, filter_linear_mipmap_anisotropic;
uniform float eclat : hint_range(0, 2) = 1.0;

void fragment() {
    vec4 t = texture(couleur, UV);
    if (t.a < .5) { discard; }
    float clair = dot(t.rgb, vec3(.33));
    float blanc = smoothstep(.055, .10, clair);
    // Repère du monde : le haut du globe est à l'ombre de la paupière et des cils.
    vec3 n = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
    float ombre = mix(.34, 1.0, smoothstep(.62, -.12, n.y)) * mix(.62, 1.0, smoothstep(-.80, -.30, n.y));
    vec3 globe = t.rgb * vec3(1.75, 1.62, 1.50);
    // Pupille noire, iris brun nettement plus clair, bord foncé : le regard se lit
    // même dans l'ombre d'une visière.
    float pupille = 1.0 - smoothstep(.0015, .006, clair);
    vec3 brun = min(mix(vec3(clair), t.rgb, .42) * vec3(5.2, 4.1, 3.0) + vec3(.030, .018, .009), vec3(.17, .105, .062));
    vec3 iris = mix(brun, vec3(.001), pupille) * mix(1.0, 1.35, smoothstep(.25, -.35, n.y));
    // L'iris, transparent en vrai, garde plus de lumière que le blanc sous la paupière.
    ALBEDO = mix(iris * mix(ombre, 1.0, .5), globe * ombre, blanc);
    AO = ombre;
    ROUGHNESS = mix(.6, .34, blanc);
    SPECULAR = mix(.0, .45, blanc) * ombre * eclat;
}
