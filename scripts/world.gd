class_name World extends Node3D
## Vesperia: islas, puentes, campanas, escondites. Suelo por fórmula (sin motor de física): nadie se cae.
const STONE := Color(.42,.45,.47); const DARK := Color(.2,.22,.25); const ROCK := Color(.27,.3,.33)
const WOOD := Color(.42,.28,.18); const WOOD2 := Color(.3,.2,.14); const GRASS := Color(.24,.42,.33); const LEAF := Color(.13,.3,.25)
const BRONZE := Color(.5,.37,.2); const CLOTH := [Color(.62,.22,.2),Color(.2,.45,.47),Color(.72,.52,.25),Color(.36,.25,.4)]
const Z := {"hub":Vector3(0,0,0),"garden":Vector3(-40,5,-28),"market":Vector3(44,1,-14),"library":Vector3(4,9,-60),"barrio":Vector3(-34,-3,36),"under":Vector3(4,-24,-2),"p1":Vector3(20,-8,26),"p2":Vector3(30,-17,4)}
const RAD := {"hub":12.0,"garden":15.0,"market":15.0,"library":14.0,"barrio":17.0,"under":9.0,"p1":3.6,"p2":3.6}
const BRIDGES := [["hub","garden"],["hub","market"],["hub","barrio"],["garden","library"],["library","market"],["garden","barrio"],["hub","library"],["hub","p1"],["p1","p2"],["p2","under"]]
const BELLS := [["hub",95.0],["garden",180.0],["garden",-112.0],["market",-30.0],["market",70.0],["library",-90.0],["barrio",170.0],["barrio",60.0],["under",190.0],["under",0.0]]
var areas := []      ## {t:"d"/"b", c,r | a,b,w,sag, id, on}
var blocks := []     ## {c:Vector2,h:Vector2,ang,y0,y1} o {c,r,y0,y1}
var graph := AStar3D.new(); var gid := {}
var bells := []      ## {pos, stand, zone, node, pitch}
var hides := []      ## {pos, look, zone, uses}
var notes := {}; var chimes := []; var gates := []; var perches := []
var neighbours := []; var portraits := []; var cups := []; var bruna: MeshInstance3D; var reddoor: MeshInstance3D
var candle_pos := Vector3(1.9,.95,-4.6); var table_pos := Vector3(1.4,0,-4.2); var bruna_bell := Vector3(3.4,0,8.6)
var sea: MeshInstance3D; var sky: MeshInstance3D; var rng := RandomNumberGenerator.new(); var flowers: MultiMeshInstance3D; var kites := []; var books := []

func rim(z: String, deg: float, off := 0.0) -> Vector3:
	return Z[z] + Vector3(cos(deg_to_rad(deg)), 0, sin(deg_to_rad(deg))) * (RAD[z] + off)
func dir_deg(a: String, b: String) -> float:
	var d: Vector3 = Z[b] - Z[a]; return rad_to_deg(atan2(d.z, d.x))
func bridge_id(a: String, b: String) -> int:
	for i in BRIDGES.size():
		if a in BRIDGES[i] and b in BRIDGES[i]: return i
	return -1
func busy(z: String, deg: float, m: float) -> bool:
	for b in BRIDGES:
		if z in b and absf(wrapf(dir_deg(z, b[1] if b[0] == z else b[0]) - deg, -180, 180)) < m: return true
	for b in BELLS:
		if b[0] == z and absf(wrapf(b[1] - deg, -180, 180)) < m: return true
	return false

func build() -> void:
	rng.seed = 909
	for z in ["hub","garden","market","library","barrio","p1","p2","under"]:
		var k := Kit.new(); _island(k, z); var from := blocks.size(); var slabs := k.v.size(); k.ground = Z[z].y
		if has_method("_" + z): call("_" + z, k)
		k.ground = NAN; _contact(k, z, from, slabs)
		k.node(self, z)
	for i in BRIDGES.size(): _bridge(i)
	_bells(); _far(); _graph(); _actors()

func _top(z: String) -> Color: return {"garden":GRASS,"hub":Color(.33,.42,.36),"library":Color(.36,.36,.42),"barrio":Color(.38,.36,.37),"market":Color(.43,.38,.33)}.get(z, STONE)
## Sombras de contacto: cada obstáculo oscurece el suelo a su alrededor, sin transparencias ni luces.
func _contact(k: Kit, z: String, from: int, slabs: int) -> void:
	var c: Vector3 = Z[z]; var lim: float = RAD[z] - .45; var list := blocks.slice(from); var top := _top(z)
	if z == "hub":
		list = list.filter(func(b): return absf(b.c.x) > 4.1 or b.c.y > .1 or b.c.y < -7.3)
		for b in blocks.slice(from): if not b in list and b.has("h") and minf(b.h.x, b.h.y) > .15: _skirt(k, b, c, lim, .056, WOOD, 4, .45)
		list.append({"c":Vector2(0,-3.7),"h":Vector2(4,3.5),"ang":0.0})
	var i := 0
	for b in list: _skirt(k, b, c, lim, .005 + .0006 * (i % 12), top, 0, .95); i += 1
	# las losas sueltas quedan por encima de la falda: se oscurecen igual, vértice a vértice
	for j in slabs:
		var p := k.v[j]
		if p.y < c.y + .01 or p.y > c.y + .05: continue
		var f := 1.0; var q := Vector2(p.x, p.z)
		for b in list:
			var d: float
			if b.has("r"): d = q.distance_to(b.c) - b.r
			else:
				var l := Basis(Vector3.UP, -b.ang) * Vector3(q.x-b.c.x, 0, q.y-b.c.y); d = Vector2(maxf(absf(l.x)-b.h.x,0), maxf(absf(l.z)-b.h.y,0)).length()
			if d < .95: f = minf(f, lerpf(.4, 1.0, clampf(d/.95, 0, 1)))
		if f < 1.0: var cc := k.c[j]; k.c[j] = Color(cc.r*f, cc.g*f, cc.b*f)
func _skirt(k: Kit, b: Dictionary, c: Vector3, lim: float, y: float, col: Color, kind: float, w: float) -> void:
	var inn := []; var out := []; var o := Vector3(b.c.x, c.y + y, b.c.y)
	if b.has("r"):
		for s in 10: var q := Vector3(cos(TAU*s/10), 0, sin(TAU*s/10)); inn.append(o + q*b.r*.6); out.append(o + q*(b.r + w*.8))
	else:
		var bs := Basis(Vector3.UP, b.ang)
		for s in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]: inn.append(o + bs*Vector3(s.x*(b.h.x-.12),0,s.y*(b.h.y-.12))); out.append(o + bs*Vector3(s.x*(b.h.x+w),0,s.y*(b.h.y+w)))
	for a in [inn, out]:
		for s in a.size():
			var r := Vector2(a[s].x-c.x, a[s].z-c.z)
			if r.length() > lim: r = r.normalized()*lim; a[s] = Vector3(c.x+r.x, a[s].y, c.z+r.y)
	k.skirt(inn, out, col, kind)
## Mancha redonda bajo quien se mueve.
static func blob(parent: Node3D, r: float) -> ShaderMaterial:
	var pm := PlaneMesh.new(); pm.size = Vector2(r*2, r*2); var m := ShaderMaterial.new(); m.shader = load("res://shaders/blob.gdshader"); pm.material = m
	var n := MeshInstance3D.new(); n.mesh = pm; n.position.y = .05; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(n); return m

