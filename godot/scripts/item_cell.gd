class_name ItemCell
extends Button
## One item (or empty equipment slot) in a grid / paper doll. Focusable for gamepad navigation.

var it = null          # item dictionary or null
var empty_label := ""
var src := ""
var slot := ""
var selected := false
var bad := false

func _init() -> void:
	flat = true; focus_mode = Control.FOCUS_ALL
	focus_entered.connect(queue_redraw); focus_exited.connect(queue_redraw)

static func icon_idx(item: Dictionary) -> int:
	var b: String = item.b
	if b == "rune": return 72 + item.rn % 8
	if b == "ring": return [198,199,206,207,204,205][item.id % 6]
	if b == "amulet": return [212,213,214,215][item.id % 4]
	return {"dagger":96,"sword":97,"broad":100,"great":99,"axe":117,"hammer":103,"quilt":129,"leather":145,"chain":153,"plate":161,"hood":136,"helm":152,"horn":160,
		"buckler":120,"round":121,"tower":123,"lgloves":146,"cgloves":154,"lboots":148,"cboots":156,"sash":208,"hbelt":208}.get(b, 0)

static func rcol(item: Dictionary) -> Color:
	if item.b == "rune": return Color("#ffa64a")
	return [Color("#e6dfd2"), Color("#8d96ff"), Color("#f0d95c"), Color("#cfa765")][D.rcls(item)]

static func draw_icon(ci: CanvasItem, item: Dictionary, r: Rect2) -> void:
	var tex := AS.tex("img/icons.png")
	var cw := tex.get_width() / 8.0; var ch := tex.get_height() / 32.0
	var i := icon_idx(item)
	var src_r := Rect2((i % 8) * cw, (i / 8) * ch, cw, ch)
	var s := minf(r.size.x, r.size.y)
	var d := Rect2(r.get_center() - Vector2(s, s) / 2, Vector2(s, s))
	ci.draw_texture_rect_region(tex, d, src_r)

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if it == null:
		draw_texture_rect(AS.ui("slot.png"), r, false, Color(1, 1, 1, .55))
		if empty_label != "":
			var f: Font = load("res://fonts/NanumMyeongjo-Bold.ttf")
			var w := f.get_string_size(empty_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			draw_string(f, Vector2((size.x - w)/2, size.y/2 + 4), empty_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(.6, .55, .45, .7))
	else:
		var rc := rcol(it)
		var bg := Color(0, 0, 0, .55)
		if it.b == "rune" or it.r > 0: bg = Color(rc.r*.25, rc.g*.25, rc.b*.25, .7)
		if bad: bg = Color(.45, .05, .05, .55)
		draw_rect(r.grow(-1), bg)
		draw_icon(self, it, r.grow(-3))
		if it.has("sk"):
			for k in it.sk:
				var p := Vector2(size.x - 7, 7 + k * 9)
				draw_circle(p, 3.5, Color(0, 0, 0, .8)); draw_arc(p, 3.5, 0, TAU, 12, Color(.7, .7, .7), 1.0)
				if k < it.so.size(): draw_circle(p, 2.5, Color("#ffa64a"))
		draw_rect(r.grow(-1), Color(rc.r, rc.g, rc.b, .45 if it.r > 0 or it.b == "rune" else .18), false, 1.0)
	if selected: draw_rect(r.grow(-2), Color(1, .7, .3), false, 3.0)
	if has_focus(): draw_rect(r.grow(-1), Color(1, .85, .45), false, 2.0)
