# T-200 — PR 59 — Relecture de Codex

**Avis défavorable** sur `bfedfbf1f0b80a9df59ed1e089862ed3ca4a5943`. Trois critères restent ouverts.

1. **Véhicules demandés.** Dans `docs/VEHICULES_CAMEROUN.md`, « Reste à faire », point 3, la berline, les motos 125 et le minibus sont reportés. Le diff apporte trois GLB de véhicules détaillés pour le taxi, la citadine et le monospace. La copie contient déjà une berline et une moto-taxi, sans démonstration de leur conformité aux références demandées. Aucun car n’y figure. Compléter ces familles ou faire valider un découpage explicite de T-200. Pour chaque famille, fournir une capture moteur et vérifier les versions proches et éloignées avec plaques, occupants, dégâts et feux.
2. **Photos de référence.** La rubrique « Sources observées » donne des catégories Commons et des sites d’annonces. Elle ne permet pas de retrouver chaque photo, sa date et sa licence. Associer à chaque silhouette les liens précis, auteurs, dates et licences des clichés retenus, sans intégrer les photos au jeu.
3. **Coût de rendu.** Le taxi passe de 253 184 à 181 058 triangles selon la fiche. Les 117 puis 121 pièces ne mesurent pas les appels de dessin. Les mesures de `docs/ALLEGEMENT_VEHICULES.md` comparent les anciennes boîtes lointaines aux véhicules assemblés. Elles n’isolent pas le changement de modèles de la PR 59. Relever appels et triangles sur la base annoncée `ece8d4b` puis sur la révision proposée, mêmes caméra, flotte, instant et réglages. Préciser les substitutions pour les modèles nouveaux.

## Vérifications

Dans la copie fournie, 61 tests Python réussis. Le comptage des indices des primitives GLB par nœud confirme 181 058 triangles pour le taxi, 194 842 pour la citadine et 205 185 pour le monospace. Les huit JPEG se décodent en 1 600 × 900. Ce contrôle ne certifie pas leur provenance.

La fiche rapporte zéro échec pour la suite GitHub Godot 4.8 sur ce commit. Windows a refusé le lancement local dès l’import. Je n’ai donc pas reproduit le rendu ni les contrôles en jeu. Le refus repose sur les trois écarts ci-dessus.
