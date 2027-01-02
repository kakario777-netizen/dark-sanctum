extends Control
## 대화창: 의뢰를 주고받을 때 얼굴과 말이 화면 아래에 뜸. 누르면 글이 다 나오고, 한 번 더 누르면 다음
signal done
var pages: Array = []      # [{n: 사람, who, t, sub}]
var i := 0
var t := 0.0
var cps := 38.0
var _used := {}
var font: Font = preload("res://fonts/Hahmlet-SemiBold.ttf")
var font_b: Font = preload("res://fonts/Hahmlet-ExtraBold.ttf")
const FS := 19
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_STOP; visible = false; z_index = 60
func start(p: Array) -> void:
	pages = p; i = 0; t = 0.0; visible = true; G.paused = true; Sfx.play("ui"); _speak()
func _process(dt: float) -> void:
	if visible: t += dt; queue_redraw()
func next() -> void:
	if t * cps < str(pages[i].t).length(): t = 99.0; return
	i += 1; t = 0.0
	if i >= pages.size(): visible = false; pages = []; G.paused = false; Voice.stop(); done.emit()
	else: Sfx.play("ui"); _speak()
func _speak() -> void:                          # 목소리가 있으면 글도 말하는 빠르기에 맞춰 나옴
	var s := Voice.say(str(pages[i].t)); cps = clampf(str(pages[i].t).length() / s * 1.2, 6.0, 38.0) if s > 0 else 38.0
func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed: accept_event(); next()
func _unhandled_input(ev: InputEvent) -> void:
	if visible and (ev.is_action_pressed("ui_accept") or ev.is_action_pressed("ui_cancel")): get_viewport().set_input_as_handled(); next()

func _lines(s: String, w: float) -> Array:      # 낱말 사이에서만 줄 바꿈
	var out := []; var ln := ""
	for word in s.split(" "):
		var c := word if ln == "" else ln + " " + word
		if ln != "" and font.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, FS).x > w: out.append(ln); ln = word
		else: ln = c
	out.append(ln); return out
func _face(r: Rect2, n: Dictionary) -> void:
	if n.get("k", "") == "memo":                              # 기록: 얼굴 대신 종이
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; var pp: Texture2D = Art.tex("ico_quest"); var ps := pp.get_size() * floorf(minf((r.size.x - 12) / pp.get_width(), (r.size.y - 12) / pp.get_height())); draw_texture_rect(pp, Rect2(r.get_center() - ps / 2, ps), false); return
	var act := int(n.get("act", 1)); if n.get("home", 0) == 3: act = 3
	var k := str(n.get("k", "")); texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var pn := ("px_npc_" if act == 1 or k == "caravan" or (k == "elder" and act != 5) else "px_npc%d_" % act) + k
	if not Art.has(pn): return
	var tx: Texture2D = Art.tex(pn); var c := int(tx.get_height() / 8.0)
	if not _used.has(pn):
		var im := tx.get_image(); if im.is_compressed(): im.decompress()
		_used[pn] = im.get_region(Rect2i(0, 0, c, c)).get_used_rect()
	var u: Rect2i = _used[pn]; var z := 3.0
	var sw := minf(u.size.x, floorf(r.size.x / z)); var sh := minf(u.size.y, floorf((r.size.y - 6) / z))
	draw_texture_rect_region(tx, Rect2((r.position.x + (r.size.x - sw * z) / 2.0), r.end.y - sh * z, sw * z, sh * z), Rect2(u.position.x + (u.size.x - sw) / 2.0, u.position.y, sw, sh))
func _draw() -> void:
	if not visible or i >= pages.size(): return
	var pg: Dictionary = pages[i]; draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, .35))
	var w := minf(size.x - 60, 760); var h := 152.0; var r := Rect2((size.x - w) / 2.0, size.y - h - 14, w, h)
	draw_rect(r.grow(-6), Color(.045, .035, .03, .96)); Art.draw(self, "panel_box", r)
	var f := Rect2(r.position + Vector2(20, 18), Vector2(116, h - 36)); draw_rect(f, Color(.1, .075, .06)); _face(f, pg.n); draw_rect(f, Color("#6a5030"), false, 2.0)
	var x := f.end.x + 18; var tw := r.end.x - 24 - x
	draw_string(font_b, Vector2(x, r.position.y + 40), pg.who, HORIZONTAL_ALIGNMENT_LEFT, tw, 20, Color("#f0c27a"))
	if pg.get("sub", "") != "": draw_string(font_b, Vector2(x, r.position.y + 39), pg.sub, HORIZONTAL_ALIGNMENT_RIGHT, tw, 15, Color("#ffd34a"))
	var left := int(t * cps); var y := r.position.y + 70
	for ln in _lines(pg.t, tw):
		if left <= 0: break
		draw_string(font, Vector2(x, y), str(ln).substr(0, left), HORIZONTAL_ALIGNMENT_LEFT, -1, FS, Color("#f4ead2") if not pg.get("goal", false) else Color("#ffd9a0")); left -= str(ln).length() + 1; y += 27
	if t * cps >= str(pg.t).length() and fmod(t, 1.0) < .6:
		var c := r.end - Vector2(28, 22); draw_colored_polygon(PackedVector2Array([c + Vector2(-7, -4), c + Vector2(7, -4), c + Vector2(0, 5)]), Color("#f0c27a"))
