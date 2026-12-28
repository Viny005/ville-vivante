extends RefCounted

const CLE := "tutoriel"
const TITRE := "Conseils de départ"
const CHAMPS := {
    "marche": "Marcher", "telephone": "Téléphone", "carte": "Carte",
    "rencontre": "Première rencontre", "passer": "Passer", "rejouer": "Rejouer"
}

static func defaults() -> Dictionary:
    return {
        "actif": true,
        "marche": "Fais quelques pas dans Akwa avec ZQSD ou WASD.",
        "telephone": "Appuie sur Tab pour lire tes messages en marchant.",
        "carte": "Appuie sur M pour te repérer sur la carte. Échap pour revenir.",
        "rencontre": "Range le téléphone avec Tab. Quand on t’interpelle, reste près de la personne et réponds avec H (oui) ou N (non).",
        "passer": "F1 · Passer les conseils",
        "rejouer": "F1 · Revoir les conseils"
    }

static func schema() -> Array:
    var champs := [{"id":"actif", "titre":"Afficher les conseils", "type":"bool"}]
    for cle in CHAMPS:
        champs.append({"id":cle, "titre":CHAMPS[cle], "type":"texte", "max":140})
    return champs
