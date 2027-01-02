extends Control
## All full-screen windows: 가방/능력치/기술/임무/상점/보관함/대장장이/용병/재련함/길목석/설정,
## plus the item tooltip with its actions. Everything is rebuilt by render() after each change.

signal closed
var page := ""
var font: Font
var font_b: Font
var frame := Rect2()
var body: Control
var tip: Control = null
var cube_sel := {}
var c := 40.0           # inventory cell size

const MORDER := ["allskill","ed","maxd","fdmg","ar","ias","leech","edef","blk","str","dex","vit","life","mana","regen","fr","allres","fres","cres","lres","mf"]
const TITLES := {"inv":"가방","shop":"재지기 나린","stash":"보관함","smith":"땜장이 마로","merc":"밤파수 도하","char":"능력치","skills":"기술 · 잿불 투사",
	"quest":"임무","wp":"길목석","cfg":"설정","gamble":"떠돌이 상인 게른","sage":"화로지기 오벤","pig":"쇠 먹는 돼지"}
const DOLL := {"helm":[4,1,2,2,"투구"],"amulet":[6,2,1,1,"목"],"weapon":[1,2,2,4,"무기"],"armor":[4,3,2,3,"갑옷"],"shield":[7,2,2,4,"방패"],
	"ring1":[3,6,1,1,"반지"],"belt":[4,6,2,1,"허리"],"ring2":[6,6,1,1,"반지"],"gloves":[1,6,2,2,"장갑"],"boots":[7,6,2,2,"장화"]}

static func mt(k: String, v) -> String:
	match k:
		"ed": return "피해 +%d%%" % v
		"maxd": return "최대 피해 +%d" % v
		"ar": return "명중률 +%d" % v
		"edef": return "방어력 +%d%%" % v
		"allres": return "모든 저항 +%d%%" % v
		"mana": return "마나 +%d" % v
		"mf": return "마법 아이템 발견 확률 +%d%%" % v
		"fdmg": return "불 피해 %d-%d 추가" % [ceili(v/2.0), v]
		"str": return "힘 +%d" % v
		"dex": return "날램 +%d" % v
		"vit": return "체력 +%d" % v
		"life": return "생명력 +%d" % v
		"leech": return "타격 시 생명력 %d%% 흡수" % v
		"ias": return "공격 속도 +%d%%" % v
		"fr": return "이동 속도 +%d%%" % v
		"fres": return "불 저항 +%d%%" % v
		"cres": return "추위 저항 +%d%%" % v
		"lres": return "번개 저항 +%d%%" % v
		"regen": return "생명력 재생 +%d" % v
		"blk": return "막기 확률 +%d%%" % v
		"allskill": return "모든 기술 레벨 +%d" % v
	return k

static func sk_desc(i: int, l: int) -> String:
	return "\n".join(G.sks.desc(i, l))

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	font = load("res://fonts/Hahmlet-SemiBold.ttf"); font_b = load("res://fonts/Hahmlet-ExtraBold.ttf")
	var th := Theme.new()
	th.default_font = font; th.default_font_size = 14
	th.set_color("font_color", "Label", Color("#e8dcc0"))
	th.set_color("default_color", "RichTextLabel", Color("#e8dcc0"))
	th.set_font("normal_font", "RichTextLabel", font); th.set_font("bold_font", "RichTextLabel", font_b)
	th.set_constant("separation", "VBoxContainer", 6); th.set_constant("separation", "HBoxContainer", 8)
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme = th
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed and tip != null: _close_tip(); render())
	get_viewport().size_changed.connect(func(): if visible: _close_tip(); render())
	for a in [["ui_cancel", JOY_BUTTON_B], ["ui_accept", JOY_BUTTON_A]]:
		var e := InputEventJoypadButton.new(); e.button_index = a[1]
		if not InputMap.action_has_event(a[0], e): InputMap.action_add_event(a[0], e)

func open(k: String) -> void:
	pig_say = ""
	if k == "quest":                       # 끝낸 임무 말고 지금 하는 임무부터 보여 줌
		q_act = int(G.P.get("act", 1)); var QL: Array = G.act_quests(q_act); sel_quest = 0
		for i in QL.size():
			if int(G.P.q.get(QL[i].k, 0)) in [1, 2]: sel_quest = i; break
	page = k; left_tab = "npc"; vtab = "g" if k == "gamble" else "w"; visible = true; G.paused = true; cube_sel.clear(); _close_tip()
	render()

func close() -> void:
	visible = false; page = ""; G.paused = false; _close_tip(); G.save_game(); closed.emit()

func _unhandled_input(ev: InputEvent) -> void:
	if not visible: return
	if ev.is_action_pressed("ui_cancel"):
		if tip != null: _close_tip(); render()
		else: close()
		get_viewport().set_input_as_handled()

# ===================== frame =====================
## Fixed layout (D2 style): tab strip always in the same place at the top, two equal panes (left | right)
## filling the whole frame, content centred vertically inside each pane.
const TABS := [["inv","가방"],["char","능력치"],["skills","기술"],["quest","임무"],["cfg","설정"]]
const ITEM_PAGES := ["inv", "shop", "stash", "smith", "merc", "gamble", "sage", "magic", "pig"]
const NPC_TAB := {"pig":"돼지","magic":"마법상","shop":"상인","stash":"보관함","smith":"땜장이","merc":"길동무","wp":"길목석","gamble":"도박","sage":"화로지기"}
var inv_tab := "bag"      # 가방 위 탭: bag 10×8 | charm 10×4 | cube 3×4 (큐브를 주운 뒤에만)
var paneL := Rect2()
var paneR := Rect2()
var tab_nodes: Array = []
var sel_skill := 0
var sel_quest := 0

