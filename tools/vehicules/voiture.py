import bpy, sys, os, math, json, struct, numpy as np
from PIL import Image, ImageFilter, ImageDraw, ImageFont
bpy.ops.wm.read_factory_settings(use_empty=True)
import cad; from cad import *
OUT = '/tmp/work/tex/'; VAR = sys.argv[1] if len(sys.argv) > 1 else 'taxi'
YEL = {'taxi': (238, 172, 12), 'berline_grise': (120, 126, 130), 'berline_bordeaux': (92, 18, 24), 'tout_terrain': (236, 236, 232), 'citadine': (226, 226, 222), 'monospace': (188, 184, 172)}[VAR]
# Le 4x4 est dessiné dans l'espace de la berline, puis étiré : seuls le pavillon, l'arrière et le capot changent.
HAYON = VAR == 'taxi'   # berline à hayon incliné des années 1990, la forme la plus fréquente des taxis de Douala
# La citadine reprend le découpage à hayon droit du 4x4, avec sa propre caisse courte et ronde.
# Le monospace reprend le même découpage, avec un pare-brise avancé et très couché, un capot plongeant et une longue vitre arrière.
CITE = VAR == 'citadine'; MONO = VAR == 'monospace'; ROND = CITE or MONO; SUV = VAR == 'tout_terrain' or ROND
PB = .24 if MONO else .40   # position du haut du pare-brise
EX, ES, EZ = (.965, .875, 1.055) if CITE else (1.015, 1.0, 1.140) if MONO else (1.075, 1.065, 1.143) if SUV else (1, 1, 1); Z0 = .300 if CITE else .318 if MONO else .420 if SUV else .31
ROUE, VOIE, LARGE = (.288, .735, .92) if CITE else (.312, .772, 1.06) if MONO else (.378, .812, 1.22)   # rayon, demi-voie, largeur relative du pneu
# ---------- formes ----------
w_s = cur((-2.2, .775), (-1.9, .825), (-1.3, .858), (0, .868), (1.2, .855), (1.8, .815), (2.2, .765))
ztop = cur((-2.2, .955), (-1.95, .985), (-1.45, 1.0), (.9, .985), (1.3, .925), (1.75, .835), (2.0, .755), (2.2, .69)) if not SUV else cur((-2.2, .985), (-1.45, 1.0), (.9, 1.005), (1.3, .985), (1.75, .935), (2.0, .860), (2.2, .78))
if HAYON:
    w_s = cur((-2.2, .790), (-1.9, .826), (-1.3, .846), (0, .850), (1.2, .842), (1.8, .818), (2.2, .785))
    ztop = cur((-2.2, .945), (-1.95, .965), (-1.45, .985), (.9, .968), (1.3, .915), (1.75, .850), (2.0, .800), (2.2, .75))
if CITE:
    w_s = cur((-2.2, .770), (-1.9, .822), (-1.3, .862), (0, .872), (1.2, .858), (1.8, .806), (2.2, .735))
    ztop = cur((-2.2, .975), (-1.45, .995), (.9, .990), (1.3, .930), (1.75, .838), (2.0, .762), (2.2, .67))
if MONO:
    w_s = cur((-2.2, .800), (-1.9, .838), (-1.3, .862), (0, .870), (1.2, .858), (1.8, .812), (2.2, .745))
    ztop = cur((-2.2, .985), (-1.45, 1.0), (.9, 1.0), (1.3, .945), (1.75, .855), (2.0, .782), (2.2, .69))
def F(x, s, z):
    if HAYON: return hayon(x, s, z)
    if CITE: return cite(x, s, z)
    if MONO: return mono(x, s, z)
    ax = np.abs(x)
    prof = -.075*np.clip((.42-z)/.24, 0, 1.5)**1.6-.030*np.clip((z-.70)/.25, 0, 1.6)**2+.007*np.exp(-((z-.735)/.022)**2)*np.clip((1.9-np.abs(s))/.5, 0, 1)
    fl = .014*np.exp(-((np.hypot(np.abs(s)-1.32, z-.31)-.385)/.03)**2)*(z > .2)
    g1 = ax-(w_s(s)+prof+fl)
    g2 = z-(ztop(s)-.055*(ax/.8)**2.4-.010*np.exp(-((ax-.45)/.05)**2)*(s > 1.0))
    bum = .035/(1+np.exp((z-.565)/.008))-.05*np.clip((.36-z)/.16, 0, 1)**1.5
    g3 = s-(2.115+bum-.165*(ax/.8)**2.6-.10*np.clip((z-.56)/.25, 0, 2)**1.5)
    g4 = -s-(2.115+bum*.9-.11*(ax/.8)**3-.09*np.clip((z-.56)/.42, 0, 2)**1.6)
    low = smax(smax(smax(g1, g3, .16), g4, .13), smax(g2, .17-z, .03), .07)
    h = z-.95
    if SUV:
        c1 = ax-(.790-.27*h-.12*h*h*np.sign(h)-.012*np.clip((np.abs(s+.15)-.3)/.9, 0, 2)**2)
        c2 = z-(1.462-.045*(ax/.6)**2-.030*np.abs(np.clip(np.abs(s+.80)-.85, 0, 9)/.5)**2.3)
        c3 = (s-(.99-1.22*h-.13*(ax/.7)**2))/1.6; c4 = (-s-(2.02-.24*h-.10*(ax/.7)**2))/1.05
        cab = smax(smax(smax(c1, c3, .06), c4, .10), smax(c2, .7-z, .02), .07)
        return smin(low, cab, .02)
    c1 = ax-(.775-.40*h-.18*h*h*np.sign(h)-.030*np.clip((np.abs(s+.15)-.3)/.9, 0, 1.5)**2)
    c2 = z-(1.452-.052*(ax/.6)**2-.030*np.abs((s+.18)/.62)**2.3)
    c3 = (s-(.99-1.33*h-.13*(ax/.7)**2))/1.6; c4 = (-s-(1.36-1.05*h-.11*(ax/.7)**2))/1.45
    cab = smax(smax(smax(c1, c3, .07), c4, .08), smax(c2, .7-z, .02), .075)
    return smin(low, cab, .035)
def cite(x, s, z):
    ax = np.abs(x)
    prof = -.070*np.clip((.42-z)/.24, 0, 1.5)**1.6-.045*np.clip((z-.68)/.28, 0, 1.6)**1.8
    fl = .016*np.exp(-(np.clip(np.hypot(np.abs(s)-1.32, z-.31)-.368, 0, 1)/.060)**2)*(z > .2)
    g1 = ax-(w_s(s)+prof+fl)
    g2 = z-(ztop(s)-.075*(ax/.8)**2.3-.010*np.exp(-((ax-.42)/.06)**2)*(s > 1.0))
    bum = .038/(1+np.exp((z-.565)/.010))-.05*np.clip((.36-z)/.16, 0, 1)**1.5
    g3 = s-(2.105+bum-.225*(ax/.8)**2.4-.115*np.clip((z-.56)/.25, 0, 2)**1.4)
    g4 = -s-(2.095+bum*.9-.120*(ax/.8)**3-.055*np.clip((z-.56)/.42, 0, 2)**1.6)
    low = smax(smax(smax(g1, g3, .17), g4, .12), smax(g2, .17-z, .03), .08)
    h = z-.95
    c1 = ax-(.782-.31*h-.16*h*h*np.sign(h)-.022*np.clip((np.abs(s+.15)-.3)/.9, 0, 2)**2)
    c2 = z-(1.468-.050*(ax/.6)**2-.052*np.abs(np.clip(np.abs(s+.45)-.35, 0, 9))**2.0)
    c3 = (s-(1.02-1.26*h-.14*(ax/.7)**2))/1.6; hp = np.maximum(h, -.02); c4 = (-s-(1.995-.30*hp-.55*hp*hp-.10*(ax/.7)**2))/1.1
    cab = smax(smax(smax(c1, c3, .07), c4, .13), smax(c2, .7-z, .02), .085)
    return smin(low, cab, .03)
def mono(x, s, z):
    ax = np.abs(x)
    # flanc tendu : une seule arête haute, creux léger au-dessus du bas de caisse
    prof = -.060*np.clip((.42-z)/.24, 0, 1.5)**1.6-.034*np.clip((z-.78)/.22, 0, 1.6)**1.6-.010*np.exp(-((z-.60)/.09)**2)*np.clip((1.75-np.abs(s))/.5, 0, 1)
    fl = .014*np.exp(-(np.clip(np.hypot(np.abs(s)-1.32, z-.31)-.368, 0, 1)/.055)**2)*(z > .2)
    g1 = ax-(w_s(s)+prof+fl)
    g2 = z-(ztop(s)-.070*(ax/.8)**2.4-.009*np.exp(-((ax-.36)/.06)**2)*(s > 1.0))
    bum = .036/(1+np.exp((z-.565)/.009))-.05*np.clip((.36-z)/.16, 0, 1)**1.5
    g3 = s-(2.105+bum-.215*(ax/.8)**2.5-.125*np.clip((z-.56)/.25, 0, 2)**1.4)
    g4 = -s-(2.095+bum*.9-.100*(ax/.8)**3.2-.045*np.clip((z-.56)/.42, 0, 2)**1.6)
    low = smax(smax(smax(g1, g3, .16), g4, .11), smax(g2, .17-z, .03), .08)
    h = z-.95
    c1 = ax-(.784-.29*h-.14*h*h*np.sign(h)-.020*np.clip((np.abs(s+.30)-.3)/.9, 0, 2)**2)
    c2 = z-(1.464-.048*(ax/.6)**2-.050*np.clip(np.abs(s+.60)-.35, 0, 9)**1.8)
    c3 = (s-(1.00-1.60*h-.13*(ax/.7)**2))/1.85; hp = np.maximum(h, -.02); c4 = (-s-(2.030-.20*hp-.42*hp*hp-.085*(ax/.7)**2))/1.05
    cab = smax(smax(smax(c1, c3, .07), c4, .11), smax(c2, .7-z, .02), .08)
    return smin(low, cab, .03)
