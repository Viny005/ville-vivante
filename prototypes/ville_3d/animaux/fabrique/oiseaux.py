"""Poule de quartier et milan noir : corps sculpté, puis vraies plumes posées une à une."""
import numpy as np
from volume import Sculpture, plume

OS_POULE = ["corps", "cou", "gorge", "tete", "queue", "aile_g", "aile_d"]
for _c in ("g", "d"):
    OS_POULE += [f"cuisse_{_c}", f"jambe_{_c}", f"canon_{_c}", f"pied_{_c}"]
POULE = dict(
    corps=(0, 0, .205), cou=(.085, 0, .235), gorge=(.105, 0, .285), tete=(.108, 0, .338), queue=(-.105, 0, .235), aile=(.045, .058, .240),
    patte=[(.0, .036, .175), (.022, .044, .130), (-.022, .042, .088), (-.002, .042, .016), (.040, .042, .006)])


def poule():
    j = POULE
    s = Sculpture(OS_POULE, .0022)
    s.oeuf("corps", (.005, 0, .200), (.108, .064, .066), .03, tangage=10)
    s.oeuf("corps", (.055, 0, .200), (.058, .056, .062), .03)
    s.boudin("queue", (-.070, 0, .215), (-.125, 0, .255), .042, .018, .03, large=1.0)
    s.corde([("cou", (.062, 0, .222)), ("cou", (.092, 0, .262)), ("gorge", (.104, 0, .300)), ("tete", (.110, 0, .336))], [.047, .034, .0235, .0185], fondu=.03)
    s.oeuf("tete", (.119, 0, .345), (.0205, .0150, .0160), .008)
    s.boudin("tete", (.133, 0, .345), (.156, 0, .338), .0068, .0012, .006, large=.8, role=3)      # bec
    s.boudin("tete", (.133, 0, .339), (.149, 0, .334), .0045, .0012, .003, large=.8, role=3)
    for i, (x, z, r) in enumerate([(.137, .358, .0050), (.129, .3645, .0068), (.119, .3665, .0074), (.109, .3640, .0066), (.101, .3580, .0050)]):
        s.oeuf("tete", (x, 0, z), (.0042, .0022, r + .001), .003, role=4)                       # crête
    s.oeuf("tete", (.118, 0, .357), (.021, .0024, .0050), .003, role=4)
    s.paire("oeuf", "tete", (.134, .0055, .3255), (.0050, .0024, .0098), .004, role=4)           # barbillons
    s.paire("oeuf", "tete", (.126, .0118, .3440), (.0090, .0040, .0080), .003, role=4)           # joue nue
    s.paire("oeuf", "aile", (-.005, .058, .213), (.082, .014, .040), .012, tangage=12)
    p = j["patte"]
    s.paire("oeuf", "cuisse", (.008, .036, .160), (.030, .021, .034), .02, tangage=20)
    s.paire("boudin", "jambe", p[1], p[2], .0175, .0072, .012)
    s.paire("boudin", "canon", p[2], p[3], .0052, .0048, .004, role=3)
    for dx, dy in ((.045, 0), (.034, .025), (.034, -.025), (-.018, -.004)):
        a = np.array(p[3]) + (0, 0, -.006)
        b = a + (dx, dy, -.0035)
        s.paire("boudin", "pied", a, a * .4 + b * .6 + (0, 0, .001), .0043, .0034, .003, role=3)
        s.paire("boudin", "pied", a * .4 + b * .6 + (0, 0, .001), b, .0034, .0010, .002, role=3)
    yeux = [dict(os="tete", c=(.1275, .0128, .3475), r=.0036, vers=(.15, .98, .08))]
    return s, j, yeux


def semer(v, t, n, ou, pas, graine=3):
    """Points espacés de « pas » sur la peau, là où ou(point) est vrai."""
    rng = np.random.default_rng(graine)
    a, b, c = v[t[:, 0]], v[t[:, 1]], v[t[:, 2]]
    aire = np.linalg.norm(np.cross(b - a, c - a), axis=1)
    k = rng.choice(len(t), 9000, p=aire / aire.sum())
    r = np.sqrt(rng.random((9000, 1)))
    q = rng.random((9000, 1))
    p = a[k] * (1 - r) + b[k] * r * (1 - q) + c[k] * r * q
    m = n[t[k, 0]]
    garde = []
    pris = np.zeros((0, 3))
    for i in range(len(p)):
        if ou(p[i]) and (len(pris) == 0 or np.min(np.sum((pris - p[i]) ** 2, 1)) > pas(p[i]) ** 2):
            garde.append(i)
            pris = np.vstack([pris, p[i]])
    return p[garde], m[garde]


