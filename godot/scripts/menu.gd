extends Control
## 시작 화면 흐름 (디아2 순서): 인트로 → 메인 메뉴 → 캐릭터 선택 → (새 캐릭터 생성) → 난이도 → 마을
## 메인 메뉴: 시작하기 / 옵션 / 테스트용 샌드박스.  배경은 불씨가 날리는 타이틀 화면, BGM은 메뉴 음악.

signal started

var page := "intro"
var font: Font
var font_b: Font
var font_l: Font
var t := 0.0
var embers: Array = []
var root: Control
var bgm: AudioStreamPlayer
var sel_char := ""          # 선택한 저장 캐릭터 id
var sel_cls := "bar"
var sel_diff := 0
var new_name := ""
var sbx := {"cls": "bar", "lvl": 1, "diff": 0}
var sim := {"mon": "fallen1", "diff": 0, "n": 1000, "res": []}

const CLS_ORDER := ["ama", "ass", "nec", "bar", "pal", "sor", "dru", "war"]   # 디아2 모닥불 순서 + 워락
const CLS_DESC := {
	"bar": "거친 땅의 전사. 두 손에 무기를 쥐고 함성으로 동료를 북돋운다.",
	"ama": "창과 활의 사냥꾼. 멀리서 꿰뚫고 가까이서 찌른다.",
	"sor": "불·얼음·번개를 다루는 원소술사. 몸은 약하지만 화력이 강하다.",
	"nec": "죽은 자를 부리는 강령술사. 해골과 저주로 싸운다.",
	"pal": "빛의 성전사. 오라로 자신과 동료를 지킨다.",
	"dru": "숲의 야수술사. 짐승으로 변하고 자연을 부른다.",
	"ass": "그림자단의 자객. 덫과 무술로 싸운다.",
	"war": "금지된 마도를 다루는 흑마도사. (D2R 추가 직업)",
}
const PLAYABLE := ["bar"]   # 순서대로 추가 (2단계 광전사부터)
const NAMES := ["카일", "로웬", "브람", "세린", "하둔", "에이라", "토르빈", "미라", "가렌", "엘다", "오른", "시엘"]
const SIM_MONS := ["fallen1", "zombie1", "quillrat1", "fallenshaman1", "corruptrogue1", "skeleton1", "goatman1", "bloodraven", "smith", "andariel"]

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	font = load("res://fonts/NanumMyeongjo-Bold.ttf")
	font_b = load("res://fonts/NanumMyeongjo-ExtraBold.ttf")
	font_l = load("res://fonts/Cinzel.ttf")
	var th := Theme.new()
	th.default_font = font; th.default_font_size = 15
	th.set_color("font_color", "Label", Color("#e8dcc0"))
	th.set_constant("separation", "VBoxContainer", 8); th.set_constant("separation", "HBoxContainer", 10)
	theme = th
	bgm = AudioStreamPlayer.new()
	var st = load("res://audio/menu.ogg")
	if st is AudioStreamOggVorbis: st.loop = true
	bgm.stream = st
	add_child(bgm)
	_vol()
	G.cfg_changed.connect(_vol)
	DB.skin = G.cfg.get("skin", 0) == 1
	root = Control.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(root)
	for i in 60: embers.append(_ember(true))
	show_page("intro")

func _vol() -> void:
	bgm.volume_db = linear_to_db(maxf(.001, G.cfg.get("bgm", 7) / 10.0)) - 4

func open_menu() -> void:
	visible = true
	if not bgm.playing: bgm.play()
	show_page("main")

func _ember(fresh := false) -> Dictionary:
	return {"x": randf(), "y": randf() if fresh else 1.05, "v": randf_range(.03, .09), "s": randf_range(1.0, 3.2),
		"w": randf_range(0, TAU), "a": randf_range(.4, 1.0)}

func _process(dt: float) -> void:
	if not visible: return
	size = get_viewport_rect().size
	t += dt
	for e in embers:
		e.y -= e.v * dt; e.w += dt
		if e.y < -.05: e.merge(_ember(), true)
	if page == "intro" and t > 6.5: show_page("main")
	queue_redraw()

