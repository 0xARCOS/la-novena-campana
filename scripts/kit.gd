class_name Kit extends RefCounted
## Constructor de mallas: todo Vesperia sale de aquí (color por vértice, 1 malla por zona).
## Cada pieza guarda también su "casco" para el contorno de tinta (inverted hull).
var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var u := PackedVector2Array()
var hv := PackedVector3Array(); var hn := PackedVector3Array()
var xf := Transform3D.IDENTITY
var outline := true
var ground := NAN   ## altura del suelo: lo que nace de él se oscurece al llegar abajo
var shade := true
static var ink: ShaderMaterial
static var line: ShaderMaterial

static func mats() -> void:
	if ink: return
	ink = ShaderMaterial.new(); ink.shader = load("res://shaders/ink.gdshader")
	line = ShaderMaterial.new(); line.shader = load("res://shaders/outline.gdshader")

func tri(a: Vector3, b: Vector3, d: Vector3, out: Vector3, col: Color, kind := 0.0) -> void:
	var nn := (d - a).cross(b - a)
	if nn.length_squared() < 1e-10: return
	nn = nn.normalized()
	if nn.dot(out) < 0.0:
		var t := b; b = d; d = t; nn = -nn
	a = xf * a; b = xf * b; d = xf * d; nn = (xf.basis * nn).normalized()
	v.append(a); v.append(b); v.append(d)
	var ao := shade and not is_nan(ground) and (kind == 0.0 or kind == 4.0)
	for p in [a, b, d]:
		n.append(nn); u.append(Vector2(kind, 0)); var f := 1.0
		if ao and p.y > ground - .3: f = lerpf(.5, 1.0, smoothstep(0.0, AO, p.y - ground))
		c.append(Color(col.r*f, col.g*f, col.b*f))

const AO := 1.1     ## hasta dónde sube la sombra de contacto
func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, out: Vector3, col: Color, kind := 0.0) -> void:
	tri(a, b, d, out, col, kind); tri(a, d, e, out, col, kind)

func _hull(p: Array, d: Array, idx: Array) -> void:
	for i in idx:
		hv.append(xf * (p[i] as Vector3)); hn.append((xf.basis * (d[i] as Vector3)).normalized())

const BF = [[0,1,3,2,Vector3(-1,0,0)],[4,5,7,6,Vector3(1,0,0)],[0,1,5,4,Vector3(0,-1,0)],[2,3,7,6,Vector3(0,1,0)],[0,2,6,4,Vector3(0,0,-1)],[1,3,7,5,Vector3(0,0,1)]]
func box(ctr: Vector3, size: Vector3, col: Color, kind := 0.0, rot := Vector3.ZERO, taper := 1.0) -> void:
	var b := Basis.from_euler(rot); var h := size * 0.5
	var p := []; var d := []
	for x in [-1, 1]:
		for y in [-1, 1]:
			for z in [-1, 1]:
				var k := taper if y > 0 else 1.0
				p.append(ctr + b * Vector3(x * h.x * k, y * h.y, z * h.z * k)); d.append(b * Vector3(x, y, z).normalized())
	# Cajas altas pegadas al suelo: un corte a la altura AO para que la sombra no se estire hasta arriba.
	var lo: float = INF; var hi: float = -INF
	if not is_nan(ground): for q in p: var y: float = (xf * (q as Vector3)).y; lo = minf(lo, y); hi = maxf(hi, y)
	shade = hi - ground > .12; var cut := lo < ground + .2 and hi > ground + AO * 1.6 and absf(rot.x) + absf(rot.z) < .2 and xf.basis.y.y > .97
	for f in BF:
		var o: Vector3 = b * (f[4] as Vector3)
		if cut and absf((f[4] as Vector3).y) < .5:
			var e: Array = f.slice(0, 4); var dn: Array = e.filter(func(i): return not (i & 2)); var k := clampf((ground + AO - lo) / (hi - lo), 0, 1)
			var p0: Vector3 = p[dn[0]]; var p1: Vector3 = p[dn[1]]; var t0: Vector3 = p[dn[0] | 2]; var t1: Vector3 = p[dn[1] | 2]; var m0 := p0.lerp(t0, k); var m1 := p1.lerp(t1, k)
			quad(p0, p1, m1, m0, o, col, kind); quad(m0, m1, t1, t0, o, col, kind)
		else: quad(p[f[0]], p[f[1]], p[f[2]], p[f[3]], o, col, kind)
	shade = true
	if outline and kind < 0.5 or outline and kind == 4.0:
		var idx := []
		for f in BF:
			var o: Vector3 = b * (f[4] as Vector3)
			var a: Vector3 = p[f[0]]; var q: Vector3 = p[f[1]]; var r: Vector3 = p[f[2]]
			if (r - a).cross(q - a).dot(o) >= 0: idx.append_array([f[0], f[1], f[2], f[0], f[2], f[3]])
			else: idx.append_array([f[0], f[2], f[1], f[0], f[3], f[2]])
		_hull(p, d, idx)

