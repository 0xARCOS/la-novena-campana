extends Node3D
## Director de la noche: objetivos, reglas, campanadas, niebla, muerte y finales.
var stopped := false; var t_fog := 0.0; var under_open := false; var clock := 9.0; var free_view := false; var intro := 0; var swap_left := 0; var last_side := 0.0
var note_nodes := {}; var tune_id := -1; var tune_dark := false; var auto := 0.0; var fsum := 0.0; var fn := 0; var home_in := false; var door_t := 0.0; var fogsaid := false; var savet := 0.0; var dying := false; var grace_busy := 0.0; var dev; var win := 1.0; var win_t := 1.0; var seawarp := 0.0
func _ready() -> void:
	G.main = self; get_tree().set_auto_accept_quit(true); get_tree().quit_on_go_back = false; Engine.max_fps = 60
	var args := OS.get_cmdline_user_args(); G.bot = "--bot" in args
	G.world = World.new(); add_child(G.world); var bt := Time.get_ticks_msec(); G.world.build(); if G.bot: print("mundo en %d ms" % (Time.get_ticks_msec()-bt))
	var pl := CanvasLayer.new(); pl.layer = 1; add_child(pl); var cr := ColorRect.new(); cr.set_anchors_preset(Control.PRESET_FULL_RECT); cr.mouse_filter = Control.MOUSE_FILTER_IGNORE; var pm := ShaderMaterial.new(); pm.shader = load("res://shaders/post.gdshader"); pm.set_shader_parameter("hide",0.0); cr.material = pm; pl.add_child(cr)
	var ul := CanvasLayer.new(); ul.layer = 5; add_child(ul); var hud := Hud.new(); hud.post = pm; G.hud = hud
	G.player = Player.new(); G.widow = Widow.new(); G.kid = Kid.new(); G.director = Director.new()
	for n in [G.player, G.widow, G.kid, G.director]: add_child(n)
	ul.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for z in G.world.notes:
		var k := Kit.new(); k.box(Vector3(0,.35,0), Vector3(.4,.7,.4), World.DARK, 0, Vector3.ZERO, .8); k.box(Vector3(0,.74,0), Vector3(.34,.02,.26), Color(.9,.8,.55), 2, Vector3(.1,.3,0)); var n := k.node(self); n.position = G.world.notes[z]; note_nodes[z] = n
	apply_quality()
	if G.NIGHTS.size() and args.size() and args[0] == "--bot" or "--shot" in args: dev = load("res://scripts/dev.gd").new(); dev.args = args; add_child(dev); return
	start_night(G.started)
func later(t: float, f: Callable) -> void: get_tree().create_timer(t, false).timeout.connect(f)
func busy() -> bool: return G.hud.tuning != null or G.director.facing > 0 or dying or stopped or grace_busy > 0
func noise(p: Vector3, l: float, kind: String) -> void: G.widow.hear(p, l, kind)
func apply_quality() -> void:
	var q: int = G.cfg.quality; if q < 0: q = 1
	get_viewport().scaling_3d_scale = [.55,.75,1.0][q]; get_viewport().msaa_3d = [Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][q]
# ---------- objetivos ----------
func current():
	var N: Dictionary = G.NIGHTS[G.night]
	for b in N.bells: if not b in G.done: return b
	if G.night == 9 and not 20 in G.done: return "sil"
	if N.get("tenth",false) and not 9 in G.done: return 9
	return "home"
func target_pos():
	var c = current()
	if c is int: return G.world.bells[c].pos
	if c is String and c == "home": return G.world.table_pos + Vector3.UP
	return null
func obj_text() -> String:
	var c = current()
	if c is String: return Tx.t("obj_home" if c == "home" else "obj_sil")
	return Tx.t("obj_tenth") if c == 9 else Tx.t("obj") % Tx.t("b%d" % c)
func recap() -> String:
	var c = current()
	if c is int: return Tx.t("recap") % [G.night, Tx.t("b%d" % c)]
	return Tx.t("recap_home") % G.night if c == "home" else Tx.t("night") % G.night + ". " + obj_text()
