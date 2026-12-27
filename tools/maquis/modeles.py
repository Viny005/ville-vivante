"""Mobilier du maquis d'Akwa. Modèles originaux, même atlas que le marché.

Repère : mètres, rue du côté +Z, X en travers du passage, origine au sol à l'entrée.
Usage : pip install bpy numpy ; python3 tools/maquis/modeles.py [nom ...]
"""
import math, sys
from pathlib import Path
import numpy as np

ICI = Path(__file__).resolve().parent
sys.path.insert(0, str(ICI.parent / "marche"))
import etals  # noqa: E402
from etals import Etal, pose  # noqa: E402

etals.SORTIE = ICI.parents[1] / "prototypes/ville_3d/maquis/modeles"
BLANC, BLEU, VERT, ROUGE = "#dedcd2", "#2c5f9a", "#2f6d4c", "#a5382f"


def chaise(e, M, teinte):
    """Chaise empilable en plastique ; dossier vers -Z, assise à 45 cm."""
    G = np.array([[(x, .445 - .016 * math.cos(x * 6.5) + .02 * abs(z / .2) ** 3, z) for z in np.linspace(-.21, .22, 6)] for x in np.linspace(-.22, .22, 7)])
    e.surface(G, "uni", M, teinte, .42, (0, -5, 0))
    e.surface(G - [0, .018, 0], "uni", M, teinte, .5, (0, 5, 0))
    e.bloc(.44, .035, .02, "uni", M @ pose(0, .425, .215), teinte, .42)
    for s in (-1, 1):
        for z, zb in ((.18, .23), (-.18, -.25)):
            e.bloc(.045, .44, .035, "uni", M @ pose(s * .215, .22, (z + zb) / 2, rx=math.degrees(math.atan2(z - zb, .44))), teinte, .42)
        e.bloc(.045, .025, .40, "uni", M @ pose(s * .245, .65, -.02), teinte, .42)
        e.bloc(.04, .22, .035, "uni", M @ pose(s * .24, .545, .16), teinte, .42)
        e.bloc(.045, .44, .025, "uni", M @ pose(s * .205, .645, -.245, rx=-9), teinte, .42)
    for i in range(5):
        e.bloc(.040, .34, .012, "uni", M @ pose(-.13 + i * .065, .64, -.245, rx=-9), teinte, .42)
    e.bloc(.44, .075, .022, "uni", M @ pose(0, .845, -.278, rx=-9), teinte, .42)


def bouteille(e, M, verre="#4a2a10", vide=False):
    """Bouteille de 65 cl, étiquette unie sans marque."""
    e.tour([(0, 0), (.036, .002), (.037, .16), (.030, .19), (.0145, .235), (.0135, .272)], "uni", M, verre, .10, 10)
    e.tour([(.0375, .055), (.0375, .125)], "uni", M, "#cfc6a4", .7, 10)
    if not vide:
        e.tour([(.0155, .262), (.0155, .276), (0, .277)], "uni", M, "#b59a4a", .35, 8)


def verre(e, M):
    e.tour([(.026, .002), (.034, .10)], "uni", M, "#a9b7b4", .08, 10, True)
    e.tour([(0, .072), (.031, .072)], "uni", M, "#b9791f", .15, 10)


def poisson(e, M, L=.27, braise=True):
    """Poisson entier : corps ovale entaillé, queue et nageoires."""
    t = np.linspace(0, 1, 9); r = np.array([.006, .030, .044, .048, .045, .036, .023, .011, .008]) * L / .27
    G = np.zeros((9, 9, 3))
    for i in range(9):
        for j in range(9):
            a = 2 * math.pi * j / 8
            G[i, j] = ((t[i] - .5) * L, math.sin(a) * r[i] * .42 + .018, math.cos(a) * r[i])
    c = e.teinter(.12) * ([.46, .27, .14] if braise else [.52, .56, .58])
    e.surface(G, "beignet" if braise else "uni", M, c, .38, (0, .018, 0))
    x = L * .5
    q = np.array([[(x - .012, .018, -.006), (x - .012, .018, .006)], [(x + .045, .02, -.040), (x + .045, .02, .040)]])
    e.surface(q, "uni", M, c * .5, .6, (0, -5, 0))
    for k in range(4):
        e.bloc(.004, .003, .052, "uni", M @ pose(-L * .2 + k * L * .13, .0375, 0, ry=18), "#1a0f08" if braise else "#6d7577", .6)
    e.boule(.004, "uni", M @ pose(-L * .40, .031, .012), 1, "#e8e2d2", .3, 5, 4)


