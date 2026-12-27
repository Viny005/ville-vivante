"""Sculpture par volumes : des formes simples fondues ensemble, puis une seule peau.

Chaque forme connaît l'os qui la porte ; la peau reçoit donc ses poids sans retouche.
Mètres, avant +X, gauche +Y, haut +Z.
"""
import numpy as np
import fast_simplification
from skimage import measure


class Sculpture:
    def __init__(self, os_noms, pas=.003):
        self.os = list(os_noms)
        self.pas = pas
        self.formes = []

    def boudin(self, os, a, b, ra, rb=None, fondu=.015, large=1.0, creux=False, role=0):
        """Tronc de cône à bouts ronds de a vers b ; large étire en travers (Y)."""
        rb = ra if rb is None else rb
        self.formes.append(("boudin", os, np.array(a, float), np.array(b, float), ra, rb, large, fondu, creux, role))

    def oeuf(self, os, c, r, fondu=.015, tangage=0.0, creux=False, role=0, lacet=0.0, roulis=0.0):
        """Ellipsoïde de rayons r, tourné (degrés) : nez vers le haut si tangage > 0."""
        t, l, o = np.radians([tangage, lacet, roulis])
        ry = np.array([[np.cos(t), 0, -np.sin(t)], [0, 1, 0], [np.sin(t), 0, np.cos(t)]])
        rz = np.array([[np.cos(l), -np.sin(l), 0], [np.sin(l), np.cos(l), 0], [0, 0, 1]])
        rx = np.array([[1, 0, 0], [0, np.cos(o), -np.sin(o)], [0, np.sin(o), np.cos(o)]])
        self.formes.append(("oeuf", os, np.array(c, float), rz @ ry @ rx, np.array(r, float), 0, 0, fondu, creux, role))

    def corde(self, os_points, rayons, fondu=.012, large=1.0, lisse=4):
        """Suite de boudins le long d'une courbe lisse. os_points : [(os, point), ...]."""
        p = np.array([q for _, q in os_points], float)
        e = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
        pts, ray, os = [], [], []
        for i in range(len(p) - 1):
            a, b, c, d = e[i:i + 4]
            for t in np.arange(lisse) / lisse:
                pts.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
                ray.append(rayons[i] + (rayons[i + 1] - rayons[i]) * (t * t * (3 - 2 * t)))
                os.append(os_points[i][0])
        pts.append(p[-1])
        ray.append(rayons[-1])
        for i in range(len(os)):
            # Seul le premier morceau se fond dans le corps, sinon chaque raccord gonfle.
            self.boudin(os[i], pts[i], pts[i + 1], ray[i], ray[i + 1], fondu if i == 0 else .0015, large)

    def cordes(self, os_points, rayons, **k):
        """La même corde à gauche puis à droite."""
        for cote, q in (("_g", 1), ("_d", -1)):
            self.corde([(o + cote if o in self._pairs() else o, (p[0], p[1] * q, p[2])) for o, p in os_points], rayons, **k)

    def pavillon(self, os, racine, pointe, avant, largeur, epaisseur=.0040, creux=.35, pli=0.0, fondu=.008):
        """Oreille : feuille effilée, creusée vers « avant », pointe repliée de « pli » mètres."""
        for q, cote in ((1, "_g"), (-1, "_d")):
            m = np.array([1, q, 1])
            a, b, n = np.array(racine) * m, np.array(pointe) * m, np.array(avant, float) * m
            u = (b - a) / np.linalg.norm(b - a)
            n = n - u * (n @ u)
            n /= np.linalg.norm(n)
            self.formes.append(("pavillon", os + cote, a, np.array([u, np.cross(n, u), n]), np.linalg.norm(b - a), largeur, (epaisseur, creux, pli), fondu, False, 0))

    def paire(self, forme, os, *args, **k):
        """La même forme des deux côtés ; os finit par « _g », Y donné à gauche."""
        def miroir(v):
            v = np.array(v, float)
            v[1] *= -1
            return v
        getattr(self, forme)(os + "_g" if os in self._pairs() else os, *args, **k)
        a = list(args)
        a[0] = miroir(a[0])
        if forme == "boudin":
            a[1] = miroir(a[1])
        k = dict(k)
        for angle in ("lacet", "roulis"):
            if angle in k:
                k[angle] = -k[angle]
        getattr(self, forme)(os + "_d" if os in self._pairs() else os, *a, **k)

    def _pairs(self):
        return {o[:-2] for o in self.os if o.endswith("_g")}

    @staticmethod
    def distance(forme, p):
        if forme[0] == "boudin":
            _, _, a, b, ra, rb, large, *_ = forme
            q = p - a
            ba = b - a
            t = np.clip((q @ ba) / max(ba @ ba, 1e-12), 0, 1)
            d = q - t[..., None] * ba
            d = d / np.array([1, large, 1])
            return (np.linalg.norm(d, axis=-1) - (ra + (rb - ra) * t)) * min(1.0, large)
        if forme[0] == "pavillon":
            _, _, a, base, long, large, (fin, creux, pli), *_ = forme
            q = (p - a) @ base.T
            t = q[..., 0] / long
            tc = np.clip(t, 0, 1)
            w = large * np.maximum(1.75 * np.sqrt(tc + .09) * (1 - tc) ** .75, .05)
            fond = -creux * q[..., 1] ** 2 / large + creux * large * .35 + pli * np.maximum(tc - .55, 0) ** 2 * 4.9
            bord = np.maximum(np.abs(q[..., 1]) - w + fin, 0)
            bout = np.maximum(np.maximum(-t, t - 1) * long + fin, 0)
            return (np.sqrt(bord ** 2 + bout ** 2 + (q[..., 2] - fond) ** 2) - fin) * .8
        _, _, c, rot, r, *_ = forme
        q = (p - c) @ rot
        k0 = np.linalg.norm(q / r, axis=-1)
        k1 = np.linalg.norm(q / (r * r), axis=-1)
        return np.where(k1 > 1e-9, k0 * (k0 - 1) / np.maximum(k1, 1e-9), -r.min())

    @staticmethod
    def _boite(forme, marge):
        if forme[0] == "boudin":
            _, _, a, b, ra, rb, large, *_ = forme
            r = max(ra, rb) * np.array([1, max(1, large), 1]) + marge
            return np.minimum(a, b) - r, np.maximum(a, b) + r
        if forme[0] == "pavillon":
            r = forme[4] * 1.15 + marge
            return forme[2] - r, forme[2] + r
        r = max(forme[4]) + marge
        return forme[2] - r, forme[2] + r

    def peau(self, triangles):
        """Surface unique simplifiée : sommets, faces, normales."""
        pleins = [f for f in self.formes if not f[8]]
        bas = np.min([self._boite(f, .02)[0] for f in pleins], axis=0)
        haut = np.max([self._boite(f, .02)[1] for f in pleins], axis=0)
        n = np.ceil((haut - bas) / self.pas).astype(int) + 1
        axes = [bas[i] + np.arange(n[i]) * self.pas for i in range(3)]
        champ = np.full(n, .05, np.float32)
        for f in self.formes:
            k = f[7]
            lo, hi = self._boite(f, k * 2 + .012)
            s = tuple(slice(max(0, int((lo[i] - bas[i]) / self.pas)), max(0, int((hi[i] - bas[i]) / self.pas) + 2)) for i in range(3))
            g = np.stack(np.meshgrid(*[axes[i][s[i]] for i in range(3)], indexing="ij"), -1)
            d = self.distance(f, g)
            ici = champ[s]
            if f[8]:
                h = np.maximum(k - np.abs(-d - ici), 0) / k
                champ[s] = np.maximum(ici, -d) + h * h * k * .25
            else:
                h = np.maximum(k - np.abs(d - ici), 0) / k
                champ[s] = np.minimum(ici, d) - h * h * k * .25
        v, t, _, _ = measure.marching_cubes(champ, 0.0, spacing=(self.pas,) * 3)
        t = t[:, ::-1]
        v, t = fast_simplification.simplify(v.astype(np.float32), t.astype(np.int32), target_count=triangles, agg=4)
        v = v + bas
        # Normales prises dans le volume, plus lisses que celles des triangles.
        e = self.pas
        idx = (v - bas) / self.pas
        from scipy.ndimage import map_coordinates, gaussian_filter
        doux = gaussian_filter(champ, 1.0)
        g = np.stack([map_coordinates(doux, (idx + np.eye(3)[i]).T, order=1) - map_coordinates(doux, (idx - np.eye(3)[i]).T, order=1) for i in range(3)], -1)
        g /= np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)
        a, b, c = v[t[:, 0]], v[t[:, 1]], v[t[:, 2]]
        if np.sum(np.cross(b - a, c - a) * g[t[:, 0]]) < 0:
            t = t[:, ::-1]
        return v, t, g

    def ecart(self, v):
        """Distance signée approchée à la peau, sans les fondus."""
        d = np.full(len(v), 1e3)
        for f in self.formes:
            if not f[8]:
                d = np.minimum(d, self.distance(f, v))
        return d

    def poids(self, v, douceur=.012, combien=4):
        """Poids des os : les formes les plus proches l'emportent, en fondu."""
        d = np.full((len(v), len(self.os)), 1e3)
        for f in self.formes:
            if f[8]:
                continue
            i = self.os.index(f[1])
            d[:, i] = np.minimum(d[:, i], np.maximum(self.distance(f, v), -.02))
        w = np.exp(-(d - d.min(1, keepdims=True)) / douceur)
        rang = np.argsort(-w, axis=1)[:, :combien]
        w = np.take_along_axis(w, rang, 1)
        w[w < .02] = 0
        return rang, w / w.sum(1, keepdims=True)


