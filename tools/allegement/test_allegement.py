"""Tests unitaires et d'intégration de l'outil d'allègement GLB (T-158)."""

from __future__ import annotations

import io
import json
import math
import tempfile
import unittest
from pathlib import Path
from typing import Any

from PIL import Image

from tools.allegement.allegement import alleger_modele, main as cli_main
from tools.allegement.atlas import build_atlas, extract_material_tile, linear_to_srgb_byte
from tools.allegement.glb import (
    BufferBuilder,
    compute_world_matrices,
    inspect_glb,
    read_accessor,
    read_glb,
    write_glb,
)


def _make_png_bytes(size: tuple[int, int], color: tuple[int, int, int, int]) -> bytes:
    buf = io.BytesIO()
    Image.new("RGBA", size, color).save(buf, format="PNG")
    return buf.getvalue()


def _make_quad_mesh(
    bb: BufferBuilder,
    x0: float,
    y0: float,
    z0: float,
    size: float,
    mat_idx: int,
    subdiv: int = 1,
    with_skin: bool = False,
    morph_shift: tuple[float, float, float] | None = None,
) -> dict[str, Any]:
    """Crée une grille subdivisée de triangles dans BufferBuilder."""
    positions: list[tuple[float, float, float]] = []
    normals: list[tuple[float, float, float]] = []
    uvs: list[tuple[float, float]] = []
    joints: list[tuple[int, int, int, int]] = []
    weights: list[tuple[float, float, float, float]] = []

    for iy in range(subdiv + 1):
        v = iy / subdiv
        for ix in range(subdiv + 1):
            u = ix / subdiv
            positions.append((x0 + u * size, y0 + v * size, z0))
            normals.append((0.0, 0.0, 1.0))
            uvs.append((u, v))
            if with_skin:
                joints.append((0, 1, 0, 0))
                weights.append((0.75, 0.25, 0.0, 0.0))

    indices: list[int] = []
    row = subdiv + 1
    for iy in range(subdiv):
        for ix in range(subdiv):
            a = iy * row + ix
            b = a + 1
            c = a + row
            d = c + 1
            indices.extend([a, b, d, a, d, c])

    attrs: dict[str, int] = {
        "POSITION": bb.add_accessor(positions, 5126, "VEC3", target=34962, compute_minmax=True),
        "NORMAL": bb.add_accessor(normals, 5126, "VEC3", target=34962),
        "TEXCOORD_0": bb.add_accessor(uvs, 5126, "VEC2", target=34962),
    }
    if with_skin:
        attrs["JOINTS_0"] = bb.add_accessor(joints, 5121, "VEC4", target=34962)
        attrs["WEIGHTS_0"] = bb.add_accessor(weights, 5126, "VEC4", target=34962)

    prim: dict[str, Any] = {
        "attributes": attrs,
        "indices": bb.add_accessor(indices, 5123, "SCALAR", target=34963),
        "material": mat_idx,
        "mode": 4,
    }
    if morph_shift is not None:
        deltas = [morph_shift] * len(positions)
        prim["targets"] = [
            {"POSITION": bb.add_accessor(deltas, 5126, "VEC3", target=34962, compute_minmax=True)}
        ]
    return prim