def hayon(x, s, z):
    ax = np.abs(x)
    # flanc presque droit, arête vive à mi-hauteur, passages de roue soulignés
    prof = -.050*np.clip((.42-z)/.24, 0, 1.5)**1.6-.030*np.clip((z-.755)/.22, 0, 1.6)**1.5-.010*np.clip((.755-z)/.35, 0, 1)
    fl = .012*np.exp(-(np.clip(np.hypot(np.abs(s)-1.32, z-.31)-.368, 0, 1)/.036)**2)*(z > .2)
    g1 = ax-(w_s(s)+prof+fl)
    g2 = z-(ztop(s)-.034*(ax/.8)**2.6-.008*np.exp(-((ax-.50)/.035)**2)*(s > 1.0))
    bum = .042/(1+np.exp((z-.565)/.006))-.04*np.clip((.34-z)/.16, 0, 1)**1.5
    g3 = s-(2.085+bum-.115*(ax/.8)**3.2-.055*np.clip((z-.56)/.25, 0, 2)**1.5)
    g4 = -s-(2.085+bum*.9-.080*(ax/.8)**3.4-.10*np.clip((z-.60)/.36, 0, 2)**1.4)
    low = smax(smax(smax(g1, g3, .105), g4, .085), smax(g2, .17-z, .03), .045)
    h = z-.95
    c1 = ax-(.768-.36*h-.16*h*h*np.sign(h)-.030*np.clip((np.abs(s+.25)-.3)/.9, 0, 1.6)**2)
    c2 = z-(1.434-.044*(ax/.6)**2.4-.026*np.abs((s+.12)/.66)**2.3)
    c3 = (s-(1.00-1.42*h-.11*(ax/.7)**2))/1.7; hp = np.maximum(h, -.02); c4 = (-s-(1.84-2.02*hp-.62*hp*hp-.09*(ax/.7)**2))/2.5
    cab = smax(smax(smax(c1, c3, .05), c4, .05), smax(c2, .7-z, .02), .055)
    return smin(low, cab, .022)
b = Body(F)
xh = cur((.8, .725), (1.3, .705), (1.8, .655), (2.2, .60)); xt = cur((-2.2, .690), (-1.4, .640)) if HAYON else cur((-2.2, .655), (-1.4, .665)); XR = .545
Z = lambda x, s: b.ray('top', x, s)[..., 2]
def to(kind, P):  # 3D -> paramètres
    P = np.asarray(P)
    if kind == 'side': return P[:, 1:]
    if kind == 'top': return P[:, :2]
    if kind == 'front': return np.stack([np.arctan2(P[:, 0], P[:, 1]-b.cf), P[:, 2]], 1)
    return np.stack([np.arctan2(P[:, 0], -(P[:, 1]-b.cr)), P[:, 2]], 1)
def conv(pts, a, c): pts = np.asarray(pts, float); return to(c, b.ray(a, pts[:, 0], pts[:, 1]))
rnd = lambda p, r: p.buffer(-r).buffer(2*r).buffer(-r)
sym = lambda h: np.vstack([h, (h*[-1, 1])[::-1]])
ls = np.linspace
G = .0035  # jeu entre panneaux
# ---------- contours ----------
xw = cur((PB-.04, .505), (.93, .665)); sw = ls(.93, PB, 14)
ws_top = np.vstack([np.stack([xw(sw), sw-.10*(xw(sw)/.665)**2*0], 1)]); front_curve = np.stack([ls(-.665, .665, 21), .93+.055*(1-(ls(-1, 1, 21))**2)], 1); topc = np.stack([ls(.515, -.515, 21), PB+.035*(1-ls(1, -1, 21)**2)], 1)
windshield = Polygon(np.vstack([front_curve, ws_top[1:-1], topc, (ws_top[1:-1]*[-1, 1])[::-1]]))
xb = cur((-1.33, .655), (-.86, .505)); sb = ls(-1.33, -.88, 12)
backc = np.stack([ls(.655, -.655, 21), -1.33-.045*(1-ls(-1, 1, 21)**2)], 1); btop = np.stack([ls(-.505, .505, 21), -.88-.03*(1-ls(-1, 1, 21)**2)], 1)
rearglass = Polygon(np.vstack([backc, np.stack([-xb(sb), sb], 1)[1:-1], btop, np.stack([xb(sb), sb], 1)[::-1][1:-1]]))
if HAYON:
    SG0, SG1 = -1.70, -.80   # bas et haut de la lunette
    xb = cur((SG0, .625), (SG1, .520)); sb = ls(SG0, SG1-.02, 70)
    backc = np.stack([ls(.625, -.625, 21), SG0-.05*(1-ls(-1, 1, 21)**2)], 1); btop = np.stack([ls(-.520, .520, 21), SG1-.02*(1-ls(-1, 1, 21)**2)], 1)
    rearglass = Polygon(np.vstack([backc, np.stack([-xb(sb), sb], 1)[1:-1], btop, np.stack([xb(sb), sb], 1)[::-1][1:-1]]))
ws_side = conv(np.stack([xw(sw)+.012, sw], 1), 'top', 'side'); mt = lambda s: np.interp(s, [SG0, SG0+.25, SG1], [.075, .070, XR-.516]) if HAYON else .012   # largeur du montant pris dans le pavillon
rg_side = conv(np.stack([xb(sb)+mt(sb), sb], 1), 'top', 'side')
rs = ls(.36, -.84, 30); gut = np.stack([rs, Z(np.full(30, XR), rs)], 1)
if HAYON: rs = ls(.36, SG1+.01, 30); gut = np.stack([rs, Z(np.full(30, XR), rs)], 1)
SB = -1.70 if CITE else -1.82  # limite flanc / hayon du 4x4
if SUV:
    XR = .60; rs = ls(PB-.04, SB, 44); gut = np.stack([rs, Z(np.full(44, XR), rs)], 1); rg_side = np.array([[SB, .985]])
cabin = Polygon(np.vstack([ws_side, gut, rg_side[::-1]]))
hs = ls(.80, 1.80, 30); hood_side = np.stack([hs, Z(xh(np.maximum(hs, .93)), hs)], 1)
ts = ls(-1.36, -1.80, 16); ts = ls(SG0-.015, -1.80, 6) if HAYON else ts; trunk_side = np.stack([ts, Z(xt(ts), ts)], 1) if not SUV else np.array([[SB, .97], [SB, .80]])
arch = lambda s0, r=.368: Point(s0, .31).buffer(r, 48).union(box(s0-r, -.2, s0+r, .31))
fender = Polygon(np.vstack([[[.80, .275]], hood_side+[0, -G], [[1.80, .565]], [[1.60, .565]], [[1.60, .275]]])).difference(arch(1.32)).difference(box(1.32, 0, 3, .565)); fender = max(getattr(fender, 'geoms', [fender]), key=lambda g: g.area)
below = box(-1.02, .275, .795, .955)
dreg = unary_union([cabin.buffer(-.05), below, box(-.95, .90, .72, 1.0)])
fdoor = rnd(box(-.145, .275, .795, 1.6).intersection(dreg), .025)
rdoor = rnd(Polygon([(-.152, .275), (-.152, 1.6), (-.80, 1.6), (-.83, 1.30), (-1.0, .97), (-1.02, .3)] if not SUV else [(-.152, .275), (-.152, 1.6), (-.93, 1.6), (-.96, 1.2), (-1.0, .97), (-1.02, .3)]).intersection(dreg).difference(arch(-1.32, .405)), .025)
side_all = Polygon(np.vstack([[[.797, .205]], [[.797, .94]], [ws_side[0]+[.012, -.03]], ws_side, gut, rg_side[::-1], trunk_side+[0, -G], [[SB if SUV else -1.80, .565]], [[-1.36, .565]], [[-1.36, .205]]])).buffer(0).difference(arch(-1.32)).difference(box(-3, 0, -1.32, .565))
side_all = max(getattr(side_all, 'geoms', [side_all]), key=lambda g: g.area)
uniside = side_all.difference(fdoor.buffer(G)).difference(rdoor.buffer(G))
win = lambda d: rnd(d.intersection(box(-3, .978, 3, 2)).buffer(-.042), .02)
fwin, rwin = win(fdoor), win(rdoor)
if SUV:
    cwin = rnd(Polygon([(-1.085, .99), (-1.045, 1.6), (-1.27, 1.6), (-1.50, .99)] if CITE else [(-1.085, .99), (-1.045, 1.6), (-1.60, 1.6), (-1.70, 1.02), (-1.67, .99)] if MONO else [(-1.075, .99), (-1.045, 1.6), (-1.66, 1.6), (-1.72, .99)]).intersection(cabin.buffer(-.075)), .03); uniside = uniside.difference(cwin)
if HAYON:
    cwin = rnd(Polygon([(-1.045, .985), (-.925, 1.6), (-1.02, 1.6), (-1.40, 1.045), (-1.36, .985)]).intersection(cabin.buffer(-.055)), .02); uniside = uniside.difference(cwin)
