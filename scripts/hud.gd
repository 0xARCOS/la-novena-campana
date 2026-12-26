class_name Hud extends Control
## HUD casi vacío: palanca flotante, un botón contextual, dos fijos. Y el minijuego de afinar.
var font: Font; var title_f: Font; var move := Vector2.ZERO; var look := Vector2.ZERO
var tm := -1; var t0 := Vector2.ZERO; var tp := Vector2.ZERO; var tl := -1; var tuning = null; var tt := -1; var act := ""; var act_a := 0.0
var cap := ""; var cap_t := 0.0; var cap_dir = null; var line := ""; var line_t := 0.0; var obj := ""; var obj_t := 0.0; var title_t := 0.0; var warn := ""
var modal: Control; var red := 0.0; var post: ShaderMaterial; var black := 0.0; var black_t := 0.0; var held := {}; var perfect := 0.0
const W := Color(.95,.92,.86); const BLUE := Color(.35,.62,1.0)
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
	font = load("res://assets/font/alegreya-sans-latin-700-normal.woff2"); title_f = load("res://assets/font/pirata-one-latin-400-normal.woff2")
func pause_r() -> Rect2: return Rect2(size.x/2 - 46, 0, 92, 78)
func bpos(n: String) -> Vector2:
	var p: Vector2 = {"act":Vector2(size.x-128,size.y-128),"crouch":Vector2(size.x-306,size.y-92),"lamp":Vector2(size.x-92,size.y-306),"drop":Vector2(128,size.y-140)}[n]
	if G.cfg.lefty: p.x = size.x - p.x
	return p
func blocked() -> bool: return modal != null or G.main.stopped
func _input(e: InputEvent) -> void:
	if e is InputEventKey and not e.echo:
		held[e.physical_keycode] = e.pressed
		if e.pressed and not blocked():
			match e.physical_keycode:
				KEY_E:
					if tuning != null: _drop()
					else: _act()
				KEY_C: G.player.crouch = not G.player.crouch
				KEY_F: _lamp()
				KEY_ESCAPE: G.main.pause()
	if e is InputEventScreenTouch:
		if e.pressed:
			if modal: return
			if pause_r().has_point(e.position): G.main.pause(); return
			if G.main.stopped: return
			if tuning != null:
				if G.main.can_drop() and e.position.distance_to(bpos("drop")) < 80: _drop(); return
				if tuning.o.dark and e.position.distance_to(bpos("lamp")) < 84: _lamp(); return
				if tt < 0: tt = e.index; tuning.fy = e.position.y; tuning.fv = tuning.v
				return
			if act != "" and e.position.distance_to(bpos("act")) < 88: _act(); return
			if e.position.distance_to(bpos("crouch")) < 72: G.player.crouch = not G.player.crouch; Sfx.p2("ui",-12); G.vib(12,.3); return
			if e.position.distance_to(bpos("lamp")) < 72: _lamp(); return
			if e.index == tm or e.index == tl: return
			var left: bool = (e.position.x < size.x*.45) != G.cfg.lefty
			if G.cfg.lefty: left = e.position.x > size.x*.55
			if left and tm < 0: tm = e.index; t0 = e.position; tp = t0
			elif tl < 0: tl = e.index
		else:
			if e.index == tm: tm = -1; move = Vector2.ZERO
			if e.index == tl: tl = -1
			if e.index == tt: tt = -1
	elif e is InputEventScreenDrag:
		if e.index == tt and tuning != null: tuning.v = clampf(tuning.fv + (tuning.fy - e.position.y) / (size.y*.62), 0, 1)
		elif e.index == tm: tp = e.position
		elif e.index == tl: look += e.relative
func _lamp() -> void: G.player.lamp = not G.player.lamp; Sfx.p2("ui",-8,.8); G.vib(12,.3)
func _act() -> void:
	if act != "" and tuning == null: G.vib(18,.4); G.main.interact()
func _drop() -> void:
	if G.main.can_drop(): Sfx.p2("ui",-8,.7); G.vib(18,.4); tune_end(false)
