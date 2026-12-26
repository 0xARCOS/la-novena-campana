class_name Player extends Node3D
## Ivo. Primera persona, sin físicas: World.resolve() decide dónde se puede pisar.
const WALK := 2.8; const RUN := 5.2; const CROUCH := 1.6
const STEP_HEAR := 14.0   # desde la noche 4, a esta distancia la Viuda oye tus pasos si andas de pie
var cam := Camera3D.new(); var yaw := 0.0; var pitch := 0.0; var crouch := false; var lamp := true
var frozen := false; var hidden = null; var area := ""; var zone := ""; var speed := 0.0; var bobt := 0.0; var stepd := 0.0; var eye := 1.62
var rig := Node3D.new(); var flies := []; var lampr := 8.0; var flicker := 0.0; var look_at_t = null; var quiet := 0.0; var smooth := Vector2.ZERO
func _ready() -> void:
	cam.fov = 78; cam.near = .04; cam.far = 340; add_child(cam); cam.current = true; cam.add_child(rig)
	var k := Kit.new(); var D := Color(.16,.13,.1)
	k.lathe(Vector3(0,-.1,0), [Vector2(.001,0),Vector2(.085,0),Vector2(.09,.025),Vector2(.07,.03)], 8, D); k.lathe(Vector3(0,.1,0), [Vector2(.085,0),Vector2(.09,.02),Vector2(.03,.07),Vector2(.001,.08)], 8, D)
	for i in 4: var a := TAU*i/4+.4; k.beam(Vector3(cos(a)*.072,-.08,sin(a)*.072), Vector3(cos(a)*.072,.11,sin(a)*.072), .011, D)
	k.beam(Vector3(-.03,.18,0), Vector3(-.03,.24,0), .012, D); k.beam(Vector3(.03,.18,0), Vector3(.03,.24,0), .012, D); k.beam(Vector3(-.03,.24,0), Vector3(.03,.24,0), .014, D)
	var sk := Color(.72,.53,.42)
	for i in 4: k.box(Vector3(-.03+i*.021,.235,.012), Vector3(.018,.05,.045), sk)
	k.box(Vector3(-.045,.215,.045), Vector3(.075,.06,.07), sk, 0, Vector3(.2,.5,0)); k.beam(Vector3(-.07,.195,.07), Vector3(-.13,.15,.115), .05, sk); k.beam(Vector3(-.11,.165,.1), Vector3(-.42,-.2,.3), .1, Color(.1,.1,.12))
	k.node(rig)
	for i in 7:
		k = Kit.new(); k.outline = false; k.ball(Vector3.ZERO, .009, 5, Color.WHITE, 7); flies.append(k.node(rig))
func place(p: Vector3, yw := 0.0) -> void:
	position = p; yaw = yw; pitch = 0; hidden = null; frozen = false; look_at_t = null; var r: Array = G.world.resolve(p, p.y); position = r[0]; area = r[1]; zone = G.world.zone_of(position)
func head() -> Vector3: return position + Vector3(0, eye, 0)
func fwd() -> Vector3: return -cam.global_basis.z
func hide_in(h: Dictionary) -> void:
	hidden = h; h.uses += 1; position = h.pos; yaw = atan2(-h.look.x, -h.look.z); pitch = 0; Sfx.p2("door", -10, 1.4)
func unhide() -> void:
	var h: Dictionary = hidden; hidden = null; position = h.front; Sfx.p2("door", -12, 1.6)
