"""Camion de livraison à ridelles, cabine avancée, et vélo. Formes originales, aucune marque.
Usage : python3 camion.py camion | velo"""
import bpy, sys, os, math, numpy as np
bpy.ops.wm.read_factory_settings(use_empty=True)
from cad import *; from gltfx import export
from PIL import Image, ImageDraw, ImageFont, ImageFilter
OUT = '/tmp/work/tex/'; O = {}; ls = np.linspace; VAR = sys.argv[1]
FT = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
def add(n, parts, m, pv=(0, 0, 0), par=None): O[n] = merge(n, parts, m); O[n]['pv'] = pv; O[n]['par'] = par or ''; return O[n]
rnd = lambda p, r: p.buffer(-r).buffer(2*r).buffer(-r)
def flat(n, c, w, h, face, m, pv=(0, 0, 0), par=None):
    s = 1 if face > 0 else -1; V = np.array([[-w/2, 0, -h/2], [w/2, 0, -h/2], [w/2, 0, h/2], [-w/2, 0, h/2]])+c
    U = np.array([[1, 0], [0, 0], [0, 1], [1, 1]] if s > 0 else [[0, 0], [1, 0], [1, 1], [0, 1]], float); U[:, 0] = 1-U[:, 0]
    return add(n, [fix(V, [[0, 1, 2, 3]], np.tile([0, s, 0], (4, 1)).astype(float), U)], m, pv, par)
black = mat('plastique_noir', '#17181a', .55); rubber = mat('joint_caoutchouc', '#0c0c0d', .75); chrome = mat('chrome', '#d8dadd', .12, 1); tyre = mat('pneu', '#151515', .88); under = mat('chassis', '#1d1a17', .85, .2)
steel = mat('jante', '#a5a39c', .5, .6); red = mat('feu_rouge', '#8e0a0c', .1, coat=.6, emis=(.8, .02, .01), est=.12); amber = mat('clignotant', '#a34405', .1, coat=.6); lens = mat('phare_verre', '#e8eef0', .02, alpha=.10, spec=.9); bulb = mat('ampoule', '#ffffff', .1, emis=(1, .93, .8), est=.6)
refl = mat('reflecteur', '#e0e2e4', .1, 1); seatm = mat('siege_simili', '#2a2422', .7); dashm = mat('tableau_de_bord', '#25262a', .7)
def noise(S, s, r): a = np.asarray(Image.fromarray((r.random((S, S))*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(s))).astype(np.float32); return (a-a.mean())/a.std()
def tex(fn, base, dirt, S=1024, seed=3, planks=0):
    """v = hauteur ; latérite en bas, écaillures, et planches si demandé"""
    r = np.random.default_rng(seed); y, x = np.mgrid[0:S, 0:S]/S; v = 1-y; a = np.ones((S, S, 3), np.float32)*np.array(base)/255; n1, n2, n3 = noise(S, 34, r), noise(S, 5, r), noise(S, 1.2, r)
    if planks:
        g = np.asarray(Image.fromarray((r.random((S, 12))*255).astype(np.uint8)).resize((S, S), Image.BICUBIC)).astype(np.float32); g = (g-g.mean())/g.std(); k = np.floor(v*planks); t = r.normal(0, .10, planks+1)[k.astype(int)]; a *= (1+t+.13*g+.03*n3)[..., None]; a[(v*planks) % 1 < .035] *= .22
    a *= (1+.03*n1+.012*n3)[..., None]; d = np.clip(np.clip(1-v*2.4, 0, 1)**1.4*(.6+.25*n1+.12*n2)*dirt+np.clip(n1*.6+n2*.4-1.2, 0, 1)*.15*dirt, 0, .85); a = a*(1-d[..., None])+np.array([.36, .22, .12])*d[..., None]
    im = Image.fromarray((np.clip(a, 0, 1)*255).astype(np.uint8)); dr = ImageDraw.Draw(im)
    for _ in range(40):
        X, Y = r.random(2)*S; L = r.exponential(30); dr.line([(X, Y), (X+L, Y+r.normal(0, 4))], fill=tuple(int(c*.6) for c in base), width=1)
        q = r.random()*2.4+.8; X, Y = r.random(2)*S; dr.ellipse([X-q, Y-q, X+q, Y+q], fill=(86, 52, 34))
    im.save(fn, quality=92); return fn
def dbl(fn, l1, l2, w=1024, h=256):
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(im); f = ImageFont.truetype(FT, int(h*.42)); d.text((w/2, h*.32), l1, font=f, fill=(238, 204, 60, 255), anchor='mm'); d.text((w/2, h*.76), l2, font=ImageFont.truetype(FT, int(h*.24)), fill=(240, 238, 230, 255), anchor='mm'); im.save(fn); return fn
def roue(c, R_, w, q, cr=8, jumelee=False):
    """pneu, jante tôle"""
    c = np.array(c, float); h = w/2; pr = [(R_*.60, -h*.8), (R_*.72, -h), (R_*.90, -h*1.02), (R_*.975, -h*.86)]
    for x in (-.55, 0, .55): pr += [(R_, (x-.20)*h), (R_*.972, (x-.18)*h), (R_*.972, (x+.18)*h), (R_, (x+.20)*h)]
    pr += [(R_*.975, h*.86), (R_*.90, h*1.02), (R_*.72, h), (R_*.60, h*.8)]; t = [lathe(pr, 44, 'x', c)]
    for i in range(40):
        a = i/40*2*np.pi; Q = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])
        for x in (-.82, .82): t.append(rbox(c+Q@np.array([x*h, 0, R_*.968]), (h*.42, R_*.05, R_*.05), .004, 1, rot=Q))
    j = [lathe([(R_*.60, -h*.8), (R_*.56, -h*.4), (R_*.55, 0), (R_*.57, h*.6), (R_*.61, h*.82)], 40, 'x', c), lathe([(R_*.56, q*h*.05), (R_*.40, q*h*.30), (R_*.26, q*h*.34), (R_*.24, q*h*.75), (.001, q*h*.80)], 40, 'x', c)]
    for i in range(6): a = i/6*6.283; j.append(lathe([(.001, q*h*.42), (.013, q*h*.42), (.013, q*h*.30)], 8, 'x', c+[0, R_*.33*math.cos(a), R_*.33*math.sin(a)]))
    return t, j
