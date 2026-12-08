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
const TITLES := {"inv":"가방","shop":"치유사 오르사","stash":"보관함","smith":"대장장이 그라엔","merc":"용병대장 카이라","char":"능력치","skills":"기술 · 잿불 투사",
	"quest":"임무","wp":"길목석","cfg":"설정","gamble":"떠돌이 상인 게른","sage":"현자 케일"}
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
		"fdmg": return "화염 피해 %d-%d 추가" % [ceili(v/2.0), v]
		"str": return "힘 +%d" % v
		"dex": return "민첩 +%d" % v
		"vit": return "활력 +%d" % v
		"life": return "생명력 +%d" % v
		"leech": return "타격 시 생명력 %d%% 흡수" % v
		"ias": return "공격 속도 +%d%%" % v
		"fr": return "이동 속도 +%d%%" % v
		"fres": return "화염 저항 +%d%%" % v
		"cres": return "냉기 저항 +%d%%" % v
		"lres": return "번개 저항 +%d%%" % v
		"regen": return "생명력 재생 +%d" % v
		"blk": return "막기 확률 +%d%%" % v
		"allskill": return "모든 기술 레벨 +%d" % v
	return k

static func sk_desc(i: int, l: int) -> String:
	return "\n".join(G.sks.desc(i, l))

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	font = load("res://fonts/NanumMyeongjo-Bold.ttf"); font_b = load("res://fonts/NanumMyeongjo-ExtraBold.ttf")
	var th := Theme.new()
	th.default_font = font; th.default_font_size = 14
	th.set_color("font_color", "Label", Color("#e8dcc0"))
	th.set_color("default_color", "RichTextLabel", Color("#e8dcc0"))
	th.set_font("normal_font", "RichTextLabel", font); th.set_font("bold_font", "RichTextLabel", font_b)
	th.set_constant("separation", "VBoxContainer", 6); th.set_constant("separation", "HBoxContainer", 8)
	theme = th
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	for a in [["ui_cancel", JOY_BUTTON_B], ["ui_accept", JOY_BUTTON_A]]:
		var e := InputEventJoypadButton.new(); e.button_index = a[1]
		if not InputMap.action_has_event(a[0], e): InputMap.action_add_event(a[0], e)

func open(k: String) -> void:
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
const TABS := [["char","능력치"],["inv","가방"],["skills","기술"],["quest","임무"],["cfg","설정"]]
const NPC_TAB := {"magic":"마법상","shop":"상인","stash":"보관함","smith":"대장장이","merc":"용병","wp":"길목석","gamble":"도박","sage":"현자"}
var inv_tab := "bag"      # 가방 위 탭: bag 10×8 | charm 10×4 | cube 3×4 (큐브를 주운 뒤에만)
var paneL := Rect2()
var paneR := Rect2()
var tab_nodes: Array = []
var sel_skill := 0
var sel_quest := 0

func _layout() -> void:
	size = get_viewport_rect().size
	frame = Rect2(6, 6, size.x - 12, size.y - 12)
	var top := frame.position.y + 50
	var gap := 12.0; var pad := 14.0
	var inner := frame.size.x - pad*2 - gap
	# item pages give the bag more room (bigger cells); text pages split evenly like D2
	var ratio := .58 if page in ["inv", "merc", "sage"] else .5
	var ph := frame.end.y - 12 - top
	paneL = Rect2(frame.position.x + pad, top, inner * (1.0 - ratio), ph)
	paneR = Rect2(paneL.end.x + gap, top, inner * ratio, ph)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, .55))
	if Art.has("win_frame"):
		Art.draw(self, "win_frame", frame.grow(4))
		for r in [paneL, paneR]: Art.draw(self, "win_pane", r) if Art.has("win_pane") else draw_rect(r, Color(0, 0, 0, .38))
		if G.P.size() > 0: _str(Vector2(frame.position.x + 26, frame.position.y + 36), str(G.P.gold) + " 금화", 14, Color("#cfa765"), false)
		return
	var tx := AS.ui("panel.png")
	var sb := StyleBoxTexture.new(); sb.texture = tx
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]: sb.set_texture_margin(side, 256)
	var border := 22.0; var s := border / 256.0
	draw_set_transform(frame.position - Vector2(border, border) * .2, 0, Vector2(s, s))
	draw_style_box(sb, Rect2(Vector2.ZERO, (frame.size + Vector2(border, border) * .4) / s))
	draw_set_transform(Vector2.ZERO)
	# the two panes — darker inset wells like D2's character / inventory pages
	for r in [paneL, paneR]:
		if Art.has("win_pane"): Art.draw(self, "win_pane", r); continue
		draw_rect(r, Color(0, 0, 0, .38))
		draw_rect(r, Color("#5a4630"), false, 2.0)
		draw_rect(r.grow(-3), Color(0, 0, 0, .5), false, 1.0)
	# tab strip underline
	draw_rect(Rect2(frame.position.x + 20, frame.position.y + 50, frame.size.x - 40, 2), Color("#6a5434"))
	if G.P.size() > 0:
		_str(Vector2(frame.position.x + 26, frame.position.y + 36), str(G.P.gold) + " 금화", 14, Color("#cfa765"), false)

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
func dim(t: String) -> Label: return lab(t, 12, Color("#a89878"))
func ctext(t: String, sz := 14, col := Color("#e8dcc0")) -> Label:
	var l := lab(t, sz, col); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l
func cdim(t: String) -> Label: return ctext(t, 12, Color("#a89878"))
func head(t: String) -> Label:
	var l := lab(t, 17, Color("#cfa765")); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", font_b)
	return l
func btn(t: String, cb: Callable, pri := false, h := 34.0, w := 0.0) -> UBtn:
	var b := UBtn.new(t, pri, h)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if w > 0: b.custom_minimum_size.x = w; b.pad = 52
	b.maxw = (w if w > 0 else minf(paneL.size.x, paneR.size.x) - 40)
	b.pressed.connect(func():
		if _dragged: return       # 끌어서 스크롤한 손가락이 버튼 위에서 떨어진 경우
		Sfx.play("pick"); cb.call())
	return b
func kv(a: String, b: String, sz := 13) -> Control:
	var h := HBoxContainer.new()
	var l1 := lab(a, sz, Color("#a89878")); l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l1); var l2 := lab(b, sz); l2.autowrap_mode = TextServer.AUTOWRAP_OFF; h.add_child(l2)
	return h
func vbox() -> VBoxContainer: return VBoxContainer.new()
## 디아2식 작은 탭 줄: 붙어 있는 좁은 탭, 칸이 모자라면 손가락으로 옆으로 밀어 넘김
func tabstrip(items: Array, cur: String, cb: Callable, fs := 13) -> Control:
	var sc := ScrollContainer.new(); sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	sc.custom_minimum_size.y = 30; sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 0); sc.add_child(h)
	for it in items:
		var k: String = str(it[0])
		var t := UTile.new(str(it[1]), k == cur, "tab"); t.fsize = fs
		if it.size() > 2: t.disabled = not it[2]
		t.pressed.connect(func():
			if _dragged or k == cur: return
			Sfx.play("pick"); cb.call(k))
		h.add_child(t)
	var line := Control.new(); line.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(line)
	line.draw.connect(func(): line.draw_line(Vector2(0, line.size.y - .5), Vector2(line.size.x, line.size.y - .5), Color("#b08a4c"), 1.0))
	return sc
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
	# 디아2풍 청동 스크롤 바 (얇은 홈 + 금빛 손잡이)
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
		var st: Texture2D = Art.tex("win_cell") if Art.has("win_cell") else AS.ui("slot.png")
		for y in gh:
			for x in gw: g.draw_texture_rect(st, Rect2(x*cc, y*cc, cc, cc), false, Color(1, 1, 1, .5))
		g.draw_rect(Rect2(Vector2.ZERO, g.custom_minimum_size), Color("#5a4630"), false, 2.0))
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
	if Art.has("win_doll"): d.draw.connect(func(): Art.draw(d, "win_doll", Rect2(Vector2.ZERO, d.custom_minimum_size)))
	for s in DOLL:
		var L: Array = DOLL[s]
		var cell := ItemCell.new(); cell.it = G.P.eq.get(s); cell.src = "eq"; cell.slot = s; cell.empty_label = L[4]
		cell.position = Vector2((L[0]-1)*u, (L[1]-1)*u); cell.size = Vector2(L[2]*u - 4, L[3]*u - 4)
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
			elif page == "stash":
				if stash_tab in ["gems", "runes", "cons", "mats"]: stash_tab = "p"
				if G.place(stash_list(), G.STASH.x, G.STASH.y, it): P.inv.erase(it)
				else: G.toast("이 보관함 칸이 가득 찼습니다")
			elif G.is_charm(it): _move(it, P.inv, P.charms, G.CHARM, "참 가방이 가득 찼습니다")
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
	body = Control.new(); body.set_anchors_preset(Control.PRESET_FULL_RECT); body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(body)
	if tip: move_child(tip, -1)
	_build_tabs()
	scrolls = scrolls.filter(func(x): return is_instance_valid(x) and not x.is_queued_for_deletion())
	scrolls.clear()
	var L := _pane(paneL); var R := _pane(paneR)
	c = cell_for(paneR, G.INV.x, G.INV.y, 150)
	if inv_tab == "cube" and not int(G.P.get("cube", 0)): inv_tab = "bag"
	match page:
		"inv", "shop", "stash", "smith", "merc", "gamble", "sage", "magic": _page_items(L, R)
		"char": _page_char(L, R)
		"skills": _page_skills(L, R)
		"quest": _page_quest(L, R)
		"wp": _page_wp(L, R)
		"test": _page_test(L, R)
		"cfg": _page_cfg(L, R)
	queue_redraw()
	_focus_first.call_deferred(body)