func _island(k: Kit, z: String) -> void:
	var c: Vector3 = Z[z]; var r: float = RAD[z]; var top := _top(z)
	areas.append({"t":"d","c":c,"r":r - .55,"id":z,"on":true})
	var dep := 8.5 if z == "hub" else r * 1.15
	k.outline = false
	k.lathe(c, [Vector2(.001,0),Vector2(r*.35,-.004),Vector2(r*.7,-.008),Vector2(r-.4,-.012),Vector2(r,-.08)], 32, top)
	k.outline = true
	k.lathe(c, [Vector2(r,-.08),Vector2(r+.12,-.5),Vector2(r-.3,-.9)], 32, top.darkened(.25), 0, .02)
	k.lathe(c, [Vector2(r-.3,-.9),Vector2(r*.86,-dep*.22),Vector2(r*.66,-dep*.42),Vector2(r*.42,-dep*.7),Vector2(r*.18,-dep*.92),Vector2(.05,-dep*1.12)], 18, ROCK, 0, .22, Vector2.ONE, 3 + int(r))
	if z in ["hub","garden","library","barrio"]:
		k.outline = false
		for i in int(r * 9):
			var a := rng.randf()*TAU; var p := c + Vector3(cos(a),0,sin(a))*sqrt(rng.randf())*(r-.6)
			if z == "hub" and absf(p.x) < 4.3 and p.z < .1 and p.z > -7.4: continue
			var h := rng.randf_range(.12,.34); var o := Vector3(cos(a*7),0,sin(a*7))*.09
			var gc := LEAF.lightened(rng.randf()*.2) if z != "barrio" else Color(.25,.3,.27)
			for q in [-1,0,1]: k.tri(p+o*(q-.5), p+o*(q+.5), p+o*q*1.9+Vector3(0,h*(1.0-.25*absf(q)),0), Vector3(-o.z,.3,o.x), gc); k.tri(p+o*(q-.5), p+o*(q+.5), p+o*q*1.9+Vector3(0,h*(1.0-.25*absf(q)),0), Vector3(o.z,.3,-o.x), gc)
		k.outline = true
	if z in ["market","barrio","library","under"]:
		k.outline = false
		for i in int(r * r * .55):
			var a := rng.randf()*TAU; var p := c + Vector3(cos(a),0,sin(a))*sqrt(rng.randf())*(r-.9)
			k.box(p, Vector3(rng.randf_range(.5,1.1),.035,rng.randf_range(.4,.8)), top.lightened(rng.randf_range(-.05,.16)) if rng.randf() < .7 else top.darkened(.22), 0, Vector3(0,rng.randf()*3,0))
		k.outline = true
	# enredaderas y parapeto
	for i in int(r * 2.4):
		var a := rng.randf() * TAU; var p := c + Vector3(cos(a),0,sin(a)) * (r + .05); var l := rng.randf_range(1.2, 4.5)
		k.outline = false; k.box(p + Vector3(0,-l/2,0), Vector3(.16,l,.05), LEAF.lightened(rng.randf()*.12), 0, Vector3(0,-a+PI/2,0), 1.8); k.outline = true
	var cnt := int(TAU * r / 2.1); var prev = null; var first = null
	for i in cnt + 1:
		var dg := 360.0 * i / cnt
		if i == cnt:
			if prev != null and first != null and first[1] == 0: k.beam(prev, first[0], .06, WOOD2)
			break
		if busy(z, dg, rad_to_deg(1.5 / r)): prev = null; continue
		var p := rim(z, dg, -.28)
		k.box(p + Vector3(0,.42,0), Vector3(.22,.95,.22), DARK if z != "garden" else WOOD2, 0, Vector3(0,-deg_to_rad(dg),0), .8)
		var h := p + Vector3(0,.78,0)
		if prev != null: k.beam(prev, h, .06, WOOD2)
		if first == null: first = [h, i]
		prev = h

func _bridge(i: int) -> void:
	var za: String = BRIDGES[i][0]; var zb: String = BRIDGES[i][1]
	var d1 := dir_deg(za, zb); var a := rim(za, d1, -.5); var b := rim(zb, d1 + 180, -.5)
	var k := Kit.new(); var L := a.distance_to(b); var sag := L * .045
	areas.append({"t":"b","a":rim(za, d1, -1.6),"b":rim(zb, d1 + 180, -1.6),"w":.72,"sag":sag,"id":"b%d" % i,"on":true,"bi":i})
	var dr := (b - a).normalized(); var fl := Vector3(dr.x,0,dr.z).normalized(); var sd := Vector3(-fl.z,0,fl.x)
	var np := int(L / .5); var ang := -atan2(fl.z, fl.x)
	for j in np:
		var t := (j + .5) / np; var p := a.lerp(b, t) + Vector3(0,-sag*4*t*(1-t) - .06,0)
		k.outline = j % 2 == 0
		k.box(p + sd * rng.randf_range(-.06,.06), Vector3(.38,.07,2.0), WOOD.darkened(rng.randf()*.35), 0, Vector3(rng.randf_range(-.03,.03),ang+rng.randf_range(-.04,.04),0))
	k.outline = true
	var seg := int(L / 2.6); var pl = null; var pr = null
	for j in seg + 1:
		var t := float(j) / seg; var p := a.lerp(b, t) + Vector3(0,-sag*4*t*(1-t),0)
		var l := p + sd * 1.0 + Vector3(0,.95,0); var r := p - sd * 1.0 + Vector3(0,.95,0)
		for q in [l, r]: k.outline = j % 2 == 0; k.box(q - Vector3(0,.5,0), Vector3(.07,1.05,.07), WOOD2)
		k.outline = false
		if pl != null: k.beam(pl, l, .055, WOOD2); k.beam(pr, r, .055, WOOD2); k.beam(pl - Vector3(0,.45,0), l - Vector3(0,.45,0), .035, WOOD2); k.beam(pr - Vector3(0,.45,0), r - Vector3(0,.45,0), .035, WOOD2)
		pl = l; pr = r
	k.outline = true
	for e in [a, b]:
		for s in [-1, 1]:
			k.box(e + sd * s * 1.15 + Vector3(0,.9,0), Vector3(.3,2.2,.3), DARK, 0, Vector3(0,ang,0), .75)
			k.box(e + sd * s * 1.15 + Vector3(0,2.12,0), Vector3(.17,.24,.17), Color.WHITE, 7 if za != "p1" else 0, Vector3(0,ang,0))
	k.node(self, "bridge%d" % i)
	# verja para puentes cerrados
	var g := Kit.new()
	for e in [a + fl * .3, b - fl * .3]:
		for s in [-.8,-.4,0,.4,.8]: g.box(e + sd * s + Vector3(0,.85,0), Vector3(.08,1.8,.08), DARK)
		g.beam(e + sd * 1.05 + Vector3(0,1.5,0), e - sd * 1.05 + Vector3(0,.5,0), .12, WOOD); g.beam(e - sd * 1.05 + Vector3(0,1.5,0), e + sd * 1.05 + Vector3(0,.5,0), .12, WOOD)
	var gn := g.node(self, "gate%d" % i); gn.visible = false; gates.append(gn)
	perches.append({"p":mid(i),"b":i})