# ---------- noche ----------
func palette(c: float) -> void:
	var S := func(n, v): RenderingServer.global_shader_parameter_set(n, v)
	S.call("g_corr", c); S.call("g_fogc", Vector3(.035,.15,.18).lerp(Vector3(.23,.012,.016), c)); S.call("g_moonc", Vector3(.62,.95,.95).lerp(Vector3(1.05,.36,.3), c)); S.call("g_shadc", Vector3(.15,.31,.37).lerp(Vector3(.24,.07,.085), c)); S.call("g_fogd", lerpf(.011,.02,c))
func start_night(resume_it: bool) -> void:
	var n: int = G.night; var w: World = G.world; stopped = false
	for h in w.hides: h.uses = 0
	dying = false; free_view = false; get_tree().paused = false; G.hud.close(); G.hud.red = 0; G.hud.tuning = null; G.player.visible = true
	Sfx.loop("tune",0); Sfx.loop("tune2",0)
	wave_t = 9; RenderingServer.global_shader_parameter_set("g_bella", 0.0); palette(G.corr()); RenderingServer.global_shader_parameter_set("g_home", 0.0 if n >= 8 else 1.0); w.sky.mesh.material.set_shader_parameter("dawn", 0.0)
	under_open = n in [4,7,9]; w.set_open(6, n >= 4)
	for i in [7,8,9]: w.set_open(i, under_open)
	w.bruna.visible = n != 8; w.bruna.position = w.bruna_bell if n == 1 and not resume_it else (Vector3(-.4,0,-5.6) if n != 9 else Vector3(1.5,0,3.0)); w.bruna.rotation.y = -.6 if n == 1 and not resume_it else .2
	for i in w.portraits.size(): w.portraits[i].visible = i >= n - 1
	w.cups[1].visible = n in [4,8]
	for nb in w.neighbours: nb.arm.visible = n <= 2; nb.eyes.visible = n >= 3 and n < 6; nb.node.visible = n < 6
	win = 1; win_t = 1; w.reddoor.visible = false; door_t = 12; clock = 7; fogsaid = false; home_in = false; tune_dark = false; swap_left = 1 if G.rule() == "swap" else 0; grace_busy = 0
	for z in note_nodes: note_nodes[z].visible = not (["hub","garden","market","library","barrio","under"].find(z) in G.notes)
	w.bells[9].node.visible = n >= 4
	G.player.crouch = false; G.player.lamp = true
	if n == 1 and not resume_it and G.done.is_empty(): var a := w.mid(2); var h: Vector3 = World.Z.hub; G.player.place(a, atan2(-(h.x-a.x), -(h.z-a.z)))
	else: G.player.place(Vector3(0,0,1.0 if n == 9 else -1.6), PI)
	ndeaths = 0; G.widow.mercy = 0; G.widow.start_night(); G.director.start_night(); G.kid.stop(); G.started = true; G.hud.black = 1; G.hud.black_t = 0; intro += 1; var my := intro
	if n == 1 and not resume_it: G.hud.title_t = 9; G.hud.warn = Tx.t("warn"); later(9.5, func(): if my == intro: G.hud.objective(Tx.t("move_l" if G.cfg.lefty else "move"), 6)); later(16, func(): if my == intro and current() is int: G.hud.objective(obj_text(), 7); G.hud.say("r1",6)); later(30, func(): if my == intro: G.hud.say("i1"))
	else:
		G.hud.objective(recap() if resume_it else Tx.t("night") % n + ". " + obj_text(), 7); later(3.0, func(): if my == intro: G.hud.say("r%d" % n, 7.5)); later(16, func(): if my == intro and n < 9: G.hud.say("i%d" % n))
	G.save_game()
