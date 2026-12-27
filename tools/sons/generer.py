"""Fabrique par calcul les sons du jeu qui n'ont pas encore de vrai enregistrement.

    pip install numpy scipy      (et ffmpeg)
    python tools/sons/generer.py            tout refaire
    python tools/sons/generer.py pas coq    seulement les noms qui commencent ainsi

Les sons montés par tools/sons/monter.py ne sont pas touchés.
Chaque son a sa propre graine : en refaire un ne change pas les autres.
"""
import hashlib
import json
import subprocess
import sys
import zlib
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from scipy.signal import butter, fftconvolve, lfilter, sosfilt

FE = 44100
RACINE = Path(__file__).resolve().parents[2]
SORTIE = RACINE / "prototypes/ville_3d/sons/fichiers"
REGISTRE = RACINE / "ressources/registre.json"
SONS = {}


def son(*noms, moyenne=None, crete=None):
    """moyenne : niveau RMS visé (dBFS) d'une boucle ; crete : crête d'un son bref."""
    def inscrire(f):
        for i, nom in enumerate(noms):
            SONS[nom] = (f, i, moyenne, crete)
        return f
    return inscrire


# --- Outils ---------------------------------------------------------------------

def bruit(h, n, courbe):
    """Bruit bouclé sans raccord ; courbe : gain en fonction de la fréquence."""
    f = np.fft.rfftfreq(n, 1 / FE)
    s = courbe(np.maximum(f, 1)) * np.exp(2j * np.pi * h.random(len(f)))
    s[0] = 0
    x = np.fft.irfft(s, n)
    return x / x.std()


def bande(bas, haut, pente=0.0):
    """Passe-bande doux ; pente en puissance de f (-0,5 : rose, -1 : brun)."""
    return lambda f: (f / 1000) ** pente / np.sqrt((1 + (bas / f) ** 4) * (1 + (f / haut) ** 4))


def lente(h, n, periode, bas, haut):
    """Variation lente bouclée entre deux niveaux."""
    x = bruit(h, n, lambda f: np.where(f < 1.5 / periode, 1.0, 0.0) + 1e-9)
    return bas + (haut - bas) * (0.5 + 0.5 * np.tanh(x))


def poser(tampon, x, debut, gain=1.0):
    """Ajoute x en repassant par le début : la boucle reste continue."""
    np.add.at(tampon, (int(debut) + np.arange(len(x))) % len(tampon), gain * x)


def filtre(x, genre, f, ordre=2):
    return sosfilt(butter(ordre, f, genre, fs=FE, output="sos"), x)


def resonance(x, f, largeur):
    r = np.exp(-np.pi * largeur / FE)
    return lfilter([1 - r], [1, -2 * r * np.cos(2 * np.pi * f / FE), r * r], x)


def rue(h, duree=0.9, clarte=2500):
    """Réponse d'une rue bordée d'immeubles : quelques échos, puis une traîne."""
    n = int(duree * FE)
    t = np.arange(n) / FE
    r = filtre(h.standard_normal(n), "low", clarte) * np.exp(-t * 6.9 / duree) * 0.05
    r[0] = 1
    for retard in (0.021, 0.034, 0.052, 0.079):
        r[int(retard * FE)] += 0.25 * np.exp(-retard * 9) * h.choice([-1, 1])
    return r


def reverbe(x, r, boucle):
    y = fftconvolve(x, r)
    if boucle:
        z = np.zeros(len(x))
        poser(z, y, 0)
        return z
    return y


def temps(duree):
    return np.arange(int(duree * FE)) / FE


def cote(x, p):
    """Mono vers stéréo ; p de -1 (gauche) à 1 (droite)."""
    a = (p + 1) * np.pi / 4
    return np.stack([np.cos(a) * x, np.sin(a) * x])


# --- Pluie et orage ---------------------------------------------------------------

def gouttes(h, n, par_seconde, f_bas, f_haut, amorti):
    y = np.zeros((2, n))
    nb = int(par_seconde * n / FE)
    t = temps(0.03)
    for debut, f, p, g in zip(h.integers(0, n, nb), h.uniform(f_bas, f_haut, nb), h.uniform(-1, 1, nb), h.exponential(1, nb)):
        x = g * np.sin(2 * np.pi * f * t) * np.exp(-t * amorti * h.uniform(.6, 1.6))
        s = cote(x, p)
        poser(y[0], s[0], debut)
        poser(y[1], s[1], debut)
    return y


