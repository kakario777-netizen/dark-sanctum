extends Node2D
## Chests, barrels, crates, bones, shrines, wells — redraws when used.

var o: Dictionary
var light: PointLight2D
var _used := false

## 열 수 있는 것 표시: 상자는 또렷한 하얀 테두리 빛이 숨쉬듯, 부술 수 있는 통·나무 상자·뼈는 은은하게. 열면 사라짐
const GLOW := {"memo": 1.0, "hooks5": 1.0, "ropes5": 1.0, "doll": 1.0, "mitten": 1.0, "namecup": 1.0, "yeoni": 1.0, "seedjar": 1.0, "teardrop": 1.0, "coldanvil": .7, "beacon": .6, "ovennote": 1.0, "bellbit": 1.0, "flutebox": 1.0, "sotdae": .8, "bellframe": .6, "shaftbox": .8, "chest": 1.0, "lchest": 1.0, "gchest": 1.0, "hchest": 1.0, "crate": .6, "barrel": .6, "urn": .6, "bones": .6}
var _gl: Node2D
func _ready() -> void:
	if not GLOW.has(str(o.k)) or o.used or not Art.slots.get("obj_" + str(o.k), {}).has("native"): return
	_gl = Node2D.new(); _gl.show_behind_parent = true; _gl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var m := CanvasItemMaterial.new(); m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED; _gl.material = m      # 어두운 곳에서도 보이게
	var t: Texture2D = Art.glow("obj_" + str(o.k)); var s := t.get_size() * 1.25
	_gl.draw.connect(func(): _gl.draw_texture_rect(t, Rect2(-s.x / 2, 8 + 5 - s.y, s.x, s.y), false))
	add_child(_gl)

func _process(_dt: float) -> void:
	if _gl:
		if o.used: _gl.queue_free(); _gl = null
		else: _gl.modulate = Color(1, .98, .9, float(GLOW[str(o.k)]) * (.72 + .24 * sin(G.time * 2.6 + float(o.x))))
	if o.used != _used:
		_used = o.used
		if light and _used: light.queue_free(); light = null
		queue_redraw()
	if (o.k == "shrine" or o.k == "rportal" or o.k == "bportal" or o.k == "cairn") and not o.used: queue_redraw()
	elif o.k == "cairn": queue_redraw()

const GEN := {"chest":["chest", 52], "lchest":["chest", 52], "gchest":["gchest", 56], "crate":["crate", 50], "tree":["tree", 150], "bportal":["bportal", 92], "rportal":["rportal", 92]}
## 생성 그림: 바닥 가운데 기준, 높이 hgt(월드 px)
func _gen(n: String, hgt: float, dim := false) -> void:
	var t := AS.tex("img/gen/" + n + ".webp")
	var sz := t.get_size() * (hgt / t.get_size().y)
	draw_set_transform(Vector2(0, 6), 0, Vector2(1, .45)); draw_circle(Vector2.ZERO, sz.x * .42, Color(0, 0, 0, .35)); draw_set_transform(Vector2.ZERO)
	draw_texture_rect(t, Rect2(-sz.x / 2, -sz.y + 8, sz.x, sz.y), false, Color(.55, .55, .55) if dim else Color.WHITE)

## 2D 그림 자리: obj_<종류> (바닥 기준, 높이 OBJ_H). 열린·쓴 상태는 obj_<종류>_used 가 있으면 그것, 없으면 어둡게
const OBJ_H := {"chest": 54, "lchest": 54, "gchest": 58, "hchest": 58, "crate": 52, "barrel": 50, "urn": 56, "tree": 160, "bportal": 96, "rportal": 96,
	"shrine": 90, "well": 70, "wp": 40, "cairn": 70, "bones": 26, "cage": 110, "corpse": 24, "sarco": 50, "burrow": 70}
func _draw_obj_art() -> bool:
	var k: String = str(o.k)
	var id := "obj_" + k
	if o.used and Art.has(id + "_used"): id += "_used"
	elif not Art.has(id): return false
	if k == "bportal" and o.used: return true
	var h: float = OBJ_H.get(k, 70)
	if Art.slots.get(id, {}).has("native"):           # 도트 그림: 도트 크기 그대로, 발밑 그림자
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; var fr := int(G.time * 9) % Art.frames(id); var t := Art.frame(id, fr); h = t.get_height() * 1.25
		if k not in ["wp", "bones", "corpse", "burrow"]: draw_set_transform(Vector2(5, 0), 0, Vector2(1, .38)); draw_circle(Vector2.ZERO, t.get_width() * .56, Color(0, 0, 0, .36)); draw_set_transform(Vector2.ZERO)
		var dm: bool = o.used and not id.ends_with("_used") and k not in ["rportal", "tree", "wp", "burrow"]
		Art.draw_feet(self, id, Vector2(0, 8 if k != "wp" else h * .5), h, Color(.55, .55, .55) if dm else Color.WHITE, fr)
		if k == "corpse": draw_string(preload("res://fonts/Hahmlet-SemiBold.ttf"), Vector2(-60, -34), "내 시체", HORIZONTAL_ALIGNMENT_CENTER, 120, 14, Color("#ff9a8a"))
		return true
	draw_set_transform(Vector2(0, 4), 0, Vector2(1, .45)); draw_circle(Vector2.ZERO, h * .35, Color(0, 0, 0, .35)); draw_set_transform(Vector2.ZERO)
	var dim: bool = o.used and not id.ends_with("_used") and k not in ["rportal", "tree", "wp"]
	Art.draw_feet(self, id, Vector2(0, 6), h, Color(.55, .55, .55) if dim else Color.WHITE)
	return true

