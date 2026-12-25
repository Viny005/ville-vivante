"""Prépare la carte de Douala pour le jeu à partir d'extraits Overture Maps.

Entrée : dossier contenant division/segment/water/land_use/building .parquet
Sortie : ../carte/ (textures WebP, bâtiments binaires, noms, rues, itinéraire)
Données : © contributeurs OpenStreetMap (ODbL), Overture Maps Foundation.
Les hauteurs de bâtiments sont INVENTÉES : la source n'en contient presque aucune.
"""
import heapq, json, math, struct, sys, zlib
from pathlib import Path
import cairo, numpy as np, shapely
import pyarrow.parquet as pq
from PIL import Image

SRC = Path(sys.argv[1]); OUT = Path(__file__).resolve().parent.parent / "carte"
LON0, LAT0 = 9.70, 4.045
KX = 111320 * math.cos(math.radians(LAT0)); KZ = 110574
FULL = (9.60, 3.95, 9.86, 4.14)      # agglomération
VILLE = (9.66, 4.00, 9.76, 4.09)     # centre détaillé (avec bâtiments)
AKWA = (9.688, 4.036, 9.712, 4.060)  # mini-carte
CLASSES = {  # largeur m, teinte, ordre
    "trunk": (24, 5), "primary": (19, 4), "secondary": (15, 3), "tertiary": (11, 2),
    "unclassified": (7, 1), "residential": (6, 1), "pedestrian": (5, 1), "unknown": (5, 1),
    "service": (4, 0), "track": (4, 0), "path": (2.5, 0), "footway": (2.5, 0), "steps": (2.5, 0)}

def lire(nom, cols):
    return pq.read_table(SRC / f"{nom}.parquet", columns=cols)

def metres(g):
    return shapely.transform(g, lambda c: np.column_stack([(c[:, 0]-LON0)*KX, -(c[:, 1]-LAT0)*KZ]))

def rgb(h): return tuple(int(h[i:i+2], 16)/255 for i in (0, 2, 4))

print("lecture")
s = lire("segment", ["subtype", "class", "names", "geometry"]).to_pylist()
sg = metres(shapely.from_wkb([r["geometry"] for r in s]))
w = lire("water", ["subtype", "class", "names", "geometry"]).to_pylist()
wg = metres(shapely.from_wkb([r["geometry"] for r in w]))
lu = lire("land_use", ["class", "names", "geometry"]).to_pylist()
lg = metres(shapely.from_wkb([r["geometry"] for r in lu]))

bati = metres(shapely.from_wkb(lire("building", ["geometry"])["geometry"].to_numpy(zero_copy_only=False)))

def chemin(c, g):
    t = g.geom_type
    if t == "Polygon":
        for ring in [g.exterior, *g.interiors]:
            p = np.asarray(ring.coords); c.move_to(*p[0]); [c.line_to(*q) for q in p[1:]]; c.close_path()
    elif t == "LineString":
        p = np.asarray(g.coords); c.move_to(*p[0]); [c.line_to(*q) for q in p[1:]]
    elif hasattr(g, "geoms"):
        for k in g.geoms: chemin(c, k)

