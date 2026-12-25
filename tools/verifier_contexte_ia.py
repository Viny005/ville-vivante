#!/usr/bin/env python3
"""Détection incrémentale et actualisation automatique du contexte inter-IA.

Permet de vérifier et d'actualiser l'état live du dépôt Viny005/ville-vivante
(branches, Pull Requests, derniers commits et détection automatique des fichiers
modifiés simultanément en parallèle) en quelques secondes et 0 token IA.

Modes :
  python3 tools/verifier_contexte_ia.py               # Vérifie s'il y a un changement (0 = non, 2 = oui)
  python3 tools/verifier_contexte_ia.py --write-state # Met uniquement à jour .context/state.json
  python3 tools/verifier_contexte_ia.py --auto-update # Met à jour AGENTS.md, docs/CONTEXTE_IA.md et .context/state.json si changement
"""

from __future__ import annotations

import argparse
import collections
import datetime as dt
import json
import os
import re
import subprocess
import sys
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

DEFAULT_REPO = "Viny005/ville-vivante"
IGNORED_BRANCHES = {"contexte/ia"}
STATE_REL_PATH = Path(".context/state.json")
TRUNK_CANDIDATES = [
    "developpement/regles-missions",
    "claude/project-thread-c84qu9",
    "main",
]

MARKER_START = "<!-- AUTO-CONTEXT:START -->"
MARKER_END = "<!-- AUTO-CONTEXT:END -->"

KNOWN_ROLES = {
    "developpement/regles-missions": "**TRONC D'INTÉGRATION ACTIF** (inclut désormais la PR #4 « Version commune » fusionnée) : Forward+ PBR, archi Douala 25 GLB, 15 humains + véhicules, 600 habitants/police/tarifs, UI diégétique, atelier F2 v3, règles Python & Akwa JS.",
    "claude/project-thread-c84qu9": "**Version commune V3 (PR #4 fusionnée dans `developpement/regles-missions`)** : conservée comme point de départ historique des branches parallèles créées à `20965ff`.",
    "claude/project-thread-ww9epe": "**Véhicules, humains & aléas routiers** : camion, vélo, 4x4, 2 motos-taxis, `gabarits.gd`, `regard.gd`, plis/visages, pannes/remorquage (`aleas_route.gd`), chutes 2-roues, rayures.",
    "claude/project-thread-xcyu3v": "**Vie de rue, pluie, patrouilles & loisirs** : parapluies/bâches sous la pluie (`street_props.gd`), patrouilles police niv. 2+ (`patrol.gd`), discussions proches, F2 `patrouilles` & `vie_rue`.",
    "claude/quartier-populaire-douala": "**Quartier populaire de Bépanda (WIP)** : scène `quartiers/bepanda.{tscn,gd}`, `batisseur.gd`, `maisons.gd`, shaders canal/herbe/sol, F2 `bepanda.gd`.",
    "claude/project-thread-u0pwup": "**Outils carte & captures UI** : `interface/outils/{capturer_jeu.gd,telecharger_carte.py}` et captures d'interface.",
    "chatgpt/economie": "**Économie, paie, réserve & sauvegardes (ChatGPT)** — branche partie de `d3331f1` (avant fusion PR #4) : vérifier la compatibilité avec `residents/pricing.gd`, `reglages/tarifs.gd` et F2 v3 de `developpement/regles-missions`.",
    "claude/project-thread-ii5vdy": "**Direction artistique & sources Blender** : `docs/DIRECTION_ARTISTIQUE_DOUALA.md`, `kit_architecture_douala.blend`, 6 accessoires GLB, `tools/concepts_blender/`.",
    "veille-douala": "**Veille documentaire Douala** (`docs/observations-douala.md` : Youpwè–Manoka, Bonabéri, Lendi, crues). Documentation seule, séparée du code.",
    "conception/jeu-complet": "**Cahier des charges de référence** (`VV-01` à `VV-15`, décisions critiques `D-01` à `D-05`, `docs/TRAVAIL_AUTONOME.md`).",
    "livraison/pr4-archive-complete": "**Archive zip en 4 parties** de `20965ff`. **Transfert uniquement : NE JAMAIS FUSIONNER NI UTILISER COMME BASE.**",
    "main": "**Branche par défaut** (ne contient pas encore le code du jeu tant que les PRs ne sont pas fusionnées).",
}


