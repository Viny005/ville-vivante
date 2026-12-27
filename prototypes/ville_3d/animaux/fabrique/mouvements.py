"""Gestes calculés : les pieds suivent le sol, les pattes se plient en conséquence.

Un geste = {duree, boucle, vitesse, images: {os: [[rx, ry, rz], ...]}, racine: [[x, y, z], ...]}.
Rotations en radians autour des axes Godot (X gauche, Y haut, Z avant), l'os au repos étant droit.
"""
import numpy as np

IMAGES = 24


def _tourne(a, v):
    return np.array([v[0] * np.cos(a) - v[1] * np.sin(a), v[0] * np.sin(a) + v[1] * np.cos(a)])


def _angle(v):
    return np.arctan2(v[1], v[0])


def patte(repos, hanche, incline, pied, canon):
    """Angles (dans le plan avant-haut) des trois segments pour que le pied arrive au but.

    repos : quatre points (x, z) ; hanche : décalage du haut ; incline : rotation du tronc ; canon : rotation voulue du bas.
    """
    s0, e0, c0, f0 = repos
    s = hanche
    c = np.asarray(pied) - _tourne(canon, f0 - c0)
    l1, l2 = np.linalg.norm(e0 - s0), np.linalg.norm(c0 - e0)
    d = c - s
    dist = np.clip(np.linalg.norm(d), abs(l1 - l2) * 1.02 + 1e-4, (l1 + l2) * .9995)
    u = d / np.linalg.norm(d)
    c = s + u * dist
    f0c = c0 - s0
    cote = np.sign(f0c[0] * (e0 - s0)[1] - f0c[1] * (e0 - s0)[0])
    a = np.arccos(np.clip((l1 * l1 + dist * dist - l2 * l2) / (2 * l1 * dist), -1, 1))
    e = s + _tourne(cote * a, u) * l1
    h = _angle(e - s) - _angle(e0 - s0)
    m = _angle(c - e) - _angle(c0 - e0)
    borne = lambda q: (q + np.pi) % (2 * np.pi) - np.pi
    return borne(h - incline), borne(m - h), borne(canon - m), borne(-canon)


def _hauteur(j, chaine, angles, racine, bout):
    """Hauteur du bout du museau, chaîne d'os du bassin vers la tête."""
    p = np.array([bout[0], bout[2]])
    for o in reversed(chaine):
        c = np.array([j[o][0], j[o][2]])
        p = c + _tourne(angles.get(o, (0, 0, 0))[0], p - c)
    return p[1] + racine[2]


def pencher(j, chaine, angles, racine, bout, hauteur, tete, partage=0.0):
    """Baisse le cou jusqu'à poser le museau à la hauteur voulue ; tete : inclinaison finale de la tête.

    partage : part du mouvement prise aussi par l'os entre cou et tête.
    """
    def essai(q):
        a = dict(angles)
        reste = tete
        for o in chaine[:-1]:
            v = list(a.get(o, (0, 0, 0)))
            if o == "cou":
                v[0] = q
            elif o == "gorge":
                v[0] = q * partage
            a[o] = tuple(v)
            reste -= v[0]
        v = a.get(chaine[-1], (0, 0, 0))
        a[chaine[-1]] = (reste, v[1], v[2])
        return a
    qs = np.linspace(-2.3, .2, 120)
    hs = np.array([_hauteur(j, chaine, essai(q), racine, bout) for q in qs])
    bons = np.nonzero(hs[::-1] <= hauteur)[0]      # la flexion la plus faible qui suffit
    return essai(qs[::-1][bons[0]] if len(bons) else qs[np.argmin(hs)])


class Geste:
    def __init__(self, os, duree, vitesse=0.0, boucle=True, images=IMAGES):
        self.d = dict(duree=duree, vitesse=vitesse, boucle=boucle, images={}, racine=[])
        self.n = images
        self.os = os

    def image(self, angles, racine):
        """angles : os -> (tangage nez en haut, lacet vers la gauche, roulis) ; racine (x, y, z) du modèle."""
        for o in self.os:
            t, l, r = angles.get(o, (0, 0, 0))
            self.d["images"].setdefault(o, []).append([round(-float(t), 4), round(float(l), 4), round(float(r), 4)])
        self.d["racine"].append([round(float(racine[1]), 4), round(float(racine[2]), 4), round(float(racine[0]), 4)])

    def fin(self):
        return self.d


def _plan(points):
    return [np.array([p[0], p[2]]) for p in points[:4]]


