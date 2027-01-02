"""Outil Python d'allègement de modèles GLB hors du jeu (Ville Vivante, T-158).

Réunit les matières d'un modèle GLB dans des atlas (version proche) et produit
une version éloignée simplifiée (surfaces réduites, maillage décimé par
regroupement spatial respectant les frontières de matières).

Usage :
    python -m tools.allegement.allegement modele.glb --sortie-dossier out/
"""

from __future__ import annotations

import argparse
import json
import math
import sys
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

from .atlas import BuiltAtlas, build_atlas, extract_material_tile
from .glb import (
    BufferBuilder,
    MAT4_IDENTITY,
    Mat4,
    compute_world_matrices,
    inspect_glb,
    is_identity_mat4,
    mat3_det,
    normal_matrix,
    read_accessor,
    read_glb,
    transform_normal,
    transform_point,
    write_glb,
)

# Sous-maillages intérieurs ou microscopiques ignorés par défaut en version éloignée.
DEFAULT_PRUNE_TOKENS: tuple[str, ...] = (
    "teeth",
    "tongue",
    "eyelash",
    "moquette",
    "boite_mouchoirs",
    "pendentif",
    "cadran_radio",
    "cadran_compteurs",
    "disque_",
    "tole_interieure",
    "aerateurs",
    "pedales",
    "carburateur",
)


@dataclass
class ExtractedPrimitive:
    """Primitive extraite et normalisée en mémoire avant fusion/décimation."""

    mesh_name: str
    mat_key: int
    alpha_mode: str
    alpha_cutoff: float
    double_sided: bool
    positions: list[tuple[float, float, float]]
    normals: list[tuple[float, float, float]]
    uvs: list[tuple[float, float]]
    indices: list[int]
    joints: list[tuple[int, int, int, int]] | None = None
    weights: list[tuple[float, float, float, float]] | None = None
    morph_deltas: dict[str, list[tuple[float, float, float]]] = field(default_factory=dict)


def _transform_delta(m: Mat4, d: tuple[float, float, float]) -> tuple[float, float, float]:
    x, y, z = d
    return (
        m[0][0] * x + m[0][1] * y + m[0][2] * z,
        m[1][0] * x + m[1][1] * y + m[1][2] * z,
        m[2][0] * x + m[2][1] * y + m[2][2] * z,
    )


def _compute_vertex_normals(
    positions: list[tuple[float, float, float]], indices: list[int]
) -> list[tuple[float, float, float]]:
    n_v = len(positions)
    acc_x = [0.0] * n_v
    acc_y = [0.0] * n_v
    acc_z = [0.0] * n_v
    for k in range(0, len(indices) - 2, 3):
        i0, i1, i2 = indices[k], indices[k + 1], indices[k + 2]
        p0, p1, p2 = positions[i0], positions[i1], positions[i2]
        ux, uy, uz = p1[0] - p0[0], p1[1] - p0[1], p1[2] - p0[2]
        vx, vy, vz = p2[0] - p0[0], p2[1] - p0[1], p2[2] - p0[2]
        nx = uy * vz - uz * vy
        ny = uz * vx - ux * vz
        nz = ux * vy - uy * vx
        acc_x[i0] += nx
        acc_y[i0] += ny
        acc_z[i0] += nz
        acc_x[i1] += nx
        acc_y[i1] += ny
        acc_z[i1] += nz
        acc_x[i2] += nx
        acc_y[i2] += ny
        acc_z[i2] += nz
    out: list[tuple[float, float, float]] = []
    for i in range(n_v):
        nx, ny, nz = acc_x[i], acc_y[i], acc_z[i]
        ln = math.sqrt(nx * nx + ny * ny + nz * nz)
        if ln > 1e-12:
            inv = 1.0 / ln
            out.append((nx * inv, ny * inv, nz * inv))
        else:
            out.append((0.0, 1.0, 0.0))
    return out


