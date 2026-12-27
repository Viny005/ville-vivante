"""Garde-robe : qui porte quoi à Douala, et pourquoi. Sources et limites dans docs/TENUES_DOUALA.md.
Chaque entrée remplace les pièces de `cast.CAST` ; les écritures et motifs sont inventés, sans marque ni écusson."""
import numpy as np
import char, vetements as V, uniforme
from char import OUT, hexrgb

CIEL, KAKI, MARINE, BRUT = '#8fb7d9', '#a08455', '#27344f', '#3d5674'
SEMELLE, CUIR, NOIR = '#22201f', '#4a2d1c', '#1a1a1c'
F1, H3, H4, H6, BLEU, TUN, TAIL, JUPE = ('outfit_female_casualsuit01', 'outfit_male_casualsuit03', 'outfit_male_casualsuit04', 'outfit_male_casualsuit06', 'outfit_male_worksuit01', 'outfit_wdg_mycenaean_tunic', 'outfit_toigo_female_suit', 'outfit_female_elegantsuit01')
PAGNES = {
 'soleil': ('soleil', ['#173a6b', '#e8a21c', '#c8371f', '#f3e3b8']), 'feuilles': ('feuilles', ['#0f4a3a', '#f0d27a', '#2f8a4e', '#d9541e']), 'disques': ('disques', ['#4a1230', '#f1c04a', '#1d7a78', '#e8622c']),
 'ecailles': ('ecailles', ['#13294b', '#f2b32c', '#b8341f', '#3f93b0']), 'losanges': ('losanges', ['#241a16', '#e9dcc0', '#8a2f1c', '#d08a28']), 'vagues': ('vagues', ['#0c5a63', '#f4e2b2', '#d9472b', '#f0a92c']),
 'branches': ('branches', ['#f1e6cf', '#1c4e8a', '#c43c2c', '#e8a92f']), 'pois': ('pois', ['#1a1a1e', '#ece6d8', '#c84a3a']), 'indigo': ('disques', ['#1b2148', '#dfe3ea', '#4b62a8', '#a9b8dc']), 'sandja': ('losanges', ['#1c1c20', '#8f2a24', '#26262c', '#c9b48a'])}


def imprime(n, nom, graine=1):
    m, c = PAGNES[nom]; return V.pagne(m, c, graine=graine)


def uni(n, nom, col, grain=.05, S=512):
    r = np.random.default_rng(5); y, x = np.mgrid[0:S, 0:S]; t = 1+grain*(.5*np.sin((x+y)*1.6)+.6*r.normal(0, 1, (S, S))); return V.ecrire_tissu(n+'_'+nom, np.clip(hexrgb(col)*t[..., None], 0, 1))


# --- Peinture des habits : chaque fonction reçoit la toile et renvoie le fichier ----------------------------

def tee(col, bas=BRUT, mots=None, encre='#f4efe2', bord=None, raye=None, motif=None, taille=2.4, dechire=False, y=1.35, h=.95):
    def f(t, n):
        t.teindre(t.haut, col)
        if motif: t.imprimer(t.haut, imprime(n, motif), taille)
        if raye: t.rayer(t.haut, raye[0], raye[1], raye[2])
        if bord: t.col_et_poignets(bord)
        for m in mots or []: t.texte(m[0], m[1], encre, large=m[2])
        t.jean(t.bas, bas); return t.ecrire(n+'_tenue')
    return f


def maillot(col, bande, numero, bas=BRUT):
    def f(t, n):
        t.teindre(t.haut, col); t.teindre(t.haut & t.bras, bande); t.rayer(t.haut & t.bras, col, 5., .06, True); t.teindre(t.tronc & (abs(abs(t.x)-1.42) < .07), bande); t.col_et_poignets(bande)
        t.texte(numero, 1.0, bande, large=2.2); t.texte(numero, .75, bande, True, 5.2); t.jean(t.bas, bas, .45); return t.ecrire(n+'_tenue')
    return f


def chemise(col, bas, raye=None, carreaux=None, motif=None, taille=2.6, poche=True, sale=0., boutons='#d9d4c8', jean=False):
    def f(t, n):
        t.teindre(t.haut, col)
        if motif: t.imprimer(t.haut, imprime(n, motif), taille)
        if raye: t.rayer(t.haut, raye[0], raye[1], raye[2], True)
        if carreaux: t.carreaux(t.haut, carreaux)
        t.chemise(boutons, poche); (t.jean if jean else t.teindre)(t.bas, bas)
        if sale: t.salir(t.haut | t.bas, a=sale)
        return t.ecrire(n+'_tenue')
    return f


