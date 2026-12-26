class_name Director extends Node3D
## Director de sustos: mide la tensión y decide cuándo gastarla. Seis familias, nunca dos iguales seguidas.
var tension := 25.0; var dim := 0.0; var dim_t := 0.0; var peak := 0.0
var next_feint := 25.0; var next_scare := 60.0; var last_fam := ""; var places := []; var minor := 0; var big_done := false; var big_wait := -1.0
var ph: WidowBody; var ph_t := 0.0; var ph_seen := 0.0; var facing := 0.0; var shake := 0.0; var hand: Node3D; var claws: Node3D; var cat: Node3D; var hand_t := 0.0; var refuge_done := false; var log_ := []
func _ready() -> void:
	ph = WidowBody.new(); add_child(ph); ph.visible = false
	var S := Color(.8,.8,.82); var k := Kit.new()
	k.beam(Vector3(.05,-.02,.3), Vector3(.35,.25,1.0), .1, Color(.05,.05,.06)); k.box(Vector3.ZERO, Vector3(.12,.05,.2), S)
	for f in 5: var o := Vector3((f-2)*.028,0,-.1); var kn := o + Vector3((f-2)*.03,.035,-.17); k.beam(o, kn, .026, S); k.beam(kn, kn + Vector3((f-2)*.018,-.06,-.17), .02, S)
	hand = k.node(self); hand.visible = false
	claws = Node3D.new(); ph.add_child(claws)
	for sd in [-1,1]:
		k = Kit.new(); var pl := Vector3(.25*sd,2.24,.4); k.beam(Vector3(.42*sd,1.7,.12), pl, .085, Color(.05,.05,.06)); k.box(pl + Vector3(0,.05,0), Vector3(.12,.13,.05), S, 0, Vector3(-.2,0,-.25*sd))
		for f in 5:
			var o := pl + Vector3((f-2)*.03,.1,0); var kn := o + Vector3((f-2)*.03 + .02*sd,.17-.02*absf(f-2),.05); var tp := kn + Vector3((f-2)*.012 - .03*sd,.12,.1); k.beam(o, kn, .026, S); k.beam(kn, tp, .019, S); k.beam(tp, tp + Vector3(-.01*sd,.03,.05), .011, Color(.05,.04,.05))
		k.node(claws)
	claws.visible = false
	k = Kit.new(); var B := Color(.02,.02,.025); k.box(Vector3.ZERO, Vector3(.16,.18,.46), B); k.ball(Vector3(0,.13,.28), .11, 7, B); k.beam(Vector3(0,.05,-.22), Vector3(0,.35,-.45), .05, B)
	for s in [-.05,.05]: k.cone(Vector3(s,.2,.27), .04, .1, 4, B); k.beam(Vector3(s,-.05,.18), Vector3(s,-.22,.36), .045, B); k.beam(Vector3(s,-.05,-.18), Vector3(s,-.2,-.36), .045, B); k.ball(Vector3(s*.8,.15,.375), .018, 5, B, 7)
	cat = k.node(self); cat.visible = false
func start_night(retry := false) -> void:
	next_scare = randf_range(24,38) if G.night == 1 else randf_range(35,90); next_feint = randf_range(14,26); dim = 0; dim_t = 0; big_wait = -1; ph.visible = false; last_fam = "" if not retry else last_fam
	if not retry: places.clear(); minor = 0; big_done = false; refuge_done = false
	tension = 25