func mid(i: int) -> Vector3:
	var A = null
	for q in areas:
		if q.get("bi", -1) == i: A = q
	return A.a.lerp(A.b, .5) + Vector3(0, -A.sag, 0)

func _win(k: Kit, p: Vector3, w: float, h: float, ang: float, lit := true) -> void:
	var s := k.xf; k.xf = s * Transform3D(Basis(Vector3.UP, ang), p)
	k.outline = false
	k.box(Vector3(0,0,.02), Vector3(w+.2,h+.2,.08), WOOD2); k.box(Vector3(0,0,.07), Vector3(w,h,.04), Color.WHITE, 1 if lit else 0)
	k.box(Vector3(0,0,.1), Vector3(.05,h,.04), WOOD2); k.box(Vector3(0,h*.12,.1), Vector3(w,.05,.04), WOOD2)
	k.outline = true; k.box(Vector3(0,-h/2-.12,.12), Vector3(w+.35,.09,.3), WOOD2)
	k.xf = s

func _blk(c: Vector3, hx: float, hz: float, ang := 0.0, h := 4.0) -> void:
	blocks.append({"c":Vector2(c.x,c.z),"h":Vector2(hx,hz),"ang":ang,"y0":c.y-1,"y1":c.y+h})
func _cyl(c: Vector3, r: float) -> void: blocks.append({"c":Vector2(c.x,c.z),"r":r,"y0":c.y-1,"y1":c.y+4})

func _hide(k: Kit, z: String, deg: float, r: float, style: int) -> void:
	var p: Vector3 = Z[z] + Vector3(cos(deg_to_rad(deg)),0,sin(deg_to_rad(deg))) * r; var ang := -deg_to_rad(deg) - PI/2
	var s := k.xf; k.xf = Transform3D(Basis(Vector3.UP, ang), p)
	if style == 0: # armario
		k.box(Vector3(0,1.15,0), Vector3(1.3,2.3,.95), WOOD); k.box(Vector3(0,2.38,0), Vector3(1.5,.16,1.1), WOOD2)
		for x in [-.31,.31]:
			k.box(Vector3(x,1.15,.5), Vector3(.56,2.0,.06), WOOD.lightened(.1))
			for y in 4: k.box(Vector3(x,1.45+y*.13,.54), Vector3(.4,.05,.03), Color(.02,.02,.02))
		k.box(Vector3(.05,1.1,.56), Vector3(.05,.16,.06), BRONZE)
	else: # seto hueco
		k.lathe(Vector3.ZERO, [Vector2(.95,0),Vector2(1.1,.7),Vector2(.95,1.5),Vector2(.5,2.05),Vector2(.01,2.2)], 9, LEAF, 0, .25, Vector2.ONE, int(deg)+500)
		k.box(Vector3(0,.75,.86), Vector3(.75,1.3,.3), Color(.02,.03,.03))
	k.xf = s; _cyl(p, .75)
	hides.append({"pos":p,"look":(Z[z]-p).normalized(),"zone":z,"uses":0})

func _cypress(k: Kit, p: Vector3, h: float) -> void:
	k.box(p + Vector3(0,.3,0), Vector3(.2,.7,.2), WOOD2)
	k.lathe(p + Vector3(0,.5,0), [Vector2(.02,0),Vector2(h*.13,h*.1),Vector2(h*.15,h*.35),Vector2(h*.1,h*.68),Vector2(.01,h)], 7, LEAF, 0, .22, Vector2.ONE, int(p.x*13+p.z*7)+900)
	_cyl(p, .5)
func _lamp(k: Kit, p: Vector3) -> void:
	k.box(p + Vector3(0,1.2,0), Vector3(.12,2.4,.12), DARK); k.box(p + Vector3(0,2.5,0), Vector3(.26,.34,.26), Color.WHITE, 7); k.cone(p + Vector3(0,2.68,0), .28, .25, 6, DARK); _cyl(p, .2)

func _hub(k: Kit) -> void:
	var w := Color(.5,.42,.34); var c := Vector3(0,0,-3.7)  # casa de Bruna 8x7
	for q in [[Vector3(0,1.6,-7.1),Vector3(8,3.2,.2)],[Vector3(-3.9,1.6,-3.7),Vector3(.2,3.2,7)],[Vector3(3.9,1.6,-3.7),Vector3(.2,3.2,7)],[Vector3(-2.35,1.6,-.3),Vector3(3.3,3.2,.2)],[Vector3(2.35,1.6,-.3),Vector3(3.3,3.2,.2)],[Vector3(0,2.85,-.3),Vector3(1.4,.7,.2)]]:
		k.box(q[0], q[1], w, 4)
		if q[0].y < 2: _blk(Vector3(q[0].x,0,q[0].z), q[1].x/2, q[1].z/2)
	k.box(Vector3(0,.02,-3.7), Vector3(7.8,.06,6.8), WOOD, 4)
	for i in 9: k.box(Vector3(-3.4+i*.85,.06,-3.7), Vector3(.03,.02,6.8), WOOD2)
	k.gable(c + Vector3(0,3.2,0), 9.4, 3.1, 8.2, Color(.24,.27,.33), w)
	for i in 5: k.beam(Vector3(-3.8,3.05,-6.6+i*1.45), Vector3(3.8,3.05,-6.6+i*1.45), .16, WOOD2)
	k.box(Vector3(2.6,5.2,-5.6), Vector3(.9,3,.9), STONE); k.box(Vector3(2.6,6.75,-5.6), Vector3(1.1,.2,1.1), DARK)
	for x in [-2.35, 2.35]: _win(k, Vector3(x,1.75,-.2), 1.0, 1.1, 0)
	_win(k, Vector3(-4.0,1.75,-3.7), 1.2, 1.1, -PI/2); _win(k, Vector3(4.0,1.75,-3.7), 1.2, 1.1, PI/2)
	k.box(Vector3(0,1.15,-.17), Vector3(1.56,.0+.1,.3), WOOD2); k.xf = Transform3D(Basis(Vector3.UP,1.25), Vector3(-.7,0,-.2)); k.box(Vector3(.1,1.2,.62), Vector3(.09,2.4,1.25), WOOD); k.xf = Transform3D.IDENTITY
	# chimenea, mesa puesta para dos, silla caída, estanterías, cama, mapa
	k.box(Vector3(2.6,.9,-6.6), Vector3(1.7,1.8,.9), STONE, 4); k.box(Vector3(2.6,.6,-6.13), Vector3(.95,.9,.04), Color(.02,.02,.02))
	for i in 4: k.cone(Vector3(2.35+i*.17,.2,-6.08), .11, .3+.14*(i%3), 5, Color.WHITE, 6, .3, i+2)
	k.box(Vector3(1.4,.8,-4.2), Vector3(1.5,.08,.95), WOOD, 4)
	for x in [-.65,.65]:
		for z in [-.38,.38]: k.box(Vector3(1.4+x,.38,-4.2+z), Vector3(.08,.76,.08), WOOD2, 4)
	_blk(Vector3(1.4,0,-4.2), .75, .48); _blk(Vector3(2.6,0,-6.6), .85, .5)
	k.box(Vector3(.2,.45,-4.2), Vector3(.45,.06,.45), WOOD2, 4); k.box(Vector3(0,.8,-4.2), Vector3(.06,.75,.45), WOOD2, 4)
	k.box(Vector3(2.75,.24,-3.2), Vector3(.45,.06,.45), WOOD2, 4, Vector3(0,.5,1.5)); k.box(Vector3(2.95,.1,-3.0), Vector3(.75,.06,.45), WOOD2, 4, Vector3(0,.5,.1))
	for x in [1.1,1.75]: k.lathe(Vector3(x,.85,-4.2), [Vector2(.001,0),Vector2(.14,.01),Vector2(.17,.03)], 10, Color(.75,.7,.6), 4)
	k.lathe(candle_pos - Vector3(0,.1,0), [Vector2(.05,0),Vector2(.05,.2),Vector2(.001,.21)], 6, Color(.85,.78,.6), 4); k.cone(candle_pos + Vector3(0,.12,0), .03, .12, 5, Color.WHITE, 6)
	for y in 4:
		k.box(Vector3(-3.55,.5+y*.6,-5.6), Vector3(.45,.05,1.9), WOOD2, 4)
		for i in 7: k.box(Vector3(-3.55,.64+y*.6,-6.4+i*.27+rng.randf()*.05), Vector3(.28,.22+rng.randf()*.14,.12+rng.randf()*.08), CLOTH[(i+y)%4].darkened(.3), 4)
	_blk(Vector3(-3.55,0,-5.6), .3, 1.0)
	k.box(Vector3(-3.2,.3,-2.2), Vector3(1.2,.45,2.0), WOOD2, 4); k.box(Vector3(-3.2,.58,-2.1), Vector3(1.15,.16,1.8), CLOTH[1], 4); _blk(Vector3(-3.2,0,-2.2), .6, 1.0)
	k.box(Vector3(-.4,1.75,-6.97), Vector3(2.6,1.5,.03), Color(.72,.62,.42), 4)
	for i in 7: k.box(Vector3(-1.4+i*.33,1.5+.4*sin(i*2.1),-6.94), Vector3(.18,.12,.02), Color(.3,.15,.1), 4)
	for i in 5: k.lathe(Vector3(-2+i*.9,2.7,-2.2-(i%2)), [Vector2(.12,0),Vector2(.08,.12),Vector2(.05,.2),Vector2(.001,.22)], 7, BRONZE, 4)
	for i in 9: portraits.append(Vector3(3.78,1.3+(i/3)*.55,-1.0-(i%3)*.55))
	# exterior
	for q in [[-9,3],[9.2,2.4],[-6.2,-9.2],[7.6,-8.0]]: _cypress(k, Vector3(q[0],0,q[1]), 5.0+rng.randf()*2)
	_lamp(k, Vector3(-2.2,0,2.6)); _lamp(k, Vector3(6.2,0,6.6))
	k.box(Vector3(5.2,.25,1.2), Vector3(.7,.5,.5), WOOD, 0, Vector3(0,.3,0))
	_flags(k, Vector3(0,.01,1.2), Vector3(0,.01,9))