# ===================================================== 배경
func _draw() -> void:
	var tx := AS.ui("title.jpg")
	var sc := maxf(size.x / tx.get_width(), size.y / tx.get_height()) * (1.04 + .02 * sin(t * .15))
	var ts := Vector2(tx.get_width(), tx.get_height()) * sc
	var fl := .85 + .08 * sin(t * 7.3) * sin(t * 3.1)
	var dim := .62 if page != "intro" else .35
	draw_texture_rect(tx, Rect2((size - ts) / 2, ts), false, Color(fl, fl * .92, fl * .85))
	draw_rect(Rect2(Vector2.ZERO, size), Color(.02, .01, .01, dim))
	# 아래쪽 불빛
	for i in 6:
		draw_rect(Rect2(0, size.y * (.7 + i * .05), size.x, size.y * .05), Color(.6, .18, .03, .025 * i * fl))
	for e in embers:
		var p := Vector2((e.x + .02 * sin(e.w * 1.3)) * size.x, e.y * size.y)
		var a: float = e.a * clampf(e.y * 1.5, 0, 1)
		draw_circle(p, e.s * 1.8, Color(1, .45, .1, a * .18))
		draw_circle(p, e.s * .7, Color(1, .8, .4, a))
	# 비네트
	for i in 8:
		var k := float(i) / 8.0
		draw_rect(Rect2(0, 0, size.x, size.y), Color(0, 0, 0, .05), false, size.y * (.04 + k * .06))
	if page == "intro": _draw_intro()
	elif page == "main": _draw_logo(size.y * .3, 1.0)

func _draw_logo(y: float, a: float) -> void:
	var col := Color("#f0c27a"); col.a = a
	var c2 := Color("#9a7a52"); c2.a = a
	_txt(Vector2(size.x / 2, y), "엠 버 폴", 66, col, font_b, 10)
	_txt(Vector2(size.x / 2, y + 36), "E M B E R F A L L", 18, c2, font_l, 6)
	var w := 260.0
	draw_line(Vector2(size.x / 2 - w / 2, y + 50), Vector2(size.x / 2 + w / 2, y + 50), Color(.6, .45, .25, .6 * a), 1.0)

func _draw_intro() -> void:
	# 0~2초: 검은 화면에서 문구, 2~6초: 로고가 불씨와 함께 떠오름
	var a1 := clampf(t / 1.2, 0, 1) * clampf((2.6 - t) / .6, 0, 1)
	_txt(size / 2, "어둠이 내려앉은 땅, 마지막 불씨가 남았다", 18, Color(.85, .75, .6, a1), font, 4)
	var a2 := clampf((t - 2.6) / 1.6, 0, 1)
	if a2 > 0: _draw_logo(size.y * .44, a2)
	var a3 := clampf((t - 4.6) / .8, 0, 1) * (.6 + .4 * sin(t * 3))
	_txt(Vector2(size.x / 2, size.y * .82), "화면을 누르세요", 15, Color(.8, .7, .55, a3), font, 4)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 1.0 - clampf(t / .8, 0, 1)))

func _txt(c: Vector2, s: String, sz: int, col: Color, f: Font, ol := 4) -> void:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	var p := Vector2(c.x - w / 2, c.y)
	if ol > 0: draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, ol, Color(0, 0, 0, .8 * col.a))
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)

func _gui_input(ev: InputEvent) -> void:
	if page == "intro" and ((ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed)):
		show_page("main"); accept_event()

func _unhandled_input(ev: InputEvent) -> void:
	if not visible: return
	if page == "intro" and ev.is_pressed() and not ev is InputEventMouseMotion:
		show_page("main"); get_viewport().set_input_as_handled(); return
	if ev.is_action_pressed("ui_cancel"):
		match page:
			"chars", "options", "sandbox": show_page("main")
			"create": show_page("chars")
			"diff": show_page("chars" if not sel_char.begins_with("s") else "sandbox")
			"sim": show_page("sandbox")
		get_viewport().set_input_as_handled()

