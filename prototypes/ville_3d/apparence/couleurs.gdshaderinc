// Le mode Compatibility calcule sur les couleurs telles qu'affichées, Forward+ sur la
// lumière réelle. Calculer en lumière réelle, puis rendre dans l'espace attendu, donne
// les mêmes couleurs dans les deux. Second argument : OUTPUT_IS_SRGB.
vec3 vers_lumiere(vec3 c, bool affichee) { return affichee ? pow(c, vec3(2.2)) : c; }
vec3 vers_sortie(vec3 c, bool affichee) { return affichee ? pow(max(c, vec3(0.0)), vec3(1.0 / 2.2)) : c; }
