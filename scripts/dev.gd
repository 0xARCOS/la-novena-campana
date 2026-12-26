extends Node
## Solo desarrollo: bot que juega la partida entera y capturas. No se exporta.
var args := []; var want_end := "tune"; var t := 0.0; var pth := PackedVector3Array(); var rp := 0.0; var log_t := 0.0; var last_n := 0; var ev := {}; var policy := "smart"; var hid := 0.0; var stuck := 0.0; var lp := Vector3.ZERO; var hunts := 0; var was_hunt := false; var dd0 := 0
func _ready() -> void:
	process_priority = -10
	if "--dbg" in args:
		for p in [Vector3(-27.4,-3,47.5),Vector3(-27,-3,48.1),Vector3(-26.6,-3,48.8)]:
			print(p, G.world.resolve(p,p.y))
			for b in G.world.blocks:
				var q: Vector2 = Vector2(p.x,p.z)-b.c
				if q.length() < 4.5 and p.y > b.y0 and p.y < b.y1: print("   ", b)
		get_tree().quit(); return
	if "--touch" in args: touch_test(); return
	if "--hunt" in args: hunt_test(); return
	if "--drop" in args: drop_test(); return
	if "--shot" in args: shots(); return
	for a in args:
		if a.begins_with("--end="): want_end = a.substr(6)
		if a.begins_with("--policy="): policy = a.substr(9)
		if a.begins_with("--diff="): G.cfg.diff = int(a.substr(7))
	var n := 1
	for a in args: if a.begins_with("--night="): n = int(a.substr(8))
	G.new_night(n); G.deaths = 0; G.main.start_night.call_deferred(false)
func _process(d: float) -> void:
	if not "--bot" in args: return
	t += d; var P: Player = G.player; var m = G.main
	if G.night != last_n:
		if last_n: print("N%d ok t=%.0f muertes=%d cazas=%d sustos=%s" % [last_n, t, G.deaths, hunts, G.director.log_]); G.director.log_ = []
		last_n = G.night; t = 0; hunts = 0
	if G.endings.size() and m.free_view: print("N9 ok t=%.0f muertes=%d cazas=%d sustos=%s FINAL=%s" % [t, G.deaths, hunts, G.director.log_, G.endings]); get_tree().quit(); set_process(false); return
	if t > 1500: print("ATASCADO noche %d muertes %d pos %s area %s objetivo %s froz=%s hid=%s mv=%s sp=%s cr=%s pth=%s face=%s viuda=%s" % [G.night, G.deaths, P.position, P.area, m.current(), P.frozen, P.hidden, G.hud.move, P.speed, P.crouch, pth.slice(0,3), G.director.facing, [G.widow.state,G.widow.active,G.widow.global_position,G.widow.dist(),m.busy(),m.t_fog,G.widow.saw_hide,G.widow.pth.size()]]); get_tree().quit(1); set_process(false); return
	if m.stopped or m.dying: G.hud.move = Vector2.ZERO; return
	var hunt: bool = G.widow.state == Widow.HUNT and G.widow.active
	if hunt and not was_hunt: hunts += 1
	was_hunt = hunt
	if G.hud.tuning != null: P.lamp = G.rule() != "dark"; return
	if P.hidden != null:
		hid += d; if not hunt and hid > 3: P.unhide(); hid = 0
		return
	hid = 0; var c = m.current(); var g: Vector3; var W: World = G.world
	if c is int: g = W.bells[c].stand
	elif c == "sil": g = W.bells[3].stand
	else: g = Vector3(0,0,-3.4)
	var run := false
	if hunt and policy == "smart":
		var bd := 1e9
		for h in W.hides:
			var dd: float = h.pos.distance_to(P.position)
			if h.uses < 2 and dd < bd and h.pos.distance_to(G.widow.global_position) > dd + 1.5 and absf(h.pos.y-P.position.y) < 6: bd = dd; g = h.front
		run = true
	if policy == "run": run = true
	P.crouch = G.rule() == "silence" and World.br(P.area) and not hunt
	P.lamp = policy != "smart" or G.widow.dist() > 22
	var act: String = m.find_action()
	if G.deaths != dd0: dd0 = G.deaths; pth.clear(); rp = 0
	if act.begins_with("hide") and hunt and policy == "smart": m.interact(); return
	if P.position.distance_to(g) < 1.3 or act.begins_with("tune") or act.begins_with("tea") or act.begins_with("tenth") or act.begins_with("sil"):
		if act != "" and not act.begins_with("hide") and not act.begins_with("note") and not act.begins_with("chime"): m.interact(); return
	rp -= d
	if rp <= 0 or pth.is_empty(): rp = 4; pth = W.path(P.position, g)
	while pth.size() > 1 and Vector2(pth[0].x-P.position.x, pth[0].z-P.position.z).length() < 1.0: pth.remove_at(0)
	var v := pth[0] - P.position; P.yaw = atan2(-v.x,-v.z); G.hud.move = Vector2(0, -1.0 if run else -.75)
	stuck += d
	if stuck > 6:
		if lp.distance_to(P.position) < 1.0 and not P.frozen: print("quieto t=", int(t), " en ", P.position, " area ", P.area, " hacia ", pth[0], " act ", act, " v=", P.speed, " fr=", P.frozen, " mv=", G.hud.move, " n=", pth.size(), " g=", g); rp = 0
		lp = P.position; stuck = 0