func _process(d: float) -> void:
	var lk: Vector2 = G.hud.take_look() * .0042 * G.cfg.sens
	var mv: Vector2 = G.hud.move
	if frozen: mv = Vector2.ZERO; lk = Vector2.ZERO
	if look_at_t != null:
		var v: Vector3 = (look_at_t as Vector3) - head(); yaw = lerp_angle(yaw, atan2(-v.x,-v.z), 1-exp(-d*5)); pitch = lerpf(pitch, atan2(v.y, Vector2(v.x,v.z).length()), 1-exp(-d*5))
	yaw -= lk.x; pitch = clampf(pitch - lk.y, -1.25, 1.25)
	if hidden != null: mv = Vector2.ZERO; pitch = clampf(pitch,-.3,.3)
	var m := mv.length(); var run := m > .92 and not crouch
	var tgt := 0.0
	if m > .16: tgt = (CROUCH if crouch else (RUN if run else WALK)) * clampf(m / .7, .35, 1)
	speed = lerpf(speed, tgt, 1-exp(-d*10)); smooth = smooth.lerp(mv.normalized() if m > .16 else smooth, 1-exp(-d*14))
	if speed > .05 and hidden == null:
		var dir := Basis(Vector3.UP, yaw) * Vector3(smooth.x,0,smooth.y); var want := position + dir * speed * d
		var r: Array = G.world.resolve(want, position.y); var np: Vector3 = r[0]; var mvd := Vector2(np.x-position.x,np.z-position.z).length()
		np.y = lerpf(position.y, np.y, 1-exp(-d*14)); position = np; area = r[1]; stepd += mvd; bobt += mvd * 2.1
		if stepd > (1.05 if crouch else (1.75 if run else 1.35)): stepd = 0; _step(run)
	zone = G.world.zone_of(position); quiet = 0.0 if speed > 3.6 else quiet + d
	eye = lerpf(eye, 1.02 if crouch else 1.62, 1-exp(-d*9))
	var bob := Vector3(cos(bobt*.5)*.018, absf(sin(bobt*.5))*.045, 0) * (clampf(speed/3,0,1.4) if G.cfg.bob else 0.0)
	cam.position = Vector3(0,eye,0) + Basis(Vector3.UP,yaw)*Vector3(bob.x,0,0) + Vector3(0,bob.y,0)
	var sway := sin(Time.get_ticks_msec()*.0009)*.012 if World.br(area) and G.cfg.bob else 0.0
	cam.rotation = Vector3(pitch, yaw, sway + bob.x*.25)
	_lamp(d)
func _step(run: bool) -> void:
	var wood := World.br(area) or G.world.in_house(position)
	Sfx.p2(("wood%d" if wood else "stone%d") % (randi()%3), (-24 if crouch else (-7 if run else -14)), randf_range(.9,1.1))
	if run:
		Sfx.p2("jingle%d" % (randi()%3), -9, randf_range(.92,1.08)); G.main.noise(position, 1.0, "run")
		if randf() < .25: G.hud.caption("cap_jingle", null)
	elif G.rule() == "silence" and World.br(area) and not crouch:
		Sfx.p2("jingle%d" % (randi()%3), -8, .7); G.main.noise(position, 1.0, "run"); G.hud.caption("cap_jingle", null)
	elif G.night >= 4 and not crouch and G.widow.dist() < STEP_HEAR: G.main.noise(position, .6, "walk")
func _lamp(d: float) -> void:
	var wd: float = G.widow.dist() if G.widow.active else 60.0; var t := Time.get_ticks_msec()*.001
	var near := clampf((wd - 6) / 22.0, 0, 1); near = minf(near, 1.0 - G.director.dim)
	flicker = maxf(0, flicker - d)
	var r := (3.0 + 6.8*near) * (1 + .03*sin(t*9)*sin(t*5.7)) if lamp else 0.0
	if flicker > 0 and G.cfg.flash and sin(t*31) > .1: r *= .35
	if hidden != null: r = 0.0
	lampr = lerpf(lampr, r, 1-exp(-d*8)); RenderingServer.global_shader_parameter_set("g_lamp_r", lampr)
	var side := -1.0 if G.cfg.lefty else 1.0
	var base := Vector3(-.36*side,-.27,-.62) + Vector3(cos(bobt*.5)*.01, absf(sin(bobt*.5))*.012,0)
	if not lamp: base.y -= .16
	if frozen or hidden != null: base.y -= .5
	rig.position = rig.position.lerp(base, 1-exp(-d*9)); rig.scale.x = side
	RenderingServer.global_shader_parameter_set("g_lamp", cam.global_transform * (rig.position + Vector3(0,0,-.25)))
	# Las luciérnagas se inclinan hacia la campana desafinada y se apagan si ella se acerca.
	var lit := int(ceilf(near * 7)) if lamp else 0; var lean := Vector3.ZERO
	var tp = G.main.target_pos()
	if tp != null: lean = (cam.global_basis.inverse() * ((tp as Vector3) - head()).normalized()) * .05; lean.x *= side
	for i in 7: flies[i].visible = i < lit; flies[i].position = Vector3(cos(t*(1.3+i*.17)+i*2)*.045, sin(t*(1.7+i*.13)+i)*.055, sin(t*(1.1+i*.19)+i*1.4)*.045) + lean * (.6+.1*i)
