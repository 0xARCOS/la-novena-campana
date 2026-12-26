class_name WidowBody extends Node3D
## El cuerpo de la Viuda: una sola malla hecha con Kit, unida a los huesos de assets/anim/widow_rig.scn.
## Solo imagen y movimiento: las reglas están en widow.gd.
const K := 1.42   # el esqueleto mide 1,72 m
const TALL := 1.09; const HANDS := 1.5   # y aun así es más alta de la cuenta, con manos demasiado grandes
const CLOTH := Color(.075,.07,.095); const OVER := Color(.115,.1,.145); const TRIM := Color(.24,.2,.25); const BONE := Color(.8,.79,.78); const BRONZE := Color(.5,.36,.19); const DARK := Color(.01,.01,.012)
static var _mesh: ArrayMesh; static var _skin: Skin
var mood := "idle"; var target = null; var near := 0.0
var rig: Node3D; var sk: Skeleton3D; var anim: AnimationPlayer; var pose: Pose; var mi: MeshInstance3D; var mat: ShaderMaterial; var line: ShaderMaterial
var vel := Vector3.ZERO; var last = null; var idle_t := 6.0

func _init() -> void:
	rig = load("res://assets/anim/widow_rig.scn").instantiate(); add_child(rig); rig.scale = Vector3.ONE*K*TALL; sk = rig.get_node("Armature/Skeleton3D"); anim = rig.get_node("Anim")
	if _mesh == null: _build()
	mi = MeshInstance3D.new(); mi.mesh = _mesh; mi.skin = _skin; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.extra_cull_margin = 1.5; sk.add_child(mi); mi.skeleton = NodePath("..")
	mat = ShaderMaterial.new(); mat.shader = load("res://shaders/widow.gdshader"); mat.set_shader_parameter("rim", 1.1); mat.set_shader_parameter("glow", 1.8)
	line = ShaderMaterial.new(); line.shader = load("res://shaders/widow_line.gdshader"); mi.set_surface_override_material(0, mat); mi.set_surface_override_material(1, line)
	for h in ["hand_l","hand_r"]: sk.set_bone_pose_scale(sk.find_bone(h), Vector3.ONE*HANDS)
	pose = Pose.new(); sk.add_child(pose)
func _ready() -> void: play("idle", 0)
func play(a: String, blend := .35, sp := 1.0) -> void:
	anim.speed_scale = sp
	if anim.current_animation != a and anim.assigned_animation != a: anim.play(a, blend)
## Deja una postura fija (para los sustos y las capturas).
func still(a: String, at: float) -> void:
	mood = "still"; anim.play(a, 0); anim.seek(at, true); anim.pause()
func _process(d: float) -> void:
	var on := is_visible_in_tree(); anim.active = on
	if not on: last = null; return
	var p := global_position; var v: Vector3 = (p - last)/maxf(d,.001) if last != null else Vector3.ZERO; last = p
	if v.length() > 25: v = Vector3.ZERO   # se ha recolocado: sin estela
	vel = vel.lerp(v, 1-exp(-d*7)); var sp := Vector2(vel.x,vel.z).length()
	mat.set_shader_parameter("drag", vel.limit_length(5)); line.set_shader_parameter("drag", vel.limit_length(5)); var gu := 1.0 + near*.8; mat.set_shader_parameter("gust", gu); line.set_shader_parameter("gust", gu)
	var reach := 0.0; var hunch := .1; var aim := 1.0; var jaw := 0.0
	match mood:
		"idle":
			idle_t -= d
			if idle_t < 0: idle_t = randf_range(9,16)
			play("look" if idle_t < 4 and near < .3 else "idle", .8, .8)
		"stride": play("stride", .22, clampf(sp/1.3, 1.0, 3.0)); hunch = .2
		"warn": play("curse", .25, 1.15); hunch = 0.0; jaw = .6
		"hunt":
			if sp > .5: play("run", .25, clampf(sp/5.4, .55, 1.3)); reach = lerpf(.35, 1.0, near); hunch = .2 + .4*smoothstep(.6,.9,near); jaw = .4 + .6*near
			else: play("idle", .5, 1.4); reach = .25*near
		"search": play("search", .4, 1.5); aim = 0.0; hunch = 0.0
		"grab": play("run", .1, 1.2); reach = 1.0; hunch = .65; jaw = 1.0
	if mood != "still": pose.reach = move_toward(pose.reach, reach, d*2.4); pose.hunch = move_toward(pose.hunch, hunch, d*.8); pose.jaw = move_toward(pose.jaw, jaw, d*3)
	var yw := 0.0; var pt := 0.0
	if target != null and aim > 0:
		var l: Vector3 = global_transform.affine_inverse() * (target as Vector3) - Vector3(0,2.3*TALL,0)
		if l.z > -.4*absf(l.x): yw = clampf(atan2(l.x, l.z), -1.15, 1.15); pt = clampf(atan2(l.y, Vector2(l.x,l.z).length()), -.55, .4)
	pose.yaw = lerpf(pose.yaw, yw, 1-exp(-d*4)); pose.pitch = lerpf(pose.pitch, pt, 1-exp(-d*4))

