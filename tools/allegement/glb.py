"""Lecture, écriture, inspection et transformations géométriques de fichiers GLB (glTF 2.0)."""

from __future__ import annotations

import json
import math
import struct
from pathlib import Path
from typing import Any

GLB_MAGIC = 0x46546C67  # b'glTF'
GLB_VERSION = 2
CHUNK_JSON = 0x4E4F534A  # b'JSON'
CHUNK_BIN = 0x004E4942   # b'BIN\0'

COMPONENT_FMT: dict[int, tuple[str, int]] = {
    5120: ("b", 1),
    5121: ("B", 1),
    5122: ("h", 2),
    5123: ("H", 2),
    5125: ("I", 4),
    5126: ("f", 4),
}

TYPE_COUNT: dict[str, int] = {
    "SCALAR": 1,
    "VEC2": 2,
    "VEC3": 3,
    "VEC4": 4,
    "MAT2": 4,
    "MAT3": 9,
    "MAT4": 16,
}

NORMALIZED_SCALE: dict[int, float] = {
    5120: 127.0,
    5121: 255.0,
    5122: 32767.0,
    5123: 65535.0,
}


def read_glb(path: str | Path) -> tuple[dict[str, Any], bytes]:
    """Lit un fichier GLB et retourne (json_gltf, tampon_binaire)."""
    raw = Path(path).read_bytes()
    if len(raw) < 20:
        raise ValueError(f"Fichier GLB trop court : {path}")
    magic, version, length = struct.unpack_from("<III", raw, 0)
    if magic != GLB_MAGIC:
        raise ValueError(f"Signature GLB invalide dans {path}")
    if version != GLB_VERSION:
        raise ValueError(f"Version glTF non prise en charge ({version}) dans {path}")
    if length > len(raw):
        raise ValueError(f"Taille GLB tronquée ({len(raw)} < {length}) dans {path}")

    offset = 12
    gltf: dict[str, Any] | None = None
    bin_data = b""
    while offset + 8 <= length:
        chunk_len, chunk_type = struct.unpack_from("<II", raw, offset)
        offset += 8
        chunk = raw[offset : offset + chunk_len]
        offset += chunk_len
        if chunk_type == CHUNK_JSON:
            gltf = json.loads(chunk.decode("utf-8"))
        elif chunk_type == CHUNK_BIN:
            bin_data = chunk
    if gltf is None:
        raise ValueError(f"Bloc JSON absent dans {path}")
    return gltf, bin_data


def write_glb(path: str | Path, gltf: dict[str, Any], bin_data: bytes) -> int:
    """Écrit un fichier GLB valide avec alignement 4 octets et retourne sa taille."""
    out = Path(path)
    out.parent.mkdir(parents=True, exist_ok=True)

    pad_bin = (-len(bin_data)) % 4
    bin_padded = bin_data + (b"\x00" * pad_bin)

    gltf_out = dict(gltf)
    if bin_padded:
        gltf_out["buffers"] = [{"byteLength": len(bin_padded)}]
    else:
        gltf_out.pop("buffers", None)

    json_bytes = json.dumps(gltf_out, separators=(",", ":"), ensure_ascii=False).encode("utf-8")
    pad_json = (-len(json_bytes)) % 4
    json_padded = json_bytes + (b" " * pad_json)

    total_len = 12 + 8 + len(json_padded) + (8 + len(bin_padded) if bin_padded else 0)
    parts = [
        struct.pack("<III", GLB_MAGIC, GLB_VERSION, total_len),
        struct.pack("<II", len(json_padded), CHUNK_JSON),
        json_padded,
    ]
    if bin_padded:
        parts.append(struct.pack("<II", len(bin_padded), CHUNK_BIN))
        parts.append(bin_padded)

    payload = b"".join(parts)
    out.write_bytes(payload)
    return len(payload)


