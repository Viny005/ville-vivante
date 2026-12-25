shader_type spatial;
render_mode cull_disabled, alpha_to_coverage, diffuse_burley;
// Cheveux et sourcils en rubans : reflet allongé en travers des mèches.
uniform sampler2D couleur : source_color, filter_linear_mipmap_anisotropic;
uniform float eclat : hint_range(0, 2) = 1.0;
uniform float etirement : hint_range(-1, 1) = .7;
uniform float decoupe = .38;

void fragment() {
    vec4 t = texture(couleur, UV);
    ALBEDO = t.rgb * mix(.55, 1.0, float(FRONT_FACING));
    ALPHA = t.a;
    ALPHA_SCISSOR_THRESHOLD = decoupe;
    ALPHA_ANTIALIASING_EDGE = .25;
    ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(couleur, 0));
    ROUGHNESS = .64;
    SPECULAR = .22 * eclat;
    ANISOTROPY = etirement;
}