func _layout() -> void:
	size = get_viewport_rect().size
	frame = Rect2(-4, -4, size.x + 8, size.y + 8)
	var top := 64.0; var x0 := 24.0; var inner := size.x - x0 * 2; var ph := size.y - 24 - top
	if page in ITEM_PAGES:                    # 가방 칸을 화면 높이에 꽉 채우고, 남은 폭을 왼쪽에
		c = floorf((ph - 48) / G.INV.y)
		if page in ["shop", "smith", "gamble", "stash", "magic", "pig"]: c = minf(c, floorf((inner * .47 - 24) / G.INV.x))
		var rw: float = c * G.INV.x + 22
		paneL = Rect2(x0, top, inner - rw - 8, ph); paneR = Rect2(paneL.end.x + 8, top, rw, ph)
	else:
		var lw := (inner - 8) * float({"char": .46, "skills": .5, "quest": .56, "wp": .62, "cfg": .5}.get(page, .5))
		paneL = Rect2(x0, top, lw, ph); paneR = Rect2(x0 + lw + 8, top, inner - lw - 8, ph)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0c0908"))
	Art.draw(self, "win_pane", Rect2(Vector2.ZERO, size), Color(.8, .72, .68))
	for r in [paneL, paneR]: _well(self, r)
	Art.draw(self, "win_frame", frame, Color(.78, .74, .74))
	if G.P.size() > 0:
		var gx := size.x - 92.0
		var gs := _num(int(G.P.gold)); var w := font_b.get_string_size(gs, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		_str(Vector2(gx, 48), gs, 16, Color("#f0cf7a"), false, font_b, true)
		Art.icon(self, "ico_gold", Vector2(gx - w - 18, 42), 26)

## 창 안쪽의 파인 자리

func _str(p: Vector2, s: String, sz: int, col: Color, center := true, f: Font = null, right := false) -> void:
	var fo: Font = f if f else font
	var w := fo.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	var x := p.x - (w/2 if center else (w if right else 0.0))
	draw_string_outline(fo, Vector2(x, p.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 4, Color(0, 0, 0, .85))
	draw_string(fo, Vector2(x, p.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)

# ===================== build helpers =====================
func lab(t: String, sz := 14, col := Color("#e8dcc0")) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_size_override("font_size", sz); l.add_theme_color_override("font_color", col)
	return l
func dim(t: String) -> Label: return lab(t, 13, Color("#b5a486"))

## 한글이 낱말 중간에서 줄이 끊기지 않게 글자 사이를 붙여 둠
static func kw(t: String) -> String:
	var o := ""
	for i in t.length():
		o += t[i]
		if i + 1 < t.length() and t.unicode_at(i) > 0x20 and t.unicode_at(i + 1) > 0x20 and (t.unicode_at(i) >= 0xAC00 or t.unicode_at(i + 1) >= 0xAC00): o += "\u2060"
	return o
func ctext(t: String, sz := 14, col := Color("#e8dcc0")) -> Label:
	var l := lab(kw(t), sz, col); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l
func cdim(t: String) -> Label: return ctext(t, 13, Color("#b5a486"))

func head(t: String) -> Label:
	var l := lab(t, 19, Color("#f0c27a")); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", font_b)
	return l

func btn(t: String, cb: Callable, pri := false, h := 34.0, w := 0.0) -> UBtn:
	var b := UBtn.new(t, pri, h)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if w > 0: b.custom_minimum_size.x = w; b.pad = 52
	b.maxw = (w if w > 0 else minf(paneL.size.x, paneR.size.x) - 40)
	b.pressed.connect(func():
		if _dragged: return       # 끌어서 스크롤한 손가락이 버튼 위에서 떨어진 경우
		Sfx.play("ui"); cb.call())
	return b
func kv(a: String, b: String, sz := 14) -> Control:
	var h := HBoxContainer.new(); h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l1 := lab(a, sz, Color("#b5a486")); l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l1); var l2 := lab(b, sz, Color("#f4ead2")); l2.autowrap_mode = TextServer.AUTOWRAP_OFF; h.add_child(l2)
	h.draw.connect(func(): h.draw_rect(Rect2(0, h.size.y + 2, h.size.x, 1), Color(1, .8, .5, .08)))
	return h

func vbox() -> VBoxContainer: return VBoxContainer.new()
## 원칙식 작은 탭 줄: 붙어 있는 좁은 탭, 칸이 모자라면 손가락으로 옆으로 밀어 넘김
func tabstrip(items: Array, cur: String, cb: Callable, fs := 14) -> Control:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 3); h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for it in items:
		var k: String = str(it[0])
		var t := UTile.new(str(it[1]), k == cur, "tab"); t.fsize = fs; t.custom_minimum_size.y = 32; t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if it.size() > 2: t.disabled = not it[2]
		t.pressed.connect(func():
			if _dragged or k == cur: return
			Sfx.play("ui"); cb.call(k))
		h.add_child(t)
	return h

func hbox() -> HBoxContainer: return HBoxContainer.new()
## 버튼 줄: 칸이 모자라면 다음 줄로 넘어감 (가로로 화면을 넘지 않게)
func flow() -> HFlowContainer:
	var f := HFlowContainer.new(); f.alignment = FlowContainer.ALIGNMENT_CENTER
	f.add_theme_constant_override("h_separation", 6); f.add_theme_constant_override("v_separation", 6)
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return f
func center(n: Control) -> CenterContainer:
	var cc := CenterContainer.new(); cc.add_child(n); return cc

## a pane = scroll area exactly covering paneL/paneR; its VBox fills the height and centres content
func _pane(r: Rect2) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.position = r.position + Vector2(14, 10); sc.size = r.size - Vector2(28, 20)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# 원칙풍 청동 스크롤 바 (얇은 홈 + 금빛 손잡이)
	var vs := sc.get_v_scroll_bar()
	var tr := StyleBoxFlat.new(); tr.bg_color = Color(0, 0, 0, .45); tr.border_color = Color("#3a2c1c"); tr.set_border_width_all(1); tr.set_corner_radius_all(4); tr.content_margin_left = 6; tr.content_margin_right = 6
	var gr := StyleBoxFlat.new(); gr.bg_color = Color("#8a6a3c"); gr.border_color = Color("#d8b070"); gr.set_border_width_all(1); gr.set_corner_radius_all(4)
	var gh := gr.duplicate(); gh.bg_color = Color("#b08a4c")
	vs.add_theme_stylebox_override("scroll", tr); vs.add_theme_stylebox_override("grabber", gr)
	vs.add_theme_stylebox_override("grabber_highlight", gh); vs.add_theme_stylebox_override("grabber_pressed", gh)
	vs.custom_minimum_size.x = 12
	scrolls.append(sc)
	body.add_child(sc)
	var v := vbox(); v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.custom_minimum_size = Vector2(sc.size.x - 20, sc.size.y); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL      # 스크롤 바 자리만큼 비움
	v.add_theme_constant_override("separation", 8)
	sc.add_child(v)
	return v

## 터치로 끌어 스크롤 (버튼·아이템 위에서 시작해도 됨). 12px 넘게 끌면 그 손가락의 누름은 취소
var scrolls: Array = []
var _drag_sc: ScrollContainer = null
var _drag_y := 0.0
var _drag_from := 0.0
var _dragged := false
func _input(ev: InputEvent) -> void:
	if not visible: return
	if (ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT) or ev is InputEventScreenTouch:
		if ev.pressed:
			_dragged = false; _drag_sc = null
			if tip != null: return
			for sc in scrolls:
				if is_instance_valid(sc) and sc.get_global_rect().has_point(ev.position) and sc.get_v_scroll_bar().visible:
					_drag_sc = sc; _drag_y = ev.position.y; _drag_from = sc.scroll_vertical
		else:
			_drag_sc = null
			if _dragged: (func(): _dragged = false).call_deferred()
	elif (ev is InputEventMouseMotion or ev is InputEventScreenDrag) and _drag_sc != null and is_instance_valid(_drag_sc):
		var dy: float = ev.position.y - _drag_y
		if absf(dy) > 12: _dragged = true
		if _dragged: _drag_sc.scroll_vertical = int(_drag_from - dy)

func cell_for(r: Rect2, gw: int, gh: int, extra_h := 70.0) -> float:
	return clampf(floorf(minf((r.size.x - 56) / gw, (r.size.y - extra_h) / gh)), 18, 72)

func grid(list: Array, gw: int, gh: int, src: String, cs := -1.0) -> Control:
	var cc: float = cs if cs > 0 else c
	var g := Control.new(); g.custom_minimum_size = Vector2(gw*cc, gh*cc)
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	g.draw.connect(func():
		g.draw_rect(Rect2(Vector2.ZERO, g.custom_minimum_size).grow(1), Color(0, 0, 0))
		for y in gh:
			for x in gw: Art.draw(g, "win_cell", Rect2(x*cc, y*cc, cc, cc), Color(.62, .56, .52)))
	for it in list:
		var b: Dictionary = D.BASES[it.b]
		var cell := ItemCell.new(); cell.it = it; cell.src = src
		cell.position = Vector2(it.gx*cc, it.gy*cc); cell.size = Vector2(b.w*cc, b.h*cc)
		cell.bad = b.has("slot") and not G.can_equip(it)
		cell.pressed.connect(_cell_pressed.bind(cell))
		g.add_child(cell)
	return g

func doll(u: float) -> Control:
	var d := Control.new()
	d.custom_minimum_size = Vector2(9*u, 7*u); d.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	const GHOST := {"helm": "helm", "amulet": "amulet", "weapon": "axe", "armor": "armor_breast", "shield": "shield_kite", "ring1": "ring", "ring2": "ring", "belt": "belt", "gloves": "gloves", "boots": "boots"}
	for s in DOLL:
		var L: Array = DOLL[s]
		var cell := ItemCell.new(); cell.it = G.P.eq.get(s); cell.src = "eq"; cell.slot = s; cell.empty_label = L[4]; cell.ghost = GHOST[s]
		cell.position = Vector2((L[0]-1)*u, (L[1]-1)*u) + Vector2(2, 2); cell.size = Vector2(L[2]*u - 4, L[3]*u - 4)
		if cell.it != null: cell.bad = not G.can_equip(cell.it)
		cell.pressed.connect(_cell_pressed.bind(cell))
		d.add_child(cell)
	return d

var _last_tap := {"it": null, "t": 0.0}
func _cell_pressed(cell: ItemCell) -> void:
	if cell.it == null or _dragged: return
	var now := Time.get_ticks_msec() / 1000.0
	if _last_tap.it == cell.it and now - float(_last_tap.t) < .4:
		_last_tap.it = null; _close_tip(); _quick(cell.it, cell.src, cell.slot); render(); return
	_last_tap = {"it": cell.it, "t": now}
	show_tip(cell.it, cell.src, cell.slot)

## 두 번 눌러 바로 옮기기: 상점이면 팔기, 보관함이면 넣기/빼기, 참은 참 가방, 장비는 장착/해제
func _quick(it: Dictionary, src: String, slot: String) -> void:
	var P: Dictionary = G.P
	match src:
		"inv":
			if page in ["shop", "smith", "gamble"]:
				if it.get("lock", false): G.toast("잠긴 아이템은 팔지 않습니다"); return
				G.sell_to(page, it)
			elif page == "pig": _feed([it])
			elif page == "stash":
				if stash_tab in ["gems", "runes", "cons", "mats"]: stash_tab = "p"
				if G.place(stash_list(), G.STASH.x, G.STASH.y, it): P.inv.erase(it)
				else: G.toast("이 보관함 칸이 가득 찼습니다")
			elif G.is_charm(it): _move(it, P.inv, P.charms, G.CHARM, "부적 주머니이 가득 찼습니다")
			elif D.BASES[it.b].has("slot") and G.can_equip(it): G.equip(it)
		"stash":
			var t: Array = P.inv.duplicate()
			if G.place(t, G.INV.x, G.INV.y, it): P.inv = t; stash_list().erase(it)
			else: G.toast("가방이 가득 찼습니다")
		"charm": _move(it, P.charms, P.inv, G.INV, "가방이 가득 찼습니다")
		"eq": G.unequip(slot)

## 자동 정리: 큰 것부터 빈틈없이 다시 놓기 (다 들어갈 때만 적용)
func _sort_bag() -> void:
	var P: Dictionary = G.P
	var items: Array = P.inv.duplicate()
	items.sort_custom(func(a, b):
		var A: Dictionary = D.BASES[a.b]; var B: Dictionary = D.BASES[b.b]
		return A.w * A.h > B.w * B.h if A.w * A.h != B.w * B.h else str(a.b) < str(b.b))
	var out := []
	for it in items:
		it.erase("gx"); it.erase("gy")
		if not G.place(out, G.INV.x, G.INV.y, it): G.toast("정리할 수 없습니다"); return
	P.inv = out; Sfx.play("pick"); render()

# ===================== pages =====================
func render() -> void:
	_layout()
	if body: body.queue_free()
	body = Control.new(); body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(body)
	if tip: move_child(tip, -1)
	_build_tabs()
	scrolls = scrolls.filter(func(x): return is_instance_valid(x) and not x.is_queued_for_deletion())
	scrolls.clear()
	if inv_tab == "cube" and not int(G.P.get("cube", 0)): inv_tab = "bag"
	match page:
		"inv", "shop", "stash", "smith", "merc", "gamble", "sage", "magic", "pig": _page_items()
		"char": _page_char()
		"skills": _page_skills()
		"quest": _page_quest()
		"wp": _page_wp()
		"test": _page_test(_pane(paneL), _pane(paneR))
		"cfg": _page_cfg()
	queue_redraw()
	_focus_first.call_deferred(body)

func _build_tabs() -> void:
	var tabs := TABS.duplicate()
	if G.P.get("sandbox", false): tabs.append(["test", "시험"])
	if NPC_TAB.has(page): tabs.push_front([page, npc_title()])
	var x0 := 48.0
	for i in tabs.size():
		var t: Array = tabs[i]
		var b := UTile.new(t[1], t[0] == page, "tab"); b.fsize = 16; b.ico = {"char": "ico_char", "inv": "ico_inv", "skills": "ico_skill", "quest": "ico_quest", "cfg": "ico_opt"}.get(t[0], "")
		var w: float = UTile.font.get_string_size(t[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + (48 if b.ico != "" else 30)
		b.custom_minimum_size = Vector2(w, 36); b.position = Vector2(x0, 23); b.size = Vector2(w, 36); x0 += w + 3
		var k: String = t[0]
		if t[0] in ["char", "skills"]: b.badge = int(G.P.sp if t[0] == "char" else G.P.kp) > 0
		b.pressed.connect(func():
			if k != page: Sfx.play("ui"); _close_tip(); page = k; cube_sel.clear(); render())
		body.add_child(b)
	var x := Button.new(); x.flat = true; x.focus_mode = Control.FOCUS_NONE; x.position = Vector2(size.x - 82, 16); x.size = Vector2(56, 48)
	x.draw.connect(func(): Art.draw(x, "btn_small", Rect2(6, 6, 42, 37), Color(1.2, 1.1, 1.05)); Art.icon(x, "ico_x", Vector2(27, 24.5), 23))
	x.pressed.connect(close); body.add_child(x)

func _focus_first(root: Control) -> void:
	if not G.has_meta("pad") or tip != null: return
	var f := _find_focusable(root, true)
	if f == null: f = _find_focusable(root, false)
	if f: f.grab_focus()
func _find_focusable(n: Node, skip_tabs: bool) -> Control:
	for ch in n.get_children():
		if skip_tabs and ch.get_parent() == body and (ch is UBtn or ch is UTile): continue
		if ch is Control and ch.focus_mode == Control.FOCUS_ALL and ch.visible and not (ch is UBtn and ch.disabled): return ch
		var r := _find_focusable(ch, skip_tabs)
		if r: return r
	return null

var left_tab := "npc"
func _page_items() -> void:
	_bag_side()
	match page:
		"inv": _page_inv()
		"stash": _page_stash()
		"merc": _merc_info()
		"sage": _page_sage()
		"pig": _page_pig()
		_: _page_vendor()

## 원칙 상점 탭 (무기 · 방어구 · 기타 [· 도박]) + 10×10 진열대
var vtab := "w"
func _vendor_grid(k: String, gamble := false) -> void:
	var tabs: Dictionary = G.vendor_tabs(k)
	var names := [["w", "무기"], ["a", "방어구"], ["m", "기타"]]
	if gamble: names = [["g", "도박"]] + names
	var full := names.filter(func(n): return n[0] == "g" or not tabs[n[0]].is_empty())
	if not full.any(func(n): return n[0] == vtab): vtab = full[0][0] if full.size() else names[0][0]
	var gx := paneL.position.x + SIDE_W + 18; var gw := paneL.end.x - 8 - gx
	var cs := floorf(minf(gw / G.VTAB.x, (paneL.size.y - 54) / G.VTAB.y))
	gx += floorf((gw - cs * G.VTAB.x) / 2)
	var ts := tabstrip(names.map(func(n): return [n[0], n[1], n[0] == "g" or not tabs[n[0]].is_empty()]), vtab, func(key: String): vtab = key; _close_tip(); render())
	ts.position = Vector2(gx, paneL.position.y + 8); ts.size = Vector2(cs * G.VTAB.x, 32); body.add_child(ts)
	var g := grid(G.stocks.gamble, 10, 10, "gamble", cs) if vtab == "g" else grid(tabs[vtab], G.VTAB.x, G.VTAB.y, "stock", cs)
	g.position = Vector2(gx, paneL.position.y + 45); g.size = g.custom_minimum_size; body.add_child(g)

## 원칙 최신 보관함: 개인 · 공유 1~5 (10×10) · 보석 · 룬 · 소모품 · 재료 (보석·룬·소모품은 99개씩, 계정 공용)
var stash_tab := "p"
func stash_list() -> Array:
	if stash_tab == "p": return G.P.stash
	if stash_tab.begins_with("s"): return G.shared.tabs[int(stash_tab.substr(1)) - 1]
	return []
func _page_stash() -> void:
	var P: Dictionary = G.P
	var v := _box(Rect2(paneL.position.x + 8, paneL.position.y + 8, SIDE_W, paneL.size.y - 16), 5)
	var gc := GridContainer.new(); gc.columns = 2; gc.add_theme_constant_override("h_separation", 4); gc.add_theme_constant_override("v_separation", 4); v.add_child(gc)
	for e in [["p", "개인"], ["s1", "공유 1"], ["s2", "공유 2"], ["s3", "공유 3"], ["s4", "공유 4"], ["s5", "공유 5"], ["gems", "보석"], ["runes", "룬"], ["cons", "소모품"], ["mats", "재료"]]:
		var k: String = e[0]; var t := UTile.new(e[1], k == stash_tab, "tab"); t.fsize = 14; t.custom_minimum_size = Vector2((SIDE_W - 4) / 2, 35)
		t.pressed.connect(func(): if k != stash_tab: Sfx.play("ui"); stash_tab = k; _close_tip(); render()); gc.add_child(t)
	var sp := Control.new(); sp.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(sp)
	v.add_child(ctext("맡긴 금화 %s" % _num(int(P.get("sgold", 0))), 14, Color("#f0cf7a")))
	var gr := hbox(); gr.add_theme_constant_override("separation", 4); v.add_child(gr)
	for e in [["맡기기", true], ["찾기", false]]:
		var dep: bool = e[1]; var b := btn(e[0], func(): G.stash_gold(dep); render(), false, 36, (SIDE_W - 4) / 2); b.pad = 14; b.fsize = 14; gr.add_child(b)
	var sa := btn("보석·룬 모두 넣기", _stack_all, false, 36, SIDE_W); sa.pad = 14; sa.fsize = 14; v.add_child(sa)
	var r := Rect2(paneL.position.x + SIDE_W + 18, paneL.position.y + 8, paneL.size.x - SIDE_W - 26, paneL.size.y - 16)
	if stash_tab in ["gems", "runes", "cons", "mats"]:
		var L := _box(r, 6); L.alignment = BoxContainer.ALIGNMENT_CENTER
		match stash_tab:
			"gems":
				var cs := floorf(minf((r.size.x - 74) / 5.0, (r.size.y - 60) / 7.0))
				for row in G.GEM_ROWS:
					var h := hbox(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 3); L.add_child(h)
					var nl := lab(row[0], 13, Color("#b5a486")); nl.custom_minimum_size.x = 60; h.add_child(nl)
					for g in row[1]: h.add_child(_stack_cell("gems", g, cs))
				L.add_child(cdim("왼쪽에서 오른쪽으로 갈수록 좋은 보석 · 누르면 1개 꺼냄"))
			"runes":
				var cs2 := floorf(minf((r.size.x - 24) / 7.0, (r.size.y - 60) / 5.0)); var h2: HBoxContainer = null
				for n in 33:
					if n % 7 == 0: h2 = hbox(); h2.alignment = BoxContainer.ALIGNMENT_CENTER; h2.add_theme_constant_override("separation", 3); L.add_child(h2)
					h2.add_child(_stack_cell("runes", "r%02d" % (n + 1), cs2))
				L.add_child(cdim("누르면 1개 꺼냄"))
			"cons":
				for e in [["key", "열쇠", int(P.get("keys", 0)), 12, "item_key"], ["tsc", "귀환 주문서", int(P.scr.get("tsc", 0)), 50, "item_scroll_tp"], ["isc", "감정 주문서", int(P.scr.get("isc", 0)), 50, "item_scroll_id"]]:
					var cc: String = e[0]
					var h3 := hbox(); L.add_child(h3)
					var ic := TextureRect.new(); ic.texture = Art.tex(e[4]); ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; ic.custom_minimum_size = Vector2(36, 44); h3.add_child(ic)
					var l3 := lab("%s\n보관 %d · 소지 %d/%d" % [e[1], int(G.shared.cons.get(cc, 0)), e[2], e[3]], 13); l3.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h3.add_child(l3)
					for z in [["넣기", true], ["빼기", false]]:
						var put: bool = z[1]; var b := btn(z[0], func(): G.cons_move(cc, put); render(), false, 36, 56); b.pad = 10; b.fsize = 14; h3.add_child(b)
			"mats": L.add_child(ctext("제작 재료를 얻으면 여기에 쌓입니다.", 15, Color("#b5a486")))
		return
	var cs3 := floorf(minf(r.size.x / G.STASH.x, r.size.y / G.STASH.y))
	var g := grid(stash_list(), G.STASH.x, G.STASH.y, "stash", cs3); g.size = g.custom_minimum_size; g.position = r.position + ((r.size - g.size) / 2).floor(); body.add_child(g)

func _stack_cell(k: String, c: String, cs: float) -> Control:
	var n: int = int(G.shared[k].get(c, 0))
	var cell := ItemCell.new(); cell.custom_minimum_size = Vector2(cs, cs)
	if n > 0:
		var it := D.from_d2({"code": c, "ilvl": 1, "q": "normal", "props": [], "id": true, "sock": 0, "eth": false}); cell.it = it
	else: cell.empty_label = ""
	cell.modulate = Color.WHITE if n > 0 else Color(1, 1, 1, .6)
	cell.pressed.connect(func(): if not _dragged and n > 0: G.stack_take(k, c); render())
	if k == "runes":                       # 룬은 그림이 같으므로 이름을 적음
		var rn := lab(DB.base_name(c).replace(" 룬", ""), 13, Color("#ffc890") if n > 0 else Color("#8a7a64")); rn.position = Vector2(4, 0); cell.add_child(rn); rn.add_theme_constant_override("outline_size", 4); rn.add_theme_color_override("font_outline_color", Color.BLACK)
	var nl := lab(str(n) if n > 0 else "", 13, Color("#ffe0a0")); nl.position = Vector2(4, cs - 19); nl.add_theme_constant_override("outline_size", 4); nl.add_theme_color_override("font_outline_color", Color.BLACK); cell.add_child(nl)
	return cell

func _stack_all() -> void:
	for it in G.P.inv.duplicate():
		if G.stack_kind(it) != "": G.stack_put(it, G.P.inv)
	render()

## 시험 모드 (샌드박스 캐릭터만)
func _page_test(L: VBoxContainer, R: VBoxContainer) -> void:
	var P: Dictionary = G.P; var T: Dictionary = G.test
	var row := func(title: String, items: Array) -> void:
		var t := lab(title, 13, Color("#cfa765")); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; L.add_child(t)
		var h := flow(); L.add_child(h)
		for e in items:
			var b := btn(e[0], e[1], e[2], 30, 0); b.fsize = 12; h.add_child(b)
	L.add_child(head("시험 모드"))
	var sp: Array = []
	for v in [1.0, 1.5, 2.0, 3.0]:
		var vv: float = v; sp.append(["×%s" % str(v), func(): T.spd = vv; render(), absf(T.spd - v) < .01])
	row.call("이동 속도", sp)
	row.call("레벨", [["-1", func(): _set_lvl(P.lvl - 1), false], ["+1", func(): _set_lvl(P.lvl + 1), false], ["+10", func(): _set_lvl(P.lvl + 10), false], ["99", func(): _set_lvl(99), false]])
	row.call("경험치", [["+10%", func(): G.gain_exp(int((DB.exp_for(P.lvl + 1, P.cls) - DB.exp_for(P.lvl, P.cls)) * .1)); render(), false], ["+50%", func(): G.gain_exp(int((DB.exp_for(P.lvl + 1, P.cls) - DB.exp_for(P.lvl, P.cls)) * .5)); render(), false]])
	var mf: Array = []
	for v in [0, 300, 1000]:
		var vv: int = v; mf.append(["MF +%d" % v, func(): T.mf = vv; G.recalc(); render(), T.mf == v])
	row.call("마법 발견", mf)
	var dr: Array = []
	for v in [1, 3, 10]:
		var vv: int = v; dr.append(["×%d" % v, func(): T.drop = vv; render(), T.drop == v])
	row.call("드랍 횟수", dr)
	row.call("생명·마나", [["완전 회복", func(): P.life = P.st.maxLife; P.mana = P.st.maxMana; render(), false], ["무적 " + ("켜짐" if T.god else "꺼짐"), func(): T.god = not T.god; render(), T.god]])
	row.call("점수·금화", [["능력치 +10", func(): P.sp += 10; render(), false], ["기술 +10", func(): P.kp += 10; render(), false], ["금화 +10만", func(): P.gold = mini(G.gold_cap(), P.gold + 100000); render(), false]])
	row.call("몬스터", [["일반 무리", func(): _spawn_test(0), false], ["정예", func(): _spawn_test(1), false], ["유품", func(): _spawn_test(2), false]])
	# 오른쪽: 보스 소환 + 지역 바로 가기
	R.add_child(head("보스 소환 (내 옆)"))
	var bosses := [["까마귀 신부", "crowbride", 3], ["솥 바닥 긁는 이", "zombie1", 2], ["구휼원 원장", "matron", 3]]
	for f in G.SU: bosses.append([G.SU[f][2], G.SU[f][1], 2])
	var fl := HFlowContainer.new(); fl.alignment = FlowContainer.ALIGNMENT_CENTER; R.add_child(fl)
	for bo in bosses:
		var bb: Array = bo
		var b := btn(bb[0], func(): _spawn_boss(bb), false, 28, 0); b.fsize = 12; fl.add_child(b)
	R.add_child(head("바로 가기 (모든 지역)"))
	var fl2 := HFlowContainer.new(); fl2.alignment = FlowContainer.ALIGNMENT_CENTER; R.add_child(fl2)
	var dests := [0] + G.LV.keys()
	dests.sort()
	for f in dests:
		var ff: int = f
		var b := btn(DB.area_name(1 if f == 0 else (26 if f == 27 else f)), func(): close(); G.travel(ff, "start"), false, 28, 0); b.fsize = 12; fl2.add_child(b)
	R.add_child(btn("화로 모두 활성화", func(): P.wps = G.WPS.keys(); G.toast("화로 모두 활성화"); render(), false, 30, 0))

func _set_lvl(l: int) -> void:
	var P: Dictionary = G.P
	l = clampi(l, 1, 99)
	if l > P.lvl: P.sp += (l - P.lvl) * 5; P.kp += l - P.lvl
	P.lvl = l; P.exp = DB.exp_for(l, P.cls); G.recalc(); G.merc_sync(); render()
func _spawn_test(rank: int) -> void:
	var z: int = G.zone_now(); var list: Array = G.zone_mons(z)
	if list.is_empty(): list = G.zone_mons(2)
	close(); G.spawn_group(G.area, list[randi() % list.size()], rank, Vector2(G.pl.x + 3, G.pl.y + 1), z if z > 1 else 2)
func _spawn_boss(b: Array) -> void:
	close()
	var m = G.spawn_d2(G.area, b[1], b[2], G.pl.x + 3, G.pl.y + 1, G.GID, maxi(2, G.zone_now())); G.GID += 1
	m.name = b[0]; m.aggro = true

func _sage_id() -> void:
	var n := 0
	for it in G.P.inv:
		if G.identify(it, true): n += 1
	G.toast("%d개 감정 완료" % n); Sfx.play("scroll"); render()

func _cube_back() -> void:
	for it in G.P.cubebox.duplicate():
		if G.place(G.P.inv, G.INV.x, G.INV.y, it): G.P.cubebox.erase(it)
	render()

## 지금 액트의 NPC 이름 (액트 1 야영지 / 액트 2 모래항구)
func npc_n(k: String) -> String:
	if G.NPCS.has(int(G.P.get("act", 1))): return G.NPCS[int(G.P.act)].get({"healer": "potion", "elder": "magic"}.get(k, k), G.NPC_NAME.get(k, k))
	return G.NPC_NAME.get(k, k)
func act2() -> bool: return int(G.P.get("act", 1)) == 2

func _sell_all() -> void:
	var g := 0; var n := 0
	for it in _junk(): g += G.item_val(it); n += 1; G.P.inv.erase(it)
	G.P.gold += g
	if g: Sfx.play("coin"); G.toast("일반 장비 %d개를 팔아 %s 금화를 얻었습니다" % [n, _num(g)])
	render()

## 왼쪽 가장자리의 상인 자리: 얼굴 · 이름 · 한마디. 남은 세로 상자를 돌려줌
const SIDE_W := 152.0

func _imbue_menu() -> void:
	var c2 = G.P.inv.filter(func(i): return i.r == 0 and D.BASES[i.b].has("slot") and not i.has("rw") and not (i.has("so") and not i.so.is_empty()))
	var items := []
	for o in c2: items.append([o.n, func(): G.imbue(o); _close_tip(); render()])
	_menu("보석 조각을 박을 장비", "일반 등급 장비가 희귀 장비로 다시 만들어집니다", items, "가방에 일반 등급 장비가 없습니다")

func _merc_info() -> void:
	var M: Dictionary = G.merc
	if G.merc_list.is_empty(): G.refresh_merc_list()
	var nm: String = npc_n("captain").get_slice(" ", 1)
	var v := _npc_side("npc_captain", nm, "")
	var r := Rect2(paneL.position.x + SIDE_W + 20, paneL.position.y + 10, paneL.size.x - SIDE_W - 30, paneL.size.y - 20)
	if M.is_empty() or M.dead:
		if not M.is_empty():
			v.add_child(ctext("\"%s, 쓰러졌더군. 다시 일으켜 세울까?\"" % M.name, 14, Color("#d8c8a0")))
			var rb := btn("되살리기 %s" % _num(G.merc_revive_cost()), func(): G.revive_merc(); render(), true, 42, SIDE_W); rb.fsize = 15; rb.disabled = G.P.gold < G.merc_revive_cost(); v.add_child(rb)
		else: v.add_child(ctext("\"사막에서 잔뼈가 굵은 창잡이들이다. 골라 봐.\"" if act2() else "\"산길은 이 친구들이 나보다 잘 알지. 줄 놓치지 마.\"" if int(G.P.act) == 5 else "\"남은 병사가 이게 다야. 데려가서, 꼭 데리고 와.\"" if int(G.P.act) == 4 else "\"둑을 지키던 녀석들이오. 비에는 이골이 났지.\"" if int(G.P.act) == 3 else "\"활 좀 쏘는 애들이야. 마음에 드는 애를 골라.\"", 14, Color("#d8c8a0")))
		var sc := ScrollContainer.new(); sc.position = r.position; sc.size = r.size; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; scrolls.append(sc); body.add_child(sc)
		var lv := vbox(); lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(lv)
		for m in G.merc_list:
			var B2: Dictionary = G.merc_base(m.id, m.lvl, int(m.get("act", 1))); var cc: Dictionary = m; var ok: bool = G.P.gold >= m.price
			var b := Button.new(); b.flat = true; b.disabled = not ok; b.custom_minimum_size = Vector2(r.size.x - 16, 54)
			b.draw.connect(func():
				Art.draw(b, "select_slot", Rect2(Vector2.ZERO, b.size), Color.WHITE if ok else Color(.55, .52, .5))
				b.draw_string(font_b, Vector2(14, 23), "%s  레벨 %d" % [cc.name, cc.lvl], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#f0c27a"))
				b.draw_string(font, Vector2(14, 42), "%s · 생명력 %d · 피해 %d-%d" % [G.MERC_SK.get(B2.skill, B2.skill), B2.hp, B2.dmin, B2.dmax], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#d8ccb0"))
				b.draw_string(font_b, Vector2(0, 33), _num(cc.price), HORIZONTAL_ALIGNMENT_RIGHT, b.size.x - 14, 16, Color("#f0cf7a") if ok else Color("#e2554a")))
			b.pressed.connect(func(): if not _dragged: Sfx.play("ui"); G.hire(cc); render()); lv.add_child(b)
		return
	v.add_child(ctext("\"%s, 잘 따라다니고 있나?\"" % M.name, 14, Color("#d8c8a0")))
	v.add_child(cdim("가방에서 %s·투구·갑옷을 누르면 길동무에게 입힐 수 있습니다." % ("창" if M.get("melee", false) else "활")))
	var L := _box(r, 7)
	L.add_child(head("%s  레벨 %d" % [M.name, M.lvl]))
	var row := hbox(); row.alignment = BoxContainer.ALIGNMENT_CENTER; L.add_child(row)
	var eq: Dictionary = G.P.merc.eq; var u := minf(36, (r.size.x - 30) / 6.0)
	for sl in [["weapon", 2, 3, "창" if M.get("melee", false) else "활", "spear" if M.get("melee", false) else "bow_short"], ["helm", 2, 2, "투구", "helm"], ["armor", 2, 3, "갑옷", "armor_breast"]]:
		var cell := ItemCell.new(); cell.it = eq.get(sl[0]); cell.src = "meq"; cell.slot = sl[0]; cell.empty_label = sl[3]; cell.ghost = sl[4]
		cell.custom_minimum_size = Vector2(sl[1]*u, sl[2]*u); cell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cell.pressed.connect(_cell_pressed.bind(cell)); row.add_child(cell)
	L.add_child(kv("경험치", "%s / %s" % [_num(int(G.P.merc.get("exp", 0))), _num(G.merc_exp_for(M.lvl + 1))]))
	L.add_child(kv("생명력", "%d / %d" % [ceili(M.hp), M.maxhp])); L.add_child(kv("피해", "%d-%d" % [roundi(M.d[0]), roundi(M.d[1])]))
	L.add_child(kv("기술", "%s %d레벨" % [G.MERC_SK.get(M.skill, M.skill), M.sk_lv])); L.add_child(kv("방어력 · 저항", "%d · %d%%" % [M.def, M.res])); L.add_child(kv("처치", str(M.get("kills", 0))))

static func _q4(v) -> String:
	var f := float(v) / 4.0
	return str(int(f)) if f == floorf(f) else "%.2f" % f

func _page_char() -> void:
	var P: Dictionary = G.P; var st: Dictionary = P.st; var cr := DB.char_row(P.get("cls", "bar"))
	var hw := 150.0
	var hb := preload("res://scripts/herobox.gd").new(); hb.position = paneL.position + Vector2(10, 10); hb.size = Vector2(hw, 190); hb.position.y += (paneL.size.y - 98 - 190) * .6; hb.custom_minimum_size = hb.size; body.add_child(hb)
	var nv := _box(Rect2(paneL.position.x + 10, paneL.end.y - 84, hw, 78), 2)
	nv.add_child(ctext(str(P.get("name", "")), 19, Color("#f0c27a"))); nv.add_child(ctext("%s 레벨 %d" % [DB.class_name_ko(P.get("cls", "bar")), P.lvl], 14, Color("#e8dcc0")))
	var e0: int = DB.exp_for(P.lvl, P.cls); var e1: int = DB.exp_for(mini(99, P.lvl + 1), P.cls); var xk := clampf(float(P.exp - e0) / maxf(1, e1 - e0), 0, 1)
	var bar := Control.new(); bar.custom_minimum_size = Vector2(hw, 20); nv.add_child(bar)
	bar.draw.connect(func():
		bar.draw_rect(Rect2(0, 2, hw, 16), Color(0, 0, 0)); bar.draw_rect(Rect2(1, 3, (hw - 2) * xk, 14), Color("#8a6420"))
		bar.draw_string(font, Vector2(0, 15), "경험치 %d%%" % int(xk * 100), HORIZONTAL_ALIGNMENT_CENTER, hw, 12, Color("#fff0cc")))
	var x := paneL.position.x + hw + 24; var w := paneL.end.x - 12 - x
	var L := _box(Rect2(x, paneL.position.y + 12, w, paneL.size.y - 24), 8)
	L.add_child(ctext("남은 점수 %d" % P.sp if P.sp else "레벨이 오르면 점수를 얻습니다", 17 if P.sp else 13, Color("#ffd28a") if P.sp else Color("#b5a486")))
	for k in [["str","힘","피해 +1%"],["dex","날램","명중률 +5"],["vit","체력","생명력 +%s" % _q4(cr.get("LifePerVitality", 0))],["ene","슬기","마나 +%s" % _q4(cr.get("ManaPerMagic", 0))]]:
		var key: String = k[0]; var nm: String = k[1]; var bonus: int = st[key] - P.base[key]
		var row := Control.new(); row.custom_minimum_size = Vector2(w, 62); L.add_child(row)
		row.draw.connect(func():
			_well(row, Rect2(Vector2.ZERO, row.size))
			row.draw_string(font_b, Vector2(12, 27), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#e8dcc0"))
			row.draw_string(font, Vector2(12, 48), "1점마다 " + k[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#b5a486"))
			row.draw_string(font_b, Vector2(row.size.x * .36, 28), str(st[key]), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#9aa4ff") if bonus else Color("#f4ead2")))
		if P.sp:
			var a := btn("+1", func(): P.base[key] += 1; P.sp -= 1; G.recalc(); G.merc_sync(); render(), true, 44, 52); a.pad = 12; a.position = Vector2(w - 112, 9); a.size = Vector2(52, 44); row.add_child(a)
			var b := btn("+5", func(): var n: int = mini(5, P.sp); P.base[key] += n; P.sp -= n; G.recalc(); G.merc_sync(); render(), false, 44, 52); b.pad = 12; b.position = Vector2(w - 56, 9); b.size = Vector2(52, 44); row.add_child(b)
	# 오른쪽: 공격 / 방어 두 줄기
	var cw := (paneR.size.x - 44) / 2.0
	var A := _box(Rect2(paneR.position.x + 14, paneR.position.y + 12, cw, paneR.size.y - 24), 7); var B := _box(Rect2(paneR.position.x + 30 + cw, paneR.position.y + 12, cw, paneR.size.y - 24), 7)
	A.add_child(head("공격")); B.add_child(head("방어"))
	A.add_child(kv("피해", "%d-%d" % [st.dmin, st.dmax]))
	if st.fmax: A.add_child(kv("불 피해", "%d-%d" % [st.fmin, st.fmax]))
	A.add_child(kv("명중률", str(st.ar))); A.add_child(kv("공격 속도", "%.2f초" % st.aspd))
	if st.get("crit", 0) > 0: A.add_child(kv("치명타", "%d%%" % st.crit))
	A.add_child(kv("생명력 흡수", "%d%%" % st.leech)); A.add_child(kv("이동 속도", "+%d%%" % st.fr)); A.add_child(kv("아이템 발견", "+%d%%" % st.mf))
	B.add_child(kv("생명력", "%d / %d" % [ceili(P.life), st.maxLife])); B.add_child(kv("마나", "%d / %d" % [floori(P.mana), st.maxMana])); B.add_child(kv("지구력", "%d / %d" % [floori(P.get("sta", 0)), st.get("maxSta", 0)]))
	B.add_child(kv("방어력", str(st.def))); B.add_child(kv("막기", "%d%%" % roundi(st.blk)))
	for e in [["불 저항", st.res.f, "#ff9a6a"], ["추위 저항", st.res.c, "#8ac8ff"], ["번개 저항", st.res.l, "#ffe27a"], ["독 저항", st.res.get("p", 0), "#8ad07a"]]:
		var r := kv(e[0], "%d%%" % e[1]); (r.get_child(0) as Label).add_theme_color_override("font_color", Color(e[2])); B.add_child(r)
	var sp := []
	for e in [["cb", "강타 %d%%"], ["ds", "죽음의 일격 %d%%"], ["ow", "상처 악화 %d%%"], ["mleech", "마나 흡수 %d%%"], ["laek", "처치 시 생명력 +%d"], ["maek", "처치 시 마나 +%d"],
			["thorns", "가시 %d"], ["dr", "피해 감소 %d"], ["drp", "피해 감소 %d%%"], ["mdr", "마법 피해 감소 %d"], ["gf", "금화 발견 %d%%"], ["fhr", "타격 회복 %d%%"]]:
		if int(st.get(e[0], 0)) != 0: sp.append(e[1] % int(st[e[0]]))
	if not sp.is_empty(): A.add_child(ctext("\n".join(sp), 13, Color("#9aa4ff")))

class SkillCell extends Button:
	## square D2-style skill button: bevelled slot frame, painted icon, level box bottom-right
	var idx := 0
	var sel := false
	var can := false
	func _init() -> void:
		flat = true; focus_mode = Control.FOCUS_ALL
		focus_entered.connect(queue_redraw); focus_exited.connect(queue_redraw)
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var lv: int = G.P.sk[idx]
		Art.draw(self, "win_cell", r, Color(1.5, 1.25, .9) if lv else Color(.7, .66, .62))
		Art.skill(self, idx, r.grow(-3), Color.WHITE if lv else (Color(.62, .58, .55) if can else Color(.4, .37, .36)))
		if can: draw_rect(r.grow(1), Color(1, .75, .35, .85), false, 2.0)
		if sel or has_focus(): draw_rect(r.grow(3), Color(1, .88, .5), false, 3.0)
		var f: Font = load("res://fonts/Hahmlet-ExtraBold.ttf")
		var t := str(G.sk_lv(idx)) if lv else ""
		if t != "":
			var bw := 24.0
			var br := Rect2(r.end - Vector2(bw, 18), Vector2(bw, 18))
			draw_rect(br, Color(0, 0, 0, .9)); draw_rect(br, Color("#8a6a3c"), false, 1.0)
			var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			draw_string(f, Vector2(br.position.x + (bw - w)/2, br.end.y - 4), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#ffd28a"))

var sel_tab := 0
func _page_skills() -> void:
	var P: Dictionary = G.P
	if D.SK[sel_skill].tab != sel_tab: sel_skill = _first_in_tab(sel_tab)
	var tr := Rect2(paneL.position + Vector2(8, 46), paneL.size - Vector2(16, 54))
	var sti := []
	for ti in D.SK_TABS.size(): sti.append([str(ti), D.SK_TABS[ti]])
	var ts := tabstrip(sti, str(sel_tab), func(k: String): sel_tab = int(k); sel_skill = _first_in_tab(sel_tab); render(), 15)
	ts.position = paneL.position + Vector2(8, 8); ts.size = Vector2(paneL.size.x - 16, 34); body.add_child(ts)
	var tw := tr.size.x; var th := tr.size.y; var uy := th / 6.0; var isz := floorf(uy * .86)
	var tree := Control.new(); tree.position = tr.position; tree.size = tr.size; body.add_child(tree)
	var cellpos := func(i: int) -> Vector2:
		var s: Dictionary = D.SK[i]
		return Vector2(34 + (s.col + .5) * (tw - 40) / 3.0, (s.row + .5) * uy)
	tree.draw.connect(func():
		for r in 6:
			var on: bool = P.lvl >= int(D.SK_ROWS[r])
			tree.draw_rect(Rect2(0, r * uy + 1, tw, uy - 2), Color(1, .75, .45, .055 if on else .015))
			tree.draw_string(font_b, Vector2(0, r * uy + uy/2 + 6), str(D.SK_ROWS[r]), HORIZONTAL_ALIGNMENT_CENTER, 34, 16, Color("#d8b070") if on else Color("#5a4c3c"))
		for i in D.SK.size():
			var s: Dictionary = D.SK[i]
			if s.tab != sel_tab: continue
			for pi in s.pre:
				var a: Vector2 = cellpos.call(pi); var b: Vector2 = cellpos.call(i); var dv := (b - a).normalized()
				a += dv * (isz/2 + 1); b -= dv * (isz/2 + 3)
				var col := Color("#d8a860") if P.sk[pi] > 0 else Color("#54442f")
				tree.draw_line(a, b, Color(0, 0, 0, .8), 6.0); tree.draw_line(a, b, col, 3.0))
	for i in D.SK.size():
		if D.SK[i].tab != sel_tab: continue
		var sc := SkillCell.new(); sc.idx = i; sc.sel = i == sel_skill; sc.can = P.kp > 0 and G.can_learn(i)[0]
		sc.position = cellpos.call(i) - Vector2(isz, isz) / 2; sc.size = Vector2(isz, isz)
		var ii := i
		sc.pressed.connect(func(): sel_skill = ii; Sfx.play("ui"); render()); tree.add_child(sc)
	# 오른쪽: 고른 기술
	var i := sel_skill; var s: Dictionary = D.SK[i]; var lv: int = P.sk[i]; var ok := G.can_learn(i); var el := G.sk_lv(i)
	var R := _box(Rect2(paneR.position + Vector2(14, 12), paneR.size - Vector2(28, 24)), 8)
	var hrow := hbox(); R.add_child(hrow)
	var big := SkillCell.new(); big.idx = i; big.focus_mode = Control.FOCUS_NONE; big.custom_minimum_size = Vector2(62, 62); big.mouse_filter = Control.MOUSE_FILTER_IGNORE; hrow.add_child(big)
	var nv := vbox(); nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; nv.alignment = BoxContainer.ALIGNMENT_CENTER; hrow.add_child(nv)
	var nl := lab(s.n, 22, Color("#f0c27a")); nl.add_theme_font_override("font", font_b); nv.add_child(nl)
	nv.add_child(lab(("레벨 %d%s" % [lv, " (+%d)" % (el - lv) if el > lv else ""]) if lv else "아직 배우지 않음", 15, Color("#9ab0ff") if lv else Color("#b5a486")))
	var pt := vbox(); pt.alignment = BoxContainer.ALIGNMENT_CENTER; hrow.add_child(pt)
	pt.add_child(ctext(str(P.kp), 26, Color("#ffd28a") if P.kp else Color("#6a5c48"))); pt.add_child(ctext("남은 점수", 13, Color("#b5a486"))); pt.custom_minimum_size.x = 76
	var info := ScrollContainer.new(); info.size_flags_vertical = Control.SIZE_EXPAND_FILL; info.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; scrolls.append(info); R.add_child(info)
	var iv := vbox(); iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; info.add_child(iv)
	var two := hbox(); iv.add_child(two)
	for e in ([["지금", el, "#f4ead2"], ["다음 레벨", el + 1, "#9aa4ff"]] if lv and lv < 20 else ([["지금 (최대)", el, "#f4ead2"]] if lv else [["배우면", 1, "#9aa4ff"]])):
		var cv := vbox(); cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; cv.add_theme_constant_override("separation", 3); two.add_child(cv)
		cv.add_child(lab(e[0], 14, Color("#b5a486"))); var dl := lab(kw(sk_desc(i, e[1])), 15, Color(e[2])); dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; cv.add_child(dl)
	var syn: String = G.sks.synergy_text(i)
	if syn != "": var sl := dim(kw(syn)); sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; iv.add_child(sl)
	if not ok[0] and lv < 20: R.add_child(ctext(ok[1], 14, Color("#ff7a68")))
	if not s.passive and lv > 0:
		var hb := hbox(); R.add_child(hb); var bl := lab("단축 버튼", 14, Color("#b5a486")); bl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hb.add_child(bl)
		for k in 4:
			var kk := k; var on: bool = P.slots[k] == i
			var sb := btn(str(k + 1), func():
				if P.slots[kk] == i: P.slots[kk] = -1
				else:
					for j in 4: if P.slots[j] == i: P.slots[j] = -1
					P.slots[kk] = i
				render(), on, 40, 54); sb.pad = 12; sb.fsize = 17; hb.add_child(sb)
	var lb := btn("배우기" if lv == 0 else "한 단계 올리기", func():
		P.sk[i] += 1; P.kp -= 1; G.recalc(); Sfx.play("altar", -6, 1.3)
		if P.slots.count(i) == 0 and not s.passive and P.sk[i] == 1:
			var fr: int = P.slots.find(-1)
			if fr >= 0: P.slots[fr] = i
		render(), true, 48, paneR.size.x - 28)
	lb.fsize = 18; lb.disabled = not (P.kp > 0 and ok[0]); R.add_child(lb)

func _first_in_tab(t: int) -> int:
	for i in D.SK.size():
		if D.SK[i].tab == t: return i
	return 0

## 임무: 원칙 액트 1 여섯 개 + 아래 세 칸은 나중에 넣을 긴급·추가·일일 임무 자리
const EXTRA_Q := [["긴급 임무", "아직 없음 · 나중에 열립니다"], ["추가 임무", "아직 없음 · 나중에 열립니다"], ["일일 임무", "아직 없음 · 나중에 열립니다"]]
var q_act := 0
func _page_quest() -> void:
	if q_act == 0: q_act = int(G.P.get("act", 1))
	var ts := tabstrip([["1", "1막"], ["2", "2막", G.P.wps.has(40)], ["3", "3막", G.P.wps.has(75)], ["4", "4막", G.P.wps.has(103)], ["5", "5막", G.P.wps.has(164)], ["6", "기록", G.P.get("memo", []).size() > 0]], str(q_act), func(k: String): q_act = int(k); sel_quest = 0; render(), 15)
	ts.position = paneL.position + Vector2(8, 8); ts.size = Vector2(paneL.size.x - 16, 34); body.add_child(ts)
	if q_act == 6: _page_memo(); return
	var QL: Array = G.act_quests(q_act); var tags := ["시작 전", "진행 중", "보고하세요", "완료"]
	var gw := (paneL.size.x - 16 - 12) / 3.0; var gy := paneL.position.y + 50; var gh := (paneL.end.y - gy - 8 - 12) / 2.72
	var n := 0
	for e in QL + EXTRA_Q:
		var ex: bool = e is Array; var k: int = 100 + n - QL.size() if ex else n
		var st: int = 0 if ex else int(G.P.q.get(e.k, 0))
		var t := UTile.new(e[0] if ex else e.n, sel_quest == k, "sq"); t.sub = "준비 중" if ex else tags[st]; t.fsize = 14 if ex else 16; t.mark = -1 if ex else st
		t.edge = Color("#3a2e20") if ex else [Color("#4a3a26"), Color("#b08a4a"), Color("#f0a040"), Color("#6a8a4a")][st]
		t.col = Color("#94846a") if ex else [Color("#a89878"), Color("#f4ead2"), Color("#ffc070"), Color("#a8c088")][st]
		var row := 2 if ex else n / 3; var col: int = (n - QL.size()) % 3 if ex else n % 3
		t.position = Vector2(paneL.position.x + 8 + col * (gw + 6), gy + mini(row, 2) * (gh + 6)); t.size = Vector2(gw, gh * (.72 if ex else 1.0)); t.custom_minimum_size = t.size
		t.pressed.connect(func(): if not _dragged: Sfx.play("ui"); sel_quest = k; render())
		body.add_child(t); n += 1
	var R := _box(Rect2(paneR.position + Vector2(18, 18), paneR.size - Vector2(36, 36)), 12)
	if sel_quest >= 100:
		R.add_child(head(EXTRA_Q[sel_quest - 100][0])); R.add_child(ctext("아직 열리지 않았습니다.", 16, Color("#b5a486"))); return
	if QL.is_empty(): return
	var q: Dictionary = QL[mini(sel_quest, QL.size() - 1)]; var st2: int = G.P.q.get(q.k, 0)
	var hl := head(q.n); hl.add_theme_font_size_override("font_size", 23); R.add_child(hl)
	R.add_child(ctext(tags[st2], 15, [Color("#a89878"), Color("#f4ead2"), Color("#ffb867"), Color("#9ac07a")][st2]))
	var ln := HSeparator.new(); R.add_child(ln)
	var sh: int = int(G.P.qf.get("shell", 0)) if q.k == "shell" and st2 in [1, 2] else 0
	var d := lab(["", "숲에서 주운 조개등을 나루 촌장 온다에게 보여 주세요.", "조개등에 불을 붙일 수 있는지 등대지기 루마에게 물어보세요.", "불 켜진 조개등을 이끼약사 노야에게 가져가세요.", "이끼약사 노야에게 가 보세요."][sh] if sh > 0 else kw(q.d[st2] if q.d[st2] != "" else q.d[1]), 17, Color("#f4ead2")); d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; R.add_child(d)
	if q.k == "keeper" and st2 == 1:
		var f: Dictionary = G.P.get("qf", {})
		for stp in [["scroll", "그을린 나무에 박힌 나무패"], ["decoded", "나린이 나무패를 읽음"], ["cairn", "굴뚝돌 다섯 개와 붉은 불문"]]:
			var dn := int(f.get(stp[0], 0)) > 0; R.add_child(lab(("완료  " if dn else "할 일  ") + stp[1], 15, Color("#9ac07a") if dn else Color("#e8dcc0")))
	if q.k == "hstaff" and st2 < 3:
		for stp in [[int(G.P.qf.get("shaft", 0)), "열쇠대 자루 (애벌레 굴 3층)"], [int(G.P.qf.get("eye", 0)), "초록 눈돌 (비늘 신전 2층)"], [int(G.P.get("cube", 0)), "녹임솥 (이름 없는 회당 3층)"]]:
			R.add_child(lab(("완료  " if stp[0] else "할 일  ") + stp[1], 15, Color("#9ac07a") if stp[0] else Color("#e8dcc0")))
	if q.k == "bell" and st2 < 3:
		for b in G.BELL.values(): var dn2 := int(G.P.qf.get(b[0], 0)) > 0; R.add_child(lab(("완료  " if dn2 else "할 일  ") + "%s (%s)" % [b[1], b[2]], 15, Color("#9ac07a") if dn2 else Color("#e8dcc0")))
		for stp in [[int(G.P.qf.get("ham", 0)), "종 공이 (닫힌 사당 앞 원로 셋)"], [int(G.P.get("cube", 0)), "녹임솥"]]: R.add_child(lab(("완료  " if stp[0] else "할 일  ") + stp[1], 15, Color("#9ac07a") if stp[0] else Color("#e8dcc0")))
	if q.k == "anvil" and st2 < 3:
		for stp in [[int(G.P.qf.get("tear", 0)), "굳은 눈물 (유리 굴 2층)"], [int(G.P.qf.get("anvil", 0)), "식지 않는 모루 (벌 받는 도시의 대장간)"]]: R.add_child(lab(("완료  " if stp[0] else "할 일  ") + stp[1], 15, Color("#9ac07a") if stp[0] else Color("#e8dcc0")))
	if q.k == "rope" and st2 < 3:
		for stp in [[int(G.P.qf.get("ropes5", 0)), "굵은 밧줄 (얼음 광산 2층)"], [int(G.P.qf.get("hooks5", 0)), "쇠갈고리 (호수 밑 길 2층)"]]: R.add_child(lab(("찾음  " if stp[0] else "찾는 중  ") + stp[1], 15, Color("#9ac07a") if stp[0] else Color("#e8dcc0")))
	if q.k == "yeoni" and st2 < 3:
		for b in G.KEEP.values(): var dn5 := int(G.P.qf.get(b[0], 0)) > 0; R.add_child(lab(("찾음  " if dn5 else "찾는 중  ") + b[1] + " (" + b[2] + ")", 15, Color("#9ac07a") if dn5 else Color("#e8dcc0")))
	if q.k == "beacon" and st2 < 3:
		for b in G.BEACON.values(): var dn3 := int(G.P.qf.get(b[0], 0)) > 0; R.add_child(lab(("꺼짐  " if dn3 else "타는 중  ") + b[1], 15, Color("#9ac07a") if dn3 else Color("#e8dcc0")))
	if q.k == "tombs" and st2 == 1 and int(G.P.qf.get("book", 0)):
		R.add_child(lab("책에 적힌 곳  " + DB.area_name(G.tomb_id()), 16, Color("#ffd27a"))); R.add_child(lab(("완료  " if int(G.P.qf.get("staff", 0)) else "할 일  ") + "일곱 문의 열쇠대", 15, Color("#9ac07a") if int(G.P.qf.get("staff", 0)) else Color("#e8dcc0")))
	var sp := Control.new(); sp.size_flags_vertical = Control.SIZE_EXPAND_FILL; R.add_child(sp)
	R.add_child(kv("맡긴 사람", q.giver, 15)); var rw := lab("보상  " + q.d[3].trim_prefix("완료 · 보상: "), 15, Color("#f0cf7a")); rw.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; R.add_child(rw)

var wp_act := 0
func _page_wp() -> void:
	if wp_act == 0: wp_act = int(G.P.get("act", 1))
	var ts := tabstrip([["1", "1막"], ["2", "2막", G.P.wps.has(40)], ["3", "3막", G.P.wps.has(75)], ["4", "4막", G.P.wps.has(103)], ["5", "5막", G.P.wps.has(164)]], str(wp_act), func(k: String): wp_act = int(k); render(), 15)
	ts.position = paneL.position + Vector2(8, 8); ts.size = Vector2(paneL.size.x - 16, 34); body.add_child(ts)
	var cur: int = G.zone_now(); var ids: Array = G.WP_ACT[wp_act]
	var gw := (paneL.size.x - 22) / 2.0; var gy := paneL.position.y + 50; var rows := ceili(ids.size() / 2.0); var gh := minf(58, (paneL.end.y - gy - 8) / rows - 6)
	for n in ids.size():
		var w: int = ids[n]; var on: bool = (w == 1 or G.P.wps.has(w)) and G.WPS.has(w); var here := w == cur
		var b := Button.new(); b.flat = true; b.disabled = not on or here; b.position = Vector2(paneL.position.x + 8 + (n / rows) * (gw + 6), gy + (n % rows) * (gh + 6)); b.size = Vector2(gw, gh)
		b.draw.connect(func():
			Art.draw(b, "select_slot", Rect2(Vector2.ZERO, b.size), Color(1.25, 1.1, 1.0) if on and not here else (Color(.8, .72, .6) if here else Color(.4, .38, .37)))
			if on: b.draw_circle(Vector2(20, gh / 2), 5, Color("#ffb040") if here else Color("#58d0e8")); b.draw_circle(Vector2(20, gh / 2), 9, Color(.35, .8, .95, .2))
			b.draw_string(font_b, Vector2(38, gh / 2 + 6), DB.area_name(w), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#f4ead2") if on else Color("#6a5e4e"))
			b.draw_string(font, Vector2(0, gh / 2 + 5), "여기" if here else ("" if on else "못 찾음"), HORIZONTAL_ALIGNMENT_RIGHT, gw - 14, 13, Color("#ffb867") if here else Color("#6a5e4e")))
		b.pressed.connect(func(): if not _dragged: Sfx.play("ui"); close(); G.wp_go(w)); body.add_child(b)
	var R := _box(Rect2(paneR.position + Vector2(18, 18), paneR.size - Vector2(36, 36)), 10); R.alignment = BoxContainer.ALIGNMENT_CENTER
	var tx := Control.new(); tx.custom_minimum_size = Vector2(0, 120); R.add_child(tx); tx.draw.connect(func(): Art.icon(tx, "wp_icon", tx.size / 2, 150))
	R.add_child(head(DB.area_name(cur))); R.add_child(ctext("갈 곳을 누르면 바로 이동합니다.\n길에서 화로를 밟으면 여기에 새로 열립니다.", 15, Color("#d8ccb0")))

func _page_cfg() -> void:
	var L := _box(Rect2(paneL.position + Vector2(16, 12), paneL.size - Vector2(32, 24)), 2)
	L.add_child(head("소리와 화면"))
	for r in [["bgm", "배경 음악", 0, 10, 7], ["sfx", "효과음", 0, 10, 7], ["vo", "인물 목소리", 0, 10, 8], ["zoom", "화면 확대", 0, 20, 11]]:
		var key: String = r[0]; var h := hbox(); L.add_child(h)
		var l := lab(r[1], 16); l.custom_minimum_size = Vector2(96, 30); l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; h.add_child(l)
		var s := HSlider.new(); s.min_value = r[2]; s.max_value = r[3]; s.step = 1; s.value = G.cfg.get(key, r[4]); s.custom_minimum_size = Vector2(120, 30); s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; skin_slider(s); h.add_child(s)
		var vl := lab(str(int(s.value)), 16, Color("#f0c27a")); vl.custom_minimum_size.x = 28; vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; vl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; vl.size_flags_vertical = Control.SIZE_FILL; h.add_child(vl)
		s.value_changed.connect(func(x): G.cfg[key] = int(x); G.save_cfg(); vl.text = str(int(x)); if key == "sfx": Sfx.play("ui"))
	for r in [["persp", "원근감", "먼 곳이 조금 작게 보입니다"], ["shadow", "그림자와 조명", "불빛에 따라 그림자가 움직입니다"], ["hq", "고화질", "끄면 발열과 배터리 소모가 줄어듭니다"], ["fps", "프레임 표시", "지역 이름 아래에 초당 프레임을 보여 줍니다"]]:
		var key: String = r[0]; var on: bool = G.cfg.get(key, 1) == 1
		var h := hbox(); L.add_child(h); var iv := vbox(); iv.add_theme_constant_override("separation", 0); iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(iv)
		iv.add_child(lab(r[1], 16)); iv.add_child(dim(r[2]))
		h.add_child(toggle(on, func(): G.cfg[key] = 0 if on else 1; G.save_cfg(); render()))
	var R := _box(Rect2(paneR.position + Vector2(16, 12), paneR.size - Vector2(32, 24)), 8)
	var pad := G.has_meta("pad")
	R.add_child(head("조작"))
	for p in ([["이동", "왼쪽 스틱"], ["공격", "A"], ["기술", "X · Y · B · R1"], ["물약", "십자키"], ["말 걸기 · 줍기", "R2"], ["가방 · 능력치", "Start · Select"], ["지도", "L2"], ["귀환", "L1"]] if pad
			else [["이동", "화면 왼쪽을 누른 채 끌기"], ["공격", "오른쪽 아래 큰 버튼"], ["말 걸기 · 줍기", "가까이 가면 뜨는 버튼"], ["물약", "왼쪽 십자 버튼"], ["귀환", "왼쪽 위 두루마리 버튼"], ["지도 크게", "작은 지도 누르기"], ["바로 입기 · 옮기기", "아이템 두 번 누르기"]]): R.add_child(kv(p[0], p[1], 15))
	var sp := Control.new(); sp.size_flags_vertical = Control.SIZE_EXPAND_FILL; R.add_child(sp)
	var mm := btn("저장하고 시작 화면으로", func(): _confirm("시작 화면으로 나갈까요?\n지금까지 한 것은 저장됩니다.", func(): G.to_menu.emit()), true, 46, paneR.size.x - 32); mm.fsize = 17; R.add_child(mm)

# ===================== tooltip =====================
func _close_tip() -> void:
	if tip: tip.queue_free(); tip = null

## 원칙 아이템 툴팁 (DB.item_lines + 소켓·룬워드)
func tip_d2(it: Dictionary) -> String:
	var P: Dictionary = G.P
	var d: Dictionary = it.d2.duplicate()
	if it.has("sockprops"): d.props = d.props + it.sockprops
	if it.has("rw"): d.rw = it.rw
	var lines: Array = DB.item_lines(d, P.lvl)
	var col := ItemCell.rcol(it).to_html(false)
	var s := "[font_size=19][color=#%s]%s[/color][/font_size]\n" % [col, it.n]
	if it.has("rw"):
		s += "[color=#a89878]%s · '%s'[/color]\n" % [DB.base_name(d.code), "".join(it.socks.map(func(c): return DB.base_name(c).replace(" 룬", "").replace(" Rune", "")))]
	lines = _tidy(lines)
	for i in range(2 if it.has("rw") else 1, lines.size()):
		var ln: Array = lines[i]
		var t: String = ln[0]; var c: String = ln[1]
		if t.begins_with("필요한 힘") and P.st.str < int(t.get_slice(":", 1)): c = "#e2554a"
		if t.begins_with("필요한 날램") and P.st.dex < int(t.get_slice(":", 1)): c = "#e2554a"
		if t.begins_with("필요한 레벨") and P.lvl < it.req: c = "#e2554a"
		s += "[color=%s]%s[/color]\n" % [c, t]
	if it.has("sk"):
		s += "[color=#a89878]홈 %d/%d%s[/color]\n" % [it.get("socks", []).size(), it.sk, (" · " + ", ".join(it.socks.map(func(c): return DB.base_name(c)))) if it.has("socks") and not it.socks.is_empty() else ""]
	s += _what(it)
	if d.q == "set" and d.has("set_name"):
		var si: Array = G.set_info.get(str(d.set_name), [0, DB.tab("setitems").filter(func(r): return str(r.get("set", "")) == str(d.set_name)).size()])
		s += "[color=#3ce03c]%s · %d/%d 착용 (2개부터 세트 보너스)[/color]\n" % [DB.nm("set", d.set_name), si[0], si[1]]
	if not G.can_equip(it) and D.BASES[it.b].has("slot"): s += "[color=#e2554a]착용할 수 없음[/color]\n"
	return s.strip_edges()

func tip_bbcode(it: Dictionary) -> String:
	if it.has("d2"): return tip_d2(it)
	var b: Dictionary = D.BASES[it.b]
	var col := ItemCell.rcol(it).to_html(false)
	var P: Dictionary = G.P
	var s := "[font_size=19][color=#%s]%s[/color][/font_size]\n" % [col, it.n]
	if it.b == "rune":
		var r: Dictionary = D.RUNES[it.rn]
		s += "[color=#a89878]룬 · %d번째[/color]\n" % (it.rn + 1)
		s += ("[color=#e2554a]" if P.lvl < r.lv else "") + "필요 레벨: %d" % r.lv + ("[/color]" if P.lvl < r.lv else "") + "\n"
		s += "[color=#a89878]무기[/color]\n"
		for k in r.w: s += "[color=#8d96ff]%s[/color]\n" % mt(k, r.w[k])
		s += "[color=#a89878]갑옷 · 투구 · 방패[/color]\n"
		for k in r.a: s += "[color=#8d96ff]%s[/color]\n" % mt(k, r.a[k])
		return s.strip_edges()
	if it.has("rw"):
		var rr := ""
		for w in G.RWD:
			if w.n == it.rw: rr = "".join(w.r.map(func(i): return D.RUNES[i].n))
		s += "[color=#a89878]%s · 룬 새김 · '%s'[/color]\n" % [b.n, rr]
	elif it.r >= 2: s += "[color=#a89878]%s · %s[/color]\n" % [b.n, "고유" if it.r == 3 else "희귀"]
	elif it.r == 1: s += "[color=#a89878]마법[/color]\n"
	if b.get("slot") == "weapon":
		var dm := D.dmg_of(it)
		s += "%s 피해: %d-%d\n[color=#a89878]공격 간격 %s초[/color]\n" % ["양손" if b.has("two") else "한손", dm[0], dm[1], str(b.spd)]
	if it.has("def"): s += "방어력: %d\n" % D.def_of(it)
	if b.has("blk"): s += "막기 확률: %d%%\n" % b.blk
	if b.str: s += ("[color=#e2554a]" if P.st.str < b.str else "") + "필요 힘: %d" % b.str + ("[/color]" if P.st.str < b.str else "") + "\n"
	if it.req > 1: s += ("[color=#e2554a]" if P.lvl < it.req else "") + "필요 레벨: %d" % it.req + ("[/color]" if P.lvl < it.req else "") + "\n"
	for k in MORDER:
		if it.m.get(k, 0): s += "[color=#8d96ff]%s[/color]\n" % mt(k, it.m[k])
	if it.has("sk"):
		s += "[color=#a89878]홈 %d/%d%s[/color]\n" % [it.so.size(), it.sk, (" · " + " ".join(it.so.map(func(i): return D.RUNES[i].n))) if not it.so.is_empty() else ""]
	return s.strip_edges()

func _tip_frame(w: float, r := Rect2()) -> PanelContainer:
	_close_tip()
	var pc := PanelContainer.new()
	var sb := StyleBoxEmpty.new(); sb.set_content_margin_all(24); pc.add_theme_stylebox_override("panel", sb)
	pc.custom_minimum_size.x = w
	pc.draw.connect(func():
		if not pc.has_meta("side"): pc.draw_rect(Rect2(-pc.position, size), Color(0, 0, 0, .6))
		pc.draw_rect(Rect2(Vector2(6, 6), pc.size - Vector2(12, 12)), Color("#0b0807")); Art.draw(pc, "panel_box", Rect2(Vector2.ZERO, pc.size)); pc.draw_rect(Rect2(Vector2(18, 18), pc.size - Vector2(36, 36)), Color(.03, .02, .018, .8)))
	if r.size.x > 0: pc.set_meta("side", r)
	add_child(pc); tip = pc; move_child(pc, -1)
	return pc

func _place_tip() -> void:
	if tip == null: return
	await get_tree().process_frame
	if tip == null: return
	if tip.has_meta("side"):
		var r: Rect2 = tip.get_meta("side"); tip.position = r.position; tip.size = r.size; tip.queue_redraw(); return
	tip.size = tip.get_combined_minimum_size()
	tip.position = ((size - tip.size) / 2).max(Vector2(6, 6)); tip.queue_redraw()

func _rich(t: String) -> RichTextLabel:
	var r := RichTextLabel.new(); r.bbcode_enabled = true; r.fit_content = true; r.text = t; r.scroll_active = false; r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_size_override("normal_font_size", 15); r.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.add_theme_constant_override("line_separation", 2)
	return r

## 지금 낀 것과의 차이 한 줄 (초록 = 좋아짐, 빨강 = 나빠짐)

func show_tip(it: Dictionary, src: String, slot: String) -> void:
	var P: Dictionary = G.P
	var side: Rect2 = paneL if src in ["inv", "charm", "cubebox"] else paneR
	_mark(body, it)
	var pc := _tip_frame(side.size.x, side); var v := vbox(); pc.add_child(v)
	var b: Dictionary = D.BASES[it.b]
	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(sc)
	var hb := hbox(); hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hb.add_theme_constant_override("separation", 14); sc.add_child(hb)
	var cur = null
	if src != "eq" and src != "meq" and b.has("slot"): cur = (P.merc.eq if page == "merc" and P.merc != null else P.eq).get("ring1" if b.slot == "ring" else b.slot)
	var main := vbox(); main.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hb.add_child(main)
	if cur == null:                       # 비교할 것이 없으면 그림을 크게
		var ic := Control.new(); ic.custom_minimum_size = Vector2(96, 96); hb.add_child(ic); hb.move_child(ic, 0)
		ic.draw.connect(func(): ItemCell.draw_icon(ic, it, Rect2(0, 0, 96, 96)))
	else: main.add_child(lab("고른 것", 13, Color("#b5a486")))
	main.add_child(_rich(tip_bbcode(it)))
	if cur != null:
		var cv := vbox(); cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; cv.modulate = Color(1, 1, 1, .82); hb.add_child(cv)
		cv.add_child(lab("지금 낀 것", 13, Color("#b5a486"))); cv.add_child(_rich(tip_bbcode(cur)))
		var df := _diff(it, cur)
		if df != "": v.add_child(_rich(df))
	var fl := HFlowContainer.new(); fl.add_theme_constant_override("h_separation", 5); fl.add_theme_constant_override("v_separation", 5); v.add_child(fl)
	var act := func(t: String, cb: Callable, pri := false, enabled := true):
		var bt := btn(t, func(): cb.call(); if tip != null and not tip.has_meta("keep"): _close_tip(); render(), pri, 40)
		bt.fsize = 15; bt.pad = 28; bt.disabled = not enabled; fl.add_child(bt)
	if src == "inv":
		if (it.b == "rune" or D.is_socketable(it)) and page == "inv": act.call("홈에 박기", func(): _socket_menu(it); tip.set_meta("keep", true), true)
		if it.has("d2") and not it.d2.id and it.d2.q in ["magic", "rare", "set", "unique"]:
			act.call("감정 (%d장)" % int(P.get("scr", {}).get("isc", 0)), func(): G.identify(it), true, int(P.get("scr", {}).get("isc", 0)) > 0)
		if b.has("slot"): act.call("장착", func(): G.equip(it), true, G.can_equip(it))
		if it.has("d2") and G.is_pot(it.d2.code):
			act.call("마시기", func(): P.inv.erase(it); G.quaff(it.d2.code), true)
			act.call("벨트에 넣기", func():
				var bi: int = G.belt_room(it.d2.code)
				if bi >= 0: P.belt[bi].append(it.d2.code); P.inv.erase(it)
				else: G.toast("벨트에 자리가 없습니다"))
		if G.is_charm(it): act.call("부적 주머니에 넣기", func(): _move(it, P.inv, P.charms, G.CHARM, "부적 주머니이 가득 찼습니다"), true)
		if int(P.get("cube", 0)): act.call("솥에 넣기", func(): _move(it, P.inv, P.cubebox, G.CUBE, "솥이 가득 찼습니다"))
		if page == "pig" and G.pig_eats(it): act.call("먹이기", func(): _feed([it]), true)
		if page in ["shop", "smith", "gamble"]: act.call("팔기 %d" % G.item_val(it), func(): G.sell_to(page, it))
		if page == "merc" and not G.merc.is_empty() and b.get("slot", "") in ["weapon","helm","armor"] and (b.slot != "weapon" or b.get("cat", "") == ("pole" if G.merc.get("melee", false) else "bow") or (G.merc.get("melee", false) and b.get("cat", "") == "spear")):
			act.call("길동무에게 장착", func():
				var sl: String = b.slot; var old = P.merc.eq.get(sl); P.inv.erase(it)
				if old != null and not G.place(P.inv, G.INV.x, G.INV.y, old): P.inv.append(it); G.toast("가방에 자리가 없습니다")
				else: P.merc.eq[sl] = it; G.merc_sync(); Sfx.play("equip"), true, G.merc.lvl >= it.req)
		if page == "stash":
			if G.stack_kind(it) != "": act.call("보석·룬 탭에 넣기", func(): G.stack_put(it, P.inv), true)
			act.call("보관함으로", func():
				if stash_tab in ["gems", "runes", "cons", "mats"]: stash_tab = "p"
				var lst: Array = stash_list()
				if G.place(lst, G.STASH.x, G.STASH.y, it): P.inv.erase(it)
				else: G.toast("이 보관함 칸이 가득 찼습니다"))
		act.call("잠금 해제" if it.get("lock", false) else "잠그기", func(): it.lock = not it.get("lock", false))
		if page == "inv": act.call("버리기", func(): P.inv.erase(it); G.drop(G.pl.x, G.pl.y, {"kind":"item","it":it}))
	elif src == "eq": act.call("해제", func(): G.unequip(slot), true)
	elif src == "belt":
		act.call("마시기", func(): P.belt[it.bcol].remove_at(it.brow); G.quaff(it.d2.code), true)
		act.call("가방으로", func():
			if G.place(P.inv, G.INV.x, G.INV.y, G.pot_item(it.d2.code)): P.belt[it.bcol].remove_at(it.brow)
			else: G.toast("가방이 가득 찼습니다"))
	elif src == "charm": act.call("가방으로", func(): _move(it, P.charms, P.inv, G.INV, "가방이 가득 찼습니다"), true)
	elif src == "cubebox": act.call("가방으로", func(): _move(it, P.cubebox, P.inv, G.INV, "가방이 가득 찼습니다"), true)
	elif src == "gamble":
		act.call("사기 %d" % it.gamble, func(): G.gamble(it), true, P.gold >= it.gamble)
	elif src == "stash":
		act.call("가방으로", func():
			var t: Array = P.inv.duplicate()
			if G.place(t, G.INV.x, G.INV.y, it): P.inv = t; stash_list().erase(it)
			else: G.toast("가방이 가득 찼습니다"), true)
	elif src == "meq":
		act.call("벗기기", func():
			if G.place(P.inv, G.INV.x, G.INV.y, it): P.merc.eq.erase(slot); G.merc_sync()
			else: G.toast("가방이 가득 찼습니다"), true)
	elif src == "stock":
		var pr: int = G.buy_val(it)
		act.call("사기 %d" % pr, func():
			var t: Array = P.inv.duplicate()
			if P.gold < pr: G.toast("금화가 부족합니다")
			elif G.place(t, G.INV.x, G.INV.y, it):
				P.inv = t; P.gold -= pr; Sfx.play("coin")
				if G.trade.has(page): G.trade[page][it.get("vtab", "w")].erase(it)
				it.erase("vtab"); it.erase("sold")
			else: G.toast("가방이 가득 찼습니다"), true, P.gold >= pr)
	act.call("닫기", func(): pass)
	_place_tip()
	(fl.get_child(0) as Control).grab_focus.call_deferred() if G.has_meta("pad") else null

func _move(it: Dictionary, from: Array, to: Array, sz: Vector2i, full: String) -> void:
	if G.place(to, sz.x, sz.y, it): from.erase(it); Sfx.play("pick"); G.recalc()
	else: G.toast(full)

func _socket_menu(rune: Dictionary) -> void:
	var c2 := []
	for i in G.P.inv:
		if i.has("sk") and i.so.size() < i.sk: c2.append([i, "가방"])
	for s in G.P.eq:
		var i: Dictionary = G.P.eq[s]
		if i.has("sk") and i.so.size() < i.sk: c2.append([i, "장착"])
	var items := []
	for e in c2: items.append(["%s · %s · 홈 %d/%d" % [e[0].n, e[1], e[0].so.size(), e[0].sk], func(): G.insert_rune(rune, e[0]); _close_tip(); render()])
	_menu(rune.n + " 박을 곳", "한 번 박으면 뺄 수 없습니다. 일반 장비에 룬을 맞는 순서로 박으면 룬 새김가 됩니다", items, "빈 홈이 있는 장비가 없습니다")

func _confirm(q: String, yes: Callable) -> void:
	var pc := _tip_frame(420); var v := vbox(); pc.add_child(v)
	v.add_child(ctext(q, 17, Color("#ffd28a")))
	var row := hbox(); row.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(row)
	var y := btn("예", func(): yes.call(); _close_tip(); render(), true, 44, 110); y.fsize = 17; row.add_child(y)
	var n := btn("아니오", func(): _close_tip(); render(), false, 44, 110); n.fsize = 17; row.add_child(n)
	_place_tip()
	if G.has_meta("pad"): y.grab_focus.call_deferred()

func _menu(title: String, sub: String, items: Array, empty: String) -> void:
	var pc := _tip_frame(440); var v := vbox(); pc.add_child(v)
	v.add_child(head(title)); v.add_child(cdim(sub))
	if items.is_empty(): v.add_child(lab(empty, 13))
	for e in items: v.add_child(btn(e[0], e[1], false, 34))
	v.add_child(btn("취소", func(): _close_tip(); render()))
	_place_tip()
	if G.has_meta("pad"): (v.get_child(2) as Control).grab_focus.call_deferred()

func _well(ci: CanvasItem, r: Rect2) -> void:
	var p := Art.ps(2)
	ci.draw_rect(r, Color(.02, .015, .012, .78))
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x, p)), Color(0, 0, 0)); ci.draw_rect(Rect2(r.position, Vector2(p, r.size.y)), Color(0, 0, 0))
	ci.draw_rect(Rect2(r.position + Vector2(0, r.size.y - p), Vector2(r.size.x, p)), Color("#5c4634")); ci.draw_rect(Rect2(r.position + Vector2(r.size.x - p, 0), Vector2(p, r.size.y)), Color("#4a3829"))
	ci.draw_rect(Rect2(r.position + Vector2(p, p), Vector2(r.size.x - p * 2, p)), Color("#2a1f18")); ci.draw_rect(Rect2(r.position + Vector2(p, p), Vector2(p, r.size.y - p * 2)), Color("#2a1f18"))

static func _num(n: int) -> String:
	var s := str(n); var o := ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0: o += ","
		o += s[i]
	return o

func npc_title() -> String: return {"shop": "약방", "smith": "땜질터", "gamble": "떠돌이 상인", "merc": "길동무", "sage": "화로지기", "stash": "보관함", "wp": "화로", "magic": "마법상", "pig": "돼지"}.get(page, "")

## r 안에 세로 상자를 놓음 (가운데 정렬 없이 위에서부터)

func _box(r: Rect2, sep := 6) -> VBoxContainer:
	var v := vbox(); v.position = r.position; v.size = r.size; v.add_theme_constant_override("separation", sep); body.add_child(v); return v

func _page_inv() -> void:
	var P: Dictionary = G.P
	var side := 132.0; var low := 78.0
	var u := floorf(minf((paneL.size.x - side - 26) / 9.0, (paneL.size.y - low - 12) / 7.0))
	var d := doll(u); d.position = paneL.position + Vector2(10 + maxf(0, (paneL.size.x - side - 26 - 9 * u) / 2), 8); body.add_child(d)
	# 오른쪽 옆: 지금 능력 요약과 벨트
	var v := _box(Rect2(paneL.end.x - side - 8, paneL.position.y + 10, side, paneL.size.y - low - 14), 5)
	v.add_child(kv("피해", "%d-%d" % [P.st.dmin, P.st.dmax])); v.add_child(kv("방어력", str(P.st.def))); v.add_child(kv("생명력", str(P.st.maxLife))); v.add_child(kv("마나", str(P.st.maxMana)))
	var rows: int = G.belt_rows(); var bl := []
	for ci in 4:
		for ri in P.belt[ci].size():
			var pi := G.pot_item(P.belt[ci][ri]); pi.gx = ci; pi.gy = rows - 1 - ri; pi.bcol = ci; pi.brow = ri; bl.append(pi)
	var sp := Control.new(); sp.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(sp)
	v.add_child(ctext("벨트", 14, Color("#f0c27a")))
	v.add_child(grid(bl, 4, rows, "belt", floorf(minf(side / 4.0, (paneL.size.y - low - 140) / 4.0))))
	# 아래: 무기 두 벌 · 주문서 · 열쇠
	var y := paneL.end.y - low + 2
	var ws := int(P.get("wset", 0)); var e2: Dictionary = P.get("eq2", {})
	var names := ["", ""]
	names[ws] = str(P.eq.weapon.n) if P.eq.get("weapon") != null else "맨손"; names[1 - ws] = str(e2.weapon.n) if e2.get("weapon") != null else "비어 있음"
	for i in 2:
		var ii := i
		var b := UTile.new("%d번  %s" % [i + 1, names[i]], i == ws, "tab"); b.fsize = 13; b.clip = true
		b.position = Vector2(paneL.position.x + 10, y + i * 35); b.size = Vector2(196, 32); b.custom_minimum_size = b.size
		b.pressed.connect(func(): if int(G.P.get("wset", 0)) != ii: G.swap_weapons(); render())
		body.add_child(b)
	var cx := paneL.position.x + 216; var cw := (paneL.end.x - 8 - cx) / 3.0
	for i in 3:
		var k: Array = [["item_scroll_tp", int(P.scr.get("tsc", 0)), "귀환"], ["item_scroll_id", int(P.scr.get("isc", 0)), "감정"], ["item_key", int(P.get("keys", 0)), "열쇠"]][i]
		var t := Control.new(); t.position = Vector2(cx + i * cw, y); t.size = Vector2(cw - 4, 67); t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.draw.connect(func():
			_well(t, Rect2(Vector2.ZERO, t.size)); Art.icon(t, k[0], Vector2(t.size.x * .32, 25), 32)
			t.draw_string(font_b, Vector2(t.size.x * .56, 33), str(k[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("#f4ead2"))
			t.draw_string(font, Vector2(0, 59), k[2], HORIZONTAL_ALIGNMENT_CENTER, t.size.x, 13, Color("#b5a486")))
		body.add_child(t)

## 오른쪽 가방: 위에 칸, 아래 한 줄에 가방·참·큐브 바꾸기와 자동 정리

func _bag_side() -> void:
	var P: Dictionary = G.P
	var gx := paneR.position.x + (paneR.size.x - c * G.INV.x) / 2; var gy := paneR.position.y + 8
	var g: Control
	match inv_tab:
		"charm":
			g = grid(P.charms, G.CHARM.x, G.CHARM.y, "charm"); g.position = Vector2(gx, gy)
			var h := ctext("참은 여기 넣어야 효과가 생깁니다.\n가방의 참을 두 번 누르면 바로 옮겨집니다.", 14, Color("#b5a486")); h.position = Vector2(gx, gy + c * G.CHARM.y + 24); h.size = Vector2(c * G.INV.x, 50); body.add_child(h)
		"cube":
			var cc := floorf((paneR.size.y - 130) / G.CUBE.y)
			g = grid(P.cubebox, G.CUBE.x, G.CUBE.y, "cubebox", cc); g.position = Vector2(paneR.get_center().x - cc * G.CUBE.x / 2, gy)
			var row := hbox(); row.alignment = BoxContainer.ALIGNMENT_CENTER; row.position = Vector2(gx, gy + cc * G.CUBE.y + 14); row.size = Vector2(c * G.INV.x, 42); body.add_child(row)
			var go := btn("변환", func(): G.cube(P.cubebox.duplicate(), P.cubebox, G.CUBE.x, G.CUBE.y); render(), true, 40, 130); go.disabled = P.cubebox.is_empty(); row.add_child(go)
			var back := btn("모두 가방으로", _cube_back, false, 40, 150); back.disabled = P.cubebox.is_empty(); row.add_child(back)
		_:
			g = grid(P.inv, G.INV.x, G.INV.y, "inv"); g.position = Vector2(gx, gy)
	g.size = g.custom_minimum_size; body.add_child(g)
	var bar := hbox(); bar.position = Vector2(gx, paneR.end.y - 37); bar.size = Vector2(c * G.INV.x, 32); bar.add_theme_constant_override("separation", 4); body.add_child(bar)
	var tabs := [["bag", "가방"], ["charm", "부적 %d" % P.charms.size()]]
	if int(P.get("cube", 0)): tabs.append(["cube", "솥"])
	for t in tabs:
		var k: String = t[0]; var b := UTile.new(t[1], k == inv_tab, "tab"); b.fsize = 14; b.custom_minimum_size = Vector2(74, 32)
		b.pressed.connect(func(): if k != inv_tab: Sfx.play("ui"); _close_tip(); inv_tab = k; render()); bar.add_child(b)
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bar.add_child(sp)
	if page in ["shop", "smith", "gamble", "magic"]:
		var jv: int = _junk().reduce(func(a, i): return a + G.item_val(i), 0)
		var sb0 := btn("잡템 팔기 +%s" % _num(jv) if jv > 0 else "잡템 없음", _sell_all, false, 32); sb0.fsize = 14; sb0.disabled = jv == 0; bar.add_child(sb0)
	var sb := btn("정리", _sort_bag, false, 32, 64); sb.fsize = 14; bar.add_child(sb)

func _junk() -> Array:
	return G.P.inv.filter(func(it): return not it.get("lock", false) and it.r == 0 and it.b != "rune" and not it.has("rw") and not it.has("sk") and not (it.has("d2") and DB.base_kind(it.d2.code) == "m"))

func _npc_side(art: String, nm: String, say: String) -> VBoxContainer:
	var r := Rect2(paneL.position.x + 8, paneL.position.y + 8, SIDE_W, paneL.size.y - 16)
	var f := Control.new(); f.position = r.position; f.size = Vector2(SIDE_W, 84); f.mouse_filter = Control.MOUSE_FILTER_IGNORE; f.clip_contents = true
	f.draw.connect(func():
		_well(f, Rect2(Vector2.ZERO, f.size))
		var pn := "px_npc%d_%s" % [int(G.P.act), {"npc_healer": "potion", "npc_elder": "magic"}.get(art, art.trim_prefix("npc_"))]; var t := Art.tex(art)
		if int(G.P.act) > 1 and page != "sage" and Art.has(pn):      # 2막부터는 마을에 서 있는 그 사람 그림으로 상반신
			t = Art.tex(pn); var c := int(t.get_height() / 8.0); var im := t.get_image(); if im.is_compressed(): im.decompress()
			var u := im.get_region(Rect2i(0, Art.dir8(1, 1) * c, c, c)).get_used_rect(); f.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; var k := 2.0; var hh := minf(u.size.y, 40)
			f.draw_texture_rect_region(t, Rect2(SIDE_W / 2 - u.size.x * k / 2, 4, u.size.x * k, hh * k), Rect2(u.position.x, Art.dir8(1, 1) * c + u.position.y, u.size.x, hh))
		elif t: var k := Art.ps(5); f.draw_texture_rect(t, Rect2(SIDE_W / 2 - t.get_width() * k / 2, 4 - 6 * k, t.get_width() * k, t.get_height() * k), false)
		f.draw_rect(Rect2(0, 60, SIDE_W, 24), Color(0, 0, 0, .72))
		f.draw_string(font_b, Vector2(0, 77), nm, HORIZONTAL_ALIGNMENT_CENTER, SIDE_W, 14, Color("#f0c27a")))
	body.add_child(f)
	var v := _box(Rect2(r.position.x, r.position.y + 90, SIDE_W, r.size.y - 90), 6)
	if say != "": var l := ctext(say, 13, Color("#d8c8a0")); v.add_child(l)
	return v

## 그림 + 값 버튼 (물약·주문서 사기)

func _buy_tile(icon: String, t: String, sub: String, cb: Callable, on := true) -> Button:
	var b := Button.new(); b.flat = true; b.custom_minimum_size = Vector2(73, 60); b.disabled = not on; b.focus_mode = Control.FOCUS_ALL
	b.draw.connect(func():
		var m := Color(.5, .48, .46) if not on else (Color(.8, .75, .7) if b.is_pressed() else Color(1.1, 1.05, 1))
		Art.draw(b, "btn_small", Rect2(Vector2.ZERO, b.size), m); Art.icon(b, icon, Vector2(20, 22), 27, m)
		b.draw_string(font_b, Vector2(36, 28), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#f0cf7a") if on else Color("#8a7a60"))
		b.draw_string(font, Vector2(0, 50), sub, HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 12, Color("#e8dcc0")))
	b.button_down.connect(b.queue_redraw); b.button_up.connect(b.queue_redraw)
	b.pressed.connect(func(): if not _dragged: Sfx.play("ui"); cb.call(); render())
	return b

## 돼지: 왼쪽에 큰 그림과 자란 정도, 오른쪽은 가방. 두 번 누르면 먹음
var pig_say := ""
func _feed(list: Array, sure := false) -> void:
	var L := list.filter(func(it): return G.pig_eats(it) and not it.get("lock", false))
	if L.is_empty(): G.toast("잠긴 물건은 먹이지 않습니다" if not list.is_empty() and list[0].get("lock", false) else "킁킁... 쇠가 아니면 안 먹습니다"); return
	if not sure and L.any(func(it): return int(it.r) >= 2 or it.has("rw")):
		_confirm.call_deferred("귀한 물건입니다. 정말 먹일까요?", func(): _feed(L, true)); return
	var n := L.size(); var got: Array = G.pig_feed(L)
	pig_say = ("와드득! %d개를 먹었습니다." % n) + ("\n뱉은 것: " + ", ".join(got.slice(0, 4)) + (" 외 %d개" % (got.size() - 4) if got.size() > 4 else "") if not got.is_empty() else "")
	render()
func _page_pig() -> void:
	var st: int = G.pig_stage(); var g: Dictionary = G.pig(); var r := paneL.grow(-10); var ph := r.size.y - 176
	var f := Control.new(); f.position = r.position; f.size = Vector2(r.size.x, ph); f.mouse_filter = Control.MOUSE_FILTER_IGNORE; f.clip_contents = true; body.add_child(f)
	f.draw.connect(func():
		_well(f, Rect2(Vector2.ZERO, f.size)); f.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var id: String = ["px_m_pigs", "px_m_pigh", "px_m_pigi"][st]; var t := Art.tex(id); var cc := float(Art.slots[id].cell); var k: float = minf(ph * .9 / cc, r.size.x * .8 / cc) * [.72, .9, 1.0][st]
		f.draw_set_transform(Vector2(r.size.x / 2, ph * .86), 0, Vector2(1, .3)); f.draw_circle(Vector2.ZERO, cc * k * .4, Color(0, 0, 0, .5)); f.draw_set_transform(Vector2.ZERO)
		f.draw_texture_rect_region(t, Rect2(r.size.x / 2 - cc * k / 2, ph * .9 - cc * k, cc * k, cc * k), Rect2(0, cc, cc, cc)))
	var v := _box(Rect2(r.position.x, r.position.y + ph + 6, r.size.x, 170), 6)
	var lo: int = [0, G.PIG_UP[0], G.PIG_UP[1]][st]; var hi: int = [G.PIG_UP[0], G.PIG_UP[1], G.PIG_UP[1]][st]
	var bar := Control.new(); bar.custom_minimum_size = Vector2(r.size.x, 26); v.add_child(bar)
	bar.draw.connect(func():
		var k := clampf(float(int(g.fed) - lo) / maxf(1, hi - lo), 0, 1) if st < 2 else 1.0
		bar.draw_rect(Rect2(0, 0, r.size.x, 26), Color("#14100c")); bar.draw_rect(Rect2(2, 2, (r.size.x - 4) * k, 22), Color("#a0522a")); bar.draw_rect(Rect2(2, 2, (r.size.x - 4) * k, 8), Color("#c8743c")); bar.draw_rect(Rect2(0, 0, r.size.x, 26), Color("#5a4630"), false, 1.5)
		bar.draw_string_outline(font_b, Vector2(0, 19), "%s · %s" % [G.PIG_NAME[st], "다 자람" if st == 2 else "먹은 쇠 %d / %d" % [int(g.fed), hi]], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 15, 5, Color.BLACK)
		bar.draw_string(font_b, Vector2(0, 19), "%s · %s" % [G.PIG_NAME[st], "다 자람" if st == 2 else "먹은 쇠 %d / %d" % [int(g.fed), hi]], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 15, Color("#ffe6b8")))
	var say: String = pig_say if pig_say != "" else ["안 쓰는 장비를 두 번 누르면 먹습니다.\n많이 먹으면 자라고, 가끔 보석이나 룬을 뱉습니다.", "등에 쇠가 돋았습니다. 아직도 배가 고픈 눈치입니다.", "야영지 울타리 밑에 굴을 팠습니다. 먹이면 계속 물건을 뱉습니다."][st]
	var l := ctext(say, 15, Color("#d8c8a0")); l.custom_minimum_size = Vector2(r.size.x, 48); v.add_child(l)
	var J := _junk().filter(func(it): return G.pig_eats(it)); var b := btn("잡템 모두 먹이기 (%d개)" % J.size() if not J.is_empty() else "먹일 잡템 없음", func(): _feed(J), not J.is_empty(), 44, r.size.x); b.fsize = 17; b.disabled = J.is_empty(); v.add_child(b)

func _page_vendor() -> void:
	var P: Dictionary = G.P; var v: VBoxContainer
	match page:
		"shop":
			v = _npc_side("npc_healer", npc_n("healer").get_slice(" ", 1), "")
			var gc := GridContainer.new(); gc.columns = 2; gc.add_theme_constant_override("h_separation", 6); gc.add_theme_constant_override("v_separation", 6); v.add_child(gc)
			var s: String = "2" if P.lvl >= 10 else "1"
			gc.add_child(_buy_tile("item_pot_hp_s", str(G.pot_price("hp" + s)), "치유 물약", func(): G.buy_pot("hp" + s), P.gold >= G.pot_price("hp" + s)))
			gc.add_child(_buy_tile("item_pot_mp_s", str(G.pot_price("mp" + s)), "마나 물약", func(): G.buy_pot("mp" + s), P.gold >= G.pot_price("mp" + s)))
			gc.add_child(_buy_tile("item_scroll_tp", "100", "귀환 %d장" % int(P.scr.get("tsc", 0)), func(): G.buy_scroll("tsc"), P.gold >= 100))
			gc.add_child(_buy_tile("item_scroll_id", "80", "감정 %d장" % int(P.scr.get("isc", 0)), func(): G.buy_scroll("isc"), P.gold >= 80))
			gc.add_child(_buy_tile("item_key", "45", "열쇠 %d개" % int(P.get("keys", 0)), func(): G.buy_key(), P.gold >= 45))
		"smith":
			if G.stocks.smith.is_empty(): G.refresh_stock()
			v = _npc_side("npc_smith", npc_n("smith").get_slice(" ", 1), "\"무기든 갑옷이든 고쳐 주지. 부서진 장비는 아무 힘도 못 써.\"")
			var rc: int = G.repair_all_cost()
			var rb := btn("모두 수리 %s" % _num(rc) if rc > 0 else "수리할 것 없음", func(): G.repair_all(); render(), rc > 0, 40, SIDE_W); rb.fsize = 15; rb.disabled = rc == 0 or P.gold < rc; v.add_child(rb)
			if P.get("imbue", 0): v.add_child(btn("보석 조각 박기 (1회)", _imbue_menu, true, 40, SIDE_W))
		"gamble":
			if G.stocks.gamble.is_empty(): G.refresh_stock()
			v = _npc_side("npc_gambler", npc_n("gambler").get_slice(" ", 2) if npc_n("gambler").get_slice_count(" ") > 2 else npc_n("gambler"), "\"운을 시험해 보겠소? 사 보기 전엔 뭐가 나올지 아무도 모르지.\"")
			v.add_child(cdim("무엇이 나올지 모릅니다. 가끔 희귀 장비가, 아주 드물게 고유 장비가 나옵니다."))
		_:
			v = _npc_side("npc_elder", npc_n("elder") if int(G.P.act) != 1 else "", "\"별이 이상하게 움직이고 있소. 골라 보시오.\"" if act2() else "\"서리가 밤새 그려 놓은 거예요. 하나 골라 보세요.\"" if int(G.P.act) == 5 else "\"유리에 불씨를 가둬 봤어요. 조심히 들어요.\"" if int(G.P.act) == 4 else "\"등대에 떠밀려 온 것들이에요. 골라 보세요.\"")
	_vendor_grid(page, page == "gamble")

func _page_sage() -> void:
	var v := _npc_side("npc_elder", str(G.NPC_NAME.elder).get_slice(" ", 1), "\"그 물건들, 이 늙은이가 공짜로 봐 주겠네.\"")
	var un: int = G.P.inv.filter(func(i): return i.has("d2") and not i.d2.id).size()
	var ib := btn("모두 감정 (%d개)" % un if un else "감정할 것 없음", _sage_id, un > 0, 44, SIDE_W); ib.fsize = 15; ib.disabled = un == 0; v.add_child(ib)
	var q := _box(Rect2(paneL.position.x + SIDE_W + 24, paneL.position.y + 14, paneL.size.x - SIDE_W - 40, paneL.size.y - 28), 9)
	q.add_child(head("야영지 소식" if int(G.P.act) == 1 else "마을 소식"))
	for e in G.act_quests(int(G.P.get("act", 1))):
		var st: int = G.P.q.get(e.k, 0)
		var r := kv(e.n, ["아직 모름", "진행 중", "보고하세요", "완료"][st], 15); (r.get_child(1) as Label).add_theme_color_override("font_color", [Color("#7a6c58"), Color("#f4ead2"), Color("#ffb867"), Color("#9ac07a")][st]); q.add_child(r)

static func toggle(on: bool, cb: Callable) -> Button:
	var b := Button.new(); b.flat = true; b.custom_minimum_size = Vector2(92, 40); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.draw.connect(func():
		var f: Font = UTile.font
		Art.draw(b, "win_tab", Rect2(0, 4, 92, 32), Color(.55, .5, .46)); Art.draw(b, "btn_menu" if on else "btn_small", Rect2(46 if on else 0, 2, 46, 36), Color(1.6, 1.3, 1.1) if on else Color(.9, .85, .8))
		b.draw_string(f, Vector2(0, 26), "켬" if on else "", HORIZONTAL_ALIGNMENT_CENTER, 138 if on else 46, 15, Color("#ffe0a0")); b.draw_string(f, Vector2(0, 26), "" if on else "끔", HORIZONTAL_ALIGNMENT_CENTER, 46, 15, Color("#b5a486")))
	b.pressed.connect(func(): Sfx.play("ui"); cb.call())
	return b

static func skin_slider(s: HSlider) -> void:
	var tr := StyleBoxFlat.new(); tr.bg_color = Color("#080605"); tr.border_color = Color("#5c4634"); tr.set_border_width_all(1); tr.content_margin_top = 5; tr.content_margin_bottom = 5
	var fl := StyleBoxFlat.new(); fl.bg_color = Color("#9a3a20"); fl.border_color = Color("#5c4634"); fl.set_border_width_all(1); fl.content_margin_top = 5; fl.content_margin_bottom = 5
	s.add_theme_stylebox_override("slider", tr); s.add_theme_stylebox_override("grabber_area", fl); s.add_theme_stylebox_override("grabber_area_highlight", fl)
	var im := Image.create(18, 28, false, Image.FORMAT_RGBA8); im.fill(Color("#0a0706")); im.fill_rect(Rect2i(2, 2, 14, 24), Color("#8a7a68")); im.fill_rect(Rect2i(2, 2, 14, 3), Color("#c8b8a0")); im.fill_rect(Rect2i(2, 23, 14, 3), Color("#54483c")); im.fill_rect(Rect2i(8, 7, 2, 14), Color("#3a3028"))
	var tx := ImageTexture.create_from_image(im)
	for k in ["grabber", "grabber_highlight", "grabber_disabled"]: s.add_theme_icon_override(k, tx)

## 아이템 설명 카드: 누른 물건의 반대쪽 칸에 뜸 → 가방이 가려지지 않아 다른 물건을 이어서 눌러 볼 수 있음

func _diff(it: Dictionary, cur: Dictionary) -> String:
	if it.has("d2") and not it.d2.id: return ""
	var o := []; var b: Dictionary = D.BASES[it.b]
	var add := func(nm: String, v: float, u := ""): if absf(v) >= .5: o.append("[color=%s]%s %s%d%s[/color]" % ["#7ad06a" if v > 0 else "#ff7a68", nm, "+" if v > 0 else "-", int(absf(roundf(v))), u])
	var sx := _shown(it); var sy := _shown(cur)
	if b.slot == "weapon": add.call("평균 피해", sx.dmg - sy.dmg)
	if sx.def > 0 or sy.def > 0: add.call("방어력", sx.def - sy.def)
	for k in [["life", "생명력", ""], ["mana", "마나", ""], ["str", "힘", ""], ["dex", "날램", ""], ["vit", "체력", ""], ["fres", "불 저항", "%"], ["cres", "추위 저항", "%"], ["lres", "번개 저항", "%"], ["mf", "아이템 발견", "%"]]: add.call(k[1], float(it.m.get(k[0], 0)) - float(cur.m.get(k[0], 0)), k[2])
	return "[font_size=14]바꾸면  " + "  ".join(o) + "[/font_size]" if o.size() else "[font_size=14][color=#b5a486]지금 것과 차이가 없습니다[/color][/font_size]"

## 고른 칸 표시
func _mark(n: Node, it) -> void:
	for ch in n.get_children():
		if ch is ItemCell: ch.selected = ch.it != null and is_same(ch.it, it); ch.queue_redraw()
		else: _mark(ch, it)

## 화면에 적힌 피해·방어 숫자 그대로 (비교용)
func _shown(it: Dictionary) -> Dictionary:
	var o := {"dmg": 0.0, "def": 0.0}
	if not it.has("d2"): var x := D.dmg_of(it) if D.BASES[it.b].get("slot", "") == "weapon" else [0, 0]; o.dmg = (x[0] + x[1]) / 2.0; o.def = float(D.def_of(it)); return o
	for l in DB.item_lines(it.d2, G.P.lvl):
		var t: String = l[0]
		if t.begins_with("한손 피해:") or t.begins_with("양손 피해:"): var a := t.get_slice(":", 1).split("-"); o.dmg = (float(a[0]) + float(a[1])) / 2.0
		elif t.begins_with("방어:"): o.def = float(t.get_slice(":", 1))
	return o

## 말 통일(데미지→피해 등) + 같은 능력치 두 줄은 더해서 한 줄로
const WORDS := [["피해", "피해"], ["파이어", "불"], ["콜드", "추위"], ["라이트닝", "번개"], ["포이즌", "독"], ["공격등급", "명중률"], ["공격속도 증가", "공격 속도"], ["공격저지 성공율 증가", "막기 확률"], ["방어 상승", "방어력"], ["미확인", "감정하지 않음"], ["착용 가능한", "필요한"], ["날램", "날램"]]
func _tidy(lines: Array) -> Array:
	var out := []; var at := {}; var re := RegEx.create_from_string("^([^0-9+]*)\\+([0-9]+)(%?)$")
	for l in lines:
		var t: String = l[0]
		for w in WORDS: t = t.replace(w[0], w[1])
		var m := re.search(t); var k := m.get_string(1) + m.get_string(3) if m else ""
		if m and at.has(k): var i: int = at[k][0]; at[k][1] += int(m.get_string(2)); out[i][0] = "%s+%d%s" % [m.get_string(1), at[k][1], m.get_string(3)]; continue
		if m: at[k] = [out.size(), int(m.get_string(2))]
		out.append([t, l[1]])
	return out

## 룬·보석은 박았을 때 효과, 물약은 쓰임새
func _what(it: Dictionary) -> String:
	var c: String = it.d2.code; var g := DB.row("gems", "code", c)
	if not g.is_empty():
		var s := ""
		for e in [["weapon", "무기"], ["helm", "투구·갑옷"], ["shield", "방패"]]:
			var ps := []
			for i in range(1, 4):
				var mc = g.get(e[0] + "Mod%dCode" % i)
				if mc == null: continue
				for st in DB.roll_prop(str(mc), g.get(e[0] + "Mod%dParam" % i), g.get(e[0] + "Mod%dMin" % i), g.get(e[0] + "Mod%dMax" % i)):
					var tx: String = DB.stat_line(st, G.P.lvl)
					if st.s in ["mindamage", "maxdamage"]: tx = ("최소" if st.s == "mindamage" else "최대") + " 피해 +%d" % int(st.v)
					elif st.s in DB.ELEM_DMG:
						if st.s.ends_with("length"): continue
						tx = "%s %s 피해 %d" % ["최소" if st.s.ends_with("mindam") else "최대", {"fire": "불", "cold": "추위", "light": "번개", "poison": "독", "magic": "마법"}.get(st.s.replace("mindam", "").replace("maxdam", ""), ""), int(st.v)]
					if tx != "": ps.append(tx)
			if ps.size(): s += "[color=#b5a486]%s[/color]  [color=#8d96ff]%s[/color]\n" % [e[1], ", ".join(_tidy(ps.map(func(x): return [x, ""])).map(func(x): return x[0]))]
		return "홈에 박으면\n" + s if s != "" else ""
	for e in [["hp", "생명력을 서서히 채웁니다."], ["mp", "마나를 서서히 채웁니다."], ["rv", "생명력과 마나를 바로 채웁니다."], ["vps", "잠시 지치지 않고 달립니다."], ["yps", "독을 풀고 독 저항을 올립니다."], ["wms", "얼어붙은 몸을 녹이고 추위 저항을 올립니다."], ["cm", "부적 주머니에 넣어 두면 효과가 납니다."]]:
		if c.begins_with(e[0]): return "[color=#d8c8a0]%s[/color]\n" % e[1]
	return ""

## 기록: 4·5막에서 주운 글 다시 읽기. 못 찾은 것은 어느 지역에 있는지만 보임
func _page_memo() -> void:
	var K: Array = G.Tales.MEMO.keys(); var got: Array = G.P.get("memo", []); var n := 0
	var gw := (paneL.size.x - 16 - 12) / 3.0; var gy := paneL.position.y + 50; var gh := (paneL.end.y - gy - 8 - 7 * 5) / 8.0
	if sel_quest >= K.size(): sel_quest = 0
	for z in K:
		var M: Array = G.Tales.MEMO[z]; var has: bool = got.has(M[0]); var k := n
		var t := UTile.new(M[1] if has else DB.area_name(z), sel_quest == k, "sq"); t.fsize = 15
		t.edge = Color("#b08a4a") if has else Color("#3a2e20"); t.col = Color("#f4ead2") if has else Color("#94846a")
		t.position = Vector2(paneL.position.x + 8 + (n % 3) * (gw + 6), gy + (n / 3) * (gh + 5)); t.size = Vector2(gw, gh); t.custom_minimum_size = t.size
		t.pressed.connect(func(): if not _dragged: Sfx.play("ui"); sel_quest = k; render())
		body.add_child(t); n += 1
	var R := _box(Rect2(paneR.position + Vector2(18, 18), paneR.size - Vector2(36, 36)), 12); var m: Array = G.Tales.MEMO[K[sel_quest]]; var h: bool = got.has(m[0])
	var hl := head(m[1] if h else "아직 못 찾은 기록"); hl.add_theme_font_size_override("font_size", 21); R.add_child(hl); R.add_child(ctext(DB.area_name(K[sel_quest]), 15, Color("#b5a486"))); R.add_child(HSeparator.new())
	var ml := lab(m[2] if h else "이 지역 어딘가에 떨어져 있습니다.", 17, Color("#f4ead2") if h else Color("#a89878")); ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; R.add_child(ml)
