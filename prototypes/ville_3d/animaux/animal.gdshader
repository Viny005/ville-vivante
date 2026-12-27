shader_type spatial;
render_mode cull_disabled;
// Poil, plumes, cornes et yeux des animaux, en une seule matière.
// COLOR : dessous, masque, ombre, longueur du poil. UV2 : couche de poil, rôle. CUSTOM0 : place au repos, hasard.
uniform int espece = 0; // 0 chien, 1 chèvre, 2 poule, 3 milan
uniform vec3 dos = vec3(0.55, 0.36, 0.20);
uniform vec3 dessous = vec3(0.80, 0.68, 0.52);
uniform vec3 masque = vec3(0.12, 0.09, 0.07);
uniform vec3 tache = vec3(0.85, 0.82, 0.76);
uniform float taches = 0.0; // part du corps couverte de grandes taches
uniform float graine = 0.0;
uniform float mouille = 0.0;
varying vec3 repos;
varying float hasard;
varying vec4 marque;
varying float couche;
varying flat int role;

vec3 vers(vec3 c) {
    return OUTPUT_IS_SRGB ? c : mix(pow((c + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), c * (1.0 / 12.92), lessThan(c, vec3(0.04045)));
}

vec3 hacher(vec3 p) {
    p = fract(p * vec3(0.1031, 0.1030, 0.0973));
    p += dot(p, p.yxz + 33.33);
    return fract((p.xxy + p.yxx) * p.zyx);
}

float bruit(vec3 p) {
    vec3 i = floor(p);
    vec3 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(mix(hacher(i).x, hacher(i + vec3(1, 0, 0)).x, f.x), mix(hacher(i + vec3(0, 1, 0)).x, hacher(i + vec3(1, 1, 0)).x, f.x), f.y),
        mix(mix(hacher(i + vec3(0, 0, 1)).x, hacher(i + vec3(1, 0, 1)).x, f.x), mix(hacher(i + vec3(0, 1, 1)).x, hacher(i + vec3(1, 1, 1)).x, f.x), f.y), f.z);
}

void vertex() {
    marque = COLOR;
    repos = CUSTOM0.xyz;
    hasard = CUSTOM0.w;
    couche = UV2.x;
    role = int(UV2.y + 0.5);
    if (couche > 0.0) {
        float longueur = COLOR.a * 0.03 * mix(1.0, 0.55, mouille);
        // Poil couché dans son sens, de plus en plus vers la pointe.
        VERTEX += NORMAL * longueur * couche * 0.38 + TANGENT * longueur * couche * (0.45 + 0.70 * couche);
        NORMAL = normalize(NORMAL + TANGENT * 0.35 * couche);
    }
}

vec3 robe() {
    vec3 q = repos + vec3(graine * 3.7, graine, 0.0);
    float grand = bruit(q * 9.0) * 0.65 + bruit(q * 21.0) * 0.35;
    float bord = bruit(q * 160.0) * 0.10;
    vec3 c = mix(dos, dessous, smoothstep(0.25, 0.85, marque.r + (grand - 0.5) * 0.35));
    c = mix(c, masque, smoothstep(0.35, 0.75, marque.g + (grand - 0.5) * 0.25));
    float seuil = 1.0 - taches;
    c = mix(c, tache, taches > 0.0 ? smoothstep(seuil - 0.03, seuil + 0.03, grand * 1.25 - 0.10 + bord) : 0.0);
    return c * (0.84 + 0.32 * bruit(q * 60.0));
}

vec3 plumage(vec2 uv, inout float rugueux) {
    int zone = int(marque.r * 8.0 + 0.5);
    float u = uv.x;
    float t = uv.y;
    float barbe = bruit(vec3(abs(u) * 3.0 - t * 34.0, hasard * 50.0, u * 6.0));
    vec3 c;
    if (espece == 2) {
        c = zone == 1 ? tache : zone == 3 ? mix(dos, masque, 0.55) : zone == 4 ? masque : mix(dos, dessous, smoothstep(0.02, -0.05, repos.y - 0.17));
        // Bout de plume sombre, liseré clair au milieu : la plume se lit une à une.
        c = mix(c * 0.70, c * 1.08, smoothstep(0.1, 0.7, t)) * (0.80 + 0.40 * bruit(repos * 38.0));
        c = mix(c, masque, smoothstep(0.80, 0.97, t + abs(u) * 0.08) * (zone == 1 ? 0.15 : 0.55));
        if (zone == 1) {
            c = mix(c, masque, (1.0 - smoothstep(0.10, 0.35, abs(u))) * smoothstep(0.15, 0.5, t) * 0.45);
        }
        rugueux = zone == 4 ? 0.38 : 0.55;
    } else {
        c = zone == 1 ? mix(dos, dessous, 0.35 * smoothstep(0.5, 1.0, abs(u))) : zone == 2 ? mix(dos, dessous, 0.45) : zone == 0 ? mix(dos, dessous, 0.30) : zone == 5 ? mix(dos, dessous, 0.35) : dos * 0.72;
        if (zone >= 3) {
            float barres = smoothstep(0.35, 0.65, abs(fract(t * (zone == 5 ? 8.0 : 6.5)) * 2.0 - 1.0));
            float pale = zone == 3 ? smoothstep(0.62, 0.20, t) : 0.35;
            c = mix(c, tache, pale * (zone == 3 ? 0.62 : 0.45) * mix(0.45, 1.0, barres));
        }
        c = mix(c, masque, smoothstep(0.86, 1.0, t) * 0.5);
        rugueux = 0.62;
    }
    c *= 0.86 + 0.24 * barbe + (hasard - 0.5) * 0.18;
    return mix(c, c * 1.35 + 0.05, (1.0 - smoothstep(0.03, 0.09, abs(u))) * (zone >= 3 ? 0.6 : 0.08));
}