func take_look() -> Vector2: var l := look; look = Vector2.ZERO; return l
func reset_touch() -> void: tm = -1; tl = -1; tt = -1; move = Vector2.ZERO; look = Vector2.ZERO
func caption(k: String, pos, extra := "") -> void:
	if not G.cfg.subs: return
	var s := Tx.t(k) + ((": " + extra) if extra != "" else ""); cap_dir = null
	if pos != null:
		var v: Vector3 = (pos as Vector3) - G.player.head(); var l: Vector3 = G.player.cam.global_basis.inverse() * v; var a := atan2(l.x, -l.z); cap_dir = a
		s += ", " + Tx.t("front" if absf(a) < .7 else ("back" if absf(a) > 2.3 else ("right" if a > 0 else "left"))) + ", " + Tx.t("near" if v.length() < 16 else "far")
	cap = "[" + s + "]"; cap_t = 3.6
func say(k: String, t := 5.5) -> void: line = Tx.t(k); line_t = t
func objective(s: String, t := 7.0) -> void: obj = s; obj_t = t
# ---------- afinar ----------
func tune_start(o: Dictionary) -> void:
	var p0: float = o.get("p0",0.0)
	tuning = {"v":.12 if not o.sil else lerpf(.9,.14,p0),"t":0.0,"p":p0,"fy":0.0,"fv":0.0,"bad":0.0,"o":o,"tg":.5,"ok":false,"hand":randf_range(.4,.7),"e":1.0,"touched":false}; reset_touch()
func tune_step(d: float) -> void:
	var u = tuning; var o: Dictionary = u.o; u.t += d
	var a: float = o.amp; u.tg = .52 + a*sin(u.t*.55*o.spd + 1) + a*.45*sin(u.t*1.27*o.spd)
	if o.sil: u.tg = lerpf(.82, .06, u.p)
	if G.bot: u.v = move_toward(u.v, u.tg, d*.6); u.touched = true
	elif held.get(KEY_W,false): u.v = minf(1,u.v+d*.35); u.touched = true
	elif held.get(KEY_S,false): u.v = maxf(0,u.v-d*.35)
	elif tt >= 0: u.touched = true
	else: u.v = maxf(0, u.v - d*.12)
	u.e = u.v - u.tg; var ae := absf(u.e); var dark: bool = o.dark and G.player.lamp
	u.ok = ae < o.tol and not dark
	u.p = clampf(u.p + d * ((1.0/o.need) * (1.0 if ae < o.tol*.5 else .72) if u.ok else (-.035 if u.p > .02 else 0.0)), 0, 1)
	var pt: float = o.pitch; var vol := .0 if u.t < .1 else .32
	Sfx.loop("tune", vol*(1-u.p if o.sil else 1.0), pt); Sfx.loop("tune2", vol*(1-u.p if o.sil else 1.0), pt * pow(2, u.e*.55))
	post.set_shader_parameter("distort", clampf((ae - o.tol)*3.2, 0, 1) if u.touched else 0.0)
	u.vt = u.get("vt",0.0) - d
	if u.touched and u.vt <= 0: u.vt = .11; if ae < .3 and not dark: G.vib(24, clampf(1 - ae/.3, .08, 1)*.8)
	if u.touched and (ae > .24 or dark) and not o.easy: u.bad += d
	if u.bad > 2.4: u.bad = 0; G.main.noise(o.pos, 1, "tune"); Sfx.p2("chimes",-12,.5); shake_n = .3
	if u.p > u.hand and not o.easy and u.ok: u.hand = 9; G.director.hands()
	if u.p >= 1: tune_end(true)
var shake_n := 0.0
func tune_end(ok: bool) -> void:
	var o: Dictionary = tuning.o; var p: float = tuning.p; tuning = null; Sfx.loop("tune",0); Sfx.loop("tune2",0); post.set_shader_parameter("distort",0.0); reset_touch()
	if ok and not o.sil: perfect = 1.6
	G.main.tuned(o.id, ok, p)