def _collect_mesh_instances(
    gltf: dict[str, Any],
    bin_data: bytes,
    keep_morphs: bool,
    prune_loin: bool,
    prune_tokens: tuple[str, ...],
) -> tuple[list[ExtractedPrimitive], bool, int | None]:
    """Extrait toutes les primitives de la scène active avec leurs transformations."""
    nodes = gltf.get("nodes", [])
    meshes = gltf.get("meshes", [])
    materials = gltf.get("materials", [])
    world = compute_world_matrices(gltf)

    # Identifier les nœuds porteurs de maillages
    mesh_entries: list[tuple[int | None, int, str, int | None]] = []
    for nid, mat in world.items():
        node = nodes[nid]
        if "mesh" in node:
            m_idx = node["mesh"]
            m_name = str(meshes[m_idx].get("name") or node.get("name") or f"mesh_{m_idx}")
            mesh_entries.append((nid, m_idx, m_name, node.get("skin")))
    if not mesh_entries:
        for m_idx, mesh in enumerate(meshes):
            mesh_entries.append((None, m_idx, str(mesh.get("name") or f"mesh_{m_idx}"), None))

    # Détecter les paires <nom> / <nom>_loin
    lower_names = {name.lower() for _, _, name, _ in mesh_entries}
    loin_bases = {
        name[:-5] for name in lower_names if name.endswith("_loin") and name[:-5] in lower_names
    }

    has_skin = any(skin_id is not None for _, _, _, skin_id in mesh_entries)
    skin_index = next((skin_id for _, _, _, skin_id in mesh_entries if skin_id is not None), None)

    extracted: list[ExtractedPrimitive] = []
    for nid, m_idx, m_name, skin_id in mesh_entries:
        low = m_name.lower()
        if prune_loin:
            if low in loin_bases:
                continue
            if any(tok in low for tok in prune_tokens):
                continue

        mesh = meshes[m_idx]
        target_names = list(mesh.get("extras", {}).get("targetNames", []))

        # Pour un maillage lié à un squelette, glTF applique le skinning sans la matrice du nœud mesh.
        if skin_id is not None or nid is None:
            wmat = MAT4_IDENTITY
        else:
            wmat = world.get(nid, MAT4_IDENTITY)
        identity = is_identity_mat4(wmat)
        nmat = normal_matrix(wmat) if not identity else ((1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0))
        flip_winding = (not identity) and (mat3_det(wmat) < 0.0)

        for prim in mesh.get("primitives", []):
            mode = prim.get("mode", 4)
            if mode != 4:
                # Seuls les triangles (TRIANGLES = 4) sont fusionnés.
                continue
            attrs = prim.get("attributes", {})
            if "POSITION" not in attrs:
                continue

            positions = read_accessor(gltf, bin_data, attrs["POSITION"])
            n_verts = len(positions)
            if n_verts == 0:
                continue

            if not identity:
                positions = [transform_point(wmat, p) for p in positions]

            if "indices" in prim:
                indices = [int(i) for i in read_accessor(gltf, bin_data, prim["indices"])]
            else:
                indices = list(range(n_verts))
            # Tronquer si le nombre d'indices n'est pas multiple de 3
            tri_len = (len(indices) // 3) * 3
            indices = indices[:tri_len]
            if not indices:
                continue

            if flip_winding:
                for k in range(0, len(indices), 3):
                    indices[k + 1], indices[k + 2] = indices[k + 2], indices[k + 1]

            if "NORMAL" in attrs:
                normals = read_accessor(gltf, bin_data, attrs["NORMAL"])
                if not identity:
                    normals = [transform_normal(nmat, n) for n in normals]
            else:
                normals = _compute_vertex_normals(positions, indices)

            if "TEXCOORD_0" in attrs:
                uvs = [(float(u), float(v)) for u, v in read_accessor(gltf, bin_data, attrs["TEXCOORD_0"])]
            else:
                uvs = [(0.5, 0.5)] * n_verts

            joints: list[tuple[int, int, int, int]] | None = None
            weights: list[tuple[float, float, float, float]] | None = None
            if has_skin:
                if "JOINTS_0" in attrs and "WEIGHTS_0" in attrs:
                    joints = [
                        (int(j[0]), int(j[1]), int(j[2]), int(j[3]))
                        for j in read_accessor(gltf, bin_data, attrs["JOINTS_0"])
                    ]
                    raw_w = read_accessor(gltf, bin_data, attrs["WEIGHTS_0"])
                    weights = []
                    for w in raw_w:
                        w0, w1, w2, w3 = float(w[0]), float(w[1]), float(w[2]), float(w[3])
                        s = w0 + w1 + w2 + w3
                        if s > 1e-6:
                            inv = 1.0 / s
                            weights.append((w0 * inv, w1 * inv, w2 * inv, w3 * inv))
                        else:
                            weights.append((1.0, 0.0, 0.0, 0.0))
                else:
                    joints = [(0, 0, 0, 0)] * n_verts
                    weights = [(1.0, 0.0, 0.0, 0.0)] * n_verts

            morph_deltas: dict[str, list[tuple[float, float, float]]] = {}
            if keep_morphs and prim.get("targets"):
                for t_i, tgt in enumerate(prim["targets"]):
                    if "POSITION" not in tgt:
                        continue
                    t_name = target_names[t_i] if t_i < len(target_names) else f"cible_{t_i}"
                    deltas = read_accessor(gltf, bin_data, tgt["POSITION"])
                    if not identity:
                        deltas = [_transform_delta(wmat, d) for d in deltas]
                    morph_deltas[t_name] = deltas

            mat_idx = prim.get("material")
            if mat_idx is not None and 0 <= mat_idx < len(materials):
                mat_def = materials[mat_idx]
                mat_key = mat_idx
                alpha_mode = str(mat_def.get("alphaMode", "OPAQUE"))
                alpha_cutoff = float(mat_def.get("alphaCutoff", 0.5))
                double_sided = bool(mat_def.get("doubleSided", False))
            else:
                mat_key = -1
                alpha_mode = "OPAQUE"
                alpha_cutoff = 0.5
                double_sided = False

            extracted.append(
                ExtractedPrimitive(
                    mesh_name=m_name,
                    mat_key=mat_key,
                    alpha_mode=alpha_mode,
                    alpha_cutoff=alpha_cutoff,
                    double_sided=double_sided,
                    positions=positions,
                    normals=normals,
                    uvs=uvs,
                    indices=indices,
                    joints=joints,
                    weights=weights,
                    morph_deltas=morph_deltas,
                )
            )

    return extracted, has_skin, skin_index


@dataclass
class MergedGroup:
    """Géométrie fusionnée pour un groupe d'alphaMode, prête à décimer ou exporter."""

    alpha_mode: str
    alpha_cutoff: float
    double_sided: bool
    positions: list[tuple[float, float, float]]
    normals: list[tuple[float, float, float]]
    uvs: list[tuple[float, float]]
    mat_keys: list[int]
    indices: list[int]
    joints: list[tuple[int, int, int, int]] | None
    weights: list[tuple[float, float, float, float]] | None
    morph_deltas: dict[str, list[tuple[float, float, float]]]
    atlas: BuiltAtlas


def _merge_group(
    alpha_mode: str,
    prims: list[ExtractedPrimitive],
    gltf: dict[str, Any],
    bin_data: bytes,
    has_skin: bool,
    all_morph_names: list[str],
    atlas_size: int,
    include_normal: bool,
    opaque_blend_darken: bool,
    jpeg_quality: int,
) -> MergedGroup:
    """Construit l'atlas du groupe et concatène ses primitives avec UVs remappés."""
    unique_keys = sorted({p.mat_key for p in prims})
    tiles = [
        extract_material_tile(
            gltf,
            bin_data,
            None if k == -1 else k,
            include_normal=include_normal,
            opaque_blend_darken=opaque_blend_darken,
        )
        for k in unique_keys
    ]
    need_alpha = alpha_mode in ("MASK", "BLEND")
    atlas = build_atlas(
        tiles,
        max_size=atlas_size,
        pad=4,
        need_alpha=need_alpha,
        include_normal=include_normal,
        jpeg_quality=jpeg_quality,
    )

    positions: list[tuple[float, float, float]] = []
    normals: list[tuple[float, float, float]] = []
    uvs: list[tuple[float, float]] = []
    mat_keys: list[int] = []
    indices: list[int] = []
    joints: list[tuple[int, int, int, int]] | None = [] if has_skin else None
    weights: list[tuple[float, float, float, float]] | None = [] if has_skin else None
    morph_deltas: dict[str, list[tuple[float, float, float]]] = {
        name: [] for name in all_morph_names
    }

    alpha_cutoff = min((p.alpha_cutoff for p in prims), default=0.5)
    double_sided = any(p.double_sided for p in prims)

    for prim in prims:
        base_v = len(positions)
        tile = atlas.tiles[prim.mat_key]
        positions.extend(prim.positions)
        normals.extend(prim.normals)
        uvs.extend(tile.remap_uv(u, v) for u, v in prim.uvs)
        mat_keys.extend([prim.mat_key] * len(prim.positions))
        indices.extend(base_v + idx for idx in prim.indices)
        if has_skin and joints is not None and weights is not None:
            assert prim.joints is not None and prim.weights is not None
            joints.extend(prim.joints)
            weights.extend(prim.weights)
        if all_morph_names:
            zero_list = [(0.0, 0.0, 0.0)] * len(prim.positions)
            for m_name in all_morph_names:
                morph_deltas[m_name].extend(prim.morph_deltas.get(m_name, zero_list))

    return MergedGroup(
        alpha_mode=alpha_mode,
        alpha_cutoff=alpha_cutoff,
        double_sided=double_sided,
        positions=positions,
        normals=normals,
        uvs=uvs,
        mat_keys=mat_keys,
        indices=indices,
        joints=joints,
        weights=weights,
        morph_deltas=morph_deltas,
        atlas=atlas,
    )


def _count_clustered_triangles(
    positions: list[tuple[float, float, float]],
    uvs: list[tuple[float, float]],
    mat_keys: list[int],
    indices: list[int],
    cell: float,
    uv_bins: float = 12.0,
) -> int:
    """Compte rapidement les triangles survivants pour une taille de cellule donnée."""
    inv = 1.0 / cell
    floor = math.floor
    cluster_map: dict[tuple[int, int, int, int, int, int], int] = {}
    v_to_c: list[int] = [0] * len(positions)
    next_id = 0
    for i, (p, uv, mk) in enumerate(zip(positions, uvs, mat_keys)):
        key = (
            floor(p[0] * inv),
            floor(p[1] * inv),
            floor(p[2] * inv),
            mk,
            floor(uv[0] * uv_bins),
            floor(uv[1] * uv_bins),
        )
        cid = cluster_map.get(key)
        if cid is None:
            cid = next_id
            cluster_map[key] = cid
            next_id += 1
        v_to_c[i] = cid

    seen: set[tuple[int, int, int]] = set()
    for k in range(0, len(indices) - 2, 3):
        a = v_to_c[indices[k]]
        b = v_to_c[indices[k + 1]]
        c = v_to_c[indices[k + 2]]
        if a == b or b == c or a == c:
            continue
        tri_key = (a, b, c) if a < b < c else tuple(sorted((a, b, c)))  # type: ignore[assignment]
        seen.add(tri_key)  # type: ignore[arg-type]
    return len(seen)


def _apply_vertex_clustering(group: MergedGroup, cell: float, uv_bins: float = 12.0) -> MergedGroup:
    """Décime un MergedGroup par regroupement spatial respectant matières et coutures UV."""
    inv = 1.0 / cell
    floor = math.floor
    clusters: dict[tuple[int, int, int, int, int, int], list[int]] = {}
    v_to_c: list[int] = [0] * len(group.positions)
    cluster_lists: list[list[int]] = []

    for i, (p, uv, mk) in enumerate(zip(group.positions, group.uvs, group.mat_keys)):
        key = (
            floor(p[0] * inv),
            floor(p[1] * inv),
            floor(p[2] * inv),
            mk,
            floor(uv[0] * uv_bins),
            floor(uv[1] * uv_bins),
        )
        lst = clusters.get(key)
        if lst is None:
            cid = len(cluster_lists)
            lst = [i]
            clusters[key] = lst
            cluster_lists.append(lst)
            v_to_c[i] = cid
        else:
            lst.append(i)
            # Récupérer l'id via le premier sommet du cluster
            v_to_c[i] = v_to_c[lst[0]]

    # Filtrer les triangles survivants et éliminer doublons / dégénérés
    seen: set[tuple[int, int, int]] = set()
    raw_tris: list[tuple[int, int, int]] = []
    for k in range(0, len(group.indices) - 2, 3):
        a = v_to_c[group.indices[k]]
        b = v_to_c[group.indices[k + 1]]
        c = v_to_c[group.indices[k + 2]]
        if a == b or b == c or a == c:
            continue
        tri_key = tuple(sorted((a, b, c)))
        if tri_key in seen:
            continue
        seen.add(tri_key)  # type: ignore[arg-type]
        raw_tris.append((a, b, c))

    if not raw_tris:
        # Ne jamais vider complètement une surface existante : garder la géométrie d'origine.
        return group

    # Ne conserver que les clusters effectivement référencés
    used_old_c = sorted({c for tri in raw_tris for c in tri})
    remap_c = {old_c: new_i for new_i, old_c in enumerate(used_old_c)}

    new_pos: list[tuple[float, float, float]] = []
    new_norm: list[tuple[float, float, float]] = []
    new_uv: list[tuple[float, float]] = []
    new_mk: list[int] = []
    has_skin = group.joints is not None and group.weights is not None
    new_joints: list[tuple[int, int, int, int]] | None = [] if has_skin else None
    new_weights: list[tuple[float, float, float, float]] | None = [] if has_skin else None

    src_pos = group.positions
    src_norm = group.normals
    src_uv = group.uvs
    src_mk = group.mat_keys
    src_j = group.joints
    src_w = group.weights

    for old_c in used_old_c:
        members = cluster_lists[old_c]
        if len(members) == 1:
            vi = members[0]
            new_pos.append(src_pos[vi])
            new_norm.append(src_norm[vi])
            new_uv.append(src_uv[vi])
            new_mk.append(src_mk[vi])
            if has_skin and new_joints is not None and new_weights is not None and src_j and src_w:
                new_joints.append(src_j[vi])
                new_weights.append(src_w[vi])
            continue

        inv_m = 1.0 / len(members)
        cx = sum(src_pos[vi][0] for vi in members) * inv_m
        cy = sum(src_pos[vi][1] for vi in members) * inv_m
        cz = sum(src_pos[vi][2] for vi in members) * inv_m

        # Choisir le sommet le plus proche du barycentre pour UV et poids d'ossature
        best_vi = members[0]
        best_d2 = float("inf")
        nx_s = ny_s = nz_s = 0.0
        for vi in members:
            px, py, pz = src_pos[vi]
            dx, dy, dz = px - cx, py - cy, pz - cz
            d2 = dx * dx + dy * dy + dz * dz
            if d2 < best_d2:
                best_d2 = d2
                best_vi = vi
            n = src_norm[vi]
            nx_s += n[0]
            ny_s += n[1]
            nz_s += n[2]

        nl = math.sqrt(nx_s * nx_s + ny_s * ny_s + nz_s * nz_s)
        if nl > 1e-8:
            inv_n = 1.0 / nl
            norm = (nx_s * inv_n, ny_s * inv_n, nz_s * inv_n)
        else:
            norm = src_norm[best_vi]

        new_pos.append((cx, cy, cz))
        new_norm.append(norm)
        new_uv.append(src_uv[best_vi])
        new_mk.append(src_mk[best_vi])
        if has_skin and new_joints is not None and new_weights is not None and src_j and src_w:
            new_joints.append(src_j[best_vi])
            new_weights.append(src_w[best_vi])

    new_indices: list[int] = []
    for a, b, c in raw_tris:
        new_indices.append(remap_c[a])
        new_indices.append(remap_c[b])
        new_indices.append(remap_c[c])

    return MergedGroup(
        alpha_mode=group.alpha_mode,
        alpha_cutoff=group.alpha_cutoff,
        double_sided=group.double_sided,
        positions=new_pos,
        normals=new_norm,
        uvs=new_uv,
        mat_keys=new_mk,
        indices=new_indices,
        joints=new_joints,
        weights=new_weights,
        morph_deltas={},
        atlas=group.atlas,
    )


def _decimate_groups(
    groups: list[MergedGroup], target_ratio: float, min_triangles: int = 300
) -> list[MergedGroup]:
    """Calibre la taille de cellule par recherche dichotomique pour atteindre target_ratio."""
    all_positions = [p for g in groups for p in g.positions]
    if not all_positions:
        return groups

    min_x = min(p[0] for p in all_positions)
    max_x = max(p[0] for p in all_positions)
    min_y = min(p[1] for p in all_positions)
    max_y = max(p[1] for p in all_positions)
    min_z = min(p[2] for p in all_positions)
    max_z = max(p[2] for p in all_positions)
    diag = math.sqrt((max_x - min_x) ** 2 + (max_y - min_y) ** 2 + (max_z - min_z) ** 2)
    if diag < 1e-6:
        return groups

    total_tris = sum(len(g.indices) // 3 for g in groups)
    target_tris = max(min_triangles, int(round(total_tris * target_ratio)))
    if total_tris <= target_tris:
        return groups

    # Recherche dichotomique de la cellule sur les groupes qui dépassent un petit plancher
    lo = diag * 0.0005
    hi = diag * 0.12
    best_cell = lo
    best_err = abs(total_tris - target_tris)

    for _ in range(11):
        mid = 0.5 * (lo + hi)
        surviving = 0
        for g in groups:
            g_tris = len(g.indices) // 3
            keep_intact = g_tris <= 64 or (g.alpha_mode == "MASK" and g_tris <= 256)
            if keep_intact:
                surviving += g_tris
            else:
                surviving += _count_clustered_triangles(g.positions, g.uvs, g.mat_keys, g.indices, mid)
        err = abs(surviving - target_tris)
        if err < best_err and surviving > 0:
            best_err = err
            best_cell = mid
        if surviving > target_tris:
            lo = mid
        else:
            hi = mid

    out: list[MergedGroup] = []
    for g in groups:
        g_tris = len(g.indices) // 3
        keep_intact = g_tris <= 64 or (g.alpha_mode == "MASK" and g_tris <= 256)
        if keep_intact:
            # Conserver intactes les très petites surfaces (plaques, enseignes, numéros)
            out.append(g)
        else:
            out.append(_apply_vertex_clustering(g, best_cell))
    return out


def _build_output_glb(
    src_gltf: dict[str, Any],
    src_bin: bytes,
    groups: list[MergedGroup],
    has_skin: bool,
    skin_index: int | None,
    all_morph_names: list[str],
    model_name: str,
) -> tuple[dict[str, Any], bytes]:
    """Assemble le dictionnaire glTF 2.0 et le tampon binaire final."""
    bb = BufferBuilder()
    images: list[dict[str, Any]] = []
    textures: list[dict[str, Any]] = []
    materials: list[dict[str, Any]] = []
    samplers: list[dict[str, Any]] = [
        {"magFilter": 9729, "minFilter": 9987, "wrapS": 33071, "wrapT": 33071}
    ]

    def add_image_tex(img_bytes: bytes, mime: str, name: str) -> int:
        bv_idx = bb.add_bytes(img_bytes)
        images.append({"bufferView": bv_idx, "mimeType": mime, "name": name})
        textures.append({"sampler": 0, "source": len(images) - 1})
        return len(textures) - 1

    primitives_json: list[dict[str, Any]] = []
    for g in groups:
        base_tex = add_image_tex(g.atlas.base_bytes, g.atlas.base_mime, f"{model_name}_{g.alpha_mode.lower()}_base")
        orm_tex = add_image_tex(g.atlas.orm_bytes, g.atlas.orm_mime, f"{model_name}_{g.alpha_mode.lower()}_orm")

        mat_obj: dict[str, Any] = {
            "name": f"{model_name}_{g.alpha_mode.lower()}",
            "pbrMetallicRoughness": {
                "baseColorFactor": [1.0, 1.0, 1.0, 1.0],
                "baseColorTexture": {"index": base_tex},
                "metallicFactor": 1.0,
                "roughnessFactor": 1.0,
                "metallicRoughnessTexture": {"index": orm_tex},
            },
            "occlusionTexture": {"index": orm_tex},
            "doubleSided": g.double_sided,
        }
        if g.alpha_mode == "MASK":
            mat_obj["alphaMode"] = "MASK"
            mat_obj["alphaCutoff"] = g.alpha_cutoff
        elif g.alpha_mode == "BLEND":
            mat_obj["alphaMode"] = "BLEND"

        if g.atlas.normal_bytes is not None and g.atlas.normal_mime is not None:
            norm_tex = add_image_tex(
                g.atlas.normal_bytes, g.atlas.normal_mime, f"{model_name}_{g.alpha_mode.lower()}_normal"
            )
            mat_obj["normalTexture"] = {"index": norm_tex}

        if g.atlas.emissive_bytes is not None and g.atlas.emissive_mime is not None:
            em_tex = add_image_tex(
                g.atlas.emissive_bytes, g.atlas.emissive_mime, f"{model_name}_{g.alpha_mode.lower()}_emissive"
            )
            mat_obj["emissiveTexture"] = {"index": em_tex}
            mat_obj["emissiveFactor"] = [1.0, 1.0, 1.0]

        mat_idx = len(materials)
        materials.append(mat_obj)

        pos_acc = bb.add_accessor(g.positions, 5126, "VEC3", target=34962, compute_minmax=True)
        norm_acc = bb.add_accessor(g.normals, 5126, "VEC3", target=34962)
        uv_acc = bb.add_accessor(g.uvs, 5126, "VEC2", target=34962)
        idx_comp = 5125 if len(g.positions) > 65535 else 5123
        idx_acc = bb.add_accessor(g.indices, idx_comp, "SCALAR", target=34963)

        attrs: dict[str, int] = {
            "POSITION": pos_acc,
            "NORMAL": norm_acc,
            "TEXCOORD_0": uv_acc,
        }
        if has_skin and g.joints is not None and g.weights is not None:
            max_j = max((max(j) for j in g.joints), default=0)
            j_comp = 5123 if max_j > 255 else 5121
            attrs["JOINTS_0"] = bb.add_accessor(g.joints, j_comp, "VEC4", target=34962)
            attrs["WEIGHTS_0"] = bb.add_accessor(g.weights, 5126, "VEC4", target=34962)

        prim_json: dict[str, Any] = {
            "attributes": attrs,
            "indices": idx_acc,
            "material": mat_idx,
            "mode": 4,
        }
        if all_morph_names:
            targets_json: list[dict[str, int]] = []
            for m_name in all_morph_names:
                deltas = g.morph_deltas[m_name]
                d_acc = bb.add_accessor(deltas, 5126, "VEC3", target=34962, compute_minmax=True)
                targets_json.append({"POSITION": d_acc})
            prim_json["targets"] = targets_json

        primitives_json.append(prim_json)

    mesh_obj: dict[str, Any] = {"name": f"{model_name}_unifie", "primitives": primitives_json}
    if all_morph_names:
        mesh_obj["weights"] = [0.0] * len(all_morph_names)
        mesh_obj["extras"] = {"targetNames": list(all_morph_names)}

    nodes_out: list[dict[str, Any]] = []
    skins_out: list[dict[str, Any]] = []
    animations_out: list[dict[str, Any]] = []
    scene_roots: list[int] = []

    if has_skin and skin_index is not None and skin_index < len(src_gltf.get("skins", [])):
        # Conserver intégralement la hiérarchie d'ossature et les animations
        src_nodes = src_gltf.get("nodes", [])
        src_skin = src_gltf["skins"][skin_index]
        parent_map: dict[int, int] = {}
        for i, n in enumerate(src_nodes):
            for c in n.get("children", []):
                parent_map[c] = i

        keep_nodes: set[int] = set(src_skin.get("joints", []))
        if "skeleton" in src_skin:
            keep_nodes.add(src_skin["skeleton"])
        for anim in src_gltf.get("animations", []):
            for ch in anim.get("channels", []):
                tn = ch.get("target", {}).get("node")
                if tn is not None and ch.get("target", {}).get("path") != "weights":
                    keep_nodes.add(tn)

        # Ajouter tous les ancêtres pour garder une arborescence cohérente
        to_visit = list(keep_nodes)
        while to_visit:
            cur = to_visit.pop()
            p = parent_map.get(cur)
            if p is not None and p not in keep_nodes:
                keep_nodes.add(p)
                to_visit.append(p)

        ordered_keep = sorted(keep_nodes)
        old_to_new = {old_i: new_i for new_i, old_i in enumerate(ordered_keep)}

        for old_i in ordered_keep:
            src_n = src_nodes[old_i]
            new_n: dict[str, Any] = {}
            for k in ("name", "translation", "rotation", "scale", "matrix"):
                if k in src_n:
                    new_n[k] = src_n[k]
            children = [old_to_new[c] for c in src_n.get("children", []) if c in old_to_new]
            if children:
                new_n["children"] = children
            nodes_out.append(new_n)

        mesh_node_idx = len(nodes_out)
        nodes_out.append({"name": f"{model_name}_unifie", "mesh": 0, "skin": 0})

        # Racines de la scène : racines d'ossature + nœud de maillage
        for old_i in ordered_keep:
            if parent_map.get(old_i) not in old_to_new:
                scene_roots.append(old_to_new[old_i])
        scene_roots.append(mesh_node_idx)

        new_skin: dict[str, Any] = {
            "joints": [old_to_new[j] for j in src_skin.get("joints", []) if j in old_to_new]
        }
        if "name" in src_skin:
            new_skin["name"] = src_skin["name"]
        if "skeleton" in src_skin and src_skin["skeleton"] in old_to_new:
            new_skin["skeleton"] = old_to_new[src_skin["skeleton"]]
        if "inverseBindMatrices" in src_skin:
            new_skin["inverseBindMatrices"] = bb.copy_accessor(
                src_gltf, src_bin, src_skin["inverseBindMatrices"]
            )
        skins_out.append(new_skin)

        # Recopier les animations en remappant les indices de nœuds et d'accesseurs
        copied_acc: dict[int, int] = {}

        def copy_once(src_acc: int) -> int:
            if src_acc not in copied_acc:
                copied_acc[src_acc] = bb.copy_accessor(src_gltf, src_bin, src_acc)
            return copied_acc[src_acc]

        for anim in src_gltf.get("animations", []):
            new_samplers: list[dict[str, Any]] = []
            sampler_map: dict[int, int] = {}
            new_channels: list[dict[str, Any]] = []
            for ch in anim.get("channels", []):
                target = ch.get("target", {})
                path = target.get("path")
                old_node = target.get("node")
                if path == "weights" or old_node not in old_to_new:
                    continue
                old_s = ch["sampler"]
                if old_s not in sampler_map:
                    s_def = anim["samplers"][old_s]
                    sampler_map[old_s] = len(new_samplers)
                    new_samplers.append(
                        {
                            "input": copy_once(s_def["input"]),
                            "output": copy_once(s_def["output"]),
                            "interpolation": s_def.get("interpolation", "LINEAR"),
                        }
                    )
                new_channels.append(
                    {
                        "sampler": sampler_map[old_s],
                        "target": {"node": old_to_new[old_node], "path": path},
                    }
                )
            if new_channels:
                anim_out: dict[str, Any] = {"channels": new_channels, "samplers": new_samplers}
                if "name" in anim:
                    anim_out["name"] = anim["name"]
                animations_out.append(anim_out)
    else:
        nodes_out.append({"name": f"{model_name}_unifie", "mesh": 0})
        scene_roots.append(0)

    asset: dict[str, Any] = {
        "version": "2.0",
        "generator": "Ville Vivante — tools/allegement (T-158)",
    }
    if "copyright" in src_gltf.get("asset", {}):
        asset["copyright"] = src_gltf["asset"]["copyright"]

    gltf_out: dict[str, Any] = {
        "asset": asset,
        "scene": 0,
        "scenes": [{"name": "Scene", "nodes": scene_roots}],
        "nodes": nodes_out,
        "meshes": [mesh_obj],
        "materials": materials,
        "textures": textures,
        "images": images,
        "samplers": samplers,
        "accessors": bb.accessors,
        "bufferViews": bb.buffer_views,
    }
    if skins_out:
        gltf_out["skins"] = skins_out
    if animations_out:
        gltf_out["animations"] = animations_out

    return gltf_out, bytes(bb.data)


def alleger_modele(
    entree: str | Path,
    sortie_proche: str | Path | None = None,
    sortie_loin: str | Path | None = None,
    taille_atlas_proche: int = 2048,
    taille_atlas_loin: int = 512,
    ratio_loin: float = 0.12,
    min_triangles_loin: int = 300,
    garder_morphs_proche: bool = True,
    elaguer_loin: bool = True,
    fusionner_blend_loin: bool = True,
    surface_unique_loin: bool = False,
    qualite_jpeg: int = 88,
    tokens_elagage: tuple[str, ...] = DEFAULT_PRUNE_TOKENS,
) -> dict[str, Any]:
    """Exécute la réunion de matières (proche) et/ou la simplification éloignée (loin)."""
    entree_path = Path(entree)
    gltf, bin_data = read_glb(entree_path)
    model_name = entree_path.stem
    stats_avant = inspect_glb(entree_path)

    rapport: dict[str, Any] = {
        "entree": str(entree_path),
        "modele": model_name,
        "avant": stats_avant,
    }

    if sortie_proche is not None:
        prims, has_skin, skin_index = _collect_mesh_instances(
            gltf,
            bin_data,
            keep_morphs=garder_morphs_proche,
            prune_loin=False,
            prune_tokens=tokens_elagage,
        )
        if not prims:
            raise ValueError(f"Aucune géométrie triangulaire exploitable dans {entree_path}")

        all_morphs: list[str] = []
        if garder_morphs_proche:
            seen_m: set[str] = set()
            for p in prims:
                for m_name in p.morph_deltas:
                    if m_name not in seen_m:
                        seen_m.add(m_name)
                        all_morphs.append(m_name)

        by_alpha: dict[str, list[ExtractedPrimitive]] = {}
        for p in prims:
            by_alpha.setdefault(p.alpha_mode, []).append(p)

        groups_proche: list[MergedGroup] = []
        for alpha_mode in ("OPAQUE", "MASK", "BLEND"):
            g_prims = by_alpha.get(alpha_mode)
            if not g_prims:
                continue
            groups_proche.append(
                _merge_group(
                    alpha_mode=alpha_mode,
                    prims=g_prims,
                    gltf=gltf,
                    bin_data=bin_data,
                    has_skin=has_skin,
                    all_morph_names=all_morphs,
                    atlas_size=taille_atlas_proche,
                    include_normal=True,
                    opaque_blend_darken=False,
                    jpeg_quality=qualite_jpeg,
                )
            )

        out_gltf, out_bin = _build_output_glb(
            gltf, bin_data, groups_proche, has_skin, skin_index, all_morphs, f"{model_name}_proche"
        )
        write_glb(sortie_proche, out_gltf, out_bin)
        rapport["proche"] = inspect_glb(sortie_proche)
        rapport["proche"]["atlas_tailles"] = [
            f"{g.alpha_mode}:{g.atlas.width}x{g.atlas.height}" for g in groups_proche
        ]

    if sortie_loin is not None:
        prims_l, has_skin_l, skin_index_l = _collect_mesh_instances(
            gltf,
            bin_data,
            keep_morphs=False,
            prune_loin=elaguer_loin,
            prune_tokens=tokens_elagage,
        )
        if not prims_l:
            # Si l'élagage a tout filtré, on recommence sans élagage
            prims_l, has_skin_l, skin_index_l = _collect_mesh_instances(
                gltf, bin_data, keep_morphs=False, prune_loin=False, prune_tokens=tokens_elagage
            )
        if not prims_l:
            raise ValueError(f"Aucune géométrie triangulaire exploitable dans {entree_path}")

        by_alpha_l: dict[str, list[ExtractedPrimitive]] = {}
        for p in prims_l:
            target_alpha = p.alpha_mode
            if target_alpha == "BLEND" and (fusionner_blend_loin or surface_unique_loin):
                target_alpha = "OPAQUE"
            elif target_alpha == "MASK" and surface_unique_loin:
                target_alpha = "OPAQUE"
            by_alpha_l.setdefault(target_alpha, []).append(p)

        groups_loin: list[MergedGroup] = []
        for alpha_mode in ("OPAQUE", "MASK", "BLEND"):
            g_prims = by_alpha_l.get(alpha_mode)
            if not g_prims:
                continue
            groups_loin.append(
                _merge_group(
                    alpha_mode=alpha_mode,
                    prims=g_prims,
                    gltf=gltf,
                    bin_data=bin_data,
                    has_skin=has_skin_l,
                    all_morph_names=[],
                    atlas_size=taille_atlas_loin,
                    include_normal=False,
                    opaque_blend_darken=fusionner_blend_loin or surface_unique_loin,
                    jpeg_quality=max(75, qualite_jpeg - 6),
                )
            )

        # Cible calculée par rapport au modèle d'origine complet
        orig_tris = max(1, stats_avant["triangles"])
        cur_tris = max(1, sum(len(g.indices) // 3 for g in groups_loin))
        effective_ratio = min(1.0, (orig_tris * ratio_loin) / cur_tris)
        groups_loin = _decimate_groups(
            groups_loin, target_ratio=effective_ratio, min_triangles=min_triangles_loin
        )

        out_gltf_l, out_bin_l = _build_output_glb(
            gltf, bin_data, groups_loin, has_skin_l, skin_index_l, [], f"{model_name}_loin"
        )
        write_glb(sortie_loin, out_gltf_l, out_bin_l)
        rapport["loin"] = inspect_glb(sortie_loin)
        rapport["loin"]["atlas_tailles"] = [
            f"{g.alpha_mode}:{g.atlas.width}x{g.atlas.height}" for g in groups_loin
        ]

    return rapport


def _build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Réunit les matières d'un modèle GLB et produit une version éloignée simplifiée (hors du jeu)."
    )
    parser.add_argument("entree", help="Chemin du fichier GLB source (jamais modifié).")
    parser.add_argument(
        "--sortie-dossier",
        type=Path,
        default=None,
        help="Dossier de sortie pour <nom>_proche.glb et <nom>_loin.glb.",
    )
    parser.add_argument("--sortie-proche", type=Path, default=None, help="Chemin explicite du GLB proche.")
    parser.add_argument("--sortie-loin", type=Path, default=None, help="Chemin explicite du GLB loin.")
    parser.add_argument(
        "--modes",
        default="proche,loin",
        help="Modes à produire parmi 'proche', 'loin' séparés par des virgules (défaut: proche,loin).",
    )
    parser.add_argument("--taille-atlas", type=int, default=2048, help="Taille max de l'atlas proche (défaut: 2048).")
    parser.add_argument("--taille-atlas-loin", type=int, default=512, help="Taille max de l'atlas loin (défaut: 512).")
    parser.add_argument(
        "--ratio-loin",
        type=float,
        default=0.12,
        help="Part cible des triangles d'origine en version éloignée (défaut: 0.12).",
    )
    parser.add_argument("--min-triangles-loin", type=int, default=300, help="Plancher de triangles en version loin.")
    parser.add_argument("--sans-morphs", action="store_true", help="Ne pas recopier les morph targets en version proche.")
    parser.add_argument("--sans-elagage", action="store_true", help="Ne pas filtrer les micro-détails en version loin.")
    parser.add_argument(
        "--garder-blend-loin",
        action="store_true",
        help="Conserver les surfaces transparentes BLEND séparées en version loin.",
    )
    parser.add_argument(
        "--surface-unique-loin",
        action="store_true",
        help="Forcer une seule surface OPAQUE en version loin (fusionne MASK et BLEND).",
    )
    parser.add_argument("--rapport-json", type=Path, default=None, help="Écrire le rapport de métriques en JSON.")
    return parser


def main(argv: list[str] | None = None) -> int:
    parser = _build_parser()
    args = parser.parse_args(argv)

    entree = Path(args.entree)
    if not entree.is_file():
        print(f"Erreur : fichier introuvable : {entree}", file=sys.stderr)
        return 2

    modes = {m.strip().lower() for m in args.modes.split(",") if m.strip()}
    if not modes or not modes.issubset({"proche", "loin"}):
        print(f"Erreur : modes invalides ({args.modes}), attendus : proche, loin", file=sys.stderr)
        return 2

    sortie_proche = args.sortie_proche
    sortie_loin = args.sortie_loin
    if args.sortie_dossier is not None:
        if "proche" in modes and sortie_proche is None:
            sortie_proche = args.sortie_dossier / f"{entree.stem}_proche.glb"
        if "loin" in modes and sortie_loin is None:
            sortie_loin = args.sortie_dossier / f"{entree.stem}_loin.glb"
    elif sortie_proche is None and sortie_loin is None:
        print("Erreur : indiquer --sortie-dossier ou --sortie-proche / --sortie-loin.", file=sys.stderr)
        return 2

    # Sécurité : interdire d'écraser le fichier source
    src_res = entree.resolve()
    for cible in (sortie_proche, sortie_loin):
        if cible is not None and cible.resolve() == src_res:
            print("Erreur : la sortie ne doit jamais écraser le fichier source.", file=sys.stderr)
            return 2

    rapport = alleger_modele(
        entree=entree,
        sortie_proche=sortie_proche if "proche" in modes else None,
        sortie_loin=sortie_loin if "loin" in modes else None,
        taille_atlas_proche=args.taille_atlas,
        taille_atlas_loin=args.taille_atlas_loin,
        ratio_loin=args.ratio_loin,
        min_triangles_loin=args.min_triangles_loin,
        garder_morphs_proche=not args.sans_morphs,
        elaguer_loin=not args.sans_elagage,
        fusionner_blend_loin=not args.garder_blend_loin,
        surface_unique_loin=args.surface_unique_loin,
    )

    if args.rapport_json is not None:
        args.rapport_json.parent.mkdir(parents=True, exist_ok=True)
        args.rapport_json.write_text(json.dumps(rapport, indent=2, ensure_ascii=False), encoding="utf-8")

    av = rapport["avant"]
    print(
        f"[{rapport['modele']}] avant : {av['surfaces']} surfaces, {av['materiaux']} matières, "
        f"{av['triangles']} triangles, {av['taille_ko']} Ko"
    )
    for k in ("proche", "loin"):
        if k in rapport:
            st = rapport[k]
            print(
                f"[{rapport['modele']}] {k:6s} : {st['surfaces']} surfaces, {st['materiaux']} matières, "
                f"{st['triangles']} triangles, {st['taille_ko']} Ko ({', '.join(st['atlas_tailles'])})"
            )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
