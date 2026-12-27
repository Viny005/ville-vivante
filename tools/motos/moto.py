"""Motos 125 de Douala, dessins originaux : python3 moto.py taxi|route
Repère de cad.py : x vers la gauche du conducteur, s vers l'avant, z vers le haut.
Selle, poignées et repose-pieds restent là où la pose « Conduite_moto » les attend."""
import math
import os
import sys

import bpy
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(ICI, '..', 'vehicules'))
bpy.ops.wm.read_factory_settings(use_empty=True)
from cad import B, fix, lathe, mat, merge, mir, rbox, rx, tube  # noqa: E402
from gltfx import export  # noqa: E402

VAR = sys.argv[1] if len(sys.argv) > 1 else 'taxi'
TAXI = VAR == 'taxi'
NOM = {'taxi': 'moto_taxi_125', 'route': 'moto_route_125'}[VAR]
TEX, GLB = '/tmp/work/tex/', '/tmp/work/glb/'
os.makedirs(TEX, exist_ok=True)
os.makedirs(GLB, exist_ok=True)
ls = np.linspace
rad = math.radians
O = {}

# ---------- matières ----------
paint = mat('peinture_moto', '#8c1a1c' if TAXI else '#1d3f73', .26, coat=1)
black = mat('noir_satine', '#141416', .45, .2)
mat_noir = mat('plastique_noir', '#1a1a1c', .72)
rubber = mat('pneu', '#171716', .9)
chrome = mat('chrome', '#cfd1d3', .16, 1)
alu = mat('aluminium', '#94969a', .42, .9)
fonte = mat('moteur_noir', '#26272a', .5, .55) if not TAXI else alu
jante = mat('jante_moto', '#b9bbbd' if TAXI else '#202124', .3, .8)
seatm = mat('selle_simili', '#1c1a19', .6)
lens = mat('phare_verre', '#e8eef0', .02, alpha=.12, spec=.9)
refl = mat('reflecteur', '#e4e6e8', .08, 1)
red = mat('feu_rouge', '#8e0a0c', .1, coat=.6, emis=(.8, .02, .01), est=.12)
amber = mat('clignotant', '#b04c06', .12, coat=.5)
steel = mat('acier_use', '#77736d', .45, .85)
dial = mat('compteur', '#0b0d10', .2)
filet = mat('filet', '#d9d6cc' if TAXI else '#c9cdd2', .35)


def add(n, parts, m, pv=(0, 0, 0)):
    O[n] = merge(n, parts, m)
    O[n]['pv'] = pv


def paire(f):
    """Même pièce des deux côtés."""
    return [f(1), f(-1)]


def T(path, r, n=12, droit=False):
    return tube(path, r, n, sm=not droit)


def nappe(V, m, dehors):
    """Surface à partir d'une grille de points (m par rangée) ; normales lissées, tournées vers l'extérieur."""
    V = np.asarray(V, float).reshape(-1, 3)
    k = len(V)//m
    F = [[i*m+j, i*m+j+1, (i+1)*m+j+1, (i+1)*m+j] for i in range(k-1) for j in range(m-1)]
    N = np.zeros_like(V)
    for f in F:
        n = np.cross(V[f[1]]-V[f[0]], V[f[3]]-V[f[0]])+np.cross(V[f[3]]-V[f[2]], V[f[1]]-V[f[2]])
        for q in f:
            N[q] += n
    if np.allclose(V[0], V[m-1]):   # section fermée
        N[::m] += N[m-1::m]
        N[m-1::m] = N[::m]
    N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-12)
    if np.sum(N*dehors(V)) < 0:
        N = -N
    U = np.stack(np.meshgrid(ls(0, 1, k), ls(0, 1, m), indexing='ij'), -1).reshape(-1, 2)
    return fix(V, F, N, U)


def coque(sections, n=40, u=(0, 1), a=(0, 2*np.pi), off=0., nu=30, bouts=(True, True), x0=0.):
    """Volume lissé par sections (s, z, demi-largeur, haut, bas, carré). carré : 1 = ellipse, plus petit = plus anguleux."""
    from scipy.interpolate import PchipInterpolator
    S = np.array(sections, float)
    t = ls(0, 1, len(S))
    f = PchipInterpolator(t, S)
    V = []
    for uu in ls(*u, nu):
        s, z, w, h, d, c = f(uu)
        e = 1.
        if bouts[0]:
            e *= min(1, uu*14+.03)**.5
        if bouts[1]:
            e *= min(1, (1-uu)*14+.03)**.5
        for q in ls(*a, n+1):
            ca, sa = math.cos(q), math.sin(q)
            V.append([x0+(w*e+off)*np.sign(ca)*abs(ca)**c, s, z+((h if sa > 0 else d)*e+off)*np.sign(sa)*abs(sa)**c])
    zc = float(np.mean(S[:, 1]))
    return nappe(V, n+1, lambda v: v-np.array([x0, 0, zc])*[1, 0, 1]-v*[0, 1, 0])


# ---------- roues ----------
RF, RR = np.array([0, .655, .305]), np.array([0, -.625, .305])


def pave(c, d, R):
    """Pavé de gomme : cinq faces, le dessous est caché dans le pneu."""
    S = np.array([[x, y, z] for x in (-.5, .5) for y in (-.5, .5) for z in (-.5, .5)])*d*[1, 1, 1]
    S[1::2] *= [.86, .86, 1]
    faces = [[1, 3, 7, 5], [0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6]]
    dirs = [(0, 0, 1), (-1, 0, 0), (1, 0, 0), (0, -1, 0), (0, 1, 0)]
    V = np.vstack([S[f] for f in faces])
    return fix(V@R.T+c, [[4*i, 4*i+1, 4*i+2, 4*i+3] for i in range(5)], np.repeat(np.array(dirs, float), 4, 0)@R.T, np.zeros((20, 2)))


