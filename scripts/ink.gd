class_name Ink extends BaseButton
## Botón de tinta: trazo blanco irregular sobre negro.
var text := "": set = _st
var fs := 30; var red := false; var plain := false
func _st(v: String) -> void: text = v; queue_redraw()
static func mk(t: String, w := 520.0, cb = null, s := 30) -> Ink:
	var b := Ink.new(); b.fs = int(s * G.cfg.text); b.text = t; b.custom_minimum_size = Vector2(w, maxf(74, b.fs * 2.2)); if cb: b.pressed.connect(cb)
	return b
func _draw() -> void:
	var f: Font = G.hud.font; var r := RandomNumberGenerator.new(); r.seed = hash(int(size.x) + get_index()*77); var top := []; var bot := []; var n := 14
	for i in n + 1: top.append(Vector2(size.x*i/n, r.randf_range(1,7))); bot.append(Vector2(size.x*(n-i)/n, size.y - r.randf_range(1,7)))
	top[0].x += 8; bot[0].x -= 12; var on := is_pressed() or button_pressed or get_draw_mode() == DRAW_PRESSED
	if not plain: draw_colored_polygon(PackedVector2Array(top + bot), Color(.93,.9,.84) if on else Color(.02,.02,.025,.94)); draw_polyline(PackedVector2Array(top), Color(.75,.08,.06) if red else Color(.93,.9,.84), 3.5, true); draw_polyline(PackedVector2Array(bot), Color(.75,.08,.06) if red else Color(.93,.9,.84), 5.5, true)
	var s := fs; while s > 14 and f.get_string_size(text, 0, -1, s).x > size.x - 36: s -= 1
	draw_string(f, Vector2(18, size.y/2 + s*.34), text, HORIZONTAL_ALIGNMENT_CENTER, size.x - 36, s, Color(.03,.03,.03) if on else Color(.95,.92,.86))
