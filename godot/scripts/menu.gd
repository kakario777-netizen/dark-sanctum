extends Control
## 시작 화면 흐름 (원칙 순서): 인트로 → 메인 메뉴 → 캐릭터 선택 → (새 캐릭터 생성) → 난이도 → 마을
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
var sim := {"mon": "cinder1", "diff": 0, "n": 1000, "res": []}

const CLS_ORDER := ["ama", "ass", "nec", "bar", "pal", "sor", "dru", "war"]   # 원칙 모닥불 순서 + 워락
const CLS_DESC := {
	"bar": "가슴에 잿불을 품은 싸움꾼. 두 손에 무기를 쥐고 외침으로 버틴다.",
	"ama": "창과 활의 사냥꾼. 멀리서 꿰뚫고 가까이서 찌른다.",
	"sor": "불씨로 불·얼음·번개를 빚는 사람. 몸은 약하지만 화력이 강하다.",
	"nec": "무덤을 지키다 죽은 이와 말을 튼 사람. 뼈와 저주로 싸운다.",
	"pal": "꺼진 화로의 마지막 등불을 든 기사. 빛으로 동료를 지킨다.",
	"dru": "숲에 이름을 빌린 사람. 짐승이 되고 바람을 부른다.",
	"ass": "그늘에서 일하는 손. 덫과 발차기로 싸운다.",
	"war": "불씨와 서약을 맺은 술사. 값을 치르고 하인을 부린다.",
}
const HV := preload("res://scripts/heroview.gd")
const PLAYABLE := ["bar"]   # 순서대로 추가 (2단계 광전사부터)
const NAMES := ["카일", "로웬", "브람", "하둔", "토르빈", "가렌", "오른", "바르크", "우드렌", "헤몬"]          # 지금 고를 수 있는 직업이 남자뿐이라 남자 이름만
const SIM_MONS := ["cinder1", "zombie1", "quillrat1", "cindershaman1", "corruptrogue1", "skeleton1", "goatman1", "crowbride", "smith", "matron"]

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	get_viewport().size_changed.connect(func():
		size = get_viewport_rect().size
		if visible and page != "intro": show_page(page))
	font = load("res://fonts/Hahmlet-SemiBold.ttf")
	load_last_err()
	font_b = load("res://fonts/Hahmlet-ExtraBold.ttf")
	font_l = load("res://fonts/Hahmlet-ExtraBold.ttf")
	var th := Theme.new()
	th.default_font = font; th.default_font_size = 15
	th.set_color("font_color", "Label", Color("#e8dcc0"))
	th.set_constant("separation", "VBoxContainer", 8); th.set_constant("separation", "HBoxContainer", 10)
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme = th
	bgm = AudioStreamPlayer.new()
	var st = load("res://audio/intro.ogg")
	if st is AudioStreamOggVorbis: st.loop = true
	bgm.stream = st
	add_child(bgm)
	_vol()
	G.cfg_changed.connect(_vol)
	root = Control.new(); root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(root)
	for i in 60: embers.append(_ember(true))
	show_page("intro")

func _vol() -> void:
	bgm.volume_db = linear_to_db(maxf(.001, G.cfg.get("bgm", 7) / 10.0)) - 4

func open_menu() -> void:
	visible = true
	size = get_viewport_rect().size          # 게임 중에는 숨어 있어 크기가 0 → 버튼이 화면 밖으로 밀리던 원인
	t = 5.0; _vol()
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
	if page == "intro" and t > 4.0: show_page("main")
	queue_redraw()

# ===================================================== 배경 (화면마다 그림 자리)
func _draw() -> void:
	var R := Rect2(Vector2.ZERO, size)
	match page:
		"intro", "main":
			Art.draw(self, "title_bg", R)
			_draw_embers(.6)
			var a := 1.0 if page == "main" else clampf((t - .3) / 1.4, 0, 1)
			_draw_logo(size.y * (.34 if page == "main" else .42), a)
			if page == "intro":
				var a3 := clampf((t - 2.2) / .8, 0, 1) * (.6 + .4 * sin(t * 3))
				_txt(Vector2(size.x / 2, size.y * .84), "화면을 누르세요", 19, Color(.8, .7, .55, a3), font, 4)
				draw_rect(R, Color(0, 0, 0, 1.0 - clampf(t / .8, 0, 1)))
		"chars", "diff":
			var act := 1
			for c in G.list_chars(false):
				if c.id == sel_char: act = clampi(int(c.get("act", 1)), 1, 5); _draw_sel_bg(act); _draw_hero(c.cls, Vector2(size.x * .33, size.y * .93), size.y * .62, Color.WHITE, true, 0, c.get("eq", {})); return
			_draw_sel_bg(act)
		"create":
			_draw_camp()
		_:
			Art.draw(self, "title_bg", R)
			_draw_embers(.4)
			draw_rect(R, Color(0, 0, 0, .35))

