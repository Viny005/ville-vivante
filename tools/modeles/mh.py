"""Lecture des données MakeHuman CC0 (paquets ara3d-data) et calcul des corps/vêtements."""
import gzip, json, struct, os, itertools
import numpy as np
A = os.environ.get('MH_ASSETS', '/tmp/p/x/ara3d-data-1.4.0.tgz/package/assets')
def pack(f):
    b = gzip.decompress(open(os.path.join(A, f), 'rb').read())
    n = struct.unpack('<I', b[4:8])[0]
    m = json.loads(b[8:8+n]); o = 8+n; o += (-o) % 4 if False else 0
    arr = {}
    for a in m['arrays']:
        t = {'Uint32Array': '<u4', 'Float32Array': '<f4', 'Uint8Array': 'u1', 'Uint16Array': '<u2'}[a['type']]
        arr[a['name']] = np.frombuffer(b, t, a['length'], o+a['offset'])
    return m['meta'], arr
CAT = json.load(open(os.path.join(A, 'catalog.json')))
_bm, _b = pack('base.pack'); _tm, _t = pack('targets.pack')
BASE = _b['positions'].reshape(-1, 3).astype(np.float64)
TG = _tm['targets']
def target(name):
    s, n, k = TG[name]
    sl = slice(s, s+n)
    def ax(c):  # deltas int16 cumulés
        d = (_t[c+'lo'][sl].astype(np.uint16) | (_t[c+'hi'][sl].astype(np.uint16) << 8))
        return np.cumsum(d.astype(np.int64)).astype(np.uint16).astype(np.int16)*k
    return np.cumsum(_t['idx'][sl].astype(np.int64)) % 65536, np.stack([ax('x'), ax('y'), ax('z')], 1)
def macro(gender, age, muscle, weight, height, prop, african=1.0, asian=0, caucasian=0):
    """valeurs 0..1 à la MakeHuman ; age en années."""
    a = .1875+(age-10)/15*(.5-.1875) if age < 25 else .5+(age-25)/65*.5
    if a < .5: ages = {'child': (.5-a)/(.5-.1875), 'young': 1-(.5-a)/(.5-.1875)}
    else: ages = {'young': 1-(a-.5)*2, 'old': (a-.5)*2}
    g = {'male': gender, 'female': 1-gender}
    tri = lambda v, n: {'min'+n: max(0, 1-2*v), 'average'+n: 1-abs(2*v-1), 'max'+n: max(0, 2*v-1)}
    out = {}
    for (gn, gv), (an, av) in itertools.product(g.items(), ages.items()):
        if gv*av == 0: continue
        for r, rv in (('african', african), ('asian', asian), ('caucasian', caucasian)):
            out[f'macrodetails/{r}-{gn}-{an}'] = rv*gv*av
        for (mn, mv), (wn, wv) in itertools.product(tri(muscle, 'muscle').items(), tri(weight, 'weight').items()):
            v = gv*av*mv*wv
            if v == 0: continue
            out[f'macrodetails/universal-{gn}-{an}-{mn}-{wn}'] = v
            h = 'maxheight' if height > .5 else 'minheight'
            out[f'macrodetails/height/{gn}-{an}-{mn}-{wn}-{h}'] = v*abs(2*height-1)
            p = 'idealproportions' if prop > .5 else 'uncommonproportions'
            out[f'macrodetails/proportions/{gn}-{an}-{mn}-{wn}-{p}'] = v*abs(2*prop-1)
    return out
def body(weights):
    c = BASE.copy()
    for n, v in weights.items():
        if v and n in TG:
            i, d = target(n); c[i] += d*v
        elif v: print('cible absente', n)
    return c
def fit(meta, arr, c):
    r = arr['refs'].reshape(-1, 3).astype(int); w = arr['weights'].reshape(-1, 3); o = arr['offsets'].reshape(-1, 3)
    s = np.ones(3)
    for i, t in enumerate(meta.get('scale') or []):
        if t: s[i] = abs(c[t[0]][i]-c[t[1]][i])/t[2]
    return (c[r]*w[..., None]).sum(1)+o*s, r, w