def _build_synthetic_rigid_glb(path: Path) -> None:
    """Construit un GLB rigide multi-nœuds, multi-matières (OPAQUE/MASK/BLEND) avec hiérarchie."""
    bb = BufferBuilder()
    tex_red = _make_png_bytes((64, 64), (210, 40, 30, 255))
    tex_mask = _make_png_bytes((32, 32), (240, 220, 40, 180))
    bv_red = bb.add_bytes(tex_red)
    bv_mask = bb.add_bytes(tex_mask)

    prim_body = _make_quad_mesh(bb, 0.0, 0.0, 0.0, 2.0, mat_idx=0, subdiv=16)
    prim_trim = _make_quad_mesh(bb, 0.0, 0.0, 0.1, 2.0, mat_idx=1, subdiv=12)
    prim_decal = _make_quad_mesh(bb, 0.2, 0.2, 0.2, 0.6, mat_idx=2, subdiv=2)
    prim_glass = _make_quad_mesh(bb, 0.1, 0.1, 0.3, 1.0, mat_idx=3, subdiv=6)
    prim_micro = _make_quad_mesh(bb, 0.0, 0.0, 0.0, 0.2, mat_idx=1, subdiv=6)

    gltf: dict[str, Any] = {
        "asset": {"version": "2.0", "copyright": "Test original"},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [
            {"name": "racine", "translation": [0.0, 1.0, 0.0], "children": [1, 2, 3, 4, 5]},
            {"name": "carrosserie", "mesh": 0},
            {"name": "parechoc", "translation": [0.5, 0.0, 0.0], "scale": [-1.0, 1.0, 1.0], "mesh": 1},
            {"name": "numero_portiere", "mesh": 2},
            {"name": "vitre_avant", "mesh": 3},
            {"name": "boite_mouchoirs", "mesh": 4},
        ],
        "meshes": [
            {"name": "carrosserie", "primitives": [prim_body]},
            {"name": "parechoc", "primitives": [prim_trim]},
            {"name": "numero_portiere", "primitives": [prim_decal]},
            {"name": "vitre_avant", "primitives": [prim_glass]},
            {"name": "boite_mouchoirs", "primitives": [prim_micro]},
        ],
        "materials": [
            {
                "name": "peinture",
                "pbrMetallicRoughness": {
                    "baseColorTexture": {"index": 0},
                    "metallicFactor": 0.1,
                    "roughnessFactor": 0.3,
                },
            },
            {
                "name": "plastique_noir",
                "pbrMetallicRoughness": {
                    "baseColorFactor": [0.02, 0.02, 0.02, 1.0],
                    "metallicFactor": 0.0,
                    "roughnessFactor": 0.7,
                },
                "doubleSided": True,
            },
            {
                "name": "numero_mask",
                "alphaMode": "MASK",
                "alphaCutoff": 0.4,
                "pbrMetallicRoughness": {
                    "baseColorTexture": {"index": 1},
                    "metallicFactor": 0.0,
                    "roughnessFactor": 0.5,
                },
            },
            {
                "name": "vitre",
                "alphaMode": "BLEND",
                "pbrMetallicRoughness": {
                    "baseColorFactor": [0.05, 0.1, 0.12, 0.25],
                    "metallicFactor": 0.0,
                    "roughnessFactor": 0.05,
                },
            },
        ],
        "textures": [{"source": 0}, {"source": 1}],
        "images": [
            {"bufferView": bv_red, "mimeType": "image/png", "name": "peinture"},
            {"bufferView": bv_mask, "mimeType": "image/png", "name": "numero"},
        ],
        "accessors": bb.accessors,
        "bufferViews": bb.buffer_views,
    }
    write_glb(path, gltf, bytes(bb.data))