func _draw_sel_bg(act: int) -> void:
	Art.draw(self, "select_bg_a%d" % act, Rect2(Vector2.ZERO, size))
	if not Art.has("select_bg_a%d" % act): _draw_embers(.3)
	var x0 := size.x * .42; var x1 := size.x * .6; var dk := Color(0, 0, 0, .42)               # 오른쪽 목록 자리는 서서히 어둡게
	draw_polygon(PackedVector2Array([Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, size.y), Vector2(x0, size.y)]), PackedColorArray([Color(0, 0, 0, 0), dk, dk, Color(0, 0, 0, 0)]))
	draw_rect(Rect2(x1, 0, size.x - x1, size.y), dk)

func _draw_embers(k: float) -> void:
	for e in embers:
		var p := Vector2((e.x + .02 * sin(e.w * 1.3)) * size.x, e.y * size.y)
		var a: float = e.a * clampf(e.y * 1.5, 0, 1) * k
		draw_circle(p, e.s * 1.8, Color(1, .45, .1, a * .18))
		draw_circle(p, e.s * .7, Color(1, .8, .4, a))

## 낮은 프레임(초당 8장) 불길 — 그림이 없으면 계단식으로 끊기는 임시 불꽃
func _draw_flame(id: String, base: Vector2, w: float, h: float, a := 1.0) -> void:
	var fi := int(t * 8.0) % 8
	if Art.has(id):
		if id != "title_fire": Art.draw(self, id, Rect2(base.x - w / 2, base.y - h, w, h), Color(1, 1, 1, a), fi); return
		var tx := Art.tex(id); var L := base.x - w / 2; var u0 := fi / 8.0; var u1 := (fi + 1) / 8.0       # 불길 밑동이 칼로 자른 듯 보이지 않게 아래로 갈수록 옅게
		for b in [[0.0, .55, 1.0, 1.0], [.55, 1.0, 1.0, 0.0]]:
			var c0 := Color(1, 1, 1, a * b[2]); var c1 := Color(1, 1, 1, a * b[3]); var y0: float = base.y - h + h * b[0]; var y1: float = base.y - h + h * b[1]
			draw_polygon(PackedVector2Array([Vector2(L, y0), Vector2(L + w, y0), Vector2(L + w, y1), Vector2(L, y1)]), PackedColorArray([c0, c0, c1, c1]), PackedVector2Array([Vector2(u0, b[0]), Vector2(u1, b[0]), Vector2(u1, b[1]), Vector2(u0, b[1])]), tx)
		return
	var n := 9
	for i in n:
		var k := float(i) / (n - 1)
		var hh := h * (.35 + .65 * (1.0 - absf(k - .5) * 1.6)) * (.7 + .3 * fposmod(sin(fi * 12.9898 + i * 78.233) * 43758.5453, 1.0))
		var x := base.x - w / 2 + w * k
		var pts := PackedVector2Array([Vector2(x - w / n * .7, base.y), Vector2(x, base.y - hh), Vector2(x + w / n * .7, base.y)])
		draw_colored_polygon(pts, Color(1, .35 + .25 * (1 - k * k), .05, .55 * a))
		draw_colored_polygon(PackedVector2Array([pts[0].lerp(pts[1], .1), pts[1].lerp(base, .35), pts[2].lerp(pts[1], .1)]), Color(1, .8, .35, .6 * a))

func _draw_logo(y: float, a: float) -> void:
	var w := minf(size.x * .62, size.y * 1.25)
	var h := w * 94.0 / 290.0
	_draw_flame("title_fire", Vector2(size.x / 2, y + h * .42), w * .95, h * 1.5, a * .85)
	Art.draw(self, "title_logo", Rect2(size.x / 2 - w / 2, y - h / 2, w, h), Color(1, 1, 1, a))

## 직업 그림 — 그림 자리 cls_<직업>_t0 (4방향 한 장, 0번 칸 = 남쪽 정면). 없으면 실루엣
func _draw_hero(cls: String, feet: Vector2, h: float, mod := Color.WHITE, lit := true, dir := 0, eq := {}) -> void:
	draw_set_transform(feet, 0, Vector2(1, .28)); draw_circle(Vector2.ZERO, h * .2, Color(0, 0, 0, .45 * mod.a)); draw_set_transform(Vector2.ZERO)
	if Art.has("px_%s_t0_idle" % cls):                 # 픽셀랩 도트 주인공(키 h ≈ 칸 64px 중 몸 약 48px)
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		draw_set_transform(feet); Art.draw_px(self, HV.px_base(cls, HV.armor_tier(eq), eq) + "idle", dir, 0, h * 64.0 / 48.0, mod); draw_set_transform(Vector2.ZERO)
		if lit: draw_circle(Vector2(feet.x, feet.y - h * .5), h * .55, Color(1, .6, .25, .06 * mod.a))
		return
	if Art.draw_feet(self, "cls_%s_t0_idle" % cls, feet, h, mod, 0): return
	var col := Color(CLS_COL.get(cls, "#888")).darkened(.25) * mod
	col.a = mod.a
	var hw := h * .17
	draw_rect(Rect2(feet.x - hw * .55, feet.y - h * .42, hw * .5, h * .42), col.darkened(.2))
	draw_rect(Rect2(feet.x + hw * .05, feet.y - h * .42, hw * .5, h * .42), col.darkened(.2))
	draw_rect(Rect2(feet.x - hw, feet.y - h * .72, hw * 2, h * .34), col)
	draw_circle(Vector2(feet.x, feet.y - h * .83), h * .15, col.lightened(.1))
	if lit: draw_circle(Vector2(feet.x, feet.y - h * .5), h * .55, Color(1, .6, .25, .06 * mod.a))

