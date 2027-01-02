extends Control
## 시작 이야기: 그림 네 장이 천천히 움직이고 아래에 글. 누르면 다음, 오른쪽 위 건너뛰기
const P := [["s_hearth", "옛날, 산꼭대기 화로 하나가 온 세상을 덥혔다.\n겨울은 짧았고, 아무도 불을 두고 다투지 않았다."],
	["s_fall", "그 화로가 깨진 밤, 하늘에서 불씨가 쏟아졌다.\n사람들은 그 밤을 엠버폴이라 불렀다."],
	["s_wish", "불씨를 쥔 사람은 소원을 이루었다.\n그리고 안에서부터 타들어 가, 사람이 아니게 되었다."],
	["s_hero", "당신도 그 밤에 불씨 하나를 삼켰다.\n아직은 사람이다. 재 야영지의 불빛이 보인다."]]
signal done
var i := 0
var t := 0.0
var out := false
var spoke := false
var hold := 0.0             # 해설 길이(초)
var skip: Button
var bgm: AudioStreamPlayer      # 인트로 음악. 이야기가 끝나면 게임으로 넘어가며 서서히 사라짐
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_STOP; z_index = 100
	skip = Button.new(); skip.text = "건너뛰기"; skip.flat = true; skip.add_theme_font_override("font", preload("res://fonts/Hahmlet-SemiBold.ttf")); skip.add_theme_font_size_override("font_size", 17); skip.add_theme_color_override("font_color", Color("#c8b48c"))
	add_child(skip); skip.pressed.connect(_end)
	bgm = AudioStreamPlayer.new(); bgm.stream = load("res://audio/intro.ogg"); bgm.volume_db = linear_to_db(maxf(.001, G.cfg.get("bgm", 7) / 10.0)) - 2; get_tree().root.add_child.call_deferred(bgm)
	bgm.tree_entered.connect(func(): bgm.play.call_deferred(), CONNECT_ONE_SHOT)
func _end() -> void:
	if out: return
	out = true; Voice.stop()
	var b := bgm; var tw := b.create_tween(); tw.tween_property(b, "volume_db", -50.0, 3.0); tw.tween_callback(b.queue_free)
	done.emit()
func _process(dt: float) -> void:
	if not spoke and t > .5: spoke = true; hold = Voice.say(P[i][1])
	if not out and is_instance_valid(bgm): bgm.volume_db = linear_to_db(maxf(.001, G.cfg.get("bgm", 7) / 10.0)) - 2 - 8.0 * Voice.duck
	t += dt; skip.position = Vector2(size.x - skip.size.x - 28, 18); queue_redraw()
	if t > maxf(hold + 2.2, 9.0 if i < P.size() - 1 else 14.0): _next()
func _next() -> void:
	if i >= P.size() - 1: _end(); return
	i += 1; t = 0.0; spoke = false; hold = 0.0; Voice.stop()
func _gui_input(ev: InputEvent) -> void:
	if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
		accept_event()
		if t > .5: _next()
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK); texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var tx: Texture2D = Art.tex(P[i][0]); var a := clampf(t / .9, 0, 1)
	if tx != null:                                          # 가로를 채우고 천천히 위로 흐름
		var w := size.x; var h := w * tx.get_height() / tx.get_width(); var room := maxf(0, h - size.y); draw_texture_rect(tx, Rect2(0, -room * (.85 - .5 * smoothstep(0, 9, t)), w, h), false, Color(a, a, a))
	for k in 24: draw_rect(Rect2(0, roundf(size.y) - 192 + k * 8, size.x, 8), Color(0, 0, 0, k / 24.0 * .9))
	for k in 40:                                            # 불티
		var x := fposmod(sin(k * 91.7) * 4000 + t * (8 + k % 7), size.x); var y := size.y - fposmod(k * 71.0 + (Time.get_ticks_msec() / 1000.0) * (26 + k % 5 * 9), size.y); draw_rect(Rect2(Vector2(x, y).round(), Vector2(3, 3)), Color(1, .55 + .3 * sin(k), .2, .6 * a))
	var f := preload("res://fonts/Hahmlet-SemiBold.ttf"); var L: PackedStringArray = P[i][1].split("\n"); var b := clampf((t - .6) / .9, 0, 1)
	for q in L.size(): var y := size.y - 74 + q * 36; draw_string_outline(f, Vector2(0, y), L[q], HORIZONTAL_ALIGNMENT_CENTER, size.x, 25, 7, Color(0, 0, 0, b)); draw_string(f, Vector2(0, y), L[q], HORIZONTAL_ALIGNMENT_CENTER, size.x, 25, Color(1, .92, .76, b))
