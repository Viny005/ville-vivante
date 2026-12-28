# Version d’essai réunie (T-224)

## État au 28 décembre 2026

**Relecture refusée, reprise en attente.** La branche `claude/version-essai` sert uniquement
aux essais. Ne jamais la fusionner ni ouvrir de PR depuis cette branche. Les relectures
et les décisions de fusion restent propres à chaque lot.

La [fiche des 30 PR, des conflits résolus et des défauts connus](https://github.com/Viny005/ville-vivante/blob/6d1f30d51fdd9dc5bdcc8b09e819540f48f0fd39/docs/VERSION_ESSAI.md)
décrit l’essai sur la base `0629782`. Elle rapporte 37 contrôles réussis sur `326bb91`.
Les [cinq captures Forward+](https://github.com/Viny005/ville-vivante/tree/6d1f30d51fdd9dc5bdcc8b09e819540f48f0fd39/docs/visuels/version-essai)
figurent dans `6d1f30d`. Cette révision ne contient ni la scène de Bépanda ni ses réglages.
Aucun exécutable Windows non officiel n’a été vérifié pour cette reprise.

## Périmètre à confirmer

| PR | Constat sur les données locales | Suite |
|---|---|---|
| #18 | T-018 en relecture, `claude/quartier-populaire-douala` à `7601c6ddaa552d9cf626de29b4cf2d448d7cb38b` | Vérifier le chargement du quartier séparément d’Akwa. |
| #34 | T-121 validée, `claude/bepanda-photos` à `298a56b1d5bdfddfe1377b5c93730f64bbda4a44` | Cette révision contient déjà celle de #18. Conserver les corrections photographiques. |
| #9 | Absente de la liste locale des PR, qui ne descend que jusqu’à #15 | Faire confirmer son statut à la date retenue. Aucune exclusion validée retrouvée. |

La liste locale mentionne aussi #16, #39 et #40 (coordination et contrôles),
#50 (dialogues) et #54 (scénario), absentes du tableau des 30 PR. Vérifier leur
éligibilité et les éventuelles inclusions indirectes avant de figer la liste.

## Points à contrôler lors de la reprise

La base commune de `6d1f30d` et `298a56b` est `0629782`. Les deux historiques
modifient huit chemins en commun. Ce relevé indique où chercher les conflits.
Seul un assemblage effectif permettra de confirmer lesquels exigent une résolution.

| Chemins sous `prototypes/ville_3d/`, sauf mention contraire | Vérification |
|---|---|
| `architecture/architecture.gd`, `residents/street_cast.gd` | Inspecter façades et habitants dans les deux quartiers. |
| `monde_interface.gd`, `world.gd` | Démarrer chaque scène et vérifier l’ordre des appels du trafic, du commerce et de la patrouille décrit dans la fiche initiale. |
| `reglages/registre.gd` | Conserver le préchargement d’Akwa et les 23 domaines existants. Vérifier les réglages de Bépanda dans F2. |
| À la racine, `ressources/README.md` et `ressources/registre.json` | Vérifier la concordance des sources et licences après réunion. |
| À la racine, `scripts/verifier-ville.sh` | Vérifier la présence des tests routes, marché, intérieurs, animaux et quartier. |

Sur la prochaine révision réunie, consigner le SHA et chaque résolution, puis importer
le projet avec Godot 4.8. Depuis `prototypes/ville_3d/`, contrôler Bépanda avec
un plafond de trois minutes par processus et examiner les journaux même en cas de code zéro.

```sh
godot --headless --path . --quit-after 120 res://quartiers/bepanda.tscn
godot --headless --path . --quit-after 600 --script res://test_quartier.gd
```

Relancer ensuite toute la suite depuis la racine avec un dossier de données isolé
par test. Relever le nombre de commandes, les erreurs et les délais dépassés.
Après validation, compléter les captures avec Bépanda puis joindre le chemin du
fichier Windows non officiel et le SHA testé.
