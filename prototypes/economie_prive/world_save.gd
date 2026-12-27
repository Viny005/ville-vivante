extends RefCounted
## Sauvegardes de progression, distinctes de game_config.gd.
## Trois slots fixes, JSON pur versionné et vérifié par empreinte SHA-256.
## Une écriture est un remplacement local (temporaire dans le même dossier).
## La dernière version valide du primaire est conservée dans .bak.
## Une écriture protégée conserve aussi la génération courante dans .mirror.
## Service mono-écrivain ; l'empreinte détecte les corruptions, pas la triche.
const DEFAULT_DIRECTORY := "user://ville_vivante_saves"
const TEST_PREFIX := "user://vv_world_save_test_"
const FORMAT := "ville-vivante.world"
const VERSION := 1
const MAX_FILE_BYTES := 8 * 1024 * 1024
const MAX_PAYLOAD_BYTES := 6 * 1024 * 1024
const MAX_NUMBER := 9000000000000000.0
const MAX_DEPTH := 24
const MAX_NODES := 250000
const MAX_STRING := 16384
const MAX_KEY := 160
var directory: String
var last_error := ""
var last_recovered := false
## Source du dernier chargement/rétablissement : primary, mirror, backup ou vide.
var last_recovery_source := ""
## Vrai si le primaire a été validé et écrit, mais pas son miroir. Ne pas rejouer.
var last_degraded := false

## Injecter un dossier de test dédié sans toucher au profil joueur.
## Ni ce chemin ni les chemins de slots ne proviennent d'une sauvegarde.
func _init(base_directory: String = DEFAULT_DIRECTORY) -> void:
    directory = base_directory

func _valid_root() -> bool:
    if directory == DEFAULT_DIRECTORY:
        return true
    if not directory.begins_with(TEST_PREFIX) or directory.length()<=TEST_PREFIX.length() or directory.length()>100:
        return false
    var suffix := directory.substr(TEST_PREFIX.length())
    for i in suffix.length():
        var c := suffix.unicode_at(i)
        if not ((c>=48 and c<=57) or (c>=65 and c<=90) or (c>=97 and c<=122) or c==95 or c==45):
            return false
    return true

func _slot_name(slot: int, backup: bool) -> String:
    return "slot-%d.%s" % [slot, "bak" if backup else "json"]

func _path(slot: int, backup: bool = false) -> String:
    return directory.path_join(_slot_name(slot, backup))

func _mirror_path(slot: int) -> String:
    return directory.path_join("slot-%d.mirror" % slot)

func _prepare(slot: Variant, create: bool) -> bool:
    last_error = ""
    last_recovered = false
    last_recovery_source = ""
    last_degraded = false
    if not (slot is int) or slot not in [1,2,3]:
        last_error = "Slot invalide (1, 2 ou 3)."
        return false
    if not _valid_root():
        last_error = "Dossier de sauvegarde non autorisé."
        return false
    var userdata := DirAccess.open("user://")
    if userdata==null or userdata.is_link(directory.trim_prefix("user://")):
        last_error = "Dossier de sauvegarde inaccessible ou lien symbolique refusé."
        return false
    if create and not DirAccess.dir_exists_absolute(directory):
        if DirAccess.make_dir_recursive_absolute(directory)!=OK:
            last_error = "Impossible de créer le dossier de sauvegarde."
            return false
    if DirAccess.dir_exists_absolute(directory):
        var root := DirAccess.open(directory)
        if root==null:
            last_error = "Dossier de sauvegarde inaccessible."
            return false
        for name in [_slot_name(slot,false),_slot_name(slot,true),_mirror_path(slot).get_file()]:
            if root.is_link(name):
                last_error = "Lien symbolique refusé pour un slot."
                return false
    return true

func _valid_key(value: Variant) -> bool:
    if not (value is String) or value.is_empty() or value.length()>MAX_KEY:
        return false
    for i in value.length():
        if value.unicode_at(i)<32 or value.unicode_at(i)==127:
            return false
    return true