fq = np.array([[.30, 0]]); 
qw = Polygon([(-.90, 1.0), (-.99, 1.0), (-1.06, 1.02), (-.90, 1.22)])
HF = cur((0, 2.030), (.25, 2.024), (.45, 2.003), (.56, 1.975), (.6455, 1.93)); LR = cur((0, 2.028), (.30, 2.022), (.50, 2.006), (.60, 1.985), (.66, 1.95)); xe = ls(.645, 0, 26)
if HAYON: LR = cur((0, 1.988), (.30, 1.983), (.50, 1.970), (.60, 1.955), (.66, 1.93))
NEZ = 1.845 if ROND else 1.93   # fin du bord latéral du capot
if ROND: HF = cur((0, 1.980), (.25, 1.966), (.45, 1.922), (.56, 1.884), (.6455, NEZ))
hood = Polygon(sym(np.vstack([[[.0, .955]], np.stack([ls(.05, .70, 8), .955-.055*ls(.05, 1, 8)**2], 1), np.stack([xh(ls(.93, NEZ, 20)), ls(.93, NEZ, 20)], 1), np.stack([xe, HF(xe)], 1)]))).buffer(0)
cowl = Polygon(np.vstack([front_curve+[0, .006], [[.72, .80], [.715, .90]], np.stack([ls(.70, -.70, 15), .949-.055*ls(-1, 1, 15)**2], 1), [[-.715, .90], [-.72, .80]]])).buffer(0)
lid = Polygon(sym(np.vstack([[[0, -1.50]], [[.3, -1.495], [.60, -1.475]], np.stack([xt(ls(-1.48, -1.945, 12)), ls(-1.48, -1.945, 12)], 1), np.stack([xe, -LR(xe)], 1)]))).buffer(0)
if HAYON:
    sl_ = ls(SG0-.012, -1.925, 12); lid = Polygon(sym(np.vstack([[[0, SG0-.056]], np.stack([ls(.1, .60, 8), SG0-.056+.05*(ls(.1, .625, 8)/.625)**2], 1), np.stack([xt(sl_), sl_], 1), np.stack([xe, -LR(xe)], 1)]))).buffer(0)
deck = Polygon(np.vstack([backc[::-1]+[0, -.006], [[.70, -1.33], [.665, -1.44], [.60, -1.468], [.3, -1.488], [0, -1.493], [-.3, -1.488], [-.60, -1.468], [-.665, -1.44], [-.70, -1.33]]])).buffer(0)
roof = Polygon(np.vstack([np.stack([ls(-XR+.004, XR-.004, 21), PB+.025+.035*(1-ls(-1, 1, 21)**2)], 1), np.stack([ls(XR-.004, -XR+.004, 21), (SG1+.006 if HAYON else -.905)-(.02 if HAYON else .03)*(1-ls(-1, 1, 21)**2)], 1)]))
# avant (θ,z)
def mirr(half): return Polygon(np.vstack([half, (half*[-1, 1])[::-1]])).buffer(0)
he = conv(np.vstack([np.stack([xe[::-1], HF(xe[::-1])+.005], 1), np.stack([xh(ls(NEZ, 1.80, 5))+.004, ls(NEZ, 1.80, 5)], 1)]), 'top', 'front')
fe = conv(np.stack([np.full(10, 1.80+G), ls(hood_side[-1, 1]-.012, .568, 10)], 1), 'side', 'front')
fascia = mirr(np.vstack([he, fe, [[0, .568]]]))
tl = ls(.40, 0, 20)
bsplit = conv(np.stack([1.32+np.sqrt(np.clip(.372**2-(ls(.56, .24, 14)-.31)**2, 0, 1)), ls(.56, .24, 14)], 1), 'side', 'front')
bumperF = mirr(np.vstack([[[0, .562]], [[fe[-1, 0], .562]], bsplit, [[.8, .195], [0, .19]]]))
hl = rnd(Polygon([(.33, .595), (.36, .692), (.70, .700), (fe[0, 0]-.03, .722), (fe[5, 0]-.02, .66), (fe[-1, 0]-.03, .60)]), .015).intersection(fascia.buffer(-.022)); 
if HAYON: hl = rnd(Polygon([(.345, .600), (.345, .712), (.95, .716), (fe[0, 0]-.02, .70), (fe[-1, 0]-.02, .610)]).intersection(fascia.buffer(-.020)), .010)
if MONO: hl = rnd(Polygon([(.36, .604), (.36, .690), (.60, .735), (fe[0, 0]-.04, .835), (fe[2, 0]-.02, .77), (fe[-1, 0]-.05, .640)]), .022).intersection(fascia.buffer(-.020))
if CITE: hl = rnd(Polygon([(.40, .610), (.37, .665), (.62, .742), (fe[0, 0]-.05, .768), (fe[3, 0]-.02, .70), (fe[-1, 0]-.05, .618)]), .03).intersection(fascia.buffer(-.020))
hl = rnd(hl, .012); hl = max(getattr(hl, 'geoms', [hl]), key=lambda g: g.area); hl2 = Polygon(np.array(hl.exterior.coords)*[-1, 1])
grille = rnd(Polygon([(-.29, .60), (-.31, .705), (.31, .705), (.29, .60)]), .012); 
if HAYON: grille = rnd(Polygon([(-.315, .612), (-.315, .700), (.315, .700), (.315, .612)]), .008)
if MONO: grille = rnd(Polygon([(-.27, .600), (-.29, .690), (.29, .690), (.27, .600)]), .022)
if CITE: grille = rnd(Polygon([(-.25, .628), (-.27, .672), (.27, .672), (.25, .628)]), .016)
intake = rnd(Polygon([(-.40, .255), (-.42, .355), (.42, .355), (.40, .255)]), .02)
fog = [rnd(Polygon([(q*.50, .27), (q*.50, .345), (q*.66, .345), (q*.68, .27)]).buffer(0), .012) for q in (1, -1)]
re_ = conv(np.vstack([np.stack([xe[::-1], -LR(xe[::-1])-.005], 1), np.stack([xt(ls(-1.945, -1.80, 5))+.004, ls(-1.945, -1.80, 5)], 1)]), 'top', 'rear')
rfe = conv(np.stack([np.full(10, -1.80-G), ls(trunk_side[-1, 1]-.012, .568, 10)], 1), 'side', 'rear')
tailp = mirr(np.vstack([re_, rfe, [[0, .568]]]))
rsplit = conv(np.stack([-1.32-np.sqrt(np.clip(.372**2-(ls(.56, .24, 14)-.31)**2, 0, 1)), ls(.56, .24, 14)], 1), 'side', 'rear')
bumperR = mirr(np.vstack([[[0, .562]], [[rfe[-1, 0], .562]], rsplit, [[.8, .215], [0, .21]]]))
tlx = rfe[3, 0]-.03; tail = rnd(Polygon([(.53, .635), (.53, .85), (tlx-.02, .865), (tlx, .66), (tlx-.02, .635)]), .018); tail2 = Polygon(np.array(tail.exterior.coords)*[-1, 1])
if HAYON: tail = rnd(Polygon([(.37, .640), (.37, .790), (rfe[2, 0]-.02, .800), (rfe[-2, 0]-.02, .640)]).intersection(tailp.buffer(-.02)), .014); tail2 = Polygon(np.array(tail.exterior.coords)*[-1, 1])
if SUV:
    xq = ls(XR, 0, 24); top_ = conv(np.stack([xq[::-1], -(-SB+.08-.08*(xq[::-1]/XR)**2)], 1), 'top', 'rear'); brd = conv(np.stack([np.full(24, SB-G), ls(gut[-1, 1]-.01, .568, 24)], 1), 'side', 'rear')
    tailp = mirr(np.vstack([top_, brd, [[0, .568]]]))
    roof = Polygon(np.vstack([np.stack([ls(-XR+.004, XR-.004, 21), PB+.025+.035*(1-ls(-1, 1, 21)**2)], 1), np.stack([ls(XR-.004, -XR+.004, 21), SB-.08+.08*ls(-1, 1, 21)**2+G], 1)]))
    ta = lambda z: float(np.interp(z, brd[::-1, 1], brd[::-1, 0])); tail = rnd(Polygon([(.64, .64), (.64, .93), (ta(.93)-.03, .95), (ta(.66)-.03, .64)]), .02); tail = max(getattr(tail, 'geoms', [tail]), key=lambda g: g.area); tail2 = Polygon(np.array(tail.exterior.coords)*[-1, 1])
    hv = lambda e: Polygon([(-.60+e, .60), (.60-e, .60), (.60-e, .97), (ta(1.33)-.07-e, 1.33), (ta(1.33)-.10-e, 2), (-ta(1.33)+.10+e, 2), (-ta(1.33)+.07+e, 1.33), (-.60+e, .97)])
if MONO:   # feux hauts, le long du hayon
    tail = rnd(Polygon([(.655, .66), (.655, 1.13), (ta(1.13)-.02, 1.13), (ta(.68)-.03, .66)]), .02).intersection(tailp.buffer(-.016)); tail = max(getattr(tail, 'geoms', [tail]), key=lambda g: g.area); tail2 = Polygon(np.array(tail.exterior.coords)*[-1, 1])
    hv = lambda e: Polygon([(-.62+e, .60), (.62-e, .60), (.625-e, 1.16), (.645-e, 2), (-.645+e, 2), (-.625+e, 1.16)])
