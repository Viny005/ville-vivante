"""Validation, synthèse Markdown et comparaison de rapports de performances.

Outil autonome (bibliothèque standard uniquement) associé à
``prototypes/ville_3d/mesure_performances.gd``.
"""

from __future__ import annotations

import argparse
import json
import math
import sys
from pathlib import Path
from typing import Any

SCHEMA_VERSION_ATTENDUE = 1
CHAMPS_STATS = ("min", "moyenne", "p50", "p95", "p99", "max")
VALEUR_NON_MESURE = "non mesuré"
ECHANTILLONS_CPU_MIN = 2
VERDICTS_GPU_VALIDES = {"OK_60FPS", "OK_30FPS", "HORS_CIBLE", "NON_MESURE_HEADLESS", "NON_MESURE_LOGICIEL"}


def _est_nombre_fini(valeur: Any) -> bool:
    return isinstance(valeur, (int, float)) and not isinstance(valeur, bool) and math.isfinite(float(valeur))


def _valider_stats(
    bloc: Any,
    nom: str,
    erreurs: list[str],
    *,
    autoriser_non_mesure: bool = False,
) -> None:
    if not isinstance(bloc, dict):
        erreurs.append(f"{nom} doit être un objet.")
        return
    ech = bloc.get("echantillons")
    if not isinstance(ech, int) or isinstance(ech, bool):
        erreurs.append(f"{nom}.echantillons doit être un entier.")
        return
    if autoriser_non_mesure:
        if ech < 0:
            erreurs.append(f"{nom}.echantillons doit être un entier >= 0.")
            return
        if ech < ECHANTILLONS_CPU_MIN:
            for cle in CHAMPS_STATS:
                if bloc.get(cle) != VALEUR_NON_MESURE:
                    erreurs.append(
                        f"{nom}.{cle} doit être {VALEUR_NON_MESURE!r} avec moins de {ECHANTILLONS_CPU_MIN} relevés renouvelés."
                    )
            return
    elif ech < 1:
        erreurs.append(f"{nom}.echantillons doit être un entier >= 1.")

    valeurs: dict[str, float] = {}
    for cle in CHAMPS_STATS:
        val = bloc.get(cle)
        if not _est_nombre_fini(val) or float(val) < 0.0:
            erreurs.append(f"{nom}.{cle} doit être un nombre fini >= 0.")
        else:
            valeurs[cle] = float(val)
    if len(valeurs) == len(CHAMPS_STATS):
        tol = 0.002
        chaine = ("min", "p50", "p95", "p99", "max")
        for gauche, droite in zip(chaine, chaine[1:]):
            if valeurs[gauche] > valeurs[droite] + tol:
                erreurs.append(f"{nom} non monotone : {gauche} ({valeurs[gauche]}) > {droite} ({valeurs[droite]}).")
        if valeurs["moyenne"] + tol < valeurs["min"] or valeurs["moyenne"] - tol > valeurs["max"]:
            erreurs.append(f"{nom}.moyenne hors de [min, max].")


