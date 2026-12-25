#!/usr/bin/env python3
"""Détection incrémentale des changements GitHub pour la mise à jour du contexte IA.

Objectif : permettre à la tâche planifiée (toutes les 15 min) de vérifier en quelques
secondes et presque zéro token si une branche ou une PR de Viny005/ville-vivante a bougé,
en ignorant la branche de contexte elle-même (`contexte/ia`) pour éviter toute boucle.

Codes de sortie :
  0 : Aucun changement détecté (ou --write-state exécuté avec succès)
  2 : Des changements ont été détectés (rapport delta affiché sur stdout)
  1 : Erreur d'exécution / API
"""

from __future__ import annotations

import argparse
import datetime as dt
import json
import subprocess
import sys
from pathlib import Path

DEFAULT_REPO = "Viny005/ville-vivante"
IGNORED_BRANCHES = {"contexte/ia"}
STATE_REL_PATH = Path(".context/state.json")


def gh_json(endpoint: str, paginate: bool = False):
    cmd = ["gh", "api", endpoint]
    if paginate:
        cmd.append("--paginate")
    out = subprocess.check_output(cmd, text=True)
    return json.loads(out)


def fetch_live_state(repo: str) -> dict:
    branches_raw = gh_json(f"repos/{repo}/branches?per_page=100", paginate=True)
    prs_raw = gh_json(f"repos/{repo}/pulls?state=all&per_page=100", paginate=True)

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
    if old_sha is None:
        c = gh_json(f"repos/{repo}/commits/{new_sha}")
        msg = c["commit"]["message"].splitlines()[0]
        lines.append(f"- **Nouvelle branche `{branch}`** (`{new_sha[:7]}`) : {msg}")
        return lines

    try:
        cmp_data = gh_json(f"repos/{repo}/compare/{old_sha}...{new_sha}")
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
    except Exception as exc:  # pragma: no cover - fallback réseau/force-push
        lines.append(f"- **Branche modifiée `{branch}`** : `{old_sha[:7]}` -> `{new_sha[:7]}` (détail indisponible: {exc})")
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


def main() -> int:
    parser = argparse.ArgumentParser(description="Vérifie ou enregistre l'état GitHub du contexte IA.")
    parser.add_argument("--repo", default=DEFAULT_REPO, help="Dépôt owner/repo")
    parser.add_argument(
        "--state-file",
        default=str(Path(__file__).resolve().parents[1] / STATE_REL_PATH),
        help="Chemin vers .context/state.json",
    )
    parser.add_argument(
        "--write-state",
        action="store_true",
        help="Écrit l'état courant dans .context/state.json après mise à jour du contexte",
    )
    args = parser.parse_args()

    state_path = Path(args.state_file)
    live = fetch_live_state(args.repo)

    if args.write_state:
        state_path.parent.mkdir(parents=True, exist_ok=True)
        payload = {
            "checked_at_utc": dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
            **live,
        }
        state_path.write_text(json.dumps(payload, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"ETAT_ENREGISTRE: {state_path} ({len(live['branches'])} branches, {len(live['pull_requests'])} PRs)")
        return 0

    if not state_path.exists():
        print("CHANGEMENTS_DETECTES: aucun fichier .context/state.json existant (initialisation requise).")
        return 2

    previous = json.loads(state_path.read_text(encoding="utf-8"))
    delta = compute_delta(args.repo, previous, live)
    if not delta:
        print("AUCUN_CHANGEMENT")
        return 0

    print("CHANGEMENTS_DETECTES:")
    print("\n".join(delta))
    return 2


if __name__ == "__main__":
    sys.exit(main())