def pneu(c, w):
    h = w/2
    pr = [(.235, -h*.7), (.250, -h*.95), (.266, -h*1.0), (.284, -h*.86), (.297, -h*.55), (.303, -h*.2), (.304, 0),
          (.303, h*.2), (.297, h*.55), (.284, h*.86), (.266, h*1.0), (.250, h*.95), (.235, h*.7)]
    t = [lathe(pr, 56, 'x', c)]
    for i in range(40):
        for x, inc, dec in ((-.52, 22, 0), (0, 0, .5), (.52, -22, 0)):
            q = (i+dec)/40*2*np.pi
            R = np.array([[1, 0, 0], [0, math.cos(q), -math.sin(q)], [0, math.sin(q), math.cos(q)]])
            r = .3015 if x == 0 else .2965
            t.append(pave(c+R@np.array([x*h, 0, r]), (h*(.44 if x else .32), .027, .008),
                          R@np.array([[math.cos(rad(inc)), -math.sin(rad(inc)), 0],
                                          [math.sin(rad(inc)), math.cos(rad(inc)), 0], [0, 0, 1]])))
    return t


def roue(c, w, nom, tambour):
    h, pv = w/2, tuple(c)
    add(nom, pneu(c, w), rubber, pv)
    cercle = lathe([(.238, -h*.72), (.243, -h*.78), (.226, -h*.5), (.218, -h*.2), (.218, h*.2), (.226, h*.5),
                    (.243, h*.78), (.238, h*.72)], 56, 'x', c)
    if TAXI:   # rayons croisés
        jt = [cercle]
        for i in range(36):
            q = i/36*2*np.pi
            q2 = q+(.55 if i % 4 < 2 else -.55)
            jt.append(T([c+[(1 if i % 2 else -1)*.034, .055*math.cos(q2), .055*math.sin(q2)],
                         c+[0, .222*math.cos(q), .222*math.sin(q)]], .0018, 5, True))
    else:   # bâtons en alliage, par paires qui s'écartent vers la jante
        jt = [cercle, lathe([(.216, -h*.34), (.200, -h*.30), (.200, h*.30), (.216, h*.34)], 56, 'x', c)]
        for i in range(6):
            q = i/6*2*np.pi
            for d in (.10, -.10):
                p0 = c+[0, .045*math.cos(q+d*2.4), .045*math.sin(q+d*2.4)]
                p1 = c+[0, .208*math.cos(q+d*1.9), .208*math.sin(q+d*1.9)]
                m, L = (p0+p1)/2, np.linalg.norm(p1-p0)
                b = math.atan2(p1[2]-p0[2], p1[1]-p0[1])
                jt.append(rbox(m, (.020, L, .015), .005, 1, rot=rx(math.degrees(b))))
    add(nom+'_jante', jt, jante, pv)
    if tambour:
        add(nom+'_moyeu', [lathe([(.001, -.052), (.03, -.05), (tambour, -.045), (tambour+.002, .0), (tambour, .03), (.05, .04), (.02, .055),
                                  (.001, .056)], 40, 'x', c)]
            + [rbox(c+[-.047, .8*tambour*math.cos(k*np.pi/3), .8*tambour*math.sin(k*np.pi/3)], (.008, .010, .010), .003, 1) for k in range(6)], alu, pv)
    else:   # disque percé et moyeu fin
        from shapely.geometry import Point
        from shapely.ops import unary_union
        from cad import tri
        couronne = Point(0, 0).buffer(.122, 24).difference(Point(0, 0).buffer(.082, 24))
        couronne = couronne.difference(unary_union([Point(r*math.cos(k), r*math.sin(k)).buffer(.0055, 3)
                                                    for i in range(14) for r, k in ((.094, i/14*2*np.pi), (.110, (i+.5)/14*2*np.pi))]))
        v, f, _ = tri(couronne, .03, .02)
        D = [lathe([(.001, -.05), (.028, -.048), (.040, -.03), (.040, .03), (.028, .048), (.001, .05)], 32, 'x', c)]
        for x, sg in ((.056, 1), (.052, -1)):
            D.append(fix(np.stack([0*v[:, 0]+x, v[:, 0], v[:, 1]], 1)+c, f.tolist(), np.tile([sg, 0, 0], (len(v), 1)).astype(float), np.zeros((len(v), 2))))
        for i in range(5):
            q = i/5*2*np.pi
            D.append(T([c+[.05, .03*math.cos(q), .03*math.sin(q)], c+[.054, .088*math.cos(q+.25), .088*math.sin(q+.25)]], .006, 6, True))
        add(nom+'_moyeu', D, steel, pv)


roue(RF, .072 if TAXI else .082, 'roue_avant', .062 if TAXI else 0)
roue(RR, .088 if TAXI else .104, 'roue_arriere', .070)

# ---------- direction : tout ce qui tourne avec le guidon ----------
hd = np.array([0, .315, .90])
DIR = tuple(hd)
tubes, fourreaux = [], []
for q in (1, -1):
    haut, bas = np.array([q*.092, .255, .955]), np.array([q*.092, .655, .305])
    m_ = haut+(bas-haut)*.50
    tubes.append(T([haut, m_], .0155, 14, True))
    fourreaux += [T([m_-(bas-haut)*.02, m_+(bas-haut)*.03], .026, 14, True), T([m_, bas+(bas-haut)*.03], .0225, 14, True), rbox(bas, (.03, .045, .05), .012)]
    if not TAXI:   # soufflets de fourche
        for k in range(7):
            p = haut+(bas-haut)*(.30+.028*k)
            tubes.append(rbox(p, (.050, .050, .010), .005, 2, rot=rx(-31.6)))
add('fourche_tubes', tubes, chrome if TAXI else mat_noir, DIR)
add('fourche_fourreaux', fourreaux, alu if TAXI else black, DIR)
add('tes_fourche', [rbox((0, .270, .930), (.235, .06, .03), .012, rot=rx(-23)), rbox((0, .345, .812), (.235, .06, .035), .012, rot=rx(-23)),
                    T([(0, .27, .945), (0, .36, .79)], .022, 14, True)], black, DIR)


