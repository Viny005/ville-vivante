"""Fusion prudente des primitives GLB et LOD par grille, hors du jeu."""
import argparse
import io
import json
import struct
from pathlib import Path

import numpy as np
from PIL import Image

TYPES = {5120: "i1", 5121: "u1", 5122: "<i2", 5123: "<u2", 5125: "<u4", 5126: "<f4"}


def bloc(tag, data, pad=b"\0"):
    data += pad * (-len(data) % 4)
    return struct.pack("<I", len(data)) + tag + data


class Modele:
    def __init__(self, path):
        raw = path.read_bytes()
        n = struct.unpack_from("<I", raw, 12)[0]
        self.d = json.loads(raw[20:20+n])
        self.data = raw[28+n:]
        if any(e.startswith(("EXT_mesh", "KHR_draco")) for e in self.d.get("extensionsUsed", [])):
            raise ValueError("Compression ou instanciation non prise en charge")
        if raw[:4] != b"glTF" or len(self.d["buffers"]) != 1 or "uri" in self.d["buffers"][0]:
            raise ValueError("GLB autonome attendu")

    def lire(self, i):
        a = self.d["accessors"][i]
        if "sparse" in a:
            sp = a["sparse"]
            def tableau(info, dtype, n):
                view = self.d["bufferViews"][info["bufferView"]]
                start = view.get("byteOffset", 0) + info.get("byteOffset", 0)
                return np.frombuffer(self.data, dtype, sp["count"]*n, start)
            if "bufferView" in a or a["type"] != "VEC3" or a["componentType"] != 5126:
                raise ValueError("Cible sparse non compatible")
            result = np.zeros((a["count"], 3), "<f4")
            ids = tableau(sp["indices"], TYPES[sp["indices"]["componentType"]], 1)
            result[ids] = tableau(sp["values"], "<f4", 3).reshape(-1,3)
            return result
        v = self.d["bufferViews"][a["bufferView"]]
        if a.get("normalized"):
            raise ValueError("Accesseur non pris en charge")
        t = np.dtype(TYPES[a["componentType"]])
        k = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        return np.ndarray((a["count"], k), t, self.data,
                          v.get("byteOffset", 0) + a.get("byteOffset", 0),
                          (v.get("byteStride", k*t.itemsize), t.itemsize))

    def vue(self, data):
        self.data += b"\0" * (-len(self.data) % 4)
        views = self.d["bufferViews"]
        views.append(dict(buffer=0, byteOffset=len(self.data), byteLength=len(data)))
        self.data += data
        return len(views)-1

    def ajouter(self, x, position=False):
        if x.ndim == 1 and x.max() < 65535:
            x = x.astype("<u2")
        a = dict(count=len(x),
                 type="SCALAR" if x.ndim == 1 else f"VEC{x.shape[1]}",
                 componentType=next(i for i, t in TYPES.items() if x.dtype == np.dtype(t)))
        a["bufferView"] = self.vue(x.tobytes())
        if position:
            a.update(min=x.min(0).tolist(), max=x.max(0).tolist())
        self.d["accessors"].append(a)
        return len(self.d["accessors"])-1

    def atlas(self, morceaux):
        # Seule la couleur varie. Garder les autres canaux et les UV intacts.
        groupes = {}
        for mat, attr, _ in morceaux:
            m = self.d["materials"][mat]
            p = m["pbrMetallicRoughness"]
            uv = attr.get("TEXCOORD_0")
            if (set(p.get("baseColorTexture", {})) != {"index"} or uv is None
                    or uv.min() < -0.00001 or uv.max() > 1.00001):
                continue
            cle = json.loads(json.dumps(m))
            cle.pop("name", None)
            tex = self.d["textures"][cle["pbrMetallicRoughness"].pop("baseColorTexture")["index"]]
            if "Texture" in json.dumps(cle):
                continue
            groupes.setdefault((json.dumps(cle, sort_keys=True), tex.get("sampler")), {})[mat] = tex["source"]
        for (_, sampler), sources in groupes.items():
            if len(sources) < 2:
                continue
            images = {}
            for mat, src in sources.items():
                v = self.d["bufferViews"][self.d["images"][src]["bufferView"]]
                start = v.get("byteOffset", 0)
                images[mat] = Image.open(io.BytesIO(self.data[start:start+v["byteLength"]])).convert("RGBA")
            w = max(im.width for im in images.values()) + 8
            h = max(im.height for im in images.values()) + 8
            plan = Image.new("RGBA", (w*len(images), h))
            premier = next(iter(images))
            nouveau = json.loads(json.dumps(self.d["materials"][premier]))
            nouveau["pbrMetallicRoughness"]["baseColorTexture"]["index"] = len(self.d["textures"])
            for i, (mat, im) in enumerate(images.items()):
                plan.paste(Image.fromarray(np.pad(np.asarray(im), ((4,4),(4,4),(0,0)), mode="edge")), (i*w, 0))
                for part in morceaux:
                    if part[0] == mat:
                        part[0] = len(self.d["materials"])
                        uv = part[1]["TEXCOORD_0"]
                        part[1]["TEXCOORD_0"] = ((uv*im.size + (i*w+4, 4))/plan.size).astype("<f4")
            buf = io.BytesIO()
            plan.save(buf, "PNG")
            tex = dict(source=len(self.d["images"]))
            if sampler is not None:
                tex["sampler"] = sampler
            self.d["textures"].append(tex)
            self.d["images"].append(dict(bufferView=self.vue(buf.getvalue()), mimeType="image/png"))
            self.d["materials"].append(nouveau)

    def traiter(self, pas):
        d = self.d
        parents = {j:i for i,n in enumerate(d["nodes"]) for j in n.get("children", [])}
        mobiles = {c["target"].get("node") for a in d.get("animations", []) for c in a["channels"]}
        groupes = {}
        for i, n in enumerate(d["nodes"]):
            if "mesh" not in n:
                continue
            isole = i in mobiles or i not in parents or set(n)-{"mesh","name","skin"}
            cle = ("seul", i) if isole else (parents[i], n.get("skin"))
            mesh = d["meshes"][n.pop("mesh")]
            meta = {k:v for k,v in mesh.items() if k not in ("name","primitives")}
            cle = cle, json.dumps(meta, sort_keys=True)
            cible, morceaux, _ = groupes.setdefault(cle, (n, [], meta))
            for p in mesh["primitives"]:
                if p.get("mode", 4) != 4 or "extensions" in p:
                    raise ValueError("Triangles indexés requis")
                attr = {k:self.lire(v) for k,v in p["attributes"].items()}
                for j, target in enumerate(p.get("targets", [])):
                    for key, index in target.items():
                        attr[f"@{j}:{key}"] = self.lire(index)
                morceaux.append([p["material"], attr, self.lire(p["indices"]).reshape(-1,3)])
        d["meshes"] = []
        for cible, morceaux, meta in groupes.values():
            self.atlas(morceaux)
            lots = {}
            for mat, attr, faces in morceaux:
                cle = mat, tuple(sorted((k,v.dtype.str,v.shape[1]) for k,v in attr.items()))
                lots.setdefault(cle, []).append((attr, faces))
            prims = []
            for (mat, _), lot in lots.items():
                indices = []
                offset = 0
                for attr, faces in lot:
                    indices.append(faces.astype("<u4")+offset)
                    offset += len(attr["POSITION"])
                x = {k:np.concatenate([a[k] for a,f in lot]) for k in lot[0][0]}
                f = np.concatenate(indices)
                if pas:
                    x, f = simplifier(x, f, pas)
                targets = []
                for key in list(x):
                    if key.startswith("@"):
                        j, name = key[1:].split(":")
                        while len(targets) <= int(j):
                            targets.append({})
                        targets[int(j)][name] = self.ajouter(x.pop(key))
                prims.append(dict(material=mat, indices=self.ajouter(f.flatten()),
                                  attributes={k:self.ajouter(v,k=="POSITION") for k,v in x.items()}))
                if targets:
                    prims[-1]["targets"] = targets
            cible["mesh"] = len(d["meshes"])
            d["meshes"].append(dict(primitives=prims, **meta))

    def compacter(self):
        # Reindexer les donnees encore utilisees par les maillages et animations.
        d = self.d
        anciens = d["accessors"]
        d["accessors"] = []
        remap = {}

        def conserver(obj, key):
            i = obj[key]
            if i not in remap:
                remap[i] = len(d["accessors"])
                d["accessors"].append(anciens[i])
            obj[key] = remap[i]

        for mesh in d["meshes"]:
            for p in mesh["primitives"]:
                conserver(p, "indices")
                for attr in [p["attributes"], *p.get("targets", [])]:
                    for key in attr:
                        conserver(attr, key)
        for skin in d.get("skins", []):
            if "inverseBindMatrices" in skin:
                conserver(skin, "inverseBindMatrices")
        for anim in d.get("animations", []):
            for sampler in anim["samplers"]:
                for key in ("input", "output"):
                    conserver(sampler, key)

        vues = d["bufferViews"]
        data = self.data
        d["bufferViews"] = []
        self.data = b""
        mapping = {}
        for obj in d["accessors"] + d.get("images", []):
            if "sparse" in obj or "bufferView" not in obj:
                raise ValueError("Donnees externes ou sparse residuelles")
            i = obj["bufferView"]
            if i not in mapping:
                v = vues[i]
                start = v.get("byteOffset", 0)
                mapping[i] = self.vue(data[start:start+v["byteLength"]])
                if "byteStride" in v:
                    d["bufferViews"][-1]["byteStride"] = v["byteStride"]
            obj["bufferView"] = mapping[i]

    def sauver(self, path):
        self.compacter()
        self.d["buffers"][0]["byteLength"] = len(self.data)
        body = bloc(b"JSON", json.dumps(self.d, separators=(",",":")).encode(), b" ") + bloc(b"BIN\0", self.data)
        with path.open("xb") as out:
            out.write(struct.pack("<4sII", b"glTF", 2, len(body)+12)+body)

    def bilan(self):
        ps = [p for m in self.d["meshes"] for p in m["primitives"]]
        return len(ps), sum(self.d["accessors"][p["indices"]]["count"]//3 for p in ps)


def simplifier(x, f, pas):
    cellules = np.rint(x["POSITION"]/pas)
    _, premiers, groupes = np.unique(cellules, axis=0, return_index=True, return_inverse=True)
    t = groupes.reshape(-1)[f]
    t = t[(t[:,0]!=t[:,1]) & (t[:,1]!=t[:,2]) & (t[:,2]!=t[:,0])]
    if not len(t):
        return x, f
    _, garder = np.unique(np.sort(t,axis=1), axis=0, return_index=True)
    ids, inv = np.unique(t[garder], return_inverse=True)
    return {k:v[premiers[ids]] for k,v in x.items()}, inv.reshape(-1,3).astype("<u4")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("sortie", type=Path)
    parser.add_argument("--pas", type=float, default=0.012)
    args = parser.parse_args()
    if not np.isfinite(args.pas) or args.pas <= 0:
        parser.error("pas positif requis")
    args.sortie.mkdir(parents=True, exist_ok=True)
    print("original", Modele(args.source).bilan())
    for nom, pas in [("proche", 0), ("loin", args.pas)]:
        modele = Modele(args.source)
        modele.traiter(pas)
        dest = args.sortie / f"{args.source.stem}_{nom}.glb"
        modele.sauver(dest)
        print(nom, Modele(dest).bilan())
