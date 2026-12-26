#!/usr/bin/env python3
"""Détection incrémentale et actualisation factuelle du contexte inter-IA.

Sécurité et économie de tokens :
- Ne modifie JAMAIS `AGENTS.md` ni `CLAUDE.md` (lus comme consignes système par les IA).
- N'insère AUCUN titre de commit, titre de PR ou texte libre externe dans les fichiers
  générés afin d'empêcher toute injection d'instructions (prompt injection).
- N'embarque aucun dictionnaire figé de rôles de branches : le suivi des tâches et des
  porteurs vit dans l'ordonnanceur (`coordination/etat.json`, `REGISTRE_TACHES.md`, issue #10).
- Met uniquement à jour `.context/state.json` et le bloc d'inventaire factuel balisé
  dans `docs/CONTEXTE_IA.md` (SHAs, numéros/états de PR et fichiers en conflit parallèle).

Modes :
  python3 tools/verifier_contexte_ia.py               # Vérifie s'il y a un changement (0 = non, 2 = oui)
  python3 tools/verifier_contexte_ia.py --write-state # Met uniquement à jour .context/state.json
  python3 tools/verifier_contexte_ia.py --auto-update # Met à jour docs/CONTEXTE_IA.md et .context/state.json si changement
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
    "main",
]

MARKER_START = "<!-- AUTO-CONTEXT:START -->"
MARKER_END = "<!-- AUTO-CONTEXT:END -->"

SAFE_REF_RE = re.compile(r"[^A-Za-z0-9._/-]")
SAFE_PATH_RE = re.compile(r"[^A-Za-z0-9._/ -]")
SAFE_SHA_RE = re.compile(r"^[0-9a-f]{7,40}$")
SAFE_STATE_VALUES = {"open", "closed", "merged"}


def nettoyer_identifiant(valeur: str, max_len: int = 80) -> str:
    """Neutralise un nom de branche ou d'état pour empêcher toute injection Markdown/prompt."""
    propre = SAFE_REF_RE.sub("", str(valeur or "")).strip("/")
    return propre[:max_len] or "inconnu"


def nettoyer_chemin(valeur: str, max_len: int = 140) -> str:
    """Neutralise un chemin de fichier issu d'un diff GitHub."""
    propre = SAFE_PATH_RE.sub("", str(valeur or "")).strip()
    return propre[:max_len] or "chemin-inconnu"


def nettoyer_sha(valeur: str) -> str:
    s = str(valeur or "").strip().lower()
    if SAFE_SHA_RE.match(s):
        return s[:7]
    return "0000000"


def _parse_next_link(link_header: str | None) -> str | None:
    if not link_header:
        return None
    for part in link_header.split(","):
        section = part.strip().split(";")
        if len(section) >= 2 and 'rel="next"' in section[1]:
            url = section[0].strip()
            if url.startswith("<") and url.endswith(">"):
                return url[1:-1]
    return None


def api_get(endpoint: str, paginate: bool = False):
    """Lit l'API GitHub via GITHUB_TOKEN (en CI) ou via `gh api` (en local/VM), sans shell."""
    token = os.environ.get("GITHUB_TOKEN")
    if token:
        url: str | None = f"https://api.github.com/{endpoint.lstrip('/')}"
        acc: list = []
        while url:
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
                data = json.loads(resp.read().decode("utf-8"))
                if not paginate or not isinstance(data, list):
                    return data
                acc.extend(data)
                url = _parse_next_link(resp.headers.get("Link"))
        return acc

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
        branches[nettoyer_identifiant(name)] = str(b["commit"]["sha"]).lower()

    prs: dict[str, dict] = {}
    for pr in sorted(prs_raw, key=lambda x: int(x["number"])):
        head_ref = nettoyer_identifiant(pr["head"]["ref"])
        if head_ref in IGNORED_BRANCHES:
            continue
        num = int(pr["number"])
        merged = bool(pr.get("merged_at"))
        raw_state = str(pr.get("state", "open")).lower()
        eff_state = "merged" if merged else (raw_state if raw_state in SAFE_STATE_VALUES else "open")
        prs[str(num)] = {
            "number": num,
            "state": eff_state,
            "base": nettoyer_identifiant(pr["base"]["ref"]),
            "head": head_ref,
            "head_sha": str(pr["head"]["sha"]).lower(),
        }

    return {
        "repo": nettoyer_identifiant(repo),
        "branches": branches,
        "pull_requests": prs,
    }