def gardeboue(c, r, a0, a1, w, creux=.030, n=26, m=13):
    V = []
    for q in ls(rad(a0), rad(a1), n):
        for x in ls(-1, 1, m):
            rr = r-creux*abs(x)**3
            V.append([x*w, c[1]+rr*math.cos(q), c[2]+rr*math.sin(q)])
    d = nappe(V, m, lambda v: v-c)
    # dessous et bord roulé
    e = nappe(np.array(V)-(np.array(V)-c)*[0, .012, .012], m, lambda v: c-v)
    bord = [T([V[i*m+j] for i in range(0, n-2, 3)]+[V[(n-1)*m+j]], .003, 6) for j in (0, m-1)]
    return [d, e]+bord


if TAXI:
    add('gardeboue_avant', gardeboue(RF, .338, 14, 176, .058), chrome, DIR)
    # bavette de caoutchouc, longue, comme sur beaucoup de motos-taxis
    bx = ls(-1, 1, 9)
    V = [[x*(.056+.020*t), RF[1]-.338-.012+.050*t-.012*(1-x*x)*(1-t), .335-.225*t] for t in ls(0, 1, 9) for x in bx]
    add('bavette_avant', [nappe(V, 9, lambda v: 0*v+[0, -1, 0]), nappe(np.array(V)+[0, .005, 0], 9, lambda v: 0*v+[0, 1, 0])], mat_noir, DIR)
else:
    add('gardeboue_avant', gardeboue(RF, .330, 34, 158, .062, .040), paint, DIR)
    add('bavette_avant', gardeboue(RF, .327, 150, 186, .058, .034, 10), mat_noir, DIR)
KG = 1 if TAXI else [1, .90, .90]   # le garde-boue peint est plus enveloppant
add('gardeboue_avant_supports', paire(lambda q: T([RF+[q*.05, 0, 0], RF+np.array([q*.058, -.12, .29])*KG], .005, 8, True))
    + paire(lambda q: T([RF+[q*.05, 0, 0], RF+np.array([q*.058, .16, .27])*KG], .005, 8, True)), chrome if TAXI else black, DIR)

if TAXI:
    barre = [(-.36, .165, 1.085), (-.24, .215, 1.105), (-.12, .235, 1.055), (-.05, .262, .985), (.05, .262, .985), (.12, .235, 1.055), (.24, .215, 1.105), (.36, .165, 1.085)]
else:
    barre = [(-.37, .163, 1.083), (-.25, .205, 1.095), (-.14, .238, 1.040), (-.05, .262, .985), (.05, .262, .985), (.14, .238, 1.040), (.25, .205, 1.095), (.37, .163, 1.083)]
add('guidon', [T(barre, .0112, 12)]+([] if TAXI else paire(lambda q: lathe([(.001, .012), (.014, .010), (.016, -.012)], 16, 'x', (q*.385, .156, 1.079)))), chrome if TAXI else black, DIR)
add('poignees', paire(lambda q: T([(q*.255, .209, 1.104), (q*.375, .160, 1.082)], .0175, 14, True))
    + [T([(q*(.262+.018*k), .206-.0074*k, 1.1025-.0033*k), (q*(.268+.018*k), .2035-.0074*k, 1.1015-.0033*k)], .0195, 12, True) for q in (1, -1) for k in range(6)], rubber, DIR)
add('leviers', paire(lambda q: T([(q*.20, .235, 1.105), (q*.25, .255, 1.10), (q*.36, .215, 1.082)], .006, 8))
    + paire(lambda q: rbox((q*.215, .222, 1.108), (.05, .045, .05), .012))
    + paire(lambda q: rbox((q*.243, .200, 1.100), (.034, .038, .044), .010))
    + ([] if TAXI else [rbox((-.205, .250, 1.135), (.060, .050, .036), .010)])
    + paire(lambda q: T([(q*.17, .225, 1.09), (q*.20, .21, 1.19), (q*.245, .20, 1.25)], .005, 8)), black, DIR)
if TAXI:
    dos = paire(lambda q: lathe([(.001, .028), (.030, .024), (.052, .008), (.056, -.004)], 28, 's', (q*.270, .2025, 1.275)))
    glace = paire(lambda q: lathe([(.001, -.0045), (.052, -.0045)], 28, 's', (q*.270, .2025, 1.275)))
    dos = [(v*[1, 1, 1], f, n, u) for v, f, n, u in dos]
else:
    dos = paire(lambda q: rbox((q*.285, .20, 1.272), (.130, .024, .074), .011))
    glace = paire(lambda q: rbox((q*.285, .1875, 1.272), (.112, .002, .058), .0009))
add('retroviseurs', dos, chrome if TAXI else black, DIR)
add('miroirs', glace, chrome, DIR)

