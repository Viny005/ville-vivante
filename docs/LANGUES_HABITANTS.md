# Les langues des habitants

Décision de Merveil, 27 décembre 2026 : certains habitants ne parlent que le français, l'anglais, le camfranglais ou le pidgin, d'autres en parlent plusieurs.

> **Aucune traduction n'a été relue par un habitant de Douala.** Les parts de chaque profil sont des estimations : aucun chiffre propre à Douala n'a été trouvé. Voir `docs/PARLER_DOUALA.md` (pull request 50).

## Profils

| Profil | Part | Français | Anglais | Camfranglais | Pidgin |
|---|---|---|---|---|---|
| Français seul | 34 % | bien | non | non | non |
| Français et camfranglais | 20 % | bien | non | bien | non |
| Français et pidgin | 16 % | bien | non | non | bien |
| Camfranglais d'abord | 8 % | un peu | non | bien | non |
| Pidgin d'abord | 8 % | un peu | non | non | bien |
| Les quatre | 6 % | bien | bien | bien | bien |
| Anglais seul | 4 % | non | bien | non | non |
| Anglais et pidgin | 4 % | un peu | bien | non | bien |

Le profil vient de la graine de la ville et de ces parts, jamais du prénom, du quartier, du métier ou de l'origine. Changer les parts dans F2 redistribue les langues.

Maya, Idriss et Nadia ont le même départ : français et camfranglais bien, anglais et pidgin un peu. À distinguer selon leur histoire.

## Comment la langue est choisie

1. La langue que les deux personnes comprennent, d'abord celle où elles sont le plus à l'aise.
2. À égalité, celle que parle le mieux la personne qui prend la parole.
3. Encore à égalité, la situation : camfranglais entre amis, pidgin à l'étal, français ailleurs.
4. Entre proches, la réponse passe parfois à une autre langue que les deux parlent bien.
5. Sans langue commune, les gestes et le prix écrit sur le téléphone remplacent la phrase. L'achat et le salut restent possibles. Deux proches sans langue commune ne parlent pas.

La langue ne change jamais un prix ni l'issue d'une rencontre.

## Réglages F2, page « Langues des habitants »

Parts, langues de chaque profil et des protagonistes, traduction française entre parenthèses (aucune, anglais et pidgin, ou camfranglais aussi), chaque réplique dans chaque langue, avec un statut « relue à Douala ». Une case vide reprend le français. La version française se modifie toujours dans « Prix et négociation » et « Vie de la rue » : si elle change, revoir aussi ses traductions.

## Pas encore fait

- Les passants écrits à la main, les missions, les patrouilles et les rencontres du téléphone restent en français.
- Un voisin qui traduit, le mélange de langues dans une même phrase, le duala et les autres langues locales.
- Le terme d'adresse selon l'âge (« la mère », « le père ») et le registre par réplique.
- Le réglage « Langue des dialogues » du menu n'est toujours relié à rien.
- Les voix.

Code : `reglages/langues.gd`, `residents/langues.gd`. Tests : `residents/test_langues.gd`, puis `residents/test_langues_rue.gd` dans la scène.