func intensity() -> int: return G.cfg.scare
func can() -> bool: return not G.main.busy() and not G.main.stopped and G.widow.state != Widow.HUNT and facing <= 0 and G.player.hidden == null
func _process(d: float) -> void:
	if facing > 0:
		facing -= d; _pose(); G.hud.red = 1.0 if G.cfg.flash or fmod(facing, .3) > 0 else .4
		if facing <= 0: ph.visible = false; G.widow.visible = G.widow.active; G.hud.red = 0.0; G.player.frozen = false
	shake = move_toward(shake, 0, d*1.6); G.player.cam.h_offset = randf_range(-1,1)*shake*.03; G.player.cam.v_offset = randf_range(-1,1)*shake*.03
	hand_t -= d; hand.visible = hand_t > 0
	if hand.visible: hand.global_transform = G.player.cam.global_transform * Transform3D(Basis.from_euler(Vector3(.55,.5,.1)), Vector3(.34,.08 - .12*smoothstep(.35,0,hand_t),-.74))
	dim = move_toward(dim, dim_t, d*.35)
	if G.main.stopped: return
	var w: Widow = G.widow; var p: Player = G.player
	var tg := 25.0 + G.corr()*14 + (0.0 if p.lamp else 9.0) + (12.0 if p.quiet > 10 else 0.0) + dim*25
	if w.active: tg += 48.0*clampf(1 - w.dist()/32, 0, 1)
	if w.state == Widow.HUNT: tg = 100
	if G.world.in_house(p.position): tg -= 25
	peak = peak + d if tension > 97 else maxf(0, peak - d*2)
	if peak > 38: tg = minf(tg, 80)
	tension = move_toward(tension, clampf(tg,25,100), d*(14 if tg > tension else 5))
	if ph.visible and facing <= 0:
		ph_t -= d; var v := (ph.global_position + Vector3(0,1.8,0) - p.head()).normalized()
		if v.dot(p.fwd()) > .94: ph_seen += d
		if ph_seen > .22 or ph_t <= 0: ph.visible = false
	if G.main.busy(): return
	if big_wait >= 0: _big_tick(d); return
	if w.state == Widow.HUNT: return
	next_feint -= d; next_scare -= d
	if not can(): return
	if not big_done and G.elapsed > 130 and G.done.size() >= 1 and tension > (34 if G.night < 4 else 44) and not G.world.in_house(p.position) and not World.br(p.area): big_wait = 0; dim_t = 1; _feint(); return
	if next_scare <= 0: next_scare = randf_range(45, 75 if G.night == 1 else (120 if G.night < 6 else 95)); _scare()
	elif next_feint <= 0: next_feint = randf_range(14,34); _feint()
func _side(deg: float, r: float) -> Vector3:
	var f: Vector3 = G.player.fwd(); f.y = 0; return G.player.position + f.normalized().rotated(Vector3.UP, deg_to_rad(deg)) * r
func _feint() -> void:
	log_.append("feint")
	match randi() % 5:
		0: Sfx.p3("creak", _side(randf_range(90,270), 5) + Vector3.UP, -5, randf_range(.8,1.1), "cap_creak")
		1: dim_t = .8; Sfx.p2("flies", -16); G.main.later(4.0, func(): dim_t = 0.0)
		2: if not G.widow.active or G.widow.dist() > 40: G.kid.appear(); G.kid.say(7); G.main.later(3.5, func(): G.kid.stop())
		3: Sfx.p3("jingle%d" % (randi()%3), _side(180,7) + Vector3.UP, -8, .8, "cap_jingle")
		4: Sfx.p3("breath", _side([-90.0,90.0].pick_random(), 4) + Vector3.UP, -6, .9, "cap_breath"); var pl: AudioStreamPlayer3D = Sfx.pool[(Sfx.pi+15)%16]; G.main.later(3.0, func(): pl.stop())
func _scare() -> void:
	var fam := ["falso","reojo","sonoro"]; fam.erase(last_fam)
	if intensity() == 2: fam = ["reojo"] if last_fam != "reojo" else ["sonoro"]
	var pick: String = fam.pick_random(); var key: String = pick + G.player.zone
	if key in places or minor >= 10: _feint(); return
	places.append(key); last_fam = pick; minor += 1; log_.append(pick); G.stat("scare")
	match pick:
		"falso":
			Sfx.p3("creak", _side(35,3) + Vector3.UP, -7, 1.3, "cap_creak")
			G.main.later(1.1, func():
				var a := _side(48,2.6) + Vector3(0,.5,0); var b := _side(-55,3.2) + Vector3(0,.2,0); cat.visible = true; cat.global_position = a; cat.look_at(a*2 - b); var tw := create_tween(); tw.tween_method(func(t: float): cat.global_position = a.lerp(b,t) + Vector3(0,sin(PI*t)*1.1,0), 0.0, 1.0, .5); tw.tween_callback(func(): cat.visible = false)
				Sfx.p3("cat", a, 0 if intensity() == 0 else -5, 1.0, "cap_cat"); Sfx.p2("chimes", -4 if G.player.zone == "market" else -14); jolt(.5); G.main.noise(G.player.position, 1.0, "cat"))
		"reojo": show_far([-58.0,58.0].pick_random(), randf_range(10,15)); G.player.flicker = .5
		"sonoro":
			Sfx.hush(2.0); G.main.later(1.2, func(): Sfx.p3("ivo", _side(180,1.1) + Vector3(0,1.6,0), 1 if intensity() == 0 else -5, 1.0, "cap_ivo"); G.vib(70,.7); dim_t = .7; G.main.later(5.0, func(): dim_t = 0.0))
