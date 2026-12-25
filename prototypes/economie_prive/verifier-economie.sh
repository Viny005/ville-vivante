#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
GODOT="${GODOT:-godot}"
for test in test_*.gd; do
    log=$(mktemp)
    if ! "$GODOT" --headless --path . --script "$test" 2>&1 | tee "$log"; then
        rm -f "$log"; exit 1
    fi
    if grep -Eq '(^|[[:space:]])(SCRIPT ERROR|ERROR):' "$log"; then
        rm -f "$log"; exit 1
    fi
    rm -f "$log"
done
(cd a-reconcilier/validation_secteurs; python -m unittest -q)