# ---------- bucle ----------
func _process(d: float) -> void:
	var paused := get_tree().paused
	if not paused:
		var m := (tp - t0) / 105.0 if tm >= 0 else Vector2.ZERO
		if tm < 0: var kx := Vector2(int(held.get(KEY_D,false)) - int(held.get(KEY_A,false)), int(held.get(KEY_S,false)) - int(held.get(KEY_W,false))); m = kx.normalized() * (1.0 if held.get(KEY_SHIFT,false) else .7)
		if m.length() > 1.25: t0 = tp - (tp - t0).limit_length(131)
		if not G.bot: move = m.limit_length(1)
		if tuning != null and not G.main.stopped: tune_step(d)
		act = G.main.find_action() if not blocked() and tuning == null else ""
		cap_t -= d; line_t -= d; obj_t -= d; title_t -= d; perfect -= d
	act_a = move_toward(act_a, 1.0 if act != "" else 0.0, d*6); black = move_toward(black, black_t, d*2.6)
	post.set_shader_parameter("tension", clampf((G.director.tension-25)/75.0,0,1)); post.set_shader_parameter("red", red); post.set_shader_parameter("bright", G.cfg.bright); post.set_shader_parameter("black", black)
	post.set_shader_parameter("hide", lerpf(post.get_shader_parameter("hide"), 1.0 if G.player.hidden != null and not G.main.free_view else 0.0, .2))
	queue_redraw()
func _circle(p: Vector2, r: float, fill: Color, a := 1.0, seed := 1) -> void:
	var rg := RandomNumberGenerator.new(); rg.seed = seed; var pts := PackedVector2Array(); var o2 := PackedVector2Array()
	for i in 30: var t := TAU*i/30; pts.append(p + Vector2(cos(t),sin(t))*(r + rg.randf_range(-2,2))); o2.append(p + Vector2(cos(t),sin(t))*(r + rg.randf_range(-3.5,3.5)))
	o2.append(o2[0]); draw_colored_polygon(pts, Color(fill, fill.a*a)); draw_polyline(o2, Color(W, a), 4.5, true)
func _txt(f: Font, s: String, y: float, sz: int, c: Color, al := 1.0) -> void:
	if al <= 0: return
	sz = int(sz * G.cfg.text); var w := minf(size.x - 120, 1000); var x := (size.x-w)/2
	draw_multiline_string_outline(f, Vector2(x,y), s, HORIZONTAL_ALIGNMENT_CENTER, w, sz, -1, 9, Color(0,0,0,.8*al)); draw_multiline_string(f, Vector2(x,y), s, HORIZONTAL_ALIGNMENT_CENTER, w, sz, -1, Color(c, c.a*al))
func _draw() -> void:
	if modal and modal.get_meta("full", false): return
	if title_t > 0:
		var a := clampf(minf(title_t/1.5, (9.0-title_t)/1.2),0,1); _txt(title_f, Tx.t("title"), size.y*.3, 104, W, a); if warn != "": _txt(font, warn, size.y*.3+62, 23, W, a*.85)
	if obj_t > 0: _txt(font, obj, 118, 31, W, clampf(obj_t/1.2,0,1))
	if line_t > 0: _txt(font, line, size.y - 190, 30, W, clampf(line_t/.8,0,1))
	if cap_t > 0:
		var a := clampf(cap_t/.7,0,1); _txt(font, cap, size.y - 62, 24, Color(.8,.86,.84), a)
		if cap_dir != null and absf(cap_dir) > .5:
			var s := signf(cap_dir); var x := 26.0 if s < 0 else size.x - 26; var y := size.y*.5 + (90 if absf(cap_dir) > 2.3 else 0)
			for i in 3: draw_arc(Vector2(x + s*30,y), 34+i*15, (PI*.72 if s > 0 else -PI*.28), (PI*1.28 if s > 0 else PI*.28), 14, Color(W,a*(.8-.22*i)), 5, true)
	if tuning != null: _draw_tune(); return
	if perfect > 0:
		for i in 40: var t := TAU*i/40; var r := 120 + (1.6-perfect)*330; draw_circle(size/2 + Vector2(cos(t),sin(t))*r, 5, Color(BLUE, perfect/1.6))
	if blocked() or G.director.facing > 0: return
	draw_line(Vector2(size.x/2-9,16), Vector2(size.x/2-9,40), Color(W,.45), 6); draw_line(Vector2(size.x/2+9,16), Vector2(size.x/2+9,40), Color(W,.45), 6)
	if tm >= 0:
		draw_arc(t0, 105, 0, TAU, 40, Color(W,.16), 3, true); var dv := (tp-t0).limit_length(105); draw_circle(t0+dv, 34, Color(W,.22 if dv.length() < 97 else .4))
	var INKC := Color(.02,.02,.025,.72); var p := bpos("crouch"); var cr: bool = G.player.crouch
	_circle(p, 58, W if cr else INKC, .9 if cr else .6, 3); var c := Color(.03,.03,.03) if cr else Color(W,.85)
	draw_circle(p+Vector2(10,-20 if cr else -30), 9, c); draw_polyline(PackedVector2Array([p+Vector2(4,-10),p+Vector2(-12,10),p+Vector2(12,14),p+Vector2(4,32)] if cr else [p+Vector2(6,-18),p+Vector2(4,8),p+Vector2(12,32)]), c, 8, true)
	p = bpos("lamp"); var lo: bool = G.player.lamp; _circle(p, 58, W if lo else INKC, .9 if lo else .6, 5); c = Color(.03,.03,.03) if lo else Color(W,.85)
	draw_rect(Rect2(p+Vector2(-13,-14),Vector2(26,34)), c, false, 5); draw_line(p+Vector2(-18,-16), p+Vector2(18,-16), c, 6); draw_arc(p+Vector2(0,-18), 11, PI, TAU, 10, c, 4, true)
	if lo: draw_circle(p+Vector2(0,4), 6, Color(.85,.5,.1))
	else: draw_line(p+Vector2(-26,28), p+Vector2(26,-28), c, 5, true)
	if act_a > 0: _act_icon(bpos("act"), act_a)