VEGETAL = {"grass", "park", "golf_course", "garden", "village_green", "recreation_ground", "meadow", "national_park", "species_management_area", "orchard", "farmland", "playground"}
def dessiner(bbox, taille, nom, qualite=86, min_px=0.0):
    x0, z1 = (bbox[0]-LON0)*KX, -(bbox[1]-LAT0)*KZ
    x1, z0 = (bbox[2]-LON0)*KX, -(bbox[3]-LAT0)*KZ
    W = taille; H = round(taille*(z1-z0)/(x1-x0)); e = W/(x1-x0)
    surf = cairo.ImageSurface(cairo.FORMAT_RGB24, W, H); c = cairo.Context(surf)
    c.scale(e, e); c.translate(-x0, -z0); cadre = shapely.box(x0, z0, x1, z1)
    c.set_source_rgb(*rgb("3b3f39")); c.paint(); c.set_line_join(cairo.LINE_JOIN_ROUND); c.set_line_cap(cairo.LINE_CAP_ROUND)
    vis = shapely.intersects(lg, cadre)
    for r, g, v in zip(lu, lg, vis):
        if not v or "Polygon" not in g.geom_type: continue
        k = r["class"]
        t = "39492f" if k in VEGETAL else "444039" if k in ("industrial", "railway", "military", "airfield", "naval_base") else "4a4a35" if k in ("pitch", "stadium", "track", "cemetery") else "46433c" if k in ("retail", "commercial") else None
        if t: c.set_source_rgb(*rgb(t)); chemin(c, g); c.fill()
    c.set_fill_rule(cairo.FILL_RULE_EVEN_ODD)
    vis = shapely.intersects(wg, cadre)
    c.set_source_rgb(*rgb("16282b"))
    for r, g, v in zip(w, wg, vis):
        if v and "Polygon" in g.geom_type and r["class"] != "swimming_pool": chemin(c, g); c.fill()
    for r, g, v in zip(w, wg, vis):
        if v and "LineString" in g.geom_type and r["class"] in ("stream", "canal", "river"):
            c.set_line_width(max(18 if r["class"] == "river" else 5, min_px/e)); chemin(c, g); c.stroke()
    c.set_source_rgb(*rgb("55584f"))
    if e > .3:
        for g in bati[shapely.intersects(bati, cadre)]: chemin(c, g); c.fill()
    vis = shapely.intersects(sg, cadre)
    teintes = ["57594f", "72736a", "8d8c81", "a5a294", "bdb8a6", "cdc5ac"]
    for contour in (True, False):
        for rang in range(6):
            c.set_source_rgb(*(rgb("262a27") if contour else rgb(teintes[rang])))
            for r, g, v in zip(s, sg, vis):
                if not v or r["subtype"] != "road": continue
                l, o = CLASSES.get(r["class"], (5, 1))
                if o != rang: continue
                l = max(l, min_px/e*(0.5+o*0.35))
                c.set_line_width(l + (max(2.4, 1.4/e) if contour else 0)); chemin(c, g); c.stroke()
    c.set_source_rgb(*rgb("1d201e")); c.set_line_width(max(2.2, 1/e)); c.set_dash([9, 5])
    for r, g, v in zip(s, sg, vis):
        if v and r["subtype"] == "rail": chemin(c, g); c.stroke()
    a = np.ndarray((H, W, 4), np.uint8, surf.get_data(), strides=(surf.get_stride(), 4, 1))[:, :, 2::-1].copy()
    Image.fromarray(a).save(OUT / f"{nom}.webp", quality=qualite, method=4)
    print(nom, W, H, f"{1/e:.2f} m/px")
    return [x0, z0, x1, z1]

emprises = {"agglomeration": dessiner(FULL, 4096, "agglomeration", 84, 1.6), "ville": dessiner(VILLE, 4096, "ville", 84, 1.0), "akwa": dessiner(AKWA, 4096, "akwa", 82)}

print("bâtiments")
bg = bati
etages = lire("building", ["num_floors"])["num_floors"].to_pylist()
aire = shapely.area(bg); ok = aire > 25; bg, aire = bg[ok], aire[ok]; etages = [e for e, k in zip(etages, ok) if k]
rect = shapely.oriented_envelope(bg); cen = shapely.centroid(rect)
p = shapely.get_coordinates(shapely.boundary(rect)).reshape(-1, 5, 2)
a, b = p[:, 1]-p[:, 0], p[:, 2]-p[:, 1]
L, l = np.hypot(*a.T), np.hypot(*b.T); ang = np.arctan2(a[:, 1], a[:, 0]) % math.pi
cx, cz = shapely.get_x(cen), shapely.get_y(cen); remplissage = np.clip(aire/np.maximum(L*l, 1), .3, 1)**.5
rng = np.random.default_rng(237)
affaires = np.exp(-(((cx+400)/900)**2 + ((cz+500)/900)**2)) + .8*np.exp(-(((cx+1500)/700)**2 + ((cz-250)/600)**2))
n = 1 + (rng.random(len(cx)) < .35) + np.where((aire > 180), rng.random(len(cx))*7*affaires, 0) + np.where((aire > 450) & (aire < 2500), rng.random(len(cx))**3*9*affaires, 0)
n = np.where(aire > 2500, np.minimum(n, 3), n)
h = np.array([e*3.2 if e else k*3.2 for e, k in zip(etages, np.floor(n))])
d = np.column_stack([(cx+8192)*4, (cz+8192)*4, L*remplissage*10, l*remplissage*10, h*10, ang/math.pi*65535])
d = np.clip(np.round(d), 0, 65535).astype("<u2")
d = d[(np.abs(cx) < 8000) & (np.abs(cz) < 8000)]
(OUT / "batiments.bin").write_bytes(d.tobytes()); print(len(d), "bâtiments")