def sortir(s, morceau, garde=.0012):
    """Repousse une plume hors du corps, en éventail léger vers la pointe."""
    p, f, n, uv = morceau
    d = s.ecart(p)
    voulu = garde + .0035 * uv[:, 1] * (1 - .35 * np.abs(uv[:, 0]))
    return p + n * np.maximum(voulu - d, 0)[:, None], f, n, uv


def plumes_poule(v, t, n, s):
    """Rend une liste de (points, faces, normales, uv, os, zone, hasard)."""
    r = []
    rng = np.random.default_rng(5)

    def nue(p):
        return p[2] < .135 or p[0] > .1325 or (p[2] > .3565) or (p[0] > .120 and abs(p[1]) > .0095 and p[2] > .318) or (p[2] > .333 and p[0] > .127)

    def pas(p):
        return .0052 if p[2] > .30 else .0070 if p[2] > .255 and p[0] > .05 else .0092

    for p, m in zip(*semer(v, t, n, lambda p: not nue(p), pas)):
        cou = np.clip((p[2] - .250) / .04, 0, 1) if p[0] > .04 else 0
        sens = np.array([-1, 0, -.18]) * (1 - cou) + np.array([-.35, 0, -1]) * cou
        if p[2] < .165:
            sens = np.array([-.55, 0, -.8])
        sens = sens - m * (sens @ m) * .93
        long = .018 if p[2] > .325 else .032 if cou > .3 else .031
        larg = long * (.26 if cou > .3 else .50)
        zone = 1 if cou > .3 else 2 if abs(p[1]) > .054 and p[2] > .185 else 0
        os = "tete" if p[2] > .325 else "gorge" if p[2] > .285 and p[0] > .06 else "cou" if cou > .2 else None
        r.append((*sortir(s, plume(p + m * .0005, sens + m * .08, m, long * rng.uniform(.85, 1.15), larg, .08, .22)), os, zone, rng.random()))
    for q, cote in ((1, "_g"), (-1, "_d")):
        # Aile pliée : couvertures puis rémiges serrées, pointe vers l'arrière.
        for rang, (nb, x0, z0, long, larg, ecart) in enumerate([(8, .020, .188, .098, .019, .0745), (8, .030, .206, .060, .021, .0775), (7, .042, .224, .044, .022, .0765)]):
            for i in range(nb):
                f = i / (nb - 1)
                base = np.array([x0 - f * .052, q * (ecart - .004 * f), z0 + f * .030])
                sens = np.array([-1, -q * .10, -.16 + .16 * f])
                r.append((*plume(base, sens, (0, q, .28), long * (1 - .18 * f), larg, .03, .25), "aile" + cote, 3 if rang == 0 else 2, rng.random()))
        # Queue en toit, les plus longues au centre.
        for i in range(8):
            f = i / 7
            base = np.array([-.108, q * (.004 + .011 * f), .252 - .012 * f])
            sens = np.array([-.72 - .12 * f, q * (.05 + .16 * f), .74 - .42 * f])
            r.append((*plume(base, sens, (.6, q * (1.0), .5), .108 - .034 * f, .024, .10, .2), "queue", 4, rng.random()))
    return r


OS_MILAN = ["corps", "tete", "queue"]
for _c in ("g", "d"):
    OS_MILAN += [f"bras_{_c}", f"avant_{_c}", f"main_{_c}"]
MILAN = dict(corps=(0, 0, 0), tete=(.165, 0, .012), queue=(-.150, 0, .004), bras=(.070, .040, .018), avant=(.035, .200, .022), main=(.095, .375, .022), bout=(.030, .520, .020))