# ===================================================== UI 도우미
func _clear() -> void:
	for c in root.get_children(): c.queue_free()

func _btn(label: String, cb: Callable, pri := false, h := 46.0, w := 220.0, fs := 18) -> UBtn:
	var b := UBtn.new(label, pri, h)
	b.custom_minimum_size.x = w; b.fsize = fs
	b.pressed.connect(func(): Sfx.play("pick"); cb.call())
	return b

func _lab(s: String, sz := 15, col := Color("#e8dcc0"), wrap := false) -> Label:
	var l := Label.new(); l.text = s
	l.add_theme_font_size_override("font_size", sz); l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, .85)); l.add_theme_constant_override("outline_size", 4)
	if wrap: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _panel_box(r: Rect2) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(.04, .03, .02, .82); sb.border_color = Color("#6a5434")
	sb.set_border_width_all(2); sb.set_content_margin_all(14)
	pc.add_theme_stylebox_override("panel", sb)
	pc.position = r.position; pc.size = r.size
	root.add_child(pc)
	return pc

func _focus_first(n: Node) -> void:
	await get_tree().process_frame
	if not is_instance_valid(n): return
	var c := _find_btn(n)
	if c: c.grab_focus()

func _find_btn(n: Node) -> Control:
	if n is BaseButton and not (n as BaseButton).disabled: return n
	for ch in n.get_children():
		var r := _find_btn(ch)
		if r: return r
	return null

# ===================================================== 페이지
func show_page(p: String) -> void:
	page = p
	_clear()
	if p != "intro" and not bgm.playing: bgm.play()
	if p == "intro":
		t = 0.0
		if not bgm.playing: bgm.play()
		return
	call("_p_" + p)

func _p_main() -> void:
	var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.position = Vector2(size.x / 2 - 130, size.y * .47); v.size = Vector2(260, 200)
	root.add_child(v)
	v.add_child(_btn("시작하기", func(): show_page("chars"), true, 50, 260, 20))
	v.add_child(_btn("옵션", func(): show_page("options"), false, 46, 260))
	v.add_child(_btn("테스트용 샌드박스", func(): show_page("sandbox"), false, 46, 260))
	var ver := _lab("개발 빌드 · D2R 데이터 기반", 12, Color("#7a6a52"))
	ver.position = Vector2(12, size.y - 24); root.add_child(ver)
	_focus_first(v)

# ---------- 캐릭터 선택 (디아2: 왼쪽 목록, 오른쪽 버튼)
func _p_chars() -> void:
	var list := G.list_chars(false)
	if sel_char == "" or not list.any(func(c): return c.id == sel_char):
		sel_char = list[0].id if list.size() else ""
	var W := size.x; var H := size.y
	var title := _lab("캐릭터 선택", 24, Color("#f0c27a")); title.position = Vector2(W / 2 - 70, 14); root.add_child(title)
	var box := _panel_box(Rect2(24, 56, W * .62 - 24, H - 76))
	var sc := ScrollContainer.new(); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; box.add_child(sc)
	var g := GridContainer.new(); g.columns = 2; g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 10)
	sc.add_child(g)
	var cw := (W * .62 - 24 - 28 - 10) / 2.0
	if list.is_empty():
		g.add_child(_lab("저장된 캐릭터가 없습니다.\n'새 캐릭터'를 눌러 만드세요.", 16, Color("#a89878")))
	for c in list:
		g.add_child(_char_card(c, cw))
	var r := VBoxContainer.new(); r.position = Vector2(W * .62 + 20, 70); r.size = Vector2(W * .38 - 44, H - 90)
	root.add_child(r)
	var cur: Dictionary = {}
	for c in list:
		if c.id == sel_char: cur = c
	if cur.size():
		r.add_child(_lab(cur.name, 22, Color("#f0c27a")))
		r.add_child(_lab("%s · 레벨 %d" % [DB.class_name_ko(cur.cls), cur.lvl], 16))
		r.add_child(_lab("최고 난이도: %s" % DB.DIFF_NAME[cur.dmax], 14, Color("#a89878")))
	else:
		r.add_child(_lab("캐릭터를 고르세요", 16, Color("#a89878")))
	var sp := Control.new(); sp.size_flags_vertical = Control.SIZE_EXPAND_FILL; r.add_child(sp)
	var bw := W * .38 - 44
	var ok := _btn("선택", func(): show_page("diff"), true, 50, bw, 19); ok.disabled = cur.is_empty(); r.add_child(ok)
	r.add_child(_btn("새 캐릭터", func(): sel_cls = "bar"; new_name = ""; show_page("create"), false, 44, bw))
	var del := _btn("캐릭터 삭제", func(): _confirm_delete(cur), false, 40, bw, 15); del.disabled = cur.is_empty(); r.add_child(del)
	r.add_child(_btn("뒤로", func(): show_page("main"), false, 40, bw, 15))
	_focus_first(r if cur.size() else g)

