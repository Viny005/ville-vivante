extends SceneTree

const Save = preload("res://world_save.gd")
var passed := 0
var failed := 0

func check(ok: bool, message: String) -> void:
    if ok:
        passed += 1
        print("OK • ",message)
    else:
        failed += 1
        push_error(message)

func _initialize() -> void:
    call_deferred("run")

func write_raw(path: String, raw: PackedByteArray) -> bool:
    var f := FileAccess.open(path,FileAccess.WRITE)
    if f==null:
        return false
    f.store_buffer(raw)
    f.close()
    return true

func write_text(path: String, txt: String) -> bool:
    return write_raw(path,txt.to_utf8_buffer())

func stable(data: Dictionary) -> bool:
    return data.get("minute",0)>=702 and data.get("actor",99) in [0,1,2]

func run() -> void:
    var directory := "user://vv_world_save_test_%s" % Time.get_ticks_usec()
    var store := Save.new(directory)
    var state := {"minute":712,"actor":0,"wallet":[{"cash":500,"bank":8000}],
        "position":[1.25,0.12,-4.0],"history":{"visits":["école","Bépanda"],"seen":true},"optional":null}
    var expected := state.duplicate(true)
    expected.position[2] = -4
    var primary := directory+"/slot-1.json"
    var backup := directory+"/slot-1.bak"
    check(store.load_slot(1).is_empty() and not store.last_error.is_empty(),"slot vide signalé")
    check(not DirAccess.dir_exists_absolute(directory),"lecture d'un slot vide sans création de dossier")
    check(not store.save("../outside",state) and not store.save(0,state) and not store.save(4,state) and not store.save(1.0,state) and not store.save(true,state),"slots hors plage, flottants, booléens et chemin refusés")
    check(not Save.new("res://outside").save(1,state) and not Save.new("user://vv_world_save_test_../outside").save(1,state) and not Save.new("user://autre_profil").save(1,state),"dossiers non autorisés et traversée refusés")
    check(not store.save(1,{}) and not store.save(1,[]) and not DirAccess.dir_exists_absolute(directory),"payload vide/invalide refusé sans création de dossier")
    check(not store.save(1,{"bad":Vector3.ONE}) and not store.save(1,{1:"key"}) and not store.save(1,{"bad":INF}) and not store.save(1,{"bad":NAN}) and not store.save(1,{"bad":9007199254740992}),"types non JSON, clés non textuelles et nombres hors limites refusés")
    var recursive := {}
    recursive["loop"] = recursive
    check(not store.save(1,recursive),"structure cyclique refusée sans sérialisation")
    recursive.clear()
    check(not store.save(1,{"long":"x".repeat(Save.MAX_STRING+1)}),"chaîne trop longue refusée")
    var too_deep := {"end":true}
    for i in range(Save.MAX_DEPTH+2):
        too_deep = {"more":too_deep}
    check(not store.save(1,too_deep),"profondeur excessive refusée")
    check(not store.save(1,{"minute":12,"actor":0},stable),"validation sémantique optionnelle appliquée")
    var too_many: Array = []
    too_many.resize(Save.MAX_NODES+1)
    check(not store.save(1,{"elements":too_many}),"nombre de nœuds excessif refusé")
    var oversized: Array = []
    var oversized_text := "x".repeat(Save.MAX_STRING)
    oversized.resize(int(Save.MAX_PAYLOAD_BYTES/Save.MAX_STRING)+1)
    oversized.fill(oversized_text)
    check(not store.save(1,{"elements":oversized}),"payload JSON trop volumineux refusé")
    check(store.save(1,state,stable),"première sauvegarde valide")
    check(FileAccess.file_exists(primary) and not FileAccess.file_exists(backup),"première écriture sans copie inutile")
    var loaded := store.load_slot(1,stable)
    check(loaded==expected and not store.last_recovered and store.last_error.is_empty(),"aller-retour JSON et Unicode, nombres entiers normalisés")
    loaded.history.visits.append("Changement local")
    check(store.load_slot(1)==expected,"mutation du retour sans effet sur le fichier")
    var raw1 := FileAccess.get_file_as_bytes(primary)
    var next := expected.duplicate(true)
    next.minute = 844
    next.wallet[0].cash = 2300
    check(store.save(1,next,stable) and store.load_slot(1,stable)==next,"remplacement du primaire valide")
    check(FileAccess.get_file_as_bytes(backup)==raw1,"copie exacte de la précédente sauvegarde")
    var raw2 := FileAccess.get_file_as_bytes(primary)
    check(store.save(2,state) and store.save(3,next),"slots 2 et 3 enregistrables")
    check(store.load_slot(2)==expected and store.load_slot(3)==next and store.load_slot(1)==next,"isolation des trois slots")
    check(not store.save(1,{"bad":NAN}) and FileAccess.get_file_as_bytes(primary)==raw2 and FileAccess.get_file_as_bytes(backup)==raw1,"entrée invalide préserve primaire et secours")
    check(write_text(primary,"{incomplet"),"simulation corruption syntaxique")
    check(store.load_slot(1,stable)==expected and store.last_recovered and store.last_error.is_empty(),"copie de secours en lecture seule après corruption")
    var damaged := FileAccess.get_file_as_bytes(primary)
    check(not store.save(1,next,stable) and FileAccess.get_file_as_bytes(primary)==damaged and FileAccess.get_file_as_bytes(backup)==raw1,"aucun écrasement implicite d'un primaire corrompu")
    check(store.recover_slot(1,stable) and store.last_recovered,"restauration de secours explicite")
    check(store.load_slot(1,stable)==expected and not store.last_recovered and FileAccess.get_file_as_bytes(backup)==raw1,"primaire réparé, secours conservé")
    check(not store.recover_slot(1,stable),"pas de restauration sur un primaire valide")
    check(store.save(1,next,stable),"sauvegarde reprise après récupération")
    # JSON syntaxiquement valide, mais empreinte ou version altérée.
    var env: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(primary))
    env.payload = env.payload.replace("844","845")
    check(write_text(primary,JSON.stringify(env)) and store.load_slot(1)==expected and store.last_recovered,"empreinte incohérente détectée")
    env = JSON.parse_string(raw2.get_string_from_utf8())
    env.version = 2
    check(write_text(primary,JSON.stringify(env)) and store.load_slot(1)==expected and store.last_recovered,"version future refusée, fallback")
    check(DirAccess.remove_absolute(primary)==OK and store.load_slot(1)==expected and store.last_recovered,"primaire absent, fallback")
    check(not store.save(1,next) and store.recover_slot(1,stable),"primaire absent et secours: restauration explicite")
    check(write_raw(primary,"x".repeat(Save.MAX_FILE_BYTES+1).to_utf8_buffer()) and store.load_slot(1)==expected and store.last_recovered,"fichier trop volumineux ignoré")
    check(write_text(backup,"malformé") and store.load_slot(1).is_empty() and not store.last_recovered and not store.last_error.is_empty(),"deux copies illisibles signalées")
    check(not store.recover_slot(1),"aucun secours incohérent ne peut être restauré")
    # Cas où un fichier apparaît valide mais est refusé par le domaine métier.
    var restrictive := func(data: Dictionary) -> bool: return data.get("minute",0)>10000
    check(store.load_slot(2,restrictive).is_empty(),"lecture sémantique invalide refusée")
    check(store.load_slot(2)==expected,"validation échouée sans mutation du slot")
    # Test de nettoyage et absence de temporaires résiduels.
    var dir := DirAccess.open(directory)
    var all_files := dir.get_files()
    check(all_files.size()==4 and Array(all_files).all(func(name: String): return not name.contains(".tmp-")),"aucun fichier temporaire résiduel")
    for filename in all_files:
        check(DirAccess.remove_absolute(directory.path_join(filename))==OK,"nettoyage test "+filename)
    check(DirAccess.remove_absolute(directory)==OK,"dossier jetable supprimé")
    print("BILAN SAUVEGARDES : ",passed," réussis / ",failed," échecs")
    quit(0 if failed==0 else 1)