if VAR == 'camion':
    L0, L1 = -3.10, 1.36   # plateau
    paint = mat('peinture', (1, 1, 1), .34, coat=.8, img=tex(OUT+'camion_peinture.jpg', (232, 234, 230), 1.0)); ridel = mat('ridelle', (1, 1, 1), .8, img=tex(OUT+'camion_bois.jpg', (150, 104, 62), .8, seed=6, planks=6)); glass = mat('vitre', '#22302c', .02, alpha=.24, spec=.9)
    # cabine : volume implicite, avant à s = 3,10
    def F(x, s, z):
        ax = abs(x); w = .965-.10*np.clip((z-1.45)/.9, 0, 2)-.05*np.clip((.75-z)/.25, 0, 1)**2; g1 = ax-w; g2 = (s-(3.12-.30*np.clip((z-1.42)/.9, 0, 2)-.10*(ax/.95)**2.6-.05*np.clip((.72-z)/.2, 0, 1)**2)); g3 = 1.50-s; g4 = z-(2.38-.05*(ax/.8)**2-.10*np.clip((s-2.3)/.6, 0, 2)**2); g5 = .50-z
        return smax(smax(smax(g1, g2, .16), smax(g4, g5, .02), .13), g3, .08)
    b = Body(F, (2.25, 0), (1.9, 0)); Bray = b.ray
    def ray(kind, a, c, inside=None):   # origines adaptées à une cabine haute
        a = np.asarray(a, float); c = np.asarray(c, float); hi = 1.6
        if kind == 'top': o = np.stack([a, c, 0*a+1.4], -1); d = np.stack([0*a, 0*a, 1+0*a], -1)
        else: return Bray(kind, a, c)
        T = ls(0, hi, 90); P = o[..., None, :]+d[..., None, :]*T[:, None]; ins = b.F(P[..., 0], P[..., 1], P[..., 2]) < 0; last = np.where(ins.any(-1), 89-np.argmax(ins[..., ::-1], -1), 0); lo = T[last]; h = T[np.minimum(last+1, 89)]
        for _ in range(26): m = (lo+h)/2; p = o+d*m[..., None]; i = b.F(p[..., 0], p[..., 1], p[..., 2]) < 0; lo = np.where(i, m, lo); h = np.where(i, h, m)
        return o+d*lo[..., None]
    b.ray = ray; uvs = lambda v: np.stack([(v[:, 0]+1.2)/4.4, np.clip((v[:, 1]-.5)/1.95, 0, 1)], 1); P = lambda p, k, **q: panel(b, p, k, uvf=uvs, **q)
    G = .004; arch = Point(2.36, .42).buffer(.50, 48)
    toF = lambda s, z: (lambda q: np.stack([np.arctan2(q[:, 0], q[:, 1]-b.cf), q[:, 2]], 1))(Bray('side', np.full(len(z), s), z))
    SF = 2.86; zz = ls(.52, 2.22, 30); bord = toF(SF, zz); side = box(1.56, .52, SF, 2.27).difference(arch); door = rnd(Polygon([(1.80, .62), (1.80, 2.16), (2.52, 2.16), (2.80, 1.50), (2.82, .98), (2.62, .98), (2.62, .62)]).difference(arch.buffer(.03)), .03); dw = rnd(door.intersection(box(0, 1.42, 9, 3)).buffer(-.05), .03)
    front = Polygon(np.vstack([bord, (bord*[-1, 1])[::-1]])).buffer(0); th = lambda z: float(np.interp(z, bord[:, 1], bord[:, 0]))
    ws = rnd(Polygon([(-th(1.46)+.07, 1.46), (th(1.46)-.07, 1.46), (th(2.1)-.07, 2.12), (-th(2.1)+.07, 2.12)]), .05); grl = rnd(box(-.42, 1.06, .42, 1.22), .02)
    hl = [rnd(box(q*.72-.20, .70, q*.72+.17, .90), .03) for q in (1, -1)]; bump = front.intersection(box(-3, .50, 3, .655)); face = front.difference(box(-3, 0, 3, .662))
    add('cabine', [P(side.difference(door.buffer(G)), 'side', mirror=q) for q in (1, -1)]+[P(face.difference(ws).difference(grl).difference(unary_union(hl)), 'front', lip=.04)], paint)
    av = Bray('front', ls(-th(2.22), th(2.22), 24), np.full(24, 2.222))[:, :2]; ss_ = ls(1.53, SF, 24); xs_ = Bray('side', ss_, np.full(24, 2.272))[:, 0]
    toit = Polygon(np.vstack([np.stack([xs_, ss_], 1), av[::-1], np.stack([-xs_, ss_], 1)[::-1]])).buffer(0)
    add('pavillon_avant', [panel(b, toit, 'top', st=.05, lip=.02, uvf=lambda v: v*.05+.8)], paint)
    add('parechoc_avant', [P(bump, 'front', off=.05, lip=.07, st=.05)], black, (0, 3, .58)); add('joint_parebrise', [P(ws.buffer(.012).difference(ws.buffer(-.025)), 'front', off=.004, lip=.014)], rubber); add('parebrise', [P(ws.buffer(.004), 'front', lip=0, st=.08, off=-.004)], glass)
    add('calandre', [P(grl, 'front', lip=0, off=-.03)]+[tube(Bray('front', ls(-.40, .40, 12), np.full(12, z))-[0, .012, 0], .010, 8, sm=False) for z in (1.09, 1.14, 1.19)], black)
    for sd, q, h_ in (('g', 1, hl[0]), ('d', -1, hl[1])):
        pv = (q*.95, 2.80, 1.2); n = 'porte_avant_'+sd; add(n, [P(door.difference(dw), 'side', mirror=q)], paint, pv)
        add(n+'_vitre', [P(dw.buffer(.004), 'side', mirror=q, off=-.006, lip=0, st=.08)], glass, pv, n); add(n+'_joint', [P(dw.buffer(.008).difference(dw.buffer(-.012)), 'side', mirror=q, off=.003, lip=.012)], rubber, pv, n)
        add(n+'_garniture', [P(door.intersection(box(0, .66, 9, 1.42)).buffer(-.02), 'side', mirror=q, off=-.05, lip=0)], dashm, pv, n); h0 = Bray('side', np.array([1.93]), np.array([1.25]))[0]*[q, 1, 1]; add(n+'_poignee', [rbox(h0+[q*.014, 0, 0], (.025, .16, .032), .01)], black, pv, n)
        add(f'phare_{sd}_fond', [P(h_, 'front', lip=0, off=-.07)], refl); c = Bray('front', np.array([q*.66]), np.array([.80]))[0]-[0, .04, 0]; add(f'phare_{sd}_reflecteur', [lathe([(.001, -.03), (.04, -.02), (.078, .02)], 28, 's', c)], chrome); add(f'phare_{sd}_ampoule', [lathe([(.001, .01), (.014, .004), (.014, -.02)], 14, 's', c)], bulb); add(f'phare_{sd}_verre', [P(h_, 'front', off=.002, lip=.01)], lens)
        ci = Bray('side', np.array([2.80]), np.array([.95]))[0]*[q, 1, 1]; add('clignotant_avant_'+sd, [rbox(ci, (.02, .10, .06), .008)], amber)
        m0 = np.array([q*1.17, 2.86, 1.72]); add('retroviseur_'+sd, [rbox(m0, (.19, .07, .33), .03), tube([(q*.93, 2.80, 1.98), (q*1.10, 2.88, 1.95), m0+[0, 0, .1]], .011, 8), tube([(q*.95, 2.80, 1.45), (q*1.10, 2.88, 1.50), m0-[0, 0, .1]], .011, 8)], black); add(f'retroviseur_{sd}_miroir', [rbox(m0-[0, .035, 0], (.16, .003, .29), .0014)], chrome)
        add('marchepied_'+sd, [rbox((q*.86, 1.76, .45), (.22, .30, .04), .012)], black)
    tw = [];
    for x0 in (.45, -.15): a = np.array([x0, 3.10, 1.44]); e = Bray('front', ls(x0*.9, x0*.9-.55, 7), ls(1.50, 1.60, 7))+[0, .014, 0]; tw += [tube(e, .008, 6), tube([a, e[3]+[0, .01, 0]], .007, 6, sm=False)]
    add('essuie_glaces', tw, black)
    db_ = rbox((0, 1.545, 1.40), (1.78, .03, 1.70), .012); add('dos_cabine', [(db_[0], db_[1], db_[2], db_[3]*.05+.8)], paint); add('plancher', [rbox((0, 2.2, .74), (1.76, 1.35, .10), .02)], under)
    add('planche_de_bord', [rbox((0, 2.80, 1.28), (1.62, .36, .30), .07, 4)], dashm); C = np.array([.45, 2.44, 1.33]); Rw = rx(-52); add('volant', [tube([C+Rw@np.array([.215*math.cos(a), 0, .215*math.sin(a)]) for a in ls(0, 6.283, 29)[:-1]], .016, 12, closed=True), rbox(C+Rw@np.array([0, .03, 0]), (.40, .03, .05), .01, rot=Rw), tube([C+Rw@np.array([0, .02, 0]), C+[0, .28, -.24]], .03, 10, sm=False)], black, tuple(C))
    sg = []
    for x, w in ((.45, .52), (-.32, .88)): sg += [rbox((x, 2.02, .98), (w, .52, .16), .05, 4, puff=.02), rbox((x, 1.74, 1.38), (w, .13, .72), .05, 4, rot=rx(-8), puff=.02)]
    add('sieges_avant', sg, seatm)
    # châssis, plateau, ridelles bâchables
    ch = [rbox((q*.40, -.35, .72), (.08, 5.4, .18), .015) for q in (1, -1)]+[rbox((0, s, .72), (.80, .07, .12), .01) for s in (-2.9, -1.9, -.9, .1, 1.0)]+[tube([(-.75, -1.95, .43), (.75, -1.95, .43)], .07, 14, sm=False), lathe([(.001, -.17), (.11, -.15), (.17, 0), (.11, .15), (.001, .17)], 24, 's', (0, -1.95, .43)), tube([(0, .9, .62), (0, -1.8, .47)], .045, 12, sm=False), tube([(-.75, 2.36, .42), (.75, 2.36, .42)], .05, 12, sm=False), rbox((.72, .15, .62), (.42, .85, .36), .06, 4), rbox((-.72, .30, .62), (.34, .52, .34), .03)]
    for q in (1, -1):
        for i in range(4): ch.append(tube([(q*.60, -1.95+.62-.07*i, .66-.028*i), (q*.60, -1.95, .55-.028*i), (q*.60, -1.95-.62+.07*i, .66-.028*i)], .016, 6))
    add('chassis_echelle', ch, under); fl = [rbox((0, (L0+L1)/2, .95), (2.06, L1-L0, .05), .01)]+[rbox((0, s, .885), (2.02, .08, .09), .01) for s in ls(L0+.1, L1-.1, 9)]; add('plateau', fl, ridel)
    H = .78
    def boards(a, b_, axis, fixe):  # panneau de bois avec uv
        cx = (a+b_)/2; sz = (.035, b_-a, H) if axis == 's' else (b_-a, .035, H); c = (fixe, cx, .985+H/2) if axis == 's' else (cx, fixe, .985+H/2); V, F_, N, U = rbox(c, sz, .006, 1); U = np.stack([(V[:, 1] if axis == 's' else V[:, 0])*.42, (V[:, 2]-.985)/H], 1); return V, F_, N, np.clip(U % 1 if False else U, -9, 9)
    for sd, q in (('g', 1), ('d', -1)): add('ridelle_'+sd, [boards(L0+.03, L1-.03, 's', q*1.02)], ridel)
    add('ridelle_avant', [boards(-1.0, 1.0, 'x', L1-.02)], ridel); add('hayon', [boards(-1.0, 1.0, 'x', L0+.02)], ridel, (0, L0+.02, .985))
    fe = [rbox((q*1.05, s, .985+H/2), (.03, .06, H+.10), .006) for q in (1, -1) for s in ls(L0+.05, L1-.05, 7)]+[rbox((q*1.045, (L0+L1)/2, .985+H), (.045, L1-L0, .04), .008) for q in (1, -1)]+[rbox((x, L0-.01, .985+H/2), (.06, .03, H+.04), .006) for x in (-.7, 0, .7)]+[rbox((x, L1+.01, 1.60), (.05, .05, 1.35), .008) for x in (-.95, -.32, .32, .95)]+[rbox((0, L1+.01, z), (1.95, .045, .045), .008) for z in (1.95, 2.28)]
    add('ferrures', fe, mat('acier_peint', '#23436b', .5, .2)); sacs = []; r = np.random.default_rng(4)
    for k, (z, n) in enumerate(((1.07, 5), (1.25, 5), (1.43, 4))):
        for i in range(n):
            for x in (-.66, 0, .66): sacs.append(rbox((x+r.normal(0, .02), -2.55+.80*i+r.normal(0, .03), z), (.60, .76, .17), .08, 4, rot=rx(r.normal(0, 2)), puff=.03))
    add('chargement_sacs', sacs, mat('sac_jute', '#a88c5e', .97))
    # feux, garde-boue, plaques, inscriptions
    for sd, q in (('g', 1), ('d', -1)):
        c = np.array([q*.80, L0-.03, .80]); add('feu_stop_'+sd, [rbox(c, (.13, .05, .11), .012)], red); add('feu_clignotant_'+sd, [rbox(c+[q*.14, 0, 0], (.12, .05, .11), .012)], amber)
        add('gardeboue_arriere_'+sd, [rbox((q*.86, -2.62, .58), (.40, .012, .46), .004)], rubber)
        add('retro_'+sd, [rbox((q*1.045, s, .90), (.012, .10, .04), .004) for s in (-2.4, -1.2, 0, 1.1)], amber)
    add('parechoc_arriere', [rbox((0, L0-.02, .60), (1.9, .06, .11), .015)], black); f0 = Bray('front', np.array([0.]), np.array([.58]))[0]+[0, .056, 0]; i_ = Image.new('RGB', (640, 160), (236, 234, 224)); i_.save(OUT+'plaque_c.png'); pm = [mat('plaque_'+n, (1, 1, 1), .4, img=OUT+'plaque_c.png') for n in ('avant', 'arriere')]
    flat('plaque_avant', f0, .44, .11, 1, pm[0], (0, 3, .58), 'parechoc_avant'); flat('plaque_arriere', np.array([0, L0-.054, .60]), .44, .10, -1, pm[1])
    tm = mat('devise', (1, 1, 1), .5, img=dbl(OUT+'camion_txt.png', 'PATIENCE', 'Douala  Bafoussam  Bamenda')); t0 = Bray('front', np.array([0.]), np.array([1.33]))[0]
    flat('devise_arriere', np.array([0, L0-.028, 1.42]), 1.3, .32, -1, tm, (0, L0+.02, .985), 'hayon')
    WH = []
    for nm, q, s0 in (('avant_g', 1, 2.36), ('avant_d', -1, 2.36), ('arriere_g', 1, -1.95), ('arriere_d', -1, -1.95)):
        c = np.array([q*.84, s0, .415]); t, j = roue(c, .415, .215, q)
        if 'arriere' in nm: t2, j2 = roue(c-[q*.24, 0, 0], .415, .215, q); t += t2; j += j2
        add('roue_'+nm, t, tyre, tuple(c)); add('roue_'+nm+'_jante', j, steel, tuple(c), 'roue_'+nm)
    LONG, LARG = 3.12, 1.0