def baton(e, M):
    """Bâton de manioc enveloppé de feuilles et ficelé."""
    e.boyau([(-.155, 0, 0), (-.15, 0, 0), (0, .004, 0), (.15, 0, 0), (.155, 0, 0)], [0, .015, .018, .015, 0], "feuille", M, "#c9b98a", .8, 7)
    for k in range(7):
        e.tour([(.0185, -.002), (.0185, .002)], "uni", M @ pose(-.12 + k * .04, .003, 0, rz=90), "#d8ceb0", .9, 6)


def assiette(e, M, avec="plantain"):
    e.plateau(M, .165, .022, "#e6e6df", "#2a4f96")
    poisson(e, M @ pose(0, .006, -.03, ry=e.r.uniform(-12, 12)))
    for i in range(5):
        if avec == "plantain":
            e.boyau([(-.028, 0, 0), (0, .006, 0), (.028, 0, 0)], [.008, .012, .008], "plantain_mur", M @ pose(-.07 + i * .034, .018, .075, ry=70 + e.r.uniform(-20, 20)), "#d9a050", .5, 6)
    if avec == "baton":
        baton(e, M @ pose(0, .026, .08, ry=4))
    e.tas("oignon", 1, .01, M @ pose(.105, .0, .04) @ pose(s=.55))


def table(nom, graine, teintes, garnir):
    """Table carrée et trois chaises, le long d'un mur situé côté +X."""
    e = Etal(graine); T, C = teintes
    e.bloc(.80, .022, .80, "uni", pose(0, .715, 0), T, .38)
    for s in (-1, 1):
        e.bloc(.80, .05, .02, "uni", pose(0, .685, s * .39), T, .42); e.bloc(.02, .05, .76, "uni", pose(s * .39, .685, 0), T, .42)
        for z in (-1, 1):
            e.bloc(.055, .70, .055, "uni", pose(s * .355, .35, z * .355, rx=z * -1.5, rz=s * 1.5), T, .42)
    chaise(e, pose(0, 0, -.75), C[0]); chaise(e, pose(0, 0, .75, ry=180), C[1]); chaise(e, pose(.74, 0, 0, ry=-90), C[2])
    garnir(e, pose(0, .727, 0)); e.ecrire(nom)


def garni_a(e, M):
    assiette(e, M @ pose(0, 0, -.22, ry=180), "plantain"); assiette(e, M @ pose(.03, 0, .22), "baton")
    for x, z, v in ((-.24, -.08, "#4a2a10"), (-.29, .05, "#4a2a10"), (.27, .02, "#1d4a2c")):
        bouteille(e, M @ pose(x, 0, z), v, True)
    for x, z in ((-.16, .06), (.17, -.06), (.29, -.13)):
        verre(e, M @ pose(x, 0, z))
    e.plateau(M @ pose(-.02, 0, 0), .045, .03, "#d9dfdd", "#a02c2c"); e.boule(.032, "piment", M @ pose(-.02, .018, 0), .4, "#d8562a", .5, 8, 4)


def garni_b(e, M):
    assiette(e, M @ pose(.05, 0, -.20, ry=170), "baton")
    for x, z, v in ((-.22, .02, "#1d4a2c"), (-.13, .13, "#4a2a10"), (.20, .10, "#4a2a10"), (.27, .17, "#4a2a10"), (-.27, .14, "#8f3a14")):
        bouteille(e, M @ pose(x, 0, z), v, True)
    for x, z in ((-.10, -.02), (.08, .20), (.28, -.02)):
        verre(e, M @ pose(x, 0, z))
    for i in range(6):
        e.tour([(.014, 0), (.0145, .005), (0, .006)], "uni", M @ pose(e.r.uniform(-.3, .3), 0, e.r.uniform(.24, .32)), "#b59a4a", .35, 7)


