"""Petit moteur de carrosserie : surface implicite + panneaux découpés par contours, normales analytiques.
Repère : s vers l'avant, x vers la gauche du véhicule (vu de face), z vers le haut. Export Blender : (x, -s, z) => avant +Z glTF."""
import bpy, numpy as np, math
from shapely.geometry import Polygon, LineString, MultiPolygon, Point, box
from shapely.ops import unary_union
from mathutils.geometry import delaunay_2d_cdt
from mathutils import Vector
from scipy.interpolate import PchipInterpolator as PI
import shapely
def smax(a, b, k):
    h = np.clip(k-np.abs(a-b), 0, None); return np.maximum(a, b)+h*h/(4*k)
def smin(a, b, k): return -smax(-a, -b, k)
def cur(*p): p = np.array(p, float); f = PI(p[:, 0], p[:, 1]); return lambda t: f(np.clip(t, p[0, 0], p[-1, 0]))
class Body:
    def __init__(b, F, cf=(1.25, 0), cr=(-1.25, 0)): b.F = F; b.cf = cf[0]; b.cr = cr[0]
    def ray(b, kind, a, c, inside=None):
        """renvoie x,s,z ; le rayon part de l'extérieur"""
        a = np.asarray(a, float); c = np.asarray(c, float)
        if kind == 'side': o = np.stack([0*a, a, c], -1); d = np.stack([1+0*a, 0*a, 0*a], -1); hi = 1.2
        elif kind == 'top': o = np.stack([a, c, 0*a+.6], -1); d = np.stack([0*a, 0*a, 1+0*a], -1); hi = 1.6
        elif kind == 'front': o = np.stack([0*a, 0*a+b.cf, c], -1); d = np.stack([np.sin(a), np.cos(a), 0*a], -1); hi = 1.6
        elif kind == 'rear': o = np.stack([0*a, 0*a+b.cr, c], -1); d = np.stack([np.sin(a), -np.cos(a), 0*a], -1); hi = 1.6
        # recherche du dernier passage intérieur -> extérieur
        T = np.linspace(0, hi, 90); P = o[..., None, :]+d[..., None, :]*T[:, None]; ins = b.F(P[..., 0], P[..., 1], P[..., 2]) < 0
        last = np.where(ins.any(-1), len(T)-1-np.argmax(ins[..., ::-1], -1), 0); lo = T[last]; h = T[np.minimum(last+1, len(T)-1)]
        for _ in range(26):
            m = (lo+h)/2; p = o+d*m[..., None]; i = b.F(p[..., 0], p[..., 1], p[..., 2]) < 0; lo = np.where(i, m, lo); h = np.where(i, h, m)
        return o+d*lo[..., None]
    def grad(b, P, e=2e-3):
        x, s, z = P.T; g = np.stack([b.F(x+e, s, z)-b.F(x-e, s, z), b.F(x, s+e, z)-b.F(x, s-e, z), b.F(x, s, z+e)-b.F(x, s, z-e)], 1); return g/np.linalg.norm(g, axis=1, keepdims=True)
def B(P): P = np.asarray(P, float); return np.stack([P[:, 0], -P[:, 1], P[:, 2]], 1)
def densify(r, st):
    r = np.asarray(r.coords)[:-1]; o = []
    for i in range(len(r)):
        a, b = r[i], r[(i+1) % len(r)]; n = max(1, int(np.ceil(np.linalg.norm(b-a)/st))); o += [a+(b-a)*k/n for k in range(n)]
    return np.array(o)