def read_accessor(gltf: dict[str, Any], bin_data: bytes, acc_idx: int) -> list[Any]:
    """Décode un accesseur glTF en liste de scalaires ou de tuples."""
    acc = gltf["accessors"][acc_idx]
    comp_type = acc["componentType"]
    fmt_char, comp_size = COMPONENT_FMT[comp_type]
    n_comp = TYPE_COUNT[acc["type"]]
    count = acc["count"]
    normalized = bool(acc.get("normalized", False))
    norm_div = NORMALIZED_SCALE.get(comp_type, 1.0) if normalized else 1.0

    elem_size = comp_size * n_comp
    elem_fmt = "<" + (fmt_char * n_comp)

    if "bufferView" in acc:
        bv = gltf["bufferViews"][acc["bufferView"]]
        base = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
        stride = bv.get("byteStride") or elem_size
        if stride == elem_size:
            unpack_iter = struct.iter_unpack(elem_fmt, bin_data[base : base + count * elem_size])
            if n_comp == 1:
                values: list[Any] = [v[0] for v in unpack_iter]
            else:
                values = list(unpack_iter)
        else:
            unpack_from = struct.Struct(elem_fmt).unpack_from
            if n_comp == 1:
                values = [unpack_from(bin_data, base + i * stride)[0] for i in range(count)]
            else:
                values = [unpack_from(bin_data, base + i * stride) for i in range(count)]
    else:
        zero = 0.0 if comp_type == 5126 else 0
        if n_comp == 1:
            values = [zero] * count
        else:
            values = [(zero,) * n_comp] * count

    if normalized and norm_div != 1.0:
        inv = 1.0 / norm_div
        if comp_type in (5120, 5122):
            if n_comp == 1:
                values = [max(-1.0, v * inv) for v in values]
            else:
                values = [tuple(max(-1.0, c * inv) for c in v) for v in values]
        else:
            if n_comp == 1:
                values = [v * inv for v in values]
            else:
                values = [tuple(c * inv for c in v) for v in values]

    sparse = acc.get("sparse")
    if sparse:
        s_count = sparse["count"]
        idx_info = sparse["indices"]
        idx_bv = gltf["bufferViews"][idx_info["bufferView"]]
        idx_off = idx_bv.get("byteOffset", 0) + idx_info.get("byteOffset", 0)
        idx_char, idx_sz = COMPONENT_FMT[idx_info["componentType"]]
        indices = [
            v[0]
            for v in struct.iter_unpack(
                "<" + idx_char, bin_data[idx_off : idx_off + s_count * idx_sz]
            )
        ]
        val_info = sparse["values"]
        val_bv = gltf["bufferViews"][val_info["bufferView"]]
        val_off = val_bv.get("byteOffset", 0) + val_info.get("byteOffset", 0)
        s_vals = list(
            struct.iter_unpack(elem_fmt, bin_data[val_off : val_off + s_count * elem_size])
        )
        for target_i, val in zip(indices, s_vals):
            if normalized and norm_div != 1.0:
                inv = 1.0 / norm_div
                val = tuple(c * inv for c in val)
            values[target_i] = val[0] if n_comp == 1 else val

    return values


class BufferBuilder:
    """Construit progressivement bufferViews, accessors et le tampon binaire GLB."""

    def __init__(self) -> None:
        self.data = bytearray()
        self.buffer_views: list[dict[str, Any]] = []
        self.accessors: list[dict[str, Any]] = []

    def add_bytes(self, payload: bytes, target: int | None = None) -> int:
        pad = (-len(self.data)) % 4
        if pad:
            self.data.extend(b"\x00" * pad)
        offset = len(self.data)
        self.data.extend(payload)
        bv: dict[str, Any] = {
            "buffer": 0,
            "byteOffset": offset,
            "byteLength": len(payload),
        }
        if target is not None:
            bv["target"] = target
        self.buffer_views.append(bv)
        return len(self.buffer_views) - 1

    def add_accessor(
        self,
        values: list[Any],
        component_type: int,
        acc_type: str,
        target: int | None = None,
        compute_minmax: bool = False,
        normalized: bool = False,
    ) -> int:
        fmt_char, _ = COMPONENT_FMT[component_type]
        n_comp = TYPE_COUNT[acc_type]
        count = len(values)
        buf = bytearray(count * COMPONENT_FMT[component_type][1] * n_comp)
        if count > 0:
            packer = struct.Struct("<" + (fmt_char * n_comp))
            stride = packer.size
            if n_comp == 1:
                pack_into = packer.pack_into
                for i, v in enumerate(values):
                    pack_into(buf, i * stride, v)
            else:
                pack_into = packer.pack_into
                for i, v in enumerate(values):
                    pack_into(buf, i * stride, *v)

        bv_idx = self.add_bytes(bytes(buf), target=target)
        acc: dict[str, Any] = {
            "bufferView": bv_idx,
            "componentType": component_type,
            "count": count,
            "type": acc_type,
        }
        if normalized:
            acc["normalized"] = True
        if compute_minmax and count > 0:
            if n_comp == 1:
                acc["min"] = [min(values)]
                acc["max"] = [max(values)]
            else:
                mins = [min(v[k] for v in values) for k in range(n_comp)]
                maxs = [max(v[k] for v in values) for k in range(n_comp)]
                acc["min"] = mins
                acc["max"] = maxs
        self.accessors.append(acc)
        return len(self.accessors) - 1

    def copy_accessor(
        self, src_gltf: dict[str, Any], src_bin: bytes, src_acc_idx: int
    ) -> int:
        """Recopie un accesseur existant (animations, matrices d'ossature, etc.)."""
        acc = dict(src_gltf["accessors"][src_acc_idx])
        values = read_accessor(src_gltf, src_bin, src_acc_idx)
        comp_type = acc["componentType"]
        acc_type = acc["type"]
        normalized = bool(acc.get("normalized", False))
        # Si l'accesseur était normalisé, read_accessor a converti en flottants.
        if normalized:
            comp_type = 5126
            normalized = False
        has_mm = "min" in acc and "max" in acc
        return self.add_accessor(
            values,
            component_type=comp_type,
            acc_type=acc_type,
            compute_minmax=has_mm,
            normalized=normalized,
        )


