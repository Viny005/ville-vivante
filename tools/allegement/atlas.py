"""Empaquetage des matières d'un modèle GLB dans des atlas de textures (couleur, ORM, normales, émissif)."""

from __future__ import annotations

import io
import math
from dataclasses import dataclass
from typing import Any

from PIL import Image


def linear_to_srgb_byte(val: float) -> int:
    """Convertit un canal linéaire glTF [0, 1] en octet sRGB [0, 255]."""
    c = max(0.0, min(1.0, float(val)))
    if c <= 0.0031308:
        s = c * 12.92
    else:
        s = 1.055 * (c ** (1.0 / 2.4)) - 0.055
    return max(0, min(255, int(round(s * 255.0))))


def _decode_image_from_gltf(
    gltf: dict[str, Any], bin_data: bytes, tex_info: dict[str, Any] | None
) -> Image.Image | None:
    if not tex_info or "index" not in tex_info:
        return None
    tex = gltf.get("textures", [])[tex_info["index"]]
    src_idx = tex.get("source")
    if src_idx is None:
        return None
    img_def = gltf.get("images", [])[src_idx]
    bv_idx = img_def.get("bufferView")
    if bv_idx is None:
        return None
    bv = gltf["bufferViews"][bv_idx]
    off = bv.get("byteOffset", 0)
    raw = bin_data[off : off + bv["byteLength"]]
    img = Image.open(io.BytesIO(raw))
    img.load()
    if img.mode == "P":
        img = img.convert("RGBA")
    return img


def _tint_rgba_image(img: Image.Image, factor: list[float]) -> Image.Image:
    """Applique un baseColorFactor linéaire (RGBA) sur une image sRGB."""
    rgba = img.convert("RGBA")
    fr, fg, fb, fa = factor
    if abs(fr - 1.0) < 1e-3 and abs(fg - 1.0) < 1e-3 and abs(fb - 1.0) < 1e-3 and abs(fa - 1.0) < 1e-3:
        return rgba
    sr = linear_to_srgb_byte(fr) / 255.0
    sg = linear_to_srgb_byte(fg) / 255.0
    sb = linear_to_srgb_byte(fb) / 255.0
    r, g, b, a = rgba.split()
    if abs(sr - 1.0) > 1e-3:
        r = r.point(lambda x: max(0, min(255, int(round(x * sr)))))
    if abs(sg - 1.0) > 1e-3:
        g = g.point(lambda x: max(0, min(255, int(round(x * sg)))))
    if abs(sb - 1.0) > 1e-3:
        b = b.point(lambda x: max(0, min(255, int(round(x * sb)))))
    if abs(fa - 1.0) > 1e-3:
        a = a.point(lambda x: max(0, min(255, int(round(x * fa)))))
    return Image.merge("RGBA", (r, g, b, a))


@dataclass
class MaterialTile:
    """Tuile préparée pour une matière avant empaquetage dans l'atlas."""

    mat_key: int
    name: str
    is_textured: bool
    has_normal: bool
    has_emissive: bool
    base_rgba: Image.Image
    orm_rgb: Image.Image
    normal_rgb: Image.Image | None
    emissive_rgb: Image.Image | None
    desired_w: int
    desired_h: int


@dataclass
class PackedTile:
    """Placement final d'une matière dans l'atlas."""

    mat_key: int
    is_textured: bool
    x: int
    y: int
    w: int
    h: int
    atlas_w: int
    atlas_h: int

    def remap_uv(self, u: float, v: float) -> tuple[float, float]:
        if not self.is_textured:
            return (
                (self.x + self.w * 0.5) / self.atlas_w,
                (self.y + self.h * 0.5) / self.atlas_h,
            )
        uc = max(0.0, min(1.0, float(u)))
        vc = max(0.0, min(1.0, float(v)))
        if self.w <= 1:
            px = self.x + 0.5
        else:
            px = self.x + 0.5 + uc * (self.w - 1.0)
        if self.h <= 1:
            py = self.y + 0.5
        else:
            py = self.y + 0.5 + vc * (self.h - 1.0)
        return (px / self.atlas_w, py / self.atlas_h)


