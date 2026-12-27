"""Atlas du marché d'Akwa : matières (moitié gauche) et enseignes peintes (moitié droite).

Tout est dessiné par calcul, sans photo ni marque. Les noms de commerces sont inventés.
Usage : python3 tools/marche/atlas.py   (écrit prototypes/ville_3d/marche/atlas_*.webp)
Polices : Ojuju et Mynerve (OFL, déjà dans le jeu).
"""
import json, math
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

RACINE = Path(__file__).resolve().parents[2] / "prototypes/ville_3d"
SORTIE = RACINE / "marche"
POLICES = RACINE / "interface/polices"
C = 256
NOMS = ["uni", "bois", "toile_fleurs", "bache", "vannerie", "plantain_mur", "plantain_vert", "agrume",
        "mangue", "avocat", "tomate", "safou", "arachide", "mais", "manioc", "wax_a",
        "wax_b", "wax_c", "wax_d", "braise", "beignet", "journal", "carton", "toile",
        "rouille", "jute", "ananas", "coques", "piment", "jean", "livres", "papaye",
        "oignon", "tissu_raye", "tissu_carreaux", "metal", "feuille", "savon", "cosses"]
alea = np.random.default_rng(194)


def bruit(n=C, octaves=5, base=4, etire=(1, 1)):
    """Bruit périodique lissé, de 0 à 1."""
    total = np.zeros((n, n)); poids = 0
    for o in range(octaves):
        k = base * 2 ** o
        gx, gy = max(1, int(k * etire[0])), max(1, int(k * etire[1]))
        if max(gx, gy) > n:
            break
        g = alea.random((gy, gx))
        g = np.pad(g, ((1, 2), (1, 2)), mode="wrap").astype(np.float32)
        im = Image.fromarray(g).resize((int(n * (gx + 3) / gx), int(n * (gy + 3) / gy)), Image.BICUBIC)
        a = np.asarray(im); ox, oy = int(1.5 * n / gx), int(1.5 * n / gy)
        total += a[oy:oy + n, ox:ox + n] * .5 ** o; poids += .5 ** o
    total /= poids
    return np.clip((total - total.min()) / (np.ptp(total) + 1e-6), 0, 1)


def hexa(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], float) / 255


def melange(a, b, t):
    return hexa(a) * (1 - t[..., None]) + hexa(b) * t[..., None] if isinstance(a, str) else a * (1 - t[..., None]) + hexa(b) * t[..., None]


Y, X = np.mgrid[0:C, 0:C] / C


def dessin(fond, trace, ss=3):
    im = Image.new("RGB", (C * ss, C * ss), fond)
    trace(ImageDraw.Draw(im), C * ss)
    return np.asarray(im.resize((C, C), Image.LANCZOS)) / 255.0


def taches(couleur, teinte, seuil, douceur=.08, **k):
    t = np.clip((bruit(**k) - seuil) / douceur, 0, 1)
    return melange(couleur, teinte, t)


def wax(genre, fond=None):
    """Motif de pagne raccordable : nombre pair de rangées décalées."""
    fonds = {"a": "#16305e", "b": "#c4561a", "c": "#155a46", "d": "#7a1f3d"}
    vifs = {"a": ["#e8b52d", "#f1ead6", "#c7402b"], "b": ["#26160f", "#f2c84b", "#f3ead2"],
            "c": ["#f0d254", "#e9e2cc", "#d3672a"], "d": ["#f0b63a", "#efe5d0", "#2a6f8f"]}[genre]

    def trace(d, n):
        k = {"a": 4, "b": 4, "c": 4, "d": 6}[genre]; p = n / k
        for i in range(-2, k + 2):
            for j in range(-2, k + 2):
                x, y = (i + .5 + (.5 if j % 2 else 0)) * p, (j + .5) * p
                if genre == "a":
                    for r, c in ((.46, 0), (.38, 1), (.30, 2), (.17, 1), (.08, 0)):
                        d.ellipse([x - r * p, y - r * p, x + r * p, y + r * p], fill=vifs[c])
                elif genre == "b":
                    for a in range(8):
                        t = a * math.pi / 4
                        q = [(x, y), (x + math.cos(t - .22) * p * .3, y + math.sin(t - .22) * p * .3),
                             (x + math.cos(t) * p * .48, y + math.sin(t) * p * .48),
                             (x + math.cos(t + .22) * p * .3, y + math.sin(t + .22) * p * .3)]
                        d.polygon(q, fill=vifs[a % 2 + (a % 4 == 0)])
                    d.ellipse([x - p * .1, y - p * .1, x + p * .1, y + p * .1], fill=vifs[1])
                elif genre == "c":
                    for r, c in ((.5, 0), (.36, 1), (.2, 2)):
                        d.polygon([(x, y - r * p), (x + r * p, y), (x, y + r * p), (x - r * p, y)], fill=vifs[c])
                else:
                    for s in range(3):
                        d.arc([x - p * (.45 - s * .12), y - p * (.45 - s * .12), x + p * (.45 - s * .12), y + p * (.45 - s * .12)],
                              0, 180, fill=vifs[s], width=int(p * .07))
    return dessin(fond or fonds[genre], trace)