def valider_rapport(rapport: Any) -> list[str]:
    """Vérifie la structure et la cohérence d'un rapport JSON de performances."""
    erreurs: list[str] = []
    if not isinstance(rapport, dict):
        return ["Le rapport doit être un objet JSON."]

    if rapport.get("schema_version") != SCHEMA_VERSION_ATTENDUE:
        erreurs.append(f"schema_version attendue : {SCHEMA_VERSION_ATTENDUE}, reçue : {rapport.get('schema_version')!r}.")

    for cle in ("horodatage_utc", "scene"):
        if not isinstance(rapport.get(cle), str) or not rapport[cle].strip():
            erreurs.append(f"Champ texte requis manquant : {cle}.")

    if not _est_nombre_fini(rapport.get("demarrage_ms")) or float(rapport["demarrage_ms"]) < 0.0:
        erreurs.append("demarrage_ms doit être un nombre fini >= 0.")

    for cle in ("orphelins_debut", "orphelins_fin"):
        val = rapport.get(cle)
        if not isinstance(val, int) or isinstance(val, bool) or val < 0:
            erreurs.append(f"{cle} doit être un entier >= 0.")

    env = rapport.get("environnement")
    if not isinstance(env, dict):
        erreurs.append("environnement doit être un objet.")
    else:
        for cle in ("godot_version", "os", "display_driver", "rendering_method"):
            if not isinstance(env.get(cle), str):
                erreurs.append(f"environnement.{cle} doit être une chaîne.")
        for cle in ("headless", "rendu_valide_gpu"):
            if not isinstance(env.get(cle), bool):
                erreurs.append(f"environnement.{cle} doit être un booléen.")
        if env.get("headless") is True and env.get("rendu_valide_gpu") is True:
            erreurs.append("Incohérence : un rapport headless ne peut pas avoir rendu_valide_gpu=true.")
        res = env.get("resolution")
        if (
            not isinstance(res, list)
            or len(res) != 2
            or not all(isinstance(v, int) and not isinstance(v, bool) and v >= 0 for v in res)
        ):
            erreurs.append("environnement.resolution doit être une liste de deux entiers >= 0.")

    verdict = rapport.get("verdict")
    if not isinstance(verdict, dict):
        erreurs.append("verdict doit être un objet.")
    else:
        for cle in ("demarrage", "memoire_pic"):
            if verdict.get(cle) not in {"OK", "HORS_CIBLE"}:
                erreurs.append(f"verdict.{cle} invalide : {verdict.get(cle)!r}.")
        for cle in ("pire_frame_p95_ms", "pic_memoire_mo"):
            if not _est_nombre_fini(verdict.get(cle)) or float(verdict[cle]) < 0.0:
                erreurs.append(f"verdict.{cle} doit être un nombre fini >= 0.")
        fgpu = verdict.get("fluidite_gpu")
        if fgpu not in VERDICTS_GPU_VALIDES:
            erreurs.append(f"verdict.fluidite_gpu invalide : {fgpu!r}.")
        elif isinstance(env, dict):
            if env.get("headless") is True and fgpu != "NON_MESURE_HEADLESS":
                erreurs.append("Incohérence : un rapport headless doit avoir verdict.fluidite_gpu='NON_MESURE_HEADLESS'.")
            elif env.get("headless") is False and env.get("rendu_valide_gpu") is False and fgpu != "NON_MESURE_LOGICIEL":
                erreurs.append("Incohérence : un rapport en rendu logiciel doit avoir verdict.fluidite_gpu='NON_MESURE_LOGICIEL'.")
            elif env.get("rendu_valide_gpu") is True and fgpu not in {"OK_60FPS", "OK_30FPS", "HORS_CIBLE"}:
                erreurs.append("Incohérence : un rapport GPU valide doit avoir un verdict chiffré (OK_60FPS, OK_30FPS ou HORS_CIBLE).")

    if not isinstance(rapport.get("avertissements"), list):
        erreurs.append("avertissements doit être une liste.")

    mesures = rapport.get("mesures")
    if not isinstance(mesures, list) or not mesures:
        erreurs.append("mesures doit être une liste non vide.")
    else:
        vus: set[tuple[int, str]] = set()
        for idx, m in enumerate(mesures):
            prefixe = f"mesures[{idx}]"
            if not isinstance(m, dict):
                erreurs.append(f"{prefixe} doit être un objet.")
                continue
            for cle in ("scenario", "qualite_nom", "meteo", "heure_virtuelle"):
                if not isinstance(m.get(cle), str) or not m[cle].strip():
                    erreurs.append(f"{prefixe}.{cle} requis.")
            q = m.get("qualite")
            if not isinstance(q, int) or isinstance(q, bool) or not (0 <= q <= 3):
                erreurs.append(f"{prefixe}.qualite doit être un entier entre 0 et 3.")
            elif isinstance(m.get("scenario"), str) and m["scenario"].strip():
                cle_mesure = (q, m["scenario"])
                if cle_mesure in vus:
                    erreurs.append(f"{prefixe} duplique le couple (qualite={q}, scenario={m['scenario']!r}).")
                vus.add(cle_mesure)
            tm = m.get("trames_mesurees")
            if not isinstance(tm, int) or isinstance(tm, bool) or tm < 1:
                erreurs.append(f"{prefixe}.trames_mesurees doit être un entier >= 1.")
            for cle in ("duree_reelle_s", "fps_moyen", "fps_1_pourcent_bas"):
                if not _est_nombre_fini(m.get(cle)) or float(m[cle]) < 0.0:
                    erreurs.append(f"{prefixe}.{cle} doit être un nombre fini >= 0.")
            _valider_stats(m.get("frame_ms"), f"{prefixe}.frame_ms", erreurs)
            _valider_stats(m.get("cpu_process_ms"), f"{prefixe}.cpu_process_ms", erreurs, autoriser_non_mesure=True)
            _valider_stats(m.get("cpu_physics_ms"), f"{prefixe}.cpu_physics_ms", erreurs, autoriser_non_mesure=True)
            if isinstance(tm, int) and not isinstance(tm, bool) and tm >= 1:
                for cle_cpu in ("cpu_process_ms", "cpu_physics_ms"):
                    bloc_cpu = m.get(cle_cpu)
                    if isinstance(bloc_cpu, dict):
                        ech_cpu = bloc_cpu.get("echantillons")
                        if isinstance(ech_cpu, int) and not isinstance(ech_cpu, bool) and ech_cpu > tm:
                            erreurs.append(f"{prefixe}.{cle_cpu}.echantillons ({ech_cpu}) dépasse trames_mesurees ({tm}).")

            rendu = m.get("rendu")
            if not isinstance(rendu, dict):
                erreurs.append(f"{prefixe}.rendu doit être un objet.")
            else:
                for cle in ("appels_dessin_moyen", "appels_dessin_max", "primitives_moyen", "primitives_max"):
                    if not _est_nombre_fini(rendu.get(cle)) or float(rendu[cle]) < 0.0:
                        erreurs.append(f"{prefixe}.rendu.{cle} invalide.")

            mem = m.get("memoire")
            if not isinstance(mem, dict):
                erreurs.append(f"{prefixe}.memoire doit être un objet.")
            else:
                for cle in ("statique_moyenne_mo", "statique_max_mo", "pic_max_mo", "video_max_mo"):
                    if not _est_nombre_fini(mem.get(cle)) or float(mem[cle]) < 0.0:
                        erreurs.append(f"{prefixe}.memoire.{cle} invalide.")

    return erreurs