func _build_tabs() -> void:
	var tabs := TABS.duplicate()
	if G.P.get("sandbox", false): tabs.append(["test", "시험"])
	if NPC_TAB.has(page): tabs.append([page, NPC_TAB[page]])
	var th := 30.0
	var x0 := frame.position.x + 16
	for i in tabs.size():
		var t: Array = tabs[i]
		var b := UTile.new(t[1], t[0] == page, "tab"); b.fsize = 15
		var w: float = UTile.font.get_string_size(t[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 30
		b.custom_minimum_size = Vector2(w, th); b.position = Vector2(x0, frame.position.y + 14); b.size = Vector2(w, th); x0 += w
		var k: String = t[0]
		b.pressed.connect(func():
			if k != page: Sfx.play("pick"); _close_tip(); page = k; cube_sel.clear(); render())
		body.add_child(b)
	var ln := Control.new(); ln.position = Vector2(x0, frame.position.y + 14); ln.size = Vector2(frame.end.x - 54 - x0, th); ln.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ln.draw.connect(func(): ln.draw_line(Vector2(0, th - .5), Vector2(ln.size.x, th - .5), Color("#b08a4c"), 1.0)); body.add_child(ln)
	var x := UTile.new("✕", false, "tab"); x.fsize = 16; x.custom_minimum_size = Vector2(36, th)
	x.position = Vector2(frame.end.x - 52, frame.position.y + 14); x.size = Vector2(36, th)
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
func _page_items(L: VBoxContainer, R: VBoxContainer) -> void:
	var P: Dictionary = G.P
	if page != "inv":
		L.add_child(tabstrip([["npc", NPC_TAB.get(page, "상인")], ["doll", "장비"]], left_tab, func(k: String): _close_tip(); left_tab = k; render()))
		if left_tab == "doll":
			var u2 := clampf(floorf(minf((paneL.size.x - 34) / 9.0, (paneL.size.y - 230) / 7.0)), 20, 56)
			L.add_child(doll(u2))
			L.add_child(head("참 가방"))
			L.add_child(grid(P.charms, G.CHARM.x, G.CHARM.y, "charm", clampf(floorf((paneL.size.x - 56) / G.CHARM.x), 16, 34)))
			_inv_side(R); return
	match page:
		"inv":
			var u := clampf(floorf(minf((paneL.size.x - 34) / 9.0, (paneL.size.y - 175 - 22 * G.belt_rows()) / 7.0)), 20, 64)
			L.add_child(head("장비")); L.add_child(doll(u))
			var row := hbox(); row.alignment = BoxContainer.ALIGNMENT_CENTER
			var sv := vbox(); row.add_child(sv)
			sv.add_child(kv("방어력 ", str(P.st.def), 13)); sv.add_child(kv("피해 ", "%d-%d" % [P.st.dmin, P.st.dmax], 13))
			L.add_child(row)
			var sr := hbox(); sr.alignment = BoxContainer.ALIGNMENT_CENTER; L.add_child(sr)
			var e2: Dictionary = P.get("eq2", {})
			var sb2 := btn("무기 %s ⇄ %s" % [["Ⅰ", "Ⅱ"][int(P.get("wset", 0))], ["Ⅱ", "Ⅰ"][int(P.get("wset", 0))]], func(): G.swap_weapons(); render(), false, 28, 0); sb2.fsize = 12; sr.add_child(sb2)
			sr.add_child(dim("다른 벌: " + (" · ".join(e2.values().map(func(i): return i.n)) if not e2.is_empty() else "비어 있음")))
			L.add_child(ctext("귀환 주문서 %d / 50   ·   감정 주문서 %d / 50   ·   열쇠 %d" % [int(P.scr.get("tsc", 0)), int(P.scr.get("isc", 0)), int(P.get("keys", 0))], 13, Color("#c8d4ff")))
			var rows: int = G.belt_rows(); var bl := []
			for ci in 4:
				for ri in P.belt[ci].size():
					var pi := G.pot_item(P.belt[ci][ri]); pi.gx = ci; pi.gy = rows - 1 - ri; pi.bcol = ci; pi.brow = ri; bl.append(pi)
			var bv := vbox(); row.add_child(bv)
			bv.add_child(dim("   벨트 %d줄" % rows)); bv.add_child(grid(bl, 4, rows, "belt", 22))
			L.add_child(head("참 가방"))
			L.add_child(grid(P.charms, G.CHARM.x, G.CHARM.y, "charm", clampf(floorf((paneL.size.x - 56) / G.CHARM.x), 16, 34)))
			L.add_child(cdim("여기 넣은 참만 효과가 적용됩니다"))
		"shop":
			L.add_child(head(npc_n("healer")))
			if act2(): L.add_child(_say("\"사막에선 물약 한 병이 목숨값이지. 넉넉히 챙겨 가게.\""))
			else: L.add_child(_say("\"자매들의 수도원이 무너진 뒤로 우린 여기서 버티고 있어요. 다치면 언제든 오세요. 공짜로 치료해 드릴게요.\""))
			var bw := minf((paneL.size.x - 50) / 2.0, 230)
			var pr := flow(); L.add_child(pr)
			for pc in (["hp2", "mp2"] if P.lvl >= 10 else ["hp1", "mp1"]):
				var cc: String = pc
				var pb := btn("%s %d" % [DB.base_name(cc), G.pot_price(cc)], func(): G.buy_pot(cc); render(), false, 32, bw); pb.fsize = 13; pr.add_child(pb)
			var pr2 := flow(); L.add_child(pr2)
			var t1 := btn("귀환 주문서 100 (%d)" % int(P.scr.get("tsc", 0)), func(): G.buy_scroll("tsc"); render(), false, 32, bw); t1.fsize = 13; pr2.add_child(t1)
			var t2 := btn("감정 주문서 80 (%d)" % int(P.scr.get("isc", 0)), func(): G.buy_scroll("isc"); render(), false, 32, bw); t2.fsize = 13; pr2.add_child(t2)
			var pr3 := flow(); L.add_child(pr3)
			var kb := btn("열쇠 45 (%d)" % int(P.get("keys", 0)), func(): G.buy_key(); render(), false, 30, bw); kb.fsize = 13; pr3.add_child(kb)
			var sb := btn("일반 등급 일괄 판매", _sell_all, false, 30, bw); sb.fsize = 13; pr3.add_child(sb)
			_vendor_grid(L, "shop", 300)
		"stash": _page_stash(L)
		"smith":
			if G.stocks.smith.is_empty(): G.refresh_stock()
			L.add_child(head(npc_n("smith")))
			if act2(): L.add_child(_say("\"다쳤나? 이리 와, 치료부터 해 주지. 칼날은 내가 벼려 두마.\""))
			else: L.add_child(_say("\"망치질 소리가 그리웠나? 무기든 갑옷이든 고쳐 주지. 부서진 장비는 아무 힘도 못 쓴다고.\""))
			var rc: int = G.repair_all_cost()
			var row := hbox(); row.alignment = BoxContainer.ALIGNMENT_CENTER; L.add_child(row)
			var rb := btn("모두 수리 · %d 금화" % rc if rc > 0 else "수리할 장비 없음", func(): G.repair_all(); render(), rc > 0, 36); rb.disabled = rc == 0 or P.gold < rc; row.add_child(rb)
			if P.get("imbue", 0): row.add_child(btn("각인하기 (1회)", _imbue_menu, true, 36))
			_vendor_grid(L, "smith", 190)
		"gamble":
			if G.stocks.gamble.is_empty(): G.refresh_stock()
			L.add_child(head(npc_n("gambler")))
			L.add_child(_say("\"운을 시험해 보겠소? 겉보기엔 평범해도 사 보면 뭐가 나올지 아무도 모르지. 환불은 없소.\""))
			L.add_child(cdim("디아2 도박: 대부분 마법 · 희귀 약 10% · 세트·고유는 아주 드묾 · 아이템 레벨 = 내 레벨 −5~+4"))
			_vendor_grid(L, "gamble", 220, true)
			if vtab == "g": L.add_child(grid(G.stocks.gamble, 10, 6, "gamble", cell_for(paneL, 10, 6, 220)))
		"magic":
			L.add_child(head(G.NPC2.magic))
			L.add_child(_say("\"별이 이상하게 움직이고 있소. 마법 물품이 필요하면 골라 보시오.\""))
			_vendor_grid(L, "magic", 200)
		"sage":
			L.add_child(head(G.NPC_NAME.elder))
			L.add_child(_say("\"내가 살아 돌아온 것도 운명이겠지. 그 물건들, 이 늙은이가 공짜로 봐 주겠네. 가까이 와 보게.\""))
			var un: int = P.inv.filter(func(i): return i.has("d2") and not i.d2.id).size()
			var ib := btn("모두 감정 (무료) · %d개" % un, _sage_id, true, 40); ib.disabled = un == 0; L.add_child(ib)
			L.add_child(cdim("디아2의 케인처럼 감정 비용이 들지 않습니다"))
			for q in G.QUESTS:
				var stq: int = P.q.get(q.k, 0)
				L.add_child(kv(q.n, ["시작 전", "진행 중", "보고하러 가세요", "완료"][stq], 13))
		"merc": _merc_info(L)
	_inv_side(R)

## 디아2 상점 탭 (무기 · 방어구 · 기타 [· 도박]) + 10×10 진열대
var vtab := "w"
func _vendor_grid(L: VBoxContainer, k: String, extra: float, gamble := false) -> void:
	var tabs: Dictionary = G.vendor_tabs(k)
	var names := [["w", "무기"], ["a", "방어구"], ["m", "기타"]]
	if gamble: names = [["g", "도박"]] + names
	var ok := false
	for n in names: ok = ok or n[0] == vtab
	if not ok: vtab = names[0][0]
	var vi := []
	for n in names: vi.append([n[0], n[1] + ("" if n[0] == "g" else " %d" % tabs[n[0]].size())])
	L.add_child(tabstrip(vi, vtab, func(key: String): vtab = key; _close_tip(); render()))
	if vtab == "g": return
	L.add_child(grid(tabs[vtab], G.VTAB.x, G.VTAB.y, "stock", cell_for(paneL, G.VTAB.x, G.VTAB.y, extra)))

## D2R 최신 보관함: 개인 · 공유 1~5 (10×10) · 보석 · 룬 · 소모품 · 재료 (보석·룬·소모품은 99개씩, 계정 공용)
var stash_tab := "p"
func stash_list() -> Array:
	if stash_tab == "p": return G.P.stash
	if stash_tab.begins_with("s"): return G.shared.tabs[int(stash_tab.substr(1)) - 1]
	return []
func _page_stash(L: VBoxContainer) -> void:
	var P: Dictionary = G.P
	L.add_child(head("보관함"))
	var tw := floorf((paneL.size.x - 80) / 6.0)
	var stcb := func(k: String): stash_tab = k; _close_tip(); render()
	L.add_child(tabstrip([["p", "개인"], ["s1", "공유1"], ["s2", "공유2"], ["s3", "공유3"], ["s4", "공유4"], ["s5", "공유5"], ["gems", "보석"], ["runes", "룬"], ["cons", "소모품"], ["mats", "재료"]], stash_tab, stcb, 12))
	match stash_tab:
		"gems":
			var cs := clampf(floorf((paneL.size.x - 140) / 5.0), 24, 46)
			for row in G.GEM_ROWS:
				var h := hbox(); h.alignment = BoxContainer.ALIGNMENT_CENTER; L.add_child(h)
				var nl := lab(row[0], 12, Color("#a89878")); nl.custom_minimum_size.x = 64; h.add_child(nl)
				for c in row[1]: h.add_child(_stack_cell("gems", c, cs))
			L.add_child(cdim("이빠진 · 흠집 · 보통 · 무결점 · 완벽 순 · 누르면 1개 꺼냄 · 99개까지"))
		"runes":
			var cs2 := clampf(floorf((paneL.size.x - 60) / 9.0), 24, 46)
			var h2: HBoxContainer = null
			for n in 33:
				if n % 9 == 0: h2 = hbox(); h2.alignment = BoxContainer.ALIGNMENT_CENTER; L.add_child(h2)
				h2.add_child(_stack_cell("runes", "r%02d" % (n + 1), cs2))
			L.add_child(cdim("엘 ~ 조드 33종 · 누르면 1개 꺼냄 · 99개까지"))
		"cons":
			for c in [["key", "열쇠", int(P.get("keys", 0)), 12], ["tsc", "귀환 주문서", int(P.scr.get("tsc", 0)), 50], ["isc", "감정 주문서", int(P.scr.get("isc", 0)), 50]]:
				var h3 := hbox(); h3.alignment = BoxContainer.ALIGNMENT_CENTER; L.add_child(h3)
				var cc: String = c[0]
				var l3 := lab("%s  보관 %d / 99 · 소지 %d / %d" % [c[1], int(G.shared.cons.get(cc, 0)), c[2], c[3]], 13); l3.custom_minimum_size.x = 260; h3.add_child(l3)
				h3.add_child(btn("넣기", func(): G.cons_move(cc, true); render(), false, 28, 70))
				h3.add_child(btn("꺼내기", func(): G.cons_move(cc, false); render(), false, 28, 80))
		"mats":
			L.add_child(ctext("재료 · 세계석 조각 같은 제작 재료가 여기에 99개씩 쌓입니다", 13, Color("#a89878")))
			L.add_child(cdim("(아직 얻을 수 있는 재료가 없습니다)"))
		_:
			L.add_child(grid(stash_list(), G.STASH.x, G.STASH.y, "stash", cell_for(paneL, G.STASH.x, G.STASH.y, 190)))
			var gr := hbox(); gr.alignment = BoxContainer.ALIGNMENT_CENTER; L.add_child(gr)
			gr.add_child(lab("보관 금화 %d  " % int(P.get("sgold", 0)), 13, Color("#cfa765")))
			gr.add_child(btn("맡기기", func(): G.stash_gold(true); render(), false, 28, 0))
			gr.add_child(btn("찾기", func(): G.stash_gold(false); render(), false, 28, 0))
	L.add_child(btn("가방의 보석·룬 모두 넣기", _stack_all, false, 30, 0))

func _stack_cell(k: String, c: String, cs: float) -> Control:
	var n: int = int(G.shared[k].get(c, 0))
	var cell := ItemCell.new(); cell.custom_minimum_size = Vector2(cs, cs)
	if n > 0:
		var it := D.from_d2({"code": c, "ilvl": 1, "q": "normal", "props": [], "id": true, "sock": 0, "eth": false}); cell.it = it
	else: cell.empty_label = ""
	cell.modulate = Color.WHITE if n > 0 else Color(1, 1, 1, .35)
	cell.pressed.connect(func(): if not _dragged and n > 0: G.stack_take(k, c); render())
	var nl := lab(str(n) if n > 0 else "", 11, Color("#ffe0a0")); nl.position = Vector2(2, cs - 16); cell.add_child(nl)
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
	row.call("몬스터", [["일반 무리", func(): _spawn_test(0), false], ["챔피언", func(): _spawn_test(1), false], ["유니크", func(): _spawn_test(2), false]])
	# 오른쪽: 보스 소환 + 지역 바로 가기
	R.add_child(head("보스 소환 (내 옆)"))
	var bosses := [["피까마귀", "bloodraven", 3], ["시체불 그륵", "zombie1", 2], ["고통의 여왕", "andariel", 3]]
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
	R.add_child(btn("웨이포인트 모두 활성화", func(): P.wps = G.WPS.keys(); G.toast("웨이포인트 모두 활성화"); render(), false, 30, 0))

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
	G.toast("%d개 감정 완료" % n); Sfx.play("lvl"); render()

func _cube_back() -> void:
	for it in G.P.cubebox.duplicate():
		if G.place(G.P.inv, G.INV.x, G.INV.y, it): G.P.cubebox.erase(it)
	render()

## 지금 액트의 NPC 이름 (액트 1 야영지 / 액트 2 루트 골레인)
func npc_n(k: String) -> String:
	if int(G.P.get("act", 1)) == 2: return G.NPC2.get({"healer": "potion", "elder": "magic"}.get(k, k), G.NPC_NAME.get(k, k))
	return G.NPC_NAME.get(k, k)
func act2() -> bool: return int(G.P.get("act", 1)) == 2

func _say(t: String) -> Label:
	var l := ctext(t, 13, Color("#d8c8a0")); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = minf(paneL.size.x - 40, 520); l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return l

## 오른쪽: 가방 위 탭 (가방 10×8 · 참 10×4 · 호라드릭 큐브 3×4 — 큐브는 주운 뒤에만 보임)
func _inv_side(R: VBoxContainer) -> void:
	var P: Dictionary = G.P
	if inv_tab == "charm": inv_tab = "bag"
	var tabs := [["bag", "가방 10×8"]]
	if int(P.get("cube", 0)): tabs.append(["cube", "호라드릭 큐브"])
	R.add_child(tabstrip(tabs, inv_tab, func(k: String): _close_tip(); inv_tab = k; render()))
	match inv_tab:
		"charm":
			R.add_child(grid(P.charms, G.CHARM.x, G.CHARM.y, "charm"))
			R.add_child(cdim("여기 넣은 참만 효과가 적용됩니다 · 가방의 참을 눌러 '참 가방으로 이동'"))
		"cube":
			var cc := floorf(minf(c * 1.5, (paneR.size.y - 200) / G.CUBE.y))
			R.add_child(grid(P.cubebox, G.CUBE.x, G.CUBE.y, "cubebox", cc))
			var row := hbox(); row.alignment = BoxContainer.ALIGNMENT_CENTER; R.add_child(row)
			var go := btn("변환", func(): G.cube(P.cubebox.duplicate(), P.cubebox, G.CUBE.x, G.CUBE.y); render(), true, 40, 120); go.disabled = P.cubebox.is_empty(); row.add_child(go)
			var back := btn("모두 가방으로", _cube_back, false, 40); back.disabled = P.cubebox.is_empty(); row.add_child(back)
			var rl := ctext("디아2 큐브 조합법 전부: 룬·보석 올리기, 회춘 물약, 소켓 뚫기, 옵션 다시 굴리기, 제작 장비(피·시전·안전·적중), 무기 수리, 장비 등급 올리기", 12, Color("#a89878")); R.add_child(rl)
		_:
			R.add_child(grid(P.inv, G.INV.x, G.INV.y, "inv"))
	var info := hbox(); info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_child(lab("%d 금화" % P.gold, 14, Color("#cfa765")))
	var bn := 0
	for col in P.belt: bn += col.size()
	info.add_child(lab("   벨트 %d/%d   " % [bn, 4 * G.belt_rows()], 13, Color("#a89878")))
	var sb := btn("자동 정리", _sort_bag, false, 28, 0); sb.fsize = 12; info.add_child(sb)
	R.add_child(info)

func _sell_all() -> void:
	var g := 0
	for it in G.P.inv.duplicate():
		if not it.get("lock", false) and it.r == 0 and it.b != "rune" and not it.has("rw") and not it.has("sk") and not (it.has("d2") and DB.base_kind(it.d2.code) == "m"):
			g += G.item_val(it); G.P.inv.erase(it)
	G.P.gold += g
	if g: Sfx.play("gold")
	render()

func _imbue_menu() -> void:
	var c2 = G.P.inv.filter(func(i): return i.r == 0 and D.BASES[i.b].has("slot") and not i.has("rw") and not (i.has("so") and not i.so.is_empty()))
	var items := []
	for o in c2: items.append([o.n, func(): G.imbue(o); _close_tip(); render()])
	_menu("각인할 장비", "일반 등급 장비가 희귀 장비로 다시 만들어집니다", items, "가방에 일반 등급 장비가 없습니다")

func _merc_info(L: VBoxContainer) -> void:
	var M: Dictionary = G.merc
	L.add_child(head(npc_n("captain")))
	if G.merc_list.is_empty(): G.refresh_merc_list()
	if M.is_empty() or M.dead:
		if not M.is_empty():
			L.add_child(_say("\"%s이(가) 쓰러졌어. 금화 %d이면 다시 일으켜 세우지. 아니면 새로 데려가.\"" % [M.name, G.merc_revive_cost()]))
			L.add_child(btn("되살리기 · %d 금화" % G.merc_revive_cost(), func(): G.revive_merc(); render(), true, 38))
		else:
			L.add_child(_say("\"사막에서 잔뼈가 굵은 창잡이들이다. 오라를 두르고 싸우지.\"" if act2() else "\"우리 자매들 중 활 좀 쏘는 애들이야. 마음에 드는 애를 골라.\""))
		for c in G.merc_list:
			var B: Dictionary = G.merc_base(c.id, c.lvl); var cc: Dictionary = c
			var B2: Dictionary = G.merc_base(c.id, c.lvl, int(c.get("act", 1)))
			var t := "%s · 레벨 %d · %s · 생명력 %d · 피해 %d-%d · %d 금화" % [c.name, c.lvl, G.MERC_SK.get(B2.skill, B2.skill), B2.hp, B2.dmin, B2.dmax, c.price]
			var b := btn(t, func(): G.hire(cc); render(), false, 34, minf(paneL.size.x - 30, 560)); b.disabled = G.P.gold < c.price; b.fsize = 13; L.add_child(b)
		L.add_child(cdim("디아2 로그 정찰병 (hireling.txt) · 레벨은 내 레벨 이하 · 용병도 경험치로 성장"))
		return
	L.add_child(_say("\"%s은(는) 잘 따라다니고 있나?\"" % M.name))
	var row := hbox(); row.alignment = BoxContainer.ALIGNMENT_CENTER; L.add_child(row)
	var eq: Dictionary = G.P.merc.eq
	var u := clampf(floorf(minf((paneL.size.x - 60) / 6.4, (paneL.size.y - 270) / 3.0)), 22, 56)
	for sl in [["weapon",2,3,"창" if M.get("melee", false) else "활"],["helm",2,2,"투구"],["armor",2,3,"갑옷"]]:
		var cell := ItemCell.new(); cell.it = eq.get(sl[0]); cell.src = "meq"; cell.slot = sl[0]; cell.empty_label = sl[3]
		cell.custom_minimum_size = Vector2(sl[1]*u, sl[2]*u); cell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cell.pressed.connect(_cell_pressed.bind(cell)); row.add_child(cell)
	var nx: int = G.merc_exp_for(M.lvl + 1)
	L.add_child(kv(M.name + " · 레벨", "%d  (경험치 %d / %d)" % [M.lvl, int(G.P.merc.get("exp", 0)), nx]))
	L.add_child(kv("생명력", "%d / %d" % [ceili(M.hp), M.maxhp]))
	L.add_child(kv("피해 · 기술", "%d-%d · %s %d레벨" % [roundi(M.d[0]), roundi(M.d[1]), G.MERC_SK.get(M.skill, M.skill), M.sk_lv] + ("" if M.get("melee", false) else " (%d%%)" % mini(100, M.sk_ch))))
	L.add_child(kv("명중률 / 방어력", "%d / %d" % [M.ar, M.def]))
	L.add_child(kv("저항 · 흡수 · 처치", "%d%% · %d%% · %d" % [M.res, M.leech, M.get("kills", 0)]))
	L.add_child(cdim("가방의 활·투구·갑옷을 눌러 용병에게 줄 수 있어요"))

static func _q4(v) -> String:
	var f := float(v) / 4.0
	return str(int(f)) if f == floorf(f) else "%.2f" % f

func _page_char(L: VBoxContainer, R: VBoxContainer) -> void:
	var P: Dictionary = G.P; var st: Dictionary = P.st
	var hb := preload("res://scripts/herobox.gd").new()
	hb.custom_minimum_size = Vector2(0, clampf(paneL.size.y * .3, 90, 190)); L.add_child(hb)
	L.add_child(head("%s · %s · 레벨 %d" % [P.get("name", ""), DB.class_name_ko(P.get("cls", "bar")), P.lvl]))
	var cr := DB.char_row(P.get("cls", "bar"))
	L.add_child(ctext(("남은 능력치 점수 %d" % P.sp) if P.sp else "남은 능력치 점수 없음", 15, Color("#ffd28a") if P.sp else Color("#a89878")))
	for k in [["str","힘","피해 +1%"],["dex","민첩","명중률 +5"],["vit","활력","생명력 +%s" % _q4(cr.get("LifePerVitality", 0))],["ene","에너지","마나 +%s" % _q4(cr.get("ManaPerMagic", 0))]]:
		var row := hbox(); row.alignment = BoxContainer.ALIGNMENT_CENTER
		var l := lab(k[1], 17); l.custom_minimum_size.x = 70; row.add_child(l)
		var bonus: int = st[k[0]] - P.base[k[0]]
		var v := lab(str(st[k[0]]) + (("  (+%d)" % bonus) if bonus else ""), 17, Color("#8d96ff") if bonus else Color("#e8dcc0")); v.custom_minimum_size.x = 88; row.add_child(v)
		if not P.sp:
			var d := dim(k[2]); d.custom_minimum_size.x = 110; d.autowrap_mode = TextServer.AUTOWRAP_OFF; row.add_child(d)
		if P.sp:
			var key: String = k[0]; var nm: String = k[1]
			row.add_child(btn("+1", func(): P.base[key] += 1; P.sp -= 1; G.recalc(); G.merc_sync(); render(), true, 36, 62))
			row.add_child(btn("+전부", func(): _confirm("남은 능력치 %d점을 모두 %s에 찍으시겠습니까?" % [P.sp, nm], func():
				P.base[key] += P.sp; P.sp = 0; G.recalc(); G.merc_sync(); Sfx.play("lvl")), false, 36, 78))
		else: var sp := Control.new(); sp.custom_minimum_size.x = 140; row.add_child(sp)
		L.add_child(row)
	L.add_child(kv("경험치", "%d / %d" % [P.exp, DB.exp_for(mini(99, P.lvl+1), P.get("cls", "bar"))], 14))
	R.add_child(head("전투 능력"))
	R.add_child(kv("피해", "%d-%d%s" % [st.dmin, st.dmax, (" (+화염 %d-%d)" % [st.fmin, st.fmax]) if st.fmax else ""], 14))
	R.add_child(kv("명중률", str(st.ar), 14)); R.add_child(kv("공격 간격", "%.2f초" % st.aspd, 14))
	if st.get("crit", 0) > 0: R.add_child(kv("치명타 확률", "%d%%" % st.crit, 14))
	R.add_child(kv("방어력", str(st.def), 14)); R.add_child(kv("막기 확률", "%d%%" % roundi(st.blk), 14))
	R.add_child(kv("생명력", "%d / %d" % [ceili(P.life), st.maxLife], 14)); R.add_child(kv("마나", "%d / %d" % [floori(P.mana), st.maxMana], 14))
	R.add_child(kv("지구력", "%d / %d" % [floori(P.get("sta", 0)), st.get("maxSta", 0)], 14))
	R.add_child(kv("화염 / 냉기 / 번개 / 독 저항", "%d%% / %d%% / %d%% / %d%%" % [st.res.f, st.res.c, st.res.l, st.res.get("p", 0)], 14))
	R.add_child(kv("마법 아이템 발견", "%d%%" % st.mf, 14)); R.add_child(kv("생명력 흡수", "%d%%" % st.leech, 14)); R.add_child(kv("이동 속도", "+%d%%" % st.fr, 14))
	var sp := []
	for e in [["cb", "강타 %d%%"], ["ds", "죽음의 일격 %d%%"], ["ow", "상처 악화 %d%%"], ["mleech", "마나 흡수 %d%%"], ["laek", "처치 시 생명력 +%d"], ["maek", "처치 시 마나 +%d"],
			["thorns", "가시 %d"], ["dr", "피해 감소 %d"], ["drp", "피해 감소 %d%%"], ["mdr", "마법 피해 감소 %d"], ["gf", "금화 발견 %d%%"], ["fhr", "타격 회복 %d%%"]]:
		if int(st.get(e[0], 0)) != 0: sp.append(e[1] % int(st[e[0]]))
	if not sp.is_empty(): R.add_child(ctext(" · ".join(sp), 13, Color("#8d96ff")))
	R.add_child(cdim("시험용 도구"))
	var fl := HFlowContainer.new(); fl.alignment = FlowContainer.ALIGNMENT_CENTER; R.add_child(fl)
	fl.add_child(btn("레벨 +1", func(): G.gain_exp(DB.exp_for(P.lvl+1, P.get("cls", "bar")) - P.exp); render(), false, 30))
	fl.add_child(btn("금화 +1000", func(): P.gold += 1000; render(), false, 30))
	fl.add_child(btn("희귀 아이템", func():
		var it := D.roll_item(maxi(P.lvl, 5), P.st.mf, 2)
		G.toast(it.n + " 생성" if G.place(P.inv, G.INV.x, G.INV.y, it) else "가방이 가득 찼습니다"); render(), false, 30))
	fl.add_child(btn("고유 아이템", func():
		var u: Dictionary = D.pick(D.UNI); var it := D.mk_item(u.b, 3, u.lv, u)
		G.toast(it.n + " 생성" if G.place(P.inv, G.INV.x, G.INV.y, it) else "가방이 가득 찼습니다"); render(), false, 30))
	fl.add_child(btn("룬 3개", func():
		for i in 3: G.place(P.inv, G.INV.x, G.INV.y, D.mk_rune(D.RI(0, D.RUNES.size()-1)))
		G.toast("룬 3개 생성"); render(), false, 30))
	fl.add_child(btn("소켓 장비", func():
		var k: String = D.pick(["sword","broad","quilt","leather","hood","round"]); var it := D.mk_item(k, 0, P.lvl)
		it.sk = mini(D.BASES[k].w*D.BASES[k].h, D.RI(2, 3)); it.so = []
		G.toast(("소켓 %d개 %s 생성" % [it.sk, it.n]) if G.place(P.inv, G.INV.x, G.INV.y, it) else "가방이 가득 찼습니다"); render(), false, 30))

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
		draw_rect(r.grow(3), Color(0, 0, 0, .9))
		draw_texture_rect(AS.ui("slot.png"), r.grow(3), false)
		var tint: Color = D.SK[idx].tint
		draw_texture_rect(AS.ui("sk_" + D.SK[idx].img + ".jpg"), r.grow(-3), false, tint if lv else (tint * Color(.55, .5, .45) if can else tint * Color(.28, .26, .25)))
		draw_rect(r.grow(-1), Color("#8a6a3c") if lv else Color("#3a2e20"), false, 2.0)
		if can: draw_rect(r.grow(2), Color(1, .75, .35, .55 + .25*sin(G.time*5)), false, 2.0)
		if sel or has_focus(): draw_rect(r.grow(5), Color(1, .85, .45), false, 3.0)
		var f: Font = load("res://fonts/Cinzel.ttf")
		var t := str(G.sk_lv(idx)) if lv else ""
		if t != "":
			var bw := 22.0
			var br := Rect2(r.end - Vector2(bw, 18), Vector2(bw, 18))
			draw_rect(br, Color(0, 0, 0, .9)); draw_rect(br, Color("#8a6a3c"), false, 1.0)
			var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			draw_string(f, Vector2(br.position.x + (bw - w)/2, br.end.y - 4), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#ffd28a"))

var sel_tab := 0
func _page_skills(L: VBoxContainer, R: VBoxContainer) -> void:
	var P: Dictionary = G.P
	if D.SK[sel_skill].tab != sel_tab: sel_skill = _first_in_tab(sel_tab)
	# --- left: D2 skill tree (three tree tabs, 6 tiers by required level, prerequisite arrows) ---
	var sti := []
	for ti in D.SK_TABS.size(): sti.append([str(ti), D.SK_TABS[ti]])
	R.add_child(tabstrip(sti, str(sel_tab), func(k: String): sel_tab = int(k); sel_skill = _first_in_tab(sel_tab); render(), 14))
	R.add_child(ctext(("남은 기술 점수  %d" % P.kp) if P.kp else "남은 기술 점수 없음", 16, Color("#ffd28a") if P.kp else Color("#a89878")))
	var tw := paneL.size.x - 34; var th := paneL.size.y - 24
	var ux := tw / 3.0; var uy := th / 6.0
	var isz := clampf(minf(uy * .86, ux * .55), 30, 84)
	var tree := Control.new(); tree.custom_minimum_size = Vector2(tw, th); tree.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var cellpos := func(i: int) -> Vector2:
		var s: Dictionary = D.SK[i]
		return Vector2(28 + (s.col + .5) * (tw - 28) / 3.0, (s.row + .5) * uy)
	tree.draw.connect(func():
		var st := AS.ui("stone.jpg")
		var seg := th * st.get_width() / st.get_height() / 2.0
		var xx := 0.0
		while xx < tw:
			var w := minf(seg, tw - xx)
			tree.draw_texture_rect_region(st, Rect2(xx, 0, w, th), Rect2(0, 0, st.get_width() * w / seg, st.get_height()), Color(.78, .72, .64))
			xx += seg
		tree.draw_rect(Rect2(Vector2.ZERO, Vector2(tw, th)), Color(0, 0, 0, .25))
		for r in 6:
			var y := r * uy
			if r: tree.draw_line(Vector2(0, y), Vector2(tw, y), Color(0, 0, 0, .55), 1.0)
			tree.draw_string(font_b, Vector2(5, y + uy/2 + 6), str(D.SK_ROWS[r]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(.85, .72, .5, .75))
		tree.draw_rect(Rect2(Vector2.ZERO, Vector2(tw, th)), Color("#6a5434"), false, 2.0)
		for i in D.SK.size():
			var s: Dictionary = D.SK[i]
			if s.tab != sel_tab: continue
			for pi in s.pre:
				var a: Vector2 = cellpos.call(pi); var b: Vector2 = cellpos.call(i)
				var dv0 := (b - a).normalized()
				a += dv0 * (isz/2 + 3); b -= dv0 * (isz/2 + 5)
				var col := Color("#d8a860") if G.P.sk[pi] > 0 else Color("#6a5434")
				tree.draw_line(a, b, Color(0, 0, 0, .8), 6.0); tree.draw_line(a, b, col, 3.0)
				var dv := (b - a).normalized(); var nv := Vector2(-dv.y, dv.x)
				tree.draw_colored_polygon(PackedVector2Array([b + dv*4, b - dv*9 + nv*7, b - dv*9 - nv*7]), col))
	for i in D.SK.size():
		if D.SK[i].tab != sel_tab: continue
		var sc := SkillCell.new(); sc.idx = i; sc.sel = i == sel_skill
		sc.can = P.kp > 0 and G.can_learn(i)[0]
		sc.position = cellpos.call(i) - Vector2(isz, isz) / 2; sc.size = Vector2(isz, isz)
		var ii := i
		sc.pressed.connect(func(): sel_skill = ii; Sfx.play("pick"); render())
		tree.add_child(sc)
	L.add_child(tree)
	# --- right: details of the selected skill ---
	var i := sel_skill; var s: Dictionary = D.SK[i]; var lv: int = P.sk[i]; var ok := G.can_learn(i)
	var big := SkillCell.new(); big.idx = i; big.focus_mode = Control.FOCUS_NONE; big.custom_minimum_size = Vector2(54, 54)
	var hrow := hbox(); hrow.alignment = BoxContainer.ALIGNMENT_CENTER; R.add_child(hrow)
	hrow.add_child(big)
	var nv := vbox(); hrow.add_child(nv)
	nv.add_child(lab(s.n, 19, Color("#f0c27a")))
	var el := G.sk_lv(i)
	nv.add_child(lab(("레벨 %d" % lv + ((" (+%d)" % (el - lv)) if el > lv else "")) if lv else "미습득", 15, Color("#9ab0ff")))
	var info := ScrollContainer.new(); info.size_flags_vertical = Control.SIZE_EXPAND_FILL; info.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	info.custom_minimum_size.y = maxf(120, paneR.size.y - 300)
	var iv := vbox(); iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; info.add_child(iv); R.add_child(info)
	if lv: iv.add_child(ctext("현재 레벨\n" + sk_desc(i, el), 14))
	iv.add_child(ctext(("다음 레벨\n" + sk_desc(i, (el if lv else 0) + 1)) if lv < 20 else "최대 레벨", 14, Color("#8d96ff")))
	var syn: String = G.sks.synergy_text(i)
	if syn != "": iv.add_child(cdim(syn))
	var pre_n := ", ".join(s.pre.map(func(pi): return D.SK[pi].n))
	iv.add_child(cdim("요구 레벨 %d%s" % [s.req, (" · 선행: " + pre_n) if pre_n != "" else ""]))
	if not ok[0]: R.add_child(ctext(ok[1], 14, Color("#e2554a")))
	var learn := func():
		P.sk[i] += 1; P.kp -= 1; G.recalc(); Sfx.play("equip")
		if P.slots.count(i) == 0 and not s.passive and P.sk[i] == 1:
			var fr: int = P.slots.find(-1)
			if fr >= 0: P.slots[fr] = i
		render()
	var lb := btn("배우기  (기술 점수 1)", learn, true, 44)
	lb.fsize = 16; lb.disabled = not (P.kp > 0 and ok[0]); R.add_child(lb)
	if not s.passive:
		var hb := hbox(); hb.alignment = BoxContainer.ALIGNMENT_CENTER; R.add_child(hb)
		hb.add_child(lab("버튼", 13, Color("#a89878")))
		for k in 4:
			var kk := k
			var on: bool = P.slots[k] == i
			var assign := func():
				if P.slots[kk] == i: P.slots[kk] = -1
				else:
					for j in 4:
						if P.slots[j] == i: P.slots[j] = -1
					P.slots[kk] = i
				Sfx.play("pick"); render()
			var sb := btn(str(k + 1), assign, on, 34, 48)
			sb.pad = 20; sb.disabled = lv == 0; hb.add_child(sb)

func _first_in_tab(t: int) -> int:
	for i in D.SK.size():
		if D.SK[i].tab == t: return i
	return 0

## 임무: 디아2 액트 1 여섯 개 + 아래 세 칸은 나중에 넣을 긴급·추가·일일 임무 자리
const EXTRA_Q := [["긴급 임무", "아직 없음 · 나중에 열립니다"], ["추가 임무", "아직 없음 · 나중에 열립니다"], ["일일 임무", "아직 없음 · 나중에 열립니다"]]
var q_act := 0
func _page_quest(L: VBoxContainer, R: VBoxContainer) -> void:
	if q_act == 0: q_act = int(G.P.get("act", 1))
	L.add_child(tabstrip([["1", "액트 1"], ["2", "액트 2", G.P.wps.has(40)], ["3", "액트 3", false], ["4", "액트 4", false], ["5", "액트 5", false]], str(q_act), func(k: String): q_act = int(k); sel_quest = 0; render()))
	var QL: Array = G.act_quests(q_act)
	var tags := ["시작 전", "진행 중", "보고", "완료"]
	# 디아2 임무 창: 사각 칸 3×2 + 특별 임무 3칸
	var tsz := clampf(floorf((paneL.size.x - 60) / 3.0), 64, 132)
	var gq := GridContainer.new(); gq.columns = 3; gq.add_theme_constant_override("h_separation", 8); gq.add_theme_constant_override("v_separation", 8)
	var cq := CenterContainer.new(); cq.add_child(gq); L.add_child(cq)
	for qi in QL.size():
		var q: Dictionary = QL[qi]; var st: int = G.P.q.get(q.k, 0)
		var tq := UTile.new("%d. %s" % [qi + 1, q.n], qi == sel_quest, "sq"); tq.sub = tags[st]; tq.fsize = 13
		tq.custom_minimum_size = Vector2(tsz, tsz * .8)
		tq.edge = [Color("#4a3a26"), Color("#8a6a3a"), Color("#d08a3a"), Color("#6a7a4a")][st]
		tq.col = [Color("#a89878"), Color("#f0e0c0"), Color("#ffb867"), Color("#b8c89a")][st]
		var qq: int = qi
		tq.pressed.connect(func(): if not _dragged: Sfx.play("pick"); sel_quest = qq; render())
		gq.add_child(tq)
	L.add_child(cdim("─ 특별 임무 ─"))
	var ge := GridContainer.new(); ge.columns = 3; ge.add_theme_constant_override("h_separation", 8)
	var ce := CenterContainer.new(); ce.add_child(ge); L.add_child(ce)
	for ei in EXTRA_Q.size():
		var e: Array = EXTRA_Q[ei]; var k: int = 100 + ei
		var te := UTile.new(e[0], sel_quest == k, "sq"); te.sub = "비어 있음"; te.fsize = 12; te.col = Color("#7a6a58")
		te.custom_minimum_size = Vector2(tsz, tsz * .6)
		te.pressed.connect(func(): if not _dragged: Sfx.play("pick"); sel_quest = k; render())
		ge.add_child(te)
	if sel_quest >= 100:
		var e2: Array = EXTRA_Q[sel_quest - 100]
		R.add_child(head(e2[0])); R.add_child(ctext(e2[1], 15, Color("#a89878")))
		R.add_child(cdim("긴급·추가·일일 임무는 이후 업데이트에서 이 칸에 들어옵니다"))
		return
	var q: Dictionary = QL[mini(sel_quest, QL.size() - 1)]; var st2: int = G.P.q.get(q.k, 0)
	R.add_child(head("%d. %s" % [sel_quest + 1, q.n]))
	R.add_child(ctext(["시작 전 · 의뢰인과 이야기하세요", "진행 중", "보고하러 가세요", "완료"][st2], 14, [Color("#a89878"), Color("#e8dcc0"), Color("#ffb867"), Color("#cfa765")][st2]))
	var desc: String = q.d[st2] if q.d[st2] != "" else q.d[1]
	var d := ctext(desc, 15); R.add_child(d)
	if q.k == "cain" and st2 == 1:
		var f: Dictionary = G.P.get("qf", {})
		for stp in [["scroll", "이니퍼스 나무의 두루마리"], ["decoded", "오르사의 해독"], ["cairn", "돌무덤 다섯 개 · 붉은 포털"]]:
			R.add_child(ctext(("✔ " if int(f.get(stp[0], 0)) else "· ") + stp[1], 14, Color("#8fd08f") if int(f.get(stp[0], 0)) else Color("#a89878")))
	R.add_child(cdim("의뢰: " + q.giver))
	R.add_child(cdim("보상: " + q.d[3].trim_prefix("완료 · 보상: ")))

var wp_act := 0
func _page_wp(L: VBoxContainer, R: VBoxContainer) -> void:
	if wp_act == 0: wp_act = int(G.P.get("act", 1))
	L.add_child(tabstrip([["1", "액트 1"], ["2", "액트 2", G.P.wps.has(40)], ["3", "액트 3", false], ["4", "액트 4", false], ["5", "액트 5", false]], str(wp_act), func(k: String): wp_act = int(k); render()))
	var cur: int = G.zone_now()
	for wid in G.WP_ACT[wp_act]:
		var on: bool = (wid == 1 or G.P.wps.has(wid)) and G.WPS.has(wid)
		var w = wid
		var b := btn(DB.area_name(wid), func(): close(); G.wp_go(w), false, 40, minf(paneL.size.x - 40, 360)); b.fsize = 15
		b.disabled = not on or wid == cur; L.add_child(b)
	R.add_child(head("웨이포인트"))
	var d := lab("디아2와 같은 자리에 있습니다. 한 번 밟으면 활성화되고, 어느 웨이포인트에서든 이동할 수 있어요. 다른 액트로도 바로 갈 수 있습니다.\n\n현재 위치: " + DB.area_name(cur), 14)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; R.add_child(d)

func _page_cfg(L: VBoxContainer, R: VBoxContainer) -> void:
	L.add_child(head("화면"))
	for r in [["persp","원근 효과","바닥을 비스듬히 기울여 먼 곳이 작아 보이게 합니다 (2.5D)"],
			["shadow","동적 그림자와 조명","횃불과 내 불빛 반대쪽으로 그림자가 늘어집니다"],
			["hq","고화질","폰의 실제 해상도(최대 QHD+)로 그립니다. 끄면 발열·배터리 소모가 줄어요"]]:
		var row := hbox(); L.add_child(row)
		var info := vbox(); info.size_flags_horizontal = Control.SIZE_EXPAND_FILL; row.add_child(info)
		info.add_child(lab(r[1], 15)); var dd := dim(r[2]); dd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; info.add_child(dd)
		var on: bool = G.cfg.get(r[0], 1) == 1
		row.add_child(btn("켜짐" if on else "꺼짐", func(): G.cfg[r[0]] = 0 if on else 1; G.save_cfg(); render(), on, 34, 90))
	var zr := hbox(); L.add_child(zr)
	var zi := vbox(); zi.size_flags_horizontal = Control.SIZE_EXPAND_FILL; zr.add_child(zi)
	zi.add_child(lab("화면 거리  %d" % int(G.cfg.get("zoom", 11)), 15)); zi.add_child(dim("왼쪽 = 멀리(디아2 원본) · 오른쪽 = 가까이(이모탈 느낌)"))
	var zs := HSlider.new(); zs.min_value = 0; zs.max_value = 20; zs.step = 1; zs.value = G.cfg.get("zoom", 11); zs.custom_minimum_size = Vector2(200, 34)
	zs.value_changed.connect(func(x): G.cfg.zoom = int(x); G.save_cfg(); (zi.get_child(0) as Label).text = "화면 거리  %d" % int(x))
	zr.add_child(zs)
	var mm := btn("저장하고 메인 메뉴로", func(): G.to_menu.emit(), false, 40)
	L.add_child(mm)
	R.add_child(head("조작 안내"))
	for p in [["이동","왼쪽 화면 드래그 · 패드 왼쪽 스틱"],["공격","공격 버튼 · 패드 A"],["기술","기술 버튼 · 패드 X / Y / B / R1"],["물약","왼쪽 십자 벨트 · 패드 십자키 (↑→↓← = 벨트 1~4줄)"],
			["상호작용","하단 안내 버튼 · 패드 R2"],["창 열기","우상단 ≡ 버튼 · 패드 Start 가방 · Select 능력치"],["지도","미니맵 탭 · 패드 L2"],["귀환","벨트 가운데 주문서 · 패드 L1"]]:
		R.add_child(kv(p[0], p[1], 13))

# ===================== tooltip =====================
func _close_tip() -> void:
	if tip: tip.queue_free(); tip = null

## 디아2 아이템 툴팁 (DB.item_lines + 소켓·룬워드)
func tip_d2(it: Dictionary) -> String:
	var P: Dictionary = G.P
	var d: Dictionary = it.d2.duplicate()
	if it.has("sockprops"): d.props = d.props + it.sockprops
	if it.has("rw"): d.rw = it.rw
	var lines: Array = DB.item_lines(d, P.lvl)
	var col := ItemCell.rcol(it).to_html(false)
	var s := "[font_size=17][color=#%s]%s[/color][/font_size]\n" % [col, it.n]
	if it.has("rw"):
		s += "[color=#a89878]%s · '%s'[/color]\n" % [DB.base_name(d.code), "".join(it.socks.map(func(c): return DB.base_name(c).replace(" 룬", "").replace(" Rune", "")))]
	for i in range(2 if it.has("rw") else 1, lines.size()):
		var ln: Array = lines[i]
		var t: String = ln[0]; var c: String = ln[1]
		if t.begins_with("착용 가능한 힘") and P.st.str < int(t.get_slice(":", 1)): c = "#e2554a"
		if t.begins_with("착용 가능한 민첩") and P.st.dex < int(t.get_slice(":", 1)): c = "#e2554a"
		if t.begins_with("착용 가능한 레벨") and P.lvl < it.req: c = "#e2554a"
		s += "[color=%s]%s[/color]\n" % [c, t]
	if it.has("sk"):
		s += "[color=#a89878]소켓 %d/%d%s[/color]\n" % [it.get("socks", []).size(), it.sk, (" · " + ", ".join(it.socks.map(func(c): return DB.base_name(c)))) if it.has("socks") and not it.socks.is_empty() else ""]
	if d.q == "set" and d.has("set_name"):
		var si: Array = G.set_info.get(str(d.set_name), [0, DB.tab("setitems").filter(func(r): return str(r.get("set", "")) == str(d.set_name)).size()])
		s += "[color=#3ce03c]%s · %d/%d 착용 (2개부터 세트 보너스)[/color]\n" % [DB.nm("set", d.set_name, d.set_name), si[0], si[1]]
	if not G.can_equip(it) and D.BASES[it.b].has("slot"): s += "[color=#e2554a]착용할 수 없음[/color]\n"
	return s.strip_edges()

func tip_bbcode(it: Dictionary) -> String:
	if it.has("d2"): return tip_d2(it)
	var b: Dictionary = D.BASES[it.b]
	var col := ItemCell.rcol(it).to_html(false)
	var P: Dictionary = G.P
	var s := "[font_size=17][color=#%s]%s[/color][/font_size]\n" % [col, it.n]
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
		s += "[color=#a89878]%s · 룬워드 · '%s'[/color]\n" % [b.n, rr]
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
		s += "[color=#a89878]소켓 %d/%d%s[/color]\n" % [it.so.size(), it.sk, (" · " + " ".join(it.so.map(func(i): return D.RUNES[i].n))) if not it.so.is_empty() else ""]
	return s.strip_edges()

func _tip_frame(w: float) -> PanelContainer:
	_close_tip()
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(.04, .03, .02, .97); sb.border_color = Color("#8a6a3c"); sb.set_border_width_all(2)
	sb.set_content_margin_all(14); sb.shadow_size = 12; sb.shadow_color = Color(0, 0, 0, .7)
	pc.add_theme_stylebox_override("panel", sb)
	pc.custom_minimum_size.x = w
	add_child(pc); tip = pc; move_child(pc, -1)
	return pc

func _place_tip() -> void:
	if tip == null: return
	await get_tree().process_frame
	if tip == null: return
	tip.size = tip.get_combined_minimum_size()
	tip.position = (size - tip.size) / 2
	tip.position.y = maxf(6, tip.position.y)

func _rich(t: String) -> RichTextLabel:
	var r := RichTextLabel.new(); r.bbcode_enabled = true; r.fit_content = true; r.text = t; r.scroll_active = false
	r.add_theme_font_size_override("normal_font_size", 14); r.custom_minimum_size.x = 260
	return r

func show_tip(it: Dictionary, src: String, slot: String) -> void:
	var P: Dictionary = G.P
	var pc := _tip_frame(320); var v := vbox(); pc.add_child(v)
	var hb := hbox(); v.add_child(hb)
	var main := vbox(); hb.add_child(main)
	main.add_child(_rich(tip_bbcode(it)))
	var b: Dictionary = D.BASES[it.b]
	# comparison with what is equipped (D2 shift-compare)
	if src != "eq" and src != "meq" and b.has("slot"):
		var cur = P.eq.get("ring1" if b.slot == "ring" else b.slot)
		if cur != null:
			var cv := vbox(); cv.modulate = Color(1, 1, 1, .8); hb.add_child(cv)
			cv.add_child(dim("현재 장착")); cv.add_child(_rich(tip_bbcode(cur)))
	var fl := HFlowContainer.new(); v.add_child(fl)
	var act := func(t: String, cb: Callable, pri := false, enabled := true):
		var bt := btn(t, func(): cb.call(); if tip != null and not tip.has_meta("keep"): _close_tip(); render(), pri, 34)
		bt.disabled = not enabled; fl.add_child(bt)
	if src == "inv":
		if (it.b == "rune" or D.is_socketable(it)) and page == "inv": act.call("소켓에 박기", func(): _socket_menu(it); tip.set_meta("keep", true), true)
		if it.has("d2") and not it.d2.id and it.d2.q in ["magic", "rare", "set", "unique"]:
			act.call("감정 (주문서 %d)" % int(P.get("scr", {}).get("isc", 0)), func(): G.identify(it), true, int(P.get("scr", {}).get("isc", 0)) > 0)
		if b.has("slot"): act.call("장착", func(): G.equip(it), true, G.can_equip(it))
		if it.has("d2") and G.is_pot(it.d2.code):
			act.call("마시기", func(): P.inv.erase(it); G.quaff(it.d2.code), true)
			act.call("벨트에 넣기", func():
				var bi: int = G.belt_room(it.d2.code)
				if bi >= 0: P.belt[bi].append(it.d2.code); P.inv.erase(it)
				else: G.toast("벨트에 자리가 없습니다"))
		if G.is_charm(it): act.call("참 가방으로 이동", func(): _move(it, P.inv, P.charms, G.CHARM, "참 가방이 가득 찼습니다"), true)
		if int(P.get("cube", 0)): act.call("큐브로 이동", func(): _move(it, P.inv, P.cubebox, G.CUBE, "큐브가 가득 찼습니다"))
		if page in ["shop", "smith", "gamble"]: act.call("판매 · %d 금화" % G.item_val(it), func(): G.sell_to(page, it))
		if page == "merc" and not G.merc.is_empty() and b.get("slot", "") in ["weapon","helm","armor"] and (b.slot != "weapon" or b.get("cat", "") == ("pole" if G.merc.get("melee", false) else "bow") or (G.merc.get("melee", false) and b.get("cat", "") == "spear")):
			act.call("용병에게 장착", func():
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
		if page == "inv": act.call("바닥에 버리기", func(): P.inv.erase(it); G.drop(G.pl.x, G.pl.y, {"kind":"item","it":it}))
	elif src == "eq": act.call("해제", func(): G.unequip(slot), true)
	elif src == "belt":
		act.call("마시기", func(): P.belt[it.bcol].remove_at(it.brow); G.quaff(it.d2.code), true)
		act.call("가방으로", func():
			if G.place(P.inv, G.INV.x, G.INV.y, G.pot_item(it.d2.code)): P.belt[it.bcol].remove_at(it.brow)
			else: G.toast("가방이 가득 찼습니다"))
	elif src == "charm": act.call("가방으로 이동", func(): _move(it, P.charms, P.inv, G.INV, "가방이 가득 찼습니다"), true)
	elif src == "cubebox": act.call("가방으로 이동", func(): _move(it, P.cubebox, P.inv, G.INV, "가방이 가득 찼습니다"), true)
	elif src == "gamble":
		act.call("도박 · %d 금화" % it.gamble, func(): G.gamble(it), true, P.gold >= it.gamble)
	elif src == "stash":
		act.call("가방으로", func():
			var t: Array = P.inv.duplicate()
			if G.place(t, G.INV.x, G.INV.y, it): P.inv = t; stash_list().erase(it)
			else: G.toast("가방이 가득 찼습니다"), true)
	elif src == "meq":
		act.call("가방으로 해제", func():
			if G.place(P.inv, G.INV.x, G.INV.y, it): P.merc.eq.erase(slot); G.merc_sync()
			else: G.toast("가방이 가득 찼습니다"), true)
	elif src == "stock":
		var pr: int = G.buy_val(it)
		act.call("구매 · %d 금화" % pr, func():
			var t: Array = P.inv.duplicate()
			if P.gold < pr: G.toast("금화가 부족합니다")
			elif G.place(t, G.INV.x, G.INV.y, it):
				P.inv = t; P.gold -= pr; Sfx.play("gold")
				if G.trade.has(page): G.trade[page][it.get("vtab", "w")].erase(it)
				it.erase("vtab"); it.erase("sold")
			else: G.toast("가방이 가득 찼습니다"), true, P.gold >= pr)
	var cl := btn("닫기", func(): _close_tip(); render()); fl.add_child(cl)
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
	for e in c2: items.append(["%s · %s · 소켓 %d/%d" % [e[0].n, e[1], e[0].so.size(), e[0].sk], func(): G.insert_rune(rune, e[0]); _close_tip(); render()])
	_menu(rune.n + " 박을 곳", "디아2처럼 한 번 박으면 빼면 사라집니다. 노말 장비에 룬 순서가 맞으면 룬워드가 됩니다", items, "빈 소켓이 있는 장비가 없습니다")

func _confirm(q: String, yes: Callable) -> void:
	var pc := _tip_frame(380); var v := vbox(); pc.add_child(v)
	v.add_child(ctext(q, 17, Color("#ffd28a")))
	var row := hbox(); row.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(row)
	var y := btn("예", func(): yes.call(); _close_tip(); render(), true, 44, 110); y.fsize = 17; row.add_child(y)
	var n := btn("아니오", func(): _close_tip(); render(), false, 44, 110); n.fsize = 17; row.add_child(n)
	_place_tip()
	if G.has_meta("pad"): y.grab_focus.call_deferred()

func _menu(title: String, sub: String, items: Array, empty: String) -> void:
	var pc := _tip_frame(360); var v := vbox(); pc.add_child(v)
	v.add_child(lab(title, 16, Color("#ffa64a"))); v.add_child(dim(sub))
	if items.is_empty(): v.add_child(lab(empty, 13))
	for e in items: v.add_child(btn(e[0], e[1], false, 34))
	v.add_child(btn("취소", func(): _close_tip(); render()))
	_place_tip()
	if G.has_meta("pad"): (v.get_child(2) as Control).grab_focus.call_deferred()