def combinaison(col):
    def f(t, n):
        l = t.brut.mean(2); tout = np.ones_like(t.haut); t.teindre(tout, np.clip(hexrgb(col)*(l/np.median(l))[..., None], 0, 1)); t.salir(tout, a=.55, graine=8); t.ombre[:] = 1; return t.ecrire(n+'_tenue')
    return f


def robe(motif, taille=2.4):
    def f(t, n): t.imprimer(np.ones_like(t.haut), imprime(n, motif), taille); return t.ecrire(n+'_tenue')
    return f


def tailleur(motif, bas, taille=2.):
    def f(t, n): t.imprimer(t.haut, imprime(n, motif), taille); t.teindre(t.bas, bas); return t.ecrire(n+'_tenue')
    return f


COURTE = 1.75       # longueur de manche courte depuis l'épaule, en décimètres
TENUES = {
 'maya': dict(pieces=[F1, 'shoes_shoes05'], coupes={'shoes_shoes05': dict(cheville=.10, couvert=True)}, peint=tee('#e9e1cf', '#34506f', [('DOUALA', .95, 2.0), ('VILLE DEBOUT', 1.42, 1.7)], '#b5371f', '#b5371f')),
 'idriss': dict(pieces=[H3, 'shoes_shoes02'], coupes={H3: dict(manche=COURTE)}, peint=chemise('#1c4e8a', '#2c3d54', motif='vagues', taille=2.3, poche=False, jean=True)),
 'nadia': dict(pieces=[TAIL, 'shoes_shoes04'], coupes={'shoes_shoes04': dict(cheville=.12)}, peint=tailleur('ecailles', '#1c2438', 3.6)),
 'barthelemy_taximan': dict(pieces=[H3], coupes={H3: dict(manche=COURTE+.15)}, peint=chemise('#5f86ad', '#4b4a48', raye=('#dfe6ea', .34, .10)), sandales=('claquette', CUIR, CUIR)),
 'ngo_vendeuse': dict(pieces=[F1], coupes={F1: dict(sans_bas=True)}, peint=tee('#d8c23a', mots=[('BONNE JOURNÉE', 1.0, 1.9)], encre='#2d4a2c'), jupe=dict(tissu='disques', noeud=True, bas=.55), foulard=('feuilles', 'noue'), tablier='#7d2f38', sandales=('tong', SEMELLE, '#2f6fae')),
 'rodrigue_bendskineur': dict(pieces=[H4], peint=maillot('#1f7a45', '#f0c93a', '8', '#54708f'), sandales=('tong', SEMELLE, '#c7402f')),
 'eboa_notable': dict(pieces=[H3, 'hat_fedora01'], coupes={H3: dict(sans_bas=True)}, peint=chemise('#f3f0e8', KAKI), jupe=dict(tissu='sandja', noeud=False, bas=.35, ampleur=.28), sandales=('claquette', CUIR, CUIR)),
 'junior_ecolier': dict(pieces=[H3, 'shoes_shoes04'], coupes={H3: dict(manche=COURTE*.78, genou=.15)}, peint=chemise(KAKI, KAKI, boutons='#6d5a38'), sac=('#a8322c', '#1c1c20')),
 'mireille_ecoliere': dict(pieces=[H3, 'shoes_shoes04'], coupes={H3: dict(manche=COURTE*.76, sans_bas=True)}, peint=chemise('#6d9fd0', MARINE, poche=False), jupe=dict(uni='#6d9fd0', plis=True, genou=-.55), sac=('#7a3f8f', '#2a2030')),
 'lyceen_boris': dict(pieces=[H3, 'shoes_shoes04'], coupes={H3: dict(manche=COURTE)}, peint=chemise(CIEL, KAKI), sac=('#23272e', '#101114')),
 'lyceenne_aicha': dict(pieces=[H3, 'shoes_shoes04'], coupes={H3: dict(manche=COURTE*.95, sans_bas=True)}, peint=chemise(CIEL, MARINE), jupe=dict(uni=MARINE, plis=True, genou=-1.7), sac=('#5b6b3c', '#20241a')),
 'passante_estelle': dict(pieces=[TUN], peint=robe('pois', 2.2), sandales=('claquette', SEMELLE, '#a8782c')),
 'passante_sandrine': dict(pieces=[JUPE, 'shoes_shoes04'], coupes={'shoes_shoes04': dict(cheville=.12)}, peint=lambda t, n: (t.teindre(t.haut, '#e7dccb'), t.teindre(t.bas, '#4a1f2c'), t.ecrire(n+'_tenue'))[-1]),
 'passante_claudine': dict(pieces=[TUN], peint=robe('soleil', 2.6), kaba='soleil', sandales=('claquette', CUIR, CUIR)),
 'mami_rose': dict(pieces=[TUN], peint=robe('indigo', 2.6), kaba='indigo', foulard=('losanges', 'noue'), sandales=('tong', SEMELLE, '#e6e1d6')),
 'passante_nadine': dict(pieces=[F1, 'shoes_shoes05'], coupes={'shoes_shoes05': dict(cheville=.10, couvert=True)}, nattes=dict(count=130, length=1.7, seed=31, tie=True), peint=tee('#efece4', '#26374d', raye=('#a3283a', .42, .42)), sac=('#2f5d62', '#17272a')),
 'passant_joel': dict(afro=dict(height=.03), pieces=[H4], coupes={H4: dict(genou=.10)}, peint=tee('#23242a', '#5b7797', [('BONABÉRI', .95, 2.3), ('LE PONT', 1.45, 1.2)], '#e9a63a'), casquette=('#b23a2a', False), sandales=('claquette', SEMELLE, '#2b2b30')),
 'passant_armand': dict(pieces=[BLEU, 'shoes_shoes01'], peint=combinaison('#3d5273')),
}