def _build_synthetic_skinned_glb(path: Path) -> None:
    """Construit un GLB avec squelette, 1 animation, morph target et variante _loin."""
    bb = BufferBuilder()
    tex_skin = _make_png_bytes((64, 64), (110, 70, 50, 255))
    tex_hair = _make_png_bytes((64, 64), (20, 18, 16, 220))
    bv_skin = bb.add_bytes(tex_skin)
    bv_hair = bb.add_bytes(tex_hair)

    prim_corps = _make_quad_mesh(
        bb, 0.0, 0.0, 0.0, 1.8, mat_idx=0, subdiv=16, with_skin=True, morph_shift=(0.0, 0.05, 0.0)
    )
    prim_barbe = _make_quad_mesh(bb, 0.4, 1.2, 0.1, 0.4, mat_idx=1, subdiv=14, with_skin=True)
    prim_barbe_loin = _make_quad_mesh(bb, 0.4, 1.2, 0.1, 0.4, mat_idx=1, subdiv=2, with_skin=True)
    prim_cheveux = _make_quad_mesh(bb, 0.3, 1.5, 0.05, 0.5, mat_idx=2, subdiv=12, with_skin=True)
    prim_dents = _make_quad_mesh(bb, 0.45, 1.35, 0.02, 0.15, mat_idx=1, subdiv=6, with_skin=True)

    ident_mat4 = (
        1.0, 0.0, 0.0, 0.0,
        0.0, 1.0, 0.0, 0.0,
        0.0, 0.0, 1.0, 0.0,
        0.0, 0.0, 0.0, 1.0,
    )
    ibm_acc = bb.add_accessor([ident_mat4, ident_mat4], 5126, "MAT4")
    t_acc = bb.add_accessor([0.0, 1.0], 5126, "SCALAR", compute_minmax=True)
    rot_acc = bb.add_accessor([(0.0, 0.0, 0.0, 1.0), (0.0, 0.1, 0.0, 0.995)], 5126, "VEC4")

    gltf: dict[str, Any] = {
        "asset": {"version": "2.0"},
        "scene": 0,
        "scenes": [{"nodes": [0, 2, 3, 4, 5, 6]}],
        "nodes": [
            {"name": "racine_os", "children": [1]},
            {"name": "tete", "translation": [0.0, 1.5, 0.0]},
            {"name": "corps", "mesh": 0, "skin": 0},
            {"name": "barbe", "mesh": 1, "skin": 0},
            {"name": "barbe_loin", "mesh": 2, "skin": 0},
            {"name": "afro", "mesh": 3, "skin": 0},
            {"name": "teeth_base", "mesh": 4, "skin": 0},
        ],
        "skins": [{"name": "Squelette", "joints": [0, 1], "skeleton": 0, "inverseBindMatrices": ibm_acc}],
        "animations": [
            {
                "name": "Repos",
                "samplers": [{"input": t_acc, "output": rot_acc, "interpolation": "LINEAR"}],
                "channels": [{"sampler": 0, "target": {"node": 1, "path": "rotation"}}],
            }
        ],
        "meshes": [
            {"name": "corps", "primitives": [prim_corps], "weights": [0.0], "extras": {"targetNames": ["sourire"]}},
            {"name": "barbe", "primitives": [prim_barbe]},
            {"name": "barbe_loin", "primitives": [prim_barbe_loin]},
            {"name": "afro", "primitives": [prim_cheveux]},
            {"name": "teeth_base", "primitives": [prim_dents]},
        ],
        "materials": [
            {
                "name": "peau",
                "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0.0, "roughnessFactor": 0.65},
            },
            {
                "name": "poils",
                "pbrMetallicRoughness": {"baseColorFactor": [0.02, 0.015, 0.01, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.8},
            },
            {
                "name": "cheveux_mask",
                "alphaMode": "MASK",
                "alphaCutoff": 0.45,
                "pbrMetallicRoughness": {"baseColorTexture": {"index": 1}, "metallicFactor": 0.0, "roughnessFactor": 0.85},
            },
        ],
        "textures": [{"source": 0}, {"source": 1}],
        "images": [
            {"bufferView": bv_skin, "mimeType": "image/png", "name": "peau"},
            {"bufferView": bv_hair, "mimeType": "image/png", "name": "cheveux"},
        ],
        "accessors": bb.accessors,
        "bufferViews": bb.buffer_views,
    }
    write_glb(path, gltf, bytes(bb.data))


class TestAllegementGLB(unittest.TestCase):
    def test_linear_to_srgb_bornes_et_gamma(self) -> None:
        self.assertEqual(linear_to_srgb_byte(0.0), 0)
        self.assertEqual(linear_to_srgb_byte(1.0), 255)
        self.assertEqual(linear_to_srgb_byte(-0.5), 0)
        self.assertEqual(linear_to_srgb_byte(2.0), 255)
        # 0.5 linéaire correspond environ à 0.735 sRGB (~188)
        mid = linear_to_srgb_byte(0.5)
        self.assertGreater(mid, 180)
        self.assertLess(mid, 195)

    def test_glb_roundtrip_et_matrices_monde(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            p = Path(tmp) / "rigide.glb"
            _build_synthetic_rigid_glb(p)
            gltf, bd = read_glb(p)
            self.assertEqual(gltf["asset"]["version"], "2.0")
            world = compute_world_matrices(gltf)
            # Le nœud 2 (parechoc) hérite de translation (0, 1, 0) + locale (0.5, 0, 0)
            m2 = world[2]
            self.assertAlmostEqual(m2[0][3], 0.5, places=5)
            self.assertAlmostEqual(m2[1][3], 1.0, places=5)
            self.assertAlmostEqual(m2[0][0], -1.0, places=5)

            st = inspect_glb(p)
            self.assertEqual(st["surfaces"], 5)
            self.assertEqual(st["materiaux"], 4)
            self.assertEqual(st["triangles"], 512 + 288 + 8 + 72 + 72)
            # Vérification de lecture accesseur
            pos = read_accessor(gltf, bd, gltf["meshes"][0]["primitives"][0]["attributes"]["POSITION"])
            self.assertEqual(len(pos), 289)

    def test_atlas_empaquetage_et_remap_uv_strict(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            p = Path(tmp) / "rigide.glb"
            _build_synthetic_rigid_glb(p)
            gltf, bd = read_glb(p)
            tiles = [extract_material_tile(gltf, bd, i) for i in (0, 1)]
            atlas = build_atlas(tiles, max_size=256, pad=4, need_alpha=False)
            self.assertLessEqual(atlas.width, 256)
            self.assertLessEqual(atlas.height, 256)
            self.assertEqual(atlas.base_mime, "image/jpeg")
            for k, pt in atlas.tiles.items():
                for u in (0.0, 0.5, 1.0):
                    for v in (0.0, 0.5, 1.0):
                        ru, rv = pt.remap_uv(u, v)
                        self.assertGreaterEqual(ru, pt.x / atlas.width)
                        self.assertLessEqual(ru, (pt.x + pt.w) / atlas.width)
                        self.assertGreaterEqual(rv, pt.y / atlas.height)
                        self.assertLessEqual(rv, (pt.y + pt.h) / atlas.height)

    def test_allegement_rigide_proche_et_loin(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            src = Path(tmp) / "vehicule.glb"
            out_proche = Path(tmp) / "vehicule_proche.glb"
            out_loin = Path(tmp) / "vehicule_loin.glb"
            _build_synthetic_rigid_glb(src)
            src_bytes_before = src.read_bytes()

            rapport = alleger_modele(
                src,
                sortie_proche=out_proche,
                sortie_loin=out_loin,
                taille_atlas_proche=512,
                taille_atlas_loin=256,
                ratio_loin=0.25,
                min_triangles_loin=20,
            )

            # Le fichier source n'est jamais modifié
            self.assertEqual(src.read_bytes(), src_bytes_before)

            # Version proche : 5 surfaces / 4 matières -> 3 surfaces (OPAQUE, MASK, BLEND), mêmes triangles
            self.assertEqual(rapport["avant"]["surfaces"], 5)
            self.assertEqual(rapport["proche"]["surfaces"], 3)
            self.assertEqual(rapport["proche"]["materiaux"], 3)
            self.assertEqual(rapport["proche"]["triangles"], rapport["avant"]["triangles"])
            self.assertEqual(rapport["proche"]["maillages"], 1)

            # Vérifier la transformation appliquée et l'absence de NaN
            g_p, b_p = read_glb(out_proche)
            for prim in g_p["meshes"][0]["primitives"]:
                pos = read_accessor(g_p, b_p, prim["attributes"]["POSITION"])
                self.assertTrue(all(math.isfinite(c) for v in pos for c in v))
                # Tous les sommets ont été relevés par la translation y=+1 de la racine
                self.assertGreaterEqual(min(v[1] for v in pos), 0.99)

            # Version loin : BLEND fusionné en OPAQUE, micro-détail élagué, triangles fortement réduits
            self.assertEqual(rapport["loin"]["surfaces"], 2)  # OPAQUE + MASK
            self.assertLess(rapport["loin"]["triangles"], rapport["avant"]["triangles"] * 0.5)
            self.assertEqual(rapport["loin"]["surfaces_par_alpha"]["BLEND"], 0)

    def test_allegement_squelette_animations_et_barbe_loin(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            src = Path(tmp) / "passant.glb"
            out_proche = Path(tmp) / "passant_proche.glb"
            out_loin = Path(tmp) / "passant_loin.glb"
            _build_synthetic_skinned_glb(src)

            rapport = alleger_modele(
                src,
                sortie_proche=out_proche,
                sortie_loin=out_loin,
                taille_atlas_proche=512,
                taille_atlas_loin=256,
                ratio_loin=0.20,
                min_triangles_loin=24,
            )

            # Proche : 5 surfaces -> 2 surfaces (OPAQUE + MASK), squelette, animation et morphs conservés
            self.assertEqual(rapport["proche"]["surfaces"], 2)
            self.assertEqual(rapport["proche"]["squelettes"], 1)
            self.assertEqual(rapport["proche"]["animations"], 1)
            self.assertEqual(rapport["proche"]["triangles"], rapport["avant"]["triangles"])
            self.assertGreater(rapport["proche"]["morph_targets"], 0)

            # Loin : squelette et animations conservés, morphs supprimés, barbe_loin préférée et dents élaguées
            self.assertEqual(rapport["loin"]["squelettes"], 1)
            self.assertEqual(rapport["loin"]["animations"], 1)
            self.assertEqual(rapport["loin"]["morph_targets"], 0)
            self.assertLess(rapport["loin"]["triangles"], rapport["avant"]["triangles"] * 0.35)

            # Vérifier la validité des poids d'ossature sur le modèle loin
            g_l, b_l = read_glb(out_loin)
            self.assertEqual(len(g_l["skins"][0]["joints"]), 2)
            for prim in g_l["meshes"][0]["primitives"]:
                w_list = read_accessor(g_l, b_l, prim["attributes"]["WEIGHTS_0"])
                for w in w_list:
                    self.assertAlmostEqual(sum(w), 1.0, places=3)

    def test_cli_sortie_et_refus_ecrasement(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            src = Path(tmp) / "modele.glb"
            out_dir = Path(tmp) / "out"
            rep = Path(tmp) / "rapport.json"
            _build_synthetic_rigid_glb(src)

            # Refus d'écraser le fichier source
            code_err = cli_main([str(src), "--sortie-proche", str(src), "--modes", "proche"])
            self.assertEqual(code_err, 2)

            # Exécution normale
            code_ok = cli_main(
                [str(src), "--sortie-dossier", str(out_dir), "--rapport-json", str(rep), "--min-triangles-loin", "20"]
            )
            self.assertEqual(code_ok, 0)
            self.assertTrue((out_dir / "modele_proche.glb").is_file())
            self.assertTrue((out_dir / "modele_loin.glb").is_file())
            data = json.loads(rep.read_text(encoding="utf-8"))
            self.assertIn("proche", data)
            self.assertIn("loin", data)

            # Fichier absent
            self.assertEqual(cli_main([str(Path(tmp) / "absent.glb"), "--sortie-dossier", str(out_dir)]), 2)

    def test_decimation_respecte_coutures_uv(self) -> None:
        """Deux sommets proches en 3D mais dans des îlots UV distincts ne fusionnent pas."""
        with tempfile.TemporaryDirectory() as tmp:
            bb = BufferBuilder()
            tex = _make_png_bytes((64, 64), (200, 50, 40, 255))
            bv_tex = bb.add_bytes(tex)
            # Deux grands quads accolés dans le même matériau mais sur deux zones UV éloignées
            pos = [
                (0.0, 0.0, 0.0), (1.0, 0.0, 0.0), (1.0, 1.0, 0.0), (0.0, 1.0, 0.0),
                (0.0, 1.0, 0.0), (1.0, 1.0, 0.0), (1.0, 2.0, 0.0), (0.0, 2.0, 0.0),
            ]
            norms = [(0.0, 0.0, 1.0)] * 8
            uvs = [
                (0.05, 0.05), (0.20, 0.05), (0.20, 0.20), (0.05, 0.20),
                (0.80, 0.80), (0.95, 0.80), (0.95, 0.95), (0.80, 0.95),
            ]
            indices = [0, 1, 2, 0, 2, 3, 4, 5, 6, 4, 6, 7]
            prim = {
                "attributes": {
                    "POSITION": bb.add_accessor(pos, 5126, "VEC3", target=34962, compute_minmax=True),
                    "NORMAL": bb.add_accessor(norms, 5126, "VEC3", target=34962),
                    "TEXCOORD_0": bb.add_accessor(uvs, 5126, "VEC2", target=34962),
                },
                "indices": bb.add_accessor(indices, 5123, "SCALAR", target=34963),
                "material": 0,
                "mode": 4,
            }
            src = Path(tmp) / "couture.glb"
            out_l = Path(tmp) / "couture_loin.glb"
            write_glb(
                src,
                {
                    "asset": {"version": "2.0"},
                    "scene": 0,
                    "scenes": [{"nodes": [0]}],
                    "nodes": [{"name": "couture", "mesh": 0}],
                    "meshes": [{"name": "couture", "primitives": [prim]}],
                    "materials": [
                        {"name": "tissu", "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}}}
                    ],
                    "textures": [{"source": 0}],
                    "images": [{"bufferView": bv_tex, "mimeType": "image/png"}],
                    "accessors": bb.accessors,
                    "bufferViews": bb.buffer_views,
                },
                bytes(bb.data),
            )
            alleger_modele(src, sortie_loin=out_l, ratio_loin=0.5, min_triangles_loin=2)
            g_l, b_l = read_glb(out_l)
            out_uvs = read_accessor(g_l, b_l, g_l["meshes"][0]["primitives"][0]["attributes"]["TEXCOORD_0"])
            out_idx = read_accessor(g_l, b_l, g_l["meshes"][0]["primitives"][0]["indices"])
            # Aucun triangle ne doit traverser d'un îlot UV (<0.3) à l'autre (>0.7)
            for k in range(0, len(out_idx), 3):
                us = [out_uvs[out_idx[k + j]][0] for j in range(3)]
                self.assertLess(max(us) - min(us), 0.35)


if __name__ == "__main__":
    unittest.main()