## Se aplica encima de la animación: mirada, joroba y brazos extendidos.
class Pose extends SkeletonModifier3D:
	var yaw := 0.0; var pitch := 0.0; var reach := 0.0; var hunch := 0.0; var jaw := 0.0
	func _turn(s: Skeleton3D, bone: String, r: Basis) -> void:
		var i := s.find_bone(bone); var g := s.get_bone_global_pose(i); g.basis = r * g.basis; s.set_bone_global_pose(i, g)
	func _point(s: Skeleton3D, bone: String, child: String, want: Vector3) -> void:
		var a := s.get_bone_global_pose(s.find_bone(bone)).origin; var b := s.get_bone_global_pose(s.find_bone(child)).origin
		_turn(s, bone, Basis(Quaternion.IDENTITY.slerp(Quaternion((b-a).normalized(), want.normalized()), reach)))
	func _process_modification() -> void:
		var s := get_skeleton(); if s == null: return
		var m: Basis = (s.get_parent() as Node3D).transform.basis.orthonormalized(); var im := m.inverse()
		if hunch != 0: _turn(s, "spine_02", im*Basis(Vector3.RIGHT, hunch)*m); _turn(s, "neck_01", im*Basis(Vector3.RIGHT, -hunch*.8)*m)
		for q in [["neck_01",.4],["head",.6]]: _turn(s, q[0], im*(Basis(Vector3.UP, yaw*q[1])*Basis(Vector3.RIGHT, -pitch*q[1]))*m)
		if jaw > .01: _turn(s, "jaw", im*Basis(Vector3.RIGHT, jaw*.55)*m)
		if reach > .01:
			for i in s.get_bone_count():   # manos abiertas, no puños de corredora
				if s.get_bone_name(i).get_slice("_",0) in ["index","middle","ring","pinky","thumb"]: s.set_bone_pose_rotation(i, s.get_bone_pose_rotation(i).slerp(s.get_bone_rest(i).basis.get_rotation_quaternion(), reach*.9))
			for q in [["l",1.0],["r",-1.0]]:
				_point(s, "upperarm_"+q[0], "lowerarm_"+q[0], im*Vector3(1.0*q[1],-1.25,.6)); _point(s, "lowerarm_"+q[0], "hand_"+q[0], im*Vector3(-.12*q[1],-.22,1)); _point(s, "hand_"+q[0], "middle_01_"+q[0], im*Vector3(-.05*q[1],.35,1))

# ---------- malla ----------
static var k: Kit; static var jn := {}; static var bi := {}; static var W := []; static var H := []; static var vi := 0; static var hi := 0
static func J(b: String) -> Vector3: return jn[b]
static func _bind(w: Callable, loose: Callable) -> void:
	while vi < k.v.size(): W.append([w.call(k.v[vi]), loose.call(k.v[vi])]); vi += 1
	while hi < k.hv.size(): H.append([w.call(k.hv[hi]), loose.call(k.hv[hi])]); hi += 1
