"""Gestes du quotidien : attentes naturelles, vente à l'étal, braise, balai. Originaux, calculés.
Les mains tiennent compte de la corpulence : le ventre et le dos sont mesurés sur le maillage."""
import numpy as np
from anims import q, S, C, PI, X, Y, Z

PLATEAU = .64   # dessus de l'étal, en mètres (residents/street_props.gd)
ETAL = .60      # distance du vendeur au milieu de l'étal


class Corps:
    """Avant et arrière du corps habillé, à une hauteur donnée."""

    def __init__(s, arm):
        nuages = []
        for o in arm.children_recursive:
            if o.type == 'MESH' and len(o.data.vertices) > 0:
                v = np.empty(len(o.data.vertices) * 3, np.float32)
                o.data.vertices.foreach_get('co', v)
                m = np.array(arm.matrix_world.inverted() @ o.matrix_world)
                nuages.append(v.reshape(-1, 3) @ m[:3, :3].T + m[:3, 3])
        s.v = np.concatenate(nuages) if nuages else np.zeros((0, 3))

    def _bande(s, z, large):
        return s.v[(abs(s.v[:, 2] - z) < .04) & (abs(s.v[:, 0]) < large)]

    def avant(s, z, large=.13):
        b = s._bande(z, large)
        return float(b[:, 1].max()) if len(b) else .12

    def arriere(s, z, large=.13):
        b = s._bande(z, large)
        return float(b[:, 1].min()) if len(b) else -.12

    def flanc(s, z):
        # Les bras de la pose de repos s'écartent : on s'arrête avant eux.
        b = s._bande(z, .30)
        x = np.sort(abs(b[:, 0])) if len(b) else np.array([.16])
        trous = np.nonzero(np.diff(x) > .03)[0]
        return float(x[trous[0]] if len(trous) else x[-1])


def palier(t, a, b, montee=.06):
    """0 hors de [a, b], 1 dedans, avec des bords doux."""
    w = max(0, min(1, (t - a) / montee, (b - t) / montee))
    return w * w * (3 - 2 * w)


def appui(r, p, cote, force=1, sway=0):
    """Le poids sur une jambe : bassin déhanché, l'autre genou plié, pied en avant."""
    sg = 1 if cote == 'r' else -1
    libre = 'l' if cote == 'r' else 'r'
    loc = (sg * (.040 * force + .006 * sway), 0, -.016 - .010 * force)
    pel = q(Z, sg * 3 * force) @ q(Y, -sg * 4.0 * force)
    r.leg(p, cote, -.02, 0, 0, loc, pel, abd=-4 - 1.5 * force)
    r.leg(p, libre, .02 + .075 * force, 0, 0, loc, pel, abd=-3.5 + 2.5 * force)
    return loc, pel, sg


def bras_bas(r, p, sd, br=0, avant=2):
    r.arm(p, sd, avant + br, 17, 3 + br * .4, 6)
    r.fingers(p, sd, 26)


def boucle(r, nom, n, pose, pas=3, bouclee=True):
    r.start(nom, n, bouclee)
    for f in range(0, n + 1, pas):
        p = {}
        loc = pose(p, f / n)
        r.key(f, p, loc)


