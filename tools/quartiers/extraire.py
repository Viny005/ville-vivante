"""Extrait un quartier réel (rues, emprises au sol, canaux) d'Overture Maps vers un JSON lu par Godot.

Usage : python tools/quartiers/extraire.py <dossier_parquet> <sortie.json> [lat lon demi_cote marge]
Repère Godot : mètres, X vers l'est, Z vers le sud, origine au centre du secteur.

Réel : tracé des rues et des canaux, position, taille et orientation des bâtiments.
Inventé, car absent des données : relief, revêtement, hauteurs, passerelles. Une emprise de plus
de 420 m² est souvent un pâté de maisons vu en bloc par la détection : elle est redécoupée.
Données © contributeurs OpenStreetMap, Overture Maps Foundation, licence ODbL 1.0.
"""
import base64
import json
import math
import sys
import zlib

import numpy as np
import pyarrow.parquet as pq
import shapely
from shapely import affinity

LARGEURS = {"primary": 11, "secondary": 9, "tertiary": 7.5, "unclassified": 6, "residential": 4.6,
            "service": 3.4, "living_street": 4, "track": 3, "path": 1.8, "footway": 1.8, "steps": 1.8}


def lire(chemin, colonnes, boite):
    table = pq.read_table(chemin, columns=colonnes + ["geometry", "bbox"]).to_pylist()
    o, s, e, n = boite
    return [r for r in table if r["bbox"]["xmin"] < e and r["bbox"]["xmax"] > o
            and r["bbox"]["ymin"] < n and r["bbox"]["ymax"] > s]


def rectangle(forme):
    """Rectangle orienté de même aire que l'emprise : centre, largeur, profondeur, axe."""
    r = shapely.minimum_rotated_rectangle(forme)
    c = list(r.exterior.coords)[:4]
    u = np.subtract(c[1], c[0])
    v = np.subtract(c[2], c[1])
    a, b = np.hypot(*u), np.hypot(*v)
    k = math.sqrt(forme.area / max(a * b, .01))
    return np.array(r.centroid.coords[0]), a * k, b * k, u / a


def decouper(lot, hasard):
    """Partage un très grand bloc en parcelles d'environ 11 x 10 m, avec des passages irréguliers."""
    centre, a, b, axe = lot
    if a * b < 420:
        return [lot]
    travers = np.array([-axe[1], axe[0]])
    n, m = max(1, round(a / 11.5)), max(1, round(b / 10.5))
    morceaux = []
    for i in range(n):
        for j in range(m):
            if hasard.random() < .10:
                continue  # cour ou parcelle vide
            la, lb = a / n * hasard.uniform(.74, .93), b / m * hasard.uniform(.72, .92)
            place = centre + axe * ((i + .5) * a / n - a / 2) + travers * ((j + .5) * b / m - b / 2)
            morceaux.append((place + hasard.uniform(-.3, .3, 2), la, lb, axe))
    return morceaux


def bruit(cote, cellules, graine):
    """Bruit lisse entre 0 et 1, interpolé sur une grille aléatoire."""
    g = np.random.default_rng(graine).random((cellules + 2, cellules + 2))
    t = np.linspace(0, cellules, cote)
    i = t.astype(int)
    f = t - i
    f = f * f * (3 - 2 * f)
    l = g[i][:, i] * (1 - f) + g[i][:, i + 1] * f
    r = g[i + 1][:, i] * (1 - f) + g[i + 1][:, i + 1] * f
    return l * (1 - f)[:, None] + r * f[:, None]