def matieres():
    """nom -> (couleur, hauteur)"""
    f = bruit(octaves=6, base=8); g = bruit(octaves=4, base=3); m = {}
    m["uni"] = (np.ones((C, C, 3)) * (.93 + .07 * f[..., None]), f * .15)
    fil = bruit(octaves=6, base=3, etire=(1, 14))
    planche = np.clip(np.abs((Y * 3) % 1 - .5) * 40 - 18.6, 0, 1)
    m["bois"] = (melange(melange("#a98560", "#6d4c31", fil), "#22160f", planche * .9), fil * .4 - planche)

    def fleurs(d, n):
        q = 5 / 9
        for i in range(-1, 10):
            for j in range(9):
                x, y = (i + .5 + (j % 2) * .5) * n / 9, (j + .5) * n / 9
                for a in range(6):
                    t = a * math.pi / 3 + i
                    r = n * .028 * q
                    cx, cy = x + math.cos(t) * r * 1.2, y + math.sin(t) * r * 1.2
                    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=["#b8343d", "#cc555b"][a % 2])
                c = n * .017 * q
                d.ellipse([x - c, y - c, x + c, y + c], fill="#e3bd4c")
                d.polygon([(x + n * .06 * q, y + n * .03 * q), (x + n * .1 * q, y + n * .05 * q), (x + n * .07 * q, y + n * .075 * q)], fill="#4b7a50")
    plis = bruit(octaves=3, base=3)
    m["toile_fleurs"] = (dessin("#e9e4d4", fleurs) * (.88 + .12 * plis[..., None]), plis * .5)
    b = np.zeros((C, C, 3)); motif = ["#2b4b96", "#e6e4dc", "#b43a35", "#e6e4dc"]
    for i in range(4):
        b[((X * 8).astype(int) % 4) == i] = hexa(motif[i])
    tresse = .5 + .5 * np.sin(X * 2 * np.pi * 64) * np.sin(Y * 2 * np.pi * 64)
    m["bache"] = (taches(b * (.86 + .14 * tresse[..., None]), "#8c6a4a", .72, .3, base=3), plis * .8 + tresse * .1)
    u, v = X * 10, Y * 12
    dessus = ((np.floor(u) + np.floor(v)) % 2)
    bombe = np.where(dessus > 0, np.sin((v % 1) * np.pi), np.sin((u % 1) * np.pi))
    m["vannerie"] = (melange("#5a3d20", "#c39a5f", np.clip(bombe * .8 + .25 * f, 0, 1)), bombe)
    m["plantain_mur"] = (taches(taches(melange("#d9a21f", "#e3b93a", g), "#33210f", .60, .10, base=6), "#1c130b", .74, .05, base=12), f * .2)
    m["plantain_vert"] = (taches(melange("#5c8a2c", "#7fa53c", g), "#3d4a1e", .72, .1, base=10), f * .15)
    pores = bruit(octaves=2, base=48)
    m["agrume"] = (melange("#e0891d", "#b9a02c", np.clip(g * 1.7 - .75, 0, 1)) * (.9 + .1 * pores[..., None]), pores)
    m["mangue"] = (taches(melange(melange("#7d9a35", "#d99a2b", np.clip(X * .6 + g * .7, 0, 1)), "#b8402a", np.clip(g * 2 - 1.1, 0, 1)), "#4a3a1c", .8, .05, base=20), f * .1)
    m["avocat"] = (melange("#2f4a1f", "#5f7a34", bruit(octaves=3, base=24)), pores * .8)
    tom = melange("#b5261a", "#d6502a", np.clip(g * 1.5 - .5, 0, 1))
    m["tomate"] = (np.where((Y < .10)[..., None], hexa("#4d7a33"), tom), g * .1)
    m["safou"] = (melange("#2b1a35", "#6a4468", np.clip(f * 1.3 - .5, 0, 1)), f * .1)
    m["arachide"] = (melange("#8f6a42", "#d3b283", np.clip(.5 + .5 * np.sin(X * 60) * np.sin(Y * 90) * .8 + (f - .5) * .5, 0, 1)), .5 + .5 * np.sin(X * 60) * np.sin(Y * 90))

    def cosses(d, n):
        r2 = np.random.default_rng(31)
        for _ in range(2600):
            x, y, a = r2.uniform(0, n), r2.uniform(0, n), r2.uniform(0, 3.14)
            t = ["#c9a877", "#b8935f", "#d9bd90", "#a88353", "#cfae7d"][r2.integers(5)]
            for s in (-1, 1):       # deux bosses par cosse, avec une ombre
                cx, cy = x + s * math.cos(a) * n * .011, y + s * math.sin(a) * n * .011
                d.ellipse([cx - n * .011, cy - n * .009, cx + n * .013, cy + n * .014], fill="#6b4c2c")
            for s in (-1, 1):
                cx, cy = x + s * math.cos(a) * n * .011, y + s * math.sin(a) * n * .011
                d.ellipse([cx - n * .010, cy - n * .010, cx + n * .010, cy + n * .010], fill=t)
    c = dessin("#5a3f25", cosses); m["cosses"] = (c, c.mean(2))
    grains = np.clip(np.sin((X * 14 % 1) * np.pi) * np.sin((Y * 26 % 1) * np.pi) * 1.5, 0, 1)
    m["mais"] = (melange("#9c6a14", "#efc548", grains), grains)
    ec = bruit(octaves=6, base=4, etire=(1, 5))
    m["manioc"] = (melange("#3f2a1c", "#86664a", ec), ec)
    for k in "abcd":
        m["wax_" + k] = (wax(k) * (.92 + .08 * tresse[..., None]), plis * .5)
    feu = bruit(octaves=5, base=9)
    m["braise"] = (melange(melange("#121010", "#6e6861", np.clip(f * 1.8 - .7, 0, 1)), "#e0530f", np.clip((feu - .66) / .1, 0, 1)), feu)
    m["beignet"] = (melange("#7a3d12", "#cf8a3a", np.clip(g * .7 + f * .4, 0, 1)), f)

    def journal(d, n):
        r2 = np.random.default_rng(3)
        for col in range(3):
            y = .05
            while y < .95:
                x0 = .04 + col * .32
                if r2.random() < .06:
                    d.rectangle([x0 * n, y * n, (x0 + .28) * n, (y + .1) * n], fill="#8b8a86"); y += .13; continue
                d.rectangle([x0 * n, y * n, (x0 + .28 * r2.uniform(.75, 1)) * n, (y + .006) * n], fill="#55534f"); y += .016
    m["journal"] = (dessin("#dedacb", journal), plis)
    m["carton"] = (melange("#a07a4e", "#b99466", f), .5 + .5 * np.sin(X * 2 * np.pi * 40))
    m["toile"] = (taches(np.ones((C, C, 3)) * (.86 + .04 * tresse[..., None] + .10 * plis[..., None]), "#9c8a70", .55, .9, base=4), plis * .6 + tresse * .02)
    m["rouille"] = (taches(melange("#3d3632", "#5b4a3e", f), "#8a4a22", .55, .25, base=5), f)
    m["jute"] = (melange("#7d6442", "#c4aa7c", tresse * .7 + f * .3), tresse)
    eu, ev = (X * 8 + Y * 6) % 1 - .5, (X * 8 - Y * 6) % 1 - .5
    ecaille = np.clip(1 - 2.1 * np.maximum(abs(eu), abs(ev)), 0, 1)
    m["ananas"] = (melange("#4a3a14", "#c98f27", np.clip(ecaille * 1.6, 0, 1)), ecaille)

    def coques(d, n):
        r2 = np.random.default_rng(8)
        teintes = ["#22252b", "#a83246", "#2d5f9e", "#d8c7a0", "#3c7a5a", "#c98a2b", "#6b4a8a", "#d9d9d6"]
        for i in range(6):
            for j in range(4):
                x, y = (i + .12) * n / 6, (j + .1) * n / 4
                d.rounded_rectangle([x, y, x + n * .125, y + n * .2], n * .016, fill=teintes[r2.integers(8)], outline="#efefec", width=int(n * .005))
                d.rounded_rectangle([x + n * .012, y + n * .012, x + n * .055, y + n * .05], n * .01, fill="#111418")
    m["coques"] = (dessin("#8f959a", coques), np.zeros((C, C)))
    m["piment"] = (melange("#a81a14", "#d9571c", np.clip(g * 2 - 1, 0, 1)), g * .1)
    m["jean"] = (melange("#22344f", "#57718f", np.clip(tresse * .35 + g * .6, 0, 1)), plis + tresse * .2)

    def livres(d, n):
        r2 = np.random.default_rng(12)
        for i in range(4):
            for j in range(3):
                x, y = (i + .06) * n / 4, (j + .05) * n / 3
                c = ["#2c5d86", "#a5372c", "#d6b24a", "#3f6f4a", "#7d4a70", "#dcd6c4"][r2.integers(6)]
                d.rectangle([x, y, x + n * .22, y + n * .3], fill=c, outline="#2a2420", width=int(n * .003))
                d.rectangle([x + n * .02, y + n * .04, x + n * .2, y + n * .06], fill="#f0ead8")
                d.rectangle([x + n * .02, y + n * .075, x + n * .14, y + n * .085], fill="#f0ead8")
                d.ellipse([x + n * .06, y + n * .13, x + n * .16, y + n * .23], fill=["#e4c26a", "#33302c"][r2.integers(2)])
    m["livres"] = (dessin("#5a4a3a", livres), np.zeros((C, C)))
    m["papaye"] = (melange("#5f8436", "#dd9a2c", np.clip(X * .8 + g * .6 - .2, 0, 1)), f * .1)
    m["oignon"] = (melange("#7a2f45", "#c08a7a", bruit(octaves=5, base=4, etire=(6, 1))), f * .1)
    bandes = ((X * 12).astype(int) % 2).astype(float)
    m["tissu_raye"] = (melange("#e6e2d8", "#9a9fa8", bandes), plis)
    carreaux = (((X * 8).astype(int) % 2) + ((Y * 8).astype(int) % 2)) / 2.0
    m["tissu_carreaux"] = (melange("#e2ddd0", "#7e8590", carreaux), plis)
    m["metal"] = (np.ones((C, C, 3)) * (.75 + .25 * bruit(octaves=6, base=4, etire=(1, 10))[..., None]), f * .2)
    nerv = np.clip(1 - abs((X * 10 + abs(Y - .5) * 8) % 1 - .5) * 3, 0, 1)
    m["feuille"] = (melange("#2f5a28", "#6d9440", nerv * .5 + g * .5), nerv)
    m["savon"] = (melange("#d8d2c0", "#8fb6c4", ((X * 5).astype(int) % 2) * .8), f * .1)
    return m