@son("pluie_fine", moyenne=-24)
def pluie_fine(h, _):
    n = 16 * FE
    fond = np.stack([bruit(h, n, bande(900, 9000, -.4)) for _ in range(2)]) * lente(h, n, 4, .85, 1.1)
    d = gouttes(h, n, 260, 1800, 6500, 380)
    return fond + 1.1 * d / d.std() * .7


@son("pluie_forte", moyenne=-19)
def pluie_forte(h, _):
    n = 18 * FE
    fond = np.stack([bruit(h, n, bande(180, 7500, -.55)) for _ in range(2)]) * lente(h, n, 3, .8, 1.15)
    # Averse sur les tôles : chocs graves et résonances métalliques.
    toles = np.stack([bruit(h, n, bande(300, 5000, -.2)) for _ in range(2)])
    toles *= np.abs(np.stack([bruit(h, n, bande(20, 900)) for _ in range(2)]))
    toles = sum(np.stack([resonance(c, f, 60) for c in toles]) for f in (430, 760, 1180, 1730, 2600))
    d = gouttes(h, n, 420, 700, 4200, 260)
    return fond + .55 * toles / toles.std() + .6 * d / d.std()


@son("tonnerre_1", "tonnerre_2", "tonnerre_3", crete=-1.5)
def tonnerre(h, i):
    """1 : proche et sec ; 2 : long roulement ; 3 : lointain."""
    t = temps((8, 11, 9)[i])
    n = len(t)
    enveloppe = np.zeros(n)
    for k in range((9, 16, 10)[i]):
        a = h.uniform(.05, len(t) / FE * .55) if k else .02
        enveloppe += h.uniform(.35, 1) * np.where(t > a, (1 - np.exp(-(t - a) * h.uniform(8, 40))) * np.exp(-(t - a) * h.uniform(.8, 2.4)), 0) * np.exp(-a * .28)
    y = []
    commun = h.standard_normal(n)
    for _c in range(2):
        b = .7 * commun + .7 * h.standard_normal(n)
        grave = filtre(filtre(b, "low", (170, 120, 85)[i]), "high", 24)
        milieu = filtre(b, "band", (150, 900)) * np.exp(-t * .9)
        y.append(enveloppe * (grave / grave.std() + (.55, .22, .06)[i] * milieu / milieu.std()))
    y = np.stack(y)
    if i == 0:
        craquement = filtre(h.standard_normal(n), "high", 700) * np.exp(-t * 9) * (h.random(n) < .25)
        y += 2.2 * craquement / np.abs(craquement).max()
    fin = np.clip((t[-1] - t) / 1.5, 0, 1)
    # Un seul canal : le tonnerre est placé dans l'espace par le jeu.
    return np.tanh(y.mean(axis=0) * .8) * fin


# --- Moteurs ------------------------------------------------------------------------

def moteur(h, cycles, periode, cylindres, resonances, dur, claquement, souffle, irregulier=.05):
    """Un cycle = tous les cylindres une fois. Pour un nombre entier de cycles, la boucle est exacte."""
    n = int(round(cycles * periode * FE))
    pouls = np.zeros(n)
    choc = np.zeros(n)
    force = 1 + h.normal(0, irregulier * 1.5, cylindres)
    d = int(.012 * FE)
    forme = np.exp(-np.arange(d) / FE * dur) * np.hanning(2 * d)[d:]
    grain = np.exp(-temps(.004) * 1500)
    for k in range(cycles * cylindres):
        debut = k * n / (cycles * cylindres) + h.normal(0, irregulier * .02 * periode * FE)
        g = force[k % cylindres] * h.normal(1, irregulier)
        poser(pouls, forme, debut, g)
        poser(choc, grain * h.standard_normal(len(grain)), debut + .001 * FE, g)
    pouls -= pouls.mean()
    # Deux tours pour que les filtres aient oublié le début.
    double = np.concatenate([pouls, pouls])
    corps = sum(g * (r / r.std()) for f, l, g in resonances for r in [filtre(resonance(double, f, l), "high", f * .7)[n:]])
    cliquetis = filtre(np.concatenate([choc, choc]), "band", (1100, 4800))[n:]
    air = bruit(h, n, bande(250, 3500, -.5)) * (1 + .5 * corps / np.abs(corps).max())
    return corps + claquement * cliquetis / cliquetis.std() + souffle * air


