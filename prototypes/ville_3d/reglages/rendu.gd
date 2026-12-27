extends RefCounted
## Qualité graphique de départ, selon le type de carte graphique.
## Règle pure : le type de carte est un paramètre, elle se teste donc sans carte.
## Ce n'est pas un module de l'atelier (absent de Registre.DOMAINES) : le joueur
## change la qualité dans la page « Graphismes » de F2.

const BASSE := 0

## « profil_enregistre » : un fichier de réglages existe déjà. Il l'emporte
## toujours, même s'il contient la qualité par défaut.
static func qualite_de_depart(type_carte: int, profil_enregistre: bool, qualite: int) -> int:
    if profil_enregistre or type_carte!=RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU:
        return qualite
    return mini(qualite,BASSE)