# --- Enseignes -----------------------------------------------------------------

def police(nom, taille, gras=700):
    p = ImageFont.truetype(str(POLICES / nom), int(taille))
    try:
        axes = p.get_variation_axes()
        if axes:
            p.set_variation_by_axes([min(a["maximum"], gras) if "eight" in str(a["name"]) else a["default"] for a in axes])
    except OSError:
        pass
    return p


def ecrire(d, texte, x, y, large, haut, couleur, ombre=None, nom="Ojuju.ttf", gras=800):
    t = haut
    while t > 8:
        p = police(nom, t, gras); b = d.textbbox((0, 0), texte, font=p)
        if b[2] - b[0] <= large and b[3] - b[1] <= haut:
            break
        t *= .95
    px, py = x + (large - (b[2] - b[0])) / 2 - b[0], y + (haut - (b[3] - b[1])) / 2 - b[1]
    if ombre:
        o = max(2, t * .055)
        d.text((px + o, py + o), texte, font=p, fill=ombre)
    d.text((px, py), texte, font=p, fill=couleur)


def motif(d, genre, x, y, s, c1, c2):
    """Petits dessins naïfs au pinceau, comme sur les enseignes peintes."""
    if genre == "tresses":
        d.ellipse([x + .28 * s, y + .12 * s, x + .74 * s, y + .66 * s], fill="#5a3422")
        d.polygon([(x + .42 * s, y + .6 * s), (x + .62 * s, y + .6 * s), (x + .7 * s, y + .95 * s), (x + .34 * s, y + .95 * s)], fill="#5a3422")
        d.pieslice([x + .24 * s, y + .04 * s, x + .78 * s, y + .62 * s], 175, 365, fill="#15100e")
        for i in range(6):
            a = x + (.25 + .03 * i) * s if i < 3 else x + (.62 + .05 * (i - 2)) * s
            for k in range(9):
                r = .026 * s
                d.ellipse([a - r, y + (.3 + k * .065) * s - r, a + r, y + (.3 + k * .065) * s + r], fill="#15100e")
        d.arc([x + .42 * s, y + .44 * s, x + .6 * s, y + .56 * s], 20, 160, fill="#b8433d", width=max(2, int(s * .025)))
        for e in (.42, .56):
            d.ellipse([x + e * s, y + .36 * s, x + (e + .05) * s, y + .40 * s], fill="#f1ece0")
    elif genre == "chaussure":
        d.polygon([(x + .1 * s, y + .3 * s), (x + .36 * s, y + .3 * s), (x + .5 * s, y + .5 * s), (x + .86 * s, y + .62 * s), (x + .9 * s, y + .74 * s), (x + .1 * s, y + .74 * s)], fill=c1)
        d.rectangle([x + .08 * s, y + .74 * s, x + .92 * s, y + .8 * s], fill=c2)
        for i in range(3):
            d.line([(x + (.38 + i * .06) * s, y + (.38 + i * .05) * s), (x + (.46 + i * .06) * s, y + (.33 + i * .05) * s)], fill=c2, width=max(2, int(s * .02)))
    elif genre == "ciseaux":
        w = max(3, int(s * .05))
        d.line([(x + .2 * s, y + .15 * s), (x + .66 * s, y + .68 * s)], fill=c1, width=w)
        d.line([(x + .8 * s, y + .15 * s), (x + .34 * s, y + .68 * s)], fill=c1, width=w)
        for e in (.26, .72):
            d.ellipse([x + (e - .12) * s, y + .66 * s, x + (e + .12) * s, y + .9 * s], outline=c2, width=w)
    elif genre == "poisson":
        d.ellipse([x + .08 * s, y + .3 * s, x + .74 * s, y + .7 * s], fill=c1)
        d.polygon([(x + .68 * s, y + .5 * s), (x + .94 * s, y + .28 * s), (x + .94 * s, y + .72 * s)], fill=c1)
        d.ellipse([x + .18 * s, y + .42 * s, x + .25 * s, y + .49 * s], fill=c2)
        for i in range(4):
            d.arc([x + (.26 + i * .1) * s, y + .36 * s, x + (.4 + i * .1) * s, y + .64 * s], 270, 90, fill=c2, width=max(2, int(s * .015)))
    elif genre == "marmite":
        d.pieslice([x + .15 * s, y + .1 * s, x + .85 * s, y + .85 * s], 0, 180, fill=c2)
        for i in range(5):
            d.ellipse([x + (.18 + i * .13) * s, y + .32 * s, x + (.32 + i * .13) * s, y + .46 * s], fill="#c98233")
        d.rectangle([x + .1 * s, y + .46 * s, x + .9 * s, y + .51 * s], fill=c2)
    elif genre == "telephone":
        d.rounded_rectangle([x + .3 * s, y + .08 * s, x + .7 * s, y + .92 * s], s * .06, fill=c2)
        d.rectangle([x + .34 * s, y + .17 * s, x + .66 * s, y + .78 * s], fill=c1)