func _process(d: float) -> void:
	var w: World = G.world; var P: Player = G.player; w.sky.global_position = P.cam.global_position if not free_view else get_viewport().get_camera_3d().global_position
	var T: float = G.NIGHTS[G.night].T; t_fog = G.elapsed / T; var fh := lerpf(-34, G.NIGHTS[G.night].fog, pow(minf(t_fog,1), 1.6)); var cy := P.cam.global_position.y
	if stopped and seawarp != 0: fh = -34 + seawarp
	else: fh = minf(fh, cy - 1.2 + 3.0*maxf(0, t_fog - .85))
	RenderingServer.global_shader_parameter_set("g_fogh", fh); w.sea.global_position = Vector3(P.position.x, minf(fh - 3.0, cy - 4.0), P.position.z)
	if wave_t < 3.4: wave_t += d; RenderingServer.global_shader_parameter_set("g_bellt", wave_t); RenderingServer.global_shader_parameter_set("g_bella", (1.0 if G.cfg.flash else .35) * (1.0 - smoothstep(1.7, 3.3, wave_t)))
	win = move_toward(win, win_t, d*8); RenderingServer.global_shader_parameter_set("g_win", win)
	var hunt: bool = G.widow.state == Widow.HUNT and G.widow.active and not stopped; Sfx.chase = move_toward(Sfx.chase, 1.0 if hunt else 0.0, d*(1.6 if hunt else .8))
	var soft: bool = G.cfg.scare > 0; var cv := smoothstep(.55,1,Sfx.chase)*.7; Sfx.loop("chase", 0.0 if soft else cv); Sfx.loop("chase_soft", cv*.6 if soft else 0.0)
	var bad := 0.0 if current() is String else .55 + .45*G.corr(); var mus := 0.0 if hunt else 1.0
	Sfx.loop("drone", .42*(1-bad*.7)*mus, 1.0 - .12*G.corr()); Sfx.loop("drone_bad", .42*bad*mus, 1.0 - .12*G.corr()); Sfx.loop("wind", .36 if not w.in_house(P.position) else .1)
	Sfx.loop("musicbox", .22 if w.in_house(P.position) and not hunt and not stopped else (.05 if P.zone == "hub" and not hunt else 0.0), 1.0 - .055*(G.night-1))
	if stopped: return
	G.elapsed += d; grace_busy -= d; savet -= d
	if savet <= 0: savet = 5; G.save_game()
	if t_fog >= 1 and not fogsaid: fogsaid = true; G.hud.caption("cap_fog", null); Sfx.p2("fogbreath", 0); G.hud.say("d_fog")
	if P.zone == "under" and int(G.elapsed*10) % 90 == 0 and Engine.get_process_frames() % 6 == 0: Sfx.p2("fogbreath", -6)
	# flores: se cierran si corres cerca
	var fl := .15 if P.speed > 3.7 and P.zone == "garden" else 1.0; flo = lerpf(flo, fl, 1-exp(-d*2.5)); RenderingServer.global_shader_parameter_set("g_flower", flo)
	# campanadas
	clock -= d
	if clock <= 0: clock = [19.0,15.0,12.5][G.cfg.diff] + randf()*4; toll()
	# barrio: todas las ventanas se apagan a la vez
	if G.night >= 6 and P.zone == "barrio" and win_t > .5: win_t = 0; Sfx.p2("door",-3,.5); Sfx.hush(2.0)
	# entrar en casa con todo hecho
	var inh := w.in_house(P.position)
	if inh and not home_in and current() is String and current() == "home": G.director.refuge()
	home_in = inh; _red_door(d); _swap(P); _auto(d)
	if G.night == 4 and not 9 in G.done and current() is int and current() == 9 and P.zone == "under": G.done.append(9); G.hud.say("tenth_seen", 5); Sfx.p3("bell_deep", w.bells[9].pos, 4, .5, "cap_bell"); w.bells[9].swing = .12; G.director.show_far(0,7); later(6, func(): G.hud.objective(obj_text()))
