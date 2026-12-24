class_name ItemCell
extends Button
## One item (or empty equipment slot) in a grid / paper doll. Focusable for gamepad navigation.

var it = null          # item dictionary or null
var empty_label := ""
var src := ""
var slot := ""
var selected := false
var bad := false
var ghost := ""       # 빈 장비 칸에 흐리게 보일 그림

func _init() -> void:
	flat = true; focus_mode = Control.FOCUS_ALL
	focus_entered.connect(queue_redraw); focus_exited.connect(queue_redraw)

static func icon_idx(item: Dictionary) -> int:
	var b: String = item.b
	if item.has("d2"):
		var B: Dictionary = D.BASES[b]; var c: String = item.d2.code; var tq: int = int(B.get("q", 1))
		if c.begins_with("hp") and c.length() == 3: return [64, 64, 84, 84, 85][clampi(int(c.substr(2)) - 1, 0, 4)]
		if c.begins_with("mp") and c.length() == 3: return [65, 65, 86, 86, 87][clampi(int(c.substr(2)) - 1, 0, 4)]
		match c:
			"rvs", "rvl": return 81
			"vps": return 82
			"yps": return 80
			"wms": return 83
			"tsc", "isc", "tbk", "ibk": return 72
		match B.cat:
			"rune": return 72 + (int(c.substr(1)) - 1) % 8
			"ring": return [198,199,206,207,204,205][item.id % 6]
			"amulet": return [212,213,214,215][item.id % 4]
			"dagger": return 96
			"sword": return 99 if B.has("two") else (97 if tq < 10 else 100)
			"axe", "throw": return 117
			"hammer", "staff", "wand", "orb": return 103
			"spear", "pole": return 99
			"armor": return 129 if tq <= 2 else (145 if tq <= 8 else (153 if tq <= 20 else 161))
			"helm": return 136 if tq <= 5 else (152 if tq <= 20 else 160)
			"shield": return 120 if tq <= 5 else (121 if tq <= 15 else 123)
			"gloves": return 146 if tq <= 7 else 154
			"boots": return 148 if tq <= 7 else 156
			"belt": return 208
			"bow": return 115 if DB.is_type(c, "xbow") else 112 + clampi(tq / 8, 0, 2)
			"staff": return 104
			"wand": return 105
			"orb": return 107
			"claw": return 96
			"gem":
				var g: String = c.substr(2, 1) if c.length() == 3 else ""
				return {"b": 68, "s": 68, "g": 69, "e": 69, "r": 70, "w": 71, "y": 71, "v": 71, "k": 71}.get(g if not c.begins_with("sk") else "k", 70)
			"jewel": return 205
			"charm": return 224
		return 0
	if b == "rune": return 72 + item.rn % 8
	if b == "ring": return [198,199,206,207,204,205][item.id % 6]
	if b == "amulet": return [212,213,214,215][item.id % 4]
	return {"dagger":96,"sword":97,"broad":100,"great":99,"axe":117,"hammer":103,"quilt":129,"leather":145,"chain":153,"plate":161,"hood":136,"helm":152,"horn":160,
		"buckler":120,"round":121,"tower":123,"lgloves":146,"cgloves":154,"lboots":148,"cboots":156,"sash":208,"hbelt":208}.get(b, 0)

static func rcol(item: Dictionary) -> Color:
	if D.is_rune(item): return Color("#ffa64a")
	if item.has("d2") and item.has("sk") and item.r == 0 and not item.has("rw"): return Color("#9a9a9a")
	return [Color("#e6dfd2"), Color("#6f86ff"), Color("#f2e34c"), Color("#c7b377"), Color("#3ce03c")][D.rcls(item)]

## 그림이 없는 보석 색 (자수정 보라 · 황옥 노랑 · 해골 회색)은 흰 보석에 색을 입힘
static func icon_tint(item: Dictionary) -> Color:
	if not item.has("d2"): return Color.WHITE
	var c: String = item.d2.code
	if c.begins_with("sk") and c.length() == 3: return Color(.75, .72, .66)
	if c.length() == 3 and c.begins_with("g") and DB.is_type(c, "gem"):
		match c.substr(2, 1):
			"v": return Color(.78, .42, 1.15)
			"y": return Color(1.25, 1.0, .3)
	return Color.WHITE

