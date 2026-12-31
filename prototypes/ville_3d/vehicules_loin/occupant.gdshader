shader_type spatial;
// Conducteur ou client figé dans sa pose : couleurs dans les sommets.
#include "figure.gdshaderinc"

void fragment() {
    ALBEDO = couleur_sommet(COLOR.rgb);
    ROUGHNESS = 0.85;
}