# ---------- phare et compteurs ----------
Hc = np.array([0, .405, .895])
if TAXI:
    add('phare_cuve', [lathe([(.001, -.105), (.045, -.098), (.080, -.055), (.095, .0), (.097, .025)], 40, 's', Hc)]
        + paire(lambda q: rbox((q*.098, .385, .895), (.016, .10, .045), .007)), chrome, DIR)
    # visière au-dessus du phare
    V = [[(.100+.0*t)*math.cos(q), Hc[1]+.025+.060*t*math.sin(q)**.6 if math.sin(q) > 0 else Hc[1]+.025, Hc[2]+.100*math.sin(q)-.006*t] for t in ls(0, 1, 5) for q in ls(rad(12), rad(168), 21)]
    add('phare_visiere', [nappe(V, 21, lambda v: v-Hc)], chrome, DIR)
    add('phare_cercle', [lathe([(.097, .02), (.103, .028), (.100, .042), (.090, .042)], 40, 's', Hc)], chrome, DIR)
    add('phare_reflecteur', [lathe([(.001, -.03), (.03, -.024), (.06, -.002), (.091, .034)], 40, 's', Hc),
                             lathe([(.001, .012), (.009, .006), (.009, -.03)], 14, 's', Hc)], refl, DIR)
    add('phare_verre', [lathe([(.001, .058), (.05, .053), (.091, .040)], 40, 's', Hc)], lens, DIR)
    cad = [(q*.056, .325, 1.025) for q in (1, -1)]
    add('compteurs', [lathe([(.001, -.035), (.038, -.034), (.046, .010), (.043, .020)], 30, 'z', c) for c in cad]
        + [rbox((0, .330, .995), (.20, .07, .016), .007)], black, DIR)
    add('compteurs_cercles', [lathe([(.0435, .018), (.0465, .020), (.0455, .025), (.0405, .023)], 30, 'z', c) for c in cad], chrome, DIR)
    add('cadrans', [lathe([(.001, .017), (.041, .017)], 30, 'z', c) for c in cad], dial, DIR)
    add('aiguilles', [rbox((c[0]-.010, c[1]-.010, c[2]+.0185), (.030, .003, .001), .0004, 1, rot=[[.7, -.7, 0], [.7, .7, 0], [0, 0, 1]]) for c in cad], filet, DIR)
else:
    # petit carénage de tête : bouclier anguleux, optique en trapèze, bulle fumée
    def bouclier():
        V = []
        for t in ls(0, 1, 18):
            z = .775+.335*t
            w = .090+.052*math.sin(np.pi*min(1, .08+t*.98))**.75-.012*t
            for x in ls(-1, 1, 19):
                avance = .468-.10*(t-.42)**2-.22*max(0, t-.40)**1.4-.10*max(0, .25-t)
                V.append([x*w, avance-.085*abs(x)**2.4, z-.050*max(0, t-.6)/.4*abs(x)**2.2])
        return V
    ZP0, ZP1 = .838, .932
    C = np.array(bouclier())
    pl = nappe(C, 19, lambda v: 0*v+[0, 1, 0])
    # ouverture du phare
    dos_ = nappe(C-[0, .010, 0], 19, lambda v: 0*v+[0, -1, 0])
    ouvrir = lambda p: (p[0], [f for f in p[1] if not (np.all(np.abs(p[0][f][:, 0]) < .098) and ZP0-.004 < p[0][f][:, 2].mean() < ZP1+.004)], p[2], p[3])
    add('tete_carenage', [ouvrir(pl), ouvrir(dos_)], paint, DIR)
    add('phare_cuve', [rbox((0, .392, .885), (.196, .070, .110), .022)], black, DIR)
    add('phare_reflecteur', paire(lambda q: lathe([(.001, -.030), (.02, -.024), (.036, -.006), (.042, .012)], 28, 's', (q*.045, .430, .886)))
        + paire(lambda q: lathe([(.001, .006), (.007, .002), (.007, -.024)], 12, 's', (q*.045, .430, .886))), refl, DIR)
    V = [[x*.099, .468-.085*abs(x*.72)**2.4+.004, z] for z in ls(ZP0-.012, ZP1+.012, 7) for x in ls(-1, 1, 15)]
    add('phare_verre', [nappe(V, 15, lambda v: 0*v+[0, 1, 0])], lens, DIR)
    add('phare_cercle', [T([(x, .474-.085*(abs(x)/.137)**2.4, z) for x, z in ((-.098, ZP0-.010), (-.050, ZP0-.014), (0, ZP0-.015), (.050, ZP0-.014), (.098, ZP0-.010), (.101, .886), (.096, ZP1+.010), (0, ZP1+.015), (-.096, ZP1+.010), (-.101, .886))], .004, 6)], black, DIR)
    add('compteurs', [rbox((0, .308, 1.022), (.130, .075, .045), .020, rot=rx(-14)), rbox((0, .345, .985), (.14, .06, .05), .015)], black, DIR)
    add('cadrans', [rbox((0, .302, 1.0455), (.112, .055, .003), .001, 1, rot=rx(-14))], dial, DIR)
    add('aiguilles', [rbox((-.030, .302, 1.0480), (.036, .003, .001), .0004, 1), rbox((.030, .302, 1.0478), (.040, .020, .001), .0004, 1, rot=rx(-14))], filet, DIR)

yc = -.905 if TAXI else -.890
zc = .745 if TAXI else .800
add('clignotants_avant', paire(lambda q: rbox((q*.178, .36, .865), (.062, .052, .046) if TAXI else (.070, .034, .030), .022 if TAXI else .012)), amber, DIR)
add('clignotants_avant_tiges', paire(lambda q: T([(q*.09, .36, .865), (q*.15, .36, .865)], .007, 8, True)), black, DIR)
add('clignotants_arriere', paire(lambda q: rbox((q*.158, yc, zc), (.062, .052, .046) if TAXI else (.070, .034, .030), .022 if TAXI else .012)), amber)
add('clignotants_arriere_tiges', paire(lambda q: T([(q*.04, yc+.01, zc), (q*.13, yc, zc)], .007, 8, True)), black)

# ---------- cadre ----------
fr = [T([(0, .30, .86), (0, .10, .80), (0, -.20, .745)], .021), T([(0, .31, .82), (0, .27, .55), (0, .20, .33)], .019)]
for q in (1, -1):
    fr += [T([(q*.03, -.05, .76), (q*.105, -.28, .745), (q*.105, -.86, .80)], .013, 10), T([(q*.09, -.28, .74), (q*.095, -.22, .50), (q*.085, -.17, .33)], .013, 10),
           T([(q*.02, .21, .31), (q*.085, .05, .235), (q*.085, -.20, .30)], .013, 10), T([(q*.095, -.19, .36), (q*.098, -.625, .305)], .016, 10, True),
           T([(q*.10, -.62, .72), (q*.10, -.25, .46)], .010, 8, True)]
