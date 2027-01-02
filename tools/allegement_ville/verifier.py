#!/usr/bin/env python3
"""Vérifie les mesures et captures avant/après d'allègement du décor d'Akwa (T-223).

Contrôle :
- la structure et la cohérence de `mesures.json` (rendu GPU réel, groupes, parcours 20 vues) ;
- la réduction effective des appels de dessin et des surfaces d'ombre du décor ;
- la fidélité visuelle des paires PNG `avant_*` / `apres_*` (MAE, RMSE, PSNR, part de pixels
  écartés > 5/255 et > 15/255) ;
- la production de planches comparatives `planche_*.jpg` (Avant | Après | Écart ×8).
"""

from __future__ import annotations

import argparse
import json
import math
import sys
from pathlib import Path
from typing import Any

from PIL import Image, ImageChops, ImageDraw, ImageFont

GROUPES_ATTENDUS = (
    "facades",
    "sol",
    "etals",
    "arbres",
    "cables",
    "pietons",
    "vehicules",
)

SEUIL_MAE_BASSE_MAX = 5.0
SEUIL_PSNR_BASSE_MIN = 28.0
SEUIL_MAE_MOYENNE_MAX = 30.0  # Inclut la dérive temporelle SDFGI mesurée sur le témoin inchangé


def comparer_images(chemin_avant: Path, chemin_apres: Path) -> dict[str, Any]:
    """Calcule les écarts pixel à pixel entre deux captures RGB de même taille."""
    with Image.open(chemin_avant) as im_a, Image.open(chemin_apres) as im_b:
        a = im_a.convert("RGB")
        b = im_b.convert("RGB")
        if a.size != b.size:
            raise ValueError(
                f"Tailles incompatibles : {chemin_avant.name} {a.size} != {chemin_apres.name} {b.size}"
            )
        diff = ImageChops.difference(a, b)
        raw = diff.tobytes()
        n_pixels = a.size[0] * a.size[1]
        n_vals = n_pixels * 3
        sum_abs = sum(raw)
        sum_sq = sum(v * v for v in raw)
        max_diff = max(raw) if raw else 0

        gt5 = 0
        gt15 = 0
        for i in range(0, n_vals, 3):
            m = raw[i]
            if raw[i + 1] > m:
                m = raw[i + 1]
            if raw[i + 2] > m:
                m = raw[i + 2]
            if m > 5:
                gt5 += 1
                if m > 15:
                    gt15 += 1

        mae = sum_abs / n_vals if n_vals else 0.0
        rmse = math.sqrt(sum_sq / n_vals) if n_vals else 0.0
        psnr = 99.99 if rmse == 0.0 else 20.0 * math.log10(255.0 / rmse)
        return {
            "largeur": a.size[0],
            "hauteur": a.size[1],
            "mae_255": round(mae, 4),
            "rmse_255": round(rmse, 4),
            "psnr_db": round(psnr, 2),
            "max_diff": int(max_diff),
            "pct_gt_5": round(100.0 * gt5 / n_pixels, 3) if n_pixels else 0.0,
            "pct_gt_15": round(100.0 * gt15 / n_pixels, 3) if n_pixels else 0.0,
        }


def creer_planche(
    chemin_avant: Path,
    chemin_apres: Path,
    chemin_sortie: Path,
    titre: str,
    info_avant: str,
    info_apres: str,
    stats: dict[str, Any],
    largeur_vignette: int = 560,
) -> None:
    """Assemble une planche 3 volets (Avant | Après | Écart amplifié ×8) en JPEG."""
    with Image.open(chemin_avant) as im_a, Image.open(chemin_apres) as im_b:
        a = im_a.convert("RGB")
        b = im_b.convert("RGB")
        diff = ImageChops.difference(a, b)
        diff_amp = diff.point(lambda p: min(255, p * 8))

        ratio = largeur_vignette / float(a.size[0])
        h_v = max(1, int(round(a.size[1] * ratio)))
        va = a.resize((largeur_vignette, h_v), Image.Resampling.LANCZOS)
        vb = b.resize((largeur_vignette, h_v), Image.Resampling.LANCZOS)
        vd = diff_amp.resize((largeur_vignette, h_v), Image.Resampling.LANCZOS)

        marge = 14
        bandeau = 54
        pied = 32
        w_tot = largeur_vignette * 3 + marge * 4
        h_tot = bandeau + h_v + pied + marge * 2
        planche = Image.new("RGB", (w_tot, h_tot), (22, 26, 28))
        draw = ImageDraw.Draw(planche)
        font = ImageFont.load_default()

        draw.text((marge, 12), titre, fill=(242, 236, 214), font=font)
        info_diff = (
            f"Ecart x8 - MAE {stats['mae_255']:.2f}/255 | "
            f"PSNR {stats['psnr_db']:.1f} dB | >15/255: {stats['pct_gt_15']:.2f}%"
        )
        draw.text((marge, 32), f"AVANT : {info_avant}", fill=(205, 224, 215), font=font)

        xs = [marge, marge * 2 + largeur_vignette, marge * 3 + largeur_vignette * 2]
        planche.paste(va, (xs[0], bandeau))
        planche.paste(vb, (xs[1], bandeau))
        planche.paste(vd, (xs[2], bandeau))

        y_lbl = bandeau + h_v + 10
        draw.text((xs[0], y_lbl), f"AVANT - {info_avant}", fill=(235, 228, 200), font=font)
        draw.text((xs[1], y_lbl), f"APRES - {info_apres}", fill=(175, 236, 190), font=font)
        draw.text((xs[2], y_lbl), info_diff, fill=(240, 196, 150), font=font)

        planche.save(chemin_sortie, format="JPEG", quality=88, optimize=True)