static func _to(b: String) -> void: _bind(func(_p): return {b:1.0}, func(_p): return 0.0)
static func _nz(a: int, b := 0) -> float: return fposmod(sin(a*127.1 + b*311.7)*43758.5453, 1.0)
## Paño: filas de puntos. ctr da el eje de cada fila para saber qué lado es el de fuera.
static func _sheet(rows: Array, ctr: Array, closed: bool, col: Callable, kind := 0.0) -> void:
	var n: int = rows[0].size(); var m := n if closed else n-1; var pp := []; var dd := []; var ix := []
	for i in rows.size(): for j in n: pp.append(rows[i][j]); dd.append((rows[i][j]-ctr[i]).normalized())
	for i in rows.size()-1:
		for j in m:
			var q := [i*n+j, i*n+(j+1)%n, (i+1)*n+(j+1)%n, (i+1)*n+j]; var o: Vector3 = (pp[q[0]]+pp[q[1]]+pp[q[2]]+pp[q[3]])/4 - (ctr[i]+ctr[i+1])/2
			k.quad(pp[q[0]], pp[q[1]], pp[q[2]], pp[q[3]], o, col.call(i, j), kind)
			if ((pp[q[2]]-pp[q[0]]) as Vector3).cross(pp[q[1]]-pp[q[0]]).dot(o) >= 0: ix.append_array([q[0],q[1],q[2],q[0],q[2],q[3]])
			else: ix.append_array([q[0],q[2],q[1],q[0],q[3],q[2]])
	k._hull(pp, dd, ix)
static func _spine(p: Vector3) -> Dictionary:
	var y := p.y; var s := ["pelvis","spine_01","spine_02","spine_03"]; var h := [1.34,1.47,1.62,1.8]
	if y <= h[0]: return {"pelvis":1.0}
	for i in 3: if y < h[i+1]: var t: float = (y-h[i])/(h[i+1]-h[i]); return {s[i]:1-t, s[i+1]:t}
	return {"spine_03":1.0}
## La falda sigue las piernas: por eso se le nota el paso bajo la tela.
static func _skirt_w(p: Vector3) -> Dictionary:
	if p.y > 1.34: return _spine(p)
	var leg := smoothstep(1.3,.5,p.y)*.62; var low := smoothstep(.75,.1,p.y)*.55; var s := smoothstep(-.3,.3,p.x)
	return {"pelvis":1-leg, "thigh_l":leg*s*(1-low), "calf_l":leg*s*low, "thigh_r":leg*(1-s)*(1-low), "calf_r":leg*(1-s)*low}