fr += [T([(-.16, .02, .262), (.16, .02, .262)], .011, 10, True), T([(-.21, -.38, .36), (.21, -.38, .36)], .010, 10, True),
       T([(.095, -.08, .30), (.105, -.08, .245)], .010, 8, True)]
add('cadre', fr, black)
# Béquille repliée pour rouler ; rotation.x = -1.15 la déploie
add('bequille', [T([(.112, -.08, .250), (.130, -.22, .238), (.150, -.345, .225)], .009, 8), rbox((.154, -.350, .222), (.040, .012, .034), .004, 1)], black, (.112, -.08, .250))
am, sp = [], []
for q in (1, -1):
    a, c = np.array([q*.128, -.50, .735]), np.array([q*.128, -.61, .335])
    am += [T([a, c], .013, 10, True), T([a+(c-a)*.60, a+(c-a)*.86], .021, 12, True), T([a+(c-a)*.03, a+(c-a)*.10], .030, 14, True)]
    k = ls(0, 1, 110)
    sp.append(tube(a+(c-a)*(.10+.56*k[:, None])+np.stack([.027*np.cos(k*2*np.pi*9), .027*np.sin(k*2*np.pi*9), 0*k], 1), .0046, 6, sm=False))
add('amortisseurs', am, black)
add('ressorts', sp, chrome if TAXI else mat('ressort_rouge', '#a81c14', .35, .2))
add('gardeboue_arriere', gardeboue(RR, .352, 30, 172, .068), chrome if TAXI else mat_noir)

# ---------- réservoir, selle, flancs ----------
if TAXI:   # goutte longue et ronde
    RES = [(.292, .862, .052, .048, .040, .92), (.24, .868, .100, .080, .060, .88), (.12, .866, .138, .102, .075, .82), (0, .856, .140, .100, .075, .80),
           (-.12, .838, .112, .074, .062, .86), (-.205, .822, .078, .040, .045, .92)]
else:      # épaules larges, creux marqués pour les genoux
    RES = [(.262, .872, .062, .050, .040, .80), (.20, .880, .122, .086, .070, .70), (.10, .882, .156, .108, .085, .66), (0, .868, .142, .098, .080, .68),
           (-.10, .844, .104, .068, .070, .76), (-.205, .820, .078, .036, .050, .86)]
add('reservoir', [coque(RES, 48, nu=34)], paint)
for_ = [coque(RES, 10, (.16, .80), (rad(a0), rad(a1)), .0012, 26) for a0, a1 in (((16, 30), (150, 164)) if TAXI else ((-12, 8), (172, 192)))]
add('reservoir_filets', for_, filet)
add('bouchon', [lathe([(.001, .016), (.026, .015), (.030, .004), (.030, -.010)], 28, 'z', (0, .10, .966 if TAXI else .990)),
                rbox((0, .10, .984 if TAXI else 1.008), (.034, .010, .006), .003, 1)], chrome)
if not TAXI:   # ouïes de part et d'autre du réservoir
    def ouie(q):
        V = []
        for t in ls(0, 1, 14):
            s, z = .285-.330*t, .800-.045*t
            h = .070*math.sin(np.pi*(.18+.70*t))**.7
            for k in ls(-1, 1, 11):
                V.append([q*(.150+.024*math.sin(np.pi*t)-.030*k*k), s-.030*k, z+h*k])
        return nappe(V, 11, lambda v: 0*v+[q, 0, 0])
    add('ouies', paire(ouie), paint)
    add('ouies_fond', [(v-[np.sign(v[0, 0])*.006, 0, 0], [f[::-1] for f in F], -n, u) for v, F, n, u in paire(ouie)], mat_noir)


def selle(U, large, haut, ep, creux):
    V = []
    for u in ls(0, 1, 40):
        s = U[0]+(U[1]-U[0])*u
        e = (min(1, u*13+.04)*min(1, (1-u)*13+.04))**.5
        w, z = large(u), haut(u)
        for x in ls(-1, 1, 21):
            V.append([x*w*(.62+.38*e), s, z-ep*(1-e)-ep*abs(x)**4.2-creux*(1-x*x)*0])
    d = nappe(V, 21, lambda v: 0*v+[0, 0, 1])
    return d


sig = lambda u, c, k: 1/(1+math.exp(-(u-c)*k))
if TAXI:   # longue et presque plate : deux passagers y tiennent
    larg, ht = lambda u: .098+.050*math.sin(np.pi*min(1, u*1.05+.05)), lambda u: .846+.020*sig(u, .5, 14)+.008*math.sin(9*u)
    add('selle', [selle((-.165, -.905), larg, ht, .095, 0), rbox((0, -.53, .765), (.215, .72, .035), .012)], seatm)
    # passepoil et coutures
    add('selle_passepoil', [T([(q*larg(u)*.985, -.165-.74*u, ht(u)-.060) for u in ls(.06, .95, 14)], .0040, 6) for q in (1, -1)]
        + [T([(x*larg(u)*.93, -.165-.74*u, ht(u)-.095*abs(x*.93)**4.2+.0005) for x in ls(-1, 1, 11)], .0022, 5) for u in (.34, .44, .54, .64, .74, .84)], mat('surpiqure', '#4b4742', .7))
else:      # deux étages
    larg, ht = lambda u: .100+.048*math.sin(np.pi*min(1, u*1.15+.05))-.045*max(0, u-.6)/.4, lambda u: .842+.066*sig(u, .56, 26)
    add('selle', [selle((-.165, -.850), larg, ht, .080, 0), rbox((0, -.50, .770), (.200, .64, .035), .012)], seatm)
    add('selle_passepoil', [T([(q*larg(u)*.985, -.165-.685*u, ht(u)-.050) for u in ls(.06, .95, 14)], .0030, 6) for q in (1, -1)], mat('surpiqure', '#7d1a16', .7))