def charger_rapport(chemin: str | Path) -> dict[str, Any]:
    contenu = json.loads(Path(chemin).read_text(encoding="utf-8"))
    erreurs = valider_rapport(contenu)
    if erreurs:
        raise ValueError("Rapport invalide :\n- " + "\n- ".join(erreurs))
    return contenu


def _formater_cpu_cellule(bloc: dict[str, Any], cle: str = "p95") -> str:
    val = bloc.get(cle)
    if val == VALEUR_NON_MESURE:
        return VALEUR_NON_MESURE
    return f"{float(val):.2f}"


def formater_markdown(rapport: dict[str, Any]) -> str:
    env = rapport["environnement"]
    verdict = rapport["verdict"]
    gpu_valide = bool(env["rendu_valide_gpu"])
    gpu_label = env.get("gpu_nom") or "(aucun adaptateur GPU)"
    res = env["resolution"]
    lignes = [
        "# Rapport de performances — Ville Vivante",
        "",
        f"- **Date (UTC)** : {rapport['horodatage_utc']}",
        f"- **Scène** : `{rapport['scene']}`",
        f"- **Godot** : `{env['godot_version']}` · **OS** : `{env['os']}` · **Rendu** : `{env['rendering_method']}`",
        f"- **Pilote d'affichage** : `{env['display_driver']}` (`headless={env['headless']}`, `rendu_valide_gpu={gpu_valide}`)",
        f"- **GPU** : {gpu_label} · **CPU** : {env.get('cpu_nom', '') or 'inconnu'} ({env.get('cpu_coeurs', 0)} cœurs)",
        f"- **Résolution** : {res[0]}×{res[1]} · **Profil F2** : `{env.get('profil_f2_source', 'inconnu')}`",
        f"- **Démarrage scène** : {rapport['demarrage_ms']:.1f} ms (`{verdict['demarrage']}`)",
        f"- **Mémoire pic** : {verdict['pic_memoire_mo']:.1f} Mo (`{verdict['memoire_pic']}`) · **Nœuds orphelins** : {rapport['orphelins_debut']} → {rapport['orphelins_fin']}",
        f"- **Verdict fluidité GPU** : `{verdict['fluidite_gpu']}` (pire p95 : {verdict['pire_frame_p95_ms']:.2f} ms)",
        "",
    ]
    if not gpu_valide:
        lignes.append(
            "> **Attention** : mesure hors GPU réel (mode headless ou sans carte graphique). "
            "Les temps ci-dessous reflètent la simulation CPU et la mémoire, pas les images par seconde sur carte graphique."
        )
        lignes.append("")

    lignes.extend([
        "| Qualité F2 | Scénario | Trames | p50 (ms) | p95 (ms) | p99 (ms) | CPU proc p95 (ms) | CPU phys p95 (ms) | FPS moy. | FPS 1 % bas | Draw max | Mémoire pic (Mo) |",
        "|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|",
    ])
    for m in rapport["mesures"]:
        fms = m["frame_ms"]
        lignes.append(
            f"| {m['qualite_nom']} | `{m['scenario']}` | {m['trames_mesurees']} "
            f"| {fms['p50']:.2f} | {fms['p95']:.2f} | {fms['p99']:.2f} "
            f"| {_formater_cpu_cellule(m['cpu_process_ms'])} | {_formater_cpu_cellule(m['cpu_physics_ms'])} "
            f"| {m['fps_moyen']:.1f} | {m['fps_1_pourcent_bas']:.1f} "
            f"| {int(m['rendu']['appels_dessin_max'])} | {m['memoire']['pic_max_mo']:.1f} |"
        )

    if rapport["avertissements"]:
        lignes.append("")
        lignes.append("## Avertissements")
        for msg in rapport["avertissements"]:
            lignes.append(f"- {msg}")

    return "\n".join(lignes) + "\n"