lidback = tailp.intersection(hv(0)).buffer(-.004) if SUV else tailp.intersection(box(-.352 if HAYON else -.50, .60, .352 if HAYON else .50, 2)); tailside = tailp.difference(lidback.buffer(G))
if SUV: hwin = rnd(lidback.intersection(box(-1, .985, 1, 1.375)).buffer(-.035), .025)
else: hwin = Polygon()
platep = box(-.215, .655, .215, .755) if HAYON else box(-.215, .70, .215, .80)
# ---------- textures ----------
def tex_paint(fn, base):
    S = 2048; r = np.random.default_rng(5)
    nz = lambda s: (lambda a: (a-a.mean())/a.std())(np.asarray(Image.fromarray((r.random((S, S))*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(s))).astype(np.float32))
    a = np.ones((S, S, 3), np.float32)*np.array(base)/255; y, x = np.mgrid[0:S, 0:S]/S; v = 1-y; n1, n2, n3 = nz(40), nz(6), nz(1.5)
    a *= (1+.018*n1)[..., None]
    z = np.where(v > .66, (v-.66)/.34*1.5, np.where(v < .28, .2+v/.28*.85, 9)); d = np.clip((.52-z)/.42, 0, 1)**1.5*(.75+.22*n1+.14*n2); d = np.clip(d, 0, .8)+np.clip(n1*.5+n2*.35-1.0, 0, 1)*.07
    s = x*4.4-2.2
    for w in (1.32, -1.32):
        q = np.exp(-((s-w+.25*np.sign(w))/.33)**2)*np.clip((.75-z)/.55, 0, 1)*(v > .66); d = np.clip(d+q*.40*(1+.3*n2), 0, .85)
    a = a*(1-d[..., None])+np.array([.36, .22, .12])*d[..., None]   # latérite de Douala
    if HAYON:   # retouches de peinture d'un autre jaune, comme sur les vrais taxis
        m = Image.new('L', (S, S)); q = ImageDraw.Draw(m)
        for X, Y, W, H in ((.60, .10, .10, .07), (.24, .17, .13, .05), (.72, .47, .09, .10), (.30, .44, .07, .06), (.06, .87, .10, .06), (.87, .80, .08, .08)): q.rounded_rectangle([X*S, Y*S, (X+W)*S, (Y+H)*S], 40, fill=255)
        k = np.asarray(m.filter(ImageFilter.GaussianBlur(14))).astype(np.float32)[..., None]/255; a = a*(1-k)+a*np.array([.93, .95, 1.6])*k
    im = Image.fromarray((np.clip(a, 0, 1)*255).astype(np.uint8)); dr = ImageDraw.Draw(im)
    if HAYON:
        for k in range(46):   # éraflures jusqu'à l'apprêt
            X, Y = r.random()*S, (r.random()*.33 if r.random() < .75 else .72+r.random()*.28)*S; L = 12+r.exponential(38); t = r.normal(0, .12); dr.line([(X, Y), (X+L*math.cos(t), Y+L*math.sin(t))], fill=[(196, 188, 170), (120, 100, 78), (84, 58, 42)][int(r.integers(3))], width=int(r.integers(2, 5)))
    for k in range(70):
        X, Y = r.random(2)*S; L = r.exponential(45); t = r.normal(0, .16); c = tuple(int(q) for q in (np.array(base)*(.72 if r.random() < .6 else 1.12)).clip(0, 255)); dr.line([(X, Y), (X+L*math.cos(t), Y+L*math.sin(t))], fill=c, width=1)
    for k in range(26):
        X, Y = r.random(2)*S; q = r.random()*2.5+1; dr.ellipse([X-q, Y-q*.7, X+q, Y+q*.7], fill=(92, 62, 44))
    im.save(fn, quality=93); return fn
FT = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
import glob as _g
if not os.path.exists(FT): FT = (_g.glob('/usr/share/fonts/**/*old*.ttf', recursive=True)+_g.glob('/usr/share/fonts/**/*.ttf', recursive=True)+_g.glob('/usr/local/lib/python3*/site-packages/**/*.ttf', recursive=True))[0]
def label(fn, txt, size, fg, bg=None, pad=.1, wear=0, h=256, sub=None):
    W, H = int(h*size[0]/size[1]), h; im = Image.new('RGBA', (W, H), bg+(255,) if bg else fg+(0,)); d = ImageDraw.Draw(im); fs = int(H*.9)
    while True:
        f = ImageFont.truetype(FT, fs); q = d.textbbox((0, 0), txt, font=f)
        if q[2]-q[0] < W*(1-2*pad) and q[3]-q[1] < H*(1-2*pad): break
        fs -= 4
    d.text(((W-q[2]-q[0])/2, (H-q[3]-q[1])/2), txt, font=f, fill=fg+(255,))
    if bg: d.rounded_rectangle([4, 4, W-5, H-5], 18, outline=(20, 20, 20, 255), width=6)
    if wear:
        a = np.asarray(im).copy(); r = np.random.default_rng(1); n = np.asarray(Image.fromarray((r.random((H, W))*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2))).astype(float); a[..., 3] = np.where((n-n.mean())/n.std() > 2-wear, 0, a[..., 3]); im = Image.fromarray(a)
    im.save(fn); return fn
def crack(fn):
    S = 1024; r = np.random.default_rng(8); im = Image.new('RGBA', (S, S), (215, 225, 225, 26)); d = ImageDraw.Draw(im); c = np.array([S*.40, S*.52]); rays = []
    for i in range(34):
        a = i/34*6.283+r.normal(0, .06); p = c.copy(); pts = [tuple(p)]; 
        while 0 < p[0] < S and 0 < p[1] < S: a += r.normal(0, .07); p = p+np.array([math.cos(a), math.sin(a)])*22; pts.append(tuple(p))
        rays.append(pts); d.line(pts, fill=(235, 242, 242, 215), width=2)
    for k in (1, 2, 3, 5, 7, 10, 14, 19, 25):
        for i in range(34):
            if r.random() < .82 and k < len(rays[i]) and k < len(rays[(i+1) % 34]): d.line([rays[i][k], rays[(i+1) % 34][k]], fill=(235, 242, 242, 190), width=2)
    for i in range(500): q = c+r.normal(0, 55, 2); d.ellipse([q[0]-3, q[1]-3, q[0]+3, q[1]+3], fill=(245, 250, 250, 200))
    im.save(fn); return fn
paint = mat('peinture', (1, 1, 1), .30, coat=1, img=tex_paint(OUT+VAR+'_peinture.jpg', YEL))
black = mat('plastique_noir', '#17181a', .55); rubber = mat('joint_caoutchouc', '#0c0c0d', .75); chrome = mat('chrome', '#d8dadd', .10, 1); inner = mat('tole_interieure', '#201d17', .8)
glass = mat('vitre', '#22302c', .02, alpha=.24, spec=.9); lens = mat('phare_verre', '#e8eef0', .02, alpha=.10, spec=.9); red = mat('feu_rouge', '#8e0a0c', .08, coat=.6, emis=(.8, .02, .01), est=.12); amber = mat('clignotant', '#a34405', .10, coat=.6, emis=(1, .3, .02), est=.12); white = mat('feu_recul', '#8f8c86', .12, coat=.5)
tyre = mat('pneu', '#151515', .86); steel = mat('jante', '#8d9094', .38, .85); fabric = mat('siege_tissu', '#3a3d42', .92); fabric2 = mat('housse_siege', '#5c2b24', .9); dashm = mat('tableau_de_bord', '#25262a', .7); head_ = mat('ciel_de_toit', '#8f8a80', .95); carpet = mat('moquette', '#1c1c1e', .97); screen = mat('cadran', '#0a0d10', .15, emis=(.9, .55, .2), est=.02); under = mat('chassis', '#1b1917', .9); bulb = mat('ampoule', '#ffffff', .1, emis=(1, .93, .8), est=.6)
uvS = lambda v: np.stack([(v[:, 0]+2.2)/4.4, .66+v[:, 1]/1.5*.34], 1); uvT = lambda v: np.stack([(v[:, 1]+2.2)/4.4, .30+(v[:, 0]+.9)/1.8*.34], 1)
uvF = lambda v: np.stack([.25+v[:, 0]/1.3*.24, np.clip((v[:, 1]-.2)/.85, 0, 1)*.28], 1); uvR = lambda v: np.stack([.75+v[:, 0]/1.3*.24, np.clip((v[:, 1]-.2)/.85, 0, 1)*.28], 1)
UV = dict(side=uvS, top=uvT, front=uvF, rear=uvR)
parech = mat('parechoc_noir', '#1d1e20', .68) if HAYON else paint   # pare-chocs en plastique teinté dans la masse
ANNEAUX = np.array([[s0+(.368+e)*math.cos(a), .31+(.368+e)*math.sin(a)] for s0 in (1.32, -1.32) for e in (.014, .032, .055, .085) for a in ls(-.3, np.pi+.3, 48)])
def P(poly, kind, **k):
    k.setdefault('uvf', UV[kind])
    if (HAYON or ROND) and kind == 'side' and k.get('st', .05) <= .05: k.setdefault('sup', ANNEAUX)
    return panel(b, poly, kind, **k)
O = {}
def add(name, parts, m, pivot=None): O[name] = merge(name, parts, m); O[name]['pv'] = pivot or (0, 0, 0); return O[name]
both = lambda poly, kind, **k: [P(poly, kind, mirror=q, **k) for q in (1, -1)]
# ---------- carrosserie ----------
montants = [P(Polygon(np.vstack([np.stack([q*(xb(sb)+.002), sb], 1), np.stack([q*(xb(sb)+mt(sb)+.005), sb], 1)[::-1]])).buffer(0), 'top', off=-.0006, lip=0, st=.05, bst=.03) for q in (1, -1)] if HAYON else []
add('caisse', both(uniside, 'side')+montants+both(fender, 'side')*0+[P(roof, 'top', st=.07)]+([] if SUV or HAYON else [P(deck, 'top')]), paint)
add('aile_g', [P(fender, 'side')], paint); add('aile_d', [P(fender, 'side', mirror=-1)], paint)
add('capot', [P(hood, 'top', st=.06, lip=.02)], paint, (0, .95, .97))
add('calandre_support', [P(fascia.difference(unary_union([hl.buffer(.003), hl2.buffer(.003), grille])), 'front', st=.05, lip=.045)], paint)
add('parechoc_avant', [P(bumperF.difference(unary_union([intake]+fog)), 'front', st=.05, lip=.03)], parech, (0, 2.0, .4))
add('parechoc_arriere', [P(bumperR, 'rear', st=.05, lip=.03)], parech, (0, -2.0, .4))
CP = (0, -1.87, 1.43) if SUV else (0, SG1+.01, 1.41) if HAYON else (0, -1.5, .99)
add('coffre', ([] if SUV else [P(lid, 'top', lip=.02)])+[P(lidback.difference(platep.buffer(.004)).difference(hwin), 'rear', lip=.02)], paint, CP)
add('face_arriere', [P(tailside.difference(unary_union([tail.buffer(.003), tail2.buffer(.003)])), 'rear', lip=.03)], paint)
for sd, q in (('g', 1), ('d', -1)):
    for nm, dr, wi, hinge in (('avant', fdoor, fwin, .795), ('arriere', rdoor, rwin, -.152)):
        pv = (q*.80, hinge, .6)
        add(f'porte_{nm}_{sd}', [P(dr.difference(wi), 'side', mirror=q)], paint, pv)
        ring = wi.buffer(.024 if HAYON else .006).intersection(dr.buffer(-.003)).difference(wi.buffer(-.012)); add(f'porte_{nm}_{sd}_joint', [P(ring, 'side', mirror=q, off=.0025, lip=.012, bst=.03)], rubber, pv)
        add(f'porte_{nm}_{sd}_vitre', [P(wi.buffer(-.010), 'side', mirror=q, off=-.006, lip=0, st=.08, uvf=lambda v, wi=wi: (v-np.array(wi.bounds[:2]))/(np.array(wi.bounds[2:])-np.array(wi.bounds[:2])))], glass, pv)
        # garniture, poignées, baguette
        low = dr.intersection(box(-3, .30, 3, .985)).buffer(-.02); g = [P(low, 'side', mirror=q, off=-.055, lip=0, st=.08)]
        zc = .70; sc = dr.centroid.x; g.append(rbox((q*.755, sc, .70), (.05, .42, .05), .02)); add(f'porte_{nm}_{sd}_garniture', g, dashm, pv)
        hs_ = hinge-.80 if nm == 'avant' else hinge-.62
        base = b.ray('side', np.array([hs_]), np.array([.83]))[0]*[q, 1, 1]; add(f'porte_{nm}_{sd}_poignee', [rbox(base+[q*.018, 0, .004], (.022, .155, .030), .010), rbox(base+[q*.002, 0, 0], (.012, .185, .055), .006)], black, pv)
        st_ = dr.intersection(box(-3, .520, 3, .552) if HAYON or ROND else box(-3, .505, 3, .565)); add(f'porte_{nm}_{sd}_baguette', [P(rnd(st_.buffer(-.004), .008), 'side', mirror=q, off=.009, lip=.010, bst=.03)], black, pv)
    pv = (q*.80, .60, 1.0); m0 = np.array([q*.915, .615, 1.015])
    shp = lambda v: v*np.stack([1-.15*(v[:, 1] > 0), np.ones(len(v)), np.ones(len(v))], 1)
    add(f'retroviseur_{sd}', [rbox(m0, (.185, .10, .125), .045, taper=shp), rbox(m0-[q*.115, -.03, .045], (.09, .05, .04), .015)], paint if VAR not in ('taxi', 'citadine') else black, pv)
    add(f'retroviseur_{sd}_miroir', [rbox(m0-[0, .0495, 0], (.150, .004, .095), .0019)], chrome, pv)
    wx = [P(rnd(qw, .012).intersection(uniside).buffer(-.004), 'side', mirror=q, off=.002, lip=.004)] if False else []
# ---------- vitrages ----------
gu = lambda p: (lambda v: (v-np.array(p.bounds[:2]))/(np.array(p.bounds[2:])-np.array(p.bounds[:2])))
add('parebrise', [P(windshield.buffer(-.004), 'top', lip=0, st=.08, uvf=gu(windshield))], glass); 
if SUV: add('lunette', [P(hwin.buffer(.006), 'rear', off=-.006, lip=0, st=.08, uvf=gu(hwin))], glass, CP); add('custodes', [P(cwin.buffer(.006), 'side', mirror=q, off=-.006, lip=0, st=.08) for q in (1, -1)], glass)
else: add('lunette', [P(rearglass.buffer(-.004), 'top', lip=0, st=.08, uvf=gu(rearglass))], glass, CP if HAYON else None)
if ROND: add('joint_custodes', [P(cwin.buffer(.020).difference(cwin.buffer(-.010)), 'side', mirror=q, off=.0025, lip=.012, bst=.03) for q in (1, -1)], rubber); add('joint_lunette', [P(hwin.buffer(.018).intersection(lidback).difference(hwin.buffer(-.012)), 'rear', off=.0025, lip=.012, bst=.03)], rubber, CP)
if HAYON:
    add('custodes', [P(cwin.buffer(.004), 'side', mirror=q, off=-.004, lip=0, st=.08) for q in (1, -1)], glass)
    add('joint_custodes', [P(cwin.buffer(.022).intersection(cabin.buffer(-.030)).difference(cwin.buffer(-.012)), 'side', mirror=q, off=.0025, lip=.012, bst=.03) for q in (1, -1)], rubber)
    add('joint_lunette', [P(rearglass.buffer(.004).difference(rearglass.buffer(-.030)), 'top', off=.0015, lip=.012, bst=.04)], rubber, CP)
    bq = b.ray('top', ls(-.62, .62, 17), -1.925+.03*ls(-1, 1, 17)**2)+[0, 0, .016]; add('becquet', [tube(bq, .017, 8, sm=False)], black, CP)
add('joints_vitrage', [P(windshield.buffer(.004).difference(windshield.buffer(-.022)), 'top', off=.0015, lip=.012, bst=.04), *([] if SUV or HAYON else [P(rearglass.buffer(.004).difference(rearglass.buffer(-.022)), 'top', off=.0015, lip=.012, bst=.04)]), P(cowl, 'top', off=-.010)], rubber)
# essuie-glaces
wp = []
for x0, x1, s1 in ((.50, -.02, .74), (-.08, -.56, .72)):
    a = b.ray('top', np.array([x0]), np.array([.925]))[0]+[0, 0, .012]; e = b.ray('top', np.array([(x0+x1)/2]), np.array([s1+.03]))[0]+[0, 0, .022]; wp.append(tube([a, (a+e)/2+[0, 0, .012], e], .006, 8))
    q = b.ray('top', ls(x0*.62+x1*.38+.18, x1, 9), ls(s1+.10, s1-.02, 9))+[0, 0, .010]; wp.append(tube(q, .007, 6))
add('essuie_glaces', wp, black)
# ---------- optiques ----------
for sd, q, hp in (('g', 1, hl), ('d', -1, hl2)):
    add(f'phare_{sd}_verre', [P(hp, 'front', off=.001, lip=.006, st=.03, bst=.012)], lens, (q*.6, 1.95, .67))
    c = b.ray('front', np.array([q*.50, q*.80]), np.array([.664, .668])); bw = [P(hp.buffer(-.002), 'front', off=-.085, lip=0, st=.03)]
    refl = []; bl = []
    for i, (cc, rr) in enumerate(zip(c, (.058, .050))):
        cc = cc-[q*.010*i, .075+.03*i, 0]; pr = [(max(r_, .001), 2.6*(r_/.058)**2*.018-.03) for r_ in ls(0, rr, 9)]; refl.append(lathe(pr, 32, 's', cc)); refl.append(lathe([(rr, .0168), (rr+.004, .020), (rr+.006, .012)], 32, 's', cc)); bl.append(lathe([(.001, .012), (.009, .008), (.010, -.02)], 16, 's', cc))
    add(f'phare_{sd}_fond', bw, mat('phare_fond_'+sd, '#8a8d90', .25, .8)); add(f'phare_{sd}_reflecteur', refl, chrome); add(f'phare_{sd}_ampoule', bl, bulb)
    CL = .80 if ROND else .90; ind = rnd(hp.intersection(Polygon([(q*CL, 0), (q*(CL+.03), 2), (q*2, 2), (q*2, 0)])).buffer(-.008), .006); add(f'clignotant_avant_{sd}', [P(ind, 'front', off=-.012, lip=.02)], amber)
for sd, q, tp in (('g', 1, tail), ('d', -1, tail2)):
    x0, z0, x1, z1 = tp.bounds; zz = [z0, z0+.085, z0+.145, z1+.01]
    if HAYON:
        xs = [abs(v) for v in (x0, x1)]; i_, e_ = min(xs), max(xs); cut = [i_-.01, i_+.11, e_-.17, e_+.01]
        for nm, k, m in (('recul', 0, white), ('stop', 1, red), ('clignotant', 2, amber)):
            u0, u1 = sorted((q*(cut[k]+.0015), q*(cut[k+1]-.0015))); add(f'feu_{nm}_{sd}', [P(rnd(tp.intersection(box(u0, 0, u1, 2)), .005), 'rear', off=.004, lip=.02, bst=.02, st=.04)], m, (q*.65, -1.98, .74))
        continue
    for nm, k, m in (('stop', (2, 3), red), ('recul', (1, 2), white), ('clignotant', (0, 1), amber)): add(f'feu_{nm}_{sd}', [P(rnd(tp.intersection(box(-3, zz[k[0]]+.0015, 3, zz[k[1]]-.0015)), .005), 'rear', off=.004, lip=.02, bst=.012, st=.03)], m, (q*.65, -1.98, .74))
# ---------- calandre, prises d'air, baguettes ----------
gr = [P(grille, 'front', off=-.05, lip=0), P(intake, 'front', off=-.06, lip=0)]+[P(f, 'front', off=-.03, lip=0) for f in fog]; add('fonds_noirs', gr, black)
sl = [tube(b.ray('front', ls(-.30, .30, 15), np.full(15, z))-[0, .012, 0], .0065, 8, sm=False) for z in (.622, .645, .668, .690)]+[tube(b.ray('front', ls(-.40, .40, 15), np.full(15, z))-[0, .02, 0], .007, 8, sm=False) for z in (.28, .305, .33)]
add('calandre_lames', sl, black); add('calandre_jonc', [P(grille.buffer(.006).difference(grille.buffer(-.004)), 'front', off=.004, lip=.01, bst=.015)], chrome)
sb_ = lambda bp, z0, z1: rnd(bp.intersection(box(-3, z0, 3, z1)).buffer(-.004), .008)
if not (HAYON or ROND): add('parechoc_avant_bande', [P(sb_(bumperF, .455, .515), 'front', off=.010, lip=.011, bst=.04)], black, (0, 2.0, .4)); add('parechoc_arriere_bande', [P(sb_(bumperR, .455, .515), 'rear', off=.010, lip=.011, bst=.04)], black, (0, -2.0, .4))
extra = []
for q in (1, -1): extra += [P(rnd(uniside.intersection(box(-3, .185, .8, .245)), .006), 'side', mirror=q, off=.004, lip=.006, bst=.05)]
add('bas_de_caisse', extra, black)
# ---------- roues ----------
def pave(c, d, R_):
    V = np.array([[x, y, z] for x in (-.5, .5) for y in (-.5, .5) for z in (-.5, .5)])*d; F_ = [[1, 3, 7, 5], [0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6]]; n_ = [(0, 0, 1), (-1, 0, 0), (1, 0, 0), (0, -1, 0), (0, 1, 0)]
    W = np.vstack([V[f] for f in F_]); N = np.repeat(np.array(n_, float), 4, 0); return fix(W@R_.T+c, [[4*i, 4*i+1, 4*i+2, 4*i+3] for i in range(5)], N@R_.T, np.zeros((20, 2)))
def merge_parts(L):
    k = 0; F_ = []
    for p in L: F_ += [[int(i)+k for i in f] for f in p[1]]; k += len(p[0])
    return np.vstack([p[0] for p in L]), F_, np.vstack([p[2] for p in L]), np.vstack([p[3] for p in L])
def wheel(q, truck=False):
    Rr, w = .312, .185; h = w/2; pr = [(.205, -h*.80), (.222, -h*.98), (.262, -h*1.06), (.292, -h*.98), (.306, -h*.80)]
    for x in (-.62, -.22, .22, .62): pr += [(Rr, (x-.10)*h), (Rr-.007, (x-.085)*h), (Rr-.007, (x+.085)*h), (Rr, (x+.10)*h)]
    pr += [(.306, h*.80), (.292, h*.98), (.262, h*1.06), (.222, h*.98), (.205, h*.80)]
    t = [lathe(pr, 48)]
    for i in range(44):  # sculptures
        a = i/44*2*np.pi; R_ = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])
        for x in (-.80, .80): t.append(pave(R_@np.array([x*h, 0, .3015]), (.024, .015, .012), R_))
    ri = [lathe([(.205, -h*.8), (.212, -h*.84), (.200, -h*.70), (.185, -h*.4), (.180, 0), (.185, h*.45), (.200, h*.72), (.212, h*.86), (.205, h*.80)], 48), lathe([(.183, .02), (.10, .035), (.02, .03)], 40)]
    sl = [Point(.128*math.cos(a), .128*math.sin(a)).buffer(1) for a in ()]
    cap = Point(0, 0).buffer(.200, 32); holes = []
    for i in range(9):
        a = i/9*2*np.pi; c, s = math.cos(a), math.sin(a); pol = rnd(Polygon([(.085, -.012), (.168, -.036), (.168, .036), (.085, .012)]), .008); holes.append(Polygon([(x*c-y*s, x*s+y*c) for x, y in pol.exterior.coords]))
    if HAYON or CITE: holes = [Point(.143*math.cos(a), .143*math.sin(a)).buffer(.0165, 5) for a in ls(0, 2*np.pi, 11)[:-1]]
    cap = cap.difference(unary_union(holes)); v, f, bd = tri(cap, .02, .010); r = np.hypot(*v.T); f_ = lambda r: h*.80+.012*np.cos(np.clip(r/.2, 0, 1)*np.pi*.5)+(0 if HAYON or CITE else .010)*np.exp(-((r-.05)/.016)**2)-.016*np.clip((r-.17)/.03, 0, 1)**2
    x = f_(r); dr_ = (f_(r+1e-4)-f_(r-1e-4))/2e-4; N = np.stack([np.ones_like(r), -dr_*v[:, 0]/np.maximum(r, 1e-6), -dr_*v[:, 1]/np.maximum(r, 1e-6)], 1); N /= np.linalg.norm(N, axis=1, keepdims=True)
    V = np.stack([x, v[:, 0], v[:, 1]], 1); k = len(V); V2 = V-[.012, 0, 0]; F_ = [list(t_) for t_ in f]+[[b_, a_, k+a_, k+b_] for a_, b_ in bd]
    capm = fix(np.vstack([V, V2]), F_[:len(f)], np.vstack([N, N]), np.zeros((2*k, 2))); capm = (capm[0], capm[1]+F_[len(f):], capm[2], capm[3])
    if HAYON or CITE: capm = merge_parts([capm, lathe([(.062, h*.80+.006), (.060, h*.80+.020), (.052, h*.80+.027), (.030, h*.80+.030), (.001, h*.80+.031)], 28)])
    disc = [lathe([(.125, -.035), (.125, -.022), (.03, -.022)], 40), lathe([(.03, -.035), (.125, -.035)], 40)]
    S = lambda L: L if q > 0 else [mir(p) for p in L]
    return S(t), S(ri), S([capm]), S(disc)