# --- Matrices 4x4 (stockage ligne par ligne en interne : 4 listes de 4 floats) ---

Mat4 = tuple[
    tuple[float, float, float, float],
    tuple[float, float, float, float],
    tuple[float, float, float, float],
    tuple[float, float, float, float],
]

MAT4_IDENTITY: Mat4 = (
    (1.0, 0.0, 0.0, 0.0),
    (0.0, 1.0, 0.0, 0.0),
    (0.0, 0.0, 1.0, 0.0),
    (0.0, 0.0, 0.0, 1.0),
)


def mat4_mul(a: Mat4, b: Mat4) -> Mat4:
    return tuple(
        tuple(sum(a[r][k] * b[k][c] for k in range(4)) for c in range(4))
        for r in range(4)
    )  # type: ignore[return-value]


def node_local_matrix(node: dict[str, Any]) -> Mat4:
    if "matrix" in node:
        m = node["matrix"]
        # glTF stocke les matrices par colonnes
        return (
            (m[0], m[4], m[8], m[12]),
            (m[1], m[5], m[9], m[13]),
            (m[2], m[6], m[10], m[14]),
            (m[3], m[7], m[11], m[15]),
        )
    tx, ty, tz = node.get("translation", (0.0, 0.0, 0.0))
    qx, qy, qz, qw = node.get("rotation", (0.0, 0.0, 0.0, 1.0))
    sx, sy, sz = node.get("scale", (1.0, 1.0, 1.0))

    xx, yy, zz = qx * qx, qy * qy, qz * qz
    xy, xz, yz = qx * qy, qx * qz, qy * qz
    wx, wy, wz = qw * qx, qw * qy, qw * qz

    r00 = (1.0 - 2.0 * (yy + zz)) * sx
    r01 = (2.0 * (xy - wz)) * sy
    r02 = (2.0 * (xz + wy)) * sz

    r10 = (2.0 * (xy + wz)) * sx
    r11 = (1.0 - 2.0 * (xx + zz)) * sy
    r12 = (2.0 * (yz - wx)) * sz

    r20 = (2.0 * (xz - wy)) * sx
    r21 = (2.0 * (yz + wx)) * sy
    r22 = (1.0 - 2.0 * (xx + yy)) * sz

    return (
        (r00, r01, r02, float(tx)),
        (r10, r11, r12, float(ty)),
        (r20, r21, r22, float(tz)),
        (0.0, 0.0, 0.0, 1.0),
    )


def compute_world_matrices(gltf: dict[str, Any]) -> dict[int, Mat4]:
    """Calcule la matrice monde de chaque nœud dans la scène active."""
    nodes = gltf.get("nodes", [])
    scenes = gltf.get("scenes", [])
    scene_idx = gltf.get("scene", 0)
    if scenes and 0 <= scene_idx < len(scenes):
        roots = list(scenes[scene_idx].get("nodes", []))
    else:
        children_set = {c for n in nodes for c in n.get("children", [])}
        roots = [i for i in range(len(nodes)) if i not in children_set]

    world: dict[int, Mat4] = {}

    def walk(idx: int, parent_mat: Mat4) -> None:
        local = node_local_matrix(nodes[idx])
        cur = mat4_mul(parent_mat, local)
        world[idx] = cur
        for child in nodes[idx].get("children", []):
            walk(child, cur)

    for root in roots:
        walk(root, MAT4_IDENTITY)
    return world


def mat3_det(m: Mat4) -> float:
    a, b, c = m[0][0], m[0][1], m[0][2]
    d, e, f = m[1][0], m[1][1], m[1][2]
    g, h, i = m[2][0], m[2][1], m[2][2]
    return a * (e * i - f * h) - b * (d * i - f * g) + c * (d * h - e * g)