def tri(poly, st, bst, sup=None):
    """sup : points ajoutés là où la forme change vite (passages de roue)"""
    V = []; E = []
    for r in [poly.exterior]+list(poly.interiors):
        p = densify(r, bst); k = len(V); V += p.tolist(); E += [(k+i, k+(i+1) % len(p)) for i in range(len(p))]
    nb = len(V); x0, y0, x1, y1 = poly.bounds; inn = poly.buffer(-min(st, bst)*.55)
    gx, gy = np.meshgrid(np.arange(x0+st*.5, x1, st), np.arange(y0+st*.5, y1, st)); pts = np.stack([gx.ravel(), gy.ravel()], 1)
    if not inn.is_empty: V += pts[shapely.contains_xy(inn, pts[:, 0], pts[:, 1])].tolist()
    if sup is not None and not inn.is_empty: V += sup[shapely.contains_xy(inn, sup[:, 0], sup[:, 1])].tolist()
    v, e, f, *_ = delaunay_2d_cdt([Vector(p) for p in V], E, [], 0, 1e-7)
    v = np.array([tuple(q) for q in v]); f = np.array([t for t in f if len(t) == 3]); c = v[f].mean(1); f = f[shapely.contains_xy(poly, c[:, 0], c[:, 1])]
    a = v[f]; ar = (a[:, 1, 0]-a[:, 0, 0])*(a[:, 2, 1]-a[:, 0, 1])-(a[:, 1, 1]-a[:, 0, 1])*(a[:, 2, 0]-a[:, 0, 0]); f[ar < 0] = f[ar < 0][:, ::-1]
    f = f[abs(ar) > 1e-9]
    ed = {}
    for t in f:
        for i in range(3): ed[(t[i], t[(i+1) % 3])] = 1
    bd = [(a, b_) for (a, b_) in ed if (b_, a) not in ed]
    return v, f, bd
def obj(name, V, F, m, N=None, uv=None, smooth=True, mats=None):
    me = bpy.data.meshes.new(name); me.from_pydata(B(V).tolist(), [], [list(map(int, f))[::-1] for f in F])
    if uv is not None:
        u = me.uv_layers.new(name='UVMap'); L = np.zeros(len(me.loops), int); me.loops.foreach_get('vertex_index', L); u.data.foreach_set('uv', np.asarray(uv, np.float32)[L].ravel())
    me.polygons.foreach_set('use_smooth', [smooth]*len(me.polygons)); me.materials.append(m); me.update()
    if N is not None: me.normals_split_custom_set_from_vertices(B(N).tolist())
    o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); return o
def merge(name, parts, m=None):
    """parts : (V,F,N,uv)"""
    V = []; F = []; N = []; U = []; k = 0
    for v, f, n, u in parts: V.append(v); F += [[int(i)+k for i in t] for t in f]; N.append(n); U.append(u if u is not None else np.zeros((len(v), 2))); k += len(v)
    return obj(name, np.concatenate(V), F, m, np.concatenate(N), np.concatenate(U))
def panel(body, poly, kind, st=.05, bst=.02, off=0., lip=.014, uvf=None, flip=False, mirror=1, bulge=None, sup=None):
    """panneau : (V,F,N,uv) avec retour de tôle vers l'intérieur"""
    out = []
    for pg in (poly.geoms if isinstance(poly, MultiPolygon) else [poly]):
        v, f, bd = tri(pg, st, bst, sup); P = body.ray(kind, v[:, 0], v[:, 1]); N = body.grad(P); P = P+N*off
        if bulge: P = P+N*bulge(v)[:, None]
        g = P[f]; w = np.cross(g[:, 1]-g[:, 0], g[:, 2]-g[:, 0]); s = np.sum(w*N[f].mean(1), 1).sum()
        if s < 0: f = f[:, ::-1]; bd = [(b, a) for a, b in bd]
        uv = uvf(v) if uvf else v
        V = [P]; Nn = [N]; U = [uv]; F = [list(t) for t in f]; k = len(P)
        if lip:
            c = {}
            idx = sorted({a for e in bd for a in e}); mp = {a: i for i, a in enumerate(idx)}; A = P[idx]; nn = N[idx]
            tan = np.zeros_like(A)
            for a, b in bd: t = P[b]-P[a]; t /= max(np.linalg.norm(t), 1e-9); tan[mp[a]] += t; tan[mp[b]] += t
            outw = np.cross(tan, nn); outw /= np.maximum(np.linalg.norm(outw, axis=1, keepdims=True), 1e-9)
            r = .0022; m = len(idx)
            V += [A+outw*r*.7-nn*r*.35, A+outw*r-nn*r*1.4, A+outw*r-nn*lip]; Nn += [(nn+outw)/1.414, outw, outw]; U += [uv[idx]]*3
            rows = [np.array(idx), k+np.arange(m), k+m+np.arange(m), k+2*m+np.arange(m)]
            for a, b in bd:
                for q in range(3): F.append([rows[q][mp[b]], rows[q][mp[a]], rows[q+1][mp[a]], rows[q+1][mp[b]]])
        V = np.concatenate(V); Nn = np.concatenate(Nn); U = np.concatenate(U)
        if mirror < 0: V = V*[-1, 1, 1]; Nn = Nn*[-1, 1, 1]; F = [t[::-1] for t in F]
        out.append((V, F, Nn, U))
    k = 0; Vs = []; Fs = []
    for v, f, n, u in out: Vs.append(v); Fs += [[int(i)+k for i in t] for t in f]; k += len(v)
    return np.concatenate(Vs), Fs, np.concatenate([o[2] for o in out]), np.concatenate([o[3] for o in out])