func _char_card(c: Dictionary, w: float) -> Control:
	var b := Button.new(); b.flat = true; b.custom_minimum_size = Vector2(w, 74); b.focus_mode = Control.FOCUS_ALL
	var id: String = c.id
	b.pressed.connect(func():
		if sel_char == id: show_page("diff")
		else: sel_char = id; Sfx.play("pick"); show_page("chars"))
	b.focus_entered.connect(func(): b.queue_redraw()); b.focus_exited.connect(func(): b.queue_redraw())
	b.draw.connect(func():
		var r := Rect2(Vector2.ZERO, b.size)
		var on := sel_char == id
		b.draw_rect(r, Color(.12, .08, .05, .9) if on else Color(.06, .05, .04, .8))
		b.draw_rect(r, Color("#d8a860") if on or b.has_focus() else Color("#4a3a28"), false, 2.0)
		_emblem(b, Vector2(38, b.size.y / 2), 26, c.cls)
		b.draw_string(font_b, Vector2(76, 30), c.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#f0c27a"))
		b.draw_string(font, Vector2(76, 54), "%s  레벨 %d" % [DB.class_name_ko(c.cls), c.lvl], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#d8ccb0"))
		b.draw_string(font, Vector2(b.size.x - 10 - font.get_string_size(DB.DIFF_NAME[c.dmax], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, 54), DB.DIFF_NAME[c.dmax], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#a89878")))
	return b

const CLS_COL := {"bar": "#b0603a", "ama": "#8aa04a", "sor": "#4a7ad0", "nec": "#7a8a6a", "pal": "#d0b050", "dru": "#5a9a5a", "ass": "#8a5ab0", "war": "#a03a6a"}
func _emblem(ci: CanvasItem, c: Vector2, r: float, cls: String) -> void:
	var col := Color(CLS_COL.get(cls, "#888"))
	ci.draw_circle(c, r + 3, Color(0, 0, 0, .8))
	ci.draw_circle(c, r, col.darkened(.55))
	ci.draw_arc(c, r, 0, TAU, 32, col, 2.5)
	var ch := DB.class_name_ko(cls).left(1)
	var w := font_b.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, int(r)).x
	ci.draw_string(font_b, c + Vector2(-w / 2, r * .36), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, int(r), col.lightened(.35))

func _confirm_delete(c: Dictionary) -> void:
	if c.is_empty(): return
	_clear()
	var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.position = Vector2(size.x / 2 - 200, size.y * .35); v.size = Vector2(400, 200); root.add_child(v)
	var l := _lab("'%s'을(를) 삭제할까요?\n삭제하면 되돌릴 수 없습니다." % c.name, 18, Color("#e8c890")); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l)
	var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(h)
	h.add_child(_btn("삭제", func(): G.delete_char(c.id); sel_char = ""; show_page("chars"), false, 44, 150))
	h.add_child(_btn("취소", func(): show_page("chars"), true, 44, 150))
	_focus_first(h)

# ---------- 캐릭터 생성 (모닥불 앞 8직업)
func _p_create() -> void:
	var W := size.x; var H := size.y
	var title := _lab("직업 선택", 24, Color("#f0c27a")); title.position = Vector2(W / 2 - 50, 12); root.add_child(title)
	var row := HBoxContainer.new(); row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.position = Vector2(16, 52); row.size = Vector2(W - 32, 130); root.add_child(row)
	var cw := minf(112.0, (W - 32 - 7 * 10) / 8.0)
	for c in CLS_ORDER:
		row.add_child(_cls_card(c, cw))
	# 모닥불
	var fire := Control.new(); fire.position = Vector2(W / 2 - 40, 186); fire.size = Vector2(80, 30); root.add_child(fire)
	fire.draw.connect(func():
		for i in 5:
			var k := float(i) / 5.0
			fire.draw_circle(Vector2(40 + sin(t * 9 + i) * 4, 22 - k * 16), 14 - k * 9, Color(1, .4 + k * .4, .08, .55 - k * .08)))
	var box := _panel_box(Rect2(24, 224, W - 48, H - 240))
	var h := HBoxContainer.new(); box.add_child(h)
	var info := VBoxContainer.new(); info.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(info)
	var cr := DB.char_row(sel_cls)
	info.add_child(_lab(DB.class_name_ko(sel_cls) + ("" if sel_cls in PLAYABLE else "  (준비 중)"), 20, Color("#f0c27a")))
	info.add_child(_lab(CLS_DESC.get(sel_cls, ""), 14, Color("#d8ccb0"), true))
	info.add_child(_lab("힘 %d · 민첩 %d · 활력 %d · 에너지 %d · 생명력 %d · 마나 %d" % [int(cr.get("str", 0)), int(cr.get("dex", 0)), int(cr.get("vit", 0)), int(cr.get("int", 0)),
		int(cr.get("vit", 0)) + int(cr.get("hpadd", 0)), int(cr.get("int", 0))], 13, Color("#a89878"), true))
	var right := VBoxContainer.new(); right.custom_minimum_size.x = 260; h.add_child(right)
	right.add_child(_lab("이름", 14, Color("#a89878")))
	var le := LineEdit.new(); le.custom_minimum_size = Vector2(250, 40); le.max_length = 12
	le.placeholder_text = "이름을 입력하세요"
	if new_name == "": new_name = NAMES[randi() % NAMES.size()]
	le.text = new_name
	le.add_theme_font_size_override("font_size", 17)
	le.text_changed.connect(func(s): new_name = s.strip_edges())
	right.add_child(le)
	var hb := HBoxContainer.new(); right.add_child(hb)
	var ok := _btn("만들기", func(): _create(), true, 44, 124, 17); ok.disabled = not sel_cls in PLAYABLE; hb.add_child(ok)
	hb.add_child(_btn("취소", func(): show_page("chars"), false, 44, 120, 16))
	_focus_first(row)

func _cls_card(c: String, w: float) -> Control:
	var b := Button.new(); b.flat = true; b.custom_minimum_size = Vector2(w, 124); b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(func(): sel_cls = c; Sfx.play("pick"); show_page("create"))
	b.focus_entered.connect(func(): b.queue_redraw()); b.focus_exited.connect(func(): b.queue_redraw())
	b.draw.connect(func():
		var on := sel_cls == c
		var r := Rect2(Vector2.ZERO, b.size)
		b.draw_rect(r, Color(.14, .09, .05, .9) if on else Color(.05, .04, .03, .75))
		b.draw_rect(r, Color("#e0b060") if on or b.has_focus() else Color("#3e3020"), false, 2.0 if on else 1.0)
		_emblem(b, Vector2(b.size.x / 2, 46 - (6 if on else 0)), 30 if on else 26, c)
		var n := DB.class_name_ko(c)
		var tw := font_b.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		b.draw_string(font_b, Vector2((b.size.x - tw) / 2, 100), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#f0c27a") if on else Color("#c8b898"))
		if not c in PLAYABLE:
			var s2 := "준비 중"; var w2 := font.get_string_size(s2, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			b.draw_string(font, Vector2((b.size.x - w2) / 2, 117), s2, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#8a7a62")))
	return b

func _create() -> void:
	var n := new_name.strip_edges()
	if n == "": n = NAMES[randi() % NAMES.size()]
	if G.name_taken(n): n = n + str(randi() % 90 + 10)
	sel_diff = 0
	_launch(func(): G.start_new(n, sel_cls, 0, false, 1))

# ---------- 난이도
func _p_diff() -> void:
	var sandbox := sel_char.begins_with("s")
	var dmax := 2
	var nm := ""
	for c in G.list_chars(sandbox):
		if c.id == sel_char: dmax = 2 if sandbox else c.dmax; nm = c.name
	var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.position = Vector2(size.x / 2 - 150, size.y * .2); v.size = Vector2(300, size.y * .7); root.add_child(v)
	var tl := _lab(nm, 22, Color("#f0c27a")); tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(tl)
	var sub := _lab("난이도를 고르세요", 15, Color("#a89878")); sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(sub)
	for d in 3:
		var dd := d
		var b := _btn(DB.DIFF_NAME[d], func(): _launch(func(): G.start_slot(sel_char, dd)), d == dmax, 50, 300, 19)
		b.disabled = d > dmax
		v.add_child(b)
		if d > dmax:
			var lk := _lab("잠김 · %s 최종 보스를 쓰러뜨리면 열립니다" % DB.DIFF_NAME[d - 1], 12, Color("#7a6a52")); lk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(lk)
	v.add_child(_btn("뒤로", func(): show_page("sandbox" if sandbox else "chars"), false, 40, 300, 15))
	_focus_first(v)

func _launch(start_fn: Callable) -> void:
	_clear()
	var tw := create_tween()
	tw.tween_property(bgm, "volume_db", -40.0, .8)
	tw.tween_callback(func(): bgm.stop(); _vol())
	visible = false
	start_fn.call()
	started.emit()

# ---------- 옵션
func _p_options() -> void:
	var box := _panel_box(Rect2(size.x / 2 - 300, 40, 600, size.y - 70))
	var v := VBoxContainer.new(); box.add_child(v)
	v.add_child(_lab("옵션", 22, Color("#f0c27a")))
	for r in [["bgm", "배경 음악"], ["sfx", "효과음"]]:
		var h := HBoxContainer.new(); v.add_child(h)
		var l := _lab(r[1], 16); l.custom_minimum_size.x = 160; h.add_child(l)
		var s := HSlider.new(); s.min_value = 0; s.max_value = 10; s.step = 1; s.value = G.cfg.get(r[0], 7)
		s.custom_minimum_size = Vector2(300, 32); s.focus_mode = Control.FOCUS_ALL
		var key: String = r[0]
		s.value_changed.connect(func(x): G.cfg[key] = int(x); G.save_cfg())
		h.add_child(s)
	for r in [["persp", "원근 효과"], ["shadow", "그림자와 조명"], ["hq", "고화질"]]:
		var h := HBoxContainer.new(); v.add_child(h)
		var l := _lab(r[1], 16); l.custom_minimum_size.x = 160; h.add_child(l)
		var on: bool = G.cfg.get(r[0], 1) == 1
		var key: String = r[0]
		h.add_child(_btn("켜짐" if on else "꺼짐", func(): G.cfg[key] = 0 if on else 1; G.save_cfg(); show_page("options"), on, 38, 110, 15))
	var sp := Control.new(); sp.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(sp)
	v.add_child(_btn("뒤로", func(): show_page("main"), true, 42, 200, 16))
	_focus_first(v)

# ---------- 샌드박스 (개발·테스트용)
func _p_sandbox() -> void:
	var W := size.x; var H := size.y
	var box := _panel_box(Rect2(20, 14, W * .5 - 30, H - 28))
	var v := VBoxContainer.new(); box.add_child(v)
	v.add_child(_lab("테스트용 샌드박스", 20, Color("#f0c27a")))
	v.add_child(_lab("저장 캐릭터와 따로 관리됩니다. 아무 난이도·레벨로 바로 시작할 수 있어요.", 12, Color("#a89878"), true))
	v.add_child(_lab("직업", 15))
	var h1 := GridContainer.new(); h1.columns = 4; v.add_child(h1)
	var cbw := (W * .5 - 30 - 28 - 36) / 4.0
	for c in CLS_ORDER:
		var cc = c
		var b := _btn(DB.class_name_ko(c), func(): sbx.cls = cc; show_page("sandbox"), sbx.cls == c, 32, cbw, 12)
		b.pad = 8; b.disabled = not c in PLAYABLE; h1.add_child(b)
	var h2 := HBoxContainer.new(); v.add_child(h2)
	var ll := _lab("레벨 %d" % sbx.lvl, 15); ll.custom_minimum_size.x = 80; h2.add_child(ll)
	var s := HSlider.new(); s.min_value = 1; s.max_value = 99; s.value = sbx.lvl; s.custom_minimum_size = Vector2(220, 30); s.focus_mode = Control.FOCUS_ALL
	s.value_changed.connect(func(x): sbx.lvl = int(x); ll.text = "레벨 %d" % sbx.lvl)
	h2.add_child(s)
	var h3 := HBoxContainer.new(); v.add_child(h3)
	h3.add_child(_lab("난이도", 15))
	for d in 3:
		var dd := d
		var b3 := _btn(DB.DIFF_NAME[d], func(): sbx.diff = dd; show_page("sandbox"), sbx.diff == d, 32, 100, 13); b3.pad = 60
		h3.add_child(b3)
	var skin := CheckBox.new(); skin.text = "디아2 스킨 플레이 모드 (개인 소장용)"; skin.button_pressed = G.cfg.get("skin", 0) == 1
	skin.add_theme_font_size_override("font_size", 14)
	skin.toggled.connect(func(on): G.cfg.skin = 1 if on else 0; DB.skin = on; G.save_cfg())
	v.add_child(skin)
	v.add_child(_lab("켜면 아이템·룬·몬스터·지역 이름이 디아2 원래 이름으로 보입니다.", 11, Color("#8a7a62"), true))
	var hb := HBoxContainer.new(); v.add_child(hb)
	for e in [["새로 시작", func(): _launch(func(): G.start_new("시험%d" % (randi() % 900 + 100), sbx.cls, sbx.diff, true, sbx.lvl)), true],
			["드랍 시뮬레이터", func(): show_page("sim"), false], ["뒤로", func(): show_page("main"), false]]:
		var b4 := _btn(e[0], e[1], e[2], 42, 0, 14); b4.pad = 74; hb.add_child(b4)
	# 오른쪽: 샌드박스 저장 캐릭터
	var box2 := _panel_box(Rect2(W * .5, 14, W * .5 - 20, H - 28))
	var v2 := VBoxContainer.new(); box2.add_child(v2)
	v2.add_child(_lab("샌드박스 캐릭터", 17, Color("#f0c27a")))
	var lst := G.list_chars(true)
	if lst.is_empty(): v2.add_child(_lab("아직 없음", 13, Color("#8a7a62")))
	for c in lst.slice(0, 6):
		var id: String = c.id
		var b := _btn("%s · %s Lv%d" % [c.name, DB.class_name_ko(c.cls), c.lvl], func(): sel_char = id; show_page("diff"), false, 36, W * .5 - 60, 14)
		v2.add_child(b)
	_focus_first(v)

# ---------- 드랍 시뮬레이터: 디아2 트레저 클래스 그대로 N마리 처치
func _p_sim() -> void:
	var W := size.x; var H := size.y
	var box := _panel_box(Rect2(14, 10, W * .38, H - 20))
	var v := VBoxContainer.new(); box.add_child(v)
	v.add_child(_lab("드랍 시뮬레이터", 18, Color("#f0c27a")))
	var g := GridContainer.new(); g.columns = 2; v.add_child(g)
	for m in SIM_MONS:
		var mm = m
		var b := _btn(DB.mon_name(m), func(): sim.mon = mm; show_page("sim"), sim.mon == m, 30, (W * .38 - 28 - 10) / 2.0, 12)
		b.pad = 8; g.add_child(b)
	var h := HBoxContainer.new(); v.add_child(h)
	var bw := (W * .38 - 28 - 24) / 3.0
	for d in 3:
		var dd := d
		var b1 := _btn(DB.DIFF_NAME[d], func(): sim.diff = dd; show_page("sim"), sim.diff == d, 30, bw, 12); b1.pad = 8; h.add_child(b1)
	var h2 := HBoxContainer.new(); v.add_child(h2)
	for n in [100, 1000, 10000]:
		var nn = n
		var b2 := _btn("%d마리" % n, func(): sim.n = nn; _run_sim(), false, 34, bw, 13); b2.pad = 8; h2.add_child(b2)
	var bk := _btn("뒤로", func(): show_page("sandbox"), false, 34, bw, 13); bk.pad = 8; v.add_child(bk)
	var box2 := _panel_box(Rect2(W * .38 + 22, 10, W * .62 - 36, H - 20))
	var sc := ScrollContainer.new(); box2.add_child(sc)
	var rt := RichTextLabel.new(); rt.bbcode_enabled = true; rt.fit_content = true; rt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rt.add_theme_font_override("normal_font", font); rt.add_theme_font_size_override("normal_font_size", 13)
	sc.add_child(rt)
	rt.text = "\n".join(sim.res) if sim.res.size() else "[color=#a89878]몬스터와 난이도를 고르고 처치 수를 누르세요.[/color]"
	_focus_first(v)

func _run_sim() -> void:
	var lv := DB.mon_level(sim.mon, sim.diff, 2)
	var st := DB.mon_stats(sim.mon, sim.diff, lv)
	var cnt := {}; var gold := 0; var notable := []
	for i in sim.n:
		for it in DB.kill_drops(sim.mon, sim.diff, lv):
			if it.code == "gld": gold += int(it.gold); cnt["골드"] = cnt.get("골드", 0) + 1; continue
			var k: String = {"low": "하급", "normal": "노말", "superior": "상급", "magic": "매직", "rare": "레어", "set": "세트", "unique": "유니크"}.get(it.q, it.q)
			if DB.base_kind(it.code) == "m" and it.q == "normal":
				k = "물약·기타" if not DB.is_type(it.code, "rune") and not DB.is_type(it.code, "gem") else ("룬" if DB.is_type(it.code, "rune") else "보석")
			cnt[k] = cnt.get(k, 0) + 1
			if it.q in ["unique", "set", "rare"] or DB.is_type(it.code, "rune"):
				if notable.size() < 40: it.id = true; notable.append(it)
	var res := []
	res.append("[b]%s[/b]  %s · 레벨 %d · 생명력 %d-%d · 피해 %d-%d · 이동 %d야드/초" % [DB.mon_name(sim.mon), DB.DIFF_NAME[sim.diff], lv, st.hp[0], st.hp[1], st.d1[0], st.d1[1], st.vel])
	res.append("트레저 클래스: %s" % DB.tc_upgrade(DB.mon_tc(sim.mon, sim.diff, 0), lv))
	res.append("")
	res.append("[b]%d마리 처치 결과[/b]  (골드 합계 %d)" % [sim.n, gold])
	var keys := cnt.keys(); keys.sort_custom(func(a, b): return cnt[a] > cnt[b])
	for k in keys: res.append("  %s: %d개  (마리당 %.3f%%)" % [k, cnt[k], 100.0 * cnt[k] / sim.n])
	res.append("")
	res.append("[b]눈에 띄는 드랍[/b]")
	for it in notable:
		var ln := DB.item_lines(it, 30)
		res.append("[color=%s]%s[/color]  [color=#8a7a62]%s[/color]" % [ln[0][1], ln[0][0], ", ".join(ln.slice(1).filter(func(x): return x[1] == "#6f86ff").map(func(x): return x[0]).slice(0, 3))])
	sim.res = res
	show_page("sim")