static func _build() -> void:
	var rig0: Node3D = load("res://assets/anim/widow_rig.scn").instantiate(); var s: Skeleton3D = rig0.get_node("Armature/Skeleton3D"); var ar: Transform3D = (rig0.get_node("Armature") as Node3D).transform * s.transform
	_skin = Skin.new()
	for i in s.get_bone_count(): var g := s.get_bone_global_rest(i); jn[s.get_bone_name(i)] = ar*g.origin*K; bi[s.get_bone_name(i)] = i; _skin.add_bind(i, g.affine_inverse())
	k = Kit.new(); W = []; H = []; vi = 0; hi = 0; var hang := func(p): return smoothstep(1.35,0.0,p.y)*.9
	# falda interior con pliegues
	var rows := []; var ctr := []; var pr := [[1.5,.2],[1.36,.27],[1.2,.33],[.95,.43],[.68,.54],[.4,.66],[.16,.78],[0.0,.86]]; var N := 52
	for q in pr:
		var r := []; var am := smoothstep(1.4,.1,q[0])*.085
		for j in N: var a := TAU*j/N; var rr: float = q[1]*(1 + am*(cos(a*13) + .5*cos(a*5+1.3))); r.append(Vector3(sin(a)*rr, q[0] - (.05+.1*_nz(j,7) if q[0] == 0.0 else 0.0), cos(a)*rr*.94 - .04))
		rows.append(r); ctr.append(Vector3(0,q[0],-.04))
	_sheet(rows, ctr, true, func(i,j): return CLOTH.darkened(.25) if j%4 == 2 else (CLOTH.lerp(OVER,.35) if i == 6 else CLOTH)); _bind(_skirt_w, hang)
	# sobrefalda rota, abierta por delante
	rows = []; ctr = []; N = 41; pr = [[1.52,.225],[1.36,.31],[1.18,.385],[.95,.48],[.72,.57],[.5,.66]]
	for i in pr.size():
		var r := []
		for j in N:
			var a := lerpf(.42+.35*(1.0-pr[i][0]/1.52), TAU-.42-.35*(1.0-pr[i][0]/1.52), float(j)/(N-1)); var last := i == pr.size()-1; var rr: float = pr[i][1]*(1+.05*cos(a*9)*i/5.0)
			r.append(Vector3(sin(a)*rr, pr[i][0] - ((.34 if j%4 == 1 else (.12 if j%2 else -.1))*(.5+_nz(j,3)) if last else 0.0), cos(a)*rr*.95 - .04))
		rows.append(r); ctr.append(Vector3(0,pr[i][0],-.04))
	_sheet(rows, ctr, false, func(i,j): return TRIM if j == 0 or j == 39 else (OVER.darkened(.3) if (i+j)%5 == 0 else OVER)); _bind(_skirt_w, hang)
	# torso y corsé
	rows = []; ctr = []; N = 18
	for q in [[1.42,.225,.8],[1.52,.185,.82],[1.64,.215,.8],[1.78,.26,.76],[1.9,.27,.68],[1.99,.17,.7],[2.08,.1,.9]]:
		var r := []; for j in N: var a := TAU*j/N; r.append(Vector3(sin(a)*q[1], q[0], cos(a)*q[1]*q[2] - .09))
		rows.append(r); ctr.append(Vector3(0,q[0],-.09))
	_sheet(rows, ctr, true, func(i,_j): return CLOTH.lerp(OVER,.6) if i < 3 else CLOTH); _bind(_spine, func(_p): return 0.0)
	for sd in [-1,1]:
		for i in 4:   # costillas cosidas a la tela
			var y := 1.56 + i*.085; var w := .1 + i*.022; var zf := .075 + i*.012
			k.beam(Vector3(.018*sd,y-.02,zf+.02), Vector3(w*sd,y+.015,zf-.012), .017, BONE.darkened(.25)); k.beam(Vector3(w*sd,y+.015,zf-.012), Vector3((w+.075)*sd,y+.055,zf-.1), .015, BONE.darkened(.4))
	k.beam(Vector3(0,1.5,.09), Vector3(0,1.86,.118), .02, BONE.darkened(.35)); _bind(_spine, func(_p): return 0.0)
	# cadena de bronce y campanilla rajada: la que le falta a la ciudad
	var pv := Vector3(-.27,1.36,.1)
	for i in 11: var t := i/10.0; var q := Vector3(lerpf(-.26,.27,t),1.38-.17*sin(PI*t),.12+.22*sin(PI*t)); k.beam(pv, q, .016 if i%2 else .024, BRONZE); pv = q
	k.lathe(Vector3(-.02,1.03,.335), [Vector2(.075,0),Vector2(.062,.025),Vector2(.046,.08),Vector2(.034,.12),Vector2(.001,.14)], 9, BRONZE); k.beam(Vector3(-.02,1.03,.41), Vector3(-.035,1.1,.387), .008, DARK); k.ball(Vector3(-.02,1.02,.335), .018, 5, BRONZE.darkened(.5)); _bind(func(_p): return {"pelvis":1.0}, func(p): return .3 if p.y < 1.2 else 0.0)
	# chal en picos
	rows = []; ctr = []; N = 34
	for i in 5:
		var q: Array = [[2.1,.13,.95],[2.03,.24,.8],[1.94,.39,.66],[1.76,.47,.66],[1.5,.52,.7]][i]; var r := []
		for j in N: var a := TAU*j/N; var fr := smoothstep(.75,1.0,cos(a)); r.append(Vector3(sin(a)*q[1], q[0] - ((.17 if j%4 == 0 else (.03 if j%2 else -.06))*(.6+_nz(j,1)) - fr*.3 if i == 4 else 0.0), cos(a)*q[1]*q[2] - .1))
		rows.append(r); ctr.append(Vector3(0,q[0],-.1))
	_sheet(rows, ctr, true, func(i,j): return TRIM.darkened(.25) if i == 3 and j%2 == 0 else (OVER if (i+j)%3 else OVER.darkened(.3)))
	_bind(func(p): var a := smoothstep(.14,.4,absf(p.x))*.55*smoothstep(2.05,1.85,p.y); return {"spine_03":1-a, ("upperarm_l" if p.x > 0 else "upperarm_r"):a}, func(p): return smoothstep(1.85,1.35,p.y)*.45)
	_head(); for sd in ["l","r"]: _arm(sd)
	# jirones largos por la espalda
	for i in 7:
		var a := PI + (i-3)*.27; rows = []; ctr = []; var ln := 1.25 + .5*_nz(i,9); var wd := .05 + .035*_nz(i,2)
		for j in 8: var t := j/7.0; var y := 1.86 - ln*t; var rr := .3 + .42*t*t + .12*t; var sx := cos(a)*wd*(1-t*.75); var c := Vector3(sin(a)*rr, y, cos(a)*rr*.95-.08); rows.append([c+Vector3(sx,0,0), c-Vector3(sx,0,0)]); ctr.append(Vector3(0,y,0))
		_sheet(rows, ctr, false, func(r,_j): return TRIM.darkened(.35) if r%3 == 2 else OVER.darkened(.15))
	_bind(func(p): var t := smoothstep(1.8,1.1,p.y); return {"spine_03":1-t, "pelvis":t}, func(p): return smoothstep(1.85,.5,p.y)*1.15)
	_pack(ar); rig0.free()
