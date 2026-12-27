extends RefCounted
## État des routes par secteur, affiché dans la page des secteurs de l'atelier F2.
## Valeurs de jeu choisies d'après docs/REFERENCES_ROUTES_CAMEROUN.md, pas des mesures.
const TITRE := "État des routes par secteur"

static func defaults() -> Array:
	return [
		{"id":"bureaux","nom":"Bureaux","usure":.35,"trous":.07,"sable":.30,"marquage":.72,"dalles":.02,"dechets":.18},
		{"id":"commerces","nom":"Commerces","usure":.52,"trous":.18,"sable":.48,"marquage":.50,"dalles":.045,"dechets":.55},
		{"id":"cour","nom":"Habitat","usure":.75,"trous":.42,"sable":.75,"marquage":.24,"dalles":.10,"dechets":.60}]

static func champs() -> Array:
	return [
		{"id":"nom","titre":"Tronçon de rue","type":"texte","max":40},
		{"id":"usure","titre":"Fissures et reprises de goudron","type":"pourcent"},
		{"id":"trous","titre":"Nids-de-poule","type":"pourcent"},
		{"id":"sable","titre":"Sable et poussière","type":"pourcent"},
		{"id":"marquage","titre":"Peinture au sol encore visible","type":"pourcent"},
		{"id":"dalles","titre":"Dalles de caniveau manquantes","type":"pourcent"},
		{"id":"dechets","titre":"Déchets au bord de la rue","type":"pourcent"}]