WP = {}
for nm, q, s0 in (('avant_g', 1, 1.32), ('avant_d', -1, 1.32), ('arriere_g', 1, -1.32), ('arriere_d', -1, -1.32)):
    at = np.array([q*.752, s0, .312]); t, r_, c, d = wheel(q); mv = lambda L: [(p[0]+at, p[1], p[2], p[3]) for p in L]
    add('roue_'+nm, mv(t), tyre, tuple(at)); add(f'roue_{nm}_jante', mv(r_), inner, tuple(at)); add(f'roue_{nm}_enjoliveur', mv(c), steel, tuple(at)); add(f'frein_{nm}', mv(d), mat('disque_'+nm, '#6b6a68', .4, .9), tuple(at))
# passages de roue, plancher
liner = []
for s0 in (1.32, -1.32):
    for q in (1, -1):
        L = lathe([(.366, q*.845), (.366, q*.45), (.05, q*.45)], 40, 'x', (0, s0, .31), -.35, np.pi+.35); liner.append((L[0], [f[::-1] for f in L[1]], -L[2], L[3]))
add('passages_roue', liner, under)
add('soubassement', [rbox((0, 0, .215), (1.44, 1.82, .05), .02), rbox((0, 1.62, .33), (1.0, .62, .16), .03), rbox((0, -1.75, .34), (.95, .42, .16), .03), rbox((0, 1.32, .35), (.88, .70, .14), .03), rbox((0, -1.32, .35), (.88, .7, .14), .03), tube([(-.45, .8, .2), (-.42, -.6, .19), (-.5, -1.5, .22), (-.52, -2.09, .235)], .026, 12), rbox((-.45, -1.75, .225), (.26, .42, .13), .05)], under)
add('echappement', [lathe([(.024, -2.14), (.028, -2.14), (.028, -1.98)], 20, 's', (-.52, 0, .235))], chrome)
# bavettes
add('bavettes', [rbox((q*.76, s_, .235), (.17, .008, .20), .003) for q in (1, -1) for s_ in (.93, -1.715)], rubber)
# ---------- habitacle ----------
floor = [rbox((0, -.10, .25), (1.42, 1.9, .03), .01), rbox((0, .02, .30), (.20, 1.7, .12), .04), rbox((0, .87, .48), (1.40, .04, .50), .01), rbox((0, -1.18, .62), (1.24, .05, .66 if not SUV else .5), .02)]; add('plancher', floor, carpet)
Sd = lambda s: b.ray('top', np.array([0.]), np.array([s]))
dv = rbox((0, .74, .80), (1.36, .40, .24), .07, 4, taper=lambda v: v+np.stack([0*v[:, 0], -.05*(v[:, 2] < 0)*1., .03*np.exp(-((v[:, 0]-.34)/.16)**2)*(v[:, 2] > .05)], 1)); add('planche_de_bord', [dv, rbox((0, .60, .62), (.26, .24, .30), .04), rbox((.34, .575, .885), (.36, .16, .09), .04), rbox((0, .28, .40), (.17, .46, .12), .03)], dashm)
add('cadrans', [rbox((.34, .492, .872), (.28, .006, .062), .002), rbox((0, .478, .70), (.17, .006, .055), .002)], screen)
def gauges(fn):
    im = Image.new('RGB', (1024, 512), (6, 7, 9)); d = ImageDraw.Draw(im); f = ImageFont.truetype(FT, 26); w = (214, 219, 214)
    for cx, R_, n, st, unit, val in ((250, 190, 9, 20, 'km/h', .02), (770, 190, 7, 1, 'x1000', .10)):
        for i in range((n-1)*4+1):
            a = math.radians(215-250*i/((n-1)*4)); c, s_ = math.cos(a), -math.sin(a); L = 26 if i % 4 == 0 else 13; d.line([(cx+c*R_, 235+s_*R_), (cx+c*(R_-L), 235+s_*(R_-L))], fill=w, width=5 if i % 4 == 0 else 2)
            if i % 4 == 0: d.text((cx+c*(R_-54), 235+s_*(R_-54)), str(i//4*st), font=f, fill=w, anchor='mm')
        a = math.radians(215-250*val); d.line([(cx, 235), (cx+math.cos(a)*150, 235-math.sin(a)*150)], fill=(226, 74, 28), width=9); d.ellipse([cx-22, 213, cx+22, 257], fill=(24, 25, 28)); d.text((cx, 330), unit, font=f, fill=(150, 155, 152), anchor='mm')
    d.text((512, 455), '184 302', font=f, fill=(170, 176, 170), anchor='mm'); im.save(fn, quality=92); return fn
def radio(fn):
    im = Image.new('RGB', (768, 256), (10, 13, 15)); d = ImageDraw.Draw(im); d.text((384, 105), '88.5 FM', font=ImageFont.truetype(FT, 92), fill=(74, 168, 190), anchor='mm'); d.text((384, 205), 'STÉRÉO    11:42', font=ImageFont.truetype(FT, 34), fill=(44, 104, 120), anchor='mm'); im.save(fn, quality=92); return fn
vents = [rbox((x, .533, .80), (.10, .006, .05), .002) for x in (-.56, -.06, .06, .58)]; add('aerateurs', vents, black)
Rw = rx(-24); C = np.array([.34, .43, .80]); ring = [C+Rw@np.array([.185*math.cos(a), 0, .185*math.sin(a)]) for a in ls(0, 2*np.pi, 29)[:-1]]
sw_ = [tube(ring, .0145, 12, closed=True), rbox(C+Rw@np.array([0, .035, 0]), (.13, .05, .10), .03, rot=Rw), rbox(C+Rw@np.array([0, .02, -.01]), (.33, .016, .036), .007, rot=Rw), rbox(C+Rw@np.array([0, .02, -.09]), (.036, .016, .17), .007, rot=Rw)]
add('volant', sw_, black, tuple(C)); add('colonne_direction', [tube([C+[0, .04, -.01], C+[0, .26, -.12]], .034, 12, sm=False)], dashm)
def seat(x, s, w, back=.60, m2=None):
    Rb = rx(-14); c = [rbox((x, s, .44), (w, .50, .15), .05, 4, rot=rx(5), puff=.018), rbox(np.array([x, s-.27, .74]), (w*.96, .13, back), .05, 4, rot=Rb, puff=.016)]
    for q in (1, -1): c += [rbox((x+q*w*.46, s+.0, .465), (.07, .46, .13), .034, rot=rx(5)), rbox((x+q*w*.45, s-.245, .71), (.07, .15, back*.80), .034, rot=Rb)]
    return c
hr = lambda x, s: [rbox((x, s-.375, 1.115), (.25, .09, .155), .04, rot=rx(-10), puff=.008)]
fs = seat(.35, .02, .48)+seat(-.35, .02, .48); add('sieges_avant', fs, fabric2 if VAR == 'taxi' else fabric); add('appuis_tete', hr(.35, .02)+hr(-.35, .02), fabric)
add('banquette', seat(0, -.80, 1.24, .56)+[rbox((x, -1.13, 1.02), (.25, .08, .13), .04) for x in (-.36, .36)], fabric2 if VAR == 'taxi' else fabric); add('pieds_siege', [rbox((x, .02, .32), (.36, .42, .12), .02) for x in (.35, -.35)]+[rbox((0, -.80, .33), (1.2, .44, .12), .02)], under)
add('plage_arriere', [rbox((0, -1.27, .955), (1.16, .30, .02), .008)] if not SUV else [rbox((0, -1.55, .60), (1.28, .74, .03), .01), rbox((.66, -1.5, .78), (.03, .74, .36), .01), rbox((-.66, -1.5, .78), (.03, .74, .36), .01)], carpet); hdl = P(roof.buffer(-.004), 'top', off=-.022, lip=0, st=.1); add('dessus_planche', [rbox((0, .87, .895), (1.30, .24, .05), .02)], dashm); add('ciel_toit', [(hdl[0], [f[::-1] for f in hdl[1]], -hdl[2], hdl[3])], head_)
iu = P(uniside.intersection(cabin.buffer(.03)), 'side', off=-.016, lip=0); add('montants_interieurs', [(iu[0], [f[::-1] for f in iu[1]], -iu[2], iu[3]), mir((iu[0], [f[::-1] for f in iu[1]], -iu[2], iu[3]))], head_)
MZ = .03 if HAYON else 0; MS = PB-.40
add('retroviseur_interieur', [rbox((0, .40+MS, 1.325-MZ), (.21, .025, .065), .012), tube([(0, .41+MS, 1.33-MZ), (0, .455+MS, 1.375-MZ)], .008, 8, sm=False)], black)
add('levier_vitesse', [tube([(.02, .36, .45), (.02, .33, .62)], .008, 8, sm=False), lathe([(.001, .03), (.02, .02), (.026, 0), (.016, -.03)], 16, 'z', (.02, .33, .635)), rbox((-.02, .10, .49), (.03, .22, .03), .012, rot=rx(12))], black)
add('pedales', [rbox((x, .74, .40), (.055, .02, .08), .006, rot=rx(25)) for x in (.24, .34, .45)], black)
# ---------- plaques et taxi ----------
def decal(name, poly, kind, img, q=1, off=.0032, flip=False, rough=.5, piv=None):
    x0, y0, x1, y1 = poly.bounds
    def uvf(v): u = (v-[x0, y0])/[x1-x0, y1-y0]; u[:, 0] = 1-u[:, 0] if flip else u[:, 0]; return u
    return add(name, [panel(b, poly, kind, st=.022, bst=.022, off=off, lip=0, uvf=uvf, mirror=q)], mat(name, (1, 1, 1), rough, img=img), piv)
pl = label(OUT+'plaque.png', 'VV 204 DL', (.44, .11), (20, 16, 14), (222, 96, 44), .10)
def pastille(fn, haut, bas):
    im = Image.new('RGBA', (384, 384), (240, 240, 236, 0)); d = ImageDraw.Draw(im); d.ellipse([6, 6, 378, 378], fill=(240, 240, 234, 255), outline=(26, 58, 120, 255), width=22)
    d.text((192, 160), haut, font=ImageFont.truetype(FT, 118), fill=(20, 20, 24, 255), anchor='mm'); d.text((192, 262), bas, font=ImageFont.truetype(FT, 62), fill=(26, 58, 120, 255), anchor='mm'); im.save(fn); return fn
def etoile(fn):
    im = Image.new('RGBA', (256, 256), (236, 236, 230, 0)); ImageDraw.Draw(im).polygon([(128+(118 if i % 2 == 0 else 48)*math.sin(i*math.pi/5), 134-(118 if i % 2 == 0 else 48)*math.cos(i*math.pi/5)) for i in range(10)], fill=(236, 236, 230, 255)); im.save(fn); return fn
def decal2(name, centres, kind, img, piv, r=.062):
    parts = [panel(b, box(x-r, z-r*.9, x+r, z+r*.9), kind, st=.03, bst=.03, off=.0035, lip=0, uvf=lambda v, x=x, z=z: (v-[x-r, z-r*.9])/[2*r, 1.8*r]) for x, z in centres]
    return add(name, parts, mat(name, (1, 1, 1), .6, img=img), piv)
def flat(name, c, w, h, face, img, rot=0, m=None):
    R_ = rx(rot); s_ = 1 if face > 0 else -1; V = np.array([[-w/2, 0, -h/2], [w/2, 0, -h/2], [w/2, 0, h/2], [-w/2, 0, h/2]])@R_.T+c; N = np.tile(R_@np.array([0, s_, 0]), (4, 1)); U = np.array([[0, 0], [1, 0], [1, 1], [0, 1]] if s_ < 0 else [[1, 0], [0, 0], [0, 1], [1, 1]], float); U[:, 0] = 1-U[:, 0]
    return add(name, [fix(V, [[0, 1, 2, 3]], N, U)], m or mat(name, (1, 1, 1), .4, img=img))
flat('cadran_compteurs', np.array([.34, .4885, .872]), .272, .058, -1, gauges(OUT+'compteurs.jpg')); flat('cadran_radio', np.array([0, .4745, .70]), .164, .050, -1, radio(OUT+'radio.jpg'))
f0 = b.ray('front', np.array([0.]), np.array([.41]))[0]; add('plaque_avant_support', [rbox(f0+[0, .004, 0], (.45, .012, .12), .004)], black, (0, 2, .4)); flat('plaque_avant', f0+[0, .0115, 0], .44, .11, 1, pl)
r0 = b.ray('rear', np.array([0.]), np.array([.655 if HAYON else .70 if ROND else .75]))[0]+[0, 0, .05 if HAYON or ROND else 0]; add('plaque_arriere_support', [rbox(r0+[0, .014, 0], (.47, .03, .13), .006)], black, CP); flat('plaque_arriere', r0-[0, .0025, 0], .44, .11, -1, pl); add('eclaire_plaque', [rbox(r0+[0, -.012, .078], (.52, .03, .024), .008)], chrome, CP)
if VAR == 'taxi':
    zt = b.ray('top', np.array([0.]), np.array([-.02]))[0][2]; bx = rbox((0, -.02, zt+.062), (.36, .11, .085), .02, 3, taper=lambda v: v*np.stack([1-.12*(v[:, 2] > 0), 1-.35*(v[:, 2] > 0), np.ones(len(v))], 1)); add('enseigne_taxi', [bx], mat('enseigne', '#f0c02a', .35, coat=.4, emis=(1, .85, .5), est=.12)); add('enseigne_socle', [rbox((0, -.02, zt+.014), (.38, .13, .026), .008)], black)
    im = label(OUT+'taxi_txt.png', 'TAXI', (.36, .10), (22, 22, 26), None, .04)
    flat('enseigne_texte_av', np.array([0, .034, zt+.062]), .25, .058, 1, im, 17); flat('enseigne_texte_ar', np.array([0, -.074, zt+.062]), .25, .058, -1, im, -17)
    num = pastille(OUT+'num.png', '0427', 'DL 06'); 
    for sd, q in (('g', 1), ('d', -1)): decal('numero_portiere_'+sd, box(.555, .625, .705, .775), 'side', num, q, flip=q > 0, piv=(q*.8, .795, .6))
    decal('devise_arriere', box(-.33, .455, .33, .510), 'rear', label(OUT+'devise.png', 'ON EST ENSEMBLE', (.62, .057), (232, 230, 222), None, .04, .3), 1, flip=True, piv=(0, -2.0, .4))
    et = etoile(OUT+'etoile.png'); decal2('numero_etoiles_avant', [(.62, .47), (-.62, .47)], 'front', et, (0, 2.0, .4)); decal2('numero_etoiles_arriere', [(.62, .47), (-.62, .47)], 'rear', et, (0, -2.0, .4))
    sun = rnd(windshield.buffer(-.012).intersection(box(-1, .10, 1, .505)), .004); add('bandeau_parebrise', [P(sun, 'top', off=.0012, lip=0)], mat('film_bandeau', '#0e2a1c', .3, alpha=.94))
    # grigri suspendu, boîte de mouchoirs sur la plage arrière
    add('pendentif', [tube([(0, .39, 1.30-MZ), (0, .388, 1.23-MZ)], .0015, 5, sm=False), lathe([(.001, .012), (.012, .006), (.016, 0), (.012, -.006), (.001, -.012)], 20, 's', (0, .388, 1.215-MZ))], mat('pendentif', '#1b7a4b', .4)); add('boite_mouchoirs', [rbox((.28, -1.25, 1.0), (.24, .12, .075), .01)], mat('carton', '#a8452f', .6))
crk = crack(OUT+'vitre_brisee.png'); mc = mat('vitre_brisee', (1, 1, 1), .25, img=crk)
mc.use_fake_user = True
# ---------- dégâts : blend shapes compatibles avec vehicle_damage.gd ----------
sm = lambda a, c, x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(c-a), 0, 1))
def dmg(zone, P0):
    x, s, z = P0.T; D = np.zeros_like(P0); n = np.sin(x*11+s*3)*np.sin(s*6+z*8+1)+.55*np.sin(x*19-z*17+s*5)+.25*np.sin(s*17+x*9)
    if zone in ('avant', 'arriere'):
        q = 1 if zone == 'avant' else -1; w = sm(.70, 2.18, q*s); off = 1+.28*np.sin(x*2.3+.8); D[:, 1] = -q*.40*w*off*(1-.18*(1-sm(.2, .5, z))); D[:, 2] = .06*w*np.clip(z, 0, 1); D[:, 0] = .03*w*n; D[:, 1] += .022*w*n*q
        up = np.exp(-((q*s-1.50)/.17)**2)-.45*np.exp(-((q*s-1.22)/.16)**2)-.35*np.exp(-((q*s-1.82)/.15)**2); D[:, 2] += (up*.15+.018*n*w)*sm(.70, .86, z)*(1-sm(.55, .85, abs(x))*.7)*(q*s > .9)
    else:
        q = 1 if zone == 'gauche' else -1; w = sm(.24, .92, q*x)*(1-sm(.35, 1.75, abs(s)))*(1-.75*sm(.85, 1.4, z)); D[:, 0] = -q*.24*w*(1+.35*np.sin(s*5+z*4))-q*.016*w*n; D[:, 2] = .02*w*n
    return D