def essence(h):
    return moteur(h, 50, .08, 4, [(78, 45, .75), (165, 60, .8), (330, 120, .7), (690, 220, .4), (1400, 400, .18)], 420, .16, .34)


def bendskin(h, cycles=100):
    """Monocylindre quatre temps de petite moto, échappement sonore."""
    return moteur(h, cycles, .04, 1, [(95, 60, .45), (210, 90, .9), (480, 160, 1.), (1150, 350, .65), (2300, 700, .3)], 620, .30, .22, .08)


@son("moteur_voiture", "moteur_moto", "moteur_camion", moyenne=-20)
def moteurs(h, i):
    if i == 0:
        return essence(h)
    if i == 1:
        return bendskin(h)
    return moteur(h, 32, .133, 6, [(48, 30, .5), (96, 45, .9), (210, 90, .8), (520, 200, .5), (1100, 350, .25)], 300, .42, .35, .09)


@son("groupe", moyenne=-20)
def groupe(h, _):
    """Petit groupe électrogène : 3 000 tours par minute, ronflement à 50 Hz."""
    x = moteur(h, 200, .04, 1, [(110, 50, .5), (260, 90, 1.), (620, 180, .8), (1500, 500, .45)], 700, .35, .55, .05)
    t = np.arange(len(x)) / FE
    return x * lente(h, len(x), 3, .9, 1.08) + .35 * np.sin(2 * np.pi * 100 * t) + .15 * np.sin(2 * np.pi * 200 * t)


