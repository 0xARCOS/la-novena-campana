extends Node
## Mezcla: acorde de la ciudad, mundo cercano, amenaza y silencio dirigido.
var st := {}; var loops := {}; var pool := []; var pool2 := []; var pi := 0; var qi := 0; var amb := 1.0; var amb_t := 1.0; var chase := 0.0
const LOOPS := ["tune","drone","drone_bad","wind","breath","musicbox","chase","chase_soft"]
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for b in ["Amb","Fx","Mus"]: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, b); AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	for f in ResourceLoader.list_directory("res://assets/sfx"):
		if f.ends_with(".ogg"): st[f.get_basename()] = load("res://assets/sfx/" + f)
	for l in LOOPS: st[l].loop = true
	for i in 16:
		var p := AudioStreamPlayer3D.new(); p.bus = "Fx"; p.max_distance = 140; p.unit_size = 9; p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE; p.panning_strength = 1.6; p.attenuation_filter_cutoff_hz = 9000; add_child(p); pool.append(p)
	for i in 8: var p := AudioStreamPlayer.new(); p.bus = "Fx"; add_child(p); pool2.append(p)
	for l in [["drone","Amb"],["drone_bad","Amb"],["wind","Amb"],["musicbox","Mus"],["chase","Mus"],["chase_soft","Mus"],["tune","Fx"],["tune2","Fx"]]:
		var p := AudioStreamPlayer.new(); p.bus = l[1]; p.stream = st["tune" if l[0] == "tune2" else l[0]]; p.volume_db = -80; add_child(p); loops[l[0]] = p
	for l in ["drone","drone_bad","wind"]: loops[l].play()
func p2(n: String, db := 0.0, pitch := 1.0) -> void:
	var p: AudioStreamPlayer = pool2[qi]; qi = (qi + 1) % pool2.size(); p.stream = st[n]; p.volume_db = db; p.pitch_scale = pitch; p.play()
func p3(n: String, pos: Vector3, db := 0.0, pitch := 1.0, cap := "") -> void:
	var p: AudioStreamPlayer3D = pool[pi]; pi = (pi + 1) % pool.size(); p.stream = st[n]; p.volume_db = db; p.pitch_scale = pitch; p.global_position = pos; p.play()
	if cap != "" and G.hud: G.hud.caption(cap, pos)
func loop(n: String, vol: float, pitch := 1.0) -> void:
	var p: AudioStreamPlayer = loops[n]; p.pitch_scale = maxf(pitch, .05); p.volume_db = linear_to_db(maxf(vol, .0001))
	if vol > .002 and not p.playing: p.play()
	elif vol <= .002 and p.playing and not n in ["drone","drone_bad","wind"]: p.stop()
func hush(sec: float) -> void: amb_t = 0.0; amb = minf(amb, .15); get_tree().create_timer(sec).timeout.connect(func(): amb_t = 1.0)
func _process(d: float) -> void:
	amb = move_toward(amb, amb_t, d * (4.0 if amb_t < amb else .4))
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(G.cfg.vol, .0001)))
	AudioServer.set_bus_volume_db(1, linear_to_db(maxf(amb, .0001)))