func _act_icon(p: Vector2, a: float) -> void:
	_circle(p, 78, Color(.02,.02,.025,.92), a, 9); var c := Color(W,a)
	match act.get_slice(":",0):
		"tune","sil","tenth": draw_polyline(PackedVector2Array([p+Vector2(-36,24),p+Vector2(-26,14),p+Vector2(-20,-18),p+Vector2(0,-34),p+Vector2(20,-18),p+Vector2(26,14),p+Vector2(36,24),p+Vector2(-36,24)]), c, 6, true); draw_circle(p+Vector2(0,34), 7, Color(.8,.08,.06,a) if act != "tune" and not act.begins_with("tune") else c)
		"hide": draw_rect(Rect2(p+Vector2(-24,-36),Vector2(48,72)), c, false, 6); draw_line(p+Vector2(0,-36), p+Vector2(0,36), c, 4); for y in 3: draw_line(p+Vector2(-15,-20+y*9), p+Vector2(-6,-20+y*9), c, 3); draw_line(p+Vector2(6,-20+y*9), p+Vector2(15,-20+y*9), c, 3)
		"out": draw_polyline(PackedVector2Array([p+Vector2(-30,0),p+Vector2(28,0)]), c, 8); draw_polyline(PackedVector2Array([p+Vector2(8,-22),p+Vector2(30,0),p+Vector2(8,22)]), c, 8, true)
		"note": draw_rect(Rect2(p+Vector2(-24,-32),Vector2(48,64)), c, false, 6); for y in 3: draw_line(p+Vector2(-13,-14+y*14), p+Vector2(13,-14+y*14), c, 4)
		"tea": draw_arc(p+Vector2(-4,-2), 26, 0, PI, 16, c, 6, true); draw_line(p+Vector2(-32,-2), p+Vector2(24,-2), c, 6); draw_arc(p+Vector2(26,6), 10, -PI/2, PI/2, 8, c, 5, true); for x in 2: draw_polyline(PackedVector2Array([p+Vector2(-14+x*18,-14),p+Vector2(-8+x*18,-22),p+Vector2(-14+x*18,-32)]), c, 4, true)
		"chime": for x in 3: draw_line(p+Vector2(-24+x*24,-34), p+Vector2(-24+x*24,-6+x*6), c, 3); draw_colored_polygon(PackedVector2Array([p+Vector2(-33+x*24,14+x*6),p+Vector2(-28+x*24,-6+x*6),p+Vector2(-20+x*24,-6+x*6),p+Vector2(-15+x*24,14+x*6)]), c)