def _foulee(ph, duty, course, leve):
    """Place du pied (avant, haut) dans le cycle, et part de l'envol 0..1 (-1 au sol)."""
    ph %= 1.0
    if ph < duty:
        return course * (.5 - ph / duty), 0.0, -1.0
    t = (ph - duty) / (1 - duty)
    k = t * t * (3 - 2 * t)
    return course * (-.5 + k), leve * np.sin(np.pi * t) ** 1.2, t


def _pattes(j, angles, racine, incline, pivot, buts, noms):
    """buts : cle -> (dx, dz, rotation du canon). Remplit les angles des quatre pattes."""
    de_base = incline
    for cle, (dx, dz, canon) in buts.items():
        membre, cote = cle[:-2], cle[-1]
        repos = _plan(j[membre])
        incline = de_base
        h = repos[0]
        if membre == "av":
            # L'épaule suit le poitrail, qui tourne au bout des reins.
            for o in ("poitrail", "rein"):
                angle = angles.get(o, (0, 0, 0))[0]
                centre = np.array([j[o][0], j[o][2]])
                h = centre + _tourne(angle, h - centre)
                incline += angle
        h = pivot + _tourne(de_base, h - pivot) + np.array([racine[0], racine[2]])
        a = patte(repos, h, incline, repos[3] + np.array([dx, dz]), canon)
        for o, x in zip(noms[membre], a):
            angles[f"{o}_{cote}"] = (x, 0, 0)


NOMS = dict(av=["av_haut", "av_milieu", "av_canon", "av_pied"], ar=["ar_haut", "ar_milieu", "ar_canon", "ar_pied"])


