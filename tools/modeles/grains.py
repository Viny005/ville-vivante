"""Textures de détail raccordables : pores de la peau et trames de tissu. Calculées, aucune photo.
Canaux : R et V = pente, B = creux, A = nuance. Gouttes : B = goutte, A = rang d'apparition. Usage : python3 grains.py dossier"""
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

S = 512


def flou(a, s):
    return gaussian_filter(a, s, mode='wrap')


def bruit(r, s):
    a = flou(r.normal(0, 1, (S, S)), s)
    return a / a.std()


def ecrire(chemin, h, creux, nuance, pente):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * pente
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * pente
    a = np.stack([.5 - gx, .5 + gy, creux, .5 + nuance * .16], 2)
    Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8), 'RGBA').save(chemin)


def peau(chemin):
    """Cellules irrégulières séparées par de fins sillons, un pore à certains croisements."""
    r = np.random.default_rng(12)
    n = 1500
    p = r.random((n, 2)) * S
    for _ in range(3):   # espacement plus régulier, sans grille visible
        q = np.concatenate([p + [i * S, j * S] for i in (-1, 0, 1) for j in (-1, 0, 1)])
        d, k = cKDTree(q).query(p, 7)
        v = p[:, None] - q[k[:, 1:]]
        p = (p + (v / np.maximum(d[:, 1:, None], .1) ** 2).sum(1) * 9) % S
    q = np.concatenate([p + [i * S, j * S] for i in (-1, 0, 1) for j in (-1, 0, 1)])
    y, x = np.mgrid[0:S, 0:S]
    xy = np.stack([x, y], -1).reshape(-1, 2) + np.stack([bruit(r, 5), bruit(r, 5)], -1).reshape(-1, 2) * 1.6
    d, _ = cKDTree(q).query(xy, 2)
    sillon = np.exp(-((d[:, 1] - d[:, 0]) / 2.1) ** 2).reshape(S, S)
    b = r.random((420, 2)) * S
    q = np.concatenate([b + [i * S, j * S] for i in (-1, 0, 1) for j in (-1, 0, 1)])
    d, _ = cKDTree(q).query(np.stack([x, y], -1).reshape(-1, 2))
    pore = np.exp(-(d / 3.4) ** 2).reshape(S, S)
    h = -flou(sillon, .8) * .45 - pore * .9 + bruit(r, 14) * .10
    ecrire(chemin, h, np.clip(pore * .9 + sillon * .22, 0, 1), bruit(r, 26) * .6 + bruit(r, 7) * .4, .42)


def gouttes(chemin):
    """Perles d'eau ou de sueur. B = goutte, A = rang d'apparition : les petites d'abord."""
    r = np.random.default_rng(31)
    y, x = np.mgrid[0:S, 0:S]
    h = np.zeros((S, S)); masque = np.zeros((S, S)); rang = np.ones((S, S))
    for _ in range(760):
        taille = 3.2 + 7.5 * r.random() ** 5
        cx, cy = r.random(2) * S
        dx = (x - cx + S / 2) % S - S / 2
        dy = (y - cy + S / 2) % S - S / 2
        angle = np.arctan2(dy, dx)
        bord = taille * (1 + .13 * np.sin(2 * angle + r.random() * 6) + .07 * np.sin(3 * angle + r.random() * 6))
        d = np.hypot(dx, dy) / bord
        if masque[d < 1.25].max(initial=0) > 0:   # les gouttes ne se chevauchent pas
            continue
        dome = np.sqrt(np.clip(1 - d ** 2, 0, 1)) * taille
        h = np.maximum(h, dome)
        masque = np.maximum(masque, np.clip((1.06 - d) * taille * .7, 0, 1))
        rang[d < 1.25] = np.clip(.10 + .55 * (taille - 3.2) / 7.5 + .35 * r.random(), .05, .98)
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * .25
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * .25
    a = np.stack([.5 - gx, .5 + gy, masque, rang], 2)
    Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8), 'RGBA').save(chemin)


def trame(chemin, sorte):
    r = np.random.default_rng(5)
    y, x = np.mgrid[0:S, 0:S]
    x = x + bruit(r, 9) * .55
    y = y + bruit(r, 9) * .55
    if sorte == 'toile':      # un dessus, un dessous
        P = 16
        u, v = x / P * np.pi, y / P * np.pi
        c = np.abs(np.sin(u)) ** .6 * (.5 + .5 * np.sin(v) * np.sign(np.sin(u)))
        l = np.abs(np.sin(v)) ** .6 * (.5 - .5 * np.sin(u) * np.sign(np.sin(v)))
        h = np.maximum(c, l)
    elif sorte == 'serge':    # diagonale : pantalon, jean, costume
        P = 512 / 36
        t = (x + y) / P * 2 * np.pi
        h = .5 + .5 * np.sin(t) + .22 * np.sin((x - y) / P * 4 * np.pi)
    else:                     # jersey : colonnes de mailles en V
        P = 512 / 30
        u = (x / P) % 1 - .5
        t = (y / P * 1.5 + np.abs(u) * 1.25) % 1
        h = np.exp(-((t - .5) / .27) ** 2) * (1 - np.exp(-(u / .11) ** 2) * .7) * (1 - np.exp(-((np.abs(u) - .5) / .09) ** 2))
    h = (h - h.min()) / (h.max() - h.min())
    fil = r.normal(0, 1, (S, S))
    ecrire(chemin, flou(h, .7) + flou(fil, 1.) * .22, np.clip(1 - h, 0, 1) ** 1.6, bruit(r, 18) * .5 + flou(fil, .8) * 1.1, .30)


if __name__ == '__main__':
    d = sys.argv[1]
    peau(d + '/pores.png')
    gouttes(d + '/gouttes.png')
    for s in ('toile', 'serge', 'jersey'):
        trame(f'{d}/{s}.png', s)