@son("moto_passage", crete=-3)
def moto_passage(h, _):
    boucle = bendskin(h)
    t = temps(7.5)
    # Accélération, deux changements de rapport, puis la moto s'éloigne.
    allure = np.interp(t, [0, 1.6, 1.8, 3.5, 3.75, 6, 7.5], [1.0, 1.75, 1.25, 1.9, 1.45, 1.8, 1.7])
    allure *= 1 - .07 * np.tanh((t - 3.6) * 1.6)
    x = np.interp(np.cumsum(allure) % len(boucle), np.arange(len(boucle)), boucle)
    volume = 1 / (1 + ((t - 3.6) / 1.1) ** 2) * np.clip(t / .6, 0, 1) * np.clip((7.5 - t) / 1.2, 0, 1)
    return reverbe(x * volume, rue(h, 1.1, 1800), False)[:len(t) + FE // 2] * np.clip((8 - temps(8)[:len(t) + FE // 2]) / .4, 0, 1)


@son("klaxon_1", "klaxon_2", "klaxon_3", crete=-3)
def klaxon(h, i):
    """1 : deux coups brefs ; 2 : un coup plus long ; 3 : avertisseur de moto."""
    coups = ([(0, .13), (.22, .20)], [(0, .55)], [(0, .09), (.15, .09), (.30, .16)])[i]
    notes = ([(415, 1.), (523, .8)], [(349, 1.), (440, .9)], [(620, 1.)])[i]
    t = temps(coups[-1][0] + coups[-1][1] + .1)
    x = np.zeros(len(t))
    for debut, duree in coups:
        u = t - debut
        porte = np.clip(u / .008, 0, 1) * np.clip((duree - u) / .025, 0, 1)
        for f, g in notes:
            phase = 2 * np.pi * f * (u - .004 * np.exp(-np.maximum(u, 0) * 40))
            x += g * porte * np.tanh(2.4 * np.sin(phase) + .9 * np.sin(2 * phase + .6))
    x = resonance(x, 1700 + 500 * i, 900) * 3 + resonance(x, 3000, 1400) * 1.5 + .25 * x
    return reverbe(x, rue(h, 1.0, 3200), False)


@son("ville", moyenne=-24)
def ville(h, _):
    """Rumeur lointaine : roulement, passages indistincts, klaxons presque effacés."""
    n = 32 * FE
    y = np.stack([bruit(h, n, bande(45, 420, -.8)) for _ in range(2)]) * lente(h, n, 6, .75, 1.15)
    for _ in range(13):
        d = h.uniform(4, 9)
        t = temps(d)
        x = filtre(h.standard_normal(len(t)), "band", (120, h.uniform(500, 1100))) * np.sin(np.pi * t / d) ** 2
        p = h.uniform(-.9, .9)
        s = cote(x / x.std(), p) * h.uniform(.15, .5)
        debut = h.integers(0, n)
        poser(y[0], s[0], debut)
        poser(y[1], s[1], debut)
    echo = rue(h, 1.6, 900)
    moto = bendskin(h)
    for k in range(9):
        if k < 5:
            x = klaxon(h, int(h.integers(0, 3)))
            g = h.uniform(.05, .11)
        else:
            t = temps(h.uniform(3, 5))
            v = np.interp(t, [0, t[-1] * .5, t[-1] * .55, t[-1]], [1.1, 1.8, 1.4, 1.8])
            x = np.interp(np.cumsum(v) % len(moto), np.arange(len(moto)), moto) * np.sin(np.pi * t / t[-1]) ** 2
            g = h.uniform(.10, .2)
        x = reverbe(filtre(x / np.abs(x).max(), "low", 1300), echo, False)
        s = cote(x * g * 3, h.uniform(-.8, .8))
        debut = h.integers(0, n)
        poser(y[0], s[0], debut)
        poser(y[1], s[1], debut)
    return y


# --- Voix de foule ----------------------------------------------------------------------

VOYELLES = [(730, 1250, 2500), (400, 2050, 2650), (290, 2250, 3000), (400, 800, 2500), (310, 750, 2300), (560, 1750, 2500), (560, 950, 2450)]


def parleur(h, n, hauteur, taille, debit, occupation, elan=.22):
    """Murmure sans mots : syllabes tirées au hasard, avec la mélodie de la parole."""
    y = np.zeros(n)
    pos = h.uniform(0, 1.5) * FE
    while pos < n - FE:
        syllabes = int(h.integers(4, 14))
        depart = hauteur * h.uniform(.92, 1.2)
        for k in range(syllabes):
            d = h.normal(1 / debit, .03 if k < syllabes - 1 else .02) * (1.5 if k == syllabes - 1 else 1)
            d = max(.08, d)
            t = temps(d + .03)
            f0 = depart * (1 - elan * k / syllabes) * (1 + h.normal(0, .07)) * (1 + .05 * np.sin(np.pi * t / d) + .012 * np.sin(2 * np.pi * 5.3 * t + pos))
            phase = np.cumsum(f0) / FE % 1
            # Fermeture brusque des cordes vocales : c'est elle qui donne les aigus.
            source = np.where(phase < .6, np.sin(np.pi * phase / .9) ** 2, 0)
            source = np.diff(source, prepend=0) + .01 * h.standard_normal(len(t))
            v = VOYELLES[h.integers(len(VOYELLES))]
            x = sum(g * resonance(source, f * taille, l) * a for f, l, g, a in zip(v, (80, 110, 170), (1, .7, .5), (9, 12, 16)))
            x *= np.clip(t / .025, 0, 1) * np.clip((t[-1] - t) / .05, 0, 1) * h.uniform(.55, 1.1)
            poser(y, x, pos)
            if h.random() < .6:
                c = filtre(h.standard_normal(int(.045 * FE)), "band", sorted(h.uniform(1500, 7500, 2) + [0, 600])) * np.hanning(int(.045 * FE))
                poser(y, c, pos - .03 * FE, .012 * h.uniform(.3, 1))
            pos += d * FE
        pos += h.exponential(1.4) * (1 / occupation - 1) * FE + .15 * FE
    return y / (np.sqrt((y ** 2).mean()) + 1e-9)


def assemblee(h, duree, nombre, occupation, sourd):
    n = duree * FE
    y = np.zeros((2, n))
    for k in range(nombre):
        femme = k % 2 == 0
        x = parleur(h, n, h.uniform(180, 235) if femme else h.uniform(98, 145), h.uniform(1.10, 1.2) if femme else h.uniform(.94, 1.04), h.uniform(4.6, 6.4), occupation)
        loin = h.uniform(0, 1)
        x = filtre(x, "low", sourd * (1.3 - .7 * loin), 1) * (1 - .65 * loin)
        y += cote(x, h.uniform(-.9, .9))
    r = [rue(h, .8, 2600) for _ in range(2)]
    return np.stack([reverbe(c, e, True) for c, e in zip(y, r)])


@son("foule", moyenne=-22)
def foule(h, _):
    return assemblee(h, 24, 8, .5, 3600).mean(0)


@son("marche", moyenne=-22)
def marche(h, _):
    """Voix nombreuses, appels de vendeuses sans paroles, vaisselle et caisses."""
    y = assemblee(h, 28, 22, .6, 2600).mean(0)
    n = len(y)
    y /= y.std()
    echo = rue(h, .9, 2600)
    for _ in range(7):
        t = temps(h.uniform(.5, .9))
        f0 = h.uniform(260, 340) * np.interp(t / t[-1], [0, .25, .7, 1], [.9, 1.15, 1.1, .82])
        phase = np.cumsum(f0) / FE % 1
        source = np.diff(np.where(phase < .55, np.sin(np.pi * phase / .8) ** 2, 0), prepend=0)
        v = VOYELLES[[0, 1, 5][h.integers(3)]]
        x = sum(g * resonance(source, f * 1.15, 110) for f, g in zip(v, (1, .8, .4))) * np.clip(t / .05, 0, 1) * np.clip((t[-1] - t) / .15, 0, 1)
        poser(y, reverbe(filtre(x / x.std(), "low", 2600), echo, False), h.integers(0, n), h.uniform(.35, .8))
    for _ in range(26):
        t = temps(.35)
        f = h.uniform(700, 3800)
        metal = sum(np.sin(2 * np.pi * f * r * t) * np.exp(-t * a) / r for r, a in ((1, 22), (2.76, 35), (5.4, 60)))
        bois = filtre(h.standard_normal(len(t)), "band", (180, 900)) * np.exp(-t * 60)
        poser(y, reverbe(metal if h.random() < .5 else bois * 3, echo, False), h.integers(0, n), h.uniform(.08, .4))
    return y


# --- Nature -------------------------------------------------------------------------------

@son("insectes", moyenne=-26)
def insectes(h, _):
    n = 20 * FE
    t = np.arange(n) / FE
    y = np.zeros((2, n))
    for k in range(9):
        f = h.uniform(3900, 5400)
        # Fréquences entières sur la durée : la boucle retombe juste.
        f = round(f * 20) / 20
        strophes = round(h.uniform(1.1, 2.6) * 20) / 20
        pulsations = round(h.uniform(24, 34) * 20) / 20
        porte = np.clip((np.sin(2 * np.pi * strophes * t + h.uniform(0, 6)) - h.uniform(-.2, .4)) * 6, 0, 1)
        x = np.sin(2 * np.pi * f * t + .3 * np.sin(2 * np.pi * pulsations * t)) * np.clip(np.sin(2 * np.pi * pulsations * t), 0, 1) ** 1.5 * porte
        y += cote(x * h.uniform(.15, 1) ** 1.5, h.uniform(-1, 1))
    for c in range(2):
        chant = bruit(h, n, lambda f: np.exp(-((f - 6900) / 420) ** 2)) * (1 + .5 * np.sin(2 * np.pi * 47 * t)) * lente(h, n, 5, .5, 1)
        y[c] += .16 * chant + .02 * bruit(h, n, bande(200, 2500, -.5))
    return y


@son("grenouilles", moyenne=-25)
def grenouilles(h, _):
    """Chœur de rainettes : tintements brefs, et quelques coassements graves."""
    n = 22 * FE
    y = np.zeros((2, n))
    echo = rue(h, .7, 5000)
    for k in range(13):
        aigu = k < 9
        f = h.uniform(1900, 3100) if aigu else h.uniform(480, 850)
        ecart = h.uniform(.45, 1.3) if aigu else h.uniform(1.2, 2.8)
        p, g = h.uniform(-1, 1), h.uniform(.2, 1)
        pos = h.uniform(0, ecart)
        while pos < 21.6:
            if h.random() < .8:
                if aigu:
                    t = temps(.09)
                    x = np.sin(2 * np.pi * f * (t + .35 * t * t)) * np.sin(np.pi * np.minimum(t / .09, 1)) ** .6 * np.exp(-t * 18)
                else:
                    t = temps(h.uniform(.22, .4))
                    x = np.tanh(3 * np.sin(2 * np.pi * f * t) + np.sin(4 * np.pi * f * t)) * np.clip(np.sin(2 * np.pi * h.uniform(34, 46) * t), 0, 1) * np.sin(np.pi * t / t[-1])
                s = cote(reverbe(x, echo, False), p) * g
                poser(y[0], s[0], pos * FE)
                poser(y[1], s[1], pos * FE)
            pos += ecart * h.uniform(.85, 1.2)
    return y


@son("oiseaux", moyenne=-27)
def oiseaux(h, _):
    """Phrases sifflées de petits oiseaux de jardin, à distance."""
    n = 26 * FE
    y = np.zeros((2, n))
    echo = rue(h, 1.0, 5000)
    for k in range(5):
        base, p, g = h.uniform(1700, 3300), h.uniform(-1, 1), h.uniform(.3, 1)
        motif = [(h.uniform(.8, 1.3), h.uniform(.75, 1.35), h.uniform(.06, .17)) for _ in range(int(h.integers(3, 7)))]
        pos = h.uniform(0, 4)
        while pos < 23:
            u = pos
            for a, b, d in motif:
                t = temps(d)
                f = base * (a + (b - a) * (t / d) ** 1.3) * (1 + .012 * np.sin(2 * np.pi * 38 * t))
                x = (np.sin(2 * np.pi * np.cumsum(f) / FE) + .12 * np.sin(4 * np.pi * np.cumsum(f) / FE)) * np.sin(np.pi * t / d) ** .7
                s = cote(reverbe(x, echo, False), p) * g * h.uniform(.7, 1)
                poser(y[0], s[0], u * FE)
                poser(y[1], s[1], u * FE)
                u += d + h.uniform(.02, .07)
            pos = u + h.uniform(1.5, 6)
    return y + .02 * np.stack([bruit(h, n, bande(300, 4000, -.5)) for _ in range(2)])


@son("chien", crete=-3)
def chien(h, _):
    y = np.zeros(int(3.4 * FE))
    pos = .02
    for _ in range(4):
        t = temps(.2)
        f0 = np.interp(t, [0, .035, .2], [330, 520, 250]) * h.uniform(.93, 1.07)
        phase = 2 * np.pi * np.cumsum(f0) / FE
        x = np.tanh(3 * np.sin(phase) + 1.4 * np.sin(2 * phase)) + .8 * h.standard_normal(len(t))
        x = 2 * resonance(x, 720, 180) + 1.5 * resonance(x, 1500, 260) + .8 * resonance(x, 2700, 500)
        poser(y, x * np.clip(t / .012, 0, 1) * np.exp(-t * 15), pos * FE)
        pos += h.uniform(.32, .75)
    return reverbe(y, rue(h, 1.3, 2200), False)


@son("coq", crete=-3)
def coq(h, _):
    t = temps(2.3)
    f0 = np.interp(t, [0, .10, .22, .28, .42, .52, .62, .80, 1.55, 2.05, 2.3], [430, 620, 560, 640, 760, 640, 720, 980, 900, 560, 420])
    force = np.interp(t, [0, .03, .19, .23, .27, .44, .50, .56, .8, 1.6, 2.1, 2.25, 2.3], [0, .7, .6, .03, .75, .7, .08, .8, 1, .85, .3, 0, 0])
    phase = 2 * np.pi * np.cumsum(f0 * (1 + .015 * np.sin(2 * np.pi * 24 * t))) / FE
    source = sum(np.sin(k * phase) / k ** .55 for k in range(1, 12)) + .5 * h.standard_normal(len(t)) * np.interp(t, [0, 1, 2.3], [.3, .4, 1])
    x = 2 * resonance(source, 1050, 260) + 2 * resonance(source, 2100, 320) + resonance(source, 3300, 500)
    return reverbe(x * force, rue(h, 1.5, 2600), False)


# --- Pas --------------------------------------------------------------------------------------

@son(*[f"{s}_{k}" for s in ("pas", "pas_mouille") for k in range(1, 7)], crete=-4)
def pas(h, i):
    """Semelle souple sur bitume : talon sourd, puis pointe et léger frottement."""
    mouille = i >= 6
    t = temps(.42)
    n = len(t)
    pointe = h.uniform(.07, .10)
    choc = filtre(h.standard_normal(n), "low", h.uniform(170, 240), 3)
    choc /= choc.std()
    grain = filtre(h.standard_normal(n), "band", (900, h.uniform(4200, 6000)))
    grain /= grain.std()
    u = np.maximum(t - pointe, 0)
    apres = t > pointe
    x = choc * (np.exp(-t * 75) + .5 * apres * np.exp(-u * 85)) * 1.5
    x += grain * (.35 * np.exp(-t * 130) + apres * (.30 * np.exp(-u * 55)))
    x += .05 * grain * np.exp(-((t - pointe - .06) / .035) ** 2)
    if mouille:
        eau = filtre(h.standard_normal(n), "band", (1400, 9000))
        x += .55 * eau / eau.std() * (np.exp(-((t - .03) / .02) ** 2) + .8 * np.exp(-((t - pointe - .05) / .045) ** 2))
        for _ in range(9):
            b = temps(.02)
            f = h.uniform(900, 2800)
            poser(x, np.sin(2 * np.pi * f * (b + 9 * b * b)) * np.exp(-b * 220), h.uniform(.05, .28) * FE, h.uniform(.1, .5))
    return x * np.clip((t[-1] - t) / .05, 0, 1)


def fabriquer(nom):
    f, i, moyenne, crete = SONS[nom]
    x = np.atleast_2d(f(np.random.default_rng(zlib.crc32(nom.encode())), i))
    if moyenne is not None:
        x = x * 10 ** (moyenne / 20) / np.sqrt((x ** 2).mean())
        x = np.tanh(x / .9) * .9
    else:
        x = x * 10 ** (crete / 20) / np.abs(x).max()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(FE), "-ac", str(len(x)), "-i", "-",
                    "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", "4", str(SORTIE / f"{nom}.ogg")],
                   input=x.T.astype("<f4").tobytes(), check=True)
    return f"{nom:15} {x.shape[1] / FE:5.1f} s  {'stéréo' if len(x) == 2 else 'mono':6}  crête {20 * np.log10(np.abs(x).max()):6.1f} dB"