func _flags(k: Kit, a: Vector3, b: Vector3) -> void:
	k.outline = false; var L := a.distance_to(b)
	for i in int(L / .75):
		var p := a.lerp(b, i * .75 / L)
		for s in [-.45,.4]: k.box(p + Vector3(s+rng.randf()*.1,.0,rng.randf()*.2), Vector3(.7,.05,.6), STONE.lightened(rng.randf()*.1), 0, Vector3(0,rng.randf()*.4,0))
	k.outline = true

func _garden(k: Kit) -> void:
	var c: Vector3 = Z.garden
	for i in 9:
		var dg := i * 40.0 + 12
		if not busy("garden", dg, 11): _cypress(k, rim("garden", dg, -1.8), 5 + rng.randf()*4)
	for q in [[-6,5,.4],[6.5,6,-.5],[-3,-7.5,1.2],[7,-1.5,1.5]]:
		var p := c + Vector3(q[0],0,q[1]); k.box(p + Vector3(0,.2,0), Vector3(3.6,.4,1.4), DARK, 0, Vector3(0,q[2],0)); k.box(p + Vector3(0,.42,0), Vector3(3.3,.06,1.1), Color(.16,.12,.1), 0, Vector3(0,q[2],0)); _blk(p, 1.8, .7, q[2])
	# templete
	for i in 6:
		var a := TAU * i / 6 + .4; var p := c + Vector3(cos(a),0,sin(a)) * 3.4
		k.lathe(p, [Vector2(.28,0),Vector2(.17,.2),Vector2(.15,2.8),Vector2(.27,3.0)], 7, STONE); _cyl(p, .3)
	k.lathe(c + Vector3(0,3,0), [Vector2(3.9,0),Vector2(3.9,.25),Vector2(3.4,.35),Vector2(2.6,1.4),Vector2(1.1,2.2),Vector2(.05,2.8)], 12, Color(.25,.4,.4))
	_hide(k, "garden", 55, 11.8, 1); _hide(k, "garden", -72, 11.6, 1); _lamp(k, c + Vector3(4.8,0,3.4))
	# flores que se cierran si corres
	var f := Kit.new(); f.outline = false
	for i in 6:
		var a := TAU * i / 6; var o := Vector3(cos(a),0,sin(a)); var s := Vector3(-sin(a),0,cos(a)) * .12
		f.quad(Vector3(0,.42,0) + o*.02, Vector3(0,.5,0) + o*.16 + s, Vector3(0,.62,0) + o*.32, Vector3(0,.5,0) + o*.16 - s, Vector3.UP, Color(.45,.95,.85), 1)
	for i in 5: f.box(Vector3(cos(i*1.25)*.05,.5,sin(i*1.25)*.05), Vector3(.03,.07,.03), Color(1,.85,.5), 2)
	f.box(Vector3(0,.21,0), Vector3(.03,.42,.03), LEAF); f.tri(Vector3(0,.1,0), Vector3(.2,.3,.05), Vector3(.05,.22,.1), Vector3.UP, LEAF)
	var m := f.mesh(false); var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/flower.gdshader"); m.surface_set_material(0, sm)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = m; mm.instance_count = 190
	for i in 190:
		var p: Vector3
		if i < 100:
			var q: Array = [[-6,5,.4],[6.5,6,-.5],[-3,-7.5,1.2],[7,-1.5,1.5]][i%4]; p = c + Vector3(q[0],.4,q[1]) + Basis(Vector3.UP,q[2]) * Vector3(rng.randf_range(-1.5,1.5),0,rng.randf_range(-.45,.45))
		else:
			var a := rng.randf()*TAU; p = c + Vector3(cos(a),0,sin(a)) * rng.randf_range(5,14.2)
		var sc := rng.randf_range(.6,1.35); mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*sc), p))
	flowers = MultiMeshInstance3D.new(); flowers.multimesh = mm; flowers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(flowers)

