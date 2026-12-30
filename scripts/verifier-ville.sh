#!/usr/bin/env bash
# Contrôle de reprise complet. Depuis n'importe quel emplacement du dépôt.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
GODOT="${GODOT:-godot}"
# Un script Godot peut continuer après une erreur GDScript et retourner 0.
run_godot() {
    local log
    log=$(mktemp)
    if ! "$GODOT" "$@" 2>&1 | tee "$log"; then
        rm -f "$log"
        return 1
    fi
    if grep -Eq '(^|[[:space:]])(SCRIPT ERROR|ERROR):' "$log"; then
        rm -f "$log"
        return 1
    fi
    rm -f "$log"
}
# L'index conserve les tests supprimés du disque. Inclure aussi les nouveaux
# scripts locaux, même avant git add. Hors dépôt, parcourir l'archive.
manifest=$(mktemp)
trap 'rm -f "$manifest"' EXIT
if [[ -e .git ]]; then
    git ls-files -z --cached --others --exclude-standard -- ':(glob)**/test_*.gd'
else
    find . -name .godot -prune -o -type f -name 'test_*.gd' -print0
fi | LC_ALL=C sort -zu > "$manifest"

require_script() {
    if [[ ! -f "$1" || ! -s "$1" ]]; then
        printf 'Script Godot absent ou vide : %s\n' "$1" >&2
        exit 1
    fi
}

[[ -s "$manifest" ]] || { echo 'Aucun test_*.gd trouvé' >&2; exit 1; }
require_script prototypes/ville_3d/verify.gd
while IFS= read -r -d '' file; do
    require_script "$file"
done < "$manifest"

python -m unittest discover -s tests -v
python -m tools.akwa
node --test prototypes/akwa/tests/mission.test.js
run_godot --headless --editor --path prototypes/ville_3d --import --quit
run_godot --headless --path prototypes/ville_3d --script verify.gd -- --verify
run_godot --headless --editor --path prototypes/banc_rendu --import --quit

while IFS= read -r -d '' file; do
    file=${file#./}
    require_script "$file"
    printf 'Test Godot : %s\n' "$file"
    # Remonter au projet qui définit res:// ou rester près du script autonome.
    project=$(dirname "$file")
    while [[ ! -f "$project/project.godot" ]]; do
        if [[ "$project" == . ]]; then
            project=$(dirname "$file")
            break
        fi
        project=$(dirname "$project")
    done
    run_godot --headless --path "$project" --script "${file#"$project"/}" -- --verify
done < "$manifest"