def make(r):
    corps = Corps(r.a)
    k = r.k
    hz = r.hipz
    epaule = r.H('upperarm_r').z
    tete = r.H('head').z
    taille = hz + .13 * k
    flanc = corps.flanc(taille)

    def main_hanche(p, loc, sd, sg):
        # Le pouce derrière, les doigts devant : le coude part sur le côté.
        r.reach(p, loc, sd, (flanc + .045 + sg * loc[0], -.015, taille + .015), pole=(1, -.45, .1),
                hand=(-.45, .72, -.52), travers=(-.5, -.1, -.6))
        r.fingers(p, sd, 30)

    # Attentes : chacune tient une posture, respire et regarde autour d'elle.
    def hanche(p, t):
        w = S(2 * PI * t)
        br = S(2 * PI * t * 3)
        loc, pel, sg = appui(r, p, 'r', 1, w)
        r.torso(p, pel, -1 + .8 * br, -3 + 2 * w, 5, 2 - .4 * br, 20 * palier(t, .15, .45, .1) - 14 * palier(t, .6, .85, .1), -2)
        bras_bas(r, p, 'r', br, 4)
        main_hanche(p, loc, 'l', -1)
        return loc
    boucle(r, 'Repos_hanche', 210, hanche)

    z_bras = epaule - .235 * k
    ventre = max(corps.avant(z_bras), corps.avant(z_bras - .06), corps.avant(z_bras + .05))

    def croises(p, t):
        w = S(2 * PI * t)
        br = S(2 * PI * t * 3)
        loc, pel, sg = appui(r, p, 'l', .7, w)
        r.torso(p, pel, -2 + .7 * br, 2 * w, -3, 3, 16 * palier(t, .30, .62, .12) - 10 * palier(t, .75, .95, .08), 1.5 * w)
        souffle = .004 * br
        # Un avant-bras sur l'autre, chaque main près du coude opposé.
        r.reach(p, loc, 'l', (-.075, ventre + .045 + souffle, z_bras - .02), pole=(.9, -.25, -.9), hand=(-.93, .05, .16),
                croise=True, travers=(0, .25, 1))
        r.reach(p, loc, 'r', (-.070, ventre + .100 + souffle, z_bras + .015), pole=(.9, -.15, -.9), hand=(-.95, -.22, .08),
                croise=True, travers=(0, .25, 1))
        r.fingers(p, 'l', 14)
        r.fingers(p, 'r', 24)
        return loc
    boucle(r, 'Repos_bras_croises', 240, croises)

    z_mains = hz + .02 * k
    devant = max(corps.avant(z_mains), corps.avant(z_mains + .08))
    derriere = min(corps.arriere(z_mains), corps.arriere(z_mains + .07), corps.arriere(z_mains - .07))

    def mains_devant(p, t):
        w = S(2 * PI * t)
        br = S(2 * PI * t * 3)
        loc, pel, sg = appui(r, p, 'l', .45, w)
        r.torso(p, pel, .8 * br, -2 * w, -2, 4 - .4 * br, -18 * palier(t, .20, .48, .1) + 8 * palier(t, .65, .85, .08), -2 * w)
        r.reach(p, loc, 'l', (.045, devant + .045, z_mains + .02), pole=(1, -.5, -.4), hand=(-.62, .25, -.74), travers=(-.3, .55, .45))
        r.reach(p, loc, 'r', (.050, devant + .080, z_mains + .035), pole=(1, -.5, -.4), hand=(-.66, .10, -.74), travers=(-.3, .55, .45))
        r.fingers(p, 'l', 26)
        r.fingers(p, 'r', 34)
        return loc
    boucle(r, 'Repos_mains_devant', 225, mains_devant)

    def dos(p, t):
        w = S(2 * PI * t)
        br = S(2 * PI * t * 3)
        loc = (.010 * w, 0, -.012)
        pel = q(Y, 1.0 * w)
        for sd, dy in (('r', .02), ('l', -.02)):
            r.leg(p, sd, dy, 0, 0, loc, pel, abd=-1)
        r.torso(p, pel, -3 + .7 * br, 2 * w, -w, 3, 22 * palier(t, .10, .40, .1) - 22 * palier(t, .55, .88, .1), 0)
        r.reach(p, loc, 'l', (.055, derriere - .035, z_mains + .035), pole=(1, -.25, -.2), hand=(-.80, -.05, -.60), travers=(.3, .1, -1))
        r.reach(p, loc, 'r', (.050, derriere - .070, z_mains + .045), pole=(1, -.25, -.2), hand=(-.80, -.05, -.60), travers=(.3, .1, -1))
        r.fingers(p, 'l', 30)
        r.fingers(p, 'r', 34)
        return loc
    boucle(r, 'Repos_mains_dos', 240, dos)

    # Le dos de la main sur le front, un geste de saison chaude.
    def essuyer(p, t):
        g = palier(t, .04, .92, .26)
        g2 = palier(t, .30, .66, .10)
        loc, pel, sg = appui(r, p, 'l', .6)
        r.torso(p, pel, -2 * g, 2 * g, -2, 2 - 5 * g, -7 * g, -5 * g)
        bras_bas(r, p, 'l')
        bras_bas(r, p, 'r')
        libre = {o: p[o + '_r'].copy() for o in ('clavicle', 'upperarm', 'lowerarm', 'hand')}
        p['clavicle_r'] = q(Y, 9 - 14 * g)
        r.reach(p, loc, 'r', (.165 - .10 * g2, .170, tete + .030), pole=(1, .1, -1), hand=(-.90, -.05, .22), travers=(0, .25, 1))
        for o in libre:
            p[o + '_r'] = libre[o].slerp(p[o + '_r'], g)
        r.fingers(p, 'r', 26)
        return loc
    boucle(r, 'S_essuyer', 84, essuyer, 2, False)

    # À l'étal, debout derrière la table.
    def penche(p, angle, recul=.10):
        a = angle / 24
        loc = (0, -recul * a * k, -.012 - .035 * a)
        pel = q(X, -angle * .85)
        for sd, dy in (('r', .05), ('l', -.05)):
            r.leg(p, sd, dy, 0, 0, loc, pel, abd=-2)
        return loc, pel

    def ranger(p, t):
        w = S(2 * PI * t)
        loc, pel = penche(p, 15 + 2 * w)
        r.torso(p, pel, 15 + 2 * w, 7 * w, 0, -9 + 3 * S(4 * PI * t), 12 * w - 26 * palier(t, .80, .97, .06), 0)
        # Une main prend sur un tas, l'autre redresse : elles ne vont pas au même rythme.
        a, b = 2 * PI * t, 2 * PI * t * 2 + .9
        r.reach(p, loc, 'r', (.17 + .10 * S(a), ETAL - .10 + .05 * C(a), PLATEAU + .20 + .055 * max(0, C(a * 2))),
                pole=(.9, -.5, -.3), hand=(-.10, .60, -.75))
        r.reach(p, loc, 'l', (.14 + .05 * S(b), ETAL - .13 + .03 * C(b), PLATEAU + .195 + .03 * max(0, S(b))),
                pole=(.9, -.5, -.3), hand=(-.15, .55, -.80))
        r.fingers(p, 'r', 34 + 14 * C(a * 2))
        r.fingers(p, 'l', 38 + 8 * S(b))
        return loc
    boucle(r, 'Etal_ranger', 210, ranger)

    def appeler(p, t):
        g = palier(t, .05, .62, .12)
        coup = S(2 * PI * t * 7) * g
        loc, pel, sg = appui(r, p, 'l', .8)
        r.torso(p, pel, 2 * g, 5 * g, -3, -2 * g + 1.5 * coup, 16 * g - 22 * palier(t, .68, .94, .08), 3 * g)
        # Main tendue, paume vers le bas, les doigts ramènent le client.
        r.arm(p, 'r', 3 + 57 * g, 17 + 28 * g + 3 * coup, 3 + 14 * g, 6 - 6 * g, hand=-6 * g - 13 * coup, wrist=70 - 70 * g)
        r.fingers(p, 'r', 26 - 6 * g + 22 * max(0, coup))
        main_hanche(p, loc, 'l', -1)
        return loc
    boucle(r, 'Etal_appeler', 195, appeler, 2)

    # Prendre sur le tas, puis présenter au client, paume vers le haut.
    def servir(p, t):
        prend = palier(t, .02, .40, .14)
        offre = palier(t, .36, .90, .14)
        loc, pel = penche(p, 15 * prend + 3 * offre + .01)
        r.torso(p, pel, 16 * prend + 5 * offre, 8 * offre - 5 * prend, 0, -7 * prend + 1 * offre + 2 * S(2 * PI * t * 5) * offre, -8 * prend + 4 * offre, 3 * offre)
        bras_bas(r, p, 'l')
        bras_bas(r, p, 'r')
        noms = ('upperarm', 'lowerarm', 'hand')
        libre = {(o, sd): p[f'{o}_{sd}'].copy() for o in noms for sd in 'rl'}

        def mele(sd, g):
            for o in noms:
                n = f'{o}_{sd}'
                p[n] = libre[(o, sd)].slerp(p[n], g)
                libre[(o, sd)] = p[n].copy()
        r.reach(p, loc, 'r', (.15, ETAL - .10, PLATEAU + .19), pole=(.9, -.5, -.3), hand=(-.10, .60, -.75))
        mele('r', prend)
        r.reach(p, loc, 'l', (.16, ETAL - .19, PLATEAU + .17), pole=(.9, -.5, -.3), hand=(-.25, .60, -.75))
        mele('l', prend)
        r.reach(p, loc, 'r', (.13, .47 * k, epaule - .27 * k + .012 * S(2 * PI * t * 4)), pole=(.7, -.5, -1), hand=(-.10, .97, .10), travers=(1, 0, .15))
        mele('r', offre)
        r.fingers(p, 'r', 26 + 22 * prend * (1 - offre) - 8 * offre)
        r.fingers(p, 'l', 28)
        return loc
    boucle(r, 'Etal_servir', 180, servir, 2)

    # Braise : la main droite évente le foyer, la gauche se tient prête.
    def eventer(p, t):
        w = S(2 * PI * t)
        coup = S(2 * PI * t * 12)
        loc, pel = penche(p, 17 + 2 * w)
        r.torso(p, pel, 13 + 2 * w + .6 * coup, -6, 3, 0, 5 + 14 * palier(t, .55, .85, .1), 5 + 3 * w)
        r.reach(p, loc, 'r', (.17 + .055 * coup, .40 * k + .02 * C(2 * PI * t * 12), .86 * k), pole=(1, -.6, -.4),
                hand=(-.25 - .28 * coup, .85, -.35), travers=(-.25, .20, 1))
        r.fingers(p, 'r', 56)
        main_hanche(p, loc, 'l', -1)
        return loc
    boucle(r, 'Eventer', 180, eventer, 2)

    # Balai court en nervures de palmier : dos plié, une main dans le dos.
    def balayer(p, t):
        a = 2 * PI * t * 3
        loc = (.015 * S(a), -.20 * k, -.075)
        pel = q(X, -46) @ q(Z, 4 * S(a))
        r.leg(p, 'r', .06, 0, 0, loc, pel, abd=1)
        r.leg(p, 'l', -.06, 0, 0, loc, pel, abd=1)
        r.torso(p, pel, 24, 11 * S(a), 0, -20, -7 * S(a), 0)
        r.reach(p, loc, 'r', (.10 + .19 * S(a), .47 * k + .03 * C(a * 2), .56 * k + .03 * C(a * 2)), pole=(.8, -.7, -.1),
                hand=(-.85, .35, -.35), travers=(.30 * C(a), .40, -1), croise=True)
        r.fingers(p, 'r', 60)
        r.arm(p, 'l', -8, 74, 6, 62)
        r.fingers(p, 'l', 34)
        return loc
    boucle(r, 'Balayer', 120, balayer, 2)

    # Seconde façon de parler : une main sur la hanche, l'autre compte et montre.
    def parler(p, t):
        g = palier(t, .04, .48, .10)
        g2 = palier(t, .56, .92, .10)
        b = S(2 * PI * t * 8)
        loc, pel, sg = appui(r, p, 'r', .9, S(2 * PI * t))
        r.torso(p, pel, 1 + 3 * g2, 5 * g2 - 3 * g, 4, -1 + 2.5 * b * max(g, g2), 8 * g - 9 * g2, 5 * g - 4 * g2)
        r.arm(p, 'r', 4 + 34 * g + 48 * g2 + 4 * b * g, 17 + 78 * g + 26 * g2 + 7 * b * max(g, g2), 4 + 4 * g + 16 * g2, 6 - 12 * g - 6 * g2,
              wrist=70 - 96 * g - 60 * g2)
        r.fingers(p, 'r', 26 + 22 * g - 16 * g2, idx=26 - 20 * max(g, g2))
        main_hanche(p, loc, 'l', -1)
        return loc
    boucle(r, 'Conversation_hanche', 180, parler, 2)