## Falda opaca en el suelo alrededor de una planta (puntos interiores y exteriores): de oscuro al color del propio suelo.
func skirt(inn: Array, out: Array, col: Color, kind := 0.0) -> void:
	var dk := Color(col.r*.4, col.g*.4, col.b*.4)
	for i in inn.size():
		var j := (i + 1) % inn.size(); var a: Vector3 = inn[i]; var b: Vector3 = inn[j]; var d: Vector3 = out[j]; var e: Vector3 = out[i]
		var ts := [[a, b, d, dk, dk, col], [a, d, e, dk, col, col]]
		if i > 0 and j > 0: ts.append([inn[0], a, b, dk, dk, dk])   # relleno: el objeto puede ser más estrecho que su obstáculo
		for t in ts:
			var up: bool = ((t[2] - t[0]) as Vector3).cross(t[1] - t[0]).y >= 0
			for q in ([0, 1, 2] if up else [0, 2, 1]): v.append(t[q]); n.append(Vector3.UP); c.append(t[q + 3]); u.append(Vector2(kind, 0))

func beam(a: Vector3, b: Vector3, w: float, col: Color, kind := 0.0, h := -1.0) -> void:
	var d := b - a; var l := d.length()
	if l < 0.001: return
	var z := d / l; var x := Vector3.UP.cross(z)
	x = Vector3.RIGHT if x.length() < 0.01 else x.normalized()
	var s := xf; xf = s * Transform3D(Basis(x, z.cross(x), z), (a + b) * 0.5)
	box(Vector3.ZERO, Vector3(w, w if h < 0 else h, l), col, kind); xf = s

## Perfil (radio, altura) girado alrededor de Y.
func lathe(ctr: Vector3, prof: Array, seg: int, col: Color, kind := 0.0, jag := 0.0, sq := Vector2.ONE, seed := 1, col2 = null) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = seed
	var rings := []
	for i in prof.size():
		var r := []; var pr: Vector2 = prof[i]
		for s in seg:
			var a := TAU * s / seg; var k := 1.0 + (rng.randf() - 0.5) * jag
			var dy := (rng.randf() - 0.5) * jag * absf(pr.x) * 0.35
			r.append(ctr + Vector3(cos(a) * pr.x * k * sq.x, pr.y + dy, sin(a) * pr.x * k * sq.y))
		rings.append(r)
	var pp := []; var dd := []; var idx := []
	for i in prof.size():
		var p0: Vector2 = prof[maxi(i - 1, 0)]; var p1: Vector2 = prof[mini(i + 1, prof.size() - 1)]
		var t := p1 - p0
		for s in seg:
			var a := TAU * s / seg; var nr := Vector2(t.y, -t.x).normalized()
			if t.y < 0: nr = -nr
			if i == 0 and prof[0].x < 0.01: nr = Vector2(0, -signf(t.y) if t.y != 0 else 1.0)
			pp.append(rings[i][s]); dd.append(Vector3(cos(a) * nr.x, nr.y, sin(a) * nr.x))
	for i in prof.size() - 1:
		var cc: Color = col if col2 == null else col.lerp(col2, float(i) / (prof.size() - 1))
		for s in seg:
			var s2 := (s + 1) % seg; var a := TAU * (s + 0.5) / seg
			var p0: Vector2 = prof[i]; var p1: Vector2 = prof[i + 1]; var t := p1 - p0
			var o := Vector3(cos(a) * absf(t.y) + 0.0001 * cos(a), -t.x * signf(t.y if t.y != 0 else 1.0), sin(a) * absf(t.y) + 0.0001 * sin(a))
			if absf(t.y) < 0.001: o = Vector3.UP * (signf(p0.x - p1.x) if i > 0 else -1.0)
			quad(rings[i][s], rings[i][s2], rings[i + 1][s2], rings[i + 1][s], o, cc, kind)
			if outline and (kind < 0.5 or kind == 4.0):
				var q := [i * seg + s, i * seg + s2, (i + 1) * seg + s2, (i + 1) * seg + s]
				if ((pp[q[2]] - pp[q[0]]) as Vector3).cross(pp[q[1]] - pp[q[0]]).dot(o) >= 0: idx.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])
				else: idx.append_array([q[0], q[2], q[1], q[0], q[3], q[2]])
	if not idx.is_empty(): _hull(pp, dd, idx)