else:
    frame = mat('peinture', (1, 1, 1), .3, coat=.8, img=tex(OUT+'velo_peinture.jpg', (232, 234, 230), .5)); alu = mat('aluminium', '#a6a8aa', .35, .9); gum = mat('gomme', '#1a1918', .8); RF = np.array([0, .545, .335]); RR = np.array([0, -.500, .335]); bb = np.array([0, -.075, .285]); hd = np.array([0, .335, .86]); st = np.array([0, -.225, .80])
    def wheel(c, n):
        add(n, [lathe([(.316, -.016), (.327, -.0185), (.336, -.010), (.338, 0), (.336, .010), (.327, .0185), (.316, .016)], 64, 'x', c)], tyre, tuple(c)); r = [lathe([(.318, -.0135), (.306, -.012), (.300, 0), (.306, .012), (.318, .0135)], 64, 'x', c), lathe([(.001, -.045), (.012, -.044), (.022, -.034), (.014, -.026), (.014, .026), (.022, .034), (.012, .044), (.001, .045)], 20, 'x', c)]
        for i in range(36): a = i/36*6.283; q = 1 if i % 2 else -1; a2 = a+(.6 if i % 4 < 2 else -.6); r.append(tube([c+[q*.031, .021*math.cos(a2), .021*math.sin(a2)], c+[0, .304*math.cos(a), .304*math.sin(a)]], .0011, 4, sm=False))
        add(n+'_jante', r, alu, tuple(c), n)
    wheel(RF, 'roue_avant'); wheel(RR, 'roue_arriere'); T = lambda a, c, r: tube([a, c], r, 12, sm=False); lug = np.array([0, .352, .80])
    add('cadre', [T(hd+[0, -.01, .03], lug+[0, .022, -.055], .0185), T(st+[0, .0, -.03], hd+[0, 0, -.02], .0145), T(bb, lug+[0, .01, -.02], .0165), T(bb, st+[0, -.02, .06], .0150), lathe([(.024, -.036), (.024, .036)], 20, 'x', bb)]+[T(bb+[q*.02, -.02, 0], RR+[q*.058, 0, 0], .009) for q in (1, -1)]+[T(st+[q*.014, -.004, -.02], RR+[q*.058, 0, 0], .0078) for q in (1, -1)], frame)
    add('fourche', [tube([lug+[q*.038, .03, -.06], RF+[q*.052, -.075, .10], RF+[q*.052, 0, 0]], [.0125, .008], 10) for q in (1, -1)]+[rbox(lug+[0, .028, -.058], (.10, .035, .03), .01)], frame, tuple(hd), 'direction')
    add('guidon', [T(hd+[0, -.01, .02], hd+[0, -.045, .14], .0125), T(hd+[0, -.045, .14], hd+[0, .02, .16], .012), tube([(q*.29, .20, 1.02) if k in (0, 6) else p for q, k, p in ((1, 0, 0), (1, 1, (.20, .27, 1.045)), (1, 2, (.08, .355, 1.025)), (1, 3, (0, .355, 1.02)), (1, 4, (-.08, .355, 1.025)), (1, 5, (-.20, .27, 1.045)), (-1, 6, 0))], .0108, 12)], chrome, tuple(hd), 'direction'); add('poignees', [T((q*.225, .252, 1.041), (q*.297, .192, 1.018), .0155) for q in (1, -1)], gum, tuple(hd), 'direction')
    add('freins', [tube([(q*.215, .275, 1.035), (q*.25, .26, 1.01), (q*.28, .225, .99)], .005, 6) for q in (1, -1)]+[tube([(q*.20, .28, 1.035), (q*.10, .42, .98), (0, .40, .80)], .0028, 6) for q in (1, -1)]+[rbox((q*.028, .40, .685), (.012, .02, .05), .004) for q in (1, -1)], black, tuple(hd), 'direction'); add('sonnette', [lathe([(.001, .02), (.018, .016), (.024, 0)], 18, 'z', (.13, .325, 1.05))], chrome, tuple(hd), 'direction')
    sp = st+[0, -.045, .155]; add('tige_selle', [T(st+[0, -.012, .03], sp-[0, 0, .03], .0125)], chrome)
    def selle():
        U = ls(0, 1, 26); W = ls(-1, 1, 15); V = np.array([[x*(.020+.066*(1/(1+math.exp(-(u-.60)*13))))*min(1, u*14+.2)**.5*min(1, (1-u)*10+.15)**.5, sp[1]+.15-.27*u, sp[2]+.012+.012*u**2-.045*abs(x)**3] for u in U for x in W]); F_ = [[i*15+j, i*15+j+1, (i+1)*15+j+1, (i+1)*15+j] for i in range(25) for j in range(14)]; N = np.zeros_like(V)
        for f in F_:
            n = np.cross(V[f[1]]-V[f[0]], V[f[3]]-V[f[0]]); n *= 1 if n[2] > 0 else -1
            for k in f: N[k] += n
        return fix(V, F_, N/np.linalg.norm(N, axis=1, keepdims=True), np.zeros((len(V), 2)))
    add('selle', [selle()], gum); add('ressorts_selle', [tube(np.stack([q*.045+.014*np.cos(k*25), sp[1]-.09+.014*np.sin(k*25), sp[2]-.055+k*.05], 1), .0022, 5, sm=False) for q in (1, -1) for k in [ls(0, 1, 60)]], chrome)
    def crank(q):  return [rbox(bb+[q*.062, 0, -q*.082], (.012, .024, .185), .005)]
    add('pedalier', crank(1)+crank(-1)+[lathe([(.090, -.046), (.092, -.050), (.090, -.054), (.070, -.052), (.070, -.048), (.090, -.046)], 44, 'x', bb)]+[tube([bb+[-.050, 0, 0], bb+[-.050, .08*math.cos(a), .08*math.sin(a)]], .006, 6, sm=False) for a in ls(0, 6.283, 6)[:-1]], chrome, tuple(bb))
    for sd, q in (('g', 1), ('d', -1)): c = bb+[q*.105, 0, -q*.170]; add('pedale_'+sd, [rbox(c, (.075, .085, .022), .008)], gum, tuple(c), 'pedalier')
    k = ls(0, 1, 40); up = np.stack([0*k-.050, bb[1]+(RR[1]-bb[1])*k, bb[2]+.091+(RR[2]+.036-bb[2]-.091)*k], 1); dn = np.stack([0*k-.050, RR[1]+(bb[1]-RR[1])*k, RR[2]-.036+(bb[2]-.091-RR[2]+.036)*k], 1); add('chaine', [tube(up, .0042, 6, sm=False), tube(dn, .0042, 6, sm=False), lathe([(.034, -.046), (.036, -.054), (.001, -.054)], 20, 'x', RR)], black)
    def gb(c, a0, a1):
        A = ls(a0, a1, 24); X = ls(-1, 1, 9); V = np.array([[x*.026, c[1]+(.358-.012*x*x)*math.cos(a), c[2]+(.358-.012*x*x)*math.sin(a)] for a in A for x in X]); N = np.array([[x*.6, math.cos(a), math.sin(a)] for a in A for x in X]); return fix(V, [[i*9+j, i*9+j+1, (i+1)*9+j+1, (i+1)*9+j] for i in range(23) for j in range(8)], N/np.linalg.norm(N, axis=1, keepdims=True), np.zeros((len(V), 2)))
    add('gardeboue_arriere', [gb(RR, .75, 3.0)], frame); add('gardeboue_avant', [gb(RF, .7, 2.6)], frame, tuple(hd), 'direction')
    add('porte_bagages', [T((q*.055, -.27, .72), (q*.055, -.70, .725), .0055) for q in (1, -1)]+[T((-.055, s, .722), (.055, s, .722), .0045) for s in ls(-.30, -.68, 6)]+[T((q*.055, -.60, .722), RR+[q*.055, 0, 0], .005) for q in (1, -1)], black)
    add('feu_arriere', [rbox((0, -.86, .50), (.045, .018, .03), .007)], red); add('bequille', [T((.06, -.40, .33), (.13, -.32, .06), .008)], black)
