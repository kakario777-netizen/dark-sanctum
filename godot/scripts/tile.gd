class_name UTile
extends Button
## 디아2식 작은 탭·사각 칸 (모든 버튼에 돌 버튼을 쓰지 않도록 역할별로 나눔)
##  kind "tab"  : 창 위쪽에 붙는 작은 탭 (고른 탭은 밝고 아래 테두리가 열림)
##  kind "sq"   : 임무 같은 사각 칸 (번호 + 이름, 상태 색 테두리)

var kind := "tab"
var label := ""
var sub := ""          # 사각 칸 아래쪽 작은 글 (상태)
var sel := false
var col := Color("#e8d8b4")
var edge := Color("#6b5532")
var fsize := 13
static var font: Font

func _init(t := "", s := false, k := "tab") -> void:
	label = t; sel = s; kind = k; flat = true
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	if font == null: font = load("res://fonts/NanumMyeongjo-Bold.ttf")

func _ready() -> void:
	if kind == "tab" and custom_minimum_size.x <= 0:
		custom_minimum_size.x = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x + 22
	if custom_minimum_size.y <= 0: custom_minimum_size.y = 28
	focus_entered.connect(queue_redraw); focus_exited.connect(queue_redraw)
	mouse_entered.connect(queue_redraw); mouse_exited.connect(queue_redraw)

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var hot := has_focus() or is_hovered()
	if kind == "tab" and Art.has("win_tab"):
		Art.draw(self, "win_tab", r, Color(1.15, 1.05, .9) if sel else (Color(.85, .82, .78) if hot else Color(.6, .58, .55)))
		_text(label, r.get_center().y + fsize * .36, fsize, (Color("#f3dca8") if sel else Color("#9a8a6c")) if not disabled else Color("#4a4034"))
		return
	if kind == "tab":
		var bg := Color("#2a1f14") if sel else Color("#120d09")
		draw_rect(r, bg)
		if sel: draw_rect(Rect2(1, 1, r.size.x - 2, 3), Color("#c79a52", .85))
		var e := Color("#b08a4c") if sel else (Color("#7a6040") if hot else Color("#3f3020"))
		draw_line(Vector2(.5, r.size.y), Vector2(.5, .5), e, 1.0)
		draw_line(Vector2(.5, .5), Vector2(r.size.x - .5, .5), e, 1.0)
		draw_line(Vector2(r.size.x - .5, .5), Vector2(r.size.x - .5, r.size.y), e, 1.0)
		if not sel: draw_line(Vector2(0, r.size.y - .5), Vector2(r.size.x, r.size.y - .5), Color("#b08a4c"), 1.0)
		var c := (Color("#f3dca8") if sel else Color("#9a8a6c")) if not disabled else Color("#4a4034")
		_text(label, r.get_center().y + fsize * .36, fsize, c)
		return
	# 사각 칸
	draw_rect(r, Color("#0e0a07"))
	draw_rect(r.grow(-3), Color("#1d150e") if not sel else Color("#2e2215"))
	var e2: Color = Color("#e0b060") if sel else (edge.lightened(.25) if hot else edge)
	draw_rect(r.grow(-1), e2, false, 2.0)
	draw_rect(r.grow(-5), Color(e2, .35), false, 1.0)
	var lines := _wrap(label, r.size.x - 12, fsize)
	var y0 := r.size.y * .46 - (lines.size() - 1) * fsize * .6
	for i in lines.size(): _text(lines[i], y0 + i * fsize * 1.2 + fsize * .36, fsize, col)
	if sub != "": _text(sub, r.size.y - 9, maxi(9, fsize - 3), Color(col, .8))

func _text(t: String, y: float, fs: int, c: Color) -> void:
	var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string_outline(font, Vector2((size.x - w) / 2, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 3, Color(0, 0, 0, .85))
	draw_string(font, Vector2((size.x - w) / 2, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)

func _wrap(t: String, w: float, fs: int) -> Array:
	if font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= w: return [t]
	var out := []; var cur := ""
	for word in t.split(" "):
		var nx := word if cur == "" else cur + " " + word
		if cur != "" and font.get_string_size(nx, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w: out.append(cur); cur = word
		else: cur = nx
	if cur != "": out.append(cur)
	return out