func cone(ctr: Vector3, r: float, h: float, seg: int, col: Color, kind := 0.0, jag := 0.0, seed := 1) -> void:
	lathe(ctr, [Vector2(0.001, 0), Vector2(r, 0), Vector2(0.001, h)], seg, col, kind, jag, Vector2.ONE, seed)

func ball(ctr: Vector3, r: float, seg: int, col: Color, kind := 0.0, sq := Vector3.ONE) -> void:
	var p := []
	for i in 6: p.append(Vector2(maxf(0.001, sin(PI * i / 5.0)) * r, -cos(PI * i / 5.0) * r * sq.y))
	lathe(ctr, p, seg, col, kind, 0.0, Vector2(sq.x, sq.z))

func gable(ctr: Vector3, w: float, h: float, d: float, col: Color, wall: Color) -> void:
	var a := ctr + Vector3(-w / 2, 0, -d / 2); var b := ctr + Vector3(w / 2, 0, -d / 2); var t := ctr + Vector3(0, h, -d / 2)
	var z := Vector3(0, 0, d)
	quad(a, a + z, t + z, t, Vector3(-1, 0.5, 0), col); quad(b, b + z, t + z, t, Vector3(1, 0.5, 0), col)
	tri(a, b, t, Vector3(0, 0, -1), wall); tri(a + z, b + z, t + z, Vector3(0, 0, 1), wall)
	quad(a, b, b + z, a + z, Vector3.DOWN, col)
	if outline:
		var p := [a, b, t, a + z, b + z, t + z]; var dd := []
		for q in p: dd.append((q - ctr - Vector3(0, h * 0.35, 0)).normalized())
		var idx := []
		for f in [[0,3,5,Vector3(-1,.5,0)],[0,5,2,Vector3(-1,.5,0)],[1,4,5,Vector3(1,.5,0)],[1,5,2,Vector3(1,.5,0)],[0,1,2,Vector3(0,0,-1)],[3,4,5,Vector3(0,0,1)],[0,1,4,Vector3.DOWN],[0,4,3,Vector3.DOWN]]:
			if ((p[f[2]] - p[f[0]]) as Vector3).cross(p[f[1]] - p[f[0]]).dot(f[3]) >= 0: idx.append_array([f[0], f[1], f[2]])
			else: idx.append_array([f[0], f[2], f[1]])
		_hull(p, dd, idx)

func mesh(with_line := true) -> ArrayMesh:
	mats()
	var m := ArrayMesh.new(); var a := []
	a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_TEX_UV] = u
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.surface_set_material(0, ink)
	if with_line and hv.size() > 0:
		var b := []; b.resize(Mesh.ARRAY_MAX); b[Mesh.ARRAY_VERTEX] = hv; b[Mesh.ARRAY_NORMAL] = hn
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b); m.surface_set_material(1, line)
	return m

func node(parent: Node3D, nm := "") -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = mesh(); i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if nm != "": i.name = nm
	parent.add_child(i); return i
