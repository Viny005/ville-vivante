"""Fabrique les animaux et écrit un fichier par espèce pour assembler.gd.

python3 fabriquer.py [chien chevre poule milan]
Demande : numpy, scipy, scikit-image, fast-simplification.
"""
import json
import pathlib
import sys

import numpy as np

import mouvements
import oiseaux
import quadrupedes
from volume import boule

SORTIE = pathlib.Path(sys.argv.pop(1)) if len(sys.argv) > 1 and "/" in sys.argv[1] else pathlib.Path("/tmp/animaux")
PEAU, OEIL, TRUFFE, CORNE, CHAIR, PLUME, BARBE = 0, 1, 2, 3, 4, 5, 6
COUCHES = 11
# Poil le plus long, en mètres : COLOR.a = 1.
POIL_MAX = .03


def lisse(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def role_par_forme(s, v):
    """La forme la plus proche donne sa matière à la peau."""
    mieux = np.full(len(v), 1e3)
    role = np.zeros(len(v), int)
    for f in s.formes:
        if f[8]:
            continue
        d = s.distance(f, v)
        ici = d < mieux
        mieux[ici] = d[ici]
        role[ici] = f[9]
    return role


def relief(s, v, n):
    """Creux et contacts assombris : place libre devant la peau."""
    a = np.clip(s.ecart(v + n * .035) / .035, 0, 1) * .6 + np.clip(s.ecart(v + n * .012) / .012, 0, 1) * .4
    return .35 + .65 * a


def pelage_chien(v, n, os_poids, os):
    x, y, z = v.T
    tete = os_poids[:, [os.index("tete"), os.index("machoire")]].sum(1)
    oreille = os_poids[:, [os.index("oreille_g"), os.index("oreille_d")]].sum(1)
    pattes = lisse(.30, .16, z)
    ventre = np.maximum(lisse(.0, -.75, n[:, 2]) * (1 - tete * .5), pattes * .9)
    ventre = np.maximum(ventre, lisse(.20, .26, x) * lisse(.52, .40, z))
    masque = np.maximum(lisse(.425, .500, x) * tete * .8, oreille * .5)
    long = .0062 * np.ones(len(v))
    long = np.where(z < .25, .0034, long)
    long *= 1 - .55 * tete
    long *= 1 - .55 * oreille
    queue = os_poids[:, [os.index(f"queue{i}") for i in (1, 2, 3)]].sum(1)
    long += .008 * queue
    # Culotte derrière les cuisses, collier plus fourni.
    long += .006 * lisse(-.20, -.245, x) * lisse(.24, .32, z) * (1 - queue)
    long += .003 * os_poids[:, os.index("cou")]
    long *= 1 - lisse(.485, .497, x)
    return ventre, masque, long


def pelage_chevre(v, n, os_poids, os):
    x, y, z = v.T
    tete = os_poids[:, [os.index("tete"), os.index("machoire")]].sum(1)
    oreille = os_poids[:, [os.index("oreille_g"), os.index("oreille_d")]].sum(1)
    ventre = np.maximum(lisse(-.3, -.9, n[:, 2]) * (1 - tete), lisse(.20, .10, z))
    raie = lisse(.030, .010, np.abs(y)) * lisse(.40, .44, z) * (1 - tete)     # raie noire du dos
    masque = np.maximum(raie, lisse(.40, .425, x) * tete)
    long = np.where(z < .23, .0045, .0115)
    long = long + .010 * lisse(.30, .24, z) * lisse(.20, .27, z) + .008 * raie
    long *= 1 - .72 * tete
    long *= 1 - .6 * oreille
    long *= 1 - lisse(.435, .447, x) * tete
    return ventre, masque, long


SENS = {"tete": (-1, 0, .15), "machoire": (-1, 0, -.1), "cou": (-.75, 0, -.55), "poitrail": (-1, 0, -.42), "rein": (-1, 0, -.50), "bassin": (-1, 0, -.62),
        "queue1": (-.9, 0, .5), "queue2": (-.4, 0, .9), "queue3": (.3, 0, .9), "oreille_g": (-.1, .4, .9), "oreille_d": (-.1, -.4, .9)}


def quadrupede(nom):
    s, j, yeux = getattr(quadrupedes, nom)()
    os = quadrupedes.OS
    points = {o: j[o] for o in ("bassin", "rein", "poitrail", "cou", "tete", "machoire", "queue1", "queue2", "queue3")}
    parents = dict(bassin=None, rein="bassin", poitrail="rein", cou="poitrail", tete="cou", machoire="tete", queue1="bassin", queue2="queue1", queue3="queue2")
    for c, q in (("g", 1), ("d", -1)):
        points[f"oreille_{c}"] = np.array(j["oreille"]) * (1, q, 1)
        parents[f"oreille_{c}"] = "tete"
        for m, p in (("av", "poitrail"), ("ar", "bassin")):
            for i, bout in enumerate(("haut", "milieu", "canon", "pied")):
                points[f"{m}_{bout}_{c}"] = np.array(j[m][i]) * (1, q, 1)
                parents[f"{m}_{bout}_{c}"] = p if i == 0 else f"{m}_{('haut', 'milieu', 'canon')[i - 1]}_{c}"
    pelage = {"chien": pelage_chien, "chevre": pelage_chevre}[nom]
    mailles = []
    for triangles, couches in ((13000, COUCHES), (4500, 0), (1300, 0)):
        m = Maille(os)
        v, t, n = s.peau(triangles)
        role = role_par_forme(s, v)
        w = pleins(s, v, os)
        ventre, masque, long = pelage(v, n, w, os)
        long = np.where((role == PEAU) | (role == 4), long, 0)
        if nom == "chevre":
            long = np.where(role == 4, .020, long)
            role = np.where(role == 4, PEAU, role)
        sens = sum(w[:, [i]] * np.array(SENS.get(o, (-.25, 0, -1)), float) for i, o in enumerate(os))
        m.ajouter(v, t, n, sens, ventre, masque, relief(s, v, n), long / POIL_MAX, role, s.poids(v))
        for o in yeux:
            for q in (1, -1):
                c = np.array(o["c"]) * (1, q, 1)
                b, f, bn = boule(c, o["r"], n=8 if couches else 4)
                axe = np.array(o["vers"]) * (1, q, 1)
                u = np.stack([bn @ (axe / np.linalg.norm(axe)), bn[:, 2]], 1)
                m.ajouter(b, f, bn, bn * 0 + (1, 0, 0), 0, 0, 1, 0, OEIL, seul(len(b), os.index(o["os"])), uv=u)
        if couches:
            v, t, n = s.peau(5200)
            role = role_par_forme(s, v)
            w = pleins(s, v, os)
            ventre, masque, long = pelage(v, n, w, os)
            long = np.where(role == PEAU, long, np.where((role == 4) & (nom == "chevre"), .022, 0))
            t = t[(long[t] > .0012).any(1)]
            sens = sum(w[:, [i]] * np.array(SENS.get(o, (-.25, 0, -1)), float) for i, o in enumerate(os))
            for k in range(1, couches + 1):
                m.ajouter(v, t, n, sens, ventre, masque, relief(s, v, n), long / POIL_MAX, PEAU, s.poids(v), couche=k / couches)
        mailles.append(m.fin())
    return dict(nom=nom, os=os, parents=[-1 if parents[o] is None else os.index(parents[o]) for o in os], points=[list(map(float, points[o])) for o in os],
                mailles=mailles, gestes=mouvements.quadrupede(nom, j, os))


def pleins(s, v, os):
    rang, w = s.poids(v)
    r = np.zeros((len(v), len(os)))
    np.put_along_axis(r, rang, w, 1)
    return r


def seul(n, i):
    rang = np.zeros((n, 4), int)
    rang[:, 0] = i
    w = np.zeros((n, 4))
    w[:, 0] = 1
    return rang, w


class Maille:
    def __init__(self, os):
        self.os = os
        self.m = {k: [] for k in ("v", "n", "s", "c", "uv", "uv2", "r", "b", "w", "t")}
        self.total = 0

    def ajouter(self, v, t, n, sens, a, b, ombre, long, role, poids, couche=0.0, uv=None, hasard=0.0):
        k = len(v)
        plein = lambda x: np.broadcast_to(np.asarray(x, float), (k,))
        sens = sens - n * np.sum(sens * n, 1, keepdims=True)
        sens = sens / np.maximum(np.linalg.norm(sens, axis=1, keepdims=True), 1e-6)
        sert = np.zeros(k, bool)
        sert[np.unique(t)] = True
        neuf = np.cumsum(sert) - 1
        ajouts = dict(v=v, n=n, s=sens, c=np.stack([plein(a), plein(b), plein(ombre), plein(long)], 1), uv=np.zeros((k, 2)) if uv is None else uv,
                      uv2=np.stack([plein(couche), plein(role)], 1), r=plein(hasard)[:, None], b=poids[0], w=poids[1])
        for q, x in ajouts.items():
            self.m[q].append(np.asarray(x)[sert])
        self.m["t"].append(neuf[t] + self.total)
        self.total += sert.sum()

    def fin(self):
        return {k: np.concatenate(x) for k, x in self.m.items()}


def oiseau(nom):
    s, j, yeux = getattr(oiseaux, nom)()
    os = {"poule": oiseaux.OS_POULE, "milan": oiseaux.OS_MILAN}[nom]
    if nom == "poule":
        points = {o: j[o] for o in ("corps", "cou", "gorge", "tete", "queue")}
        parents = dict(corps=None, cou="corps", gorge="cou", tete="gorge", queue="corps")
        for c, q in (("g", 1), ("d", -1)):
            points[f"aile_{c}"] = np.array(j["aile"]) * (1, q, 1)
            parents[f"aile_{c}"] = "corps"
            for i, o in enumerate(("cuisse", "jambe", "canon", "pied")):
                points[f"{o}_{c}"] = np.array(j["patte"][i]) * (1, q, 1)
                parents[f"{o}_{c}"] = "corps" if i == 0 else f"{('cuisse', 'jambe', 'canon')[i - 1]}_{c}"
    else:
        points = {o: j[o] for o in ("corps", "tete", "queue")}
        parents = dict(corps=None, tete="corps", queue="corps")
        for c, q in (("g", 1), ("d", -1)):
            for o, p in (("bras", "corps"), ("avant", "bras"), ("main", "avant")):
                points[f"{o}_{c}"] = np.array(j[o]) * (1, q, 1)
                parents[f"{o}_{c}"] = p if p == "corps" else f"{p}_{c}"
    dense = s.peau(9000 if nom == "poule" else 4000)
    mailles = []
    for niveau, triangles in enumerate((dense[1].shape[0], 2200, 700) if nom == "poule" else (dense[1].shape[0], 900)):
        m = Maille(os)
        v, t, n = s.peau(triangles)
        role = role_par_forme(s, v)
        m.ajouter(v, t, n, n * 0 + (-1, 0, -.3), 0, .5, relief(s, v, n), 0, role, s.poids(v))
        plumes = getattr(oiseaux, "plumes_" + nom)(*dense, s)
        for i, (p, f, pn, uv, o, zone, hasard) in enumerate(plumes):
            petite = nom == "poule" and zone in (0, 1, 2)
            if niveau == 2 and petite or niveau == 1 and petite and i % 2:
                continue
            if niveau and len(p) > 9:      # trois rangs de points au lieu de six
                rangs = [0, len(p) // 3 // 2, len(p) // 3 - 1]
                garde = np.concatenate([np.arange(3) + 3 * k for k in rangs])
                p, pn, uv, f = p[garde], pn[garde], uv[garde], f[:8]
            poids = s.poids(np.repeat(p[1:2], len(p), 0)) if o is None else seul(len(p), os.index(o))
            m.ajouter(p, f, pn, np.repeat((p[-2] - p[1])[None], len(p), 0), zone / 8, hasard, relief(s, np.repeat(p[1:2], len(p), 0), np.repeat(pn[1:2], len(p), 0)), 0, PLUME, poids, uv=uv, hasard=hasard)
        for o in yeux:
            for q in (1, -1):
                b, f, bn = boule(np.array(o["c"]) * (1, q, 1), o["r"], n=6 if niveau == 0 else 3)
                axe = np.array(o["vers"]) * (1, q, 1)
                m.ajouter(b, f, bn, bn * 0 + (1, 0, 0), 0, 0, 1, 0, OEIL, seul(len(b), os.index(o["os"])), uv=np.stack([bn @ (axe / np.linalg.norm(axe)), bn[:, 2]], 1))
        mailles.append(m.fin())
    return dict(nom=nom, os=os, parents=[-1 if parents[o] is None else os.index(parents[o]) for o in os], points=[list(map(float, points[o])) for o in os],
                mailles=mailles, gestes=getattr(mouvements, nom)(j, os))


def ecrire(a):
    """Un .json pour les noms, un .bin pour les nombres. Axes Godot : gauche +X, haut +Y, avant +Z."""
    def axes(p):
        return np.asarray(p, float)[..., [1, 2, 0]]
    SORTIE.mkdir(parents=True, exist_ok=True)
    blocs, place = [], 0
    index = dict(nom=a["nom"], os=a["os"], parents=a["parents"], points=axes(a["points"]).tolist(), gestes=a["gestes"], mailles=[])
    for m in a["mailles"]:
        fiche = {}
        # Godot lit les faces dans le sens des aiguilles d'une montre.
        for k, x, sorte in (("v", axes(m["v"]), "f4"), ("n", axes(m["n"]), "f4"), ("s", np.c_[axes(m["s"]), np.ones(len(m["s"]))], "f4"), ("c", np.clip(m["c"], 0, 1), "f4"), ("uv", m["uv"], "f4"),
                            ("uv2", m["uv2"], "f4"), ("r", np.c_[axes(m["v"]), m["r"]], "f4"), ("b", m["b"], "i4"), ("w", m["w"], "f4"), ("t", m["t"][:, ::-1], "i4")):
            b = np.ascontiguousarray(x, "<" + sorte).tobytes()
            fiche[k] = [place, len(b)]
            blocs.append(b)
            place += len(b)
        index["mailles"].append(fiche)
        print(a["nom"], len(m["v"]), "sommets", len(m["t"]), "triangles")
    (SORTIE / (a["nom"] + ".bin")).write_bytes(b"".join(blocs))
    (SORTIE / (a["nom"] + ".json")).write_text(json.dumps(index))


if __name__ == "__main__":
    for nom in sys.argv[1:] or ["chien", "chevre", "poule", "milan"]:
        ecrire(quadrupede(nom) if nom in ("chien", "chevre") else oiseau(nom))
