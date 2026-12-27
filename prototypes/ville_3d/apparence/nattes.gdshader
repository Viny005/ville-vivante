shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Nattes : couchées sur le crâne elles ne bougent pas, leur bout pend et se balance.
uniform sampler2D couleur : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float eclat : hint_range(0, 2) = 1.0;
instance uniform vec3 balancement = vec3(0.0); // écart du bout, en mètres, calculé par personnage_realiste.gd

void vertex() {
    float le_long = 1.0 - UV.y; // 0 à la racine, environ 7,7 au bout des plus longues
    float libre = smoothstep(2.2, 7.5, le_long);
    // Voisines presque ensemble, jamais tout à fait.
    VERTEX += balancement * libre * (.8 + .2 * sin(VERTEX.x * 70.0 + VERTEX.z * 50.0));
}

void fragment() {
    ALBEDO = texture(couleur, UV).rgb;
    NORMAL_MAP = texture(relief, UV).rgb;
    ROUGHNESS = .5;
    SPECULAR = .4 * eclat;
}
