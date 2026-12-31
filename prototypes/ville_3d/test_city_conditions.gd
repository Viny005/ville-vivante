extends SceneTree
const City = preload("res://city_conditions.gd")
var passed := 0
var failed := 0
func check(ok: bool, name: String) -> void:
    if ok:
        passed += 1
        print("OK • ",name)
    else:
        failed += 1
        push_error(name)
func _initialize() -> void:
    var c := City.new()
    check(c.sector(Vector3(0,0,-40))=="bureaux" and c.sector(Vector3(0,0,40))=="cour","secteurs de rue distincts")
    check(c.conditions("bureaux",8*60).demand>c.conditions("bureaux",12*60).demand,"pointe du matin")
    check(c.conditions("commerces",12*60).demand>c.conditions("cour",12*60).demand,"fréquentation différenciée")
    check(c.conditions("cour",23*60).demand<c.conditions("cour",12*60).demand,"calme nocturne")
    check(c.schedule_event("commerces","power",720,35) and c.conditions("commerces",725).power==false,"coupure localisée")
    check(c.conditions("cour",725).power==true and c.conditions("commerces",755).power==true,"autres zones et rétablissement")
    check(c.service("commerces",725,true,false)=="power" and c.service("commerces",725,true,false,true)=="available","commerce avec solution de secours")
    check(c.schedule_event("cour","water",720,120) and c.service("cour",721,false,true)=="water","eau et activité indisponibles")
    check(c.service("cour",840,false,true)=="available" and c.service("cour",120,false,true)=="closed","reprise et horaires")
    check(c.schedule_event("bureaux","road",510,30) and c.conditions("bureaux",515).demand<=1.0,"incident routier borné")
    check(not c.schedule_event("inconnu","power",0,10) and not c.schedule_event("cour","water",0,0),"événement invalide refusé")
    print("BILAN ",passed," réussis / ",failed," échecs")
    quit(1 if failed>0 else 0)