def _variation_pct(avant: float, apres: float) -> float | None:
    if avant <= 0.0:
        return None
    return round(((apres - avant) / avant) * 100.0, 2)


def comparer_rapports(
    base: dict[str, Any],
    nouveau: dict[str, Any],
    *,
    seuil_p95_pct: float = 15.0,
    seuil_p95_ms: float = 0.5,
    seuil_mem_pct: float = 15.0,
    seuil_draw_pct: float = 10.0,
    forcer_mixte: bool = False,
) -> dict[str, Any]:
    """Compare deux rapports validés et signale les régressions au-delà des seuils."""
    mode_base = (bool(base["environnement"]["headless"]), bool(base["environnement"]["rendu_valide_gpu"]))
    mode_nouveau = (bool(nouveau["environnement"]["headless"]), bool(nouveau["environnement"]["rendu_valide_gpu"]))
    if not forcer_mixte and mode_base != mode_nouveau:
        raise ValueError(
            "Comparaison refusée entre deux modes d'exécution incompatibles (GPU réel, rendu logiciel ou headless). "
            "Relancer dans les mêmes conditions ou passer --forcer-mixte."
        )

    index_base = {(m["qualite"], m["scenario"]): m for m in base["mesures"]}
    index_nouveau = {(m["qualite"], m["scenario"]): m for m in nouveau["mesures"]}
    cles_communes = [cle for cle in index_base if cle in index_nouveau]
    if not cles_communes:
        raise ValueError("Aucun couple (qualité, scénario) commun entre les deux rapports.")

    regressions: list[str] = []
    details: list[dict[str, Any]] = []

    for cle in cles_communes:
        b = index_base[cle]
        n = index_nouveau[cle]
        p95_b = float(b["frame_ms"]["p95"])
        p95_n = float(n["frame_ms"]["p95"])
        p95_pct = _variation_pct(p95_b, p95_n)

        mem_b = float(b["memoire"]["pic_max_mo"])
        mem_n = float(n["memoire"]["pic_max_mo"])
        mem_pct = _variation_pct(mem_b, mem_n)

        draw_b = float(b["rendu"]["appels_dessin_max"])
        draw_n = float(n["rendu"]["appels_dessin_max"])
        draw_pct = _variation_pct(draw_b, draw_n)

        etiquette = f"{n['qualite_nom']}/{n['scenario']}"
        if p95_pct is not None and p95_pct > seuil_p95_pct and (p95_n - p95_b) >= seuil_p95_ms:
            regressions.append(f"{etiquette} : p95 {p95_b:.2f} -> {p95_n:.2f} ms (+{p95_pct:.1f} %)")
        if mem_pct is not None and mem_pct > seuil_mem_pct:
            regressions.append(f"{etiquette} : mémoire pic {mem_b:.1f} -> {mem_n:.1f} Mo (+{mem_pct:.1f} %)")
        if draw_pct is not None and draw_pct > seuil_draw_pct:
            regressions.append(f"{etiquette} : appels de dessin {int(draw_b)} -> {int(draw_n)} (+{draw_pct:.1f} %)")

        details.append({
            "qualite": n["qualite"],
            "qualite_nom": n["qualite_nom"],
            "scenario": n["scenario"],
            "p95_base_ms": p95_b,
            "p95_nouveau_ms": p95_n,
            "p95_delta_pct": p95_pct,
            "mem_base_mo": mem_b,
            "mem_nouveau_mo": mem_n,
            "mem_delta_pct": mem_pct,
            "draw_base": int(draw_b),
            "draw_nouveau": int(draw_n),
            "draw_delta_pct": draw_pct,
        })

    orphelins_delta_base = int(base["orphelins_fin"]) - int(base["orphelins_debut"])
    orphelins_delta_nouveau = int(nouveau["orphelins_fin"]) - int(nouveau["orphelins_debut"])
    if orphelins_delta_nouveau > max(0, orphelins_delta_base):
        regressions.append(
            f"Fuite de nœuds orphelins : +{orphelins_delta_nouveau} (base : +{orphelins_delta_base})"
        )

    return {
        "ok": not regressions,
        "regressions": regressions,
        "details": details,
        "demarrage_base_ms": float(base["demarrage_ms"]),
        "demarrage_nouveau_ms": float(nouveau["demarrage_ms"]),
        "demarrage_delta_pct": _variation_pct(float(base["demarrage_ms"]), float(nouveau["demarrage_ms"])),
    }