def verifier_dossier(
    dossier: Path,
    generer_planches: bool = True,
    seuil_mae_basse: float = SEUIL_MAE_BASSE_MAX,
    seuil_psnr_basse: float = SEUIL_PSNR_BASSE_MIN,
    seuil_mae_moyenne: float = SEUIL_MAE_MOYENNE_MAX,
) -> tuple[bool, dict[str, Any]]:
    """Valide mesures.json et toutes les paires avant/après dans `dossier`."""
    erreurs: list[str] = []
    json_path = dossier / "mesures.json"
    if not json_path.is_file():
        return False, {"ok": False, "erreurs": [f"Fichier introuvable : {json_path}"]}

    data = json.loads(json_path.read_text(encoding="utf-8"))
    env = data.get("environnement", {})
    if env.get("headless", True):
        erreurs.append("Mesures exécutées en mode headless : rendu GPU matériel requis.")

    inv_avant = data.get("inventaire_avant", {})
    inv_apres = data.get("inventaire_apres", {})
    for g in GROUPES_ATTENDUS:
        if g not in inv_avant:
            erreurs.append(f"Groupe manquant dans inventaire_avant : {g}")
        if g not in inv_apres:
            erreurs.append(f"Groupe manquant dans inventaire_apres : {g}")

    # Vérifier la réduction des surfaces d'ombre du décor (façades + sol + arbres + câbles)
    decor_groups = ("facades", "sol", "arbres", "cables")
    sh_avant = sum(int(inv_avant.get(g, {}).get("surfaces_ombre", 0)) for g in decor_groups)
    sh_apres = sum(int(inv_apres.get(g, {}).get("surfaces_ombre", 0)) for g in decor_groups)
    col_avant = sum(int(inv_avant.get(g, {}).get("surfaces_couleur", 0)) for g in decor_groups)
    col_apres = sum(int(inv_apres.get(g, {}).get("surfaces_couleur", 0)) for g in decor_groups)
    if sh_avant <= 0 or sh_apres >= sh_avant:
        erreurs.append(f"Surfaces d'ombre du décor non réduites : {sh_avant} -> {sh_apres}")
    if col_avant <= 0 or col_apres >= col_avant:
        erreurs.append(f"Surfaces couleur du décor non réduites : {col_avant} -> {col_apres}")

    # Vérifier les parcours 20 vues
    parcours = data.get("parcours_20_vues", {})
    parcours_resume: dict[str, Any] = {}
    for qualite in ("Basse", "Moyenne"):
        bloc = parcours.get(qualite)
        if not isinstance(bloc, dict) or "avant" not in bloc or "apres" not in bloc:
            erreurs.append(f"Parcours 20 vues incomplet pour {qualite}")
            continue
        av = bloc["avant"]
        ap = bloc["apres"]
        if int(av.get("nombre_vues", 0)) != 20 or int(ap.get("nombre_vues", 0)) != 20:
            erreurs.append(f"Nombre de vues != 20 pour {qualite}")
        if float(ap.get("appels_moy", 0.0)) >= float(av.get("appels_moy", 0.0)):
            erreurs.append(
                f"Appels moyens non réduits sur 20 vues ({qualite}) : "
                f"{av.get('appels_moy')} -> {ap.get('appels_moy')}"
            )
        gain_pct = (
            100.0 * (float(av["appels_moy"]) - float(ap["appels_moy"])) / float(av["appels_moy"])
            if float(av["appels_moy"]) > 0
            else 0.0
        )
        parcours_resume[qualite] = {
            "appels_avant": av["appels_moy"],
            "appels_apres": ap["appels_moy"],
            "gain_appels_pct": round(gain_pct, 1),
            "rs_cpu_avant_ms": av["rs_cpu_moy_ms"],
            "rs_cpu_apres_ms": ap["rs_cpu_moy_ms"],
            "gpu_avant_ms": av["gpu_moy_ms"],
            "gpu_apres_ms": ap["gpu_moy_ms"],
        }

    # Vérifier chaque paire de captures PNG avant / après
    comp = data.get("comparaison_vues", {})
    avant_vues = comp.get("avant", {})
    apres_vues = comp.get("apres", {})
    paires_stats: dict[str, Any] = {}
    planches: list[str] = []

    # Mesurer le plancher de bruit du moteur sur les témoins inchangés (FSR2 / SDFGI)
    temoins_stats: dict[str, Any] = {}
    temoins = data.get("temoins", {})
    for qualite, nom_temoin in temoins.items():
        v_av = avant_vues.get(qualite, {}).get("trottoir_droit_jour")
        if v_av:
            f_av = dossier / str(v_av.get("capture", ""))
            f_tm = dossier / str(nom_temoin)
            if f_av.is_file() and f_tm.is_file():
                temoins_stats[qualite] = comparer_images(f_av, f_tm)

    for qualite, vues_av in avant_vues.items():
        vues_ap = apres_vues.get(qualite, {})
        for vue_id, m_av in vues_av.items():
            if vue_id not in vues_ap:
                erreurs.append(f"Vue après manquante : {qualite}/{vue_id}")
                continue
            m_ap = vues_ap[vue_id]
            f_av = dossier / str(m_av.get("capture", ""))
            f_ap = dossier / str(m_ap.get("capture", ""))
            if not f_av.is_file() or not f_ap.is_file():
                erreurs.append(f"Capture manquante pour {qualite}/{vue_id} : {f_av.name} / {f_ap.name}")
                continue
            if int(m_ap.get("appels", 0)) >= int(m_av.get("appels", 0)):
                erreurs.append(
                    f"Appels non réduits pour {qualite}/{vue_id} : {m_av.get('appels')} -> {m_ap.get('appels')}"
                )
            st = comparer_images(f_av, f_ap)
            cle = f"{qualite}/{vue_id}"
            paires_stats[cle] = st
            if qualite == "Basse":
                if st["mae_255"] > seuil_mae_basse:
                    erreurs.append(f"MAE trop élevée ({cle}) : {st['mae_255']} > {seuil_mae_basse}")
                if st["psnr_db"] < seuil_psnr_basse:
                    erreurs.append(f"PSNR trop faible ({cle}) : {st['psnr_db']} < {seuil_psnr_basse}")
            else:
                if st["mae_255"] > seuil_mae_moyenne:
                    erreurs.append(f"MAE trop élevée ({cle}) : {st['mae_255']} > {seuil_mae_moyenne}")

            if generer_planches:
                out_jpg = dossier / f"planche_{qualite.lower()}_{vue_id}.jpg"
                info_av = (
                    f"{m_av['appels']} appels | {m_av['triangles']} tris | "
                    f"CPU {m_av['rs_cpu_ms']:.2f} ms | GPU {m_av['gpu_ms']:.2f} ms"
                )
                delta_appels = 100.0 * (m_ap["appels"] - m_av["appels"]) / max(1, m_av["appels"])
                info_ap = (
                    f"{m_ap['appels']} appels ({delta_appels:+.1f}%) | {m_ap['triangles']} tris | "
                    f"CPU {m_ap['rs_cpu_ms']:.2f} ms | GPU {m_ap['gpu_ms']:.2f} ms"
                )
                creer_planche(
                    f_av,
                    f_ap,
                    out_jpg,
                    f"Akwa - {qualite} - {vue_id} ({env.get('gpu', 'GPU')}, {env.get('resolution', '')})",
                    info_av,
                    info_ap,
                    st,
                )
                planches.append(out_jpg.name)

    resultat = {
        "ok": len(erreurs) == 0,
        "erreurs": erreurs,
        "decor_surfaces_couleur": {"avant": col_avant, "apres": col_apres},
        "decor_surfaces_ombre": {"avant": sh_avant, "apres": sh_apres},
        "parcours_20_vues": parcours_resume,
        "temoins_bruit_rendu": temoins_stats,
        "fidelite_visuelle": paires_stats,
        "planches": planches,
    }
    return len(erreurs) == 0, resultat


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Vérification des mesures et captures T-223")
    parser.add_argument(
        "--dossier",
        type=Path,
        default=Path(__file__).resolve().parent,
        help="Dossier contenant mesures.json et les captures avant_/apres_*.png",
    )
    parser.add_argument("--sans-planches", action="store_true", help="Ne pas générer les planches JPEG")
    args = parser.parse_args(argv)

    ok, res = verifier_dossier(args.dossier, generer_planches=not args.sans_planches)
    out_verif = args.dossier / "verification.json"
    out_verif.write_text(json.dumps(res, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

    print(json.dumps(res, indent=2, ensure_ascii=False))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