func _market(k: Kit) -> void:
	var c: Vector3 = Z.market; var j := 0
	for i in 12:
		var dg := i * 30.0 + 8
		if busy("market", dg, 15) or absf(wrapf(dg - 100, -180, 180)) < 16 or absf(wrapf(dg + 80, -180, 180)) < 14: continue
		var a := deg_to_rad(dg); var p := c + Vector3(cos(a),0,sin(a)) * 10.6; var ang := -a - PI/2
		k.xf = Transform3D(Basis(Vector3.UP, ang), p); var cl: Color = CLOTH[j % 4]
		k.box(Vector3(0,.5,0), Vector3(2.8,1.0,1.0), WOOD); k.box(Vector3(0,1.03,.1), Vector3(3.0,.08,1.3), WOOD2)
		for x in [-1.4,1.4]:
			for z in [-.7,.8]: k.box(Vector3(x,1.25,z), Vector3(.09,2.5,.09), WOOD2)
		for s in 6: k.box(Vector3(-1.4+s*.56,2.55,.15), Vector3(.56,.07,2.0), cl if s % 2 == 0 else Color(.75,.68,.55), 0, Vector3(.28,0,0))
		for s in 6: k.tri(Vector3(-1.68+s*.56,2.3,1.12), Vector3(-1.12+s*.56,2.3,1.12), Vector3(-1.4+s*.56,1.98,1.14), Vector3.BACK, cl if s % 2 == 0 else Color(.75,.68,.55))
		for s in 7:
			var h := rng.randf()
			if h < .4: k.lathe(Vector3(-1.2+s*.4,1.07,.15), [Vector2(.13,0),Vector2(.17,.15),Vector2(.08,.3),Vector2(.1,.36)], 7, CLOTH[(s+j)%4])
			elif h < .7: k.ball(Vector3(-1.2+s*.4,1.18,.2), .12, 6, Color(.7,.4,.15))
			else: k.box(Vector3(-1.2+s*.4,1.2,.1), Vector3(.25,.25,.25), WOOD.lightened(.15), 0, Vector3(0,h*9,0))
		for s in 4: k.lathe(Vector3(-1.05+s*.7,1.95,.75), [Vector2(.11,0),Vector2(.07,.1),Vector2(.045,.18),Vector2(.001,.2)], 6, BRONZE)
		k.xf = Transform3D.IDENTITY; _blk(p, 1.5, .75, ang)
		if j % 3 == 0: chimes.append({"p":p + (c - p).normalized() * 1.7})
		j += 1
	# fuente
	var f := c + Vector3(5.2,0,2.6); k.lathe(f, [Vector2(1.9,0),Vector2(2.0,.6),Vector2(1.7,.62),Vector2(1.65,.35),Vector2(.4,.35),Vector2(.3,1.4),Vector2(.9,1.6),Vector2(.8,1.7),Vector2(.2,1.62),Vector2(.12,2.3),Vector2(.001,2.4)], 14, STONE); _cyl(f, 2.05)
	_hide(k, "market", 100, 12.6, 0); _hide(k, "market", -80, 12.6, 0); _lamp(k, c + Vector3(-5,0,-4)); _lamp(k, c + Vector3(-2,0,7))
	# cuerdas con cometas y campanillas
	for i in 5:
		var a := i * TAU / 5; var b := a + 2.3; var p := c + Vector3(cos(a)*13,5.2,sin(a)*13); var q := c + Vector3(cos(b)*13,5.6,sin(b)*13); var pv = null
		k.box(p - Vector3(0,2.6,0), Vector3(.14,5.4,.14), WOOD2)
		for s in 13:
			var t := s / 12.0; var w := p.lerp(q, t) - Vector3(0,sin(PI*t)*1.3,0); k.outline = false
			if pv != null: k.beam(pv, w, .03, DARK)
			if s % 2 == 1: var cc: Color = CLOTH[(s+i)%4]; k.quad(w, w+Vector3(.28,-.35,0), w+Vector3(0,-.9,.05), w+Vector3(-.28,-.35,0), Vector3.BACK, cc); k.quad(w, w+Vector3(.28,-.35,0), w+Vector3(0,-.9,.05), w+Vector3(-.28,-.35,0), Vector3.FORWARD, cc)
			elif s > 0 and s < 12: k.lathe(w - Vector3(0,.32,0), [Vector2(.12,0),Vector2(.07,.16),Vector2(.001,.26)], 6, BRONZE)
			pv = w; k.outline = true

func _library(k: Kit) -> void:
	var c: Vector3 = Z.library; var st := Color(.45,.46,.52)
	for s in [-1,1]:
		for i in 5: # columnas y arcos
			var p := c + Vector3(s*4.6,0,-8+i*3.9); k.lathe(p, [Vector2(.45,0),Vector2(.28,.35),Vector2(.25,5.6),Vector2(.42,6)], 8, st); _cyl(p, .4)
			k.beam(p + Vector3(0,6,0), p + Vector3(-s*4.6,9.2,0), .3, st, 0, .45)
			if i < 4: k.beam(p + Vector3(0,6,0), p + Vector3(0,7.2,1.95), .25, st); k.beam(p + Vector3(0,7.2,1.95), p + Vector3(0,6,3.9), .25, st)
		for i in 3: # estanterías imposibles
			if busy("library", rad_to_deg(atan2(-6+i*5.2, s*8.2)), 18): continue
			var p := c + Vector3(s*8.2,0,-6+i*5.2); var hh := 5.5+(i%2)*2.0; var tl: float = .06*s*(i-1)
			k.xf = Transform3D(Basis.from_euler(Vector3(0,-s*PI/2,tl)), p)
			k.box(Vector3(0,hh/2,-.25), Vector3(3.6,hh,.12), WOOD2)
			for x in [-1.8,1.8]: k.box(Vector3(x,hh/2,0), Vector3(.14,hh,.62), WOOD)
			for y in int(hh/.72)+1:
				k.box(Vector3(0,y*.72+.05,0), Vector3(3.6,.08,.6), WOOD); var x := -1.65; k.outline = false
				while x < 1.6 and y < int(hh/.72):
					var w := rng.randf_range(.1,.3); var h := rng.randf_range(.36,.58)
					if rng.randf() < .88: k.box(Vector3(x+w/2,y*.72+.09+h/2,.04), Vector3(w*.92,h,.4), (CLOTH[rng.randi()%4] as Color).darkened(rng.randf()*.5), 0, Vector3(0,0,rng.randf_range(-.06,.06)))
					x += w
				k.outline = true
			k.xf = Transform3D.IDENTITY; _blk(p, .45, 1.95)
	k.beam(c + Vector3(0,9.2,-8), c + Vector3(0,9.2,7.6), .35, st)
	_hide(k, "library", -35, 11.6, 0); _hide(k, "library", 190, 11.9, 0)
	for z in [-3.0,3.6]:
		var p := c + Vector3(-1.9 if z < 0 else 2.0,0,z); k.box(p + Vector3(0,.8,0), Vector3(1.7,.1,.9), WOOD); k.box(p + Vector3(0,.4,0), Vector3(1.2,.8,.12), WOOD2); k.box(p + Vector3(.2,.9,0), Vector3(.5,.08,.36), Color(.8,.74,.6)); k.lathe(p + Vector3(-.55,.85,0), [Vector2(.05,0),Vector2(.05,.22),Vector2(.001,.23)], 6, Color(.85,.78,.6)); k.cone(p + Vector3(-.55,1.09,0), .035, .13, 5, Color.WHITE, 7); _blk(p, .9, .5)