def gril():
    """Gril à charbon sur pieds, poissons entiers, table de préparation."""
    e = Etal(31); L, l = 1.15, .50
    e.bloc(L, .012, l, "rouille", pose(0, .60, 0), "#5a5552")
    for s in (-1, 1):
        e.bloc(L, .17, .012, "rouille", pose(0, .68, s * l / 2)); e.bloc(.012, .17, l, "rouille", pose(s * L / 2, .68, 0))
        for z in (-1, 1):
            e.barre((s * (L / 2 - .03), .62, z * .21), (s * (L / 2 + .01), 0, z * .25), .015, "rouille", "#a8a29c")
        e.barre((s * L / 2, .73, 0), (s * (L / 2 + .16), .75, 0), .012, "rouille", "#a8a29c")
    G = np.array([[(x, .645 + .018 * e.r.random(), z) for z in np.linspace(-l / 2, l / 2, 8)] for x in np.linspace(-L / 2, L / 2, 14)])
    e.surface(G, "braise", None, "#ffffff", 1.0, (0, -5, 0))
    for i in range(70):
        e.boule(.024, "braise", pose(e.r.uniform(-.53, .53), .672, e.r.uniform(-.21, .21), rx=e.r.uniform(0, 180), ry=e.r.uniform(0, 180)), .8, e.teinter(.3), 1.0, 5, 3)
    for z in np.linspace(-l / 2, l / 2, 15):
        e.barre((-L / 2 - .04, .772, z), (L / 2 + .04, .772, z), .0035, "metal", "#6f6e6a", .45, 4)
    for x in (-.55, 0, .55):
        e.barre((x, .766, -l / 2 - .02), (x, .766, l / 2 + .02), .005, "metal", "#6f6e6a", .45, 4)
    for i in range(7):
        poisson(e, pose(-.46 + i * .135, .772, .02 * (-1) ** i, ry=90 + e.r.uniform(-7, 7)), e.r.uniform(.29, .34))
    for i in range(5):
        e.banane("plantain_mur", pose(.51, .79, -.17 + i * .075, rx=90), .17, .018, .5)
    # Table de préparation : poissons frais, marinade, pinceau, carton pour éventer.
    M = pose(-1.0, 0, -.12, ry=90); e.table(.80, .68, .46, M)
    H = pose(-1.0, .68, -.12)
    e.plateau(H @ pose(0, 0, .18), .20, .07, "#dfe5e4", "#2a4f96")
    for i in range(5):
        poisson(e, H @ pose(-.02 + .01 * i, .015 + .018 * i, .18 + .012 * (i % 3 - 1), ry=80 + 9 * (i % 3)), .27, False)
    e.seau(H @ pose(.03, 0, -.13), .085, .10, "#d9d4c4", anse=False); e.boule(.075, "piment", H @ pose(.03, .075, -.13), .3, "#c9702a", .4, 10, 4)
    e.barre((-.93, .73, -.27), (-.84, .92, -.20), .006, "bois")
    e.bloc(.30, .006, .22, "carton", H @ pose(-.02, .012, -.30, ry=14, rx=2), "#ffffff", .9)
    e.bloc(.44, .30, .34, "jute", pose(-1.0, .15, .02, ry=10), "#4d463f", .95); e.boule(.21, "jute", pose(-1.0, .28, .02), .5, "#4d463f", .95, 12, 6)
    for i in range(24):
        e.boule(.028, "uni", pose(-1.0 + e.r.uniform(-.13, .13), .385 + e.r.uniform(-.03, .015), .02 + e.r.uniform(-.13, .13), rx=e.r.uniform(0, 90)), .8, "#191817", .9, 5, 3)
    e.ecrire("gril")


