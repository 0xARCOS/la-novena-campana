extends Node
## Estado global, noches, ajustes y guardado continuo.
const NIGHTS := [
	{},
	{"bells":[0,1,3],"rule":"","widow":0,"fog":-22.0,"T":600.0},
	{"bells":[2,3,4],"rule":"rev","widow":1,"fog":-20.0,"T":600.0},
	{"bells":[6,5,7],"rule":"look","widow":1,"fog":-17.0,"T":600.0},
	{"bells":[7,2,4],"rule":"hunt","widow":2,"fog":-13.0,"T":600.0,"tenth":true},
	{"bells":[1,5,3,6],"rule":"dark","widow":2,"fog":-10.0,"T":640.0},
	{"bells":[2,7,4,5],"rule":"silence","widow":2,"fog":-7.0,"T":640.0},
	{"bells":[6,8,3,1],"rule":"swap","widow":2,"fog":-3.0,"T":640.0},
	{"bells":[0,7,5,4],"rule":"norefuge","widow":2,"fog":0.0,"T":640.0},
	{"bells":[4,1,7],"rule":"final","widow":2,"fog":3.0,"T":700.0,"tenth":true},
]
const SAVE := "user://vesperia.json"
var night := 1; var done := []; var best := 0; var endings := []; var notes := []; var silenced := -1
var deaths := 0; var elapsed := 0.0; var partial := {}   ## campana (texto) -> progreso guardado al soltarla esta noche
var started := false; var stats := {}
var cfg := {"lang":"es","diff":1,"scare":0,"bright":1.0,"text":1.0,"subs":true,"sens":1.0,"lefty":false,"bob":true,"vib":true,"flash":true,"vol":1.0,"quality":-1}
var main; var world: World; var player; var widow; var hud; var director; var kid
var bot := false

func _ready() -> void:
	cfg.lang = "es" if OS.get_locale_language() in ["es","ca","gl","eu"] else "en"
	load_game()
func corr() -> float: return clampf((night - 1) / 8.0, 0, 1)
func rule() -> String: return NIGHTS[night].rule
func save_game() -> void:
	if bot: return
	var f := FileAccess.open(SAVE + ".tmp", FileAccess.WRITE)
	if f == null: return
	f.store_string(JSON.stringify({"night":night,"done":done,"best":best,"endings":endings,"notes":notes,"silenced":silenced,"deaths":deaths,"elapsed":elapsed,"partial":partial,"started":started,"stats":stats,"set":cfg})); f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(SAVE + ".tmp"), ProjectSettings.globalize_path(SAVE))
func load_game() -> void:
	if not FileAccess.file_exists(SAVE): return
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if not d is Dictionary: return
	night = clampi(int(d.get("night",1)),1,9); done = (d.get("done",[]) as Array).map(func(x): return int(x)); best = int(d.get("best",0)); endings = d.get("endings",[]); notes = (d.get("notes",[]) as Array).map(func(x): return int(x)); silenced = int(d.get("silenced",-1)); deaths = int(d.get("deaths",0)); elapsed = float(d.get("elapsed",0)); partial = d.get("partial",{}); started = d.get("started",false); stats = d.get("stats",{})
	var s: Dictionary = d.get("set",{})
	for k in s:
		if cfg.has(k): cfg[k] = int(s[k]) if cfg[k] is int else s[k]
func new_night(n: int) -> void: night = n; done = []; elapsed = 0.0; partial = {}; save_game()
func vib(ms: int, amp := .6) -> void:
	if cfg.vib and not bot: Input.vibrate_handheld(ms, amp)
func stat(k: String) -> void: stats[k] = int(stats.get(k,0)) + 1
