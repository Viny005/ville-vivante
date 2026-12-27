shader_type spatial;
render_mode cull_disabled;
// Tout l'opaque d'un véhicule en une seule pièce : couleurs unies dans les sommets, rôles pour le reste.
#include "figure.gdshaderinc"
uniform sampler2D vernis : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bois : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plaque : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 peinture : source_color = vec4(1.0);
uniform vec4 lueur_stop : source_color = vec4(1.0, 0.165, 0.11, 1.0);
uniform vec4 lueur_phare : source_color = vec4(1.0, 0.941, 0.812, 1.0);
uniform vec4 lueur_clignotant : source_color = vec4(1.0, 0.541, 0.071, 1.0);
uniform vec2 feux = vec2(0.0); // stop, phare
uniform float detresse = 0.0;
uniform vec4 zones = vec4(0.0); // avant, arrière, x positif, x négatif
uniform vec2 demi = vec2(0.92, 2.18);
varying flat int role;
varying flat float metal;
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
    role = int(floor(CUSTOM0.x));
    metal = CUSTOM0.y;
    lieu = VERTEX;
    face = NORMAL;
    if (CUSTOM0.z > 0.0) {
        vec3 axe = vec3(0.0, CUSTOM0.zw);
        float a = fract(CUSTOM0.x) > 0.25 ? angle_pedalier : angle_roues;
        VERTEX = axe + tourner(VERTEX - axe, a);
        NORMAL = tourner(NORMAL, a);
    }
    COLOR.rgb = couleur_sommet(COLOR.rgb);
}

void fragment() {
    vec3 c = COLOR.rgb;
    float rugueux = COLOR.a;
    float brillant = metal;
    if (role == 1) {
        c = texture(vernis, UV).rgb * peinture.rgb;
        if (max(max(zones.x, zones.y), max(zones.z, zones.w)) > 0.03) {
            // Mêmes rayures et mêmes plaques de tôle nue que rayures.gdshader.
            float avant = zones.x * smoothstep(0.42, 0.95, lieu.z / demi.y);
            float arriere = zones.y * smoothstep(0.42, 0.95, -lieu.z / demi.y);
            float flanc = (lieu.x > 0.0 ? zones.z : zones.w) * smoothstep(0.62, 0.90, abs(lieu.x) / demi.x) * (1.0 - smoothstep(0.55, 1.0, abs(lieu.z) / demi.y));
            float force = max(max(avant, arriere), flanc);
            vec3 n = abs(normalize(face));
            vec2 plan = n.x > max(n.y, n.z) ? lieu.zy : (n.z > n.y ? lieu.xy : lieu.xz);
            float r = max(traits(plan, 1.7), traits(plan * 1.6 + 4.0, 7.3));
            float arrachee = smoothstep(0.86 - force * 0.32, 0.92 - force * 0.32, bruit(plan * 7.0) * 0.7 + bruit(plan * 23.0) * 0.3);
            float nue = max(r * smoothstep(0.04, 0.30, force), arrachee * smoothstep(0.30, 0.80, force));
            float coeur = arrachee * bruit(plan * 60.0);
            nue = clamp(nue * smoothstep(0.02, 0.16, force), 0.0, 0.95);
            c = mix(c, mix(vec3(0.52, 0.51, 0.49), vec3(0.16, 0.14, 0.13), coeur), nue);
            brillant = mix(brillant, 0.35 * coeur, nue);
            rugueux = mix(rugueux, 0.62, nue);
        }
    } else if (role == 2) {
        c = texture(bois, UV).rgb;
    } else if (role == 4) {
        c = texture(plaque, UV).rgb;
    } else if (role == 5) {
        EMISSION = lueur_stop.rgb * feux.x;
    } else if (role == 6) {
        EMISSION = lueur_phare.rgb * feux.y;
    } else if (role == 7) {
        EMISSION = lueur_clignotant.rgb * detresse * (fract(TIME / 0.72) < 0.53 ? 4.0 : 0.0);
    } else if (role == 8) {
        EMISSION = c * 0.4;
    }
    ALBEDO = c;
    ROUGHNESS = rugueux;
    METALLIC = brillant;
}