var flo := 1.0; var ndeaths := 0; var wave_t := 9.0
## Anillo de luz fría desde la campana que suena: avisa de que Ella va a moverse. Sin parpadeos, llega atenuado.
## La velocidad se ajusta para alcanzarte en .8 s como mucho: Ella se mueve a los 1,1 s.
func ring(p: Vector3) -> void: wave_t = 0; RenderingServer.global_shader_parameter_set("g_bell", p); RenderingServer.global_shader_parameter_set("g_bellv", clampf(p.distance_to(G.player.position) / .8, 24, 160))
func toll() -> void:
	var w: World = G.world; var c = current(); var id := -1
	if c is int: id = c
	elif c is String and c == "sil": id = [3,2,6].pick_random()
	if G.rule() == "look" and id >= 0 and G.player.fwd().dot((w.bells[id].pos - G.player.head()).normalized()) < .8: id = -1
	var rev: bool = G.rule() == "rev" and id == 3 or id == 9
	if id < 0:
		var o := G.done.filter(func(x): return x < 9 and x != G.silenced); if o.is_empty(): o = [0]
		var q: int = o.pick_random(); Sfx.p3("bell", w.bells[q].pos, -6, w.bells[q].pitch); w.bells[q].swing = .3; id = q
	elif rev: Sfx.p3("bell_rev", w.bells[id].pos, 6, w.bells[id].pitch*.94, "cap_bellrev"); later(3.1, func(): w.bells[id].swing = .45)
	else: Sfx.p3("bell", w.bells[id].pos, 6, w.bells[id].pitch*[.92,1.07].pick_random(), "cap_bell"); w.bells[id].swing = .45
	ring(w.bells[id].pos); later(1.1, func(): G.widow.strike()); later(2.9, func(): if not stopped: G.kid.toll())
func _red_door(d: float) -> void:
	if G.night < 4: return
	var r: MeshInstance3D = G.world.reddoor; var P: Player = G.player
	if r.visible:
		var v: Vector3 = r.global_position - P.position; var seen := P.fwd().dot(v.normalized()) > .5
		if v.length() < 4.5 and not seen or v.length() > 34: r.visible = false; door_t = randf_range(15,35)
		elif v.length() < 2.6: r.visible = false; Sfx.p3("door", r.global_position, 4, .6, "cap_door"); G.hud.red = .5; later(.18, func(): G.hud.red = 0.0); door_t = randf_range(30,60); G.director.dim_t = .9; later(6, func(): G.director.dim_t = 0.0)
	else:
		door_t -= d
		if door_t <= 0 and P.zone in ["garden","market","library","barrio","under","hub"]:
			door_t = 5; var c: Vector3 = World.Z[P.zone]
			for i in 12:
				var a := randf()*TAU; var p: Vector3 = c + Vector3(cos(a),0,sin(a))*(World.RAD[P.zone]*.72); var v := p - P.position
				if P.fwd().dot(v.normalized()) < .2 and v.length() > 6 and G.world.resolve(p,p.y,.8)[0].distance_to(p) < .1: r.position = p; r.rotation.y = atan2(c.x-p.x, c.z-p.z); r.visible = true; break
func _swap(P: Player) -> void:
	if swap_left <= 0: return
	if P.area != "b1": last_side = 0; return
	var a := G.world.rim("hub", G.world.dir_deg("hub","market")); var b := G.world.rim("market", G.world.dir_deg("market","hub")); var t := (P.position-a).dot(b-a)/(b-a).length_squared() - .5
	if last_side != 0 and signf(t) != signf(last_side):
		swap_left -= 1; var a2: Vector3 = World.Z.garden; var b2: Vector3 = World.Z.barrio; var dy := atan2(-(b2.x-a2.x),-(b2.z-a2.z)) - atan2(-(b.x-a.x),-(b.z-a.z)); G.hud.black = 1; Sfx.p2("fogbreath", 2, 1.6); var m := G.world.mid(5); P.position = m; P.area = "b5"; P.yaw += dy; later(1.2, func(): G.hud.say("i7")); G.vib(160,.6); return
	last_side = t