func _draw_tune() -> void:
	var u = tuning; var c := size/2 + Vector2(0,-10); var e: float = clampf(absf(u.e)*2.6,0,1); var t: float = u.t; var R := 178.0
	var col := BLUE if u.ok and absf(u.e) < u.o.tol*.5 else (Color(1,.78,.36) if e < .75 else Color(.85,.12,.08))
	draw_arc(c, R+34, -PI/2, -PI/2 + TAU*u.p, 64, Color(W,.95), 9, true); draw_arc(c, R+34, 0, TAU, 64, Color(W,.14), 3, true)
	for i in 34:
		var a := TAU*i/34 + t*.25; var j := Vector2(sin(t*(3.1+i%5)+i*1.7),cos(t*(2.7+i%7)+i*2.3))*e*88; var p := c + Vector2(cos(a),sin(a))*R + j; draw_circle(p, 9, Color(col,.18)); draw_circle(p, 4.6, col)
	# la vibración: dos ondas que deben ser una
	for w in 2:
		var pts := PackedVector2Array(); var fr: float = 7.0 if w == 0 else 7.0 * pow(2, u.e*1.6)
		for i in 60: var x := i/59.0; pts.append(c + Vector2((x-.5)*R*1.55, sin(x*fr*2.2+t*9)*34*sin(PI*x) + (0 if w == 0 else -u.e*260)))
		draw_polyline(pts, Color(W,.9) if w == 0 else col, 5, true)
	if G.main.can_drop():
		var q := bpos("drop"); _circle(q, 58, Color(.02,.02,.025,.72), .8, 7)
		for s in [-1,1]: draw_line(q+Vector2(-18*s,-18), q+Vector2(18*s,18), Color(W,.85), 7, true)
		var fs := int(24*G.cfg.text); draw_string_outline(font, q+Vector2(-90,88), Tx.t("drop"), HORIZONTAL_ALIGNMENT_CENTER, 180, fs, 8, Color(0,0,0,.8)); draw_string(font, q+Vector2(-90,88), Tx.t("drop"), HORIZONTAL_ALIGNMENT_CENTER, 180, fs, W)
	var k: String = "hold" if not u.o.sil else "hold_sil"
	if u.o.dark and G.player.lamp:
		_txt(font, Tx.t("hold_dark"), size.y-40, 27, W); var p := bpos("lamp"); _circle(p, 62, W, 1, 5); draw_rect(Rect2(p+Vector2(-13,-14),Vector2(26,34)), Color.BLACK, false, 5); draw_circle(p+Vector2(0,4), 6, Color(.85,.5,.1))
	elif u.t < 7 or not u.touched: _txt(font, Tx.t(k), size.y-40, 27, W, 1)
# ---------- pantallas ----------
func close() -> void:
	if modal: modal.queue_free(); modal = null
	reset_touch()
func _panel(full: bool, img := "", dark := .55) -> VBoxContainer:
	close(); modal = Control.new(); modal.set_meta("full", full); add_child(modal); modal.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var bg := ColorRect.new(); bg.color = Color(.015,.03,.035,1 if full else .8); bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT); modal.add_child(bg)
	if img != "":
		var t := TextureRect.new(); t.texture = load(img); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; t.set_anchors_and_offsets_preset(PRESET_FULL_RECT); t.modulate = Color(1-dark,1-dark,1-dark); modal.add_child(t)
	var sc := ScrollContainer.new(); sc.set_anchors_preset(PRESET_FULL_RECT); sc.offset_top = 24; sc.offset_bottom = -20; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; modal.add_child(sc)
	var cc := CenterContainer.new(); cc.size_flags_horizontal = SIZE_EXPAND_FILL; cc.size_flags_vertical = SIZE_EXPAND_FILL; sc.add_child(cc)
	var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation", 14); cc.add_child(v); return v
func label(v: Control, s: String, sz := 30, f = null, col := W) -> Label:
	var l := Label.new(); l.text = s; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = minf(880, size.x-100); l.add_theme_font_override("font", f if f else font); l.add_theme_font_size_override("font_size", int(sz*G.cfg.text)); l.add_theme_color_override("font_color", col); l.add_theme_color_override("font_outline_color", Color(0,0,0,.85)); l.add_theme_constant_override("outline_size", 8); v.add_child(l); return l
func card(head: String, body: String, btns: Array, img := "", full := true) -> void:
	var v := _panel(full, img)
	if not full: var sp := Control.new(); sp.custom_minimum_size.y = 400; v.add_child(sp)
	if head != "": label(v, head, 74, title_f)
	if body != "": label(v, body, 30)
	var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 18); v.add_child(h)
	for b in btns: var k := Ink.mk(b[0], 400 if btns.size() < 3 else 330, b[1]); k.red = b.size() > 2; h.add_child(k)