root = bpy.data.objects.new(VAR, None); bpy.context.collection.objects.link(root)
if VAR == 'velo': d_ = bpy.data.objects.new('direction', None); bpy.context.collection.objects.link(d_); d_.parent = root; d_.location = B(hd[None])[0]
sm = lambda a, c, x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(c-a), 0, 1))
def dmg(zone, P0):
    x, s, z = P0.T; D = np.zeros_like(P0); n = np.sin(x*9+s*3)*np.sin(s*5+z*7+1)+.5*np.sin(x*17-z*13+s*5)
    if zone == 'avant': w = sm(1.7, 3.1, s)*sm(.3, .7, z); D[:, 1] = -.42*w*(1-.45*sm(1.3, 2.3, z))+.03*w*n; D[:, 2] = -.05*w*sm(1.8, 2.4, z)
    elif zone == 'arriere': w = sm(-2.2, -3.1, s); D[:, 1] = .34*w*(1+.2*np.sin(x*3)); D[:, 2] = .04*w*n
    else: q = 1 if zone == 'gauche' else -1; w = sm(.4, 1.05, q*x)*(1-sm(1.2, 3.0, abs(s-.2))); D[:, 0] = -q*.22*w*(1+.35*np.sin(s*3+z*3))-q*.02*w*n
    return D
