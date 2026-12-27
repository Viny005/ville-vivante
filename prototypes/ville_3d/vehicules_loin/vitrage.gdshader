shader_type spatial;
render_mode cull_disabled, depth_draw_never;
// Vitres, verres de phare et inscriptions : tout ce qui laisse voir à travers.
#include "figure.gdshaderinc"
uniform sampler2D textes : source_color, hint_default_transparent, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D brisee : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 bris = vec4(0.0); // avant, arrière, x positif, x négatif : 1 si la vitre est cassée
varying flat int role;
varying flat float opacite;
varying flat int zone;

void vertex() {
    role = int(floor(CUSTOM0.x));
    opacite = CUSTOM0.y;
    zone = int(-CUSTOM0.z) - 1;
    COLOR.rgb = couleur_sommet(COLOR.rgb);
}

void fragment() {
    vec4 c = vec4(COLOR.rgb, opacite);
    float rugueux = COLOR.a;
    if (role == 3) {
        c = texture(textes, UV);
    } else if (zone >= 0 && bris[zone] > 0.5) {
        c = texture(brisee, UV);
        rugueux = 0.25;
    }
    ALBEDO = c.rgb;
    ALPHA = c.a;
    ROUGHNESS = rugueux;
}