# nom : (x, y, large, haut) dans la moitié droite, fond, lignes, dessin
ENSEIGNES = {
    "kiosque_haut": ((0, 0, 1024, 200), "#0f6f8a", [("MoniSawa", .10, .56, "#f6e9c8", "#053443"), ("Envoyer et retirer de l'argent", .68, .24, "#f3b13c", None)], None),
    "kiosque_bas": ((0, 200, 512, 512), "#0f6f8a", [("CRÉDIT", .12, .22, "#f3b13c", "#053443"), ("de communication", .37, .13, "#f6e9c8", None), ("Dépôt et retrait", .60, .12, "#f6e9c8", None), ("ICI", .76, .16, "#f3b13c", None)], None),
    "coiffure": ((0, 712, 512, 640), "#e7dcc0", [("COIFFURE", .04, .15, "#a32a2a", "#e3b23c"), ("Mireille", .20, .13, "#1f3f77", None), ("Tresses · Nattes · Tissage", .86, .09, "#1f3f77", None)], ("tresses", .24, .33, .52, 0, 0)),
    "cordonnerie": ((512, 200, 512, 384), "#d8a93a", [("CORDONNERIE", .06, .22, "#22201d", "#f0d58a"), ("du Carrefour", .28, .15, "#8c1f1c", None), ("Couture, collage, cirage", .83, .11, "#22201d", None)], ("chaussure", .33, .38, .36, "#4a2a1a", "#1a1412")),
    "couture": ((512, 584, 512, 384), "#f0ebdf", [("ÉLÉGANCE COUTURE", .06, .20, "#5b2368", "#d9b6df"), ("Hommes · Dames · Enfants", .28, .11, "#22201d", None), ("Retouches rapides", .84, .11, "#b0341f", None)], ("ciseaux", .34, .40, .40, "#5a6068", "#b0341f")),
    "beignets": ((512, 968, 512, 384), "#b8322a", [("CHEZ TANTE ROSE", .06, .20, "#f7ecd0", "#4a0f0c"), ("Beignets · Haricots · Bouillie", .30, .12, "#f5cb4e", None), ("Tous les matins", .84, .11, "#f7ecd0", None)], ("marmite", .34, .42, .40, "#f5cb4e", "#1d1512")),
    "telephones": ((0, 1352, 512, 384), "#1f4f8f", [("DOCTEUR PHONE", .06, .20, "#f5f1e4", "#0c2347"), ("Écrans · Batteries · Chargeurs", .29, .11, "#f3c33b", None), ("Réparation sur place", .84, .11, "#f5f1e4", None)], ("telephone", .36, .41, .40, "#9fd0e0", "#0c1220")),
    "poisson": ((512, 1352, 512, 384), "#17523a", [("POISSON BRAISÉ", .06, .21, "#f7ecd0", "#0a2a1d"), ("Bâton · Miondo · Plantain", .30, .12, "#f3b13c", None), ("Le soir, dès 18 heures", .84, .11, "#f7ecd0", None)], ("poisson", .32, .40, .42, "#c9ced0", "#1b2422")),
    "photocopie": ((0, 1736, 512, 312), "#f2efe6", [("PHOTOCOPIE", .08, .32, "#b0241f", None), ("Saisie · Impression · Reliure", .48, .17, "#1f3f77", None), ("Au fond du couloir", .74, .15, "#22201d", None)], None),
    "defense": ((512, 1736, 512, 312), None, [("DÉFENSE D'URINER", .14, .30, "#a3221c", None), ("et de jeter les ordures ici", .52, .19, "#a3221c", None)], None),
}