func shots() -> void:
	await get_tree().process_frame
	var pick := []; G.cfg.lang = "es"
	if "--ends" in args:
		for k in ["tune","break","rev"]:
			G.night = 9; G.done = []; G.elapsed = 100; G.main.start_night(true); G.player.place(World.Z.under+Vector3(3,0,1)); G.hud.black = 0; G.hud.obj_t = 0; await get_tree().process_frame
			RenderingServer.render_loop_enabled = false; G.main.ending(k)
			for q in [[250,"a"],[150,"b"]]:   # requiere --fixed-fps 30
				for i in q[0]: await get_tree().process_frame
				RenderingServer.render_loop_enabled = true; await get_tree().process_frame; await get_tree().process_frame; await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("/tmp/shot_%s_%s.png" % [k,q[1]]); RenderingServer.render_loop_enabled = false
			for b in G.hud.modal.find_children("*","BaseButton",true,false): b.pressed.emit()
			RenderingServer.render_loop_enabled = true
		get_tree().quit(); return
	for a in args: if a.begins_with("--v="): pick = Array(a.substr(4).split(","))
	var Z: Dictionary = World.Z; var V := {
	"start":[1,null,null],"hub":[1,Vector3(3,0,9),Vector3(-1,2.5,-4)],"garden":[1,Z.garden+Vector3(5,0,11),Z.garden+Vector3(-2,2.4,0)],"market":[2,Z.market+Vector3(-9,0,5),Z.market+Vector3(4,2.2,-2)],"library":[3,Z.library+Vector3(0,0,10),Z.library+Vector3(0,3.2,-6)],"barrio":[3,Z.barrio+Vector3(-3,0,-5),Z.barrio+Vector3(2,2.8,12)],"under":[7,Z.under+Vector3(7,0,2.5),Z.under+Vector3(-1,4.6,-.5)],"house":[2,Vector3(-1.2,0,-1.2),Vector3(1.4,1.2,-5)],
	"n5":[5,Z.garden+Vector3(5,0,11),Z.garden+Vector3(-2,2.4,0)],"n9":[9,Vector3(0,0,10),Vector3(-2,3.0,-10)],"widow":[4,Z.barrio+Vector3(8,0,-9),Z.barrio+Vector3(2,1.8,-3)],"face":[6,Z.library+Vector3(0,0,8),Z.library+Vector3(0,1.6,-6)],"tune":[2,null,null],"door":[6,Z.market+Vector3(-6,0,0),Z.market+Vector3(2,1.4,3)],"kid":[4,null,null],"hunt":[7,Z.market+Vector3(-8,0,3),Z.market+Vector3(0,1.6,0)],"menu":[2,null,null],"set":[2,null,null],"card":[2,null,null],"choice":[9,Z.under+Vector3(3,0,1),Z.under+Vector3(0,2,0)],"hide":[4,null,null],"bell":[1,null,null]}
	for k in V:
		if pick.size() and not k in pick: continue
		G.night = V[k][0]; G.done = []; G.elapsed = 100; G.main.start_night(k != "start"); G.hud.black = 0; G.hud.obj_t = 0; G.hud.title_t = 0; G.director.next_feint = 99; G.director.next_scare = 99; G.main.intro += 9
		var P: Player = G.player
		if V[k][1] != null: P.place(V[k][1]); var v: Vector3 = V[k][2] - P.head(); P.yaw = atan2(-v.x,-v.z); P.pitch = atan2(v.y, Vector2(v.x,v.z).length())
		match k:
			"widow","hunt": G.widow.grace = 99; G.widow.global_position = V[k][2] - Vector3(0,1.8,0); G.widow.state = 2 if k == "hunt" else 0; G.director.tension = 100 if k == "hunt" else 70; if k == "hunt": G.main.grace_busy = 99
			"face": G.director.face(20)
			"door": G.world.reddoor.position = V[k][2] - Vector3(0,1.4,0); G.world.reddoor.rotation.y = -PI/2-.4; G.world.reddoor.visible = true; G.main.door_t = 99
			"tune": P.place(G.world.bells[3].stand); G.main.start_tune(3,false); G.bot = true
			"bell": P.place(G.world.bells[0].stand + Vector3(2.6,0,-3)); var v2: Vector3 = G.world.bells[0].pos - P.head(); P.yaw = atan2(-v2.x,-v2.z)
			"kid": P.place(G.world.mid(2) + Vector3(3.5,0,-3.7)); G.kid.global_position = G.world.mid(2); G.kid.want = 1; G.kid.fade = 1; G.kid.say(7); var v3: Vector3 = G.kid.position + Vector3.UP - P.head(); P.yaw = atan2(-v3.x,-v3.z); P.pitch = -.15
			"menu": G.main.pause()
			"set": G.main.pause(); G.hud.settings()
			"card": G.main.stopped = true; G.hud.card(Tx.t("nightdone") % 2, Tx.t("b_2"), [[Tx.t("again"), func(): pass]], "res://assets/img/cover.jpg")
			"choice": G.main.choice()
			"hide": P.hide_in(G.world.hides[4])
		for i in 14: await get_tree().process_frame
		if k == "tune": for i in 40: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/shot_%s.png" % k)
		print(k, " dc=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tri=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		G.bot = false; get_tree().paused = false; G.main.stopped = false; G.hud.close(); G.hud.tuning = null; G.director.facing = 0; G.director.ph.visible = false; G.hud.red = 0; Sfx.loop("tune",0)
	get_tree().quit()

func hunt_test() -> void:
	policy = "smart"; args.append("--bot"); set_process(false)
	for z in ["garden","market","library","barrio","under","p1"]:
		for dd in [6.0, 12.0]:
			G.night = 7; G.done = [6]; G.elapsed = 60; G.main.start_night(true); G.deaths = 0; for h in G.world.hides: h.uses = 0
			G.main.under_open = true; for i in 10: G.world.set_open(i, true)
			G.player.place(World.Z[z]); pth.clear(); rp = 0; last_n = 7
			var a := randf()*TAU; G.widow.grace = 0; G.widow.global_position = World.Z[z] + Vector3(cos(a),0,sin(a))*dd; G.widow.hunt(); set_process(true); t = 0
			var tt := 0.0; var hidden := false
			while tt < 60 and G.deaths == 0 and G.widow.state == Widow.HUNT: await get_tree().process_frame; tt += 1/30.0; hidden = hidden or G.player.hidden != null
			set_process(false); print("CAZA %s a %d m: %s en %.1fs, llego a esconderse=%s causa=%s vio=%s" % [z, dd, "MUERE" if G.deaths else "ESCAPA", tt, hidden, G.widow.cause, G.widow.saw_hide])
			while G.main.dying: await get_tree().process_frame
	get_tree().quit()

## Soltar una campana a medias con el dedo y con la tecla E.
func drop_test() -> void:
	set_process(false); var bad := 0
	for c in [[3,false],[4,false],[4,true]]:
		G.new_night(c[0]); G.main.start_night(false); await _w(5); var b: int = G.NIGHTS[c[0]].bells[0]; G.player.place(G.world.bells[b].stand); G.main.start_tune(b, false)
		while G.hud.tuning.p < .5: await _w(1)
		var p: float = G.hud.tuning.p; await _press_drop(c[1]); var out: bool = G.hud.tuning == null; var ok: bool
		if c[0] < 4: ok = not out and G.partial.is_empty()
		else:
			var k := float(G.partial.get(str(b),0.0)); ok = out and not b in G.done and not G.player.frozen and k > p*.55 and k < p*.68
			G.main.start_tune(b, false); ok = ok and is_equal_approx(G.hud.tuning.p, k); await _w(30); await _press_drop(c[1]); ok = ok and G.partial[str(b)] >= k
			G.main.start_tune(b, false)
			while G.hud.tuning != null: await _w(1)
			ok = ok and b in G.done and G.partial.is_empty()
		print("SOLTAR noche %d %s: %s" % [c[0], "tecla E" if c[1] else "dedo", "bien" if ok else "MAL"]); bad += int(not ok)
	get_tree().quit(bad)
func _press_drop(key: bool) -> void:
	if key:
		for on in [true,false]: var e := InputEventKey.new(); e.physical_keycode = KEY_E; e.pressed = on; Input.parse_input_event(e); await _w(2)
	else:
		for on in [true,false]:   # en headless la ventana es diminuta: coordenadas del HUD, no de pantalla
			var e := InputEventScreenTouch.new(); e.index = 0; e.position = G.hud.bpos("drop"); e.pressed = on; get_viewport().push_input(e, true); await _w(2)
func _t(i: int, p: Vector2, on: bool) -> void:
	var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = on; Input.parse_input_event(e)
func _dg(i: int, a: Vector2, b: Vector2) -> void: var e := InputEventScreenDrag.new(); e.index = i; e.position = b; e.relative = b - a; Input.parse_input_event(e)
func _w(n: int) -> void: for i in n: await get_tree().process_frame
func _btn(txt: String) -> Vector2:
	for b in G.hud.modal.find_children("*", "BaseButton", true, false): if b is Ink and b.text == txt: return b.get_global_rect().get_center()
	return Vector2.ZERO
func touch_test() -> void:
	set_process(false); G.bot = false; G.cfg.lang = "es"; G.night = 1; G.done = []; G.main.start_night(false); await _w(5); var P: Player = G.player; var S: Vector2 = G.hud.size; print("pantalla ", S)
	var p0 := P.position; _t(0, Vector2(250,500), true); await _w(1); _dg(0, Vector2(250,500), Vector2(250,420)); await _w(30); print("andar con el pulgar: %.1f m" % p0.distance_to(P.position)); p0 = P.position
	var y0 := P.yaw; _t(1, Vector2(800,300), true); await _w(1); _dg(1, Vector2(800,300), Vector2(900,300)); await _w(3); print("mirar a la vez: %.2f rad" % (P.yaw-y0)); _t(1, Vector2(900,300), false)
	_dg(0, Vector2(250,420), Vector2(250,380)); await _w(30); print("correr al borde: %.1f m, vel %.1f" % [p0.distance_to(P.position), P.speed]); _t(0, Vector2(250,380), false); await _w(4)
	_t(0, G.hud.bpos("crouch"), true); await _w(2); _t(0, G.hud.bpos("crouch"), false); _t(0, G.hud.bpos("lamp"), true); await _w(2); _t(0, G.hud.bpos("lamp"), false); print("agachado=%s linterna=%s" % [P.crouch, P.lamp])
	P.lamp = true; P.crouch = false; P.place(G.world.bells[0].stand); await _w(4); print("accion: ", G.hud.act); _t(0, G.hud.bpos("act"), true); await _w(2); _t(0, G.hud.bpos("act"), false); await _w(4); print("afinando: ", G.hud.tuning != null)
	var fy := 600.0; _t(0, Vector2(640,fy), true); var n := 0
	while G.hud.tuning != null and n < 1800:
		var u = G.hud.tuning; var ny := fy - clampf((u.tg-u.v)*250, -9, 9); if ny > 5 and ny < 715: _dg(0, Vector2(640,fy), Vector2(640,ny)); fy = ny
		n += 1; await _w(1)
	_t(0, Vector2(640,fy), false); print("campana afinada con el dedo en %.1f s: %s" % [n/30.0, G.done])
	await _w(10); _t(0, Vector2(S.x/2,30), true); await _w(2); _t(0, Vector2(S.x/2,30), false); await _w(4); print("pausa: ", get_tree().paused, " menu: ", G.hud.modal != null)
	var c := _btn("Ajustes"); _t(0,c,true); await _w(2); _t(0,c,false); await _w(6); c = _btn("Dificultad: Afinador"); print("boton dificultad en ", c); _t(0,c,true); await _w(2); _t(0,c,false); await _w(6); print("dificultad -> ", G.cfg.diff)
	c = _btn("Volver"); G.hud.menu(); await _w(4); c = _btn("Seguir"); _t(0,c,true); await _w(2); _t(0,c,false); await _w(4); print("reanudado: ", not get_tree().paused); print("guardado: ", FileAccess.get_file_as_string(G.SAVE).left(120)); G.cfg.diff = 1
	G.load_game(); print("recarga -> noche ", G.night, " hechas ", G.done); DirAccess.remove_absolute(ProjectSettings.globalize_path(G.SAVE)); get_tree().quit()