func _barrio(k: Kit) -> void:
	var c: Vector3 = Z.barrio; var j := 0
	for i in 9:
		var dg := i * 40.0 - 8
		if busy("barrio", dg, 19): dg += 20
		if busy("barrio", dg, 17): continue
		var a := deg_to_rad(dg); var r := 13.2; var p := c + Vector3(cos(a),0,sin(a)) * r; var ang := -a - PI/2
		var h := 5.0 + rng.randf()*2.4; var w := 4.8; var wall := Color(.46,.38,.34).lightened(rng.randf()*.08) if j % 2 else Color(.36,.4,.43)
		k.xf = Transform3D(Basis(Vector3.UP, ang + rng.randf_range(-.08,.08)), p)
		k.box(Vector3(0,h/2,0), Vector3(w,h,4), wall); k.gable(Vector3(0,h,0), w+.7, 3.2+rng.randf()*1.6, 4.8, Color(.22,.2,.27), wall)
		for x in [-w/2,w/2]: k.box(Vector3(x,h/2,2.02), Vector3(.2,h,.12), WOOD2)
		k.box(Vector3(0,2.75,2.05), Vector3(w,.2,.14), WOOD2); k.beam(Vector3(-w/2,2.8,2.05), Vector3(0,h,2.05), .15, WOOD2); k.beam(Vector3(w/2,2.8,2.05), Vector3(0,h,2.05), .15, WOOD2)
		k.box(Vector3(-1.2,1.05,2.04), Vector3(1.05,2.1,.1), WOOD2); k.box(Vector3(-.85,1.0,2.12), Vector3(.08,.08,.06), BRONZE)
		_win(k, Vector3(1.1,1.5,2.0), 1.25, 1.15, 0); _win(k, Vector3(-1.1,3.9,2.0), 1.0, 1.2, 0); _win(k, Vector3(1.1,3.9,2.0), 1.0, 1.2, 0)
		k.box(Vector3(1.4,h+2.4,-1), Vector3(.6,2,.6), DARK)
		neighbours.append({"xf":k.xf * Transform3D(Basis.IDENTITY, Vector3(1.1,1.42,2.13))}); neighbours.append({"xf":k.xf * Transform3D(Basis.IDENTITY, Vector3(-1.1 if j % 2 else 1.1,3.78,2.13))})
		_blk(p, w/2+.1, 2.15, k.xf.basis.get_euler().y); k.xf = Transform3D.IDENTITY; j += 1
	k.lathe(c + Vector3(3,0,2.6), [Vector2(1.1,0),Vector2(1.15,.85),Vector2(.9,.87),Vector2(.88,.3),Vector2(.001,.3)], 11, STONE); _cyl(c + Vector3(3,0,2.6), 1.2)
	for s in [-1,1]: k.box(c + Vector3(3+s,1.4,2.6), Vector3(.12,1.4,.12), WOOD2)
	k.gable(c + Vector3(3,2.1,2.6), 2.6, .8, 1.8, Color(.22,.2,.27), WOOD2)
	_hide(k, "barrio", 8, 8.2, 0); _hide(k, "barrio", -140, 8.0, 0); _lamp(k, c + Vector3(-4,0,4)); _lamp(k, c + Vector3(2,0,-6.5))
	# cuerda de ropa
	k.beam(c + Vector3(-9,4.2,-3), c + Vector3(7,4.4,-7), .03, DARK)
	for i in 7: k.box(c + Vector3(-7.6+i*2,3.85,-3.35-i*.5), Vector3(.7,.8,.03), Color(.6,.58,.52) if i % 2 else CLOTH[i%4], 0, Vector3(0,.24,0))

func _under(k: Kit) -> void:
	var c: Vector3 = Z.under
	for i in 10:
		var a := TAU * i / 10 + .15
		if busy("under", rad_to_deg(a), 22): continue
		k.box(c + Vector3(cos(a)*7.6,1.4,sin(a)*7.6), Vector3(.7,2.8,.5), DARK, 0, Vector3(rng.randf_range(-.12,.12),-a,rng.randf_range(-.12,.12)), .7)
	k.outline = false
	for i in 24:
		var a := TAU*i/24; k.box(c + Vector3(cos(a)*4.2,.02,sin(a)*4.2), Vector3(.12,.04,.9), Color(1,1,1), 3 if i % 3 == 0 else 0, Vector3(0,-a,0))
	k.outline = true; _hide(k, "under", 110, 7.2, 0); _hide(k, "under", -70, 7.2, 0)

static func bell_kit(k: Kit, s: float, col: Color, seg := 18) -> void:
	k.lathe(Vector3.ZERO, [Vector2(1.02,-1.5),Vector2(1.08,-1.42),Vector2(.94,-1.22),Vector2(.76,-.8),Vector2(.66,-.25),Vector2(.6,.05),Vector2(.42,.24),Vector2(.001,.3)].map(func(q): return q*s), seg, col, 0, 0, Vector2.ONE, 1, col.lightened(.1))
	for y in [-1.2,-.72,-.02]: k.lathe(Vector3(0,y*s,0), [Vector2(.95 if y<-1 else (.76 if y<-.5 else .63),-.04),Vector2(1.0 if y<-1 else (.81 if y<-.5 else .67),0),Vector2(.95 if y<-1 else (.74 if y<-.5 else .62),.05)].map(func(q): return q*s), seg, col.lightened(.18))
	k.outline = false; k.lathe(Vector3(0,-1.45*s,0), [Vector2(1.0*s,0),Vector2(.001,.12*s)], seg, Color(.03,.03,.03)); k.outline = true
	k.box(Vector3(0,.4*s,0), Vector3(.3,.3,.3)*s, DARK); k.box(Vector3(0,-1.45*s,0), Vector3(.1,.7,.1)*s, DARK); k.ball(Vector3(0,-1.8*s,0), .2*s, 8, DARK)

func _bells() -> void:
	var ok := Kit.new(); bell_kit(ok, 1.05, BRONZE); var om := ok.mesh(); var g := Kit.new()
	for i in 10:
		var z: String = BELLS[i][0]; var dg: float = BELLS[i][1]; var n := MeshInstance3D.new(); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if i == 9:
			var k := Kit.new(); bell_kit(k, 3.0, Color(.36,.13,.1), 24); n.mesh = k.mesh(); n.position = Z.under + Vector3(0,9.6,0); add_child(n)
			for a in 3: g.beam(n.position + Vector3(0,1.2,0), Vector3(3.2*cos(a*2.1),-7.0,3.2*sin(a*2.1)), .26, DARK)
			bells.append({"pos":Z.under + Vector3(0,3.2,0),"stand":Z.under + Vector3(2.9,0,.7),"zone":z,"node":n,"pitch":.5}); continue
		var d := Vector3(cos(deg_to_rad(dg)),0,sin(deg_to_rad(dg))); var p := rim(z, dg, .95); var s := Vector3(-d.z,0,d.x)
		n.mesh = om; n.position = p + Vector3(0,2.75,0); add_child(n)
		for e in [-1,1]:
			var f: Vector3 = rim(z, dg, -.25) + s * e * 1.55; g.box(f + Vector3(0,2,0), Vector3(.3,4.2,.3), WOOD2, 0, Vector3(0,-deg_to_rad(dg),0)); g.beam(f + Vector3(0,3.9,0), p + s * e * .25 + Vector3(0,3.75,0), .22, WOOD2); g.beam(f + Vector3(0,2.4,0), f + d * .9 + Vector3(0,3.75,0), .14, WOOD2)
		g.beam(p + s * .5 + Vector3(0,3.75,0), p - s * .5 + Vector3(0,3.75,0), .26, WOOD2); g.box(p + Vector3(0,3.4,0), Vector3(.12,.7,.12), DARK)
		g.box(rim(z, dg, -.1) + Vector3(0,.35,0), Vector3(.12,.7,2.7), WOOD, 0, Vector3(0,-deg_to_rad(dg),0))
		bells.append({"pos":p + Vector3(0,1.7,0),"stand":rim(z, dg, -1.5),"zone":z,"node":n,"pitch":[1.0,1.125,1.25,1.5,.84,.75,.94,1.33,.67][i]})
	g.node(self, "frames")