def api_get(endpoint: str, paginate: bool = False):
    """Lit l'API GitHub via GITHUB_TOKEN (en CI) ou via `gh api` (en local/VM)."""
    token = os.environ.get("GITHUB_TOKEN")
    if token and not paginate:
        url = f"https://api.github.com/{endpoint.lstrip('/')}"
        req = urllib.request.Request(
            url,
            headers={
                "Accept": "application/vnd.github+json",
                "Authorization": f"Bearer {token}",
                "X-GitHub-Api-Version": "2022-11-28",
                "User-Agent": "ville-vivante-context-updater",
            },
        )
        with urllib.request.urlopen(req, timeout=20) as resp:
            return json.loads(resp.read().decode("utf-8"))

    cmd = ["gh", "api", endpoint]
    if paginate:
        cmd.append("--paginate")
    out = subprocess.check_output(cmd, text=True)
    return json.loads(out)


def fetch_live_state(repo: str) -> dict:
    branches_raw = api_get(f"repos/{repo}/branches?per_page=100", paginate=True)
    prs_raw = api_get(f"repos/{repo}/pulls?state=all&per_page=100", paginate=True)

    branches: dict[str, str] = {}
    for b in sorted(branches_raw, key=lambda x: x["name"]):
        name = b["name"]
        if name in IGNORED_BRANCHES:
            continue
        branches[name] = b["commit"]["sha"]

    prs: dict[str, dict] = {}
    for pr in sorted(prs_raw, key=lambda x: x["number"]):
        if pr["head"]["ref"] in IGNORED_BRANCHES:
            continue
        prs[str(pr["number"])] = {
            "number": pr["number"],
            "title": pr["title"],
            "state": pr["state"],
            "merged_at": pr.get("merged_at"),
            "base": pr["base"]["ref"],
            "head": pr["head"]["ref"],
            "head_sha": pr["head"]["sha"],
        }

    return {
        "repo": repo,
        "branches": branches,
        "pull_requests": prs,
    }


def summarize_branch_update(repo: str, branch: str, old_sha: str | None, new_sha: str) -> list[str]:
    lines = []
    enc_branch = urllib.parse.quote(new_sha, safe="")
    if old_sha is None:
        c = api_get(f"repos/{repo}/commits/{enc_branch}")
        msg = c["commit"]["message"].splitlines()[0]
        lines.append(f"- **Nouvelle branche `{branch}`** (`{new_sha[:7]}`) : {msg}")
        return lines

    try:
        cmp_data = api_get(f"repos/{repo}/compare/{old_sha}...{new_sha}")
        status = cmp_data.get("status", "unknown")
        ahead = cmp_data.get("ahead_by", 0)
        behind = cmp_data.get("behind_by", 0)
        lines.append(
            f"- **Branche modifiée `{branch}`** : `{old_sha[:7]}` -> `{new_sha[:7]}` "
            f"({status}, +{ahead}/-{behind} commits)"
        )
        for c in cmp_data.get("commits", [])[-10:]:
            msg = c["commit"]["message"].splitlines()[0]
            lines.append(f"  - `{c['sha'][:7]}` {msg}")
        files = [f["filename"] for f in cmp_data.get("files", [])]
        if files:
            preview = ", ".join(f"`{p}`" for p in files[:15])
            extra = f" (+{len(files) - 15} autres)" if len(files) > 15 else ""
            lines.append(f"  - Fichiers touchés ({len(files)}) : {preview}{extra}")
    except Exception as exc:
        lines.append(f"- **Branche modifiée `{branch}`** : `{old_sha[:7]}` -> `{new_sha[:7]}` ({exc})")
    return lines