void fragment() {
    vec3 c;
    float rugueux = 0.78;
    float ombre = marque.b;
    if (role == 0) {
        c = robe();
        // Poils fins : une cellule par mèche, plus ou moins haute.
        float taille = espece == 1 ? 480.0 : 620.0;
        vec3 p = repos * taille;
        vec3 i = floor(p);
        vec3 h = hacher(i + graine);
        float loin = smoothstep(0.5, 1.8, length(fwidth(p)));
        if (couche > 0.0) {
            float touffe = 0.65 + 0.35 * bruit(repos * 95.0);
            float haut = (0.35 + 0.65 * h.x) * touffe;
            float rayon = length(fract(p) - 0.5 - (h - 0.5) * 0.4) * 1.25;
            if (marque.a < 0.02 || couche > haut || rayon > mix((1.0 - couche / haut) * 0.95 + 0.12, 1.4 - couche, loin)) {
                discard;
            }
        }
        float pointe = couche > 0.0 ? couche : 0.25;
        c *= (mix(0.62, 0.72, loin) + mix(0.52, 0.34, loin) * pointe) * mix(0.80 + 0.40 * h.y, 1.0, loin);
        if (couche == 0.0 && marque.a < 0.05) {
            c = mix(c, vec3(0.16, 0.11, 0.10), 0.35);
        }
        rugueux = mix(0.68, 0.34, mouille);
        c *= mix(1.0, 0.55, mouille);
    } else if (role == 1) {
        float axe = UV.x;
        vec3 iris = espece == 1 ? vec3(0.62, 0.42, 0.14) : espece == 2 ? vec3(0.72, 0.32, 0.08) : espece == 3 ? vec3(0.45, 0.28, 0.10) : vec3(0.26, 0.13, 0.05);
        float fente = espece == 1 ? smoothstep(0.24, 0.17, abs(UV.y - 0.02)) * smoothstep(0.60, 0.70, axe) : smoothstep(0.86, 0.90, axe);
        c = mix(iris * (0.55 + 0.6 * smoothstep(0.55, 0.85, axe)), vec3(0.008), fente);
        c = mix(vec3(0.03, 0.02, 0.018), c, smoothstep(0.50, 0.62, axe));
        rugueux = 0.04;
        ombre = 1.0;
    } else if (role == 2) {
        c = vec3(0.045, 0.038, 0.037) * (0.8 + 0.5 * bruit(repos * 900.0));
        rugueux = 0.32;
    } else if (role == 3) {
        c = espece == 0 ? vec3(0.10, 0.08, 0.07) : espece == 1 ? vec3(0.24, 0.20, 0.165) : espece == 2 ? vec3(0.60, 0.49, 0.29) : mix(vec3(0.85, 0.66, 0.16), vec3(0.08), smoothstep(0.232, 0.243, repos.z));
        c *= 0.70 + 0.55 * bruit(repos * vec3(260.0, 420.0, 260.0));
        if (espece == 2) {
            // Écailles des pattes.
            c *= mix(1.0, 0.62, smoothstep(0.30, 0.48, abs(fract(repos.y * 260.0) - 0.5)) * step(repos.y, 0.12));
        }
        rugueux = 0.50;
    } else if (role == 4) {
        c = vec3(0.55, 0.075, 0.060) * (0.72 + 0.5 * bruit(repos * 700.0));
        rugueux = 0.48;
    } else {
        c = plumage(UV, rugueux);
        rugueux = mix(rugueux, 0.35, mouille);
    }
    ALBEDO = vers(clamp(c * mix(0.45, 1.0, ombre), 0.0, 1.0));
    ROUGHNESS = rugueux;
    SPECULAR = role == 1 ? 0.6 : role == 0 ? 0.22 : 0.35;
    AO = ombre;
}
