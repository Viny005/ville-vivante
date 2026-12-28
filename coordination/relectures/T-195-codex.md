# T-195 — Relecture de la PR 51

Verdict **refuse** sur `8e6c7099d10e7b5528cd445cfb456150e711f5a1`.

## Corrections avant validation

1. **Le remontage sous Windows casse le registre.** Dans `tools/sons/monter.py` (126 et 133), `str(f.relative_to(RACINE))` produit des barres inverses. J’ai exécuté `inscrire()` sur les Ogg livrés sous Windows en interceptant `Path.write_text` en mémoire. En comparant les chemins obtenus à ceux de `tests/test_sons.py` avec `as_posix()`, dix chemins attendus manquent et dix chemins avec barres inverses apparaissent. Sur un nouveau remplacement, la comparaison avec la fiche synthétique peut aussi manquer son ancienne entrée. Utiliser `f.relative_to(RACINE).as_posix()` pour la comparaison et l’écriture dans les deux outils, y compris `generer.py`. Vérifier sous Windows que les tests passent après régénération et remontage.
2. **Poids total absent du guide.** Inscrire dans `docs/AMBIANCE_SONORE.md` les 2 972 970 octets des 33 Ogg, dont 1 585 522 pour les dix remplacements. Compter une seule fois les fichiers issus de plusieurs sources.
3. **Voix à vérifier.** Le guide indique un filtrage automatique sans écoute. La superposition des voix ne permet pas à elle seule de conclure qu’aucune personne n’est reconnaissable. Consigner une écoute des mixages finaux, en priorité marché, foule et ville. Si une voix reste identifiable, documenter les droits ou remplacer l’extrait. Je n’ai établi aucune identification.

## Contrôles

Dans la copie fournie, les 2 tests de `test_sons.py` et les 6 de `test_ressources.py` passent. En-têtes Ogg/Vorbis, tailles et SHA-256 conformes pour chaque entrée, y compris les sources partagées. Les onze fiches Freesound déclarent neuf CC0 et deux CC BY 4.0 avec crédits dans le guide. Sources externes non consultées. Les catégories demandées sont couvertes et le diff conserve les réglages F2.

Godot 4.8 refusé par Windows en local. La fiche de tâche indique zéro échec pour la suite GitHub sur ce SHA. Aucun contrôle local à l’oreille.