def boule(centre, rayon, etire=(1, 1, 1), n=12):
    """Petite sphère à part, pour les yeux."""
    u = np.linspace(0, np.pi, n + 1)
    a = np.linspace(0, 2 * np.pi, 2 * n, endpoint=False)
    p = np.array([[np.sin(i) * np.cos(j), np.sin(i) * np.sin(j), np.cos(i)] for i in u for j in a])
    t = []
    m = 2 * n
    for i in range(n):
        for j in range(m):
            k = (j + 1) % m
            q = [i * m + j, (i + 1) * m + j, (i + 1) * m + k, i * m + k]
            if i > 0:
                t.append([q[0], q[1], q[3]])
            if i < n - 1:
                t.append([q[1], q[2], q[3]])
    return p * rayon * np.array(etire) + centre, np.array(t), p


def plume(base, sens, dessus, longueur, largeur, cambre=.12, bombe=.25, pointe=.7, crans=5):
    """Une plume : lame bombée de 3 points de large. Rend points, faces, normales, uv (travers, long)."""
    sens = np.array(sens, float)
    sens /= np.linalg.norm(sens)
    n = np.array(dessus, float)
    n = n - sens * (n @ sens)
    n /= np.linalg.norm(n)
    cote = np.cross(n, sens)
    pts, nor, uv, faces = [], [], [], []
    for i in range(crans + 1):
        t = np.sin(i / crans * np.pi / 2) ** .85      # bout plus découpé, donc plus rond
        w = largeur * .5 * min(1.0, .45 + 2.6 * t) * np.sqrt(max(.004, 1 - max(0, (t - pointe) / (1 - pointe)) ** 2))
        for u in (-1, 0, 1):
            pts.append(np.array(base) + sens * longueur * t - n * (cambre * longueur * t * t + bombe * w * abs(u)) + cote * w * u)
            m = n + cote * u * bombe * 1.4 + sens * 2 * cambre * t
            nor.append(m / np.linalg.norm(m))
            uv.append((u, t))
        if i:
            b = 3 * i
            for k in (0, 1):
                faces += [[b - 3 + k, b + k, b - 2 + k], [b - 2 + k, b + k, b + 1 + k]]
    return np.array(pts), np.array(faces), np.array(nor), np.array(uv)
