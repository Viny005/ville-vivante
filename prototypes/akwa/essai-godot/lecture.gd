extends SceneTree

# Lecture directe du format partagé dans le moteur candidat, sans graphique.
func _initialize() -> void:
    var file := ProjectSettings.globalize_path("res://").path_join("../contenu/akwa.json")
    var parsed = JSON.parse_string(FileAccess.get_file_as_string(file))
    if not parsed is Dictionary or parsed.get("format") != 1:
        push_error("Format de mission invalide")
        quit(1)
        return
    var m: Dictionary = parsed.mission
    var nodes := {}
    for step in m.nodes:
        nodes[step.id] = step
    var paths := [[0,"tour","portail",0,0,"boutique"],[0,"tour","portail",0,1,"portail"]]
    for i in paths.size():
        var node: Dictionary = nodes[m.start]
        for action in paths[i]:
            if node.has("target") and action == node.target:
                node = nodes[node.to]
            elif node.has("choices") and action is int and action < node.choices.size():
                node = nodes[node.choices[action].to]
            else:
                push_error("Action incompatible")
                quit(1)
                return
        if not node.has("end") or node.id != ["papier","image"][i] or node.end.fcfa != 1500:
            push_error("Résultat incompatible")
            quit(1)
            return
        print("OK • ",node.id," • ",parsed.items[node.end.item]," • ",parsed.people[node.end.contact])
    quit(0)