func show_far(deg: float, r: float) -> void:
	ph.visible = true; ph.still("idle", 1.0); ph.pose.jaw = 0; claws.visible = false; ph_t = 6; ph_seen = 0; ph.global_position = _side(deg, r); ph.look_at(ph.global_position*2 - Vector3(G.player.position.x, ph.global_position.y, G.player.position.z)); ph.scale = Vector3.ONE
func jolt(a: float) -> void:
	shake = a * (1.0 if intensity() == 0 else .3); G.vib(int(140*a), a)
## Mientras afinas: máxima vulnerabilidad.
func hands() -> void:
	if last_fam == "manos" or intensity() == 2 or "manos" in places: return
	last_fam = "manos"; places.append("manos"); log_.append("manos"); G.stat("scare"); hand_t = 1.7; Sfx.p2("hand", 0 if intensity() == 0 else -8); G.hud.caption("cap_hand", null); jolt(.55)
func refuge() -> void:
	if refuge_done or not G.night in [4,8]: return
	refuge_done = true; last_fam = "refugio"; log_.append("refugio"); Sfx.hush(2.5); G.main.later(1.6, func(): Sfx.p2("sip", -2); if intensity() < 2: Sfx.p2("sting", -9))
## El grande: 20 s de anticipación, 3 de silencio y luego ella.
func _big_tick(d: float) -> void:
	if G.widow.state == Widow.HUNT: big_wait = -1; dim_t = 0; return
	var o := big_wait; big_wait += d
	if o < 7 and big_wait >= 7: Sfx.p3("ivo", _side(150,6) + Vector3.UP, -8, .7, "cap_ivo")
	if o < 13 and big_wait >= 13: Sfx.p3("bell_rev", _side(200,14) + Vector3.UP, 0, .8, "cap_bellrev")
	if o < 20 and big_wait >= 20: Sfx.hush(3.6); G.hud.caption("cap_silence", null)
	if big_wait >= 23.2:
		big_wait = -1; big_done = true; dim_t = 0; last_fam = "grande"; log_.append("grande"); G.stat("big")
		if intensity() == 2: show_far(0, 13); ph_t = 2.5
		else:
			face(.85); G.player.flicker = 2.5
			if G.widow.active: G.widow.hear(G.player.position, 1, "scare")
func face(dur: float) -> void:
	facing = dur; G.widow.visible = false; ph.visible = true;   # nunca dos Viudas a la vez
	ph.still("idle", 1.0); ph.pose.jaw = 1; G.player.frozen = true; ph.scale = Vector3.ONE; _pose(); Sfx.p2("big" if intensity() == 0 else "big_soft", -1 if intensity() == 0 else 0); jolt(1.0)
func _pose() -> void:
	var c: Camera3D = G.player.cam; var t := smoothstep(.85,.6,facing); var f := -c.global_basis.z; f.y = 0; f = f.normalized()
	claws.visible = true; ph.rotation = Vector3(0, atan2(-f.x,-f.z), 0); ph.rotate_object_local(Vector3.BACK, .13*sin(facing*40)*t + .17)
	ph.global_position = c.global_position + f*lerpf(1.2,.7,t) - ph.global_basis * Vector3(0,2.5,.0)
	G.player.pitch = lerpf(G.player.pitch, 0, .4)
