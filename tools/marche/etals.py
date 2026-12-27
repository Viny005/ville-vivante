"""Étals du marché d'Akwa : un fichier GLB par étal, une seule matière pour tous.

Modèles originaux, d'après l'observation de photos de rue (docs/MARCHE_AKWA.md).
Repère : mètres, client du côté +Z, X le long de la rue, origine au sol.
Couleur des sommets : teinte x lumière ambiante (racine carrée), alpha = rugosité.
Usage : pip install bpy numpy ; python3 tools/marche/atlas.py ; python3 tools/marche/etals.py
"""
import json, math, struct
from pathlib import Path
import numpy as np
import bpy  # noqa: F401  fournit mathutils
from mathutils import Vector
from mathutils.bvhtree import BVHTree

ICI = Path(__file__).parent
SORTIE = ICI.parents[1] / "prototypes/ville_3d/marche/modeles"
ATLAS = json.loads((ICI / "atlas.json").read_text())


def lin(h):
    c = np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)]) / 255
    return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)


def pose(x=0, y=0, z=0, rx=0, ry=0, rz=0, s=1):
    """Matrice 4x4 : échelle, rotations X, Z puis Y (degrés), translation."""
    a, b, c = np.radians([rx, ry, rz])
    Rx = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])
    Ry = np.array([[math.cos(b), 0, math.sin(b)], [0, 1, 0], [-math.sin(b), 0, math.cos(b)]])
    Rz = np.array([[math.cos(c), -math.sin(c), 0], [math.sin(c), math.cos(c), 0], [0, 0, 1]])
    M = np.eye(4); M[:3, :3] = Ry @ Rz @ Rx * s; M[:3, 3] = x, y, z
    return M