## Vérifie la structure AVANT stringify (RefCounted, NaN, Vector3, cycles,
## profondeur excessive ou clés non textuelles doivent être refusés).
func _json_tree(value: Variant, depth: int, budget: Array) -> bool:
    budget[0] -= 1
    if depth>MAX_DEPTH or budget[0]<0:
        return false
    if value==null or value is bool:
        return true
    if value is int or value is float:
        return is_finite(float(value)) and absf(float(value))<=MAX_NUMBER
    if value is String:
        return value.length()<=MAX_STRING
    if value is Array:
        if value.size()>budget[0]:
            return false
        for child in value:
            if not _json_tree(child,depth+1,budget):
                return false
        return true
    if value is Dictionary:
        if value.size()>budget[0]:
            return false
        for key in value:
            if not _valid_key(key) or not _json_tree(value[key],depth+1,budget):
                return false
        return true
    return false

func _valid_payload(payload: Variant, validator: Callable) -> bool:
    if not (payload is Dictionary) or payload.is_empty() or not _json_tree(payload,0,[MAX_NODES]):
        return false
    if not validator.is_null():
        if not validator.is_valid():
            return false
        # Le validateur ne doit pas modifier l'état transmis.
        var verdict: Variant = validator.call(payload.duplicate(true))
        return verdict is bool and verdict
    return true

func _encode(payload: Variant) -> PackedByteArray:
    if not _valid_payload(payload,Callable()):
        return PackedByteArray()
    var payload_json := JSON.stringify(payload,"",true,true)
    if payload_json.to_utf8_buffer().size()>MAX_PAYLOAD_BYTES:
        return PackedByteArray()
    # Empreinte du texte exact: les nombres JSON lus par Godot deviennent des
    # floats et ne doivent pas être re-sérialisés pour comparer l'empreinte.
    var envelope := {"format":FORMAT,"version":VERSION,"payload":payload_json,
        "sha256":payload_json.sha256_text()}
    var raw := JSON.stringify(envelope,"",true,true).to_utf8_buffer()
    if raw.size()>MAX_FILE_BYTES:
        return PackedByteArray()
    return raw

func _read_raw(path: String) -> PackedByteArray:
    if not FileAccess.file_exists(path):
        return PackedByteArray()
    var file := FileAccess.open(path,FileAccess.READ)
    if file==null:
        return PackedByteArray()
    var size := file.get_length()
    if size<=0 or size>MAX_FILE_BYTES:
        file.close()
        return PackedByteArray()
    var raw := file.get_buffer(size)
    file.close()
    if raw.size()!=size:
        return PackedByteArray()
    return raw

func _decode(raw: PackedByteArray, validator: Callable) -> Dictionary:
    if raw.is_empty() or raw.size()>MAX_FILE_BYTES:
        return {}
    # JSON.parse fournit une Object Error sans journaliser d'erreur moteur
    # lorsqu'un fichier joueur est corrompu.
    var parser := JSON.new()
    if parser.parse(raw.get_string_from_utf8())!=OK:
        return {}
    var envelope: Variant = parser.data
    if not (envelope is Dictionary) or envelope.size()!=4 or envelope.get("format")!=FORMAT:
        return {}
    var version: Variant = envelope.get("version")
    if not (version is int or version is float) or version!=VERSION:
        return {}
    var payload_json: Variant = envelope.get("payload")
    var digest: Variant = envelope.get("sha256")
    if not (payload_json is String) or not (digest is String) or digest.length()!=64:
        return {}
    if payload_json.to_utf8_buffer().size()>MAX_PAYLOAD_BYTES or payload_json.sha256_text()!=digest:
        return {}
    if parser.parse(payload_json)!=OK:
        return {}
    var payload: Variant = parser.data
    if not _valid_payload(payload,Callable()):
        return {}
    # JSON inclut un seul type numérique. Godot lit tout en floats ; restaurer
    # les valeurs entières exactes évite les erreurs de type dans les slots/IDs.
    payload = _normalize_numbers(payload)
    if not _valid_payload(payload,validator):
        return {}
    return payload

func _normalize_numbers(value: Variant) -> Variant:
    if value is float and value==floorf(value):
        return int(value)
    if value is Array:
        for i in value.size():
            value[i] = _normalize_numbers(value[i])
    elif value is Dictionary:
        for key in value:
            value[key] = _normalize_numbers(value[key])
    return value

## Fichier temporaire neuf, flush, fermeture puis rename dans le même dossier.
## Aucun remove du primaire avant rename. Nettoyage si l'écriture échoue.
func _atomic_write(path: String, raw: PackedByteArray) -> bool:
    var temporary := "%s.tmp-%s-%s" % [path,Time.get_ticks_usec(),randi()]
    var file := FileAccess.open(temporary,FileAccess.WRITE)
    if file==null:
        return false
    file.store_buffer(raw)
    file.flush()
    var error := file.get_error()
    file.close()
    if error!=OK or DirAccess.rename_absolute(temporary,path)!=OK:
        DirAccess.remove_absolute(temporary)
        return false
    return true

