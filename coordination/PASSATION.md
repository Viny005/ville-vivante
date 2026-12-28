# Passation des travaux de Claude

État du 28 décembre 2026, 01:25 (Paris). Les commits exacts, les relecteurs et les essais sont dans `coordination/etat.json`, seul registre. Cette page donne l'ordre et ce qui reste à faire.

**Tout le travail de Claude est poussé.** Aucun lot n'est abandonné : chacun a une PR, un commit et un essai Godot 4.8 complet réussi, sauf indication contraire.

## Fusionner, une PR à la fois

Relancer `verifier-fusion` avant chaque fusion, car la base change. Claude ne fusionne pas ses propres PR.

| Ordre | PR | Manière | Ce qui manque |
|---:|---|---|---|
| 1 | #7 pluie et patrouilles | `merge` | Rien |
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
