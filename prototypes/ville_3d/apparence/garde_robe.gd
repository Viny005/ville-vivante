extends RefCounted
## Qui porte quoi dans la rue : tenue selon l'âge, le métier et le jour.
## Une personne garde sa tenue ; seule la couleur change d'une personne à l'autre (personnage_realiste.gd, varier).
## Le tableau par métier se modifie dans F2, page Peau, yeux et tissus. Sources : docs/TENUES_DOUALA.md.
const CHAMPS := ["femme_1","femme_2","homme_1","homme_2"]
const METIERS := {
    "vendeuse_beignets":["Vente de beignets","ngo_vendeuse","passante_claudine","passant_joel","rodrigue_bendskineur"],
    "bayam_sellam":["Bayam-sellam","ngo_vendeuse","passante_claudine","rodrigue_bendskineur","barthelemy_taximan"],
    "mototaxi":["Moto-taxi","passante_nadine","passante_estelle","rodrigue_bendskineur","passant_joel"],
    "taxi":["Taxi","passante_nadine","passante_sandrine","barthelemy_taximan","passant_joel"],
    "callbox":["Call-box","passante_nadine","passante_estelle","passant_joel","rodrigue_bendskineur"],
    "coiffeuse":["Coiffure","passante_estelle","passante_nadine","passant_joel","barthelemy_taximan"],
    "mecanicien":["Mécanique","passante_nadine","passante_nadine","passant_armand","passant_armand"],
    "docker":["Port","passante_nadine","passante_estelle","passant_armand","passant_joel"],
    "cadre":["Bureau","passante_sandrine","passante_sandrine","tchoumi_affaires","tchoumi_affaires"],
    "fonctionnaire":["Administration","passante_sandrine","passante_claudine","tchoumi_affaires","barthelemy_taximan"],
    "enseignant":["Enseignement","passante_sandrine","passante_estelle","barthelemy_taximan","tchoumi_affaires"],
    "infirmiere":["Hôpital","passante_sandrine","passante_nadine","barthelemy_taximan","passant_joel"],
    "vigile":["Gardiennage","passante_sandrine","passante_nadine","barthelemy_taximan","passant_armand"],
    "couturier":["Couture","passante_claudine","passante_estelle","barthelemy_taximan","rodrigue_bendskineur"],
    "commercant":["Boutique","passante_claudine","passante_sandrine","barthelemy_taximan","passant_joel"],
    "serveuse":["Service au bar","passante_estelle","passante_nadine","passant_joel","rodrigue_bendskineur"],
    "poisson_braise":["Poisson braisé","ngo_vendeuse","passante_estelle","passant_joel","rodrigue_bendskineur"],
    "pecheur":["Pêche","ngo_vendeuse","passante_estelle","passant_joel","rodrigue_bendskineur"],
    "macon":["Chantier","passante_nadine","passante_estelle","passant_armand","passant_joel"],
    "etudiant":["Études","passante_nadine","passante_estelle","passant_joel","rodrigue_bendskineur"],
    "parent_foyer":["Foyer","ngo_vendeuse","passante_estelle","barthelemy_taximan","rodrigue_bendskineur"]}
## Visages trop jeunes pour quarante-cinq ans et plus, et tenue proche pour cet âge.
const JEUNES := {"passante_estelle":"passante_claudine","passante_nadine":"ngo_vendeuse","passante_sandrine":"passante_claudine",
    "passant_joel":"barthelemy_taximan","rodrigue_bendskineur":"passant_armand"}
## Le dimanche, une partie des adultes sort en tenue d'église ou de cérémonie.
const DIMANCHE := {"f":["passante_claudine","passante_sandrine"],"h":["tchoumi_affaires","barthelemy_taximan"]}

static func defaults() -> Array:
    var lignes := []
    for metier: String in METIERS:
        var ligne := {"id":metier,"nom":METIERS[metier][0]}
        for i in CHAMPS.size():
            ligne[CHAMPS[i]] = METIERS[metier][i+1]
        lignes.append(ligne)
    return lignes

## Un modèle d'adulte ne représente jamais un mineur : écoliers jusqu'à 13 ans, lycéens ensuite.
static func choisir(r: Dictionary, tenues: Array, dimanche: bool = false, part_dimanche: float = 0.0) -> String:
    var femme: bool = r.corps=="f"
    var age := int(r.age)
    if r.mineur:
        if age<=13:
            return "mireille_ecoliere" if femme else "junior_ecolier"
        return "lyceenne_aicha" if femme else "lyceen_boris"
    if femme and age>=62:
        return "mami_rose"
    if not femme and age>=60:
        return "eboa_notable"
    var rang := int(r.id)%2
    var choix := ""
    if dimanche and fposmod(int(r.id)*.6180339,1.0)<part_dimanche:
        choix = DIMANCHE[r.corps][rang]
    else:
        for ligne: Dictionary in tenues:
            if ligne.id==r.get("metier",""):
                choix = ligne[CHAMPS[rang+(0 if femme else 2)]]
    if choix.is_empty():
        choix = ["passante_estelle","passante_nadine"][rang] if femme else ["passant_joel","barthelemy_taximan"][rang]
    return JEUNES.get(choix,choix) if age>=45 else choix