func _auto(d: float) -> void:
	if G.cfg.quality != -1 or auto < 0: return
	auto += d; if auto > 6: fsum += d; fn += 1
	if auto > 45:
		auto = -1; var f := fn/maxf(fsum,.01)
		if f < 34: get_viewport().scaling_3d_scale = .55; get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		elif f < 52: get_viewport().scaling_3d_scale = .62; get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		else: get_viewport().scaling_3d_scale = .85
# ---------- interacción ----------
func find_action() -> String:
	var P: Player = G.player; var w: World = G.world
	if P.hidden != null: return "out"
	if dying or P.frozen: return ""
	var p := P.position; var c = current()
	for b in G.NIGHTS[G.night].bells: if not b in G.done and p.distance_to(w.bells[b].stand) < 2.0: return "tune:%d" % b
	if c is String and c == "sil":
		for b in [3,2,6]: if p.distance_to(w.bells[b].stand) < 2.0: return "sil:%d" % b
	if c is int and c == 9 and G.night == 9 and p.distance_to(w.bells[9].stand) < 3.2: return "tenth:0"
	if c is String and c == "home" and w.in_house(p) and p.distance_to(w.table_pos) < 2.2 and G.widow.state != Widow.HUNT: return "tea:0"
	for i in w.hides.size(): if p.distance_to(w.hides[i].pos) < 1.9: return "hide:%d" % i
	for z in note_nodes: if note_nodes[z].visible and p.distance_to(w.notes[z]) < 1.7: return "note:" + z
	for i in w.chimes.size(): if p.distance_to(w.chimes[i].p) < 1.5: return "chime:%d" % i
	return ""
func interact() -> void:
	var a := find_action(); var k := a.get_slice(":",0); var v := a.get_slice(":",1); var P: Player = G.player
	match k:
		"out": P.unhide()
		"tune": start_tune(int(v), false)
		"sil": start_tune(int(v), true)
		"hide": G.widow.saw_hide = G.widow.state == Widow.HUNT and G.widow.dist() < 4.5; P.hide_in(G.world.hides[int(v)])
		"note": var i: int = ["hub","garden","market","library","barrio","under"].find(v); G.notes.append(i); note_nodes[v].visible = false; Sfx.p2("ui",-4,.6); G.hud.say("n%d" % i, 8); G.save_game()
		"chime": Sfx.p3("chimes", G.world.chimes[int(v)].p + Vector3.UP, 2, 1, "cap_chimes"); noise(G.world.chimes[int(v)].p, 1, "chime")
		"tea": finish_night()
		"tenth": choice()
func start_tune(i: int, sil: bool) -> void:
	var b: Dictionary = G.world.bells[i]; var P: Player = G.player; P.frozen = true; P.look_at_t = b.pos; tune_id = i; var easy: bool = G.night == 1 and i == 0; var c := G.corr()
	var tol: float = [.13,.095,.075][G.cfg.diff]; Sfx.p3("bell", b.pos, -8, b.pitch)
	G.hud.tune_start({"id":i,"pos":b.pos,"pitch":b.pitch,"sil":sil,"easy":easy,"dark":G.rule() == "dark","tol":.17 if easy else tol,"amp":.1 if easy else lerpf(.16,.27,c),"spd":lerpf(.7,1.35,c),"need":6.0 if easy else lerpf(8.5,11.5,c),"p0":float(G.partial.get(str(i),0.0))})
