# Gestes du quotidien

Chaque habitant immobile fait un geste lié à son activité, à son rythme. Deux voisins ne
bougent plus en même temps, et personne ne garde la même pose plus de quelques secondes.

## Ce qu'on voit

| Activité | Gestes |
| --- | --- |
| Vendre | ranger l'étal, appeler un client, prendre et présenter, attendre |
| Braiser | éventer avec un carton, ranger, s'essuyer le front |
| Balayer | balai court en nervures de palmier, dos plié |
| Réparer | travailler sur un moteur posé sur un fût retourné |
| Garder | mains dans le dos, bras croisés |
| Attendre, tenir boutique, s'abriter | main sur la hanche, bras croisés, mains jointes |
| Parler, négocier | deux façons de parler, chacun son tour |

Le balai court et l'éventail de carton sont d'usage courant dans la région. Ils ont été
modelés de mémoire, sans photo : à faire confirmer par un habitant de Douala.

## Réglages (F2, page Peau, yeux et tissus)

- `gestes_varies` : 0, chacun garde le geste de base de son activité ; 1, variété complète.
- `duree_gestes` : durée moyenne d'un geste, en secondes.
- `visages_ombre` : clarté des visages à l'ombre, 0 pour l'ancien rendu.

## Fonctionnement

- `residents/street_cast.gd`, `METIERS` : activité vers famille de gestes.
- `apparence/gestuelle.gd`, `FAMILLES` : gestes possibles et part de chacun. Chaque personne a
  ses préférences, tirées de son numéro.
- `personnage_realiste.gd` : choix, durée, décalage du cycle, balai et éventail. Un bras pris
  (téléphone, parapluie, charge) impose une attente simple.
- `apparence/gestes/<modèle>.res` : 18 gestes par personnage, environ 120 Ko chacun, à part des
  modèles. Retoucher un geste ne réécrit pas les 220 Mo de modèles.
- `apparence/peau.gdshader`, `renvoi` : lumière renvoyée par le sol, nulle la nuit, plus faible
  sous la pluie. C'est une approximation, pas un calcul de rebond réel.

## Refaire les gestes

```sh
python3 tools/modeles/cast.py maya                       # construit /tmp/work/glb/maya.blend
python3 tools/modeles/gestes.py /tmp/work/glb/maya.blend /tmp/work/gestes/maya.glb
godot --headless --path prototypes/ville_3d --script res://apparence/assembler_gestes.gd -- /tmp/work/gestes maya
```

Les mains suivent la corpulence de chaque modèle : à refaire si le corps ou les habits changent
beaucoup. Contrôles : `test_gestes.gd`.

## Limites

- Les mains ne saisissent pas réellement les fruits.
- La personne qui braise est encore devant une table de fruits : le foyer relève du lot du marché.
- Images par seconde non mesurées : pas de carte graphique dans l'environnement de travail.
