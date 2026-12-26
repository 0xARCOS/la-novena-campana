class_name Widow extends Node3D
## La Viuda: solo avanza con cada campanada, un tramo, hacia el último ruido.
enum {LISTEN, APPROACH, HUNT, LOSE}
var state := LISTEN; var active := false; var mode := 0
var noise_pos = null; var noise_age := 0.0; var gliding := false; var body: Node3D; var see := 0.0; var lost := 0.0; var saw_hide := false
var cause := "d_near"; var bridge_use := {}; var last_bridge := ""; var zdeaths := {}; var skip := false; var breath: AudioStreamPlayer3D; var pth := PackedVector3Array(); var repath := 0.0; var pulse := 0.0; var mercy := 0; var wind := 0.0; var grace := 0.0
static func model() -> Node3D:
	var n := Node3D.new(); var k := Kit.new(); var B := Color(.085,.08,.1); var S := Color(.8,.8,.82)
	k.lathe(Vector3.ZERO, [Vector2(.92,0),Vector2(.8,.25),Vector2(.62,.8),Vector2(.42,1.35),Vector2(.25,1.75),Vector2(.3,2.05),Vector2(.27,2.25),Vector2(.1,2.36)], 15, B, 0, .16, Vector2.ONE, 5)
	k.lathe(Vector3(0,1.55,0), [Vector2(.52,0),Vector2(.4,.35),Vector2(.27,.75),Vector2(.24,1.0),Vector2(.17,1.2),Vector2(.001,1.3)], 11, B.darkened(.25), 0, .1, Vector2(1,.95), 8)
	k.ball(Vector3(0,2.52,.12), .15, 9, Color(.01,.01,.012), 0, Vector3(.85,1.2,.9))
	k.outline = false
	for i in 15:
		var a := TAU*i/15; k.tri(Vector3(cos(a)*.85,.12,sin(a)*.85), Vector3(cos(a+.3)*.85,.12,sin(a+.3)*.85), Vector3(cos(a+.12)*1.12,-.18-.1*(i%3),sin(a+.12)*1.12), Vector3(cos(a),0,sin(a)), B)
	for s in [-.1,-.05,.0,.05,.1]: k.box(Vector3(s,2.32,.27), Vector3(.018,.45,.01), Color(.03,.03,.035), 0, Vector3(.1,0,s*2))
	k.outline = true
	for s in [-1,1]:
		var sh := Vector3(.26*s,2.12,.02); var el := Vector3(.46*s,1.6,.24); var wr := Vector3(.2*s + .06,1.32 + .16*s,.62)
		k.beam(sh, el, .15, B); k.beam(el, wr, .11, B)
		var bs := Basis.from_euler(Vector3(.9,.15*s,0)); k.box(wr + Vector3(0,-.04,.07), Vector3(.1,.05,.17), S, 0, Vector3(.7,0,0))
		for f in 5:
			var o := Vector3((f-2)*.03,-.09,.13); var kn: Vector3 = wr + o + bs*Vector3((f-2)*.018,.02,.16); var tp: Vector3 = kn + Vector3((f-2)*.012,-.2 - .03*(2-absf(f-2)),.06)
			k.beam(wr + o, kn, .024, S); k.beam(kn, tp, .018, S); k.beam(tp, tp + Vector3(0,-.05,.012), .01, Color(.06,.05,.06))
	var mi := k.node(n, "m"); var mt: ShaderMaterial = Kit.ink.duplicate(); mt.set_shader_parameter("rim", 1.6); mi.set_surface_override_material(0, mt)
	k = Kit.new(); k.outline = false
	for s in [-.058,.058]: k.ball(Vector3(s*1.1,2.545,.275), .03, 8, Color.WHITE, 5, Vector3(1.25,.72,.6))
	var ey := k.node(n, "eyes"); mt = Kit.ink.duplicate(); mt.set_shader_parameter("glow", 1.8); ey.set_surface_override_material(0, mt)
	return n
func _ready() -> void:
	body = model(); add_child(body); breath = AudioStreamPlayer3D.new(); breath.stream = Sfx.st["breath"]; breath.bus = "Fx"; breath.unit_size = 5; breath.max_distance = 34; breath.panning_strength = 1.6; breath.position.y = 2.2; add_child(breath); visible = false
func dist() -> float: return global_position.distance_to(G.player.position)
func start_night() -> void:
	mode = G.NIGHTS[G.night].widow; active = mode > 0; visible = active; state = LISTEN; noise_pos = null; see = 0; bridge_use.clear(); saw_hide = false; grace = 6
	if active: global_position = _far_post(); breath.play()
	else: breath.stop()