def quadrupede(nom, j, os):
    chien = nom == "chien"
    g = {}
    pivot = np.array([j["bassin"][0], j["bassin"][2]])

    def allure(vitesse, cycle, duty, phases, leve, bond, hoche):
        m = Geste(os, cycle, vitesse)
        for i in range(m.n):
            t = i / m.n
            course = vitesse * cycle * duty
            racine = np.array([0, 0, -.006 + bond * np.cos(4 * np.pi * (t + .08))])
            a = {}
            buts = {}
            for cle, ph in phases.items():
                x, z, vol = _foulee(t + ph, duty, course, leve)
                if vol < 0:
                    canon = -.30 * x / max(course, .01) * (1 if cle[:2] == "av" else .8)
                else:
                    pli = np.sin(np.pi * vol)
                    canon = (-.95 if cle[:2] == "av" else -.75) * pli * (1.0 if vol < .6 else 1 - (vol - .6) * .8) + .15 - .30 * (vol - .5)
                buts[cle] = (x + (.012 if cle[:2] == "ar" else 0), z, canon)
            _pattes(j, a, racine, 0.0, pivot, buts, NOMS)
            onde = np.sin(2 * np.pi * t)
            a["rein"] = (0, .035 * onde, .02 * onde)
            a["poitrail"] = (0, -.05 * onde, -.02 * onde)
            a["cou"] = (hoche * np.cos(4 * np.pi * (t + .15)) - (.12 if chien else .05), .02 * onde, 0)
            a["tete"] = (-hoche * .8 * np.cos(4 * np.pi * (t + .13)) + (.10 if chien else .05), 0, 0)
            a["queue1"] = (-.15 if chien else 0, .10 * np.sin(2 * np.pi * t + .6), 0)
            a["queue2"] = (0, .10 * np.sin(2 * np.pi * t), 0)
            a["queue3"] = (0, .12 * np.sin(2 * np.pi * t - .6), 0)
            for c, q in (("g", 1), ("d", -1)):
                a[f"oreille_{c}"] = (.05 * np.cos(4 * np.pi * t), 0, q * .04 * np.cos(4 * np.pi * t))
            m.image(a, racine)
        return m.fin()

    pas = {"ar_g": 0, "av_g": .75, "ar_d": .5, "av_d": .25}
    trot = {"ar_g": 0, "av_d": 0, "ar_d": .5, "av_g": .5}
    g["marche"] = allure(.85 if chien else .65, .72 if chien else .78, .62, pas, .055 if chien else .045, .005, .05)
    g["trot"] = allure(2.0 if chien else 1.7, .42 if chien else .40, .42, trot, .085 if chien else .07, .013, .03)

    def tenue(duree, f, images=36):
        m = Geste(os, duree, images=images)
        for i in range(images):
            t = i / images
            a, racine, incline, buts = f(t)
            _pattes(j, a, racine, incline, pivot, buts, NOMS)
            m.image(a, racine)
        return m.fin()

    pose = lambda dx=0.0: {k: (dx if k[:2] == "av" else -dx, 0, 0) for k in pas}
    deux = 2 * np.pi

    def debout(t):
        r = np.sin(deux * 3 * t)
        a = dict(poitrail=(.006 * r, 0, 0), cou=(.05 + .05 * np.sin(deux * t), .28 * np.sin(deux * t), 0), tete=(-.04, .30 * np.sin(deux * t + .4), .06 * np.sin(deux * 2 * t)))
        fr = 5 if chien else 3
        for k, o in enumerate(("queue1", "queue2", "queue3")):
            a[o] = (0, (.22 if chien else .10) * np.sin(deux * fr * t - k * .7), 0)
        a["oreille_g"] = (0, .22 * max(0, np.sin(deux * 2 * t + 1)) ** 6, 0)
        a["oreille_d"] = (0, -.22 * max(0, np.sin(deux * 3 * t)) ** 6, 0)
        return a, np.array([0, 0, .002 * r - .004]), 0.0, pose()
    g["arret"] = tenue(6.0, debout)

    # Nez ou bouche au sol.
    def bas(t):
        r = np.sin(deux * (6 if chien else 8) * t)
        lent = np.sin(deux * t)
        c = -1.30 if chien else -1.36
        a = dict(rein=(-.10, 0, 0), poitrail=(-.27 if chien else -.32, 0, 0), cou=(c + .03 * lent, .18 * lent, 0), tete=((.62 if chien else .52) + .03 * r, .15 * np.sin(deux * t + .5), 0), machoire=(0 if chien else .10 * max(0, r) - .02, 0, 0))
        for k, o in enumerate(("queue1", "queue2", "queue3")):
            a[o] = (0, .12 * np.sin(deux * 2 * t - k * .7), 0)
        racine = np.array([0, 0, -.012])
        bout, sol = ((.513, 0, .598), .012 + .010 * max(0, lent)) if chien else ((.440, 0, .512), .050 + .012 * max(0, r))
        a = pencher(j, ["bassin", "rein", "poitrail", "cou", "tete"], a, racine, bout, sol, (-.62 if chien else -.30) + .04 * r)
        return a, racine, 0.0, pose(-.01)
    g["renifle" if chien else "broute"] = tenue(4.0, bas)

    # Couché, avant-bras à plat, cuisses repliées ; la tête descend pour dormir.
    def couche(sommeil):
        baisse = -.268 if chien else -.222

        def f(t):
            r = np.sin(deux * 2 * t)
            a = dict(rein=(.02, 0, 0), poitrail=(.03 + .010 * r, 0, 0))
            if sommeil:
                a.update(cou=(-.95 + .01 * r, .55, 0), tete=(.62, .35, .10), queue1=(-1.5, .5, 0), queue2=(-.55, .3, 0), queue3=(-.4, .4, 0))
            else:
                a.update(cou=(.08 + .04 * np.sin(deux * t), .25 * np.sin(deux * t), 0), tete=(-.05, .25 * np.sin(deux * t + .5), 0), queue1=(-1.5, .3, 0), queue2=(-.5, .2, 0), queue3=(-.3, .2 * np.sin(deux * 2 * t), 0))
            buts = {"av_g": (.165, -.012, 1.38), "av_d": (.150, -.012, 1.38), "ar_g": (.095, -.012, 1.42), "ar_d": (.080, -.012, 1.42)}
            if not chien:
                buts = {"av_g": (.00, -.02, -1.45), "av_d": (.02, -.02, -1.45), "ar_g": (.10, -.02, 1.35), "ar_d": (.08, -.02, 1.35)}
            return a, np.array([0, 0, baisse + .003 * r]), 0.0, buts
        return f
    g["couche"] = tenue(6.0, couche(False))
    g["dort"] = tenue(5.0, couche(True))
    return g