def reels():
    """Noms des sons déjà remplacés par un vrai enregistrement, d'après le registre."""
    registre = json.loads(REGISTRE.read_text(encoding="utf-8"))
    return {Path(f["chemin"]).stem for r in registre["ressources"] if r["genre"] == "son" and r["id"] != "ville-vivante:sons" for f in r["fichiers"]}


def inscrire_au_registre():
    """Tient à jour la fiche de provenance, avec l'empreinte de chaque fichier."""
    registre, remplaces = json.loads(REGISTRE.read_text(encoding="utf-8")), reels()
    fiche = {
        "id": "ville-vivante:sons", "genre": "son", "usage": "ambiance sonore de la ville, véhicules, météo et pas",
        "source": "tools/sons/generer.py", "auteur": "projet Ville Vivante", "licence": "projet, voir LICENSE",
        "attribution_requise": False, "modifications": "création originale par synthèse, sans enregistrement ni voix réelle",
        "date_acces": "2026-12-26", "dans_le_depot": True,
        "fichiers": [{"chemin": str(f.relative_to(RACINE)), "octets": f.stat().st_size, "sha256": hashlib.sha256(f.read_bytes()).hexdigest()}
                     for f in sorted(SORTIE.glob("*.ogg")) if f.stem not in remplaces]}
    registre["ressources"] = [fiche if r["id"] == fiche["id"] else r for r in registre["ressources"]]
    REGISTRE.write_text(json.dumps(registre, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    SORTIE.mkdir(parents=True, exist_ok=True)
    voulus = [n for n in SONS if n not in reels() and (len(sys.argv) < 2 or any(n.startswith(a) for a in sys.argv[1:]))]
    with ProcessPoolExecutor() as equipe:
        for ligne in equipe.map(fabriquer, voulus):
            print(ligne, flush=True)
    inscrire_au_registre()