def casier(e, M, teinte, n=12):
    for s in (-1, 1):
        e.bloc(.42, .26, .012, "uni", M @ pose(0, .13, s * .15), teinte, .5); e.bloc(.012, .26, .30, "uni", M @ pose(s * .21, .13, 0), teinte, .5)
    e.bloc(.42, .012, .30, "uni", M @ pose(0, .008, 0), teinte, .5)
    for i in range(n):
        bouteille(e, M @ pose(-.155 + (i % 4) * .103, .015, -.095 + (i // 4) * .095), ["#4a2a10", "#1d4a2c"][int(e.r.random() > .7)])


def comptoir():
    """Comptoir peint sous un auvent de tôle, étagères, congélateur, casiers, enceinte."""
    e = Etal(32); mur = "#2f8f8a"
    # Façade du comptoir : planches peintes, client du côté +Z.
    for i in range(16):
        e.bloc(.148, .92, .025, "bois", pose(-1.125 + i * .15, .48, .28), ["#3f9d94", "#378f88"][i % 2], .6)
    e.bloc(2.52, .04, .52, "bois", pose(0, .97, .10), "#c9a77c", .4); e.bloc(2.4, .10, .012, "uni", pose(0, .07, .298), "#c9a03a", .6)
    for s in (-1, 1):
        e.bloc(.025, .92, .42, "bois", pose(s * 1.19, .48, .08), "#378f88", .6)
        e.bloc(.09, 2.55, .09, "bois", pose(s * 1.70, 1.275, .72), "#a08a70"); e.bloc(.09, 2.30, .09, "bois", pose(s * 1.70, 1.15, -1.0), "#a08a70")
    # Fond en contreplaqué peint, étagères de bouteilles.
    e.bloc(3.5, 2.25, .03, "bois", pose(0, 1.13, -1.05), "#58a79c", .75)
    for k in range(3):
        y = 1.15 + k * .38; e.bloc(2.1, .025, .20, "bois", pose(-.35, y, -.92), "#b99a76", .6)
        for i in range(17):
            if e.r.random() < .88:
                bouteille(e, pose(-1.30 + i * .118, y + .013, -.92 + e.r.uniform(-.02, .02)), ["#4a2a10", "#1d4a2c", "#4a2a10", "#a33a1c", "#c9c6b4"][int(e.r.integers(5))])
    e.bloc(1.05, .80, .58, "uni", pose(1.02, .42, -.70), "#d5d9d6", .35); e.bloc(1.07, .06, .60, "uni", pose(1.02, .85, -.70), "#e4e6e2", .3)
    casier(e, pose(-1.38, 0, -.55, ry=4), "#a5382f"); casier(e, pose(-1.37, .27, -.55, ry=-3), "#2c5f9a"); casier(e, pose(-1.38, .54, -.55, ry=2), "#a5382f", 7)
    casier(e, pose(1.56, 0, .30, ry=88), "#2f6d4c"); casier(e, pose(1.55, .27, .30, ry=93), "#a5382f")
    # Sur le comptoir : verres, bouteilles, cahier, savon.
    for i in range(5):
        e.tour([(.026, .002), (.034, .10)], "uni", pose(-1.02 + i * .085, .99, .10 + .05 * (i % 2)), "#a9b7b4", .1, 10, True)
    for x in (.30, .42):
        bouteille(e, pose(x, .99, .12), "#4a2a10")
    e.bloc(.16, .014, .22, "journal", pose(.80, .997, .10, ry=-14))
    # Enceinte sans marque : point de la musique.
    e.bloc(.40, .66, .34, "uni", pose(1.02, 1.21, -.72), "#17181a", .7)
    for y, r in ((1.10, .135), (1.39, .06)):
        e.tour([(0, 0), (r * .35, .012), (r * .9, .004), (r, .02)], "uni", pose(1.02, y, -.548, rx=90), "#303236", .6, 16, True)
    # Auvent de tôle ondulée.
    G = np.array([[(x, 2.62 - .16 * (.85 - z) + .014 * math.sin(x * 48), z) for z in (.98, .3, -.4, -1.15)] for x in np.linspace(-1.95, 1.95, 118)])
    e.surface(G, "rouille", None, "#c3c6c4", .6, (0, 9, 0))
    for z, y in ((.80, 2.58), (-1.0, 2.29)):
        e.bloc(3.8, .07, .05, "bois", pose(0, y - .05, z), "#a08a70")
    e.bloc(1.22, .05, .07, "uni", pose(-.3, 2.36, -.10), "#d9dad4", .5)
    e.ecrire("comptoir")


def tube():
    """Tube fluorescent du comptoir, allumé par la matière."""
    e = Etal(33); e.barre((-.88, 2.32, -.10), (.28, 2.32, -.10), .015, "uni", "#ffffff", .5, 8); e.ecrire("tube", False)


def fil():
    pts = [(-2.42, 3.15, -.9), (2.42, 3.05, -2.5), (-2.42, 3.05, -4.3), (2.42, 3.05, -6.1), (-2.42, 3.0, -7.8)]
    for a, b in zip(pts, pts[1:]):
        t = np.linspace(0, 1, 13)[:, None]; p = np.array(a) * (1 - t) + np.array(b) * t; p[:, 1] -= (4 * t * (1 - t))[:, 0] * .30
        yield p


def guirlande():
    """Fil et douilles, puis ampoules dans un second modèle."""
    e = Etal(34); a = Etal(35)
    for p in fil():
        e.boyau(p, [.006] * 13, "uni", None, "#191919", .6, 4)
        for i in (2, 5, 7, 10):
            x, y, z = p[i]
            e.tour([(.016, -.045), (.016, 0)], "uni", pose(x, y, z), "#1c1c1c", .5, 8); a.boule(.032, "uni", pose(x, y - .075, z), 1.2, "#ffffff", .4, 9, 7)
    e.ecrire("guirlande", False); a.ecrire("ampoules", False)


def enseigne():
    """Panneau peint sans texte ; le nom vient de F2."""
    e = Etal(36)
    for s in (-1, 1):
        e.barre((s * 2.30, 0, -.12), (s * 2.30, 3.95, -.12), .032, "uni", "#4c5250", .5, 8)
    e.bloc(4.2, .86, .03, "metal", pose(0, 3.45, -.06), "#1c6a62", .55); e.bloc(4.28, .05, .05, "uni", pose(0, 3.90, -.06), "#d9a62e", .5); e.bloc(4.28, .05, .05, "uni", pose(0, 3.00, -.06), "#d9a62e", .5)
    for s in (-1, 1):
        e.bloc(.05, .95, .05, "uni", pose(s * 2.12, 3.45, -.06), "#d9a62e", .5)
    e.ecrire("enseigne")


def volet():
    """Panneaux de bois posés sur le comptoir pendant la fermeture."""
    e = Etal(41)
    for i in range(10):
        e.bloc(.345, 1.32, .025, "bois", pose(-1.56 + i * .347, 1.66, .34 + .006 * (i % 2)), ["#378f88", "#3f9d94", "#31837d"][i % 3], .7)
    for y in (1.2, 2.1):
        e.bloc(3.4, .07, .03, "bois", pose(0, y, .37), "#a08a70")
    e.ecrire("volet")


def rangement():
    """Fermeture : chaises empilées et tables retournées contre le mur."""
    e = Etal(37)
    for k, (c, n) in enumerate(((BLANC, 6), (BLEU, 5), (VERT, 5))):
        for i in range(n):
            chaise(e, pose(k * .02, i * .075, -k * .62, ry=-90 + e.r.uniform(-2, 2)), c)
    for i in range(5):
        e.bloc(.022, .80, .80, "uni", pose(.16 - i * .035, .405, -2.15, rz=-8), [BLANC, ROUGE][i % 2], .4)
    e.ecrire("rangement")


def main():
    tout = {"table_a": lambda: table("table_a", 38, (ROUGE, (BLANC, BLANC, BLEU)), garni_a), "table_b": lambda: table("table_b", 39, (BLANC, (VERT, BLANC, VERT)), garni_b),
            "table_c": lambda: table("table_c", 40, (BLEU, (BLEU, ROUGE, BLANC)), garni_a), "gril": gril, "comptoir": comptoir, "tube": tube, "guirlande": guirlande, "enseigne": enseigne, "rangement": rangement, "volet": volet}
    for nom, f in tout.items():
        if len(sys.argv) < 2 or nom in sys.argv[1:]:
            f()


if __name__ == "__main__":
    main()
