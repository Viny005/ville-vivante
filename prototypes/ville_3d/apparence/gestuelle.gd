extends RefCounted
## Quel geste montrer pour une activité donnée. Affichage seulement : le jeu demande
## une activité (« Vendre »), ce tableau propose des gestes et leur part relative.
## Les gestes eux-mêmes viennent de gestes/<modèle>.res (assembler_gestes.gd).
const Matieres = preload("res://apparence/matieres.gd")
const DOSSIER := "res://apparence/gestes/%s.res"
const FAMILLES := {
    &"Repos":{&"Repos":3.0,&"Repos_hanche":2.0,&"Repos_bras_croises":1.5,&"Repos_mains_devant":1.6,&"Repos_mains_dos":1.2,&"S_essuyer":.5},
    &"Attendre":{&"Repos":1.2,&"Repos_hanche":2.0,&"Repos_bras_croises":3.0,&"Repos_mains_devant":2.0,&"S_essuyer":.6},
    &"Garder":{&"Repos_mains_dos":4.0,&"Repos_bras_croises":2.0,&"Repos":1.0,&"Repos_mains_devant":1.0},
    &"Vendre":{&"Etal_ranger":3.0,&"Etal_appeler":1.6,&"Etal_servir":1.0,&"Repos_hanche":1.5,&"Repos_mains_devant":1.2,&"Repos_bras_croises":.6,&"S_essuyer":.5},
    &"Ranger":{&"Etal_ranger":1.0},
    &"Braiser":{&"Eventer":4.0,&"Etal_ranger":1.0,&"Repos_hanche":1.0,&"S_essuyer":1.0},
    &"Balayer":{&"Balayer":5.0,&"Repos_hanche":.6,&"S_essuyer":.8},
    &"Reparer":{&"Reparer":5.0,&"S_essuyer":.8,&"Repos_hanche":.4},
    &"Conversation":{&"Conversation":1.0,&"Conversation_hanche":1.0},
    &"Negociation":{&"Negociation":1.4,&"Conversation":.8,&"Conversation_hanche":.8},
    &"Assis":{&"Assis":1.0},&"Appel_telephone":{&"Appel_telephone":1.0},&"Telephone_main_droite":{&"Telephone_main_droite":1.0}}
## Activités sans geste du même nom : ce qu'on montre quand la variété est coupée.
const SIMPLES := {&"Attendre":&"Repos",&"Garder":&"Repos_mains_dos",&"Vendre":&"Etal_ranger",&"Ranger":&"Etal_ranger",&"Braiser":&"Eventer"}
const PALABRES: Array[StringName] = [&"Conversation",&"Negociation"]
## Un geste par personne occupée d'un bras : charge sur la tête, parapluie, téléphone.
const LIBRE := &"Repos"
static var _bibliotheques: Dictionary = {}

## Gestes du modèle complétés par ceux du quotidien, une seule fois par modèle.
static func bibliotheque(modele: String, origine: AnimationLibrary) -> AnimationLibrary:
    if not _bibliotheques.has(modele):
        var complete := AnimationLibrary.new()
        var sources: Array[AnimationLibrary] = [origine]
        if ResourceLoader.exists(DOSSIER % modele):
            sources.append(load(DOSSIER % modele))
        for source in sources:
            for nom in source.get_animation_list():
                if complete.has_animation(nom):
                    complete.remove_animation(nom)
                complete.add_animation(nom,source.get_animation(nom))
        _bibliotheques[modele] = complete
    return _bibliotheques[modele]

## Habitudes d'une personne : elle préfère certains gestes et en fait peu d'autres.
static func habitudes(graine: int) -> Dictionary:
    var alea := RandomNumberGenerator.new()
    alea.seed = hash(graine)+17
    var gouts := {}
    for famille: Dictionary in FAMILLES.values():
        for nom: StringName in famille:
            if not gouts.has(nom):
                gouts[nom] = pow(5.0,alea.randf_range(-1.0,1.0))
    return gouts

static func tirer(famille: StringName, gouts: Dictionary, precedent: StringName, alea: RandomNumberGenerator) -> StringName:
    var variete: float = Matieres.valeurs.gestes_varies
    if variete<=0.0 or not FAMILLES.has(famille):
        return SIMPLES.get(famille,famille)
    var parts: Dictionary = FAMILLES[famille]
    var poids := {}
    var total := 0.0
    for nom: StringName in parts:
        # Peu de variété : l'attitude habituelle de la personne domine davantage.
        var p := pow(float(parts[nom])*float(gouts.get(nom,1.0)),lerpf(3.0,1.0,variete))
        poids[nom] = 0.0 if nom==precedent and parts.size()>1 else p
        total += poids[nom]
    var tirage := alea.randf()*total
    for nom: StringName in poids:
        tirage -= poids[nom]
        if tirage<=0.0 and poids[nom]>0.0:
            return nom
    return parts.keys()[0]