func _draw() -> void:
	if _draw_obj_art(): return
	if GEN.has(o.k):
		var g: Array = GEN[o.k]
		if (o.k == "bportal") and o.used: return
		_gen(g[0], g[1], o.used and o.k != "rportal" and o.k != "tree")
		if o.k == "tree": draw_set_transform(Vector2.ZERO, 0, Vector2(1, .5)); draw_circle(Vector2(0, 18), 26, Color(.6, .9, .5, .12 + .06 * sin(G.time * 2))); draw_set_transform(Vector2.ZERO)
		return
	var Dg: Dictionary = AS.A.tiles.dungeon; var Gs: Dictionary = AS.A.tiles.grass
	var off := Vector2(0, 14) if (o.k == "shrine" or o.k == "well") else Vector2.ZERO
	match o.k:
		"chest": AS.draw_tile(self, Dg, 160 if o.used else 144, off)
		"gchest": AS.draw_tile(self, Dg, 289 if o.used else 288, off, .8)
		"barrel":
			if not o.used: AS.draw_tile(self, Dg, 146, off)
		"crate": AS.draw_tile(self, Gs, 97 if o.used else 96, off, .8)
		"bones": AS.draw_tile(self, Dg, 179 if o.used else 182, off)
		"shrine":
			AS.draw_tile(self, Dg, 56 if o.used else 60, off, .7)
			if not o.used:
				var a := .25 + .15*sin(G.time*3)
				draw_set_transform(off, 0, Vector2(1, .5))
				draw_circle(Vector2.ZERO, 46, Color(.69, .5, 1, a*.6))
				draw_set_transform(Vector2.ZERO)
		"well": AS.draw_tile(self, Dg, 264 if o.used else 265, off, .45)
		"lchest":
			AS.draw_tile(self, Dg, 160 if o.used else 144, off)
			if not o.used: draw_circle(Vector2(0, -10), 4, Color("#d8b070")); draw_rect(Rect2(-3, -10, 6, 6), Color("#8a6a3c"))
		"cairn":
			# 돌무덤: 납작한 돌 네 개를 쌓은 모양
			for i in 4:
				var w := 22.0 - i * 4.0; var yy := -i * 9.0
				draw_set_transform(Vector2(sin(i * 1.7) * 2, yy), 0, Vector2(1, .5))
				draw_circle(Vector2.ZERO, w * .5, Color(.32, .3, .28)); draw_arc(Vector2.ZERO, w * .5, PI, TAU, 16, Color(.55, .52, .48), 2.0)
				draw_set_transform(Vector2.ZERO)
			if o.used:
				var a2 := .4 + .2 * sin(G.time * 4)
				draw_set_transform(Vector2.ZERO, 0, Vector2(1, .5)); draw_circle(Vector2.ZERO, 20, Color(1, .4, .3, a2)); draw_set_transform(Vector2.ZERO)
		"tree":
			AS.draw_tile(self, Gs, 252, Vector2(0, 10), 1.6)
			draw_set_transform(Vector2.ZERO, 0, Vector2(1, .5)); draw_circle(Vector2(0, 18), 26, Color(.6, .9, .5, .12 + .06 * sin(G.time * 2))); draw_set_transform(Vector2.ZERO)
		"cage":
			if o.used: return
			for i in 7: draw_line(Vector2(-18 + i * 6, -40), Vector2(-18 + i * 6, 6), Color("#5a4a3a"), 2.5)
			draw_line(Vector2(-20, -40), Vector2(20, -40), Color("#6a5a4a"), 3.0); draw_line(Vector2(-20, 6), Vector2(20, 6), Color("#6a5a4a"), 3.0)
			draw_string(ThemeDB.fallback_font, Vector2(-60, -48), "갇힌 화로지기", HORIZONTAL_ALIGNMENT_CENTER, 120, 13, Color("#ffd28a"))
		"bportal":
			if o.used: return
			var kb := .5 + .5 * sin(G.time * 3)
			draw_set_transform(Vector2(0, -30), 0, Vector2(.55, 1.0))
			draw_circle(Vector2.ZERO, 24, Color(.2, .45, 1, .25 + kb * .15))
			for i in 4: draw_arc(Vector2.ZERO, 24 - i * 5, G.time * (1.5 + i), G.time * (1.5 + i) + 4.5, 24, Color(.5, .75, 1, .7), 3.0)
			draw_set_transform(Vector2.ZERO)
		"rportal":
			var k := .5 + .5 * sin(G.time * 3)
			for i in 4:
				draw_set_transform(Vector2(0, -26), 0, Vector2(.55, 1.0)); draw_arc(Vector2.ZERO, 22 - i * 4, 0, TAU, 30, Color(1, .25 + i * .1, .2, .5 + k * .3), 3.0)
			draw_circle(Vector2.ZERO, 0, Color.WHITE); draw_set_transform(Vector2.ZERO)
		"corpse":
			if o.used: return
			draw_set_transform(Vector2.ZERO, 0, Vector2(1, .5)); draw_circle(Vector2.ZERO, 22, Color(.35, 0, 0, .55)); draw_set_transform(Vector2.ZERO)
			AS.draw_tile(self, Dg, 182, Vector2.ZERO)
			draw_string(ThemeDB.fallback_font, Vector2(-60, -34), "내 시체", HORIZONTAL_ALIGNMENT_CENTER, 120, 13, Color("#ff9a8a"))