func _far() -> void:
	var k := Kit.new(); k.outline = false; var r := RandomNumberGenerator.new(); r.seed = 41
	for i in 20:
		var a := TAU * i / 20 + r.randf()*.2; var d := r.randf_range(95,190); var p := Vector3(cos(a)*d, r.randf_range(-14,30), sin(a)*d); var s := r.randf_range(9,22); var col := Color(.16,.19,.22)
		k.lathe(p, [Vector2(.01,0),Vector2(s,0),Vector2(s*.8,-s*.3),Vector2(s*.35,-s*.8),Vector2(.05,-s*1.35)], 9, col, 0, .3, Vector2.ONE, i+70)
		for j in 6:
			var q := p + Vector3(r.randf_range(-.6,.6)*s,0,r.randf_range(-.6,.6)*s); var h := r.randf_range(3,13); var w := r.randf_range(1.6,3.6)
			k.box(q + Vector3(0,h/2,0), Vector3(w,h,w), col); k.cone(q + Vector3(0,h,0), w*.8, w*r.randf_range(1.2,2.6), 4, col.darkened(.3))
			var tc := -Vector3(q.x,0,q.z).normalized()
			for e in 2: k.box(q + tc*w*.72 + Vector3(0,h*(.45+.3*e),0), Vector3(.5,.8,.5), Color.WHITE, 1)
		if i % 2 == 0: k.lathe(p + Vector3(0,-s*1.2-5,0), [Vector2(2.6,0),Vector2(2.0,1.4),Vector2(1.5,3.4),Vector2(.01,4.2)], 10, Color(.25,.24,.2)); k.beam(p + Vector3(0,-s*1.2-1,0), p + Vector3(0,-s*.7,0), .3, col)
	k.node(self, "far")
	var sm := SphereMesh.new(); sm.radius = 300; sm.height = 600; sm.radial_segments = 24; sm.rings = 12
	sky = MeshInstance3D.new(); sky.mesh = sm; var m := ShaderMaterial.new(); m.shader = load("res://shaders/sky.gdshader"); m.render_priority = -100; sm.material = m; sky.extra_cull_margin = 9999; add_child(sky)
	var pm := PlaneMesh.new(); pm.size = Vector2(620,620); sea = MeshInstance3D.new(); sea.mesh = pm; m = ShaderMaterial.new(); m.shader = load("res://shaders/sea.gdshader"); pm.material = m; add_child(sea)

func _n(nm: String, p: Vector3) -> void: gid[nm] = gid.size(); graph.add_point(gid[nm], p)
func _e(a: String, b: String) -> void: graph.connect_points(gid[a], gid[b])
func _graph() -> void:
	_n("hub", Vector3(0,0,4)); _n("hubw", Vector3(-6.6,0,.6)); _n("hube", Vector3(6.4,0,-.6)); _n("hubn", Vector3(6.0,0,-8.2)); _n("home", Vector3(0,0,-1.6)); _e("hub","hubw"); _e("hub","hube"); _e("hube","hubn"); _e("hub","home")
	for z in ["garden","market","library","barrio","p1","p2"]: _n(z, Z[z])
	_n("under", Z.under + Vector3(5.6,0,1.2))
	for i in BRIDGES.size():
		var a: String = BRIDGES[i][0]; var b: String = BRIDGES[i][1]; var d := dir_deg(a, b)
		_n("m%d" % i, mid(i)); _n("a%d" % i, rim(a, d, -1.6)); _n("z%d" % i, rim(b, d + 180, -1.6))
		var s: String = {"garden":"hubw","market":"hube","library":"hubn"}.get(b, "hub") if a == "hub" else a
		_e(s, "a%d" % i); _e("a%d" % i, "m%d" % i); _e("m%d" % i, "z%d" % i); _e("z%d" % i, b)
	for i in 10: _n("bell%d" % i, bells[i].stand); _e(bells[i].zone, "bell%d" % i)
	for i in hides.size(): hides[i].front = hides[i].pos + hides[i].look * 1.3
	for z in ["garden","market","library","barrio","under"]:
		var a := {"garden":[60,9.0],"market":[-150,7.5],"library":[90,5.0],"barrio":[100,7.0],"under":[60,5.0]}[z] as Array
		notes[z] = Z[z] + Vector3(cos(deg_to_rad(a[0])),0,sin(deg_to_rad(a[0]))) * a[1]
	notes["hub"] = Vector3(-2.6,0,4.2)

func path(a: Vector3, b: Vector3, ghost := false) -> PackedVector3Array:
	var p := graph.get_point_path(near(a), near(b), true)
	while p.size() > 1 and a.distance_to(p[1]) < p[0].distance_to(p[1]) + .2 and (ghost or clear(a, p[1])): p.remove_at(0)
	p.append(b)
	return p
func clear(a: Vector3, b: Vector3) -> bool:
	var n := int(a.distance_to(b) / .6) + 1; var y := a.y
	for i in n + 1:
		var q := a.lerp(b, float(i)/n); var r: Array = resolve(Vector3(q.x,y,q.z), y); y = r[0].y
		if Vector2(r[0].x-q.x, r[0].z-q.z).length() > .06: return false
	return true
func near(p: Vector3) -> int:
	if in_house(p): return gid.home
	var best = -1; var bd = 1e9
	for i in graph.get_point_ids():
		if graph.is_point_disabled(i): continue
		var q = graph.get_point_position(i); var d = Vector2(q.x-p.x,q.z-p.z).length() + absf(q.y-p.y)*3
		if d < bd: bd = d; best = i
	return best

func set_open(i: int, on: bool) -> void:
	gates[i].visible = not on; graph.set_point_disabled(gid["m%d" % i], not on)
	for q in areas:
		if q.get("bi", -1) == i: q.on = on

