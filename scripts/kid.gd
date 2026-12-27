class_name Kid extends Node3D
## Niño de Sal: aparece en los puentes y cuenta. Si llega a diez, corre.
var mat := ShaderMaterial.new(); var spot: ShaderMaterial; var fade := 0.0; var want := 0.0; var cnt := 0; var talk := 0.0
func _ready() -> void:
	var k := Kit.new(); k.outline = false; var c := Color.WHITE
	k.lathe(Vector3.ZERO, [Vector2(.2,.28),Vector2(.17,.6),Vector2(.1,.85),Vector2(.05,.9)], 9, c); k.ball(Vector3(0,1.03,0), .15, 9, c)
	for s in [-.08,.08]: k.beam(Vector3(s,0,0), Vector3(s,.32,0), .06, c); k.beam(Vector3(s*2,.8,0), Vector3(s*2.6,.45,.06), .045, c); k.ball(Vector3(s*.65,1.05,.135), .022, 5, c, 1)
	mat.shader = load("res://shaders/salt.gdshader"); var m := k.node(self); m.set_surface_override_material(0, mat); spot = World.blob(self, .5); visible = false
func voice() -> String: return "m" if G.night >= 8 else "n"
func say(n: int) -> void:
	cnt = n; Sfx.p3("%s_%s_%d" % [voice(), G.cfg.lang, n], global_position + Vector3.UP, 5, 1.0); G.hud.caption("cap_kid", global_position, str(n)); talk = 3
func appear() -> void:
	var P: Vector3 = G.player.position; var best = null; var bd := 1e9; var f: Vector3 = G.player.fwd()
	for q in G.world.perches:
		if q.b >= 7 and not G.main.under_open: continue
		var dd: float = q.p.distance_to(P); var s: float = dd - 8*f.dot((q.p-P).normalized())
		if dd > 5 and s < bd: bd = s; best = q.p
	if best == null: return
	global_position = best; want = 1; visible = true
## Cuenta la cercanía de la Viuda con cada campanada.
func toll() -> void:
	var w: Widow = G.widow
	if not w.active or w.mode == 0 or w.state == Widow.HUNT: return
	var dd := w.dist(); if dd > 42: want = 0; return
	if fade < .1: appear()
	say(clampi(9 - int((dd - 5) / 4.2) - (1 if randf() < .2 else 0), 1, 9))
func shout_ten() -> void:
	if fade < .1: appear()
	say(10)
func stop() -> void: want = 0
func _process(d: float) -> void:
	fade = move_toward(fade, want, d*.8); visible = fade > .02; mat.set_shader_parameter("fade", fade); spot.set_shader_parameter("fade", fade*.85); if not visible: return
	var v: Vector3 = G.player.position - global_position; rotation.y = atan2(v.x, v.z); talk -= d
	if v.length() < 3 or talk < -16: want = 0