print("noms, rues, itinéraire")
div = lire("division", ["subtype", "names", "geometry"]).to_pylist()
noms = []
for r in div:
    g = shapely.from_wkb(r["geometry"]); noms.append({"nom": r["names"]["primary"], "type": r["subtype"], "x": round((g.x-LON0)*KX), "z": round(-(g.y-LAT0)*KZ)})
graphe, points = {}, {}
def cle(q): return (round(q[0], 1), round(q[1], 1))
for r, g in zip(s, sg):
    if r["subtype"] != "road" or r["class"] in ("path", "footway", "steps", "track"): continue
    v = {"trunk": 1, "primary": 1, "secondary": 1.05, "tertiary": 1.2}.get(r["class"], 1.7)
    nom = (r["names"] or {}).get("primary") or ""
    q = np.asarray(g.coords)
    for i in range(len(q)-1):
        u, k = cle(q[i]), cle(q[i+1]); dd = math.dist(u, k)
        graphe.setdefault(u, []).append((k, dd*v, nom)); graphe.setdefault(k, []).append((u, dd*v, nom))
def proche(x, z): return min(graphe, key=lambda q: (q[0]-x)**2+(q[1]-z)**2)
def trajet(a, b):
    a, b = proche(*a), proche(*b); dist, prec, tas = {a: 0}, {}, [(0, a)]
    while tas:
        c, u = heapq.heappop(tas)
        if u == b: break
        if c > dist[u]: continue
        for k, dd, nom in graphe[u]:
            if c+dd < dist.get(k, 1e18): dist[k] = c+dd; prec[k] = (u, nom); heapq.heappush(tas, (c+dd, k))
    pts, etapes = [b], []
    while pts[-1] != a:
        u, nom = prec[pts[-1]]; etapes.append(nom); pts.append(u)
    pts.reverse(); etapes.reverse(); lon = sum(math.dist(pts[i], pts[i+1]) for i in range(len(pts)-1))
    res = []; cum = 0
    for i, nm in enumerate(etapes):
        if not res or (nm and nm != res[-1]["rue"]): res.append({"rue": nm, "a": round(cum)})
        cum += math.dist(pts[i], pts[i+1])
    return {"points": [list(q) for q in pts], "metres": round(lon), "etapes": res}
def loc(lon, lat): return ((lon-LON0)*KX, -(lat-LAT0)*KZ)
iti = {"akwa_bonapriso": trajet(loc(9.6975, 4.0500), loc(9.6950, 4.0262)), "akwa_deido": trajet(loc(9.6975, 4.0500), loc(9.7125, 4.0640))}
rues = {}
for r, g in zip(s, sg):
    nm = (r["names"] or {}).get("primary")
    if nm and r["class"] in ("trunk", "primary", "secondary", "tertiary"):
        q = g.interpolate(.5, normalized=True); rues.setdefault(nm, []).append((g.length, round(q.x), round(q.y)))
rues = [{"nom": k, "x": max(v)[1], "z": max(v)[2], "l": round(sum(i[0] for i in v))} for k, v in rues.items()]
json.dump({"origine": [LON0, LAT0], "metres_par_degre": [KX, KZ], "emprises": emprises, "noms": noms, "rues": rues, "itineraires": iti}, open(OUT / "carte.json", "w"), ensure_ascii=False)
for k, v in iti.items(): print(k, v["metres"], [e for e in v["etapes"]][:14])