def formater_comparaison(resultat: dict[str, Any]) -> str:
    statut = "OK (aucune régression au-delà des seuils)" if resultat["ok"] else "RÉGRESSION DÉTECTÉE"
    lignes = [
        f"# Comparaison de performances — {statut}",
        "",
        f"- **Démarrage** : {resultat['demarrage_base_ms']:.1f} ms → {resultat['demarrage_nouveau_ms']:.1f} ms"
        + (f" ({resultat['demarrage_delta_pct']:+.1f} %)" if resultat["demarrage_delta_pct"] is not None else ""),
        "",
        "| Qualité | Scénario | p95 base (ms) | p95 nouveau (ms) | Δ p95 | Mémoire pic (Mo) | Draw max |",
        "|---|---|---:|---:|---:|---:|---:|",
    ]
    for d in resultat["details"]:
        dp95 = f"{d['p95_delta_pct']:+.1f} %" if d["p95_delta_pct"] is not None else "n/a"
        lignes.append(
            f"| {d['qualite_nom']} | `{d['scenario']}` | {d['p95_base_ms']:.2f} | {d['p95_nouveau_ms']:.2f} "
            f"| {dp95} | {d['mem_base_mo']:.1f} → {d['mem_nouveau_mo']:.1f} | {d['draw_base']} → {d['draw_nouveau']} |"
        )
    if resultat["regressions"]:
        lignes.append("")
        lignes.append("## Régressions")
        for r in resultat["regressions"]:
            lignes.append(f"- {r}")
    return "\n".join(lignes) + "\n"


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Valide, résume ou compare les rapports JSON de mesure_performances.gd."
    )
    parser.add_argument("rapport", help="Chemin du rapport JSON (ou rapport de base avec --comparer).")
    parser.add_argument("--comparer", metavar="NOUVEAU_JSON", help="Compare avec un second rapport JSON.")
    parser.add_argument("--seuil-p95-pct", type=float, default=15.0, help="Seuil d'alerte p95 en %% (défaut : 15).")
    parser.add_argument("--seuil-p95-ms", type=float, default=0.5, help="Écart absolu minimal p95 en ms (défaut : 0.5).")
    parser.add_argument("--seuil-mem-pct", type=float, default=15.0, help="Seuil d'alerte mémoire pic en %% (défaut : 15).")
    parser.add_argument("--seuil-draw-pct", type=float, default=10.0, help="Seuil d'alerte appels de dessin en %% (défaut : 10).")
    parser.add_argument("--forcer-mixte", action="store_true", help="Autorise la comparaison entre headless et GPU réel.")
    args = parser.parse_args(argv)

    try:
        base = charger_rapport(args.rapport)
        if args.comparer:
            nouveau = charger_rapport(args.comparer)
            comp = comparer_rapports(
                base,
                nouveau,
                seuil_p95_pct=args.seuil_p95_pct,
                seuil_p95_ms=args.seuil_p95_ms,
                seuil_mem_pct=args.seuil_mem_pct,
                seuil_draw_pct=args.seuil_draw_pct,
                forcer_mixte=args.forcer_mixte,
            )
            print(formater_comparaison(comp), end="")
            return 0 if comp["ok"] else 1
        print(formater_markdown(base), end="")
        return 0
    except (OSError, ValueError, json.JSONDecodeError) as exc:
        print(f"Erreur : {exc}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