def mat(name, col, rough=.5, metal=0, coat=0, trans=0, emis=None, est=0, img=None, normal=None, alpha=None, spec=.5, nstr=1):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']
    if isinstance(col, str): h = [int(col[i:i+2], 16)/255 for i in (1, 3, 5)]; col = [((c+.055)/1.055)**2.4 if c > .04 else c/12.92 for c in h]
    b.inputs['Base Color'].default_value = (*col, 1); b.inputs['Roughness'].default_value = rough; b.inputs['Metallic'].default_value = metal; b.inputs['Specular IOR Level'].default_value = spec
    if coat: b.inputs['Coat Weight'].default_value = coat; b.inputs['Coat Roughness'].default_value = .04
    if trans: b.inputs['Transmission Weight'].default_value = trans; b.inputs['IOR'].default_value = 1.05 if trans > .9 else 1.45
    if emis: b.inputs['Emission Color'].default_value = (*emis, 1); b.inputs['Emission Strength'].default_value = est
    if alpha is not None: b.inputs['Alpha'].default_value = alpha
    if img:
        t = nt.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(img, check_existing=True); nt.links.new(t.outputs[0], b.inputs['Base Color'])
        if alpha == 'tex' or img.endswith('.png'): nt.links.new(t.outputs[1], b.inputs['Alpha'])
    if normal:
        t = nt.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(normal, check_existing=True); t.image.colorspace_settings.name = 'Non-Color'; n = nt.nodes.new('ShaderNodeNormalMap'); n.inputs[0].default_value = nstr; nt.links.new(t.outputs[0], n.inputs[1]); nt.links.new(n.outputs[0], b.inputs['Normal'])
    m.use_backface_culling = False; return m
# primitives (repère véhicule x,s,z)
def lathe(prof, n=36, axis='x', at=(0, 0, 0), a0=0, a1=2*np.pi):
    """prof : (rayon, position axiale)"""
    prof = np.array(prof, float); t = np.linspace(a0, a1, n+1); m = len(prof); V = np.zeros((m, n+1, 3)); d = np.gradient(prof, axis=0); nr = np.stack([d[:, 1], -d[:, 0]], 1); nr /= np.maximum(np.linalg.norm(nr, axis=1, keepdims=True), 1e-9)
    c, s = np.cos(t), np.sin(t); N = np.zeros_like(V)
    ia, ib, ic = {'x': (0, 1, 2), 's': (1, 2, 0), 'z': (2, 0, 1)}[axis]
    V[..., ia] = prof[:, 1, None]; V[..., ib] = prof[:, 0, None]*c; V[..., ic] = prof[:, 0, None]*s; N[..., ia] = nr[:, 1, None]; N[..., ib] = nr[:, 0, None]*c; N[..., ic] = nr[:, 0, None]*s
    F = [[i*(n+1)+j, i*(n+1)+j+1, (i+1)*(n+1)+j+1, (i+1)*(n+1)+j] for i in range(m-1) for j in range(n)]
    uv = np.stack(np.broadcast_arrays(t[None]/(2*np.pi), np.linspace(0, 1, m)[:, None]), -1).reshape(-1, 2)
    return fix(V.reshape(-1, 3)+np.array(at), F, N.reshape(-1, 3), uv)
def fix(V, F, N, uv):
    F2 = []
    for f in F:
        a, b, c = V[f[0]], V[f[1]], V[f[2]]; w = np.cross(b-a, c-a)
        if np.linalg.norm(w) < 1e-12 and len(f) > 3: w = np.cross(V[f[2]]-a, V[f[3]]-a)
        F2.append(f if w@N[f].sum(0) >= 0 else f[::-1])
    return V, F2, N, uv