def flanc(q, off=0., k0=-1., k1=1.):
    V = []
    for t in ls(0, 1, 14):
        s = -.165-.290*t
        for k in ls(k0, k1, 11):
            z = .635+(.105-(.045 if TAXI else .020)*t)*k+(.020 if TAXI else .055)*t
            V.append([q*(.126+off-.016*abs(k)**3-.018*abs(2*t-1)**3), s-(0 if TAXI else .035*k), z])
    return nappe(V, 11, lambda v: 0*v+[q, 0, 0])


add('caches_lateraux', paire(flanc), paint)
add('caches_fond', paire(lambda q: rbox((q*.098, -.31, .650), (.012, .24, .15), .005, 1)), mat_noir)
if TAXI:
    add('caches_filets', paire(lambda q: flanc(q, .0012, -.12, .22)), filet)
    add('coque_arriere', paire(lambda q: rbox((q*.118, -.66, .778), (.022, .44, .060), .010, rot=rx(-4))), paint)
else:
    add('coque_arriere', [coque([(-.40, .772, .118, .040, .045, .7), (-.60, .800, .116, .046, .052, .7), (-.80, .846, .088, .040, .046, .72), (-.955, .885, .042, .020, .026, .8)], 32)], paint)
    add('coque_filets', [coque([(-.40, .772, .118, .040, .045, .7), (-.60, .800, .116, .046, .052, .7), (-.80, .846, .088, .040, .046, .72), (-.955, .885, .042, .020, .026, .8)],
                               8, (.12, .86), (rad(a), rad(b)), .0012, 18) for a, b in ((-10, 8), (172, 190))], filet)

# ---------- arrière ----------
if TAXI:
    # Porte-bagages : cadre, barreaux, dosseret ; les passagers s'y tiennent
    pb = [T([(-.115, -.62, .800), (-.120, -.92, .862), (-.118, -1.115, .872), (-.060, -1.150, .873), (.060, -1.150, .873), (.118, -1.115, .872), (.120, -.92, .862), (.115, -.62, .800)], .0095, 10),
          T([(-.105, -1.135, .873), (-.098, -1.150, .985), (0, -1.153, 1.010), (.098, -1.150, .985), (.105, -1.135, .873)], .0085, 10)]
    pb += [T([(x, -.925, .868), (x, -1.148, .874)], .0055, 8, True) for x in (-.06, 0, .06)]+[T([(-.119, s, .868), (.119, s, .868)], .0055, 8, True) for s in (-.945, -1.045)]
    pb += paire(lambda q: T([(q*.118, -1.02, .868), (q*.108, -.80, .700), (q*.105, -.70, .690)], .0075, 8))
    add('porte_bagages', pb, chrome)
    # sandow enroulé
    add('sandow', [T([(-.119+.238*k/10, -1.00-.035*(k % 2), .884+.004*(k % 2)) for k in range(11)], .0045, 6)], mat('sandow', '#1c5a34', .85))
    add('feu_arriere', [rbox((0, -.945, .755), (.135, .055, .070), .022)], red)
    add('feu_arriere_support', [rbox((0, -.915, .755), (.150, .030, .085), .012)], chrome)
    yp, zp = -.990, .590
else:
    add('poignee_passager', [T([(-.105, -.60, .835), (-.130, -.80, .915), (-.095, -.965, .945), (0, -.985, .948), (.095, -.965, .945), (.130, -.80, .915), (.105, -.60, .835)], .0115, 10)], black)
    add('feu_arriere', [rbox((0, -.955, .868), (.115, .040, .036), .014), rbox((0, -.950, .840), (.070, .036, .022), .009)], red)
    yp, zp = -1.005, .610
add('support_plaque', [rbox((0, yp+.005, zp), (.175, .008, .165), .003, rot=rx(-12)), rbox((0, yp+.040, zp+.105), (.05, .06, .13), .012),
                       rbox((0, yp-.004, zp+.092), (.060, .022, .018), .006)], black)
im = Image.new('RGB', (320, 280), (222, 96, 44))
im.save(TEX+'plaque_moto.jpg')
V = np.array([[-.08, 0, -.07], [.08, 0, -.07], [.08, 0, .07], [-.08, 0, .07]])@rx(-12).T+[0, yp-.0005, zp]
add('plaque', [fix(V, [[0, 1, 2, 3]], np.tile(rx(-12)@np.array([0, -1, 0]), (4, 1)), np.array([[1, 0], [0, 0], [0, 1], [1, 1]], float))], mat('plaque_moto', (1, 1, 1), .4, img=TEX+'plaque_moto.jpg'))

# ---------- moteur ----------
inc = rx(-14 if TAXI else -22)
base = np.array([0, .055, .470])
En = [rbox((0, .015, .360), (.200, .310, .180), .060, 4), rbox((0, -.105, .425), (.185, .180, .150), .045), rbox((0, .020, .280), (.150, .240, .050), .02)]
ail = []
for i in range(10):
    ail.append(rbox(base+inc@np.array([0, 0, i*.0150]), (.152-.0045*abs(i-3), .152, .0058), .0028, 1, rot=inc))
