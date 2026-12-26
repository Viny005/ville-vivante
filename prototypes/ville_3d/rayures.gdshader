shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
// Rayures et tôle à nu, dessinées par-dessus la peinture des pièces touchées.
// zones : avant, arrière, x positif, x négatif (niveaux de vehicle_damage.gd).
uniform vec4 zones = vec4(0.0);
uniform vec2 demi = vec2(0.92, 2.18);
instance uniform vec3 decalage = vec3(0.0);
varying vec3 lieu;
varying vec3 face;

float hasard(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float bruit(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hasard(i), hasard(i + vec2(1.0, 0.0)), f.x), mix(hasard(i + vec2(0.0, 1.0)), hasard(i + vec2(1.0, 1.0)), f.x), f.y);
}
// Traits fins et longs, coupés par endroits.
float traits(vec2 p, float graine) {
    p.y += p.x * 0.09 + bruit(vec2(p.x * 1.7, graine)) * 0.05;
    float ligne = bruit(vec2(p.x * 1.3 + graine, p.y * 95.0));
    float coupe = smoothstep(0.38, 0.62, bruit(vec2(p.x * 3.1, p.y * 6.0 + graine)));
    return smoothstep(0.80, 0.90, ligne) * coupe;
}

void vertex() {
    lieu = VERTEX + decalage;
    face = NORMAL;
}

void fragment() {
    float avant = zones.x * smoothstep(0.42, 0.95, lieu.z / demi.y);
    float arriere = zones.y * smoothstep(0.42, 0.95, -lieu.z / demi.y);
    float cote = lieu.x > 0.0 ? zones.z : zones.w;
    float flanc = cote * smoothstep(0.62, 0.90, abs(lieu.x) / demi.x) * (1.0 - smoothstep(0.55, 1.0, abs(lieu.z) / demi.y));
    float force = max(max(avant, arriere), flanc);
    vec3 n = abs(normalize(face));
    vec2 plan = n.x > max(n.y, n.z) ? lieu.zy : (n.z > n.y ? lieu.xy : lieu.xz);
    float r = max(traits(plan, 1.7), traits(plan * 1.6 + 4.0, 7.3));
    // Aux chocs forts, plaques de peinture arrachée.
    float plaque = smoothstep(0.86 - force * 0.32, 0.92 - force * 0.32, bruit(plan * 7.0) * 0.7 + bruit(plan * 23.0) * 0.3);
    float nu = max(r * smoothstep(0.04, 0.30, force), plaque * smoothstep(0.30, 0.80, force));
    float coeur = plaque * bruit(plan * 60.0);
    ALBEDO = mix(vec3(0.52, 0.51, 0.49), vec3(0.16, 0.14, 0.13), coeur);
    METALLIC = 0.35 * coeur;
    ROUGHNESS = 0.62;
    ALPHA = clamp(nu * smoothstep(0.02, 0.16, force), 0.0, 0.95);
}