if MONO:
    ys = ls(.02, -1.60, 14); zr = Z(np.full(14, .565), ys)
    add('barres_toit', [tube(np.stack([np.full(14, q*.565), ys, zr+.020*np.sin(np.pi*np.clip(ls(0, 1, 14)*6, 0, .5))*np.sin(np.pi*np.clip(ls(1, 0, 14)*6, 0, .5))+.004], 1), .011, 10) for q in (1, -1)], black)
if SUV and not ROND:
    g_ = []
    for q in (1, -1):
        zr = Z(np.full(12, .56), ls(.20, -1.62, 12)); g_.append(tube(np.stack([np.full(12, q*.56), ls(.20, -1.62, 12), zr+.045], 1), .013, 10)); g_ += [rbox((q*.56, s_, float(Z(np.array([.56]), np.array([s_]))[0])+.022), (.03, .09, .05), .010) for s_ in (.18, -.70, -1.60)]
    add('barres_toit', g_, chrome); add('marchepieds', [rbox((q*.86, -.02, .235), (.17, 1.72, .035), .015) for q in (1, -1)], black)
    add('sabot_avant', [rbox((0, 2.03, .235), (.86, .10, .09), .03)], steel); add('feu_stop_haut', [rbox((0, -1.955, 1.415), (.30, .03, .018), .006)], red, CP)
    cr_ = []
    for s0 in (1.32, -1.32):
        for q in (1, -1):
            a = ls(-.10, np.pi+.10, 34); pp = np.stack([s0+.374*np.cos(a), .31+.374*np.sin(a)], 1); x_ = b.ray('side', pp[:, 0], pp[:, 1])*[q, 1, 1]; cr_.append(tube(x_, .017, 8, sm=False))
    add('elargisseurs', cr_, black)