## Devuelve [posición corregida, id de área]
func resolve(p: Vector3, y: float, rad = .32) -> Array:
	for it in 2:
		for b in blocks:
			if y < b.y0 or y > b.y1: continue
			var q = Vector2(p.x, p.z) - b.c
			if b.has("r"):
				var l = q.length()
				if l < b.r + rad: q = q / maxf(l,.001) * (b.r + rad); p.x = b.c.x + q.x; p.z = b.c.y + q.y
			else:
				if q.length_squared() > (b.h.length() + rad) ** 2: continue
				var lq = q.rotated(b.ang); var ox: float = b.h.x + rad - absf(lq.x); var oz: float = b.h.y + rad - absf(lq.y)
				if ox > 0 and oz > 0:
					if ox < oz: lq.x += ox * (1.0 if lq.x > 0 else -1.0)
					else: lq.y += oz * (1.0 if lq.y > 0 else -1.0)
					q = lq.rotated(-b.ang); p.x = b.c.x + q.x; p.z = b.c.y + q.y
		var best = null; var bd = 1e9; var hit = false; var hy = -1e9; var id = ""
		for a in areas:
			var np: Vector3
			if a.t == "d":
				if absf(a.c.y - y) > 1.7: continue
				var q = Vector2(p.x-a.c.x, p.z-a.c.z); var l = q.length()
				if l <= a.r:
					if a.c.y > hy: hy = a.c.y; id = a.id
					hit = true; continue
				q *= a.r / l; np = Vector3(a.c.x+q.x, a.c.y, a.c.z+q.y)
			else:
				var ab = Vector2(a.b.x-a.a.x, a.b.z-a.a.z); var L = ab.length(); var dr = ab / L; var q = Vector2(p.x-a.a.x, p.z-a.a.z)
				var t = q.dot(dr); var s = q.dot(Vector2(-dr.y, dr.x)); var lim = L if a.on else 0.0
				var ct = clampf(t, 0, lim); var cs = clampf(s, -a.w, a.w); var k = ct / L
				var by: float = lerpf(a.a.y, a.b.y, k) - a.sag*4*k*(1-k)
				if absf(by - y) > 1.7: continue
				if t >= 0 and t <= lim and absf(s) <= a.w:
					if by > hy: hy = by; id = a.id
					hit = true; continue
				var w: Vector2 = Vector2(a.a.x,a.a.z) + dr*ct + Vector2(-dr.y,dr.x)*cs; np = Vector3(w.x, by, w.y)
			var d = Vector2(np.x-p.x, np.z-p.z).length()
			if d < bd: bd = d; best = [np, a.id]
		if hit:
			p.y = hy
			if it == 1: return [p, id]
		elif best != null:
			p = best[0]
			if it == 1: return [p, best[1]]
	return [p, ""]

func zone_of(p: Vector3) -> String:
	for z in Z:
		if absf(p.y - Z[z].y) < 2.5 and Vector2(p.x-Z[z].x, p.z-Z[z].z).length() < RAD[z] + .5: return z
	return "bridge"
func in_house(p: Vector3) -> bool: return absf(p.x) < 3.9 and p.z < -.35 and p.z > -7 and absf(p.y) < 2

func _actors() -> void:
	# Bruna: la única que no proyecta sombra
	var k := Kit.new()
	k.lathe(Vector3.ZERO, [Vector2(.42,0),Vector2(.36,.4),Vector2(.24,.85),Vector2(.27,1.1),Vector2(.2,1.32),Vector2(.08,1.38)], 11, Color(.14,.3,.36), 4)
	k.lathe(Vector3(0,.75,0), [Vector2(.4,0),Vector2(.33,.35),Vector2(.2,.6),Vector2(.1,.64)], 9, Color(.1,.22,.28), 4, .1)
	k.ball(Vector3(0,1.52,.02), .155, 9, Color(.78,.6,.48), 4, Vector3(.9,1.1,.95)); k.ball(Vector3(0,1.58,-.04), .175, 9, Color(.8,.8,.76), 4); k.ball(Vector3(0,1.66,-.16), .09, 7, Color(.8,.8,.76), 4)
	k.box(Vector3(0,1.54,.12), Vector3(.27,.07,.1), Color(.7,.64,.5), 4)
	for i in 4: k.beam(Vector3(-.3,.95+i*.05,.2-.05*i), Vector3(.25,1.12+i*.04,.24-.04*i), .055, Color(.78,.68,.46), 4)
	k.beam(Vector3(.42,0,.2), Vector3(.36,1.15,.16), .035, WOOD2, 4); k.ball(Vector3(.36,1.0,.16), .05, 6, Color(.78,.6,.48), 4)
	bruna = k.node(self, "bruna")
	# puerta-umbral roja
	k = Kit.new(); k.box(Vector3(0,1.3,0), Vector3(1.15,2.6,.04), Color.WHITE, 3)
	for x in [-.7,.7]: k.box(Vector3(x,1.35,0), Vector3(.24,2.8,.3), Color(.06,.04,.04))
	k.box(Vector3(0,2.85,0), Vector3(1.9,.3,.36), Color(.06,.04,.04)); k.xf = Transform3D(Basis(Vector3.UP,-1.9), Vector3(.6,0,0)); k.box(Vector3(-.55,1.3,.05), Vector3(1.1,2.55,.08), Color(.14,.05,.04))
	k.xf = Transform3D.IDENTITY; k.box(Vector3(0,.02,1.0), Vector3(1.3,.03,1.9), Color(1,1,1), 3); reddoor = k.node(self, "reddoor"); reddoor.visible = false
	for q in portraits:
		k = Kit.new(); k.xf = Transform3D(Basis(Vector3.UP,-PI/2), Vector3.ZERO); k.box(Vector3.ZERO, Vector3(.42,.48,.04), BRONZE, 4); k.box(Vector3(0,0,.02), Vector3(.34,.4,.03), Color(.2,.24,.24), 4); k.outline = false; k.box(Vector3(0,-.13,.04), Vector3(.24,.13,.02), Color(.1,.1,.13), 4)
		var fr := k.node(self); fr.position = q
		k = Kit.new(); k.xf = Transform3D(Basis(Vector3.UP,-PI/2), Vector3.ZERO); k.outline = false; k.box(Vector3(0,.03,.045), Vector3(.13,.17,.02), Color(.78,.6,.48), 4); k.box(Vector3(-.03,.05,.06), Vector3(.02,.02,.01), Color(.02,.02,.02)); k.box(Vector3(.03,.05,.06), Vector3(.02,.02,.01), Color(.02,.02,.02))
		var fc := k.node(fr); q = fc; cups.append(fc)
	var faces := cups.duplicate(); cups.clear(); portraits = faces
	for x in [1.1,1.75]:
		k = Kit.new(); k.lathe(Vector3.ZERO, [Vector2(.05,0),Vector2(.08,.04),Vector2(.085,.12)], 9, Color(.72,.66,.56), 4); k.lathe(Vector3(0,.09,0), [Vector2(.08,0),Vector2(.001,.005)], 8, Color(.35,.15,.05), 4)
		var cn := k.node(self); cn.position = Vector3(x,.88,-4.2); cups.append(cn)
	# vecinos en las ventanas
	for nb in neighbours:
		k = Kit.new(); k.outline = false; var bl := Color(.012,.012,.015); k.box(Vector3(0,-.32,0), Vector3(.52,.34,.02), bl, 0, Vector3.ZERO, .7); k.box(Vector3(0,.0,0), Vector3(.24,.3,.02), bl)
		var n := k.node(self); n.transform = nb.xf; nb.node = n; k = Kit.new(); k.outline = false; k.box(Vector3(0,.16,.005), Vector3(.08,.34,.02), bl); var arm := k.node(n); arm.position = Vector3(.24,-.2,0); nb.arm = arm
		k = Kit.new(); k.outline = false; for x in [-.055,.055]: k.box(Vector3(x,.04,.02), Vector3(.035,.035,.01), Color(1,.75,.4), 7)
		var ey := k.node(n); nb.eyes = ey

func _process(_d: float) -> void:
	var t := Time.get_ticks_msec() * .001
	for nb in neighbours: if nb.arm.visible and nb.node.visible: nb.arm.rotation.z = -.5 + .45*sin(t*4 + nb.xf.origin.x)
	for b in bells: b.swing = lerpf(b.get("swing",0.0), 0, .012); b.node.rotation.x = sin(t*2.4)*b.swing
static func br(a: String) -> bool: return a.begins_with("b") and a != "barrio"