@dataclass
class BuiltAtlas:
    """Atlas complet prêt à être embarqué dans un GLB."""

    width: int
    height: int
    tiles: dict[int, PackedTile]
    base_bytes: bytes
    base_mime: str
    orm_bytes: bytes
    orm_mime: str
    normal_bytes: bytes | None
    normal_mime: str | None
    emissive_bytes: bytes | None
    emissive_mime: str | None


def extract_material_tile(
    gltf: dict[str, Any],
    bin_data: bytes,
    mat_idx: int | None,
    include_normal: bool = True,
    opaque_blend_darken: bool = False,
    swatch_size: int = 24,
) -> MaterialTile:
    """Extrait les canaux couleur, ORM, normale et émissif d'une matière glTF."""
    mats = gltf.get("materials", [])
    if mat_idx is None or mat_idx < 0 or mat_idx >= len(mats):
        mat: dict[str, Any] = {}
        key = -1
        name = "defaut"
    else:
        mat = mats[mat_idx]
        key = mat_idx
        name = str(mat.get("name", f"mat_{mat_idx}"))

    pbr = mat.get("pbrMetallicRoughness", {})
    bc_factor = list(pbr.get("baseColorFactor", [1.0, 1.0, 1.0, 1.0]))
    if len(bc_factor) < 4:
        bc_factor.extend([1.0] * (4 - len(bc_factor)))
    metallic_factor = float(pbr.get("metallicFactor", 1.0))
    roughness_factor = float(pbr.get("roughnessFactor", 1.0))

    bc_img = _decode_image_from_gltf(gltf, bin_data, pbr.get("baseColorTexture"))
    mr_img = _decode_image_from_gltf(gltf, bin_data, pbr.get("metallicRoughnessTexture"))
    occ_img = _decode_image_from_gltf(gltf, bin_data, mat.get("occlusionTexture"))
    norm_img = (
        _decode_image_from_gltf(gltf, bin_data, mat.get("normalTexture"))
        if include_normal
        else None
    )
    em_img = _decode_image_from_gltf(gltf, bin_data, mat.get("emissiveTexture"))
    em_factor = list(mat.get("emissiveFactor", [0.0, 0.0, 0.0]))
    has_em_factor = any(float(c) > 1e-4 for c in em_factor)

    is_textured = any(img is not None for img in (bc_img, mr_img, occ_img, norm_img, em_img))

    # Pour les surfaces transparentes (vitres, verres de phare) converties en opaques de loin :
    # on conserve une teinte sombre légèrement brillante crédible.
    alpha_mode = mat.get("alphaMode", "OPAQUE")
    if opaque_blend_darken and alpha_mode == "BLEND" and bc_img is None:
        alpha_orig = max(0.0, min(1.0, float(bc_factor[3])))
        gain = 0.14 if alpha_orig < 0.35 else (0.20 + 0.40 * alpha_orig)
        dark_r = 0.015 + bc_factor[0] * gain
        dark_g = 0.022 + bc_factor[1] * gain
        dark_b = 0.028 + bc_factor[2] * gain
        bc_factor = [min(0.25, dark_r), min(0.28, dark_g), min(0.32, dark_b), 1.0]
        roughness_factor = min(roughness_factor, 0.14)
        metallic_factor = max(metallic_factor, 0.20)

    if is_textured:
        ref = bc_img or norm_img or mr_img or em_img or occ_img
        assert ref is not None
        tw, th = ref.size
    else:
        tw = th = swatch_size

    # BaseColor RGBA
    if bc_img is not None:
        base_rgba = _tint_rgba_image(bc_img, bc_factor)
        if base_rgba.size != (tw, th):
            base_rgba = base_rgba.resize((tw, th), Image.Resampling.LANCZOS)
    else:
        r_b = linear_to_srgb_byte(bc_factor[0])
        g_b = linear_to_srgb_byte(bc_factor[1])
        b_b = linear_to_srgb_byte(bc_factor[2])
        a_b = max(0, min(255, int(round(bc_factor[3] * 255.0))))
        base_rgba = Image.new("RGBA", (tw, th), (r_b, g_b, b_b, a_b))

    if opaque_blend_darken and alpha_mode == "BLEND":
        r_c, g_c, b_c, _ = base_rgba.split()
        base_rgba = Image.merge("RGBA", (r_c, g_c, b_c, Image.new("L", base_rgba.size, 255)))

    # ORM RGB (R=occlusion, G=roughness, B=metallic)
    occ_chan = (
        occ_img.convert("RGB").resize((tw, th), Image.Resampling.BILINEAR).split()[0]
        if occ_img is not None
        else Image.new("L", (tw, th), 255)
    )
    if mr_img is not None:
        mr_rgb = mr_img.convert("RGB")
        if mr_rgb.size != (tw, th):
            mr_rgb = mr_rgb.resize((tw, th), Image.Resampling.BILINEAR)
        _, g_mr, b_mr = mr_rgb.split()
        rough_chan = (
            g_mr.point(lambda x: max(0, min(255, int(round(x * roughness_factor)))))
            if abs(roughness_factor - 1.0) > 1e-3
            else g_mr
        )
        metal_chan = (
            b_mr.point(lambda x: max(0, min(255, int(round(x * metallic_factor)))))
            if abs(metallic_factor - 1.0) > 1e-3
            else b_mr
        )
    else:
        rough_chan = Image.new("L", (tw, th), max(0, min(255, int(round(roughness_factor * 255.0)))))
        metal_chan = Image.new("L", (tw, th), max(0, min(255, int(round(metallic_factor * 255.0)))))
    orm_rgb = Image.merge("RGB", (occ_chan, rough_chan, metal_chan))

    # Normal RGB
    normal_rgb: Image.Image | None = None
    if norm_img is not None:
        normal_rgb = norm_img.convert("RGB")
        if normal_rgb.size != (tw, th):
            normal_rgb = normal_rgb.resize((tw, th), Image.Resampling.BILINEAR)

    # Emissive RGB
    emissive_rgb: Image.Image | None = None
    if em_img is not None:
        em_conv = em_img.convert("RGB")
        if em_conv.size != (tw, th):
            em_conv = em_conv.resize((tw, th), Image.Resampling.BILINEAR)
        if has_em_factor:
            er, eg, eb = em_conv.split()
            sr = linear_to_srgb_byte(em_factor[0]) / 255.0
            sg = linear_to_srgb_byte(em_factor[1]) / 255.0
            sb = linear_to_srgb_byte(em_factor[2]) / 255.0
            emissive_rgb = Image.merge(
                "RGB",
                (
                    er.point(lambda x: max(0, min(255, int(round(x * sr))))),
                    eg.point(lambda x: max(0, min(255, int(round(x * sg))))),
                    eb.point(lambda x: max(0, min(255, int(round(x * sb))))),
                ),
            )
        else:
            emissive_rgb = em_conv
    elif has_em_factor:
        emissive_rgb = Image.new(
            "RGB",
            (tw, th),
            (
                linear_to_srgb_byte(em_factor[0]),
                linear_to_srgb_byte(em_factor[1]),
                linear_to_srgb_byte(em_factor[2]),
            ),
        )

    return MaterialTile(
        mat_key=key,
        name=name,
        is_textured=is_textured,
        has_normal=normal_rgb is not None,
        has_emissive=emissive_rgb is not None,
        base_rgba=base_rgba,
        orm_rgb=orm_rgb,
        normal_rgb=normal_rgb,
        emissive_rgb=emissive_rgb,
        desired_w=tw,
        desired_h=th,
    )