def enseignes():
    im = Image.new("RGB", (1024, 2048), "#c9bfa6")
    haut = np.zeros((2048, 1024))
    for nom, (r, fond, lignes, dess) in ENSEIGNES.items():
        x, y, l, h = r; s = 2
        p = Image.new("RGB", (l * s, h * s), fond or "#cdbf9f"); d = ImageDraw.Draw(p)
        if fond and not nom.startswith("kiosque"):
            d.rectangle([l * s * .018, l * s * .018, l * s * .982, h * s - l * s * .018], outline=lignes[0][3], width=int(l * s * .008))
        for texte, ty, th, coul, ombre in lignes:
            ecrire(d, texte, l * s * .06, ty * h * s, l * s * .88, th * h * s, coul, ombre)
        if dess:
            g, dx, dy, ds, c1, c2 = dess
            motif(d, g, dx * l * s, dy * h * s, ds * l * s * (h / l if h < l else 1) * (1.05), c1, c2)
        p = p.resize((l, h), Image.LANCZOS)
        a = np.asarray(p) / 255.0
        # Main du peintre : bords légèrement irréguliers, puis usure et poussière.
        n1 = np.asarray(Image.fromarray(bruit(256, 3, 10).astype(np.float32)).resize((l, h), Image.BICUBIC))
        n2 = np.asarray(Image.fromarray(bruit(256, 5, 16).astype(np.float32)).resize((l, h), Image.BICUBIC))
        yy, xx = np.mgrid[0:h, 0:l]
        a = a[np.clip((yy + (n1 - .5) * 5).astype(int), 0, h - 1), np.clip((xx + (n2 - .5) * 4).astype(int), 0, l - 1)]
        a = a * (.86 + .14 * n1[..., None]) + .02
        bord = np.minimum(np.minimum(xx, l - xx), np.minimum(yy, h - yy)) / 60.0
        ecaille = np.clip((n2 - (.90 if nom.startswith("kiosque") else .80) + .14 * np.clip(1 - bord, 0, 1)) / .03, 0, 1)
        a = a * (1 - ecaille[..., None] * .85) + hexa("#8b8577") * ecaille[..., None] * .85
        bas = np.clip((yy / h - .72) / .28, 0, 1) * n2 * .45
        a = a * (1 - bas[..., None]) + hexa("#7a5a3c") * bas[..., None]
        im.paste(Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)), (x, y))
        haut[y:y + h, x:x + l] = -ecaille * .5 + n1 * .15
    return np.asarray(im) / 255.0, haut


