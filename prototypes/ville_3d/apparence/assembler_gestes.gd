extends SceneTree
## Range les gestes du quotidien dans une bibliothèque par personnage, à part du
## modèle : retoucher un geste ne réécrit ni les maillages ni les textures.
## Depuis les GLB complets de tools/modeles/cast.py :
##   godot --headless --path . --script res://apparence/assembler_gestes.gd -- /tmp/work/glb id…
const SORTIE := "res://apparence/gestes/%s.res"
const GESTES := ["Repos","Repos_hanche","Repos_bras_croises","Repos_mains_devant","Repos_mains_dos","S_essuyer",
    "Conversation","Conversation_hanche","Negociation","Rire","Salut","Appel_telephone","Telephone_main_droite",
    "Etal_ranger","Etal_appeler","Etal_servir","Eventer","Balayer"]

func _init() -> void:
    var demande := OS.get_cmdline_user_args()
    DirAccess.make_dir_recursive_absolute("res://apparence/gestes")
    var echecs := 0
    for id in demande.slice(1):
        var document := GLTFDocument.new()
        var etat := GLTFState.new()
        if document.append_from_file("%s/%s.glb" % [demande[0],id],etat)!=OK:
            push_error("modèle illisible : "+id)
            echecs += 1
            continue
        var scene := document.generate_scene(etat)
        var lecteur: AnimationPlayer = scene.find_children("*","AnimationPlayer",true,false)[0]
        var gestes := AnimationLibrary.new()
        for nom: String in GESTES:
            var boucle := lecteur.has_animation(nom+"-loop")
            var source := nom+"-loop" if boucle else nom
            if not lecteur.has_animation(source):
                push_error("geste absent : %s, %s" % [id,nom])
                echecs += 1
                continue
            var geste: Animation = lecteur.get_animation(source).duplicate(true)
            geste.loop_mode = Animation.LOOP_LINEAR if boucle else Animation.LOOP_NONE
            geste.optimize()
            geste.compress()
            gestes.add_animation(nom,geste)
        ResourceSaver.save(gestes,SORTIE % id,ResourceSaver.FLAG_COMPRESS)
        scene.free()
    quit(1 if echecs>0 else 0)