def terrain(total, axes, rues, canal, fosses, poses):
    """Grille de 1 m : hauteur, passage, goudron, creux, herbe, distance au canal. Un octet par valeur, ligne par ligne (z puis x)."""
    n = int(total * 2) + 1
    lx, lz = np.meshgrid(np.linspace(-total, total, n), np.linspace(-total, total, n))
    pts = shapely.points(lx, lz)
    lisse = lambda x, a, b: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
    passage, goudron = np.zeros((n, n)), np.zeros((n, n))
    for axe, rue in zip(axes, rues):
        d = shapely.distance(axe, pts)
        voie = 1 - lisse(d, rue["largeur"] / 2 - .5, rue["largeur"] / 2 + .9)
        passage = np.maximum(passage, voie)
        goudron = np.maximum(goudron, voie * rue["goudron"])
    dc = shapely.distance(canal, pts) if canal is not None else np.full((n, n), 1e3)
    df = shapely.distance(fosses, pts) if fosses is not None else np.full((n, n), 1e3)
    grand, moyen, fin = bruit(n, 9, 1), bruit(n, 44, 2), bruit(n, 150, 3)
    h = np.clip((dc - 4) * .011, 0, 1.25) + (grand - .5) * .5 * lisse(dc, 4, 30) + (moyen - .5) * .14 + (fin - .5) * .07
    h -= passage * (.10 + (fin - .5) * .05)
    h -= .55 * (1 - lisse(df, .35, 1.1))
    creux = np.clip((.62 - moyen) * 1.6 + (.5 - fin) * .6, 0, 1) * (.35 + .65 * passage)
    bati = shapely.distance(shapely.union_all(poses), pts)
    herbe = (1 - passage) * lisse(moyen * .6 + grand * .5, .50, .68) * lisse(bati, .2, 1.4)
    herbe = np.maximum(herbe, (1 - passage) * (1 - lisse(dc, 2.6, 5)) * lisse(fin, .3, .6))
    herbe = np.maximum(herbe, (1 - passage) * (1 - lisse(df, .8, 2.2)) * .9)
    octets = np.stack([h * 50 + 128] + [q * 255 for q in (passage, goudron, creux, herbe)] + [dc * 25], -1)
    octets = np.clip(np.round(octets), 0, 255).astype(np.uint8)
    return {"pas": 1, "cote": n, "canaux": ["hauteur", "passage", "goudron", "creux", "herbe", "canal"],
            "hauteur": "(octet - 128) / 50 m", "canal": "distance à l'axe, octet / 25 m", "octets": octets.size,
            "zlib_base64": base64.b64encode(zlib.compress(octets.tobytes(), 9)).decode()}