## Desde la noche 4 se puede soltar una campana a medias: conserva parte de lo afinado.
const KEEP := .6
func can_drop() -> bool: return G.night >= 4 and G.hud.tuning != null and G.hud.tuning.t > .6
func tuned(i: int, ok: bool, p := 0.0) -> void:
	var P: Player = G.player; P.frozen = false; P.look_at_t = null; grace_busy = 3.0; G.widow.grace = maxf(G.widow.grace, 3.0)
	if not ok:
		var kept := maxf(float(G.partial.get(str(i),0.0)), p*KEEP); G.partial[str(i)] = kept; G.save_game(); G.hud.objective(Tx.t("kept") % int(round(kept*100)), 4); return
	G.partial.erase(str(i))
	if G.night == 9 and i in [3,2,6]:
		G.done.append(20); G.silenced = i; Sfx.p2("fall", 0); G.hud.say("silence_done"); G.hud.black = .7
	else: G.done.append(i); Sfx.p2("perfect", 0, G.world.bells[i].pitch if G.world.bells[i].pitch > .7 else 1.0); G.vib(200,.9)
	G.world.bells[i].swing = .4; clock = maxf(clock, 8); noise(G.world.bells[i].pos, 1, "tune"); G.save_game(); later(2.4, func(): G.hud.objective(obj_text()))
# ---------- muerte y final de noche ----------
func die(cause: String) -> void:
	if dying: return
	dying = true; G.deaths += 1; ndeaths += 1; var z: String = G.player.zone; var zd: Dictionary = G.widow.zdeaths; zd[z] = zd.get(z,0) + 1; G.stat("death_" + z); if G.hud.tuning != null: G.hud.tuning = null; Sfx.loop("tune",0); Sfx.loop("tune2",0)
	Sfx.chase = 0; G.player.hidden = null; Sfx.hush(1.4); await get_tree().create_timer(.35, false).timeout
	if G.cfg.scare < 2: G.director.face(.95)
	await get_tree().create_timer(.95, false).timeout; G.hud.black_t = 1; G.hud.black = 1.0 if G.cfg.scare < 2 else G.hud.black; await get_tree().create_timer(.7, false).timeout
	var u := G.elapsed; G.elapsed = minf(u, G.NIGHTS[G.night].T*maxf(.35, .75 - .1*ndeaths)); G.player.frozen = false; G.player.look_at_t = null; G.player.place(Vector3(0,0,1.0 if G.night >= 8 else -1.6), PI); G.player.crouch = false
	G.widow.mercy = clampi(ndeaths - 2, 0, 4); G.widow.start_night(); G.widow.grace = 9; G.widow.skip = zd[z] >= 3; G.director.start_night(true); fogsaid = false; dying = false; G.hud.black_t = 0; G.hud.say(cause, 6); later(5, func(): G.hud.objective(obj_text(), 5)); G.save_game()
func finish_night() -> void:
	stopped = true; Sfx.p2("sip", -2); G.hud.black_t = 1; var n: int = G.night; G.best = maxi(G.best, n); G.stat("night_%d" % n); G.widow.active = false; G.widow.breath.stop(); G.new_night(mini(n + 1, 9)); await get_tree().create_timer(1.3).timeout
	G.hud.black_t = 0; G.hud.black = 0; G.hud.card(Tx.t("nightdone") % n, Tx.t("b_%d" % n), [[Tx.t("again"), func(): start_night(false)]], "res://assets/img/cover.jpg" if n < 4 else "res://assets/img/red.jpg")
	if G.bot: await get_tree().create_timer(.2).timeout; start_night(false)
func pause() -> void:
	if stopped or G.hud.modal or dying: return
	G.save_game(); G.hud.reset_touch(); get_tree().paused = true; Sfx.amb_t = 0.0; AudioServer.set_bus_mute(AudioServer.get_bus_index("Mus"), true); AudioServer.set_bus_mute(AudioServer.get_bus_index("Fx"), true); G.hud.menu()
func resume() -> void: G.save_game(); G.hud.close(); get_tree().paused = false; Sfx.amb_t = 1.0; AudioServer.set_bus_mute(AudioServer.get_bus_index("Mus"), false); AudioServer.set_bus_mute(AudioServer.get_bus_index("Fx"), false); G.hud.objective(recap(), 4)
func _notification(w: int) -> void:
	if G.hud == null: return
	if w == NOTIFICATION_APPLICATION_PAUSED or w == NOTIFICATION_APPLICATION_FOCUS_OUT and OS.has_feature("mobile"): pause()
	elif w == NOTIFICATION_WM_GO_BACK_REQUEST:
		if get_tree().paused: resume()
		else: pause()
	elif w == NOTIFICATION_WM_CLOSE_REQUEST: G.save_game()