# Porte-à-faux raccourcis de la citadine : l'étirement change doucement derrière la roue arrière et devant la roue avant.
_u = ls(-2.6, 2.6, 2601); _p = np.interp(_u, [-1.78, -1.60, 1.62, 1.85], [.50, ES, ES, .74]) if CITE else np.interp(_u, [-1.80, -1.66, -.95, -.80, .80, .95, 1.64, 1.80], [.90, ES, ES, 1.075, 1.075, ES, ES, .74]) if MONO else np.full(2601, ES); _w = np.concatenate([[0], np.cumsum((_p[1:]+_p[:-1])/2*np.diff(_u))]); _w -= np.interp(0, _u, _w)
def etirer(P0): return np.stack([P0[:, 0]*EX, np.interp(P0[:, 1], _u, _w), Z0+(P0[:, 2]-.31)*EZ], 1)
RONDES = ('roue', 'frein')
def dessiner(P0, n_):
    if not SUV: return P0
    if n_.startswith(RONDES):  # roues : agrandies sans être déformées
        s0 = 1.32 if 'avant' in n_ else -1.32; q = 1 if n_.split('_')[2] == 'g' else -1; k = ROUE/.312; c = np.array([q*.752, s0, .312]); return (P0-c)*[LARGE, k, k]+[q*VOIE, np.interp(s0, _u, _w), ROUE]
    return etirer(P0)
