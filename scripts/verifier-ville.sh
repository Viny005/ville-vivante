#!/usr/bin/env bash
# Contrôle de reprise complet. Depuis n'importe quel emplacement du dépôt.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
GODOT="${GODOT:-godot}"
python -m unittest discover -s tests -v
python -m tools.akwa
node --test prototypes/akwa/tests/mission.test.js
"$GODOT" --headless --editor --path prototypes/ville_3d --import --quit
"$GODOT" --headless --path prototypes/ville_3d --script verify.gd -- --verify
"$GODOT" --headless --path prototypes/ville_3d --script test_pedestrians.gd
"$GODOT" --headless --path prototypes/ville_3d --script test_city_conditions.gd
