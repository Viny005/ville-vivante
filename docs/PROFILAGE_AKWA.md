# Akwa de jour en qualité basse — T-157

**Profilage bloqué le 26 décembre 2026.** Aucune coupure mesurée. La cause des quelque 20 ms reste inconnue.

## Données antérieures

Le [relevé de la PR 30](https://github.com/Viny005/ville-vivante/pull/30#issuecomment-8084906607) porte sur Godot 4.8, Forward+, Intel Iris Xe, 1920 × 1080, ordinateur branché au repos en mode équilibré. Il indique environ 29 ms de GPU et 9 ms de rendu CPU.

| Débit publié | Durée déduite (1 000 / débit) | Écart après soustraction de 29 et 9 ms |
| --- | ---: | ---: |
| 16,5 images/s | 60,6 ms | ≈ 22,6 ms |
| 16,2 images/s | 61,7 ms | ≈ 23,7 ms |

Les valeurs de rendu sont arrondies. Le CPU peut préparer une image pendant que le GPU traite la précédente. Sans chronologie des travaux et des attentes, cette soustraction ne mesure aucun poste. Les temps de logique et de physique restent inconnus.

## Reprise hors ligne

Godot répond `4.8.stable.official.6b1d9928d`. HEAD vaut `6b97610`. L’arbre Git cible est lisible, mais 15 objets de contenu du projet manquent, dont `mesurer_fluidite.gd`, `rendu.gd` et `architecture/architecture.gd`. Le rendu diffère entre les deux révisions. Sur une copie complète, ce contrôle PowerShell doit réussir sans ligne « missing ».

```powershell
$revision = 'c25e1d531998b2ea0426cd48877e318c5e2b095d'
git --no-lazy-fetch ls-tree -r $revision prototypes/ville_3d |
    ForEach-Object { ($_ -split '\s+', 4)[2] } |
    git --no-lazy-fetch cat-file --batch-check |
    Select-String ' missing$'
```

## Essais à effectuer

Dans [world.gd](../prototypes/ville_3d/world.gd#L288), identique au commit cible, les quatre mises à jour se font dans `_physics_process`. Compter les pas par image et cumuler les durées des appels entre deux images. Ajouter le temps global de cette boucle aux quatre durées compterait deux fois la logique.

1. Reprendre la vue de jour du banc dans les conditions ci-dessus. Fixer la graine, l’heure initiale, la caméra et la synchronisation. Vérifier la résolution effective. Après 120 images de chauffe, chronométrer 300 images. Répéter trois fois en alternant témoin et variante.
2. Repartir du même état à chaque essai. Suspendre un seul bloc en gardant les objets visibles. Contrôler que la vue et le nombre d’objets dessinés restent comparables.

| Variante | Bloc à suspendre |
| --- | --- |
| Habitants | De `residents.sim.set_power` à `residents.tick` inclus, y compris les mises à jour de `standings` |
| Passants | `pedestrians.tick` |
| Circulation | `traffic.tick` avec la construction de ses arguments |
| Pluie | `update_rain`, en conservant la météo du témoin |

3. Relever séparément le temps du serveur physique et celui des scripts avec le profileur. Comparer à un essai sans simulation du serveur physique 3D en vérifiant que les scripts continuent à tourner. Relever les pistes CPU et GPU du profileur visuel. Comparer avec le dessin désactivé puis avec une échelle 3D réduite à fenêtre constante. Le premier essai coupe les deux côtés du rendu, le second teste la sensibilité au nombre de pixels. Aucun ne mesure isolément le GPU.
4. Publier pour chaque paire la durée murale moyenne par image, le nombre de pas, les temps directs, la différence témoin moins variante et la dispersion des répétitions. Examiner les attentes de présentation et de synchronisation sur la chronologie ainsi que les autres appels de la boucle, dont `body.drive`, `update_detail` et `update_hud`. Laisser non attribuée toute part sans preuve.