func _far_post() -> Vector3:
	var pick = null; var bd := -1.0; var P: Vector3 = G.player.position
	var fav := ""; var m := 3
	for b in bridge_use: if bridge_use[b] > m: m = bridge_use[b]; fav = b
	var tp = G.main.target_pos(); var way := PackedVector3Array()
	if tp != null: way = G.world.path(P, tp)
	for q in G.world.perches:
		if q.b >= 7 and not G.main.under_open: continue
		var dd: float = q.p.distance_to(P); var blk := false
		for x in way: if x.distance_to(q.p) < 11: blk = true
		if blk: dd += 60   # nunca se planta en tu único camino
		if "b%d" % q.b == fav and dd > 24: return q.p
		var sc := -absf(dd - 34)
		if pick == null or sc > bd: bd = sc; pick = q.p
	return pick
func hear(p: Vector3, loud: float, kind: String) -> void:
	if not active or loud < .5: return
	if noise_pos == null or noise_pos.distance_to(p) > 1: noise_pos = p; noise_age = 0
	if mode == 2 and kind == "run" and grace <= 0 and state != HUNT and p.distance_to(global_position) < 9 and p.distance_to(G.player.position) < 2: cause = "d_run"; hunt()
## Una campana ha sonado: un tramo.
func strike() -> void:
	if not active or gliding or state == HUNT: return
	# Si la dejas muy atrás reaparece cerca de tu objetivo, siempre lejos de ti. Ese es su tramo.
	if G.night >= 5 and dist() > 45:
		var q = _patrol()
		if q != null and q.distance_to(G.player.position) > 30: global_position = q; noise_pos = null; state = LISTEN; return
	var goal = noise_pos
	if goal == null and G.rule() == "norefuge": goal = _patrol()
	if goal == null: state = LISTEN; return
	if skip: skip = false; return
	state = APPROACH
	var step: float = [5.5, 8.5, 11.0][G.cfg.diff] * pow(.82, mercy); var pt: PackedVector3Array = G.world.path(global_position, goal, true); var p := global_position; var left := step
	for q in pt:
		var dd := p.distance_to(q)
		if dd >= left: p = p.move_toward(q, left); left = 0; break
		p = q; left -= dd
	# Reglas de justicia: nunca encima de ti con un tramo; mientras afinas espera.
	var mind := 9.0 if mode == 1 else (5.0 if G.main.busy() else 3.4)
	var v: Vector3 = p - G.player.position
	if v.length() < mind: p = global_position if global_position.distance_to(G.player.position) < mind + .5 else G.player.position + (global_position - G.player.position).normalized() * mind; p.y = G.world.resolve(p, G.player.position.y)[0].y if absf(p.y-G.player.position.y) < 2 else p.y
	if noise_pos != null and noise_pos.distance_to(p) < 1.5: noise_pos = null
	glide(p)
## Punto cercano a tu objetivo, en cualquier zona. Evita tu camino siempre que haya otro sitio.
func _patrol():
	var tp = G.main.target_pos()
	if tp == null: return null
	var way: PackedVector3Array = G.world.path(G.player.position, tp); var pick = null; var bd := 1e9
	var off := 7.0 if G.rule() == "norefuge" and G.cfg.diff == 2 else 11.0   # noche 8 en difícil: más cerca, pero sin verte a oscuras (6,5 m)
	for i in G.world.graph.get_point_ids():
		if G.world.graph.is_point_disabled(i): continue
		var q: Vector3 = G.world.graph.get_point_position(i); var sc := q.distance_to(tp)
		if sc < 8: continue
		for x in way: if x.distance_to(q) < off: sc += 60; break
		if sc < bd: bd = sc; pick = q
	return pick