def compute_delta(repo: str, old: dict, new: dict) -> list[str]:
    report: list[str] = []
    old_b = old.get("branches", {})
    new_b = new.get("branches", {})

    for name in sorted(set(old_b) | set(new_b)):
        if name not in old_b:
            report.extend(summarize_branch_update(repo, name, None, new_b[name]))
        elif name not in new_b:
            report.append(f"- **Branche supprimée `{name}`** (était `{old_b[name][:7]}`)")
        elif old_b[name] != new_b[name]:
            report.extend(summarize_branch_update(repo, name, old_b[name], new_b[name]))

    old_prs = old.get("pull_requests", {})
    new_prs = new.get("pull_requests", {})
    for num in sorted(set(old_prs) | set(new_prs), key=lambda x: int(x)):
        if num not in old_prs:
            pr = new_prs[num]
            report.append(
                f"- **Nouvelle PR #{num}** [{pr['state']}] `{pr['head']}` (`{pr['head_sha'][:7]}`) -> `{pr['base']}` : {pr['title']}"
            )
        elif num not in new_prs:
            report.append(f"- **PR #{num} absente** de la réponse API")
        elif old_prs[num] != new_prs[num]:
            o, n = old_prs[num], new_prs[num]
            report.append(
                f"- **PR #{num} mise à jour** : état `{o['state']}`->`{n['state']}`, "
                f"merged=`{n['merged_at']}`, head `{o['head_sha'][:7]}`->`{n['head_sha'][:7]}` ({n['title']})"
            )

    return report


def detect_parallel_hotspots(repo: str, live: dict) -> tuple[str | None, dict[str, list[str]]]:
    branches = live["branches"]
    trunk = next((c for c in TRUNK_CANDIDATES if c in branches), None)
    if not trunk:
        return None, {}

    trunk_sha = branches[trunk]
    file_to_branches: dict[str, list[str]] = collections.defaultdict(list)
    skip_branches = {
        trunk,
        "main",
        "veille-douala",
        "conception/jeu-complet",
        "developpement/regles-missions",
        "claude/project-thread-c84qu9",
        "livraison/pr4-archive-complete",
    }

    for bname, bsha in branches.items():
        if bname in skip_branches or bsha == trunk_sha:
            continue
        try:
            cmp_data = api_get(f"repos/{repo}/compare/{trunk_sha}...{bsha}")
            if cmp_data.get("ahead_by", 0) > 0:
                for f in cmp_data.get("files", []):
                    fname = f["filename"]
                    if not fname.endswith((".import", ".uid", ".jpg", ".png", ".webp", ".glb")):
                        file_to_branches[fname].append(bname)
        except urllib.error.URLError:
            continue
        except Exception:
            continue

    hotspots = {f: sorted(bs) for f, bs in sorted(file_to_branches.items()) if len(bs) >= 2}
    return trunk, hotspots


def build_live_markdown_block(repo: str, live: dict, now_utc: str) -> str:
    branches = live["branches"]
    prs = live["pull_requests"]

    pr_by_head: dict[str, list[dict]] = collections.defaultdict(list)
    for pr in prs.values():
        pr_by_head[pr["head"]].append(pr)

    trunk, hotspots = detect_parallel_hotspots(repo, live)

    lines: list[str] = []
    if hotspots and trunk:
        lines.append(
            f"- **Zones chaudes de conflit inter-IA (fichiers code modifiés simultanément par rapport au tronc `{trunk}` / `{branches[trunk][:7]}`) :**"
        )
        for fname, bnames in list(hotspots.items())[:12]:
            b_str = ", ".join(f"`{b}`" for b in bnames)
            lines.append(f"  - `{fname}` ← modifié par {b_str}")
        lines.append("  - **Toujours vérifier ces fichiers avant d'y toucher ou de fusionner.**")
        lines.append("")

    open_prs = sum(1 for p in prs.values() if p["state"] == "open")
    lines.append(f"### État live des {len(branches) + 1} branches et {open_prs} Pull Requests ouvertes (`{now_utc}`)")
    lines.append("")
    lines.append("| Branche | PR | Base | SHA | Rôle & dernier commit |")
    lines.append("|---|---|---|---|---|")

    priority_order = [
        "developpement/regles-missions",
        "claude/project-thread-ww9epe",
        "claude/project-thread-xcyu3v",
        "chatgpt/economie",
        "claude/quartier-populaire-douala",
        "claude/project-thread-u0pwup",
        "claude/project-thread-ii5vdy",
        "claude/project-thread-c84qu9",
        "veille-douala",
        "conception/jeu-complet",
        "livraison/pr4-archive-complete",
        "main",
    ]
    ordered = [b for b in priority_order if b in branches] + [b for b in sorted(branches) if b not in priority_order]

    for bname in ordered:
        sha = branches[bname]
        linked_prs = pr_by_head.get(bname, [])
        if linked_prs:
            pr = sorted(linked_prs, key=lambda x: x["number"])[-1]
            state_badge = "" if pr["state"] == "open" else f" ({'fusionnée' if pr.get('merged_at') else pr['state']})"
            pr_col = f"**#{pr['number']}**{state_badge}"
            base_col = f"`{pr['base']}`"
        else:
            pr_col = "—"
            base_col = "—"

        try:
            c = api_get(f"repos/{repo}/commits/{sha}")
            last_msg = c["commit"]["message"].splitlines()[0].replace("|", "\\|")
        except Exception:
            last_msg = ""

        role = KNOWN_ROLES.get(bname, "Branche de travail active.")
        desc = f"{role} *(Dernier commit : « {last_msg} »)*" if last_msg else role
        lines.append(f"| `{bname}` | {pr_col} | {base_col} | `{sha[:7]}` | {desc} |")

    lines.append("| `contexte/ia` | **#8** | `main` | *(auto)* | Contexte unifié inter-IA (`AGENTS.md`, `CLAUDE.md`, `docs/CONTEXTE_IA.md`), actualisé automatiquement toutes les 10 min. |")
    return "\n".join(lines)


