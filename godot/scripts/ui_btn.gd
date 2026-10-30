class_name UBtn
extends Button
## D2-style stone button drawn from the 4x HD btn*.png art (9-slice under a scale transform → crisp on QHD).

var label := ""
var pri := false
var col := Color("#e8d8b4")
var fsize := 15
var pad := 84.0
var font: Font
static var _sb := {}

static func _box(name: String) -> StyleBoxTexture:
	if not _sb.has(name):
		var s := StyleBoxTexture.new(); s.texture = AS.ui(name)
		s.texture_margin_left = 168; s.texture_margin_right = 168
		_sb[name] = s
	return _sb[name]

func _init(t := "", p := false, h := 34.0) -> void:
	label = t; pri = p; flat = true
	custom_minimum_size = Vector2(0, h)
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP

func _ready() -> void:
	font = load("res://fonts/NanumMyeongjo-Bold.ttf")
	var tw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x + pad
	custom_minimum_size.x = maxf(custom_minimum_size.x, maxf(tw if custom_minimum_size.x < 1 or tw > custom_minimum_size.x else 0.0, custom_minimum_size.y * 1.9))
	focus_entered.connect(queue_redraw); focus_exited.connect(queue_redraw)
	button_down.connect(queue_redraw); button_up.connect(queue_redraw)

func _draw() -> void:
	var nm := "btn_dis.png" if disabled else ("btn_dn.png" if button_pressed or is_pressed() else ("btn_hi.png" if pri else "btn.png"))
	var s := size.y / 192.0
	draw_set_transform(Vector2.ZERO, 0, Vector2(s, s))
	draw_style_box(_box(nm), Rect2(Vector2.ZERO, size / s))
	draw_set_transform(Vector2.ZERO)
	if has_focus(): draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)), Color(1, .8, .4, .9), false, 2.0)
	var c := col if not disabled else Color(.6, .55, .5)
	if pri and not disabled: c = Color("#ffe0a0")
	var f := font if font else load("res://fonts/NanumMyeongjo-Bold.ttf")
	var w = f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
	var p := Vector2((size.x - w) / 2, size.y / 2 + fsize * .36)
	draw_string_outline(f, p, label, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, 3, Color(0, 0, 0, .85))
	draw_string(f, p, label, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, c)