def _try_shelf_pack(
    sizes: list[tuple[int, int, int]], atlas_size: int, pad: int
) -> dict[int, tuple[int, int, int, int]] | None:
    """Empaquetage par étagères triées par hauteur décroissante."""
    ordered = sorted(sizes, key=lambda item: (-item[2], -item[1], item[0]))
    placements: dict[int, tuple[int, int, int, int]] = {}
    cur_x = pad
    cur_y = pad
    row_h = 0
    for key, w, h in ordered:
        if w + 2 * pad > atlas_size or h + 2 * pad > atlas_size:
            return None
        if cur_x + w + pad > atlas_size:
            cur_x = pad
            cur_y += row_h + 2 * pad
            row_h = 0
        if cur_y + h + pad > atlas_size:
            return None
        placements[key] = (cur_x, cur_y, w, h)
        cur_x += w + 2 * pad
        if h > row_h:
            row_h = h
    return placements


def _paste_with_bleed(dst: Image.Image, tile: Image.Image, x: int, y: int, pad: int) -> None:
    """Colle une tuile et étend ses bords sur `pad` pixels pour éviter le bavure mipmap."""
    w, h = tile.size
    dst.paste(tile, (x, y))
    if pad <= 0:
        return
    top = tile.crop((0, 0, w, 1))
    bot = tile.crop((0, h - 1, w, h))
    left = tile.crop((0, 0, 1, h))
    right = tile.crop((w - 1, 0, w, h))
    for k in range(1, pad + 1):
        dst.paste(top, (x, y - k))
        dst.paste(bot, (x, y + h - 1 + k))
        dst.paste(left, (x - k, y))
        dst.paste(right, (x + w - 1 + k, y))
    tl = tile.getpixel((0, 0))
    tr = tile.getpixel((w - 1, 0))
    bl = tile.getpixel((0, h - 1))
    br = tile.getpixel((w - 1, h - 1))
    dst.paste(tl, (x - pad, y - pad, x, y))
    dst.paste(tr, (x + w, y - pad, x + w + pad, y))
    dst.paste(bl, (x - pad, y + h, x, y + h + pad))
    dst.paste(br, (x + w, y + h, x + w + pad, y + h + pad))