static func _head() -> void:
	var hb := func(p): var t := smoothstep(1.98,2.16,p.y); return {"spine_03":(1-t)*.6, "neck_01":(1-t)*.4, "head":t}
	var c := Vector3(0,2.31,-.035); var rows := []; var ctr := []; var N := 21; var el := []; var er := []
	for q in [[1.97,.27,.1,-.02],[2.08,.215,.42,.0],[2.2,.215,.74,.03],[2.33,.232,.8,.04],[2.46,.215,.68,.035],[2.56,.15,.42,-.0],[2.64,.075,.15,-.08],[2.69,.02,.0,-.15]]:
		var r := []
		for j in N:
			var a := lerpf(q[2], TAU-q[2], float(j)/(N-1)); var f := maxf(0,cos(a)); r.append(Vector3(sin(a)*q[1]*.92, q[0], cos(a)*q[1]*1.05 + c.z + q[3] + f*.05))
		rows.append(r); ctr.append(Vector3(0,q[0],c.z+q[3])); el.append(r[0]); er.append(r[N-1])
	_sheet(rows, ctr, false, func(i,j): return OVER.darkened(.35) if (i*2+j)%5 == 0 else OVER)
	for e in [el,er]: for i in 6: k.beam(e[i], e[i+1], .026, TRIM)   # ribete de la capucha
	k.ball(c + Vector3(0,.0,-.01), .165, 10, DARK, 0, Vector3(1,1.2,.95)); _bind(hb, func(_p): return 0.0)
	k.outline = false
	for sd in [-1,1]:
		k.ball(Vector3(.062*sd,2.335,.118), .029, 8, Color.WHITE, 5, Vector3(1.3,.72,.6))
		for i in 2: var x: float = (.05+.022*i)*sd; k.beam(Vector3(x,2.318,.137), Vector3(x*1.05,2.318-[.13,.07][i],.136), .0035, Color.WHITE, 5)
	for i in 7: var x := (i-3)*.017; k.box(Vector3(x,2.212,.128-absf(x)*.35), Vector3(.013,.034 - .004*absi(i-3),.012), BONE.darkened(.35), 0, Vector3(.1,0,0))
	_to("head")
	for i in 6: var x := (i-2.5)*.017; k.box(Vector3(x,2.176,.122-absf(x)*.35), Vector3(.013,.03,.012), BONE.darkened(.45), 0, Vector3(-.15,0,0))
	_to("jaw"); k.outline = true
