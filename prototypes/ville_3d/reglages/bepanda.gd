extends RefCounted
## Quartier de Bépanda (quartiers/bepanda.tscn). Les rues, le canal et l'emprise
## des bâtiments viennent de la carte réelle ; tout ce qui suit est réglable.
const CLE := "bepanda"
const TITRE := "Quartier Bépanda"
## Champs qui obligent à reconstruire le décor. Les autres s'appliquent en direct.
const STRUCTURE := ["graine","parpaing","baraques","etages","commerces","etals","vegetation","lampadaires"]
const NOMS := ["ALIMENTATION","CALL BOX","COIFFURE","CHEZ MAMAN ROSE","QUINCAILLERIE","COUTURE","BEIGNETS HARICOT","PRESSING","CYBER","MOULIN À ÉCRASER","PHOTO MINUTE","PIÈCES MOTO"]

static func defaults() -> Dictionary:
    var enseignes := []
    for i in NOMS.size():
        enseignes.append({"id":"boutique_%d" % (i+1),"texte":NOMS[i]})
    return {"nom":"Bépanda","lieu":"Bord du canal","ruelles":"Ruelles de Bépanda","habitants":14,"graine":2612,
        "parpaing":.34,"baraques":.65,"etages":.30,"commerces":.45,"etals":9,"vegetation":.7,"lampadaires":.5,"enseignes":enseignes}

static func schema() -> Array:
    return [
        {"id":"nom","titre":"Quartier affiché","type":"texte","max":40},
        {"id":"lieu","titre":"Lieu affiché près du canal","type":"texte","max":60},
        {"id":"ruelles","titre":"Lieu affiché ailleurs","type":"texte","max":60},
        {"id":"habitants","titre":"Habitants visibles au maximum","type":"nombre","min":0,"max":24,"pas":1},
        {"id":"parpaing","titre":"Maisons en parpaing nu","type":"pourcent"},
        {"id":"baraques","titre":"Baraques en planches et tôle près du canal","type":"pourcent"},
        {"id":"etages","titre":"Grandes parcelles bâties à étages","type":"pourcent"},
        {"id":"commerces","titre":"Rez-de-chaussée commerciaux au bord des ruelles","type":"pourcent"},
        {"id":"etals","titre":"Étals et parasols","type":"nombre","min":0,"max":24,"pas":1},
        {"id":"vegetation","titre":"Arbres et herbes","type":"pourcent"},
        {"id":"lampadaires","titre":"Poteaux équipés d'une lampe","type":"pourcent"},
        {"id":"graine","titre":"Variante du décor","type":"nombre","min":0,"max":99999,"pas":1,"aide":"Change couleurs, toits et objets, jamais les rues"},
        {"id":"enseignes","titre":"Enseignes des boutiques","type":"liste","nom":"texte","champs":[
            {"id":"texte","titre":"Texte","type":"texte","max":32,"majuscules":true}]}
    ]
