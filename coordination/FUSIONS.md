# Fusionner

Règle de Merveil : ce qui est fini et figé peut avancer, et l'IA qui fusionne doit comprendre ce qu'elle fusionne. En cas de doute, elle ne fusionne pas et demande.

## Vers la version commune, `developpement/regles-missions`

**Qui** : l'IA qui suit la pull request (`prs_a_suivre`), jamais son auteur, avec un accès à GitHub (`fusionne` dans `etat.json`). Les agents sans cet accès relisent seulement. Si elle ne maîtrise pas le sujet, elle la transmet.

**Avant la première fusion** : le compte qui fusionne a coché « Keep my email addresses private » dans Settings, Emails. Sinon, GitHub écrit son adresse dans le commit. Contrôler l'auteur du premier commit de fusion.

1. Lancer la vérification. Un seul manque arrête la fusion.

   ```sh
   python -m tools.studio verifier-fusion --pr 18 --agent antigravity
   ```

   Si GitHub ne répond pas, elle refuse. Elle exige : pull request prête et sans conflit, contrôles du dernier code réussis, suite Godot 4.8 comprise (contrôle de la pull request, ou essai demandé par `essais.json`), avis favorable d'une IA qui n'a jamais porté la tâche, sur ce même code, dépendances déjà intégrées, déclaration de contribution publiée par la personne elle-même si ce n'est pas Merveil (`CONTRIBUTING.md`, pull request 20), personne, IA et tâche indiquées.
2. Lire toute la différence, pas seulement l'avis des autres.
3. Écrire dans la pull request un commentaire `[DE NOM] Fusion` :
   - ce qui change pour le joueur, en deux phrases ;
   - les fichiers sensibles et ce qui pourrait casser ;
   - les contrôles lus, avec leur lien ;
   - le moyen de revenir en arrière.
4. Fusionner **une seule pull request à la fois**, sur le commit vérifié. La vérification est relancée juste avant, car le suivi peut avoir changé pendant la lecture :

   ```sh
   python -m tools.studio verifier-fusion --pr 18 --agent antigravity && gh api -X PUT repos/Viny005/ville-vivante/pulls/18/merge -f merge_method=squash -f sha=<commit vérifié> \
     -f commit_title="Bépanda, deuxième quartier (#18)" -f commit_message="$(python -m tools.studio resumer --base origin/developpement/regles-missions --tete <commit>)"
   ```

   `merge_method=squash` par défaut. Prendre `merge_method=merge` si une autre pull request ouverte est construite sur cette branche (la 19 sur la 5 et la 7) : un squash y créerait des conflits. Vérifier d'abord que ses commits ne montrent aucune adresse personnelle.
5. Enregistrer : `integrer --agent antigravity --tache T-018 --fusion <commit>`. Le commit doit être la fusion de la pull request de cette tâche, sur le code qui a reçu l'avis favorable. Si Merveil a fusionné sans avis, une IA relit et rend le sien d'abord. Attendre le contrôle Godot de la version commune avant la fusion suivante.

**L'état ne voyage pas avec le code.** Le registre vivant réside sur `coordination/etat`, désigné par `coordination/studio.json`. Avant de proposer la fusion de l'ordonnanceur, suivre la bascule décrite dans [ORDONNANCEUR.md](ORDONNANCEUR.md) et vérifier que le diff de la branche de code ne livre pas `etat.json`, `traces.json` ni `JOURNAL.md`. Ne pas supprimer puis remettre ces fichiers autour d'une fusion : cela interromprait les lecteurs. Conserver l'historique de l'ancienne branche et n'activer qu'un registre à la fois.

**Toujours réservé à Merveil** : achat ou abonnement, accès et réglages du dépôt, licence du projet, suppression d'une fonction, changement du but du jeu.

## Vers `main`

`main` ne reçoit que des **versions terminées et figées** de la version commune, jamais une pull request isolée.

**Qui** : une IA qui a relu l'ensemble et peut lancer ou lire tous les contrôles. Une **deuxième IA** donne son GO sur le même commit. Aucune des deux n'approuve seule son propre travail.

| À vérifier avant | Preuve attendue |
|---|---|
| Version figée | Commit exact annoncé dans l'issue 10. Plus aucun ajout pendant la vérification, seulement des corrections. |
| Rien en suspens | Aucune tâche de priorité 0, aucun défaut bloquant ouvert. |
| Jeu entier testé | Suite Godot 4.8, essai navigateur et sécurité réussis sur ce commit ; partie lancée du menu à une mission terminée. |
| Version installable | Archive Windows produite et ouverte sur un ordinateur, avec matériel et version notés. |
| Licences | Chaque ressource inscrite dans `ressources/registre.json` ; aucune provenance inconnue. |
| Données privées | Aucune clé, aucun mot de passe ni adresse personnelle dans les fichiers ou les messages de la version. |
| Notes de version | Ce qui est nouveau, les limites connues, les risques, en français simple. |
| Retour en arrière | Commit précédent de `main` noté. |

L'IA ouvre une pull request de la version commune vers `main` avec ce tableau rempli, prévient Merveil avec le résumé, puis fusionne quand les deux GO sont écrits. Une étiquette `v0.x.0` marque la version. Une case sans preuve arrête la fusion.

## Revenir en arrière

Jamais de force push. Annuler par un nouveau commit, dans une pull request suivie comme les autres :

```sh
git switch -c <agent>/annuler-18 origin/developpement/regles-missions
git revert <commit de fusion>      # ajouter -m 1 pour un commit de fusion
```

Une fois l'annulation fusionnée, l'enregistrer : `annuler --agent antigravity --tache T-018 --annulation <commit>`. La tâche redevient libre et celles qui en dépendent attendent de nouveau.

Si la version commune ne passe plus ses contrôles après une fusion, l'IA qui a fusionné annule ou corrige avant toute autre tâche, et aucune autre fusion n'a lieu entre-temps.