static func _arm(s: String) -> void:
	var a := J("upperarm_"+s); var b := J("lowerarm_"+s); var h := J("hand_"+s); var N := 11
	var up := func(p): var t := clampf((p-a).dot(b-a)/(b-a).length_squared(),0,1); t = smoothstep(.7,1.15,t); return {"upperarm_"+s:1-t, "lowerarm_"+s:t}
	var tube := func(p0: Vector3, p1: Vector3, prof: Array, rag: bool) -> void:
		var z := (p1-p0).normalized(); var x := z.cross(Vector3.FORWARD).normalized(); var y := z.cross(x); var rows := []; var ctr := []
		for i in prof.size():
			var c := p0.lerp(p1, prof[i][0]); var r := []
			for j in N: var g := TAU*j/N; r.append(c + (x*cos(g)+y*sin(g))*prof[i][1] + (z*(.09*_nz(j,5)-.02) if rag and i == prof.size()-1 else Vector3.ZERO))
			rows.append(r); ctr.append(c)
		_sheet(rows, ctr, true, func(i,j): return TRIM.darkened(.2) if rag and i == prof.size()-2 else (CLOTH if (i+j)%4 else CLOTH.darkened(.3)))
	tube.call(a, b, [[-.12,.05],[.0,.088],[.5,.08],[1.08,.074]], false); _bind(up, func(_p): return 0.0)
	tube.call(b, h, [[-.08,.074],[.25,.09],[.55,.125],[.82,.165],[.88,.17]], true); _bind(func(_p): return {"lowerarm_"+s:1.0}, func(p): return smoothstep(.2,1.0,(p-b).dot(h-b)/(h-b).length_squared())*.33)
	for o in [-.018,.018]: k.beam(b.lerp(h,.45)+Vector3(o,0,o), h+Vector3(o*.7,0,o*.7), .021, BONE.darkened(.12))
	_to("lowerarm_"+s); k.ball(h, .034, 6, BONE.darkened(.1)); _to("hand_"+s)
	for f in ["index","middle","ring","pinky","thumb"]:
		var p1 := J("%s_01_%s" % [f,s]); var p2 := J("%s_02_%s" % [f,s]); var p3 := J("%s_03_%s" % [f,s]); var g := .85 if f in ["pinky","thumb"] else 1.0
		k.beam(h, p1, .026*g, BONE.darkened(.08)); _to("hand_"+s); k.ball(p1, .018*g, 5, BONE); k.beam(p1, p2, .023*g, BONE); _to("%s_01_%s" % [f,s]); k.ball(p2, .016*g, 5, BONE); k.beam(p2, p3, .02*g, BONE); _to("%s_02_%s" % [f,s])
		var dr := (p3-p2).normalized(); var t := p3 + dr*.085*g; k.ball(p3, .014*g, 5, BONE); k.beam(p3, t, .017*g, BONE); k.beam(t, t + dr*.065*g, .01, Color(.06,.05,.06)); _to("%s_03_%s" % [f,s])
static func _pack(ar: Transform3D) -> void:
	var inv := ar.affine_inverse(); _mesh = ArrayMesh.new()
	for sf in 2:
		var V: PackedVector3Array = k.v if sf == 0 else k.hv; var Nn: PackedVector3Array = k.n if sf == 0 else k.hn; var X: Array = W if sf == 0 else H
		var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var cu := PackedFloat32Array(); var b := PackedInt32Array(); var w := PackedFloat32Array()
		for i in V.size():
			v.append(inv*(V[i]/K)); n.append((inv.basis*Nn[i]).normalized()); u.append(Vector2(k.u[i].x if sf == 0 else 0.0, X[i][1])); cu.append_array([V[i].x,V[i].y,V[i].z])
			var q: Dictionary = X[i][0]; var ks := q.keys(); ks.sort_custom(func(l,r): return q[l] > q[r]); var tot := 0.0
			for j in 4: if j < ks.size(): tot += q[ks[j]]
			for j in 4: b.append(bi[ks[j]] if j < ks.size() else 0); w.append(q[ks[j]]/tot if j < ks.size() else 0.0)
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_CUSTOM0] = cu; a[Mesh.ARRAY_BONES] = b; a[Mesh.ARRAY_WEIGHTS] = w
		if sf == 0: a[Mesh.ARRAY_COLOR] = k.c
		_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	k = null; W = []; H = []
