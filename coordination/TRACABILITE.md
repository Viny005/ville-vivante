# Qui a fait quoi

Règle de Merveil : chaque envoi montre la personne responsable, l'IA qui a travaillé et la tâche. Résultat lisible : [journal des envois](JOURNAL.md).

## Forme commune

Trois lignes à la fin de **chaque commit** et dans la description de **chaque pull request** :

```text
Responsable: Viny005
Agent: codex
Tache: T-101
```

| Ligne | Valeur |
|---|---|
| `Responsable` | Compte GitHub de la personne : `Viny005` ou `nfabrice2011`. Jamais une adresse e-mail. |
| `Agent` | Nom exact de l'IA dans `etat.json` : `claude`, `claude-code`, `chatgpt`, `codex`, `antigravity`, `copilot`, `devin`, `grok-build`, `claude-fabrice`. `humain` pour un travail fait à la main. |
| `Tache` | Numéro de la tâche réservée, ou `aucune`. |

Avec Git :

```sh
git commit -m "Ajouter les oiseaux du Wouri" \
  --trailer "Responsable: Viny005" --trailer "Agent: codex" --trailer "Tache: T-101"
```

Les lignes ajoutées par un outil, comme `Co-Authored-By`, se placent dans le même bloc final. L'ordonnanceur signe ses propres écritures.

**Adresse de l'auteur** : utiliser celle que GitHub fournit pour rester privé, `<compte>@users.noreply.github.com`.

## Contrôles

- **Pull request** : le contrôle « Traçabilité » échoue et nomme chaque commit incomplet, agent inconnu ou mauvaise personne. Une adresse personnelle donne un avertissement, sans l'afficher.
- **Toutes les branches** : la surveillance horaire met à jour le journal et signale les manques dans le [tableau en direct](https://github.com/Viny005/ville-vivante/issues/10#issuecomment-8074786870). Elle compare la personne déclarée au compte GitHub qui a réellement poussé.
- **Commit déjà poussé sans signature** : il ne se réécrit pas. Le commit suivant, signé correctement, ajoute une ligne `Signe-Pour: <commit complet>` par commit oublié. Le contrôle accepte alors ces commits et le journal reprend l'IA et la tâche.
- Seules exceptions : les écritures de l'ordonnanceur limitées à ses trois fichiers, Dependabot sur les workflows, et une fusion qui n'ajoute rien. Une fusion qui résout un conflit se signe.
- Les commits antérieurs au 25 décembre 2026, 22 h (Paris), restent tels quels.

## Fusion en un seul commit

```sh
python -m tools.studio resumer --base origin/developpement/regles-missions --tete <commit>
```

La commande rassemble toutes les personnes, IA et tâches de la branche. Coller ces lignes à la fin du message de fusion.

## Limite

GitHub prouve quel compte a poussé. Le nom de l'IA reste une déclaration : plusieurs IA utilisent le compte de Merveil.