# ---------- 모닥불 장면 (새 캐릭터)
func _camp_fire() -> Vector2: return Vector2(size.x * .55, size.y * .84)
## 아직 못 고르는 직업은 모닥불 너머에 어두운 사람 모습으로
const SHADE := {"ama": "px_m_rogue", "ass": "px_npc3_gambler", "nec": "px_m_darkelder", "pal": "px_npc2_captain", "sor": "px_npc_healer", "dru": "px_npc_elder", "war": "px_npc2_magic"}
func _hero_pos(c: String) -> Vector2:
	if c in PLAYABLE: return Vector2(size.x * .435, size.y * .9)
	var o := CLS_ORDER.filter(func(x): return not x in PLAYABLE); var i := o.find(c)
	return Vector2(size.x * (.5 + (i - (o.size() - 1) / 2.0) * .052), size.y * (.665 + .022 * float(i % 2)))
func _hero_h(c: String) -> float: return size.y * (.36 if c in PLAYABLE else .2)

func _draw_camp() -> void:
	Art.draw(self, "create_bg" if Art.has("create_bg") else "select_bg_a1", Rect2(Vector2.ZERO, size), Color(.75, .7, .7))
	var f := _camp_fire()
	var fl := .85 + .15 * float((int(t * 8) * 7) % 5) / 4.0
	for i in 7:
		draw_set_transform(f, 0, Vector2(1, .55)); draw_circle(Vector2.ZERO, size.y * (.14 + i * .07), Color(1, .5, .15, .035 * fl))
	draw_set_transform(Vector2.ZERO)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for low in [false, true]:
		for c in CLS_ORDER:
			if c in PLAYABLE: continue
			var p := _hero_pos(c)
			if (int(roundf(p.y)) > int(size.y * .67)) != low: continue
			var m := Color(.62, .5, .42) if c == sel_cls else Color(.13, .11, .13)
			draw_set_transform(p, 0, Vector2(1, .3)); draw_circle(Vector2.ZERO, size.y * .045, Color(0, 0, 0, .5)); draw_set_transform(p)
			Art.draw_px(self, SHADE[c], _face(p, f), 0, _hero_h(c) * 64.0 / 48.0, m); draw_set_transform(Vector2.ZERO)
	_draw_flame("create_fire", f, size.y * .16, size.y * .2)
	for c in PLAYABLE: _draw_hero(c, _hero_pos(c), _hero_h(c), Color(1, .95, .85) if c == sel_cls else Color(.5, .45, .42), c == sel_cls, _face(_hero_pos(c), f) if c != sel_cls else 1)

## 화면 위 방향 → 8방향 칸(남·남동·동·북동·북·북서·서·남서): 모닥불을 바라보게
func _face(from: Vector2, to: Vector2) -> int:
	var a := atan2(to.y - from.y, to.x - from.x)
	return [2, 1, 0, 7, 6, 5, 4, 3][int(round(a / (PI / 4))) & 7]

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
	b.set_meta("label", label)
	b.pressed.connect(func(): Sfx.play("ui"); cb.call())
	return b

func _lab(s: String, sz := 15, col := Color("#e8dcc0"), wrap := false) -> Label:
	var l := Label.new(); l.text = s
	l.add_theme_font_size_override("font_size", sz); l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, .85)); l.add_theme_constant_override("outline_size", 4)
	if wrap: l.text = preload("res://scripts/panel.gd").kw(s)
	if wrap: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _panel_box(r: Rect2) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxEmpty.new(); sb.set_content_margin_all(28); pc.add_theme_stylebox_override("panel", sb)
	pc.draw.connect(func(): pc.draw_rect(Rect2(Vector2(6, 6), pc.size - Vector2(12, 12)), Color("#0b0807")); Art.draw(pc, "panel_box", Rect2(Vector2.ZERO, pc.size)))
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

## 그림 자리 버튼 (메뉴 돌 버튼)
func _mbtn(label: String, cb: Callable, w := 260.0, h := 52.0, fs := 19, slot := "btn_menu") -> Button:
	var b := Button.new(); b.flat = true; b.custom_minimum_size = Vector2(w, h); b.focus_mode = Control.FOCUS_ALL
	b.set_meta("label", label)
	b.pressed.connect(func(): Sfx.play("ui"); cb.call())
	for sg in ["focus_entered", "focus_exited", "mouse_entered", "mouse_exited", "button_down", "button_up"]: b.connect(sg, b.queue_redraw)
	b.draw.connect(func():
		var hot := (b.has_focus() and G.has_meta("pad")) or b.is_pressed()
		var m := Color(.45, .42, .4) if b.disabled else (Color(1.7, 1.35, 1.1) if hot else Color(1.25, 1.1, 1.0))
		Art.draw(b, slot, Rect2(Vector2.ZERO, b.size), m)
		var c := Color("#5a5040") if b.disabled else (Color("#ffe2a8") if hot else Color("#e8d0a0"))
		var tw := font_b.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var pos := Vector2((b.size.x - tw) / 2, b.size.y / 2 + fs * .36 + (2 if b.button_pressed else 0))
		b.draw_string_outline(font_b, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, .85))
		b.draw_string(font_b, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c))
	return b