def compute_delta(old: dict, new: dict) -> list[str]:
    """Calcule un delta purement factuel (sans titres externes)."""
    report: list[str] = []
    old_b = old.get("branches", {})
    new_b = new.get("branches", {})

    for name in sorted(set(old_b) | set(new_b)):
        safe_name = nettoyer_identifiant(name)
        if name not in old_b:
            report.append(f"- Nouvelle branche `{safe_name}` (`{nettoyer_sha(new_b[name])}`)")
        elif name not in new_b:
            report.append(f"- Branche supprimée `{safe_name}` (était `{nettoyer_sha(old_b[name])}`)")
        elif old_b[name] != new_b[name]:
            report.append(
                f"- Branche modifiée `{safe_name}` : `{nettoyer_sha(old_b[name])}` -> `{nettoyer_sha(new_b[name])}`"
            )

    old_prs = old.get("pull_requests", {})
    new_prs = new.get("pull_requests", {})
    for num in sorted(set(old_prs) | set(new_prs), key=lambda x: int(x)):
        int_num = int(num)
        if num not in old_prs:
            pr = new_prs[num]
            report.append(
                f"- Nouvelle PR #{int_num} [{pr['state']}] `{nettoyer_identifiant(pr['head'])}` "
                f"(`{nettoyer_sha(pr['head_sha'])}`) -> `{nettoyer_identifiant(pr['base'])}`"
            )
        elif num not in new_prs:
            report.append(f"- PR #{int_num} absente de la réponse API")
        else:
            o = {k: old_prs[num].get(k) for k in ("state", "base", "head", "head_sha")}
            n = {k: new_prs[num].get(k) for k in ("state", "base", "head", "head_sha")}
            # Compatibilité avec d'anciens state.json où merged_at était stocké à part
            if old_prs[num].get("merged_at") and o["state"] == "closed":
                o["state"] = "merged"
            if o != n:
                report.append(
                    f"- PR #{int_num} mise à jour : état `{o['state']}`->`{n['state']}`, "
                    f"tête `{nettoyer_sha(o['head_sha'])}`->`{nettoyer_sha(n['head_sha'])}`"
                )

    return report


def detect_parallel_hotspots(
    repo: str,
    live: dict,
    compare_fn=None,
) -> tuple[str | None, dict[str, list[str]], dict[str, tuple[int, int]]]:
    """Détecte les fichiers code touchés simultanément par >=2 branches actives par rapport au tronc."""
    branches = live["branches"]
    trunk = next((c for c in TRUNK_CANDIDATES if c in branches), None)
    if not trunk:
        return None, {}, {}

    trunk_sha = branches[trunk]
    file_to_branches: dict[str, list[str]] = collections.defaultdict(list)
    divergence: dict[str, tuple[int, int]] = {}
    skip_branches = {
        trunk,
        "main",
        "veille-douala",
        "conception/jeu-complet",
        "livraison/pr4-archive-complete",
        "coordination/agents",
    }
    ignored_exts = (".import", ".uid", ".jpg", ".png", ".webp", ".glb", ".mp4", ".ogg", ".zip", ".blend")

    inactive_pr_branches: set[str] = set()
    by_head: dict[str, list[dict]] = collections.defaultdict(list)
    for pr in live.get("pull_requests", {}).values():
        by_head[pr["head"]].append(pr)
    for bhead, pr_list in by_head.items():
        latest = sorted(pr_list, key=lambda x: int(x["number"]))[-1]
        if latest.get("state") in {"merged", "closed"} and latest.get("head_sha") == branches.get(bhead):
            inactive_pr_branches.add(bhead)

    for bname, bsha in branches.items():
        if bname in skip_branches or bname in inactive_pr_branches or bsha == trunk_sha:
            continue
        try:
            if compare_fn is not None:
                cmp_data = compare_fn(trunk_sha, bsha)
            else:
                enc_base = urllib.parse.quote(trunk_sha, safe="")
                enc_head = urllib.parse.quote(bsha, safe="")
                cmp_data = api_get(f"repos/{repo}/compare/{enc_base}...{enc_head}")
            ahead = int(cmp_data.get("ahead_by", 0))
            behind = int(cmp_data.get("behind_by", 0))
            divergence[bname] = (ahead, behind)
            if ahead > 0:
                for f in cmp_data.get("files", []):
                    fname = str(f.get("filename", ""))
                    if fname and not fname.endswith(ignored_exts):
                        file_to_branches[nettoyer_chemin(fname)].append(nettoyer_identifiant(bname))
        except (urllib.error.URLError, Exception):
            continue

    hotspots = {f: sorted(set(bs)) for f, bs in sorted(file_to_branches.items()) if len(set(bs)) >= 2}
    return trunk, hotspots, divergence


