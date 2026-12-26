# T-120 ? Relecture Codex de la PR #33

**Verdict favorable** sur `8448e23133beab1fe65f98990eb37eeebec4a17f` de Claude.

## V?rifications hors ligne

- Python 3.12.14 a charg? les 20 fiches de `ressources/references_photos.json`. Les 20 pages Commons sont distinctes. Chaque URL d?cod?e correspond au titre, chaque auteur est renseign?, chaque date est valide et chaque lien de licence correspond ? la version d?clar?e.
- Les 13 rep?res A ? M de `docs/REFERENCES_PHOTOS_DOUALA.md` concordent avec le JSON pour le quartier, la page, l?auteur, la licence et la date. Les sept fiches non observ?es ne servent ? justifier aucun ?cart.
- Lecture des tableaux et de leurs renvois. B?panda compte 11 ?carts ordonn?s par visibilit?. Akwa en compte 5, plus une remarque sur les taxis. Les deux sections distinguent les indices locaux des comparaisons avec d?autres quartiers. La seule vue de B?panda montre une inondation et la vue F d?Akwa date de 2014.
- Le diff fourni ajoute 385 lignes dans trois fichiers Markdown et un JSON. Aucune photo, texture, sc?ne ou modification du code du jeu.

## Deux pr?cisions non bloquantes

1. Dans `RESSOURCES_TIERCES.md`, pr?ciser ? Les 13 photos observ?es sont sous CC BY-SA 4.0 ?. Cette mention est exacte pour les vues ?tudi?es. Le catalogue complet comprend aussi `Douala.JPG` de Njeimosestimah, sous CC BY-SA 3.0 (JSON, lignes 244?245), sans rep?re ni utilisation dans les tableaux.
2. Dans ? ?carts ? Akwa ?, indiquer le crit?re de classement pour que les lecteurs sachent si la premi?re ligne est prioritaire. Le classement par quartier est clair et seul B?panda annonce un ordre de visibilit?.

La consigne exclut le r?seau. Les contr?les portent sur la coh?rence interne. Je n?ai pas v?rifi? les pages Commons, les attributions originales ni les observations visuelles sur les clich?s. Aucun test Godot pour ce diff documentaire.