## Retour true seulement après remplacement réussi. Si le primaire existe,
## il doit encore être lisible/valide; sinon appeler recover_slot explicitement.
## Le validator facultatif doit retourner true pour un état cohérent en jeu.
func save(slot: Variant, payload: Variant, validator: Callable = Callable()) -> bool:
    return _save(slot,payload,validator,false)

## Même contrat booléen que save : true signifie que le primaire est engagé,
## même si l'écriture supplémentaire échoue. Lire last_degraded immédiatement.
## Un nouvel achat NE doit PAS être déclenché dans ce cas.
func save_protected(slot: Variant,payload: Variant,validator: Callable = Callable()) -> bool:
    return _save(slot,payload,validator,true)

func _save(slot: Variant,payload: Variant,validator: Callable,protect_latest: bool) -> bool:
    # Refus des données invalides avant toute création de dossier/fichier.
    if not _prepare(slot,false):
        return false
    var raw := _encode(payload)
    if raw.is_empty() or _decode(raw,validator).is_empty():
        last_error = "État de progression invalide ou trop volumineux."
        return false
    if not _prepare(slot,true):
        return false
    var primary := _path(slot)
    var backup := _path(slot,true)
    var mirror := _mirror_path(slot)
    if FileAccess.file_exists(primary):
        var previous := _read_raw(primary)
        if _decode(previous,validator).is_empty():
            last_error = "Sauvegarde primaire illisible; restauration explicite nécessaire."
            return false
        if not _atomic_write(backup,previous):
            last_error = "Impossible de conserver la copie précédente."
            return false
    elif FileAccess.file_exists(backup) or FileAccess.file_exists(mirror):
        last_error = "Copie de secours présente sans primaire; restauration explicite nécessaire."
        return false
    # Invalider un miroir ancien AVANT de publier le nouveau primaire.
    # Si la suppression échoue, l'ancien primaire reste la référence.
    if FileAccess.file_exists(mirror) and DirAccess.remove_absolute(mirror)!=OK:
        last_error = "Impossible d'invalider le miroir précédent."
        return false
    if not _atomic_write(primary,raw):
        last_error = "Échec de l'écriture; sauvegarde précédente conservée."
        return false
    if protect_latest and not _atomic_write(mirror,raw):
        last_degraded = true
        last_error = "Primaire enregistré, miroir indisponible : ne pas répéter la transaction."
    return true

## Retourne un Dictionary non vide ou {}. Consulte last_recovered et
## last_error immédiatement. Les nombres JSON entiers sont normalisés en int.
## Le chargement ne modifie aucun fichier.
func load_slot(slot: Variant, validator: Callable = Callable()) -> Dictionary:
    if not _prepare(slot,false):
        return {}
    var payload := _decode(_read_raw(_path(slot)),validator)
    if not payload.is_empty():
        last_recovery_source = "primary"
        return payload
    for candidate in [[_mirror_path(slot),"mirror"],[_path(slot,true),"backup"]]:
        payload = _decode(_read_raw(candidate[0]),validator)
        if not payload.is_empty():
            last_recovered = true
            last_recovery_source = candidate[1]
            return payload
    last_error = "Aucune sauvegarde valide dans ce slot."
    return {}

## Restauration explicite du miroir récent, sinon .bak, vers le primaire.
## Ne remplace jamais un primaire valide et ne modifie aucune copie.
func recover_slot(slot: Variant, validator: Callable = Callable()) -> bool:
    if not _prepare(slot,false):
        return false
    var primary := _path(slot)
    if not _decode(_read_raw(primary),validator).is_empty():
        last_error = "La sauvegarde primaire est déjà valide."
        return false
    for candidate in [[_mirror_path(slot),"mirror"],[_path(slot,true),"backup"]]:
        var previous := _read_raw(candidate[0])
        if _decode(previous,validator).is_empty():
            continue
        if not _atomic_write(primary,previous):
            last_error = "Échec de la restauration de secours."
            return false
        last_recovered = true
        last_recovery_source = candidate[1]
        return true
    last_error = "Aucune copie de secours valide."
    return false