func menu() -> void:
	var v := _panel(false); label(v, Tx.t("title"), 64, title_f); label(v, G.main.recap(), 27)
	v.add_child(Ink.mk(Tx.t("resume"), 520, func(): G.main.resume())); v.add_child(Ink.mk(Tx.t("settings"), 520, func(): settings())); v.add_child(Ink.mk(Tx.t("nights"), 520, func(): nights()))
	v.add_child(Ink.mk(Tx.t("restart"), 520, func(): G.new_night(G.night); G.main.resume(); G.main.start_night(false)))
	if G.endings.size() > 0: label(v, Tx.t("endings") % G.endings.size(), 24)
func nights() -> void:
	var v := _panel(false); label(v, Tx.t("nights"), 58, title_f); var g := GridContainer.new(); g.columns = 5; g.add_theme_constant_override("h_separation", 14); g.add_theme_constant_override("v_separation", 14); v.add_child(g)
	for n in range(1,10):
		var b := Ink.mk(str(n) if n <= G.best + 1 else "·", 130, null, 40); b.red = n == G.night; b.disabled = n > G.best + 1; b.modulate.a = 1.0 if n <= G.best + 1 else .4; g.add_child(b); b.pressed.connect(func(): G.new_night(n); G.main.resume(); G.main.start_night(false))
	v.add_child(Ink.mk(Tx.t("back_b"), 520, func(): menu()))
func settings(pos := 0) -> void:
	var v := _panel(false); label(v, Tx.t("settings"), 58, title_f); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 14); g.add_theme_constant_override("v_separation", 12); v.add_child(g)
	# imagen de prueba de brillo
	var t := TextureRect.new(); t.texture = load("res://assets/img/bright.png"); t.custom_minimum_size = Vector2(500,120); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; var br: float = pow(G.cfg.bright, 1.8); t.modulate = Color(br,br,br); g.add_child(t); var bh := label(g, Tx.t("brhint"), 24); bh.custom_minimum_size = Vector2(460,0); bh.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; bh.size_flags_vertical = SIZE_FILL
	var yn := func(k): return Tx.t("on" if G.cfg[k] else "off")
	var rows := [["s_bright","bright",[.7,.85,1.0,1.2,1.4,1.7]],["s_vol","vol",[0.0,.25,.5,.75,1.0]],["s_sens","sens",[.6,.8,1.0,1.3,1.6,2.0]],["s_text","text",[1.0,1.15,1.3]],["s_diff","diff",["diff0","diff1","diff2"]],["s_scare","scare",["sc0","sc1","sc2"]],["s_subs","subs",null],["s_lefty","lefty",null],["s_bob","bob",null],["s_vib","vib",null],["s_flash","flash",null],["s_q","quality",[-1,0,1,2]]]
	var lb := Ink.mk(Tx.t("s_lang") + ": " + Tx.t("lang"), 500, func(): G.cfg.lang = "en" if G.cfg.lang == "es" else "es"; settings(), 26); g.add_child(lb)
	for r in rows:
		var k: String = r[1]; var val := ""
		if r[2] == null: val = yn.call(k)
		elif r[2][0] is String: val = Tx.t(r[2][G.cfg[k]])
		elif k == "quality": val = Tx.t("q%d" % G.cfg[k])
		else: val = "%d %%" % int(round(G.cfg[k]*100))
		g.add_child(Ink.mk(Tx.t(r[0]) + ": " + val, 500, func():
			if r[2] == null: G.cfg[k] = not G.cfg[k]
			elif r[2][0] is String: G.cfg[k] = (G.cfg[k] + 1) % r[2].size()
			else:
				var i := 0; for j in r[2].size(): if absf(r[2][j] - G.cfg[k]) < .01: i = j
				G.cfg[k] = r[2][(i+1) % r[2].size()]
			if k == "quality": G.main.apply_quality()
			Sfx.p2("ui",-8); G.save_game(); settings((v.get_parent().get_parent() as ScrollContainer).scroll_vertical), 26))
	var rs := Ink.mk(Tx.t("reset"), 500, null, 26); rs.red = true; g.add_child(rs); rs.pressed.connect(func():
		if rs.text == Tx.t("sure"): G.best = 0; G.endings = []; G.notes = []; G.silenced = -1; G.new_night(1); G.main.resume(); G.main.start_night(false)
		else: rs.text = Tx.t("sure"))
	v.add_child(Ink.mk(Tx.t("back_b"), 520, func(): menu()))
	await get_tree().process_frame; await get_tree().process_frame
	if is_instance_valid(v): (v.get_parent().get_parent() as ScrollContainer).scroll_vertical = pos