func _art_box(r: Rect2, slot := "panel_box") -> Control:
	var c := Control.new(); c.position = r.position; c.size = r.size; c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func(): Art.draw(c, slot, Rect2(Vector2.ZERO, c.size)))
	root.add_child(c)
	return c

# ---------- 타이틀: 로고 + 시작·설정·나가기
func _p_main() -> void:
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8)
	v.position = Vector2(size.x / 2 - 130, size.y * .56); v.size = Vector2(260, size.y * .42)
	root.add_child(v)
	v.add_child(_mbtn("시작", func(): show_page("chars"), 260, 54, 23))
	v.add_child(_mbtn("설정", func(): show_page("options"), 260, 48, 19))
	v.add_child(_mbtn("나가기", func(): get_tree().quit(), 260, 48, 19))
	var sb := Button.new(); sb.flat = true; sb.text = "시험장"; sb.add_theme_font_size_override("font_size", 13)
	sb.add_theme_color_override("font_color", Color("#8a7a62")); sb.position = Vector2(size.x - 84, size.y - 42); sb.custom_minimum_size = Vector2(70, 34)
	sb.pressed.connect(func(): show_page("sandbox")); root.add_child(sb)
	_focus_first(v)

# ---------- 캐릭터 선택 (레저렉션식: 왼쪽 큰 캐릭터, 오른쪽 목록)
func _p_chars() -> void:
	var list := G.list_chars(false)
	if sel_char == "" or not list.any(func(c): return c.id == sel_char):
		sel_char = list[0].id if list.size() else ""
	var W := size.x; var H := size.y
	var cur: Dictionary = {}
	for c in list:
		if c.id == sel_char: cur = c
	if cur.size():
		var nm := _lab(cur.name, 30, Color("#f3c98a")); nm.position = Vector2(W * .04, H * .05); root.add_child(nm)
		var sub := _lab("%s · 레벨 %d · %s" % [DB.class_name_ko(cur.cls), cur.lvl, DB.DIFF_NAME[cur.dmax]], 16, Color("#d8ccb0")); sub.position = Vector2(W * .04, H * .05 + 42); root.add_child(sub)
	var lx := W * .55; var lw := W * .42
	var tl := _lab("캐릭터 선택", 20, Color("#c8a870")); tl.position = Vector2(lx, H * .04); root.add_child(tl)
	var sc := ScrollContainer.new(); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.position = Vector2(lx, H * .04 + 34); sc.size = Vector2(lw, H * .7 - 34); root.add_child(sc)
	var g := VBoxContainer.new(); g.size_flags_horizontal = Control.SIZE_EXPAND_FILL; g.add_theme_constant_override("separation", 6); sc.add_child(g)
	if list.is_empty():
		g.add_child(_lab("저장된 캐릭터가 없습니다.\n'새 캐릭터'를 눌러 만드세요.", 16, Color("#a89878")))
	for c in list: g.add_child(_char_card(c, lw - 12))
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 8)
	hb.position = Vector2(lx, H * .8); hb.size = Vector2(lw, 52); root.add_child(hb)
	var bw := (lw - 24) / 4.0
	var ok := _mbtn("시작", func(): show_page("diff"), bw, 50, 18); ok.disabled = cur.is_empty(); hb.add_child(ok)
	hb.add_child(_mbtn("새 캐릭터", func(): sel_cls = "bar"; new_name = ""; show_page("create"), bw, 50, 16))
	var del := _mbtn("삭제", func(): _confirm_delete(cur), bw, 50, 16); del.disabled = cur.is_empty(); hb.add_child(del)
	hb.add_child(_mbtn("뒤로", func(): show_page("main"), bw, 50, 16))
	_focus_first(hb if cur.size() else g)