class Etal:
    def __init__(self, graine):
        self.p, self.n, self.uv, self.c, self.f, self.total = [], [], [], [], [], 0
        self.r = np.random.default_rng(graine)

    def _ajouter(self, P, N, UV, F, mat, M, teinte, rug):
        M = np.eye(4) if M is None else M
        P = P @ M[:3, :3].T + M[:3, 3]
        N = N @ np.linalg.inv(M[:3, :3]); N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-9
        f = P[F]; g = np.cross(f[:, 1] - f[:, 0], f[:, 2] - f[:, 0])
        aire = np.linalg.norm(g, axis=1)
        inverse = np.einsum("ij,ij->i", g, N[F].mean(1)) < 0
        F = np.where(inverse[:, None], F[:, ::-1], F)[aire > 1e-10]
        x, y, l, h = ATLAS[mat]
        self.p.append(P); self.n.append(N)
        self.uv.append(np.column_stack([x + np.clip(UV[:, 0], 0, 1) * l, y + np.clip(UV[:, 1], 0, 1) * h]))
        t = lin(teinte) if isinstance(teinte, str) else np.asarray(teinte, float)
        self.c.append(np.column_stack([np.tile(t, (len(P), 1)), np.full(len(P), rug)]))
        self.f.append(F + self.total); self.total += len(P)

    def surface(self, G, mat, M=None, teinte="#ffffff", rug=.8, dehors=None, uv=(0, 0, 1, 1)):
        """Grille [i, j, 3] ; normales lissées. dehors : point intérieur dont on s'éloigne."""
        G = np.asarray(G, float); a, b = G.shape[:2]
        du, dv = np.gradient(G, axis=0), np.gradient(G, axis=1)
        if np.allclose(G[0], G[-1]):
            du[0] = du[-1] = (G[1] - G[-2]) / 2
        N = np.cross(du, dv); L = np.linalg.norm(N, axis=2, keepdims=True)
        if dehors is not None:
            D = G - np.asarray(dehors, float)
            N = np.where(L > 1e-9, N, D)
            N = np.where(np.einsum("ijk,ijk->ij", N, D)[..., None] < 0, -N, N)
        i, j = np.mgrid[0:a - 1, 0:b - 1]; q = (i * b + j).ravel()
        F = np.concatenate([np.column_stack([q, q + b, q + b + 1]), np.column_stack([q, q + b + 1, q + 1])])
        U, V = np.meshgrid(np.linspace(uv[0], uv[2], a), np.linspace(uv[1], uv[3], b), indexing="ij")
        self._ajouter(G.reshape(-1, 3), N.reshape(-1, 3), np.column_stack([U.ravel(), V.ravel()]), F, mat, M, teinte, rug)

    def tour(self, profil, mat, M=None, teinte="#ffffff", rug=.8, cotes=12, creux=False, uv=(0, 0, 1, 1)):
        """Révolution autour de Y d'un profil [(rayon, hauteur)]."""
        t = np.linspace(0, 2 * np.pi, cotes + 1); p = np.asarray(profil, float)
        G = np.stack([np.outer(np.cos(t), p[:, 0]), np.tile(p[:, 1], (cotes + 1, 1)), np.outer(np.sin(t), p[:, 0])], 2)
        self.surface(G, mat, M, teinte, rug, None if creux else (0, p[:, 1].mean(), 0), uv)

    def boule(self, r, mat, M, aplat=1.0, teinte="#ffffff", rug=.6, cotes=9, rangs=6, pointe=0.0):
        t = np.linspace(0, np.pi, rangs + 1)
        rr = np.sin(t) * r * (1 - pointe * np.cos(t) * .5)
        self.tour(np.column_stack([rr, np.cos(t) * r * aplat]), mat, M, teinte, rug, cotes)

    def bloc(self, sx, sy, sz, mat, M=None, teinte="#ffffff", rug=.8, uv=None):
        """Boîte centrée. uv impose le même cadrage à toutes les faces."""
        d = np.array([sx, sy, sz]) / 2
        for axe in range(3):
            u, v = [(2, 1), (0, 2), (0, 1)][axe]
            lu, lv = d[u] * 2, d[v] * 2; m = max(lu, lv)
            cadre = uv or (0, 0, lu / m, lv / m)
            # Le fil du bois suit la longueur de la planche.
            tourne = uv is None and mat == "bois" and lv > lu
            for s in (-1, 1):
                P = np.zeros((4, 3)); P[:, axe] = s * d[axe]
                P[:, u] = np.array([-1, 1, 1, -1]) * d[u]; P[:, v] = np.array([-1, -1, 1, 1]) * d[v]
                N = np.zeros((4, 3)); N[:, axe] = s
                miroir = (axe == 0 and s > 0) or (axe == 2 and s < 0)
                U = np.array([0, 1, 1, 0]); U = 1 - U if miroir else U
                V = np.array([1, 1, 0, 0])
                UV = np.column_stack([cadre[0] + U * (cadre[2] - cadre[0]), cadre[1] + V * (cadre[3] - cadre[1])])
                if tourne:
                    UV = np.column_stack([V * 1.0, U * lu / m])
                self._ajouter(P, N, UV, np.array([[0, 1, 2], [0, 2, 3]]), mat, M, teinte, rug)

    def barre(self, a, b, r, mat="uni", teinte="#5b5f60", rug=.5, cotes=6):
        self.boyau([a, b], [r, r], mat, None, teinte, rug, cotes)

    def boyau(self, pts, rayons, mat, M=None, teinte="#ffffff", rug=.6, cotes=6, boucle=False):
        """Tube le long de points ; rayon nul aux bouts pour fermer."""
        p = np.asarray(pts, float); d = np.gradient(p, axis=0)
        if boucle:
            d[0] = d[-1] = p[1] - p[-2]
        d /= np.linalg.norm(d, axis=1, keepdims=True)
        ref = np.array([0, 1., 0]) if abs(d[:, 1]).max() < .95 else np.array([1., 0, .02])
        a = np.cross(d, ref); a /= np.linalg.norm(a, axis=1, keepdims=True); b = np.cross(d, a)
        t = np.linspace(0, 2 * np.pi, cotes + 1); r = np.asarray(rayons, float)[None, :, None]
        G = p[None] + r * (np.cos(t)[:, None, None] * a[None] + np.sin(t)[:, None, None] * b[None])
        i = len(self.p); self.surface(G, mat, None, teinte, rug)
        # Normales rayonnantes, plus sûres que le gradient aux extrémités.
        N = (np.cos(t)[:, None, None] * a[None] + np.sin(t)[:, None, None] * b[None]).reshape(-1, 3)
        if M is None:
            M = np.eye(4)
        P = G.reshape(-1, 3); F = self.f.pop() - (self.total - len(P)); UV = self.uv.pop()
        self.p.pop(); self.n.pop(); self.c.pop(); self.total -= len(P); assert len(self.p) == i
        x, y, l, h = ATLAS[mat]
        self._ajouter(P, N, (UV - [x, y]) / [l, h], F, mat, M, teinte, rug)

    # --- Marchandises ---

    def teinter(self, ecart=.12):
        v = 1 + self.r.uniform(-ecart, ecart)
        return np.array([1, 1, 1]) * v * (1 + self.r.uniform(-ecart, ecart, 3) * .4)

    def fruit(self, genre, M):
        k = self.r.uniform(.9, 1.1); T = self.teinter(); M = M.copy(); M[:3, :3] = M[:3, :3] * k
        libre = pose(rx=self.r.uniform(-50, 50), ry=self.r.uniform(0, 360), rz=self.r.uniform(-50, 50))
        if genre == "agrume":
            self.boule(.037, "agrume", M @ libre, .96, T, .5, 9, 6)
        elif genre == "goyave":
            self.boule(.036, "avocat", M @ libre, 1.08, T * [2.6, 2.3, 1.7], .55, 9, 6, .2)
        elif genre == "mangue":
            self.boule(.043, "mangue", M @ pose(rx=80, ry=self.r.uniform(0, 360)), 1.35, T, .45, 9, 7, .15)
        elif genre == "avocat":
            self.boule(.042, "avocat", M @ pose(rx=75, ry=self.r.uniform(0, 360)), 1.45, T, .5, 9, 7, .55)
        elif genre == "tomate":
            self.boule(.033, "tomate", M @ pose(rx=self.r.uniform(-60, 60), ry=self.r.uniform(0, 360)), .85, T, .3, 9, 6)
        elif genre == "oignon":
            self.boule(.034, "oignon", M @ libre, .92, T, .45, 9, 6, -.2)
        elif genre == "safou":
            self.boule(.020, "safou", M @ pose(rx=85, ry=self.r.uniform(0, 360)), 1.8, T, .4, 7, 5)
        elif genre == "beignet":
            self.boule(.029, "beignet", M @ libre, .88, T, .55, 8, 6)

    def tas(self, genre, n, r, M):
        """Petit tas vendu à la pièce : couches en quinconce, comme sur les étals."""
        pas = {"agrume": .072, "goyave": .073, "mangue": .10, "avocat": .10, "tomate": .062, "oignon": .066, "safou": .045, "beignet": .055}[genre]
        y, rr, reste = pas * .45, r, n
        while n > 30 and reste > 0 and rr > pas:      # grand tas : remplissage en spirale
            m = min(reste, int((rr / (pas * .54)) ** 2) + 1)
            for i in range(m):
                a, q = i * 2.39996 + y * 9, pas * .54 * math.sqrt(i)
                self.fruit(genre, M @ pose(math.cos(a) * q, y, math.sin(a) * q))
            reste -= m; y += pas * .7; rr -= pas * .4
        while n <= 30 and reste > 0:
            k = 0; rayon = rr
            while reste > 0 and (rayon > pas * .45 or k == 0):
                m = max(1, int(2 * np.pi * rayon / pas)) if rayon > pas * .45 else 1
                for i in range(min(m, reste)):
                    a = 2 * np.pi * i / m + y * 9
                    self.fruit(genre, M @ pose(math.cos(a) * rayon, y, math.sin(a) * rayon))
                reste -= m; rayon -= pas; k += 1
                if rayon <= pas * .45 and rayon > 0:
                    rayon = 0 if reste > 0 and k < 9 else -1
                if rayon < 0:
                    break
            y += pas * .74; rr -= pas * .52
            if rr < 0:
                break

    def banane(self, mat, M, L=.24, r=.021, courbe=.9, cotes=6):
        t = np.array([-.5, -.485, -.3, -.1, .1, .3, .47, .5]); a = t * courbe; R = L / courbe
        p = np.column_stack([np.sin(a) * R, (1 - np.cos(a)) * R, 0 * t])
        k = self.r.uniform(.88, 1.1)
        self.boyau(p, np.array([0, .42, .92, 1.05, 1.05, .9, .42, 0]) * r * k, mat, M, self.teinter(.1), .55, cotes)

    def main(self, mat, M, doigts=5, L=.23, r=.021):
        """Main de plantains : doigts serrés, courbés ensemble, réunis à la couronne."""
        for rang in range(2):
            for d in range(doigts - rang):
                u = d - (doigts - 1 - rang) / 2
                self.banane(mat, M @ pose(u * r * 1.05, r * (1 + rang * 1.6), 0, ry=u * 5) @ pose(z=L * .45, ry=-90, rz=0), L * self.r.uniform(.93, 1.05), r, .75)
        self.boule(r * 1.6, mat, M @ pose(0, r * 1.8, -.01), .8, "#8f8a62", .85, 7, 5)

    def tas_mains(self, mat, n, M, rx=.22, rz=.16):
        for i in range(n):
            c = i / n; a = i * 2.4; q = (1 - c) ** .5
            self.main(mat, M @ pose(math.cos(a) * rx * q, c * .13, math.sin(a) * rz * q, ry=self.r.uniform(-50, 50) + 180 * (i % 2), rx=self.r.uniform(-14, 6)), 5)

    def nappe(self, sx, sz, mat, M, retombee=.14, teinte="#ffffff", ondule=.012, rug=.45):
        """Toile posée sur un plateau, avec retombée plissée."""
        def axe(s, n):
            bord = [s / 2, s / 2 + .004, s / 2 + retombee * .5, s / 2 + retombee]
            return np.concatenate([[-v for v in bord[::-1]], np.linspace(-s / 2, s / 2, n)[1:-1], bord])
        xs, zs = axe(sx, 16), axe(sz, 8); G = np.zeros((len(xs), len(zs), 3))
        for i, x in enumerate(xs):
            for j, z in enumerate(zs):
                ex, ez = max(0, abs(x) - sx / 2), max(0, abs(z) - sz / 2); e = max(ex, ez)
                w = ondule * min(1, e / .05) * (1 + math.sin((x + z) * 26))
                G[i, j] = (np.sign(x) * min(abs(x), sx / 2 + w + .006 * (ex > 0)), .004 - e, np.sign(z) * min(abs(z), sz / 2 + w + .006 * (ez > 0)))
        self.surface(G, mat, M, teinte, rug, (0, -.4, 0))

    def table(self, sx, sy, sz, M=None, teinte="#ffffff"):
        M = np.eye(4) if M is None else M
        self.bloc(sx, .03, sz, "bois", M @ pose(y=sy - .015), teinte)
        for x in (-1, 1):
            for z in (-1, 1):
                self.bloc(.05, sy - .03, .05, "bois", M @ pose(x * (sx / 2 - .05), (sy - .03) / 2, z * (sz / 2 - .05)), teinte)
            self.bloc(.03, .05, sz - .12, "bois", M @ pose(x * (sx / 2 - .05), sy * .35, 0), teinte)
        self.bloc(sx - .1, .05, .03, "bois", M @ pose(0, sy - .06, sz / 2 - .05), teinte)

    def seau(self, M, r=.15, h=.30, teinte="#e4e2da", mat="uni", anse=True):
        self.tour([(0, .005), (r * .82, .005), (r, h), (r * 1.05, h), (r * 1.05, h - .025), (r * .99, h - .025)], mat, M, teinte, .45, 14, True)
        self.tour([(r * .97, h), (r * .8, .02), (0, .02)], mat, M, teinte, .5, 14, True)
        if anse:
            t = np.linspace(0, np.pi, 9)
            self.boyau(np.column_stack([np.cos(t) * r, h - .02 - np.sin(t) * r * .5, r * .75 * np.sin(t) + .02]), [.004] * 9, "uni", M, "#8a8c8a", .4, 4)

    def plateau(self, M, r=.24, h=.05, teinte="#dfe5e4", bord="#2a4f96"):
        """Plateau ou cuvette en tôle émaillée, bord de couleur."""
        self.tour([(0, 0), (r * .72, 0), (r * .97, h)], "uni", M, teinte, .2, 20, True)
        self.tour([(r * .96, h * .95), (r * .99, h * 1.08), (r * 1.03, h * .98)], "uni", M, bord, .22, 20, True)

    def panier(self, M, r=.16, h=.24):
        self.tour([(0, .01), (r * .72, .01), (r * .82, h * .4), (r, h)], "vannerie", M, "#ffffff", .85, 14, True)
        self.tour([(r * .97, h), (r * 1.05, h + .01), (r * 1.02, h - .025)], "vannerie", M, "#d8c8a8", .85, 14, True, (0, 0, 1, .2))

    def parasol(self, x, z, couleurs, r=1.08, h=2.28, penche=4):
        """Parasol de marché à pans de couleurs passées, volants et baleines."""
        M = pose(x, 0, z) @ pose(rx=penche, rz=penche * .5)
        self.barre((x, .0, z), tuple((M @ [0, h + .04, 0, 1])[:3]), .019, "uni", "#b9bcba", .4, 8)
        self.tour([(0, .16), (.10, .16), (.21, .10), (.22, 0)], "uni", pose(x, 0, z), "#8d8a83", .9, 12)
        n = 8
        for i in range(n):
            a0, a1 = 2 * np.pi * i / n, 2 * np.pi * (i + 1) / n
            G = np.zeros((5, 7, 3))
            for u in range(5):
                a = a0 + (a1 - a0) * u / 4; creux = math.sin(np.pi * u / 4)
                for v in range(7):
                    t = v / 6; rr = r * t * (1 - .076 * creux * t)
                    G[u, v] = (math.cos(a) * rr, h - .36 * t ** 1.7 - .035 * creux * t, math.sin(a) * rr)
            c = lin(couleurs[i % len(couleurs)]); c = (c * .82 + c.mean() * .12 + .03) * self.r.uniform(.92, 1.06)     # passée au soleil
            self.surface(G, "toile", M, c, .85)
            V = np.stack([G[:, -1], G[:, -1] * [.995, 1, .995] - [0, .06, 0], G[:, -1] * [1.0, 1, 1.0] - [0, .12, 0]], 1)
            V[1::2, 2, 1] += .03
            self.surface(V, "toile", M, c * .92, .85)
            q = G[0]; self.boyau(q - [0, .012, 0], [.004] * 7, "uni", M, "#a7aaa8", .4, 4)
            m = q[4] - [0, .02, 0]; self.boyau([m, (0, h - .52, 0)], [.004, .004], "uni", M, "#a7aaa8", .4, 4)

    def bidon(self, M, teinte="#d3b23a"):
        self.bloc(.19, .27, .15, "uni", M @ pose(y=.135), teinte, .5)
        self.tour([(.028, .27), (.028, .31), (0, .31)], "uni", M @ pose(x=.05), "#a02c26", .5, 8)
        self.barre((-.07, .30, 0), (.015, .30, 0), .012, "uni", teinte, .5)
        self.p[-1] = self.p[-1] @ M[:3, :3].T + M[:3, 3]

    def pile(self, n, M, L=.36, l=.28, mats=("wax_a", "wax_b", "wax_c", "wax_d", "tissu_raye"), e=.035):
        for i in range(n):
            m = mats[self.r.integers(len(mats))]
            self.bloc(L * self.r.uniform(.94, 1.04), e, l * self.r.uniform(.94, 1.04), m, M @ pose(self.r.uniform(-.01, .01), e * (i + .5), self.r.uniform(-.01, .01), ry=self.r.uniform(-4, 4)), self.teinter(.06), .9)

    def cadre_sol(self, sx, sz, mat, M=None, teinte="#ffffff"):
        G = np.zeros((15, 11, 3)); b = self.r.uniform(0, 6, 4)
        for i in range(15):
            for j in range(11):
                x, z = (i / 14 - .5) * sx, (j / 10 - .5) * sz
                G[i, j] = (x + .012 * math.sin(z * 9 + b[0]), .012 + .007 * math.sin(x * 11 + b[1]) * math.sin(z * 13 + b[2]), z + .015 * math.sin(x * 7 + b[3]))
        self.surface(G, mat, M, teinte, .7, (0, -5, 0))

    # --- Sortie ---

    def ecrire(self, nom, ao=True):
        P, N, UV, C, F = (np.concatenate(x) for x in (self.p, self.n, self.uv, self.c, self.f))
        N = np.where(np.linalg.norm(N, axis=1, keepdims=True) < .5, [0, 1, 0], N)
        if ao:
            sol = len(P); Q = np.vstack([P, [[-6, 0, -6], [6, 0, -6], [6, 0, 6], [-6, 0, 6]]])
            arbre = BVHTree.FromPolygons([Vector(v) for v in Q], [tuple(map(int, f)) for f in F] + [(sol, sol + 2, sol + 1), (sol, sol + 3, sol + 2)])
            k = np.arange(20) + .5; el = np.arccos(np.sqrt(1 - k / 20)); az = np.pi * (1 + 5 ** .5) * k
            D = np.column_stack([np.sin(el) * np.cos(az), np.sin(el) * np.sin(az), np.cos(el)])
            for i in range(sol):
                n = N[i]; t = np.cross(n, [0, 0, 1.] if abs(n[2]) < .9 else [1., 0, 0]); t /= np.linalg.norm(t)
                o = Vector(P[i] + n * .004); W = D @ np.stack([t, np.cross(n, t), n])
                libre = 0
                for w in W:
                    d = arbre.ray_cast(o, Vector(w), .6)[3]
                    libre += 1 if d is None else (d / .6) ** .6
                C[i, :3] *= .22 + .78 * libre / 20
        C[:, :3] = np.sqrt(np.clip(C[:, :3], 0, 1))
        col = (np.clip(C, 0, 1) * 255 + .5).astype(np.uint8)
        ind = F.astype(np.uint32).ravel()
        morceaux = [P.astype("<f4").tobytes(), N.astype("<f4").tobytes(), UV.astype("<f4").tobytes(), col.tobytes(), ind.astype("<u4").tobytes()]
        vues, dec = [], 0
        for i, m in enumerate(morceaux):
            vues.append({"buffer": 0, "byteOffset": dec, "byteLength": len(m), "target": 34963 if i == 4 else 34962}); dec += len(m)
        n = len(P)
        acc = [{"bufferView": 0, "componentType": 5126, "count": n, "type": "VEC3", "min": P.min(0).tolist(), "max": P.max(0).tolist()},
               {"bufferView": 1, "componentType": 5126, "count": n, "type": "VEC3"}, {"bufferView": 2, "componentType": 5126, "count": n, "type": "VEC2"},
               {"bufferView": 3, "componentType": 5121, "normalized": True, "count": n, "type": "VEC4"},
               {"bufferView": 4, "componentType": 5125, "count": len(ind), "type": "SCALAR"}]
        g = {"asset": {"version": "2.0", "generator": "Ville Vivante tools/marche"}, "scene": 0, "scenes": [{"nodes": [0]}],
             "nodes": [{"mesh": 0, "name": nom}], "meshes": [{"name": nom, "primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2, "COLOR_0": 3}, "indices": 4, "material": 0}]}],
             "materials": [{"name": "marche"}], "accessors": acc, "bufferViews": vues, "buffers": [{"byteLength": dec}]}
        j = json.dumps(g).encode(); j += b" " * (-len(j) % 4)
        (SORTIE / f"{nom}.glb").write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + dec) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", dec, 0x004E4942) + b"".join(morceaux))
        print(f"{nom:22} {len(F):6} triangles  x {P[:,0].min():.2f}..{P[:,0].max():.2f}  z {P[:,2].min():.2f}..{P[:,2].max():.2f}  haut {P[:,1].max():.2f}")


# --- Les étals -----------------------------------------------------------------

def charrette():
    """Charrette à bras sur roues de vélo, plateau incliné, toile cirée, fruits."""
    e = Etal(1); tube = "#39403f"
    for z in (-.40, .40):
        M = pose(-.12, .33, z); t = np.linspace(0, 2 * np.pi, 25)
        e.boyau(np.column_stack([np.cos(t) * .32, np.sin(t) * .32, 0 * t]), [.017] * 25, "uni", M, "#1d1c1b", .9, 6, True)
        e.boyau(np.column_stack([np.cos(t) * .30, np.sin(t) * .30, 0 * t]), [.007] * 25, "metal", M, "#a9aaa6", .35, 5, True)
        for i in range(14):
            a = i * np.pi / 7
            e.boyau([(math.cos(a) * .025, math.sin(a) * .025, .01 * (-1) ** i), (math.cos(a + .25) * .30, math.sin(a + .25) * .30, 0)], [.0018, .0018], "uni", M, "#b5b6b2", .35, 3)
        for x in (-.12, .55, -.68):
            e.barre((x, .33 if x == -.12 else .06, z * .86), (x, .72, z * .86), .014, "rouille", "#c8ccc8")
        e.barre((-.70, .72, z * .86), (1.05, .74, z * .86), .015, "rouille", "#c8ccc8")
        e.barre((-.68, .12, z * .86), (.55, .12, z * .86), .012, "rouille", "#c8ccc8")
    e.barre((-.12, .33, -.44), (-.12, .33, .44), .014, "uni", tube)
    for x in (-.68, .55, 1.05):
        e.barre((x, .73, -.345), (x, .73, .345), .014, "rouille", "#c8ccc8")
    e.bloc(1.3, .02, .5, "bois", pose(-.06, .14, 0), "#b8a890")
    e.bloc(.34, .22, .3, "carton", pose(.3, .26, .02, ry=8)); e.bidon(pose(-.4, .15, .05, ry=20))
    P = pose(-.05, .80, 0, rx=9)
    e.bloc(1.42, .03, .84, "bois", P)
    for z in (-.42, .42):
        e.bloc(1.42, .11, .025, "bois", P @ pose(0, .05, z))
    for x in (-.71, .71):
        e.bloc(.025, .11, .84, "bois", P @ pose(x, .05, 0))
    e.nappe(1.45, .88, "toile_fleurs", P @ pose(y=.108), .12)
    F = P @ pose(y=.112)
    for i, (g, n) in enumerate([("goyave", 26), ("goyave", 24), ("agrume", 24), ("agrume", 22), ("agrume", 26)]):
        e.tas(g, n, .155, F @ pose(-.55 + i * .275, 0, -.17))
    for i, (g, n) in enumerate([("avocat", 7), ("avocat", 7), ("mangue", 7), ("mangue", 8), ("agrume", 14)]):
        e.tas(g, n, .12, F @ pose(-.55 + i * .275, 0, .22))
    e.parasol(-.72, -.36, ["#b23a30", "#d8d2c2", "#2f5f94", "#d9a93a"])
    e.ecrire("charrette_fruits")


def table_fruits():
    e = Etal(2); e.table(1.5, .72, .66)
    e.nappe(1.5, .66, "toile_fleurs", pose(y=.722), .10, "#f0e3cf")
    F = pose(y=.728)
    for i, (g, n) in enumerate([("mangue", 9), ("mangue", 9), ("avocat", 9), ("avocat", 8), ("tomate", 18)]):
        e.tas(g, n, .115, F @ pose(-.6 + i * .27, 0, .17))
    for i in range(3):      # ananas couchés et debout
        M = F @ pose(-.58 + i * .16, .075, -.17, rx=78, ry=e.r.uniform(-20, 20))
        e.boule(.07, "ananas", M, 1.35, e.teinter(), .7, 12, 9)
        for k in range(9):
            a = k * 2.4; q = .06 + .012 * k
            e.boyau([(0, .085, 0), (math.cos(a) * .03, .15, math.sin(a) * .03), (math.cos(a) * q, .24 - .008 * k, math.sin(a) * q)], [.012, .010, 0], "feuille", M, "#b9cfa0", .6, 4)
    for i in range(4):
        e.boule(.075, "papaye", F @ pose(-.02 + (i % 2) * .16, .075 + (i // 2) * .1, -.18 + .02 * i, rx=82, ry=e.r.uniform(-25, 25)), 1.7, e.teinter(), .5, 10, 8, .35)
    for i in range(3):
        e.main("plantain_mur", F @ pose(.42 + i * .11, 0, -.24, ry=(i - 1) * 9), 5, .17, .016)
    e.tas("agrume", 14, .10, F @ pose(.25, 0, -.19))
    e.panier(pose(-.45, 0, .1), .19, .26); e.tas("avocat", 12, .15, pose(-.45, .19, .1))
    e.bloc(.42, .3, .32, "carton", pose(.35, .15, 0, ry=-6))
    e.parasol(.62, -.40, ["#2d6b4b", "#dcd5c4", "#c2902e", "#dcd5c4"], penche=-4)
    e.ecrire("table_fruits")


def _demi_fut(e):
    """Demi-fût rouillé, braises, grille, plantains et prunes (safous) en cuisson."""
    t = np.linspace(np.pi, 2 * np.pi, 13)
    G = np.stack([np.stack([np.full(13, x), .62 + np.sin(t) * .23, np.cos(t) * .23], 1) for x in np.linspace(-.42, .42, 5)])
    e.surface(G, "rouille", None, "#ffffff", .8); e.surface(G * [1, 1, .95] + [0, .008, 0], "rouille", None, "#6a6461", .95)
    for x in (-.42, .42):
        c = np.array([[x, .62, 0]] * 13); e.surface(np.stack([c, G[0] * [0, 1, 1] + [x, 0, 0]]), "rouille", None, "#ffffff", .8)
        for z in (-.15, .15):
            e.barre((x * .8, .46, z), (x * .95, 0, z * 1.5), .013, "rouille", "#b0b0ac")
    B = np.zeros((9, 6, 3))
    for i in range(9):
        for j in range(6):
            B[i, j] = (-.40 + i * .1, .545 + .02 * e.r.random(), -.19 + j * .076)
    e.surface(B, "braise", None, "#ffffff", 1.0, (0, -5, 0))
    for i in range(46):
        e.boule(.024, "braise", pose(e.r.uniform(-.38, .38), .57, e.r.uniform(-.17, .17), rx=e.r.uniform(0, 180), ry=e.r.uniform(0, 180)), .8, e.teinter(.3), 1.0, 5, 3)
    for z in np.linspace(-.24, .24, 13):
        e.barre((-.47, .645, z), (.47, .645, z), .0035, "metal", "#6f6e6a", .45, 4)
    for x in (-.45, 0, .45):
        e.barre((x, .638, -.25), (x, .638, .25), .005, "metal", "#6f6e6a", .45, 4)
    for i in range(9):
        e.banane("plantain_mur", pose(-.36 + i * .085, .668, .10 + .015 * (i % 2), ry=90 + e.r.uniform(-9, 9), rx=90), .22, .022, .5)
    for i in range(16):
        e.fruit("safou", pose(-.36 + (i % 8) * .09, .667, -.08 - .075 * (i // 8)))


def foyer_braise():
    """Le demi-fût seul, pour une personne de la rue (residents/street_props.gd)."""
    e = Etal(3); _demi_fut(e)
    e.ecrire("foyer_braise")


def braise():
    """Plantains et prunes braisés sur un demi-fût, avec table et réserve."""
    e = Etal(3); _demi_fut(e)
    e.table(.62, .60, .42, pose(.86, 0, 0)); e.bloc(.5, .004, .34, "journal", pose(.86, .604, .0, ry=6))
    for i in range(4):
        e.banane("plantain_mur", pose(.72 + i * .055, .628, .02, ry=88, rx=90), .22, .021, .5)
    e.tas("safou", 9, .06, pose(1.03, .608, .03))
    e.plateau(pose(.98, 0, .36), .26, .11, "#d9dfdd", "#a02c2c"); e.tas("safou", 70, .175, pose(.98, .045, .36))
    e.bloc(.42, .26, .34, "jute", pose(-.72, .13, -.02, ry=12), "#6b6158", .95)
    e.boule(.24, "jute", pose(-.72, .22, -.02), .55, "#6b6158", .95, 12, 6)
    e.tas_mains("plantain_mur", 4, pose(-.72, 0, .38), .14, .06)
    e.ecrire("braise_plantain")


def arachides():
    """Arachides bouillies sur plateaux, arachides grillées en bouteilles."""
    e = Etal(4)
    for x, z, r, h, c in ((-.48, .1, .16, .34, "#dcdad0"), (.02, .16, .17, .40, "#b8bdb9"), (.50, .1, .15, .32, "#3d7a63")):
        e.seau(pose(x, 0, z), r, h, c); e.plateau(pose(x, h, z), .25, .045)
        G = np.zeros((13, 7, 3))
        for i in range(13):
            for j in range(7):
                a, q = i * np.pi / 6, j / 6
                b = 0 if i in (0, 12) else e.r.uniform(-.008, .008)
                G[i, j] = (math.cos(a) * q * .215, h + .03 + .10 * (1 - q ** 1.6) + b * (j > 0), math.sin(a) * q * .215)
        G[-1] = G[0]
        e.surface(G, "cosses", pose(x, 0, z), "#ffffff", .9)
        for i in range(70):
            q = math.sqrt(e.r.random()); a = e.r.uniform(0, 6.28)
            M = pose(x + math.cos(a) * q * .21, h + .037 + .10 * (1 - q ** 1.6), z + math.sin(a) * q * .21, rx=e.r.uniform(50, 130), ry=e.r.uniform(0, 360))
            e.tour([(0, .019), (.008, .014), (.0055, 0), (.008, -.014), (0, -.019)], "arachide", M, e.teinter(.2), .9, 5)
        e.tour([(.028, 0), (.034, .05), (.030, .05)], "metal", pose(x + .05, h + .135, z), "#c9cbc7", .3, 10, True)
    e.bloc(1.3, .035, .26, "bois", pose(.02, .30, -.22)); 
    for x in (-.55, .58):
        e.bloc(.04, .29, .22, "bois", pose(x, .145, -.22))
    for i in range(11):
        M = pose(-.52 + i * .108, .318, -.22 + .05 * (i % 2))
        e.tour([(0, 0), (.033, .003), (.034, .13), (.030, .155), (.013, .20), (.013, .215)], "cosses", M, "#ffffff", .18, 10, True)
        e.tour([(.0155, .205), (.0155, .235), (0, .236)], "uni", M, ["#b3322c", "#2c5a9c", "#d9a62e"][i % 3], .5, 8)
    e.ecrire("arachides")


def bache_vivres():
    """Vivres posés au sol sur une bâche rayée."""
    e = Etal(5); e.cadre_sol(2.1, 1.05, "bache")
    e.tas_mains("plantain_vert", 13, pose(-.70, .015, -.06), .24, .26)
    def epi(M):
        e.boyau([(-.10, 0, 0), (-.085, 0, 0), (-.02, .002, 0), (.06, 0, 0), (.10, 0, 0), (.112, 0, 0)], [0, .021, .024, .020, .011, 0], "mais", M, e.teinter(.08), .5, 8)
        for k in range(3):
            e.boyau([(-.09, 0, 0), (-.05, .02 * math.cos(k * 2.1), .024 * math.sin(k * 2.1)), (-.15, .035 * math.cos(k * 2.1), .04 * math.sin(k * 2.1))], [.010, .012, 0], "feuille", M, "#d9dcae", .8, 4)
    for c in range(3):
        for i in range(8 - c * 2):
            epi(pose(-.28 + c * .045 + i * .048, .036 + c * .038, .22 + e.r.uniform(-.02, .02), ry=90 + e.r.uniform(-7, 7)))
    for c in range(3):
        for i in range(6 - c):
            r = .035 + .012 * e.r.random(); L = e.r.uniform(.26, .36)
            p = [(-L / 2, 0, 0), (-L * .4, .006, 0), (0, .012, .01), (L * .35, .0, 0), (L / 2, -.012, 0)]
            e.boyau(p, [0, r, r * 1.1, r * .7, 0], "manioc", pose(-.12 + c * .03 + i * .078, .045 + c * .066, -.24, ry=90 + e.r.uniform(-10, 10)), e.teinter(.15), .95, 8)
    for i in range(17):     # macabos
        a = i * 2.4; q = .045 * math.sqrt(i)
        e.boule(.047, "manioc", pose(.52 + math.cos(a) * q, .05 + .075 * max(0, 1 - q / .17), -.22 + math.sin(a) * q, rx=e.r.uniform(40, 120), ry=e.r.uniform(0, 360)), 1.35, e.teinter(.18), .95, 8, 6, .4)
    for i, g in enumerate(["tomate", "oignon", "tomate"]):
        e.plateau(pose(.42 + i * .27, .012, .27), .125, .04, ["#c9d5d6", "#d8d4c5", "#c9d5d6"][i]); e.tas(g, 14, .088, pose(.42 + i * .27, .02, .27))
    for i in range(34):
        a, q = e.r.uniform(0, 6.28), .09 * math.sqrt(e.r.random())
        e.boyau([(-.028, 0, 0), (-.01, .004, 0), (.012, .003, 0), (.034, -.004, 0)], [.004, .009, .007, 0], "piment", pose(.88 + math.cos(a) * q, .03 + .02 * e.r.random(), -.2 + math.sin(a) * q, ry=e.r.uniform(0, 360)), e.teinter(.15), .3, 5)
    for i in range(5):      # légumes-feuilles en bottes
        for k in range(12):
            a = e.r.uniform(-.5, .5)
            e.boyau([(0, .02, 0), (.09, .035 + .02 * e.r.random(), a * .06), (.2, .03 + .03 * e.r.random(), a * .2)], [.004, .017, 0], "feuille", pose(.16 + i * .0, .01 + i * .012, -.40 + i * .02, ry=e.r.uniform(-12, 12)), e.teinter(.25), .7, 4)
    e.ecrire("bache_vivres")


def tomates():
    """Paniers tressés de tomates, sac d'oignons, cageot de piments."""
    e = Etal(6)
    for i, (x, z, r) in enumerate([(-.55, .16, .17), (-.18, .20, .16), (.18, .17, .17), (-.38, -.18, .16), (.02, -.17, .17)]):
        e.panier(pose(x, 0, z, rx=e.r.uniform(-3, 3)), r, .27); e.tas("tomate", 34, r * .86, pose(x, .225, z))
    e.tour([(0, 0), (.19, .01), (.22, .15), (.21, .34), (.23, .37), (.20, .36), (.17, .30), (0, .30)], "jute", pose(.55, 0, -.12), "#ffffff", .95, 14, True)
    e.tas("oignon", 40, .165, pose(.55, .29, -.12))
    e.bloc(.44, .015, .3, "bois", pose(.60, .06, .27)); 
    for z in (.12, .42):
        for y in (.05, .12):
            e.bloc(.44, .05, .012, "bois", pose(.60, y, z), "#d9c9a8")
    for x in (.38, .82):
        e.bloc(.012, .15, .3, "bois", pose(x, .08, .27), "#d9c9a8")
    for i in range(110):
        e.boyau([(-.028, 0, 0), (-.01, .004, 0), (.012, .003, 0), (.034, -.004, 0)], [.004, .009, .007, 0], ["piment", "piment", "plantain_vert"][i % 3], pose(.60 + e.r.uniform(-.18, .18), .10 + .04 * e.r.random(), .27 + e.r.uniform(-.11, .11), ry=e.r.uniform(0, 360)), e.teinter(.15), .3, 4)
    e.ecrire("paniers_tomates")


def kiosque():
    """Kiosque métallique de transfert d'argent et de crédit, service fictif du jeu."""
    e = Etal(7); bleu = "#0f6f8a"; X, Z, H = 1.10, .92, 2.12
    e.bloc(X + .06, .10, Z + .06, "uni", pose(y=.05), "#6f7472", .6); e.bloc(X, .02, Z, "metal", pose(y=.11), "#777b7a", .6)
    for x in (-1, 1):
        for z in (-1, 1):
            e.bloc(.06, H, .06, "uni", pose(x * (X / 2 - .03), H / 2, z * (Z / 2 - .03)), bleu, .4)
        e.bloc(.02, .92, Z - .1, "uni", pose(x * (X / 2 - .02), .56, 0), bleu, .4)
    e.bloc(X - .1, .92, .02, "uni", pose(0, .56, Z / 2 - .02), bleu, .4)
    e.bloc(X - .1, 1.9, .02, "metal", pose(0, 1.05, -Z / 2 + .02), "#2a7f96", .5)
    e.bloc(.80, .80, .012, "kiosque_bas", pose(0, .56, Z / 2 - .004), "#ffffff", .4, (0, 0, 1, 1))
    for s in (-1, 1):
        e.bloc(.74, .80, .012, "kiosque_bas", pose(s * (X / 2 - .004), .56, 0, ry=90), "#ffffff", .4, (0, 0, 1, 1))
    e.bloc(X + .02, .03, .34, "bois", pose(0, 1.04, Z / 2 - .05), "#d8c8b0", .5)
    for x in np.linspace(-X / 2 - .3, X / 2 + .3, 24):       # grillage du guichet, en losanges
        for s in (-1, 1):
            t0, t1 = sorted(((-X / 2 + .05 - x) / (s * .4), (X / 2 - .05 - x) / (s * .4))); t0, t1 = max(0, t0), min(1, t1)
            if t1 - t0 > .05:
                e.barre((x + s * .4 * t0, 1.42 + .54 * t0, Z / 2 - .02), (x + s * .4 * t1, 1.42 + .54 * t1, Z / 2 - .02), .003, "uni", "#b9bdba", .4, 3)
    for s in (-1, 1):
        for y in np.linspace(1.12, 1.92, 10):
            e.barre((s * (X / 2 - .02), y, -Z / 2 + .05), (s * (X / 2 - .02), y, Z / 2 - .05), .003, "uni", "#b9bdba", .4, 3)
        for z in np.linspace(-Z / 2 + .08, Z / 2 - .08, 10):
            e.barre((s * (X / 2 - .02), 1.06, z), (s * (X / 2 - .02), 1.96, z), .003, "uni", "#b9bdba", .4, 3)
        e.barre((s * .48, 1.7, Z / 2), (s * .48, 1.96, Z / 2 + .48), .008, "uni", "#8d9290")
    e.bloc(X, .02, .56, "metal", pose(0, 1.98, Z / 2 + .25, rx=9), "#2a7f96", .5)
    e.bloc(X + .16, .05, Z + .14, "metal", pose(0, H, 0), "#c5c9c6", .5)
    e.bloc(X + .10, .30, .10, "kiosque_haut", pose(0, H + .16, Z / 2 - .02), "#ffffff", .4, (0, 0, 1, 1))
    for i in range(6):
        e.bloc(.075, .11, .004, ["coques", "journal", "savon"][i % 3], pose(-.40 + i * .16, 1.02 + .33, Z / 2 - .03, rx=-4), "#ffffff", .5, (0, 0, .3, .4))
    e.bloc(.075, .012, .15, "uni", pose(.2, 1.062, Z / 2 - .02, ry=20), "#15181b", .2); e.bloc(.15, .02, .21, "carton", pose(-.15, 1.066, Z / 2 - .03, ry=-8), "#5f7ea6", .8)
    e.ecrire("kiosque_monisawa")


def friperie():
    """Portant de vêtements d'occasion et table de pagnes."""
    e = Etal(8)
    for x in (-.95, .55):
        for z in (-.22, .22):
            e.barre((x, 0, z - .12), (x, 1.62, -.12), .013, "metal", "#9a9d9b", .4)
    e.barre((-1.0, 1.62, -.12), (.6, 1.62, -.12), .014, "metal", "#9a9d9b", .4)
    genres = ["tissu_raye", "jean", "wax_b", "tissu_carreaux", "uni", "wax_a", "uni", "jean", "wax_d", "tissu_raye", "uni", "wax_c", "tissu_carreaux", "uni"]
    teintes = ["#c9d2dd", "#ffffff", "#ffffff", "#d98f8a", "#a83246", "#ffffff", "#e9e4d6", "#b9c4d2", "#ffffff", "#e2c79a", "#2d5a4a", "#ffffff", "#9fb4c8", "#c98a2b"]
    for i, (g, c) in enumerate(zip(genres, teintes)):
        x = -.90 + i * .108; L = e.r.uniform(.62, .95) if g != "jean" else .95; l = .21 if g != "jean" else .17; b = e.r.uniform(0, 6)
        for s in (-1, 1):
            G = np.zeros((11, 9, 3))
            for a in range(11):
                u = a / 10 * 2 - 1
                for k in range(9):
                    v = k / 8
                    ep = .06 * abs(u) ** 1.5 * (1 - v)              # épaules tombantes
                    q = l * (1 + .10 * v)
                    G[a, k] = (s * (.018 + .012 * v * (1 + math.sin(u * 7 + b + v * 2))) * (1 - abs(u) ** 6), 1.56 - ep - v * L, u * q)
            e.surface(G, g, pose(x, 0, -.12, ry=e.r.uniform(-9, 9)), c, .92)
            if g != "jean":
                S = np.zeros((4, 5, 3))
                for a in range(4):
                    for k in range(5):
                        S[a, k] = (s * .016 * math.sin(a / 3 * np.pi) + s * .004, 1.51 - k * .065 - a * .012, (l * .92 + .035 * a + k * .006))
                for m in (-1, 1):
                    e.surface(S * [1, 1, m], g, pose(x, 0, -.12), c, .92)
        e.boyau([(x, 1.55, -.12), (x, 1.60, -.12), (x, 1.645, -.11), (x, 1.64, -.135)], [.003] * 4, "uni", None, "#b7b9b6", .4, 4)
    e.table(1.15, .55, .42, pose(-.12, 0, .30))
    e.nappe(1.15, .42, "wax_c", pose(-.12, .553, .30), .16, rug=.9)
    for i in range(4):
        e.pile([5, 7, 4, 6][i], pose(-.52 + i * .27, .56, .30), .24, .30)
    for k in range(4):          # chaussures d'occasion au sol, par paires
        for s in (-1, 1):
            M = pose(.72 + (k % 2) * .24 + s * .05, 0, .12 + (k // 2) * .34, ry=e.r.uniform(-5, 5)); c = ["#e8e6df", "#1f1d1c", "#7a4a2a", "#a33b34"][k]
            e.boule(.045, "uni", M @ pose(0, .045, .055), .8, c, .6, 9, 6); M2 = M @ pose(0, .05, -.03)
            e.tour([(.030, .05), (.042, 0), (.044, -.035), (0, -.036)], "uni", M2, c, .6, 9, True)
            e.bloc(.082, .02, .24, "uni", M @ pose(0, .011, .01), "#dcd9d0" if k != 1 else "#2a2624", .7)
    e.ecrire("friperie")


def telephonie():
    """Table de coques, chargeurs et lunettes sous un parasol."""
    e = Etal(9); e.table(1.12, .70, .56, teinte="#d9c6ac"); e.nappe(1.12, .56, "uni", pose(y=.702), .22, "#27466e", rug=.8)
    P = pose(0, .98, -.12, rx=62)
    e.bloc(1.02, .02, .52, "uni", P, "#e4e2da", .7)
    for i in range(10):
        for j in range(4):
            c = ["#22252b", "#a83246", "#2d5f9e", "#d8c7a0", "#3c7a5a", "#c98a2b", "#6b4a8a", "#e4e4e0"][e.r.integers(8)]
            M = P @ pose(-.45 + i * .1, .018, -.19 + j * .126)
            e.bloc(.072, .012, .11, "uni", M, c, .35); e.bloc(.024, .014, .028, "uni", M @ pose(-.018, .001, -.034), "#101214", .2)
    for i in range(9):          # lunettes
        M = pose(-.46 + i * .115, .722, .20); c = ["#171616", "#5a3420", "#1f2f4a"][i % 3]
        for s in (-1, 1):
            e.tour([(0, .003), (.021, .002), (.023, 0), (.021, -.002)], "uni", M @ pose(s * .026, .02, 0, rx=80), c, .12, 10)
            e.barre((0, 0, 0), (0, 0, -.1), .002, "uni", c, .3, 3); e.p[-1] = e.p[-1] + (M @ [s * .048, .022, 0, 1])[:3]
    for i in range(7):          # câbles enroulés
        t = np.linspace(0, 4 * np.pi, 25); M = pose(-.42 + i * .14, .712, .08)
        e.boyau(np.column_stack([np.cos(t) * .032, .004 + t * .0007, np.sin(t) * .032]), [.003] * 25, "uni", M, ["#eeeeea", "#1b1b1b"][i % 2], .5, 4)
        e.bloc(.03, .03, .04, "uni", M @ pose(.05, .012, 0), ["#eeeeea", "#1b1b1b"][i % 2], .4)
    e.parasol(-.62, -.30, ["#1f5f86", "#e0dbce", "#1f5f86", "#c94f34"], 1.02, 2.24, 3)
    e.bloc(.5, .34, .012, "telephones", pose(.25, .48, .515, rx=-3), "#ffffff", .5, (0, 0, 1, 1))
    e.ecrire("telephonie")


def beignets():
    """Beignets, haricots et bouillie : foyer, marmites, bassines, banc."""
    e = Etal(10)
    for a in (90, 210, 330):
        q = math.radians(a); e.bloc(.14, .22, .12, "uni", pose(-.62 + math.cos(q) * .19, .11, -.02 + math.sin(q) * .19, ry=-a), "#5f5a55", .95)
    for i in range(6):
        a = i * 1.05; e.boyau([(-.62 + math.cos(a) * .04, .04, -.02 + math.sin(a) * .04), (-.62 + math.cos(a) * .32, .05, -.02 + math.sin(a) * .32)], [.022, .026], "manioc", None, "#a99a88", .95, 6)
    e.tour([(0, .015), (.08, .02), (.10, .0)], "braise", pose(-.62, .05, -.02), "#ffffff", 1, 10)
    e.tour([(0, .20), (.12, .215), (.22, .27), (.28, .34)], "uni", pose(-.62, 0, -.02), "#1c1a19", .6, 20, True)
    e.tour([(.275, .335), (.285, .35), (.292, .335)], "uni", pose(-.62, 0, -.02), "#2a2725", .5, 20, True)
    e.tour([(0, .305), (.243, .305)], "agrume", pose(-.62, 0, -.02), "#8a6a30", .06, 20)
    for i in range(17):
        a, q = i * 2.4, .05 * math.sqrt(i); e.fruit("beignet", pose(-.62 + math.cos(a) * q, .308, -.02 + math.sin(a) * q))
    e.barre((-.50, .33, .05), (-.24, .50, .22), .006, "metal", "#a3a6a4", .35)
    e.table(1.0, .58, .52, pose(.32, 0, 0)); e.nappe(1.0, .52, "toile_fleurs", pose(.32, .583, 0), .12, "#e6efe6")
    e.plateau(pose(.08, .59, .02), .20, .10, "#dfe5e4", "#a02c2c"); e.tas("beignet", 70, .135, pose(.08, .615, .02))
    e.tour([(0, 0), (.13, 0), (.14, .16), (.145, .165)], "metal", pose(.45, .59, -.06), "#c9cbc7", .3, 18, True)
    e.tour([(0, .13), (.137, .13)], "safou", pose(.45, .59, -.06), "#c07a5a", .4, 16)
    e.barre((.50, .72, -.03), (.60, .90, .02), .006, "metal", "#c9cbc7", .3)
    e.seau(pose(.70, .59, -.06), .10, .20, "#d5603a"); e.tour([(0, .17), (.095, .17)], "uni", pose(.70, .59, -.06), "#e8dcc0", .4, 14)
    for i in range(5):
        e.tour([(0, 0), (.04, 0), (.065, .045), (.067, .046)], "uni", pose(.62, .59 + i * .013, .16), ["#e2e6e4", "#8fb3c2"][i % 2], .3, 14, True)
    e.bloc(.22, .02, .16, "journal", pose(.36, .60, .19, ry=8))
    e.seau(pose(-.22, 0, .30), .17, .34, "#3b67a0"); e.seau(pose(-.98, 0, .12), .15, .30, "#e4e2da"); e.bidon(pose(.98, 0, -.05, ry=70))
    e.bloc(.62, .42, .012, "beignets", pose(.32, .30, .39, rx=-4), "#ffffff", .55, (0, 0, 1, 1))
    e.ecrire("beignets")


def livres():
    """Librairie du poteau : livres d'occasion étalés sur une bâche."""
    e = Etal(11); e.cadre_sol(1.8, .95, "bache", teinte="#9fb0c0")
    for i in range(8):
        for j in range(3):
            cu, cv = e.r.integers(4), e.r.integers(3)
            M = pose(-.76 + i * .215, .03, -.30 + j * .28, ry=e.r.uniform(-5, 5)); n = int(e.r.integers(1, 5))
            for k in range(n):
                e.bloc(.142, .018, .205, "uni", M @ pose(y=.018 * k, ry=e.r.uniform(-4, 4)), "#ddd6c2", .9)
            e.bloc(.148, .004, .21, "livres", M @ pose(y=.018 * n - .006), "#ffffff", .45, (cu / 4 + .02, cv / 3 + .02, cu / 4 + .23, cv / 3 + .31))
    for k in range(3):
        for i in range(9):
            e.bloc(.16, .024, .22, "uni", pose(.86 + .02 * k, .03 + .025 * i, -.34 + k * .24, ry=e.r.uniform(-6, 6)), ["#2c5d86", "#a5372c", "#ddd6c2", "#3f6f4a", "#d6b24a"][e.r.integers(5)], .8)
    e.ecrire("livres_occasion")


def panneaux():
    for nom in ("coiffure", "cordonnerie", "couture", "beignets", "poisson", "photocopie", "telephones"):
        l, h = (.62, .775) if nom == "coiffure" else (.80, .60) if nom != "photocopie" else (.80, .488)
        e = Etal(20)                # chevalet posé au sol
        for s in (-1, 1):
            e.bloc(l, h, .014, nom, pose(0, h / 2 + .12, s * .13, rx=-11 * s), "#ffffff", .5, (0, 0, 1, 1))
            for x in (-1, 1):
                e.bloc(.035, h + .22, .022, "bois", pose(x * l * .47, (h + .2) / 2, s * .122, rx=-11 * s), "#c9b79c")
        e.ecrire("chevalet_" + nom)
    for nom, l, h in (("coiffure", .8, 1.0), ("cordonnerie", 1.0, .75), ("couture", 1.0, .75), ("photocopie", 1.0, .61), ("telephones", 1.0, .75), ("defense", 1.1, .67)):
        e = Etal(21); e.bloc(l, h, .02, nom, pose(0, 0, .01), "#ffffff", .55, (0, 0, 1, 1)); e.ecrire("mural_" + nom)


if __name__ == "__main__":
    import sys
    SORTIE.mkdir(parents=True, exist_ok=True)
    tout = [charrette, table_fruits, braise, foyer_braise, arachides, bache_vivres, tomates, kiosque, friperie, telephonie, beignets, livres, panneaux]
    for f in tout:
        if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]:
            f()