def build_live_markdown_block(repo: str, live: dict, now_utc: str, compare_fn=None) -> str:
    """Construit un inventaire strictement factuel (zéro texte libre / zéro message de commit)."""
    branches = live["branches"]
    prs = live["pull_requests"]

    pr_by_head: dict[str, list[dict]] = collections.defaultdict(list)
    for pr in prs.values():
        pr_by_head[pr["head"]].append(pr)

    trunk, hotspots, divergence = detect_parallel_hotspots(repo, live, compare_fn=compare_fn)

    lines: list[str] = [
        "> **Données factuelles d'inventaire** (générées automatiquement depuis l'API GitHub : identifiants techniques uniquement, aucun message de commit ni titre libre). Pour connaître le porteur, l'objectif et la relecture de chaque tâche, consulter l'[Issue #10](https://github.com/Viny005/ville-vivante/issues/10) et `coordination/etat.json`.",
        "",
    ]

    if hotspots and trunk:
        lines.append(
            f"#### Fichiers modifiés simultanément par plusieurs branches actives (par rapport à `{trunk}` / `{nettoyer_sha(branches[trunk])}`)"
        )
        lines.append("")
        for fname, bnames in list(hotspots.items())[:20]:
            b_str = ", ".join(f"`{b}`" for b in bnames)
            lines.append(f"- `{fname}` ← {b_str}")
        if len(hotspots) > 20:
            lines.append(f"- *(+{len(hotspots) - 20} autres fichiers partagés)*")
        lines.append("")

    open_prs = sum(1 for p in prs.values() if p["state"] == "open")
    lines.append(f"#### Inventaire des branches ({len(branches) + 1}) et Pull Requests ouvertes ({open_prs}) au `{now_utc}`")
    lines.append("")
    lines.append("| Branche | Dernière PR liée | État PR | Base PR | SHA | Écart vs tronc |")
    lines.append("|---|---|---|---|---|---|")

    ordered = sorted(
        branches.keys(),
        key=lambda b: (0 if b == "developpement/regles-missions" else (2 if b == "main" else 1), b),
    )

    for bname in ordered:
        safe_b = nettoyer_identifiant(bname)
        sha_short = nettoyer_sha(branches[bname])
        linked_prs = pr_by_head.get(safe_b, [])
        if linked_prs:
            pr = sorted(linked_prs, key=lambda x: int(x["number"]))[-1]
            pr_col = f"#{int(pr['number'])}"
            state_col = pr["state"] if pr["state"] in SAFE_STATE_VALUES else "open"
            base_col = f"`{nettoyer_identifiant(pr['base'])}`"
        else:
            pr_col = "—"
            state_col = "—"
            base_col = "—"

        if trunk and bname == trunk:
            div_col = "tronc"
        elif bname in divergence:
            a, bh = divergence[bname]
            div_col = f"`+{a}/-{bh}`"
        else:
            div_col = "—"

        lines.append(f"| `{safe_b}` | {pr_col} | `{state_col}` | {base_col} | `{sha_short}` | {div_col} |")

    lines.append("| `contexte/ia` | #8 | `open` | `developpement/regles-missions` | *(branche contexte)* | — |")
    return "\n".join(lines)


def replace_marked_section(file_path: Path, new_block: str, now_utc: str) -> None:
    text = file_path.read_text(encoding="utf-8")
    text = re.sub(
        r"\*\*Dernière synchronisation inventaire :\*\* `[^`]+`",
        f"**Dernière synchronisation inventaire :** `{now_utc}`",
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
    parser = argparse.ArgumentParser(description="Vérifie ou actualise l'inventaire factuel GitHub du contexte IA.")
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
        help="Met uniquement à jour docs/CONTEXTE_IA.md et .context/state.json si un changement est détecté",
    )
    parser.add_argument(
        "--force",
        action="store_true",
        help="Force la régénération du bloc factuel dans docs/CONTEXTE_IA.md même sans changement détecté",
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
        delta = compute_delta(previous, live)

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
    target = repo_root / "docs" / "CONTEXTE_IA.md"
    if target.exists():
        replace_marked_section(target, block, now_utc)

    write_state_file(state_path, live, now_utc)
    print("CONTEXTE_MIS_A_JOUR:")
    print("\n".join(delta) if delta else "- Régénération forcée (--force)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
