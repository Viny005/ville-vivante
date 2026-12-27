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
python -m unittest discover -s tests -v
python -m tools.akwa
node --test prototypes/akwa/tests/mission.test.js
run_godot --headless --editor --path prototypes/ville_3d --import --quit
run_godot --headless --path prototypes/ville_3d --script verify.gd -- --verify
run_godot --headless --fixed-fps 60 --path prototypes/ville_3d --script test_parcours_joueur.gd -- --verify
run_godot --headless --path prototypes/ville_3d --script test_pedestrians.gd
run_godot --headless --path prototypes/ville_3d --script test_city_conditions.gd
run_godot --headless --path prototypes/ville_3d --script test_traffic.gd
run_godot --headless --path prototypes/ville_3d --script test_incidents.gd
run_godot --headless --path prototypes/ville_3d --script test_vehicules_loin.gd
run_godot --headless --path prototypes/ville_3d --script test_motos.gd
run_godot --headless --path prototypes/ville_3d --script test_encounters.gd -- --verify
run_godot --headless --path prototypes/ville_3d --script test_config.gd -- --verify
run_godot --headless --path prototypes/ville_3d --script test_weather.gd -- --verify
run_godot --headless --path prototypes/ville_3d --script sons/test_sons.gd -- --verify
run_godot --headless --path prototypes/ville_3d --script ambiances/test_ambiances.gd -- --verify
run_godot --headless --path prototypes/ville_3d --script test_rendu.gd -- --verify
run_godot --headless --path prototypes/ville_3d --script test_routes.gd -- --verify
run_godot --headless --path prototypes/ville_3d --script test_marche.gd -- --verify
run_godot --headless --path prototypes/ville_3d --script test_maquis.gd -- --verify
run_godot --headless --editor --path prototypes/banc_rendu --import --quit
run_godot --headless --path prototypes/banc_rendu --script test_banc.gd
run_godot --headless --path prototypes/ville_3d --script test_architecture.gd -- --verify
run_godot --headless --path prototypes/ville_3d --script test_realisme.gd -- --verify
run_godot --headless --fixed-fps 60 --path prototypes/ville_3d --script test_tenues.gd
run_godot --headless --fixed-fps 60 --path prototypes/ville_3d --script test_gestes.gd
run_godot --headless --path prototypes/ville_3d --script residents/test_residents.gd -- --verify
run_godot --headless --path prototypes/ville_3d --script residents/test_metiers.gd -- --verify
run_godot --headless --path prototypes/ville_3d --script residents/test_tarifs.gd
run_godot --headless --path prototypes/ville_3d --script residents/test_langues.gd
run_godot --headless --path prototypes/ville_3d --script residents/test_langues_rue.gd -- --verify
run_godot --headless --path prototypes/ville_3d --script residents/test_rue.gd -- --verify
run_godot --headless --path prototypes/ville_3d --script test_atelier.gd -- --verify
run_godot --headless --path prototypes/ville_3d --script test_atelier_missions.gd -- --verify
run_godot --headless --fixed-fps 60 --path prototypes/ville_3d --script test_chapitre.gd -- --verify
run_godot --headless --path prototypes/ville_3d --script interface/test_interface.gd
run_godot --headless --path prototypes/ville_3d --script interieurs/test_interieurs.gd -- --verify
run_godot --headless --fixed-fps 60 --path prototypes/ville_3d --script animaux/test_animaux.gd
