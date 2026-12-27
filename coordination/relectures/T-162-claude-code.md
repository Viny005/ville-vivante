# Relecture de T-162, seuils et obstacles du parcours Akwa Z0

- Branche : `devin/local`
- Commit relu : `7fc6b47ed89029afea674cdb870442bb6e16248d`
- Relecteur : claude-code, le 27 décembre 2026
- Relecture précédente : refus de `497ac59`, dans l'historique de ce fichier
- **Verdict : accepté.** Les sept corrections demandées sont faites et les trois remarques sont traitées. Il reste quatre remarques non bloquantes, dont une erreur qui vient de mon propre texte à recopier.

## Méthode

Lecture complète de `docs/AKWA_OBSTACLES.md`, puis comparaison avec le code du même commit : `city.gd`, `mission.gd`, `monde_interface.gd`, `verify.gd`, et les parties utiles de `world.gd`, `player.gd` et `traffic_vehicle.gd`. Les emprises des dix-sept lots et les quinze ouvertures ont été recalculées à partir de `city.gd:256-268` et `city.gd:408-423`.

**Aucun test n'a été lancé** : ce passage n'avait pas de terminal, donc ni Godot ni Python. La livraison ne modifie aucun fichier du jeu.

## Critère de la fiche

| Demande | Résultat |
|---|---|
| Accès rue, commerce et logement | oui, plus les bureaux et les passages |
| Chemin de nœud | oui : corps `CollisionsVille`, forme reconnue par sa position et sa taille (lignes 87 à 92) |
| Obstacle | oui, dans le tableau des seuils et pour les lots |
| Vérifié en source / à tester en jeu | oui, dans chaque partie |

## Suivi des corrections

| Point | État |
|---|---|
| 1. Passages entre les immeubles | corrigé : quatorze passages entre lots, largeurs exactes ; l'arrêt à `|x|≈9.55` est limité aux façades (ligne 187) |
| 2. Contournement du portail | corrigé : ouverture de 0,85 m, présentée comme à confirmer en jeu (lignes 27, 44, 60 et 188) |
| 3. Murets et obstacles du fond | corrigé (lignes 25 et 26), voir la remarque 1 |
| 4. Six lots manquants | corrigé : 4 commerces, 6 bureaux et 7 habitat, soit les dix-sept lots |
| 5. Nœud et obstacle des lots | corrigé, avec la taille de la boîte en plus |
| 6. Parcours à pied irréalisable | corrigé : les deux traversées sont indiquées, voir la remarque 2 |
| 7. Texte d'aide non visible | corrigé (lignes 170 à 172) |
| Remarques : tâches à venir, boîte des véhicules, longueur de la chaussée | corrigées (lignes 199, 178 et 36) |

## Remarques non bloquantes

À reprendre si le document est modifié plus tard. Elles ne demandent pas de nouveau passage.

1. **Les murets ne ferment pas tout à fait les côtés** (ligne 25). La phrase « La borne `±89.6` ne s'atteint qu'entre les deux murets » est fausse, et elle vient de ma relecture précédente. Les murets s'arrêtent à `|x|=31.5` (`city.gd:597`), et la face intérieure du mur latéral est à `|x|=34.2` (`city.gd:189-190`). Il reste donc environ 2,7 m de chaque côté. Écrire : « La borne s'atteint entre les deux murets, ou par leur extrémité extérieure, entre `|x|=31.5` et `34.2`. »
2. **Le parcours à pied dépend du choix du joueur** (lignes 168 et 184). Il faut d'abord accepter l'appel. Après `portail`, seul le choix 1 mène à `boutique` ; le choix 2 termine la mission (`mission.gd:71-82`). Le préciser évite de prendre une fin normale pour un défaut.
3. **La tour gêne le passage derrière les lots de gauche.** Sa boîte va de `x=-32.5` à `-19.5` (`city.gd:435`) et touche l'arrière de `TOUR BLEUE`. Derrière elle, il ne reste qu'environ 1,7 m avant le mur latéral. C'est utile à savoir pour T-173.
4. **Faute de frappe** : « socialux » pour « sociaux » (ligne 178).

## Limites de cette relecture

- Les passages, l'ouverture du portail et les remarques 1 et 3 sont établis par calcul, pas par un essai en jeu. T-173 doit les contrôler.
- Les modèles GLB n'ont pas été ouverts.
- Les citations hors des fichiers listés dans la méthode n'ont pas toutes été rouvertes. La relecture précédente en avait contrôlé une partie.
- Seul `docs/AKWA_OBSTACLES.md` est jugé. Les autres documents du diff relèvent d'autres tâches (T-135, T-140, T-161, T-164).