def _encode_image(img: Image.Image, need_alpha: bool, jpeg_quality: int) -> tuple[bytes, str]:
    buf = io.BytesIO()
    if need_alpha:
        img.convert("RGBA").save(buf, format="PNG", optimize=True)
        return buf.getvalue(), "image/png"
    img.convert("RGB").save(buf, format="JPEG", quality=jpeg_quality, optimize=True)
    return buf.getvalue(), "image/jpeg"


def build_atlas(
    tiles: list[MaterialTile],
    max_size: int = 2048,
    pad: int = 4,
    need_alpha: bool = False,
    include_normal: bool = True,
    jpeg_quality: int = 88,
) -> BuiltAtlas:
    """Empaquette les tuiles fournies dans un atlas carré et encode les cartes nécessaires."""
    if not tiles:
        raise ValueError("Impossible de construire un atlas sans matière.")

    has_any_textured = any(t.is_textured for t in tiles)
    if len(tiles) == 1:
        # Une seule matière dans le groupe : aucun voisin, pas de bordure nécessaire.
        pad = 0
        t0 = tiles[0]
        if t0.is_textured:
            tw = min(max_size, max(64, t0.desired_w))
            th = min(max_size, max(64, t0.desired_h))
            atlas_size = max(tw, th)
        else:
            atlas_size = 64
    elif not has_any_textured:
        # Uniquement des aplats : un petit atlas compact suffit largement.
        side = max(64, int(math.ceil(math.sqrt(len(tiles)))) * 32)
        pow2 = 64
        while pow2 < side and pow2 < max_size:
            pow2 *= 2
        atlas_size = min(max_size, pow2)
    else:
        atlas_size = max_size

    # Chercher la plus grande échelle (<= 1.0) qui empaquette toutes les tuiles dans atlas_size.
    lo, hi = 0.02, 1.0
    best_placements: dict[int, tuple[int, int, int, int]] | None = None

    def make_sizes(scale: float) -> list[tuple[int, int, int]]:
        out: list[tuple[int, int, int]] = []
        for t in tiles:
            if t.is_textured:
                w = max(16, min(atlas_size - 2 * pad, int(round(t.desired_w * scale))))
                h = max(16, min(atlas_size - 2 * pad, int(round(t.desired_h * scale))))
            else:
                sw = max(8, min(24, int(round(t.desired_w * max(0.5, scale)))))
                w = h = sw
            out.append((t.mat_key, w, h))
        return out

    best_placements = _try_shelf_pack(make_sizes(1.0), atlas_size, pad)
    if best_placements is None:
        for _ in range(18):
            mid = 0.5 * (lo + hi)
            cand = _try_shelf_pack(make_sizes(mid), atlas_size, pad)
            if cand is not None:
                best_placements = cand
                lo = mid
            else:
                hi = mid
    if best_placements is None:
        # Fallback ultra-compact garanti
        n = len(tiles)
        cols = max(1, int(math.ceil(math.sqrt(n))))
        cell = max(4, (atlas_size // cols) - 2 * pad)
        best_placements = {}
        for i, t in enumerate(tiles):
            r, c = divmod(i, cols)
            best_placements[t.mat_key] = (
                c * (cell + 2 * pad) + pad,
                r * (cell + 2 * pad) + pad,
                cell,
                cell,
            )

    # Réduire la hauteur/largeur à la plus petite puissance de 2 englobante si beaucoup d'espace libre
    used_w = max(x + w + pad for x, y, w, h in best_placements.values())
    used_h = max(y + h + pad for x, y, w, h in best_placements.values())
    final_w = 64
    while final_w < used_w and final_w < atlas_size:
        final_w *= 2
    final_h = 64
    while final_h < used_h and final_h < atlas_size:
        final_h *= 2
    final_w = min(atlas_size, final_w)
    final_h = min(atlas_size, final_h)

    want_normal = include_normal and any(t.has_normal for t in tiles)
    want_emissive = any(t.has_emissive for t in tiles)

    base_canvas = Image.new("RGBA", (final_w, final_h), (0, 0, 0, 0 if need_alpha else 255))
    orm_canvas = Image.new("RGB", (final_w, final_h), (255, 200, 0))
    norm_canvas = Image.new("RGB", (final_w, final_h), (128, 128, 255)) if want_normal else None
    em_canvas = Image.new("RGB", (final_w, final_h), (0, 0, 0)) if want_emissive else None

    packed: dict[int, PackedTile] = {}
    for t in tiles:
        x, y, w, h = best_placements[t.mat_key]
        b_tile = t.base_rgba if t.base_rgba.size == (w, h) else t.base_rgba.resize((w, h), Image.Resampling.LANCZOS)
        _paste_with_bleed(base_canvas, b_tile, x, y, pad)

        o_tile = t.orm_rgb if t.orm_rgb.size == (w, h) else t.orm_rgb.resize((w, h), Image.Resampling.BILINEAR)
        _paste_with_bleed(orm_canvas, o_tile, x, y, pad)

        if norm_canvas is not None:
            if t.normal_rgb is not None:
                n_tile = (
                    t.normal_rgb
                    if t.normal_rgb.size == (w, h)
                    else t.normal_rgb.resize((w, h), Image.Resampling.BILINEAR)
                )
            else:
                n_tile = Image.new("RGB", (w, h), (128, 128, 255))
            _paste_with_bleed(norm_canvas, n_tile, x, y, pad)

        if em_canvas is not None:
            if t.emissive_rgb is not None:
                e_tile = (
                    t.emissive_rgb
                    if t.emissive_rgb.size == (w, h)
                    else t.emissive_rgb.resize((w, h), Image.Resampling.BILINEAR)
                )
            else:
                e_tile = Image.new("RGB", (w, h), (0, 0, 0))
            _paste_with_bleed(em_canvas, e_tile, x, y, pad)

        packed[t.mat_key] = PackedTile(
            mat_key=t.mat_key,
            is_textured=t.is_textured,
            x=x,
            y=y,
            w=w,
            h=h,
            atlas_w=final_w,
            atlas_h=final_h,
        )

    base_bytes, base_mime = _encode_image(base_canvas, need_alpha=need_alpha, jpeg_quality=jpeg_quality)
    orm_bytes, orm_mime = _encode_image(orm_canvas, need_alpha=False, jpeg_quality=jpeg_quality)
    norm_bytes: bytes | None = None
    norm_mime: str | None = None
    if norm_canvas is not None:
        norm_bytes, norm_mime = _encode_image(norm_canvas, need_alpha=False, jpeg_quality=jpeg_quality)
    em_bytes: bytes | None = None
    em_mime: str | None = None
    if em_canvas is not None:
        em_bytes, em_mime = _encode_image(em_canvas, need_alpha=False, jpeg_quality=jpeg_quality)

    return BuiltAtlas(
        width=final_w,
        height=final_h,
        tiles=packed,
        base_bytes=base_bytes,
        base_mime=base_mime,
        orm_bytes=orm_bytes,
        orm_mime=orm_mime,
        normal_bytes=norm_bytes,
        normal_mime=norm_mime,
        emissive_bytes=em_bytes,
        emissive_mime=em_mime,
    )