SK = ('roue', 'volant', 'siege', 'chassis', 'chargement', 'plancher')
for n, o in O.items():
    pv = np.array(o['pv'], float); par = o['par']; del o['pv'], o['par']; me = o.data; co = np.zeros(len(me.vertices)*3); me.vertices.foreach_get('co', co); co = co.reshape(-1, 3); off = B(pv[None])[0]; P0 = co*[1, -1, 1]
    if VAR == 'camion' and not n.startswith(SK):
        o.shape_key_add(name='Basis')
        for z in ('avant', 'arriere', 'gauche', 'droite'):
            D = dmg(z, P0)
            if abs(D).max() < 1e-3: continue
            k = o.shape_key_add(name='degat_'+z, from_mix=False); k.value = 0; k.data.foreach_set('co', (B(P0+D)-off).astype(np.float32).ravel())
        o.data.shape_keys.key_blocks[0].data.foreach_set('co', (co-off).astype(np.float32).ravel())
    me.vertices.foreach_set('co', (co-off).astype(np.float32).ravel()); p = root if not par else bpy.data.objects[par]; o.parent = p; o['abs'] = [float(q) for q in off]
if VAR == 'velo': O['roue_avant'].parent = d_
for n, o in O.items(): p = o.parent; o.location = np.array(o['abs'])-(np.array(p['abs']) if 'abs' in p else np.array(p.location))
for o in O.values(): del o['abs']
bpy.ops.wm.save_as_mainfile(filepath=f'/tmp/work/glb/{VAR}.blend'); print('TRI', sum(sum(len(q.vertices)-2 for q in o.data.polygons) for o in O.values())); export(f'/tmp/work/glb/{VAR}.glb')