def normal_matrix(m: Mat4) -> tuple[tuple[float, float, float], ...]:
    """Retourne la transposée de l'inverse de la partie linéaire 3x3."""
    a, b, c = m[0][0], m[0][1], m[0][2]
    d, e, f = m[1][0], m[1][1], m[1][2]
    g, h, i = m[2][0], m[2][1], m[2][2]
    det = mat3_det(m)
    if abs(det) < 1e-12:
        return ((1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0))
    inv_det = 1.0 / det
    # Cofacteurs (la matrice des cofacteurs divisée par det est déjà (M^-1)^T)
    return (
        ((e * i - f * h) * inv_det, -(d * i - f * g) * inv_det, (d * h - e * g) * inv_det),
        (-(b * i - c * h) * inv_det, (a * i - c * g) * inv_det, -(a * h - b * g) * inv_det),
        ((b * f - c * e) * inv_det, -(a * f - c * d) * inv_det, (a * e - b * d) * inv_det),
    )


def is_identity_mat4(m: Mat4, eps: float = 1e-6) -> bool:
    for r in range(4):
        for c in range(4):
            target = 1.0 if r == c else 0.0
            if abs(m[r][c] - target) > eps:
                return False
    return True


def transform_point(m: Mat4, p: tuple[float, float, float]) -> tuple[float, float, float]:
    x, y, z = p
    return (
        m[0][0] * x + m[0][1] * y + m[0][2] * z + m[0][3],
        m[1][0] * x + m[1][1] * y + m[1][2] * z + m[1][3],
        m[2][0] * x + m[2][1] * y + m[2][2] * z + m[2][3],
    )


def transform_normal(
    nm: tuple[tuple[float, float, float], ...], n: tuple[float, float, float]
) -> tuple[float, float, float]:
    x, y, z = n
    nx = nm[0][0] * x + nm[0][1] * y + nm[0][2] * z
    ny = nm[1][0] * x + nm[1][1] * y + nm[1][2] * z
    nz = nm[2][0] * x + nm[2][1] * y + nm[2][2] * z
    ln = math.sqrt(nx * nx + ny * ny + nz * nz)
    if ln < 1e-12:
        return (0.0, 1.0, 0.0)
    inv = 1.0 / ln
    return (nx * inv, ny * inv, nz * inv)


def inspect_glb(path: str | Path) -> dict[str, Any]:
    """Retourne les métriques détaillées d'un fichier GLB."""
    p = Path(path)
    gltf, _ = read_glb(p)
    nodes = gltf.get("nodes", [])
    meshes = gltf.get("meshes", [])
    materials = gltf.get("materials", [])
    images = gltf.get("images", [])

    # Compter les instances réelles de maillages dans la scène active
    world = compute_world_matrices(gltf)
    mesh_node_ids = [nid for nid in world if "mesh" in nodes[nid]]
    if not mesh_node_ids and meshes:
        mesh_indices = list(range(len(meshes)))
    else:
        mesh_indices = [nodes[nid]["mesh"] for nid in mesh_node_ids]

    surfaces = 0
    triangles = 0
    vertices = 0
    morph_targets = 0
    alpha_counts: dict[str, int] = {"OPAQUE": 0, "MASK": 0, "BLEND": 0}
    used_materials: set[int] = set()

    for m_idx in mesh_indices:
        mesh = meshes[m_idx]
        for prim in mesh.get("primitives", []):
            surfaces += 1
            attrs = prim.get("attributes", {})
            if "POSITION" in attrs:
                vertices += gltf["accessors"][attrs["POSITION"]]["count"]
            if "indices" in prim:
                triangles += gltf["accessors"][prim["indices"]]["count"] // 3
            elif "POSITION" in attrs:
                triangles += gltf["accessors"][attrs["POSITION"]]["count"] // 3
            morph_targets += len(prim.get("targets", []))
            mat_idx = prim.get("material")
            if mat_idx is not None and 0 <= mat_idx < len(materials):
                used_materials.add(mat_idx)
                am = materials[mat_idx].get("alphaMode", "OPAQUE")
            else:
                am = "OPAQUE"
            alpha_counts[am] = alpha_counts.get(am, 0) + 1

    return {
        "fichier": str(p),
        "taille_octets": p.stat().st_size,
        "taille_ko": round(p.stat().st_size / 1024.0, 1),
        "noeuds": len(nodes),
        "maillages": len(meshes),
        "surfaces": surfaces,
        "materiaux": len(materials),
        "materiaux_utilises": len(used_materials),
        "images": len(images),
        "triangles": triangles,
        "sommets": vertices,
        "squelettes": len(gltf.get("skins", [])),
        "animations": len(gltf.get("animations", [])),
        "morph_targets": morph_targets,
        "surfaces_par_alpha": alpha_counts,
    }