SKIP = ('roue', 'frein', 'volant', 'siege', 'banq', 'pedal', 'levier', 'echap', 'pendent', 'boite', 'appuis', 'pieds', 'plage')
for n_, o in O.items():
    pv = np.array(o['pv'], float); del o['pv']; me = o.data; co = np.zeros(len(me.vertices)*3); me.vertices.foreach_get('co', co); co = co.reshape(-1, 3); P0 = co*[1, -1, 1]; off = B(pv[None])[0]; pv2 = dessiner(pv[None], n_)[0]; off = B(pv2[None])[0]; co = B(dessiner(P0, n_)); mis = lambda Q: B(dessiner(Q, n_))
    if not n_.startswith(SKIP):
        o.shape_key_add(name='Basis'); 
        for z in ('avant', 'arriere', 'gauche', 'droite'):
            D = dmg(z, P0)
            if abs(D).max() < 1e-3: continue
            k = o.shape_key_add(name='degat_'+z, from_mix=False); k.value = 0; k.data.foreach_set('co', (mis(P0+D)-off).astype(np.float32).ravel())
        o.data.shape_keys.key_blocks[0].data.foreach_set('co', (co-off).astype(np.float32).ravel())
    me.vertices.foreach_set('co', (co-off).astype(np.float32).ravel()); o.location = off
root = bpy.data.objects.new(VAR, None); bpy.context.collection.objects.link(root)
for n_, o in O.items():
    p = root
    if n_.startswith(('porte_', 'roue_')) and n_.count('_') > (2 if n_.startswith('porte') else 2): p = O['_'.join(n_.split('_')[:3])]
    elif n_.startswith('numero_portiere'): p = O['porte_avant_'+n_[-1]]
    elif ROND and n_ == 'joint_lunette': p = O['coffre']
    elif n_ in ('plaque_arriere_support', 'plaque_arriere', 'eclaire_plaque', *(() if HAYON else ('devise_arriere',)))+(('lunette', 'feu_stop_haut') if SUV else ('lunette', 'joint_lunette', 'becquet') if HAYON else ()): p = O['coffre']
    elif n_ == 'numero_etoiles_avant': p = O['parechoc_avant']
    elif n_ in ('numero_etoiles_arriere', 'devise_arriere'): p = O['parechoc_arriere']
    elif n_ in ('plaque_avant', 'plaque_avant_support', 'parechoc_avant_bande'): p = O['parechoc_avant']
    elif n_ == 'parechoc_arriere_bande': p = O['parechoc_arriere']
    o.parent = p; 
    if p is not root: o.location = o.location-p.location
def ntri(): return sum(sum(len(q.vertices)-2 for q in o.data.polygons) for o in O.values())
from gltfx import export
if __name__ == '__main__':
    os.makedirs('/tmp/work/glb', exist_ok=True); bpy.ops.wm.save_as_mainfile(filepath=f'/tmp/work/glb/{VAR}.blend'); print(sorted(((sum(len(q.vertices)-2 for q in o.data.polygons), n) for n, o in O.items()), reverse=True)[:22]); print('TRI', ntri(), 'objets', len(O)); export(f'/tmp/work/glb/{VAR}.glb')