# ---------- finales ----------
func choice() -> void:
	stopped = true; G.widow.active = true; var c: Vector3 = World.Z.under; G.widow.global_position = c; G.widow.visible = true; var fv: Vector3 = G.player.position - c; G.widow.body.rotation.y = atan2(fv.x, fv.z); G.player.look_at_t = c + Vector3(0,2.3,0); G.player.frozen = true
	G.hud.card("", Tx.t("c_ask"), [[Tx.t("c_tune"), func(): ending("tune")], [Tx.t("c_break"), func(): ending("break")], [Tx.t("c_rev"), func(): ending("rev"), true]], "", false)
	(G.hud.modal.get_child(0) as ColorRect).color = Color(0,0,0,.25)
	if G.bot: await get_tree().create_timer(.3).timeout; ending(dev.want_end if dev else "tune")
func ending(k: String) -> void:
	G.hud.close(); G.hud.line_t = 0; G.hud.cap_t = 0; G.hud.obj_t = 0; intro += 1; stopped = true; if not k in G.endings: G.endings.append(k)
	G.best = 9; G.stat("end_" + k); G.done = []; G.elapsed = 0; G.save_game(); var w: World = G.world; w.bells[9].swing = .5; var S := RenderingServer; free_view = true
	Sfx.p3("bell_deep" if k != "rev" else "bell_rev", w.bells[9].pos, 8, .6); var tw := create_tween()
	match k:
		"tune": Sfx.p2("perfect", 2, .75); tw.tween_method(palette, 1.0, 0.0, 7.0); tw.parallel().tween_property(G.widow.body, "rotation:x", .5, 5.0); tw.tween_callback(func(): G.widow.visible = false)
		"break": Sfx.p2("fall", 4); G.director.shake = 1.0; tw.tween_method(palette, 1.0, .12, 4.0); tw.parallel().tween_method(func(v): w.sky.mesh.material.set_shader_parameter("dawn", v), 0.0, 1.0, 8.0); tw.parallel().tween_method(func(v): S.global_shader_parameter_set("g_fogc", Vector3(.23,.012,.016).lerp(Vector3(.75,.42,.28), v)), 0.0, 1.0, 8.0); tw.parallel().tween_property(G.widow.body, "position:y", -4.0, 7.0)
		"rev": Sfx.p2("big_soft", 2, .7); tw.tween_property(self, "seawarp", 14.0, 8.0); tw.parallel().tween_method(func(v): G.hud.red = v, 0.0, .32, 8.0); tw.parallel().tween_property(G.widow.body, "scale", Vector3.ONE*.01, 6.0)
	# cámara que sale y mira la ciudad
	var cam := Camera3D.new(); cam.fov = 70; cam.far = 340; add_child(cam); cam.global_transform = G.player.cam.global_transform; cam.current = true; G.player.visible = false
	var a := cam.global_position; var b := Vector3(34,16,62); var ct := create_tween(); ct.tween_interval(2.2); ct.tween_method(func(t: float): cam.global_position = a.lerp(b, t) + Vector3(0,-6*sin(PI*t),0); cam.look_at(Vector3(0,lerpf(-21,4,t),lerpf(-2,-14,t))), 0.0, 1.0, 9.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await get_tree().create_timer(12.5).timeout; seawarp = 0
	G.hud.card(Tx.t("et_" + k), Tx.t("e_" + k) + "\n\n" + Tx.t("endings") % G.endings.size(), [[Tx.t("replay"), func(): cam.queue_free(); G.player.cam.current = true; G.widow.body.scale = Vector3.ONE; G.widow.body.position.y = 0; G.widow.body.rotation.x = 0; G.new_night(9); start_night(false)]], "res://assets/img/cover.jpg" if k != "rev" else "res://assets/img/red.jpg")
