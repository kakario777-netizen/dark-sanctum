class_name UBtn
extends Button
## D2-style stone button drawn from the 4x HD btn*.png art (9-slice under a scale transform → crisp on QHD).

var label := ""
var pri := false
var col := Color("#e8d8b4")
var fsize := 15
var pad := 84.0
var font: Font
var maxw := 0.0        # 이보다 길면 두 줄로 (가운데 정렬)
var lines: Array = []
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
	lines = [label]
	if maxw > 0 and tw > maxw and label.length() > 6:
		# 가운데에 가장 가까운 " · " 또는 공백에서 두 줄로 나눔
		var best := -1; var mid := label.length() / 2
		for i in range(1, label.length() - 1):      # " · " 구분점이 있으면 그 자리를 먼저
			if label[i] == "·" and (best < 0 or absi(i - mid) < absi(best - mid)): best = i
		if best < 0:
			for i in label.length():
				if label[i] == " " and (best < 0 or absi(i - mid) < absi(best - mid)): best = i
		if best > 0:
			var a := label.substr(0, best).strip_edges(); var b := label.substr(best + 1).strip_edges()     # 구분점·공백 자체는 버림
			if a.ends_with("·"): a = a.trim_suffix("·").strip_edges()
			if b.begins_with("·"): b = b.trim_prefix("·").strip_edges()
			lines = [a, b]
			tw = maxf(font.get_string_size(a, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x, font.get_string_size(b, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x) + pad * .7
			custom_minimum_size.y = maxf(custom_minimum_size.y, fsize * 2.7 + 16)
			if custom_minimum_size.x > 0: custom_minimum_size.x = minf(maxf(custom_minimum_size.x, tw), maxw)
			else: custom_minimum_size.x = minf(tw, maxw)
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
	var ls: Array = lines if not lines.is_empty() else [label]
	var lh := fsize * 1.25
	for i in ls.size():
		var t: String = ls[i]
		var w = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
		var p := Vector2((size.x - w) / 2, size.y / 2 + fsize * .36 + (i - (ls.size() - 1) / 2.0) * lh)
		draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, 3, Color(0, 0, 0, .85))
		draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, c)