func _char_card(c: Dictionary, w: float) -> Control:
	var b := Button.new(); b.flat = true; b.custom_minimum_size = Vector2(w, 70); b.focus_mode = Control.FOCUS_ALL
	var id: String = c.id
	b.pressed.connect(func():
		if sel_char == id: show_page("diff")
		else: sel_char = id; Sfx.play("ui"); show_page("chars"))
	b.focus_entered.connect(func(): b.queue_redraw()); b.focus_exited.connect(func(): b.queue_redraw())
	b.draw.connect(func():
		var on := sel_char == id
		Art.draw(b, "select_slot", Rect2(Vector2.ZERO, b.size), Color(1.2, 1.08, .9) if on else (Color.WHITE if b.has_focus() else Color(.75, .72, .7)))
		if on: b.draw_rect(Rect2(Vector2.ZERO, b.size).grow(-2), Color("#e0b060"), false, 2.0)
		_emblem(b, Vector2(36, b.size.y / 2), 22, c.cls)
		b.draw_string(font_b, Vector2(70, 30), c.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#f0c27a"))
		b.draw_string(font, Vector2(70, 53), "%s  레벨 %d" % [DB.class_name_ko(c.cls), c.lvl], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#d8ccb0"))
		var dn: String = DB.DIFF_NAME[c.dmax]
		b.draw_string(font, Vector2(b.size.x - 14 - font.get_string_size(dn, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x, 53), dn, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#a89878")))
	return b

const CLS_COL := {"bar": "#b0603a", "ama": "#8aa04a", "sor": "#4a7ad0", "nec": "#7a8a6a", "pal": "#d0b050", "dru": "#5a9a5a", "ass": "#8a5ab0", "war": "#a03a6a"}
func _emblem(ci: CanvasItem, c: Vector2, r: float, cls: String) -> void:
	ci.draw_circle(c, r, Color(.045, .035, .03))
	if Art.has("px_%s_t1_idle" % cls):                # 도트 얼굴
		var t := Art.px_frame("px_%s_t1_idle" % cls, 0, 0) as AtlasTexture; var s := r * 1.5
		ci.draw_texture_rect_region(t.atlas, Rect2(c - Vector2(s, s) / 2, Vector2(s, s)), Rect2(t.region.position + Vector2(t.region.size.x / 2 - 15, 5), Vector2(30, 30)))
	else:
		var ch := DB.class_name_ko(cls).left(1); var w := font_b.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, int(r)).x
		ci.draw_string(font_b, c + Vector2(-w / 2, r * .36), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, int(r), Color(CLS_COL.get(cls, "#888")).lightened(.35))
	Art.icon(ci, "ring_skill", c, r * 2.5)

func _confirm_delete(c: Dictionary) -> void:
	if c.is_empty(): return
	_clear()
	var bx := Rect2(size.x / 2 - 240, size.y * .24, 480, 230)
	_art_box(bx)
	var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.position = bx.position + Vector2(20, 20); v.size = bx.size - Vector2(40, 40); root.add_child(v)
	var l := _lab("'%s' 캐릭터를 삭제할까요?\n삭제하면 되돌릴 수 없습니다." % c.name, 18, Color("#e8c890")); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l)
	var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(h)
	h.add_child(_mbtn("삭제", func(): G.delete_char(c.id); sel_char = ""; show_page("chars"), 170, 48))
	h.add_child(_mbtn("취소", func(): show_page("chars"), 170, 48))
	_focus_first(h)

# ---------- 새 캐릭터: 모닥불 둘레 벤치, 누르면 앞으로 딱 옮겨지고 밝아짐
func _p_create() -> void:
	var W := size.x; var H := size.y
	for c in CLS_ORDER:
		var p := _hero_pos(c)
		var hh := _hero_h(c)
		var b := Button.new(); b.flat = true; b.focus_mode = Control.FOCUS_ALL
		b.position = Vector2(p.x - hh * .25, p.y - hh); b.size = Vector2(hh * .5, hh)
		var cc: String = c
		b.pressed.connect(func():
			if sel_cls != cc: sel_cls = cc; Sfx.play("ui"); show_page("create"))
		b.draw.connect(func(): if b.has_focus(): b.draw_rect(Rect2(Vector2.ZERO, b.size), Color(1, .8, .4, .5), false, 1.0))
		b.focus_entered.connect(b.queue_redraw); b.focus_exited.connect(b.queue_redraw)
		root.add_child(b)
	var tl := _lab("직업 선택", 24, Color("#f0c27a")); tl.size.x = W; tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; tl.position = Vector2(0, 10); root.add_child(tl)
	# 왼쪽 아래: 직업 설명
	var ib := Rect2(W * .015, H * .56, W * .31, H * .43)
	_art_box(ib)
	var info := VBoxContainer.new(); info.position = ib.position + Vector2(28, 22); info.size = ib.size - Vector2(56, 44); root.add_child(info)
	var cr := DB.char_row(sel_cls)
	info.add_child(_lab(DB.class_name_ko(sel_cls) + ("" if sel_cls in PLAYABLE else "  (준비 중)"), 20, Color("#f0c27a")))
	info.add_child(_lab(CLS_DESC.get(sel_cls, ""), 15, Color("#d8ccb0"), true))
	info.add_child(_lab("힘 %d · 날램 %d · 체력 %d · 슬기 %d" % [int(cr.get("str", 0)), int(cr.get("dex", 0)), int(cr.get("vit", 0)), int(cr.get("int", 0))], 14, Color("#a89878"), true))
	# 오른쪽 아래: 이름 + 만들기
	var nb := Rect2(W * .675, H * .56, W * .31, H * .43)
	_art_box(nb)
	var right := VBoxContainer.new(); right.position = nb.position + Vector2(28, 20); right.size = nb.size - Vector2(56, 40); root.add_child(right)
	right.add_child(_lab("이름", 14, Color("#a89878")))
	var le := LineEdit.new(); le.custom_minimum_size = Vector2(nb.size.x - 56, 38); le.max_length = 12
	le.placeholder_text = "이름을 입력하세요"
	if new_name == "": new_name = NAMES[randi() % NAMES.size()]
	le.text = new_name
	le.add_theme_font_size_override("font_size", 17)
	le.text_changed.connect(func(s): new_name = s.strip_edges())
	right.add_child(le)
	var hb := HBoxContainer.new(); right.add_child(hb)
	var bw := (nb.size.x - 66) / 2.0
	var ok := _mbtn("만들기", func(): _create(), bw, 46, 17); ok.disabled = not sel_cls in PLAYABLE; hb.add_child(ok)
	hb.add_child(_mbtn("취소", func(): show_page("chars"), bw, 46, 16))
	_focus_first(hb)

var _making := false
func _create() -> void:
	if _making: return                      # 두 번 눌러도 이야기가 겹치지 않게
	_making = true
	var n := new_name.strip_edges()
	if n == "": n = NAMES[randi() % NAMES.size()]
	if G.name_taken(n): n = n + str(randi() % 90 + 10)
	sel_diff = 0
	var st := preload("res://scripts/pxstory.gd").new(); add_child(st)          # 시작 이야기 → 게임
	create_tween().tween_property(bgm, "volume_db", -60.0, .8)
	st.done.connect(func(): _making = false; st.queue_free(); _launch(func(): G.start_new(n, sel_cls, 0, false, 1)))

# ---------- 난이도 (캐릭터 선택 화면 위에 뜨는 창)
func _p_diff() -> void:
	var sandbox := sel_char.begins_with("s")
	var dmax := 2
	var nm := ""
	for c in G.list_chars(sandbox):
		if c.id == sel_char: dmax = 2 if sandbox else c.dmax; nm = c.name
	var bx := Rect2(size.x * .55, size.y * .03, size.x * .42, size.y * .94)
	_art_box(bx)
	var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.position = bx.position + Vector2(24, 20); v.size = bx.size - Vector2(48, 40); root.add_child(v)
	var tl := _lab(nm, 22, Color("#f0c27a")); tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(tl)
	var sub := _lab("난이도를 고르세요", 15, Color("#a89878")); sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(sub)
	var bw := bx.size.x - 48
	for d in 3:
		var dd := d
		var b := _mbtn(DB.DIFF_NAME[d], func(): _launch(func(): G.start_slot(sel_char, dd)), bw, 52, 19)
		b.disabled = d > dmax
		v.add_child(b)
		if d > dmax:
			var lk := _lab("잠김 · %s 최종 보스를 쓰러뜨리면 열립니다" % DB.DIFF_NAME[d - 1], 12, Color("#7a6a52")); lk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(lk)
	v.add_child(_mbtn("뒤로", func(): show_page("sandbox" if sandbox else "chars"), bw, 44, 15))
	_focus_first(v)

func _launch(start_fn: Callable) -> void:
	_crumb("게임 시작 중 (%s)" % sel_char)
	_clear()
	var tw := create_tween()
	tw.tween_property(bgm, "volume_db", -40.0, .8)
	tw.tween_callback(func(): bgm.stop(); _vol())
	visible = false
	start_fn.call()
	started.emit()
	_crumb("시작 완료, 첫 화면 그리는 중")
	_crumb_frames()
	get_tree().create_timer(5.0).timeout.connect(func(): _crumb("ok"))

func _crumb_frames() -> void:
	var w = get_tree().get_first_node_in_group("world")
	if w == null or w.floor_layer == null: return
	for i in w.STAGES.size():
		w.set_stage(i)
		_crumb("첫 화면 그리는 중: %d단계 %s" % [i + 1, w.STAGES[i]])
		for k in 2: await RenderingServer.frame_post_draw
	_crumb("첫 화면 완료, 게임 진행 중")

# ---------- 오류 기록: 폰에서 튕기면 다음 실행 때 원인을 볼 수 있게
var last_err := ""
func _crumb(t: String) -> void:
	var f := FileAccess.open("user://crumb.txt", FileAccess.WRITE)
	if f: f.store_string(t); f.close()
func load_last_err() -> void:
	var lines := PackedStringArray()
	var c := FileAccess.get_file_as_string("user://crumb.txt")
	var crumb_bad := c != "" and c != "ok"
	if crumb_bad: lines.append("[지난 실행이 여기서 멈춤] " + c)
	var d := DirAccess.open("user://logs")
	if d:
		var fs := Array(d.get_files()).filter(func(n): return n.begins_with("godot") and n != "godot.log")
		fs.sort()
		if fs.size():
			var txt := ""
			var lf := FileAccess.open("user://logs/" + fs[-1], FileAccess.READ)      # 끝부분만: 예전 버전이 불려 놓은 큰 기록도 가볍게
			if lf: lf.seek(maxi(0, lf.get_length() - 200000)); txt = lf.get_buffer(200000).get_string_from_utf8(); lf.close()
			for n in fs:                                                            # 1MB 넘는 옛 기록은 지움
				var bf := FileAccess.open("user://logs/" + n, FileAccess.READ)
				if bf == null: continue
				var big := bf.get_length() > 1000000; bf.close()
				if big: d.remove(n)
			var keep := 0
			for l in txt.split("\n"):
				if l.begins_with("LASTERR"): continue                                  # 지난 기록을 다시 기록하지 않음(켤 때마다 두 배로 커졌음)
				l = l.left(400)
				if "SCRIPT ERROR" in l or "ERROR:" in l or "crash" in l.to_lower() or "signal" in l.to_lower(): keep = 3
				if keep > 0: lines.append(l); keep -= 1
	last_err = "\n".join(lines.slice(maxi(0, lines.size() - 60)))
	if crumb_bad:                                    # 게임을 여는 중에 멈췄으면: 안전 모드 + 안드로이드가 남긴 종료 이유
		G.cfg.safe = 1; G.save_cfg()
		last_err += "\n[안전 모드로 전환: 조명·고화질·원근 끔]"
	if last_err != "": print("LASTERR0 ", last_err.replace("\n", " | "))
	var ex := _android_exit()
	if ex != "" and (crumb_bad or last_err != ""): last_err += "\n" + ex
	last_err += "\n[기기] %s · %s · 화면 %s · 버전 %s" % [OS.get_model_name(), RenderingServer.get_video_adapter_name(), str(DisplayServer.window_get_size()), OS.get_version()] if last_err != "" else ""
	if last_err != "": print("LASTERR ", last_err.replace("\n", " | "))

## 안드로이드가 기억하는 최근 종료 이유 (메모리 부족 · 네이티브 충돌 · 멈춤 등)
const EXIT_WHY := {1: "앱이 스스로 종료", 2: "신호로 종료", 3: "메모리 부족", 4: "자바 충돌", 5: "네이티브 충돌", 6: "응답 없음(ANR)", 9: "자원 과다 사용", 10: "사용자가 종료", 13: "기타"}
func _android_exit() -> String:
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"): return ""
	var ctx = Engine.get_singleton("AndroidRuntime").getApplicationContext()
	if ctx == null: return ""
	var am = ctx.getSystemService("activity")
	if am == null: return ""
	var list = am.getHistoricalProcessExitReasons(ctx.getPackageName(), 0, 3)
	if list == null: return ""
	var r := PackedStringArray()
	for i in int(list.size()):
		var e = list.get(i)
		var why := int(e.getReason())
		r.append("[종료 %d] %s (%d) 상태 %s · 메모리 %dMB · %s" % [i + 1, EXIT_WHY.get(why, "알 수 없음"), why, str(e.getStatus()), int(e.getRss()) / 1024, str(e.getDescription())])
		if why == 5 or why == 6:
			var st = e.getTraceInputStream()
			if st != null:
				var b = st.readAllBytes()
				if b is PackedByteArray: r.append(_readable(b))
	return "\n".join(r)
## 충돌 기록(이진)에서 읽을 수 있는 글자만: 앞부분(중단 메시지) + 그래픽 스레드가 지나온 자리
func _readable(b: PackedByteArray) -> String:
	var strs := PackedStringArray(); var pos := PackedInt32Array(); var w := PackedByteArray()
	for i in mini(b.size(), 400000):
		var c := b[i]
		if c >= 32 and c < 127: w.append(c)
		elif w.size() > 0:
			if w.size() >= 5: strs.append(w.get_string_from_ascii().left(220)); pos.append(i)
			w.clear()
	var out := PackedStringArray(["-- 앞부분"])
	for i in strs.size():
		if pos[i] > 6000 or out.size() > 30: break
		if strs[i].length() >= 8: out.append(strs[i])
	for i in strs.size():
		if not strs[i].contains("GLThread") or pos[i] < 1500: continue
		out.append("-- 그래픽 스레드")
		for j in range(i, mini(strs.size(), i + 70)):
			var t := strs[j]
			if "/" in t: t = t.get_file()
			if out[-1] != t: out.append(t)
		break
	return "\n".join(out)
func _p_errlog() -> void:
	var box := _panel_box(Rect2(40, 30, size.x - 80, size.y - 60))
	var v := VBoxContainer.new(); box.add_child(v)
	v.add_child(_lab("지난번 오류 기록 — 복사해서 Claude에게 보내 주세요", 18, Color("#f0c27a")))
	var te := TextEdit.new(); te.text = last_err if last_err != "" else "기록된 오류가 없어요."; te.editable = false
	te.custom_minimum_size = Vector2(size.x - 120, size.y - 220); te.add_theme_font_size_override("font_size", 12); v.add_child(te)
	var h := HBoxContainer.new(); v.add_child(h)
	h.add_child(_mbtn("복사", func(): DisplayServer.clipboard_set(last_err), 200, 46, 16))
	h.add_child(_mbtn("지우기", func(): last_err = ""; _crumb("ok"); show_page("options"), 200, 46, 16))
	h.add_child(_mbtn("뒤로", func(): show_page("options"), 200, 46, 16))

# ---------- 옵션
func _p_options() -> void:
	var P := preload("res://scripts/panel.gd")
	var W := minf(size.x - 80, 720.0)
	var box := _panel_box(Rect2((size.x - W) / 2, 14, W, size.y - 28))
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); box.add_child(v)
	var tl := _lab("설정", 24, Color("#f0c27a")); tl.add_theme_font_override("font", font_b); tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(tl)
	for r in [["bgm", "배경 음악"], ["sfx", "효과음"], ["vo", "인물 목소리"]]:
		var h := HBoxContainer.new(); v.add_child(h)
		var l := _lab(r[1], 17); l.custom_minimum_size.x = 130; h.add_child(l)
		var s := HSlider.new(); s.min_value = 0; s.max_value = 10; s.step = 1; s.value = G.cfg.get(r[0], 7); s.custom_minimum_size = Vector2(200, 34); s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.focus_mode = Control.FOCUS_ALL
		P.skin_slider(s); h.add_child(s)
		var vl := _lab(str(int(s.value)), 17, Color("#f0c27a")); vl.custom_minimum_size.x = 34; vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; h.add_child(vl)
		var key: String = r[0]
		s.value_changed.connect(func(x): G.cfg[key] = int(x); G.save_cfg(); vl.text = str(int(x)); if key == "sfx": Sfx.play("ui"))
	var gc := GridContainer.new(); gc.columns = 2; gc.add_theme_constant_override("h_separation", 34); gc.add_theme_constant_override("v_separation", 10); v.add_child(gc)
	for r in [["persp", "원근감", "먼 곳이 작게 보임"], ["shadow", "그림자와 조명", "불빛 따라 움직임"], ["hq", "고화질", "끄면 발열이 줄어듦"], ["safe", "안전 모드", "튕길 때 켜세요"], ["fps", "프레임 표시", "지역 이름 아래 숫자"]]:
		var h := HBoxContainer.new(); h.size_flags_horizontal = Control.SIZE_EXPAND_FILL; gc.add_child(h)
		var iv := VBoxContainer.new(); iv.add_theme_constant_override("separation", 0); iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(iv)
		iv.add_child(_lab(r[1], 17)); iv.add_child(_lab(r[2], 13, Color("#b5a486")))
		var key: String = r[0]; var on: bool = int(G.cfg.get(key, 0 if key in ["safe", "fps"] else 1)) == 1
		h.add_child(P.toggle(on, func(): G.cfg[key] = 0 if on else 1; G.save_cfg(); show_page("options")))
	var sp := Control.new(); sp.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(sp)
	var hb := HBoxContainer.new(); hb.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(hb)
	hb.add_child(_mbtn("뒤로", func(): show_page("main"), 220, 48, 18))
	hb.add_child(_mbtn("오류 기록 보기" + (" (있음)" if last_err != "" else ""), func(): show_page("errlog"), 250, 48, 16))
	_focus_first(hb)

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

# ---------- 드랍 시뮬레이터: 원칙 트레저 클래스 그대로 N마리 처치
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
			if it.code == "gld": gold += int(it.gold); cnt["금화"] = cnt.get("금화", 0) + 1; continue
			var k: String = {"low": "하급", "normal": "첫 불씨", "superior": "상급", "magic": "매직", "rare": "희귀", "set": "세트", "unique": "유품"}.get(it.q, it.q)
			if DB.base_kind(it.code) == "m" and it.q == "normal":
				k = "물약·기타" if not DB.is_type(it.code, "rune") and not DB.is_type(it.code, "gem") else ("룬" if DB.is_type(it.code, "rune") else "보석")
			cnt[k] = cnt.get(k, 0) + 1
			if it.q in ["unique", "set", "rare"] or DB.is_type(it.code, "rune"):
				if notable.size() < 40: it.id = true; notable.append(it)
	var res := []
	res.append("[b]%s[/b]  %s · 레벨 %d · 생명력 %d-%d · 피해 %d-%d · 이동 %d야드/초" % [DB.mon_name(sim.mon), DB.DIFF_NAME[sim.diff], lv, st.hp[0], st.hp[1], st.d1[0], st.d1[1], st.vel])
	res.append("트레저 클래스: %s" % DB.tc_upgrade(DB.mon_tc(sim.mon, sim.diff, 0), lv))
	res.append("")
	res.append("[b]%d마리 처치 결과[/b]  (금화 합계 %d)" % [sim.n, gold])
	var keys := cnt.keys(); keys.sort_custom(func(a, b): return cnt[a] > cnt[b])
	for k in keys: res.append("  %s: %d개  (마리당 %.3f%%)" % [k, cnt[k], 100.0 * cnt[k] / sim.n])
	res.append("")
	res.append("[b]눈에 띄는 드랍[/b]")
	for it in notable:
		var ln := DB.item_lines(it, 30)
		res.append("[color=%s]%s[/color]  [color=#8a7a62]%s[/color]" % [ln[0][1], ln[0][0], ", ".join(ln.slice(1).filter(func(x): return x[1] == "#6f86ff").map(func(x): return x[0]).slice(0, 3))])
	sim.res = res
	show_page("sim")