## 비율 그대로 칸에 맞춰 넣기. 작은 그림을 지나치게 키우지는 않음(도트 크기가 제각각이 되지 않게)
static func _fit(ci: CanvasItem, t: Texture2D, r: Rect2, col: Color) -> void:
	var k := minf(minf(r.size.x / t.get_width(), r.size.y / t.get_height()), Art.ps(4))
	var sz := t.get_size() * k
	ci.draw_texture_rect(t, Rect2(r.get_center() - sz / 2, sz), false, col)

static func draw_icon(ci: CanvasItem, item: Dictionary, r: Rect2) -> void:
	var af: String = Art.item_fam(item)
	if af != "" and Art.has("item_" + af):
		var t: Texture2D = Art.tex("item_" + af)
		_fit(ci, t, r, Color.WHITE); return
	var tex := AS.tex("img/icons.png")
	var cw := tex.get_width() / 8.0; var ch := tex.get_height() / 32.0
	var i := icon_idx(item)
	var src_r := Rect2((i % 8) * cw, (i / 8) * ch, cw, ch)
	var s := minf(r.size.x, r.size.y)
	var d := Rect2(r.get_center() - Vector2(s, s) / 2, Vector2(s, s))
	ci.draw_texture_rect_region(tex, d, src_r, icon_tint(item))

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if it == null:
		Art.draw(self, "win_cell", r, Color(.75, .68, .62))
		if ghost != "" and Art.has("item_" + ghost): _fit(self, Art.tex("item_" + ghost), r.grow(-5), Color(.5, .45, .42, .28))
		elif empty_label != "":
			var f: Font = UTile.font
			draw_string(f, Vector2(0, size.y/2 + 5), empty_label, HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Color(.6, .55, .45, .7))
	else:
		var rc := rcol(it)
		var un: bool = it.has("d2") and not it.d2.id and it.d2.q in ["magic", "rare", "set", "unique"]
		var bg := Color("#17120f")
		if D.is_rune(it) or it.r > 0: bg = Color(rc.r*.2, rc.g*.2, rc.b*.2).lerp(Color("#17120f"), .25)
		draw_rect(r.grow(-1), bg)
		draw_rect(r.grow(-2), Color(rc, .75 if it.r > 0 or D.is_rune(it) else .22), false, 1.5)
		draw_icon(self, it, r.grow(-4))
		if bad: draw_rect(r.grow(-1), Color(.5, .02, .02, .28)); draw_colored_polygon(PackedVector2Array([Vector2(size.x - 14, size.y - 2), Vector2(size.x - 2, size.y - 14), Vector2(size.x - 2, size.y - 2)]), Color("#d03a28"))
		if un: draw_string_outline(UTile.font, Vector2(5, 17), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, Color(0, 0, 0)); draw_string(UTile.font, Vector2(5, 17), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#ff8a70"))
		if it.has("sk"):
			for k in it.sk:
				var p := Vector2(size.x - 7, 7 + k * 9)
				draw_circle(p, 3.5, Color(0, 0, 0, .8)); draw_arc(p, 3.5, 0, TAU, 12, Color(.7, .7, .7), 1.0)
				if k < it.so.size(): draw_circle(p, 2.5, Color("#ffa64a"))
		if src == "inv" and G.better_than_eq(it):                                                   # 지금 낀 것보다 좋음
			var ap := Vector2(size.x - 8, 9)
			draw_colored_polygon(PackedVector2Array([ap + Vector2(0, -6), ap + Vector2(5, 1), ap + Vector2(-5, 1)]), Color("#4ce04c"))
			draw_rect(Rect2(ap + Vector2(-2, 1), Vector2(4, 5)), Color("#4ce04c"))
		if it.get("lock", false):                                                                   # 잠금
			var lp := Vector2(size.x - 8, size.y - 8)
			draw_arc(lp + Vector2(0, -3), 3, PI, TAU, 8, Color("#e8c890"), 1.5); draw_rect(Rect2(lp - Vector2(4, 3), Vector2(8, 6)), Color("#e8c890"))
	if selected: draw_rect(r.grow(-1), Color(1, .88, .5), false, 3.0)
	if has_focus(): draw_rect(r.grow(-1), Color(1, .85, .45), false, 2.0)