def principal(dossier, sortie, lat=4.052921, lon=9.725820, demi=110.0, marge=60.0):
    kx, ky = 111320 * math.cos(math.radians(lat)), 110574
    total = demi + marge
    boite = (lon - total / kx, lat - total / ky, lon + total / kx, lat + total / ky)
    vers = lambda g: shapely.transform(shapely.from_wkb(g), lambda c: np.c_[(c[:, 0] - lon) * kx, -(c[:, 1] - lat) * ky])
    cadre = shapely.box(-total, -total, total, total)
    rues, axes = [], []
    for r in lire(f"{dossier}/segment.parquet", ["names", "class", "subtype"], boite):
        if r["subtype"] != "road":
            continue
        coupe = vers(r["geometry"]).intersection(cadre)
        for ligne in getattr(coupe, "geoms", [coupe]):
            if ligne.geom_type != "LineString" or ligne.length < 3:
                continue
            large = LARGEURS.get(r["class"], 3.4)
            ligne = ligne.simplify(.25)
            rues.append({"nom": (r["names"] or {}).get("primary") or "", "classe": r["class"], "largeur": large,
                         "points": [[round(x, 2), round(y, 2)] for x, y in ligne.coords]})
            axes.append(ligne)
    eaux = {"canal": [], "fosse": []}
    for r in lire(f"{dossier}/water.parquet", ["class"], boite):
        if r["class"] not in ("canal", "drain", "stream"):
            continue
        coupe = vers(r["geometry"]).intersection(cadre)
        for ligne in getattr(coupe, "geoms", [coupe]):
            if ligne.geom_type == "LineString" and ligne.length > 3:
                eaux["canal" if r["class"] == "canal" else "fosse"].append(ligne.simplify(.2))
    canal = shapely.union_all(eaux["canal"]) if eaux["canal"] else None
    fosses = shapely.union_all(eaux["fosse"]) if eaux["fosse"] else None
    for axe, rue in zip(axes, rues):
        # Les deux voies qui longent le canal restent chacune de leur côté.
        borde = canal is not None and np.mean([canal.distance(axe.interpolate(t, normalized=True)) for t in np.linspace(0, 1, 9)]) < 6
        if borde:
            proche = min(canal.distance(axe.interpolate(t, normalized=True)) for t in np.linspace(.1, .9, 9))
            rue["largeur"] = round(max(2.6, min(3.6, 2 * (proche - 1.9))), 1)
        rue["goudron"] = 1.0 if rue["classe"] != "residential" or borde else 0.0
    reseau = shapely.union_all([a.buffer(q["largeur"] / 2 + .5, cap_style="flat") for a, q in zip(axes, rues)]
                               + [g.buffer(2.6) for g in eaux["canal"]] + [g.buffer(1.0) for g in eaux["fosse"]])
    tout = shapely.union_all(axes)
    lots, hasard = [], np.random.default_rng(2612)
    for r in lire(f"{dossier}/building.parquet", [], boite):
        forme = vers(r["geometry"])
        if forme.area >= 9 and forme.centroid.within(cadre):
            lots += decouper(rectangle(forme), hasard)
    lots.sort(key=lambda q: -q[1] * q[2])
    poses, maisons = [], []
    for centre, a, b, axe in lots:
        # Façade : le côté dont le milieu est le plus proche d'une rue.
        choix = []
        for large, prof, u in ((a, b, axe), (b, a, np.array([-axe[1], axe[0]]))):
            for sens in (1, -1):
                normale = np.array([-u[1], u[0]]) * sens
                milieu = centre + normale * prof / 2
                pres = tout.distance(shapely.Point(milieu)) + (0 if large >= prof * .7 else 2)
                choix.append((pres, large, prof, normale))
        distance, large, prof, normale = min(choix, key=lambda q: q[0])
        for facteur in (1, .92, .84, .76, .68, .6):
            w, d = large * facteur, prof * facteur
            angle = math.atan2(normale[0], normale[1])  # rotation Y de Godot : +Z local vers la rue
            boite2 = affinity.translate(affinity.rotate(shapely.box(-w / 2, -d / 2, w / 2, d / 2),
                                                        -angle, origin=(0, 0), use_radians=True), *centre)
            if min(w, d) < 2.4:
                break
            if not boite2.intersects(reseau) and not any(boite2.distance(q) < .35 for q in poses):
                poses.append(boite2)
                maisons.append([round(float(q), 2) for q in (*centre, w, d, angle, distance)])
                break
    passerelles = []
    for ligne in eaux["canal"]:
        for s in np.arange(14, ligne.length - 5, 46):
            p, q = ligne.interpolate(s), ligne.interpolate(s + 1)
            if max(abs(p.x), abs(p.y)) < demi - 5:
                passerelles.append([round(p.x, 2), round(p.y, 2), round(math.atan2(-(q.y - p.y), q.x - p.x), 3)])
    trace = lambda g: [[round(x, 2), round(y, 2)] for x, y in g.coords]
    donnees = {"nom": "Bépanda", "origine": {"lat": lat, "lon": lon}, "demi_cote": demi, "marge": marge,
               "source": "Overture Maps 2026-12-16.0", "licence": "ODbL 1.0",
               "attribution": "© OpenStreetMap contributors, Overture Maps Foundation",
               "champs_batiment": ["x", "z", "largeur", "profondeur", "angle", "distance_rue"],
               "canal": [trace(g) for g in eaux["canal"]], "fosses": [trace(g) for g in eaux["fosse"]],
               "passerelles": passerelles, "rues": rues, "batiments": maisons,
               "sol": terrain(demi + marge, axes, rues, canal, fosses, poses)}
    with open(sortie, "w", encoding="utf-8") as f:
        json.dump(donnees, f, ensure_ascii=False, separators=(",", ":"))
    print(len(lots), "emprises,", len(maisons), "retenues,", len(rues), "tronçons")


if __name__ == "__main__":
    principal(*sys.argv[1:3], *map(float, sys.argv[3:]))