def normales(h, force):
    dx = np.roll(h, -1, 1) - np.roll(h, 1, 1); dy = np.roll(h, -1, 0) - np.roll(h, 1, 0)
    n = np.dstack([-dx * force, dy * force, np.ones_like(h)])   # vert vers le haut, usage OpenGL
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    return n * .5 + .5


def main():
    coul = np.ones((2048, 4096 // 2 + 1024, 3)) * .5
    norm = np.ones_like(coul) * [.5, .5, 1]
    rects = {}
    L = coul.shape[1]
    m = matieres()
    for i, nom in enumerate(NOMS):
        x, y = i % 8 * C, i // 8 * C
        c, h = m[nom]
        coul[y:y + C, x:x + C] = np.clip(c, 0, 1); norm[y:y + C, x:x + C] = normales(h, 1.3)
        rects[nom] = [(x + 5) / L, (y + 5) / 2048, (C - 10) / L, (C - 10) / 2048]
    e, h = enseignes()
    coul[:, 2048:] = e; norm[:, 2048:] = normales(h, 1.0)
    for nom, (r, *_ ) in ENSEIGNES.items():
        rects[nom] = [(2048 + r[0] + 2) / L, (r[1] + 2) / 2048, (r[2] - 4) / L, (r[3] - 4) / 2048]
    for nom, a, q in (("couleur", coul, 90), ("normale", norm, 90)):
        Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)).save(SORTIE / f"atlas_{nom}.webp", quality=q, method=5)
    # Pagnes des vendeuses : mêmes motifs, plusieurs fonds, raccordables.
    (SORTIE / "pagnes").mkdir(exist_ok=True)
    for i, (g, fond) in enumerate([("a", None), ("b", None), ("c", None), ("d", None), ("a", "#7c2a20"), ("b", "#1d5f66"), ("d", "#23407a"), ("c", "#8a4b12")]):
        im = Image.fromarray((np.clip(wax(g, fond), 0, 1) * 255).astype(np.uint8))
        im.save(SORTIE / f"pagnes/pagne_{i}.webp", quality=92, method=5)
    (Path(__file__).parent / "atlas.json").write_text(json.dumps(rects, indent=1) + "\n")


if __name__ == "__main__":
    main()