def poule(j, os):
    g = {}
    pivot = np.array([j["corps"][0], j["corps"][2]])
    noms = dict(patte=["cuisse", "jambe", "canon", "pied"])
    deux = 2 * np.pi

    def allure(vitesse, cycle, duty, leve, penche):
        m = Geste(os, cycle, vitesse)
        for i in range(m.n):
            t = i / m.n
            a, buts = {}, {}
            course = vitesse * cycle * duty
            for c, ph in (("g", 0), ("d", .5)):
                x, z, vol = _foulee(t + ph, duty, course, leve)
                canon = -.25 * x / course if vol < 0 else -.9 * np.sin(np.pi * vol) + .12
                buts[f"patte_{c}"] = (x + .012, z, canon)
            racine = np.array([0, .006 * np.sin(deux * t), .003 * np.cos(2 * deux * t) - .004])
            _pattes(j, a, racine, penche, pivot, buts, noms)
            a["corps"] = (penche, 0, .03 * np.sin(deux * t))
            # La tête tient sa place dans l'air puis se jette en avant, deux fois par cycle.
            ph = (2 * t + .1) % 1
            av = 1 - ph / .65 if ph < .65 else (ph - .65) / .35
            a["cou"] = (-penche - .32 * av + .12, 0, 0)
            a["gorge"] = (-.10 + .10 * av, 0, 0)
            a["tete"] = (.22 * av + .05, 0, 0)
            a["queue"] = (.04 * np.cos(2 * deux * t), .05 * np.sin(deux * t), 0)
            m.image(a, racine)
        return m.fin()
    g["marche"] = allure(.32, .62, .60, .030, 0.0)
    g["trot"] = allure(1.5, .27, .42, .045, -.12)

    def tenue(duree, f, images=48):
        m = Geste(os, duree, images=images)
        for i in range(images):
            a, racine, incline = f(i / images)
            _pattes(j, a, racine, incline, pivot, {"patte_g": (0, 0, 0), "patte_d": (.008, 0, 0)}, noms)
            m.image(a, racine)
        return m.fin()

    def cran(t, paliers):
        """Regards saccadés : la tête saute d'une pose à l'autre."""
        k = t * len(paliers)
        i = int(k)
        f = min(1, (k - i) / .16)
        return paliers[i - 1] * (1 - f) + paliers[i % len(paliers)] * f

    def debout(t):
        y = cran(t, [0, .5, .2, -.55, -.2, .35])
        z = cran(t, [0, .1, -.05, .05, .12, 0])
        return dict(cou=(z, y * .3, 0), gorge=(0, y * .3, 0), tete=(-z * .6, y, .15 * y), queue=(.03 * np.sin(deux * t), 0, 0)), np.array([0, 0, .0012 * np.sin(deux * 3 * t)]), 0.0

    def picore(t):
        p = max(0, np.sin(deux * 3 * t)) ** 2 if t < .84 else 0
        h = min(1, t / .1, (1 - t) / .1)
        i = -.68 * h - .08 * p * h
        a = dict(corps=(i, 0, 0), gorge=(0, .1 * np.sin(deux * t), 0), queue=(.10 * h, 0, 0))
        racine = np.array([0, 0, -.012 * h])
        bas = pencher(j, ["corps", "cou", "gorge", "tete"], a, racine, (.156, 0, .338), .040 - .037 * p, -.95, .60)
        for o in ("cou", "gorge", "tete"):
            v = bas[o]
            a[o] = (v[0] * h, v[1], v[2])
        return a, racine, i
    g["arret"] = tenue(5.0, debout)
    g["picore"] = tenue(3.0, picore, 72)

    def dort(t):
        r = np.sin(deux * 2 * t)
        return dict(cou=(-.05, .9, 0), gorge=(-.5, 1.0, 0), tete=(-.45, .8, 0), queue=(-.25, 0, 0)), np.array([0, 0, -.098 + .0015 * r]), 0.0
    g["dort"] = tenue(5.0, dort, 24)
    return g


def milan(j, os):
    g = {}
    deux = 2 * np.pi

    def vol(duree, f, images):
        m = Geste(os, duree, images=images)
        for i in range(images):
            t = i / images
            bras, avant, main, tord = f(t)
            a = dict(queue=(.03 * np.sin(deux * t), .05 * np.sin(deux * t + 1), .16 * np.sin(deux * t)), tete=(-.12, .25 * np.sin(deux * t), 0))
            for c, q in (("g", 1), ("d", -1)):
                a[f"bras_{c}"] = (tord, 0, q * bras)
                a[f"avant_{c}"] = (0, 0, q * avant)
                a[f"main_{c}"] = (tord * .8, 0, q * main)
            m.image(a, np.array([0, 0, -.05 * bras if duree < 1 else 0]))
        return m.fin()
    g["plane"] = vol(6.0, lambda t: (.10 + .025 * np.sin(deux * t), -.04, .06 + .03 * np.sin(deux * 2 * t), .02 * np.sin(deux * t)), 24)
    g["bat"] = vol(.55, lambda t: (.12 + .55 * np.cos(deux * t), -.10 + .28 * np.cos(deux * t - .7), .05 + .42 * np.cos(deux * t - 1.3), -.18 * np.sin(deux * t)), 20)
    return g
