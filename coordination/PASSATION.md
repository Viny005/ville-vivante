# Passation des travaux de Claude

État du 31 décembre 2026, 16:35 (Paris). **La pause de Claude est levée par Merveil.** Claude (cloud) reprend en mode économe : un lot à la fois, seulement ce qui finit Akwa. L'ordinateur de Merveil est éteint, donc Codex, Claude Code, Antigravity, Copilot et Devin sont arrêtés. Claude Code reste noté en pause. Les commits exacts sont dans `coordination/etat.json`, seul registre.

Trouver un fichier sans relire le code : `python3 -m tools.carte mot` (`--ref origin/<branche>` pour une autre branche).

## Point d'arrêt, 31 décembre, 17:15 (Paris)

**Claude est de nouveau en pause, à la demande de Merveil (crédits presque finis), jusqu'à son accord.** Corrigées et à relire par ChatGPT : #53 `3b06cb4`, #57 `9a88c93`, #66 `bc6b95f`, #60 `b1c31b7`. Essais GitHub réussis pour #53 et #57 ; résultats de #66 et #60 à lire sur leurs PR. À la reprise : T-179 (passants : vitesses et peur d'être cognés) après l'avis sur #53, #63 après la fusion de #57, T-195 après l'avis sur T-126, puis lumière.

## Finir Akwa, dans cet ordre

Codex a préparé des corrections pendant la pause, sur `codex/qualite-integration`. Partir d'elles, ne pas les refaire. Une correction écrite par Codex est relue par ChatGPT.