func glide(p: Vector3) -> void:
	gliding = true; var dd := global_position.distance_to(p)
	Sfx.p3("cloth", global_position + Vector3.UP, 0, randf_range(.8,1), "cap_cloth" if dist() < 16 else "")
	var tw := create_tween(); tw.tween_property(self, "global_position", p, 1.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(body, "rotation:x", .28, .6); tw.tween_property(body, "rotation:x", -.12, .3); tw.tween_property(body, "rotation:x", 0.0, .5)
	tw.finished.connect(func(): gliding = false)
	get_tree().create_timer(1.1, false).timeout.connect(func():
		var n := clampf(1 - dist()/45, 0, 1); Sfx.p3("widow_step", global_position + Vector3.UP, 0, lerpf(1.35,.85,n), "cap_widow"); if n > .3: G.vib(int(60+120*n), .3+.6*n))
func hunt() -> void:
	if state == HUNT or mode < 2 or not active: return
	state = HUNT; lost = 0; wind = 1.7; G.stat("hunt"); Sfx.hush(1.2); G.hud.caption("cap_silence", null); G.kid.shout_ten(); G.vib(90,.9); gliding = false
func lose() -> void:
	state = LOSE; saw_hide = false; see = 0; noise_pos = null; G.kid.stop()
	if G.main.t_fog >= 1.0: return
	get_tree().create_timer(2.0, false).timeout.connect(func(): if state == LOSE: state = LISTEN; glide(_step_away()))
func _step_away() -> Vector3:
	var pt: PackedVector3Array = G.world.path(global_position, _far_post(), true); var left := 26.0; var p := global_position
	for q in pt:
		var dd := p.distance_to(q); if dd >= left: return p.move_toward(q, left)
		p = q; left -= dd
	return p
func safe_spot() -> bool: return G.world.in_house(G.player.position) and G.rule() != "norefuge" and G.cfg.diff != 2 and G.rule() != "final"
func _process(d: float) -> void:
	if not active or G.main.stopped: Sfx.chase = 0; return
	grace -= d; noise_age += d; if noise_age > 28: noise_pos = null
	var P: Player = G.player; var v := P.position - global_position; var dd := v.length(); var tgt := atan2(v.x, v.z); body.rotation.y = lerp_angle(body.rotation.y, tgt, 1-exp(-d*(5 if state == HUNT else 1.2)))
	body.rotation.z = sin(Time.get_ticks_msec()*.0012)*.045; body.position.y = .12 + sin(Time.get_ticks_msec()*.0017)*.05
	breath.volume_db = lerpf(breath.volume_db, 2.0 if state != HUNT else -30.0, .05)
	pulse -= d
	if dd < 18 and pulse <= 0 and state != HUNT: pulse = lerpf(.7,2.2,dd/18); G.vib(35, clampf(1-dd/20,.15,.7))
	if state == HUNT:
		if safe_spot(): lose(); return
		if G.main.busy(): return
		wind -= d; repath -= d
		if P.hidden != null and not saw_hide and dd < 4.5: saw_hide = lost < .3
		if P.hidden != null and not saw_hide and P.hidden.uses < 3: lost += d
		elif P.hidden == null: lost = 0 if dd < 14 or P.quiet < 1 else lost + d
		if lost > 20: lose(); return
		var goal: Vector3 = P.position if P.hidden == null or saw_hide or P.hidden.uses >= 3 else P.position + P.hidden.look * 4.5
		if repath <= 0: repath = .5; pth = G.world.path(global_position, goal, true)
		var sp: float = [3.3, 4.1, 4.7][G.cfg.diff] * pow(.92, mercy); if G.main.t_fog >= 1.0: sp += .4
		sp *= clampf(1 - wind/1.7, 0, 1)   # el silencio es la alarma: tienes un segundo y medio
		if dd < 9 and absf(v.y) < 2.2: global_position = global_position.move_toward(goal, sp*d)
		else:
			while pth.size() > 1 and global_position.distance_to(pth[0]) < .6: pth.remove_at(0)
			if pth.size(): global_position = global_position.move_toward(pth[0], sp*d)
		if dd < 1.25 and (P.hidden == null or saw_hide or P.hidden.uses >= 3):
			if P.hidden != null and P.hidden.uses >= 3: cause = "d_hide"
			active = false; G.main.die(cause)
	elif mode == 2 and grace <= 0 and not G.main.busy() and P.hidden == null and not safe_spot():
		# Verte: cerca, o de lejos si llevas la linterna encendida.
		var rng := (13.0 if P.lamp else 6.5) * (.6 if P.crouch else 1.0)
		if dd < rng and absf(v.y) < 3: see += d * (1.6 - dd/rng); cause = "d_light" if P.lamp and dd > 6 else "d_near"
		else: see = maxf(0, see - d*.5)
		if see > 1.5: see = 0; hunt()
		if G.main.t_fog >= 1.0 and dd < 60: cause = "d_fog"; hunt()
	if P.area != last_bridge:
		last_bridge = P.area; if state == HUNT and World.br(P.area): bridge_use[P.area] = bridge_use.get(P.area,0) + 1