def appliquer(d):
    """Remplace les pièces du personnage ; les autres traits (visage, peau, coiffure) ne changent pas."""
    t = TENUES.get(d['id'])
    if t: d.pop('kaba', None); d.update(t)
    return d


def textures(d):
    if 'peint' not in d: return d['T']()
    k = d['pieces'][0]; r = {k: d['peint'](V.Toile(k, d), d['id'])}
    return r


def tissu_de(d, spec, nom):
    n = d['id']
    if spec.startswith('#'): return uni(n, nom, spec)
    return V.ecrire_tissu(n+'_'+nom, imprime(n, spec), 1)


def ajouter(d, c, arm, ob):
    n = d['id']; O = []; J = lambda k: c[char.groups()['joint-'+k]].mean(0); M = lambda nom, tex, r=.85: char.mat(n+'_'+nom, tex, r, two=True, spec=.25); h = ob[d['pieces'][0]]
    if 'jupe' in d:
        q = d['jupe']; haut, bas = V.hauteurs(c, q); m = M('pagne' if 'tissu' in q else 'jupe', tissu_de(d, q.get('tissu', q.get('uni')), 'pagne')); pts = np.vstack([c[:13380], uniforme.P_de(h)])
        O.append(V.tomber(n, 'jupe', c, arm, m, haut, bas, corps=pts, rabat=not q.get('plis'), plis_=.10 if q.get('plis') else .05, nplis=22 if q.get('plis') else 9, ampleur=q.get('ampleur', .55 if q.get('plis') else .30), rep=5.))
        if q.get('noeud'): O += V.noeud(n, c, arm, m, haut, pts)
        if d.get('tablier'): O.append(V.tomber(n, 'tablier', c, arm, M('tablier', uni(n, 'tablier', d['tablier'])), haut+.05, J('l-knee')[1]+.3, corps=pts, arc=.72, rabat=False, ecart=.13, ampleur=.30, plis_=.03, nplis=14))
    if d.get('foulard'): O += V.foulard(n, c, arm, M('foulard', tissu_de(d, d['foulard'][0], 'foulard')), d['foulard'][1])
    if d.get('casquette'): O += V.casquette(n, c, arm, M('casquette', uni(n, 'casquette', d['casquette'][0])), d['casquette'][1])
    if d.get('sandales'):
        f, s, b = d['sandales']; O += V.sandales(n, c, arm, M('semelle', tuple(hexrgb(s)), .8), M('bride', tuple(hexrgb(b)), .6), c[:13380, 1].min(), f)
    if d.get('sac'): O += V.sac_a_dos(n, c, arm, uniforme.Surface(h), M('sac', uni(n, 'sac', d['sac'][0], .08), .8), M('sangle', tuple(hexrgb(d['sac'][1])), .8))
    return O
