shader_type spatial;
render_mode blend_add, depth_draw_never, shadows_disabled, ambient_light_disabled, diffuse_lambert;
// Cornée : seulement les reflets, ajoutés à l'iris.
uniform sampler2D couleur : source_color, filter_linear_mipmap;
uniform float eclat : hint_range(0, 2) = 1.0;

void fragment() {
    if (texture(couleur, UV).a > .5) { discard; }
    ALBEDO = vec3(0.0);
    vec3 n = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
    vec3 v = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
    vec3 r = reflect(-v, n);
    float f = .025 + .975 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
    // Reflet de fenêtre ou de ciel, coupé par la paupière du haut.
    float ciel = smoothstep(.10, .55, r.y) * (1.0 - smoothstep(.62, .98, r.y));
    EMISSION = vec3(.80, .90, 1.0) * ciel * f * 4.0 * eclat;
    ROUGHNESS = .13;
    SPECULAR = .5 * eclat;
}