ail += [rbox(base+inc@np.array([0, 0, .070]), (.108, .108, .150), .02, rot=inc)]
cul = [rbox(base+inc@np.array([0, 0, .172]), (.130, .140, .046), .018, rot=inc), rbox(base+inc@np.array([0, 0, .203]), (.095, .110, .030), .013, rot=inc)]
cul += [lathe([(.001, .010), (.022, .009), (.026, -.006)], 20, 'x', base+inc@np.array([q*.066, .0, .180])) if q > 0 else mir(lathe([(.001, .010), (.022, .009), (.026, -.006)], 20, 'x', base+inc@np.array([.066, .0, .180]))) for q in (1, -1)]
g = [lathe([(.001, .130), (.052, .128), (.080, .114), (.088, .092), (.090, .06)], 40, 'x', (0, .080, .345)), lathe([(.001, .126), (.048, .124), (.064, .112), (.070, .09)], 32, 'x', (0, -.078, .355))]
d = [lathe([(.001, .126), (.066, .124), (.088, .110), (.094, .09), (.095, .06)], 40, 'x', (0, .075, .348)), lathe([(.001, .120), (.036, .118), (.050, .10)], 28, 'x', (0, -.080, .340))]
vis = [lathe([(.001, .006), (.0055, .005), (.006, -.004)], 8, 'x', (.112, .080+.082*math.cos(k), .345+.082*math.sin(k))) for k in ls(0, 2*np.pi, 8)[:-1]]
vis += [mir(lathe([(.001, .006), (.0055, .005), (.006, -.004)], 8, 'x', (.106, .075+.088*math.cos(k), .348+.088*math.sin(k)))) for k in ls(0, 2*np.pi, 9)[:-1]]
add('moteur', En+[g[0], g[1]]+[mir(p) for p in d], alu if TAXI else fonte)
add('cylindre', ail, alu if TAXI else fonte)
add('culasse', cul, alu)
add('vis_carter', vis, steel)
add('carburateur', [rbox((0, -.10, .555), (.07, .11, .08), .02), lathe([(.001, .05), (.026, .048), (.030, .0), (.028, -.04)], 20, 'z', (0, -.10, .59)),
                    rbox((0, -.215, .560), (.150, .12, .16), .03), T([(0, .06, .67), (.05, .05, .725), (.03, .0, .78)], .004, 6), T([(.03, -.02, .78), (.045, -.07, .66), (.02, -.10, .60)], .004, 6)], mat_noir)
if TAXI:
    ex = [T([(-.05, .14, .56), (-.075, .235, .52), (-.10, .255, .38), (-.135, .17, .235), (-.150, -.10, .225), (-.155, -.30, .255)], .0185, 14),
          tube([(-.158, -.27, .25), (-.165, -.36, .265), (-.180, -.88, .385), (-.182, -.92, .392)], [.022, .040, .043, .030], 20, sm=False)]
    add('echappement', ex, chrome)
    add('pare_chaleur', [tube([(-.212, -.42, .285), (-.222, -.74, .36)], [.012, .012], 8, sm=False)], black)
else:      # silencieux court et relevé, tôle de protection
    ex = [T([(-.05, .16, .55), (-.070, .250, .50), (-.10, .262, .37), (-.130, .17, .235), (-.150, -.08, .235), (-.160, -.28, .290)], .0190, 14),
          tube([(-.162, -.26, .285), (-.172, -.34, .315), (-.196, -.80, .500), (-.198, -.84, .516)], [.024, .046, .050, .036], 22, sm=False)]
    add('echappement', ex, black)
    add('pare_chaleur', [rbox((-.236, -.56, .405), (.012, .34, .062), .005, 2, rot=rx(-21.9)), lathe([(.034, -.012), (.036, .0), (.022, .004)], 18, 's', (-.198, -.846, .518))], alu)
add('carter_chaine', [rbox((.115, -.35, .375), (.03, .56, .10), .014, rot=rx(6)), lathe([(.03, .012), (.082, .012), (.086, -.004)], 36, 'x', (.10, -.625, .305))] if TAXI
    else [rbox((.115, -.36, .400), (.026, .46, .040), .010, rot=rx(5)), lathe([(.074, .008), (.080, .004), (.080, -.004), (.074, -.008), (.030, -.004), (.030, .004), (.074, .008)], 36, 'x', (.104, -.625, .305)),
          T([(.104, -.62, .386), (.104, -.10, .400)], .0055, 6, True), T([(.104, -.62, .226), (.104, -.10, .318)], .0055, 6, True)], steel if TAXI else mat_noir)
add('reposepieds', paire(lambda q: T([(q*.13, .02, .262), (q*.25, .0, .268)], .0165, 12, True)) + paire(lambda q: T([(q*.17, -.38, .36), (q*.265, -.39, .365)], .0155, 12, True)), rubber)
add('pedales', [T([(.12, .13, .29), (.15, .20, .28), (.19, .21, .285)], .007, 8), T([(-.14, .02, .25), (-.17, .15, .255), (-.21, .17, .26)], .007, 8),
                T([(-.12, -.10, .36), (-.19, -.15, .44), (-.235, -.13, .475)], .008, 8)], steel)
add('avertisseur', [lathe([(.001, .020), (.030, .018), (.040, .006), (.038, -.012), (.001, -.016)], 24, 's', (q*.055, .345, .700)) for q in ((1, -1) if TAXI else (1,))], black)
cb = paire(lambda q: T([(q*.20, .245, 1.09), (q*.12, .36, 1.0), (q*.05, .32, .86), (q*.03, .18, .70)], .0035, 6))
cb += [T([(.21, .245, 1.08), (.15, .40, .92), (.075, .52, .58), (.055, .64, .35)], .0035, 6)] if TAXI else [T([(-.205, .262, 1.12), (-.14, .36, .95), (-.105, .47, .62), (-.10, .575, .40)], .0038, 6)]
add('cables', cb, rubber)

