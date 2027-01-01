shader_type spatial;
render_mode cull_disabled, alpha_to_coverage, diffuse_burley;
// Boucles crépues : une carte par petite touffe. INSTANCE_CUSTOM : dessin, blanc, nuance.
uniform sampler2D couleur : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float eclat : hint_range(0, 2) = 1.0;
varying float nuance;

void vertex() {
    UV = vec2((UV.x * .96 + .02 + INSTANCE_CUSTOM.x) * .25, (UV.y * .97 + .02 + INSTANCE_CUSTOM.y) * .5);
    // La touffe s'éclaire comme la surface arrondie de la chevelure, pas comme une carte plate.
    NORMAL = normalize(vec3(0.0, 1.0, 0.0) + .35 * NORMAL);
    nuance = INSTANCE_CUSTOM.z * mix(.40, 1.15, VERTEX.y);
}

void fragment() {
    vec4 t = texture(couleur, UV);
    ALPHA = t.a;
    ALBEDO = t.rgb * nuance;
    NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
    ALPHA_SCISSOR_THRESHOLD = .35;
    ALPHA_ANTIALIASING_EDGE = .25;
    ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(couleur, 0));
    ROUGHNESS = .70;
    SPECULAR = .20 * eclat;
}
