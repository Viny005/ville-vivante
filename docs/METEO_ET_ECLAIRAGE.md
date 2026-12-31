# Ville Vivante — météo, sol et éclairage

25 décembre 2026 · VV-03, VV-04, VV-05, VV-11, VV-12, VV-13, VV-14.

## Lot autonome pendant l'attente de Claude

Le rendu et la simulation :

- Une météo de jeu déterministe, générée par épisodes en fonction de la minute absolue, de la graine et de la configuration. Les changements automatiques sont lissés sur 18 minutes virtuelles. Une mémoire calculée des 90 minutes précédentes maintient l'humidité du sol après une averse, même avec un saut d'horloge.
- Variations du ciel, de l'éclairage ambiant, du soleil et du brouillard selon l'intensité des précipitations et l'heure ; lampadaires nocturnes et coupures de courant conservés.
- Matériaux originaux d'asphalte et de béton dont la couleur, la rugosité et la force du relief changent avec l'humidité ; réparation du matériau sec par retour aux valeurs de base, sans accumulation.
- 16 flaques irrégulières originales au bord de la chaussée, visibles lorsqu'elle est humide, et un volume de gouttes 3D autour du protagoniste. Une seule ressource MultiMesh plafonnée à 800 instances, réglage par défaut 450, mise à jour des matrices à 30 Hz et désactivation possible. Aucune collision ajoutée.
- Ralentissement des six voitures autonomes selon la pluie et le sol mouillé ; freinage préventif devant les piétons et système de dégâts existants conservés. Le plafond de vitesse sous la pluie est un choix ludique et non une recommandation de vitesse routière réelle.
- Jour, heure et météo affichés dans le HUD, même téléphone fermé.

La météo est réglable dans **F2** : mode automatique, ciel dégagé, pluie, orage (actuellement pluie forte sans éclairs ni tonnerre), graine, durée d'un épisode, probabilités de pluie et d'orage, intensité, humide, vent, brouillard, ralentissement de la circulation, maximum de gouttes et masquage des gouttes/flaques. Ces réglages sont validés, persistés et appliqués sans modifier les noms ni les missions. Le format local v2 migre le profil v1 en conservant les anciens réglages et en ajoutant les valeurs météo par défaut. Le mode ciel dégagé forcé est un réglage de prévisualisation : il sèche immédiatement le sol ; en mode automatique le séchage est progressif.

Les fréquences ne sont pas un relevé météorologique de Douala ; le calendrier saisonnier réel, l'impact sur certaines activités, les abris et intérieurs, les projections d'eau, les inondations, les nuages volumétriques, les reflets planaires et les sons météo originaux sont des extensions à traiter. Les flaques sont des maillages avec surface lisse, pas une simulation hydrologique. Le rendu Compatibility actuel n'est pas photoréaliste. Aucun changement de moteur, achat, asset tiers ou service externe.

## Export de contrôle graphique

Exporte les matériaux réellement appliqués (couleur, rugosité, transparence, métal) et les positions CPU de pluie du prototype, y compris les flaques. L'export est une copie de la scène, sans modifier la configuration enregistrée du joueur :

```sh
godot --headless --path prototypes/ville_3d --script export_preview.gd -- --verify --preview-weather=storm --export-geometry /tmp/ville-pluie.json
VV_PREVIEW_FAST=1 VV_PREVIEW_STREET_ONLY=1 blender -b --python prototypes/ville_3d/render_preview.py -- /tmp/ville-pluie.json /tmp/ville-pluie
```

`--preview-weather=clear|rain|storm` force le mode dans cette scène d'export uniquement ; `--preview-minute=1380` permet d'exporter 23:00, par exemple. Le rendu Blender réutilise la géométrie et les textures de la scène, adapte son propre éclairage et ses matériaux au profil exporté. Il reste un rendu hors moteur et ne démontre ni les FPS ni la fidélité exacte du rendu Godot. Les gouttes et matériaux sont des ressources originales du prototype.

## Vérification

Sur Godot 4.8 headless : `bash scripts/verifier-ville.sh` (code 0, aucune erreur moteur) — 47 tests Python, 17 JS, 215 contrôles Godot = **279 contrôles réussis**. Les 29 nouveaux contrôles testent graine, fréquence, transition, séchage, modes, migration v1→v2, limites, matériaux réellement modifiés, visibilité des flaques, matrice CPU des gouttes envoyée au MultiMesh (le renderer headless ne permet pas de confirmer le pixel final), position de pluie suivant le personnage, réglages F2 et circulation physique ralentie puis restaurée. L'export sous pluie forte a également généré 6 794 objets, dont 466 surfaces transparentes, asphalte à rugosité 0,24. La fluidité en rendu interactif reste à mesurer sur machine réelle. Les conditions d'acceptation complètes VV ne sont pas déclarées satisfaites.

Rendu de contrôle Blender exécuté et vérifié visuellement : JPEG 960 × 540, 32 échantillons, env. 29 s de rendu CPU. Pluie et surface sombre visibles dans la géométrie procédurale existante. Le débruitage OpenImageDenoise n'est pas disponible dans cette installation ; le rendu rapide présente du grain, reste stylisé et n'est pas une référence photoréaliste. Le premier essai avec débruitage a échoué ; le script rapide utilise maintenant un réglage compatible.