def replace_marked_section(file_path: Path, new_block: str, now_utc: str) -> None:
    text = file_path.read_text(encoding="utf-8")
    text = re.sub(
        r"\*\*Dernière synchronisation :\*\* `[^`]+`",
        f"**Dernière synchronisation :** `{now_utc}`",
        text,
    )
    replacement = f"{MARKER_START}\n{new_block}\n{MARKER_END}"
    if MARKER_START in text and MARKER_END in text:
        pattern = re.compile(re.escape(MARKER_START) + r".*?" + re.escape(MARKER_END), re.DOTALL)
        text = pattern.sub(lambda _: replacement, text, count=1)
    file_path.write_text(text, encoding="utf-8")


def write_state_file(state_path: Path, live: dict, now_utc: str) -> None:
    state_path.parent.mkdir(parents=True, exist_ok=True)
    payload = {
        "checked_at_utc": now_utc,
        **live,
    }
    state_path.write_text(json.dumps(payload, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def main() -> int:
    parser = argparse.ArgumentParser(description="Vérifie ou actualise automatiquement l'état GitHub du contexte IA.")
    parser.add_argument("--repo", default=DEFAULT_REPO, help="Dépôt owner/repo")
    parser.add_argument(
        "--state-file",
        default=str(Path(__file__).resolve().parents[1] / STATE_REL_PATH),
        help="Chemin vers .context/state.json",
    )
    parser.add_argument(
        "--write-state",
        action="store_true",
        help="Écrit l'état courant dans .context/state.json",
    )
    parser.add_argument(
        "--auto-update",
        action="store_true",
        help="Met à jour AGENTS.md, docs/CONTEXTE_IA.md et .context/state.json si un changement est détecté (ou avec --force)",
    )
    parser.add_argument(
        "--force",
        action="store_true",
        help="Force la régénération du bloc live même sans changement détecté",
    )
    args = parser.parse_args()

    repo_root = Path(__file__).resolve().parents[1]
    state_path = Path(args.state_file)
    now_utc = dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    live = fetch_live_state(args.repo)

    if args.write_state and not args.auto_update:
        write_state_file(state_path, live, now_utc)
        print(f"ETAT_ENREGISTRE: {state_path} ({len(live['branches'])} branches, {len(live['pull_requests'])} PRs)")
        return 0

    delta: list[str] = []
    if not state_path.exists():
        delta = ["Initialisation de .context/state.json"]
    else:
        previous = json.loads(state_path.read_text(encoding="utf-8"))
        delta = compute_delta(args.repo, previous, live)

    if not args.auto_update:
        if not delta:
            print("AUCUN_CHANGEMENT")
            return 0
        print("CHANGEMENTS_DETECTES:")
        print("\n".join(delta))
        return 2

    if not delta and not args.force:
        print("AUCUN_CHANGEMENT")
        return 0

    block = build_live_markdown_block(args.repo, live, now_utc)
    for rel in [Path("AGENTS.md"), Path("docs/CONTEXTE_IA.md")]:
        target = repo_root / rel
        if target.exists():
            replace_marked_section(target, block, now_utc)

    write_state_file(state_path, live, now_utc)
    print("CONTEXTE_MIS_A_JOUR:")
    print("\n".join(delta) if delta else "- Régénération forcée (--force)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