if TAXI:
    # ---------- pare-jambes ----------
    # Arceau large en deux étages, vu sur la plupart des motos-taxis
    pj = [T([(-.05, .285, .640), (-.21, .315, .630), (-.310, .315, .520), (-.295, .265, .365), (-.13, .190, .300), (.13, .190, .300), (.295, .265, .365), (.310, .315, .520), (.21, .315, .630), (.05, .285, .640)], .0125)]
    pj += paire(lambda q: T([(q*.300, .305, .455), (q*.20, .270, .450), (q*.05, .255, .460)], .009, 10))
    add('parejambes', pj, chrome)
    add('parejambes_caoutchouc', paire(lambda q: T([(q*.306, .314, .560), (q*.311, .312, .500), (q*.304, .290, .415)], .0185, 12)), rubber)
    # arceaux arrière : protègent les pieds des passagers et le silencieux
    add('arceaux_arriere', paire(lambda q: T([(q*.125, -.44, .690), (q*.235, -.47, .640), (q*.262, -.50, .520), (q*.258, -.62, .420), (q*.215, -.78, .430), (q*.115, -.80, .640)], .0095, 10)), chrome)
    # ---------- parasol long ----------
    def toile(dz=0.):
        V = []
        for t in ls(0, 1, 49):
            s = .90-2.06*t
            nervure = abs(math.sin(np.pi*t*4))   # affaissement entre cinq arceaux
            z0 = 2.045-.11*abs(2*t-1)**2.6-.018*nervure
            for x in ls(-1, 1, 25):
                w = .505-.055*abs(2*t-1)**3-.014*nervure
                V.append([x*w, s, z0-.150*abs(x)**2.2-.005*math.sin(7*x+9*t)*abs(x)-(.030+.012*math.sin(t*49))*max(0, abs(x)-.93)/.07+dz])
        return V

    def tex_toile(fn):
        W, H = 1024, 512
        im = Image.new('RGB', (W, H), (206, 203, 192))
        dr = ImageDraw.Draw(im)
        for i in range(4):   # panneaux alternés, sans inscription
            if i % 2:
                dr.rectangle([i*W//4, 0, (i+1)*W//4, H], fill=(52, 92, 140))
            dr.line([(i*W//4, 0), (i*W//4, H)], fill=(120, 116, 106), width=4)
        r = np.random.default_rng(4)
        bruit = lambda k: np.asarray(Image.fromarray((r.random((H, W))*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(k))).astype(np.float32)
        n1, n2 = (lambda a: (a-a.mean())/a.std())(bruit(38)), (lambda a: (a-a.mean())/a.std())(bruit(5))
        a = np.asarray(im).astype(np.float32)
        bord = np.abs(np.mgrid[0:H, 0:W][0]/H*2-1)
        d = np.clip(.10+.09*n1+.05*n2+.30*bord**5, 0, .6)[..., None]
        a = a*(1-d)+np.array([112, 84, 58])*d   # poussière et moisissure
        Image.fromarray(np.clip(a*(1+.02*n2[..., None]), 0, 255).astype(np.uint8)).save(fn, quality=90)
        return fn

    bache = mat('bache', (1, 1, 1), .82, img=tex_toile(TEX+'bache.jpg'))
    add('parasol_toile', [nappe(toile(), 25, lambda v: 0*v+[0, 0, 1]), nappe(toile(-.004), 25, lambda v: 0*v+[0, 0, -1])], bache)
    G = np.array(toile(-.020)).reshape(49, 25, 3)
    arm = [T(G[i, ::3], .0050, 6) for i in (1, 12, 24, 36, 47)]+[T(G[1:48:4, j], .0050, 6) for j in (3, 21)]
    # Quatre montants : devant, sur le pare-jambes et le cadre, jamais sur le guidon ; derrière, sur le porte-bagages
    arm += paire(lambda q: T([(q*.215, .316, .632), (q*.300, .420, 1.05), (q*.330, .440, 1.50), G[12, 21 if q > 0 else 3]], .0095, 10))
    arm += paire(lambda q: T([(q*.119, -1.08, .872), (q*.200, -1.05, 1.15), (q*.330, -.80, 1.65), G[36, 21 if q > 0 else 3]], .0095, 10))
    add('parasol_armature', arm, steel)
    add('parasol_attaches', [rbox((q*.215, .316, .632), (.040, .034, .034), .008) for q in (1, -1)]+[rbox((q*.119, -1.08, .872), (.034, .040, .030), .008) for q in (1, -1)], rubber)
else:
    # ---------- frein à disque, sabot, petit pare-carter ----------
    add('etrier', [rbox((.080, .585, .385), (.050, .055, .085), .014, rot=rx(35))], black, DIR)
    add('sabot', paire(lambda q: rbox((q*.080, .085, .245), (.020, .300, .090), .008, rot=rx(6)))+[rbox((0, .235, .275), (.150, .030, .090), .012, rot=rx(18))], mat_noir)
    add('parejambes', paire(lambda q: T([(q*.045, .265, .560), (q*.170, .285, .545), (q*.215, .275, .470), (q*.190, .240, .390), (q*.050, .215, .345)], .0105, 10)), black)

# ---------- assemblage ----------
root = bpy.data.objects.new(NOM, None)
bpy.context.collection.objects.link(root)
dr_ = bpy.data.objects.new('direction', None)
bpy.context.collection.objects.link(dr_)
dr_.parent = root
dr_.location = B(hd[None])[0]
for n, o in O.items():
    pv = np.array(o['pv'], float)
    del o['pv']
    me = o.data
    co = np.zeros(len(me.vertices)*3)
    me.vertices.foreach_get('co', co)
    off = B(pv[None])[0]
    me.vertices.foreach_set('co', (co.reshape(-1, 3)-off).astype(np.float32).ravel())
    if n.startswith('roue') and n.endswith(('_jante', '_moyeu')):
        o.parent = O[n.rsplit('_', 1)[0]]
    elif tuple(pv) == DIR or n.startswith('roue_avant'):
        o.parent = dr_
        o.location = off-B(hd[None])[0]
    else:
        o.parent = root
        o.location = off
bpy.ops.wm.save_as_mainfile(filepath=GLB+NOM+'.blend')
print(sorted(((sum(len(q.vertices)-2 for q in o.data.polygons), n) for n, o in O.items()), reverse=True)[:14])
print('TRI', sum(sum(len(q.vertices)-2 for q in o.data.polygons) for o in O.values()), 'pièces', len(O))
export(GLB+NOM+'.glb')
