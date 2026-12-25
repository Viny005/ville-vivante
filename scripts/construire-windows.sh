#!/usr/bin/env bash
# Fabrique le jeu pour Windows 64 bits, puis contrôle le contenu du fichier obtenu.
# GODOT=chemin/vers/godot bash scripts/construire-windows.sh [dossier de sortie]
# Un dossier relatif est compris depuis l'endroit où la commande est lancée.
# Demande les modèles d'export de Godot 4.8 : voir docs/JOUER_SOUS_WINDOWS.md.
set -euo pipefail
RACINE=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
GODOT="${GODOT:-godot}"
PROJET=prototypes/ville_3d
SORTIE="${1:-$RACINE/sortie-windows}"
mkdir -p "$SORTIE"
SORTIE=$(cd "$SORTIE" && pwd)
cd "$RACINE"
JEU="$SORTIE/VilleVivante.exe"
travail=$(mktemp -d)
trap 'rm -rf "$travail"' EXIT
rm -f "$JEU"

# Godot peut signaler une erreur et retourner 0.
lancer() {
    local code=0
    "$GODOT" --headless "$@" > "$travail/journal.txt" 2>&1 || code=$?
    if [ "$code" -ne 0 ] || grep -Eq '(^|[[:space:]])(SCRIPT ERROR|ERROR):' "$travail/journal.txt"; then
        tail -n 60 "$travail/journal.txt" >&2
        echo "ÉCHEC • godot $*" >&2
        return 1
    fi
    grep -E 'RÉSULTAT •' "$travail/journal.txt" || true
}

echo "1/4 Import des modèles et textures (plusieurs minutes la première fois)"
lancer --editor --path "$PROJET" --import --quit
echo "2/4 Export Windows"
lancer --path "$PROJET" --export-release Windows "$JEU"
[ -s "$JEU" ]
echo "3/4 Contrôle du contenu et démarrage du paquet exporté"
# Tout fichier versionné utile au jeu doit se lire depuis l'exécutable seul.
git -C "$PROJET" ls-files \
    | grep -E '\.(glb|png|jpg|webp|svg|ttf|gdshader|tscn|gd|json|bin|txt)$' \
    | grep -vE '(^|/)test_|^(export_preview|verify)\.gd$|^galerie\.|^interface/(demo\.|exemples\.gd)|^profils_anciens/' \
    | sed 's|^|res://|' > "$travail/liste.txt"
controle="$PWD/scripts/controler-export.gd"
notices="$PWD/scripts/notices-export.gd"
projet="$PWD/$PROJET"
cd "$travail"
lancer --main-pack "$JEU" --script "$controle" -- "$travail/liste.txt"
# Mode d'essai, sans les réglages du joueur. Le mode normal est lancé sous Windows par GitHub.
lancer --main-pack "$JEU" --quit-after 300 -- --verify
echo "4/4 Mode d'emploi et licences"
lancer --script "$notices" -- "$SORTIE/LICENCES.txt" "$projet"
[ -s "$SORTIE/LICENCES.txt" ]
cd - > /dev/null
{
    # CRLF et BOM : lisible dans tous les Bloc-notes.
    printf '\xef\xbb\xbf'
    sed -n '/^## Installer/,/^## Fabriquer/p' docs/JOUER_SOUS_WINDOWS.md | sed '$d; s/\*\*//g; s/^## //'
    printf 'Version : %s, %s\n' "$(git rev-parse --short=10 HEAD)" "$(git log -1 --format=%cs)"
} | sed 's/$/\r/' > "$SORTIE/LISEZMOI.txt"
ls -l "$SORTIE"