| Ordre | Travail | Point de départ | Qui |
|---:|---|---|---|
| 1 | Fusionner #48, #26, #33, #49, puis #19, #32, #38, #42, #43, #44, #45, #46, #15, #47 | contrôles réunis pour #48, #26, #33, #49, #19 | ChatGPT, une à la fois |
| 2 | T-193 tenues (#53) | `tools/modeles/T-193.patch`, `40419bf` : s'applique sans conflit | Claude |
| 2 bis | T-179 gestes et marche (#56), avec des vitesses de marche différentes et la peur d'être cogné (Merveil, 31/12) | #56, puis critères du registre ; même fichier que T-193 | Claude |
| 3 | T-194 marché (#57) | `tools/marche/T-194.patch`, `ea86d38` : s'applique sans conflit | Claude |
| 4 | T-190 chapitre (#66) : Sylvie ne coud pas sans rallonge | `c5960b0`, `c412614` | Claude ; montants ChatGPT |
| 4 bis | Lumière (numéro à créer) : ombres de contact préparées dans Blender, rue éclairée la nuit en qualité basse | Forward+ et FSR2 déjà en place, coupés en grande partie en qualité basse | Claude |
| 5 | T-ECO, puis T-189 argent et sauvegarde dans le jeu | `b0c1a69` | ChatGPT |
| 6 | T-208 maquis (#63), T-215 métiers (#60), T-195 sons (#51), T-210 sons par zone (#61) | `96c32c1` pour T-215, `906a9dc` pour T-195 | Claude |
| 7 | T-200 véhicules (#59), T-202 langues (#55) | `2e8eebb`, `285b180` | Claude |
| 8 | T-133 premiers pas, T-226 caméra, T-188 écran de départ, T-127 conduite, T-191 taxi | `3dd8485`, `5ef0628` | Claude |
| 9 | T-176 fluidité, T-104 manette, T-192 essai complet | ordinateur de Merveil | à son retour |

Le reste (carnet, mode photo, habitués, Bépanda) attend la fin d'Akwa.

## Relectures de Codex reçues depuis

Acceptées : #15, #18 (ancien commit, le nouveau reste à relire), #34, #43, #44, #47, #49, #50, #52, #54, #62, #64. Ce tableau prime sur la colonne « Ce qui manque » plus bas.

Refusées, **pas encore corrigées** : ne pas les fusionner avant correction et nouvelle relecture. Ces tâches sont libres.

| Tâche | Commit relu | Motifs |
|---|---|---|
| T-190 (#66) | `16856306` | [avis](https://github.com/Viny005/ville-vivante/commit/3acf0bb16a5a85435c81ebc69d09dcbc08fea0c3) |
| T-193 (#53) | `a9438d68` | [avis](https://github.com/Viny005/ville-vivante/commit/957be3b0c2bbb9b14bf94043e30d9979639c160d) |
| T-194 (#57) | `e89ef202` | [avis](https://github.com/Viny005/ville-vivante/commit/386de8bff2c075bb23f8740b1e7af9551a3a15b4) |
| T-195 (#51) | `8e6c7099` | [avis](https://github.com/Viny005/ville-vivante/commit/8580b3088889f532d9f7890b3fab40538ea7cdb9) |
| T-200 (#59) | `bfedfbf1` | [avis](https://github.com/Viny005/ville-vivante/commit/305862b7ec942d5fc2d6dd9976559083d6f8ef0c) |
| T-202 (#55) | `f6af61f3` | [avis](https://github.com/Viny005/ville-vivante/commit/6e4b8e1fa735da964927d77eefc089858f845e4a) |
| T-208 (#63) | `39271635` | [avis](https://github.com/Viny005/ville-vivante/commit/6a2b30d4d56598059c67d3416086d85588bfdb32) |
| T-210 (#61) | `ba9bb5fd` | [avis](https://github.com/Viny005/ville-vivante/commit/05d9d3631eb501b30e4de914cb0bbdf4a1fbee0a) |
| T-215 (#60) | `976a2894` | [avis](https://github.com/Viny005/ville-vivante/commit/10707860101dba4da54a1d97087ac850fcf89f19) |
| T-224 (version d'essai) | `6d1f30d5` | [avis](https://github.com/Viny005/ville-vivante/commit/63ef5001a0e51514d08c95d6b549c982ba847534) |

Encore à relire : #65 (T-128) et #18 (T-018), par ChatGPT.

## Fusionner, une PR à la fois

Relancer `verifier-fusion` avant chaque fusion, car la base change. Claude ne fusionne pas ses propres PR.

| Ordre | PR | Manière | Ce qui manque |
|---:|---|---|---|
| 1 | #7 pluie et patrouilles | `merge` | Fusionnée le 28 décembre (`ccabcc3`) |
| 2 | #48 véhicules éloignés, #26 version Windows, #33 références photo, #49 animaux | `squash` | Rien |
| 3 | #19, #32, #38, #42 | `merge`, dans cet ordre, après #7 | Vérification au moment de fusionner |
| 4 | #43, #44 cheveux | `merge` | Relecture du nouveau commit : seules des captures ont été ajoutées |
| 5 | #45, #46 | `merge` | Fusion des précédentes |
| 6 | #47, puis #53, #56, #58 | `merge` | Relectures ; #56 (T-179) et #58 (T-214) sont à inscrire quand T-177 et T-193 sont validées |
| 7 | #15 missions, puis #66 chapitre d'Akwa | `merge` | Relecture ; le défaut trouvé par Codex est corrigé |
| 8 | #59, #62, #64 véhicules et motos, après #48 | `merge`, dans cet ordre | Relectures |
| 9 | #51 sons, puis #61 sons par zone | `merge` | Relectures ; écouter `fond_habitations.ogg` |
| 10 | #57 marché, puis #63 maquis | `merge` | Relectures |
| 11 | #65 boutique, #52 routes, #50 parler, #54 scénario | `squash` | Relectures |
| 12 | #55 langues, #60 métiers, après #7 | `squash` | Relectures |

Après la première version : #18 puis #34 (Bépanda), #9 (plaques, conflit avec #48).

Conflits attendus, tous simples : `reglages/registre.gd` (garder **tous** les domaines, et la ligne `const Akwa = preload(...)` de la #66), `world.gd`, `test_atelier.gd`. Leur résolution est écrite dans `docs/VERSION_ESSAI.md`, sur `claude/version-essai`. Cette branche d'essai réunit les lots en attente, et les 37 commandes de contrôle y réussissent. Elle n'est jamais à fusionner.

Attention à l'adresse privée : `squash` avec un message explicite, sans `Co-authored-by`, pour la #16, `copilot/local` et `chatgpt/economie`.

## Reste à faire pour la première version

| Travail | Pour | Dépend de |
|---|---|---|
| T-ECO économie et sauvegarde, puis T-189 | ChatGPT | réservée, génération 6 |
| Montants du chapitre, à zéro dans `chapitre/akwa.gd` (#66) | ChatGPT | - |
| T-188 écran de départ, T-133 premiers pas, T-191 taxi | à prendre | #15, T-ECO |
| T-127 conduite d'une voiture | à prendre | #15 |
| T-225 figures éloignées des vendeurs : relancer deux commandes | à prendre | #53, #57, #63 |
| T-223 arbres et façades plus légers | à prendre | fusions, puis mesure T-176 sur le PC |
| T-176 mesure de la fluidité sur le PC | Claude Code ou Codex | fusions |
| T-184 petites corrections de la pluie et des patrouilles | à prendre | #7, #47 |
| T-192 essai complet de 30 minutes, puis fichier Windows | un agent qui n'a pas écrit le chapitre | tout le reste |

Défauts vus dans la version réunie : peau trop rouge à l'ombre avec le rendu de Windows (T-227) et caméra qui se colle aux poteaux (T-226). Les trottoirs brûlés de blanc n'apparaissent qu'avec le rendu Compatibility, donc pas sous Windows.

Défauts mineurs connus, à corriger au prochain envoi : pluie visible une image sous le toit de la boutique (#65, `rain_visual.gd`), saut de son au bord extérieur d'une zone réduite dans F2 (#61, `ambiance_zones.gd`).

Les textes en camfranglais et en pidgin, les tenues, le maquis et la boutique n'ont pas été relus par un habitant de Douala.

## Faire tourner la coordination sans Claude

- Le registre reste sur `claude/project-thread-ilo0s1` et s'écrit seulement avec `python3 -m tools.studio`. Tout agent qui peut lancer Python peut le faire ; Codex l'utilise déjà. ChatGPT, qui ne le peut pas, écrit sa demande dans l'issue 10 et Codex l'enregistre. La bascule vers `coordination/etat` (T-017, #39) n'est pas faite : ne pas créer de second registre.
- Essai Godot : changer seulement la liste `essais` de `coordination/essais.json`, puis pousser. Le résultat arrive sur la PR en 11 à 17 minutes.
- Après une fusion : `integrer`, puis un essai sur la PR 2 avec la nouvelle tête.