def milan():
    j = MILAN
    s = Sculpture(OS_MILAN, .003)
    s.oeuf("corps", (.030, 0, 0), (.135, .052, .050), .03, tangage=3)
    s.boudin("corps", (-.06, 0, .002), (-.170, 0, .006), .040, .020, .03)
    s.boudin("corps", (.110, 0, .004), (.180, 0, .012), .040, .027, .03)
    s.oeuf("tete", (.198, 0, .014), (.034, .025, .025), .015)
    s.boudin("tete", (.222, 0, .013), (.240, 0, .009), .0095, .0065, .006, large=.8, role=3)
    s.boudin("tete", (.240, 0, .009), (.248, 0, -.004), .0065, .0015, .004, large=.8, role=3)
    for a, b, ra, rb, o in ((j["bras"], j["avant"], .024, .016, "bras"), (j["avant"], j["main"], .016, .011, "avant"), (j["main"], j["bout"], .011, .004, "main")):
        s.paire("boudin", o, a, b, ra, rb, .015)
    s.paire("oeuf", "corps", (-.075, .020, -.036), (.034, .012, .010), .012)      # serres repliées
    yeux = [dict(os="tete", c=(.208, .0205, .020), r=.0052, vers=(.35, .92, .1))]
    return s, j, yeux


def plumes_milan(v, t, n, s):
    r = []
    rng = np.random.default_rng(9)
    j = {k: np.array(q, float) for k, q in MILAN.items()}

    def pas(p):
        return .011 if p[0] > .14 else .019

    for p, m in zip(*semer(v, t, n, lambda p: p[0] < .218 and abs(p[1]) < .062, pas)):
        sens = np.array([-1, 0, 0]) - m * (m[0] * -1) * .95
        long = .026 if p[0] > .14 else .050
        r.append((*sortir(s, plume(p, sens + m * .05, m, long, long * .5, .06, .2)), "tete" if p[0] > .165 else "queue" if p[0] < -.15 else "corps", 0, rng.random()))
    for q, cote in ((1, "_g"), (-1, "_d")):
        def mir(p):
            return np.array(p, float) * (1, q, 1)
        # Rémiges primaires, digitées.
        for i in range(10):
            f = i / 9
            base = j["main"] * (1 - f) + j["bout"] * f + (-.006, 0, 0)
            angle = np.radians(98 - 78 * f ** 1.15)
            sens = np.array([-np.sin(angle), np.cos(angle), 0])
            long = .225 + .135 * np.sin(np.pi * (.18 + .62 * f))
            r.append((*plume(mir(base) - (0, 0, .001 * i), mir(sens), (0, 0, 1), long, .046 - .012 * f, -.05, .10, pointe=.60, crans=6), "main" + cote, 3, rng.random()))
        # Secondaires puis tertiaires.
        for i in range(15):
            f = i / 14
            base = j["main"] * (1 - f) + j["avant"] * f if f < .68 else j["avant"] * (1 - (f - .68) / .32) + (j["bras"] + (-.02, .02, 0)) * ((f - .68) / .32)
            if f < .68:
                base = j["main"] * (1 - f / .68) + j["avant"] * (f / .68)
            sens = np.array([-1, .14 * (1 - f) - .02, 0])
            r.append((*plume(mir(base) + (-.004, 0, .002), mir(sens), (0, 0, 1), .178 + .02 * f, .036, -.02, .12, pointe=.8), ("avant" if f < .68 else "bras") + cote, 4, rng.random()))
        # Couvertures, dessus et dessous.
        for face in (1, -1):
            for rang, (long, avance) in enumerate([(.092, -.006), (.066, .004), (.045, .012)]):
                nb = 20
                for i in range(nb):
                    f = i / (nb - 1)
                    pts = [j["bras"] + (.012, 0, 0), j["avant"] + (.028, 0, 0), j["main"] + (.006, 0, 0), j["bout"]]
                    k = min(int(f * 3), 2)
                    g = f * 3 - k
                    base = pts[k] * (1 - g) + pts[k + 1] * g + (avance, 0, face * (.006 + .004 * rang) * (1 - .6 * f))
                    sens = np.array([-1, .15 + .75 * max(0, f - .66) * 3, -face * .06])
                    r.append((*plume(mir(base), mir(sens), (0, 0, face), long * (1 - .25 * f), .034, .03, .15), ["bras", "avant", "main"][k] + cote, 1 if face > 0 else 2, rng.random()))
        # Queue fourchue.
        for i in range(6):
            f = i / 5
            sens = np.array([-1, .03 + .34 * f, 0])
            r.append((*plume((-.150, q * (.004 + .013 * f), .004 - .0012 * i), sens * (1, q, 1), (0, 0, 1), .205 + .050 * f, .036, -.01, .08, pointe=.86), "queue", 5, rng.random()))
    return r