def tube(path, r, n=12, closed=False, sm=True):
    P = np.array(path, float)
    if sm and len(P) > 2:
        t = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]); from scipy.interpolate import CubicSpline
        if closed: P = np.vstack([P, P[:1]]); t = np.concatenate([t, [t[-1]+np.linalg.norm(P[-1]-P[-2])]])
        cs = CubicSpline(t, P, bc_type='periodic' if closed else 'natural'); P = cs(np.linspace(0, t[-1], max(8, len(P)*7)))
    R = np.broadcast_to(np.asarray(r, float) if np.ndim(r) else np.full(len(P), r), len(P)) if np.ndim(r) == 0 or len(r) == len(P) else np.interp(np.linspace(0, 1, len(P)), np.linspace(0, 1, len(r)), r)
    T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); u = np.cross(T[0], [.3, .5, .8]); V = []; N = []; a = np.linspace(0, 2*np.pi, n+1)
    for i in range(len(P)):
        u = u-T[i]*(u@T[i]); u /= np.linalg.norm(u); w = np.cross(T[i], u); q = np.cos(a)[:, None]*u+np.sin(a)[:, None]*w; V.append(P[i]+q*R[i]); N.append(q)
    m = len(P); F = [[i*(n+1)+j, i*(n+1)+j+1, (i+1)*(n+1)+j+1, (i+1)*(n+1)+j] for i in range(m-1) for j in range(n)]
    V = np.concatenate(V); N = np.concatenate(N)
    if not closed: # bouchons
        for e, sg in ((0, -1), (m-1, 1)):
            k = len(V); V = np.vstack([V, V[e*(n+1):(e+1)*(n+1)], P[e][None]]); N = np.vstack([N, np.tile(T[e]*sg, (n+2, 1))]); F += [[k+j, k+j+1, k+n+1] for j in range(n)]
    return fix(V, F, N, np.zeros((len(V), 2)))
def rbox(c, size, r=.02, seg=3, rot=None, taper=None, puff=0):
    """boîte arrondie (superellipsoïde échantillonnée)"""
    # deux facettes suffisent aux petits arrondis
    seg = min(seg, 2); n = 2*seg+(5 if puff else 2); V = []; F = []; N = []
    h = np.array(size)/2; r = min(r, h.min()*.98); k = 0
    for ax in range(3):
        for sg in (-1, 1):
            u, w = [(1, 2), (2, 0), (0, 1)][ax]; g = lambda H: np.unique(np.concatenate([np.linspace(-H, -H+r, seg+1), np.linspace(-H+r, H-r, n-2*seg), np.linspace(H-r, H, seg+1)]))
            a, b = np.meshgrid(g(h[u]), g(h[w]), indexing='ij'); p = np.zeros(a.shape+(3,)); p[..., ax] = sg*h[ax]; p[..., u] = a; p[..., w] = b
            q = np.clip(p, -(h-r), h-r); d = p-q; d /= np.maximum(np.linalg.norm(d, axis=-1, keepdims=True), 1e-9); p = q+d*r
            if puff: p[..., ax] += sg*puff*np.clip(1-(a/h[u])**2, 0, 1)*np.clip(1-(b/h[w])**2, 0, 1)
            m1, m2 = a.shape; V.append(p.reshape(-1, 3)); N.append(d.reshape(-1, 3)); F += [[k+i*m2+j, k+i*m2+j+1, k+(i+1)*m2+j+1, k+(i+1)*m2+j] for i in range(m1-1) for j in range(m2-1)]; k += m1*m2
    V = np.concatenate(V); N = np.concatenate(N); U = (V[:, [1, 2]]+V[:, [0, 0]])*2
    if taper is not None: V = taper(V)
    if rot is not None: R = np.array(rot); V = V@R.T; N = N@R.T
    V, F, N, U = fix(V, F, N, U); return V+np.array(c), F, N, U
def rx(d): a = math.radians(d); return np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])
def mir(p): V, F, N, U = p; return V*[-1, 1, 1], [f[::-1] for f in F], N*[-1, 1, 1], U
