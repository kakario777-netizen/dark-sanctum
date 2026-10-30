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
const TITLES := {"inv":"가방","shop":"상인 오르사","stash":"보관함","smith":"대장장이 그라엔","merc":"용병대장 카이라","char":"능력치","skills":"기술 · 잿불 투사",
	"quest":"임무","cube":"재련함","wp":"길목석","cfg":"설정"}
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
	match i:
		0: return "피해 +%d%%, 명중률 +%d%%, 적을 밀쳐냄" % [50+15*(l-1), 20+5*(l-1)]
		1: return "%d초 동안 방어력 +%d%%, 피해 +%d%%" % [12+3*l, 50+10*l, 8+3*l]
		2: return "주변 모든 적에게 무기 피해 %d%% (시너지: 일격 레벨당 +6%%)" % [70+10*(l-1)]
		3: return "최대 5칸 도약해 착지 지점 적들에게 무기 피해 %d%%" % [100+20*(l-1)]
	return ""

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
	page = k; visible = true; G.paused = true; cube_sel.clear(); _close_tip()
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
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, .55))
	var tx := AS.ui("panel.png")
	var sb := StyleBoxTexture.new(); sb.texture = tx
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]: sb.set_texture_margin(side, 256)
	var border := 22.0; var s := border / 256.0
	draw_set_transform(frame.position - Vector2(border, border) * .2, 0, Vector2(s, s))
	draw_style_box(sb, Rect2(Vector2.ZERO, (frame.size + Vector2(border, border) * .4) / s))
	draw_set_transform(Vector2.ZERO)
	var title: String = TITLES.get(page, "")
	_str(Vector2(frame.position.x + frame.size.x/2, frame.position.y + 34), title, 20, Color("#cfa765"), true, font_b)
	if G.P.size() > 0:
		_str(Vector2(frame.end.x - 120, frame.position.y + 34), str(G.P.gold) + " 금화", 14, Color("#cfa765"), false, font, true)

func _str(p: Vector2, s: String, sz: int, col: Color, center := true, f: Font = null, right := false) -> void:
	var fo: Font = f if f else font
	var w := fo.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	var x := p.x - (w/2 if center else (w if right else 0.0))
	draw_string_outline(fo, Vector2(x, p.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 4, Color(0, 0, 0, .85))
	draw_string(fo, Vector2(x, p.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)

# ===================== build helpers =====================
func lab(t: String, sz := 14, col := Color("#e8dcc0")) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_size_override("font_size", sz); l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
func dim(t: String) -> Label: return lab(t, 12, Color("#a89878"))
func btn(t: String, cb: Callable, pri := false, h := 34.0, w := 0.0) -> UBtn:
	var b := UBtn.new(t, pri, h)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if w > 0: b.custom_minimum_size.x = w
	b.pressed.connect(func(): Sfx.play("pick"); cb.call())
	return b
func kv(a: String, b: String) -> Control:
	var h := HBoxContainer.new()
	var l1 := lab(a, 13, Color("#a89878")); l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l1); var l2 := lab(b, 13); l2.autowrap_mode = TextServer.AUTOWRAP_OFF; h.add_child(l2)
	return h
func vbox() -> VBoxContainer: return VBoxContainer.new()
func hbox() -> HBoxContainer: return HBoxContainer.new()

func grid(list: Array, gw: int, gh: int, src: String) -> Control:
	var g := Control.new(); g.custom_minimum_size = Vector2(gw*c, gh*c)
	g.draw.connect(func():
		var st := AS.ui("slot.png")
		for y in gh:
			for x in gw: g.draw_texture_rect(st, Rect2(x*c, y*c, c, c), false, Color(1, 1, 1, .5))
		g.draw_rect(Rect2(Vector2.ZERO, g.custom_minimum_size), Color("#5a4630"), false, 2.0))
	for it in list:
		var b: Dictionary = D.BASES[it.b]
		var cell := ItemCell.new(); cell.it = it; cell.src = src
		cell.position = Vector2(it.gx*c, it.gy*c); cell.size = Vector2(b.w*c, b.h*c)
		cell.bad = b.has("slot") and not G.can_equip(it)
		cell.selected = page == "cube" and cube_sel.has(it.id)
		cell.pressed.connect(_cell_pressed.bind(cell))
		g.add_child(cell)
	return g

func doll() -> Control:
	var d := Control.new(); var u := c * .9
	d.custom_minimum_size = Vector2(9*u, 7*u)
	for s in DOLL:
		var L: Array = DOLL[s]
		var cell := ItemCell.new(); cell.it = G.P.eq.get(s); cell.src = "eq"; cell.slot = s; cell.empty_label = L[4]
		cell.position = Vector2((L[0]-1)*u, (L[1]-1)*u); cell.size = Vector2(L[2]*u - 4, L[3]*u - 4)
		if cell.it != null: cell.bad = not G.can_equip(cell.it)
		cell.pressed.connect(_cell_pressed.bind(cell))
		d.add_child(cell)
	return d

func _cell_pressed(cell: ItemCell) -> void:
	if cell.it == null: return
	if page == "cube" and cell.src == "inv":
		if cube_sel.has(cell.it.id): cube_sel.erase(cell.it.id)
		else: cube_sel[cell.it.id] = true
		render(); return
	show_tip(cell.it, cell.src, cell.slot)

# ===================== pages =====================
func render() -> void:
	size = get_viewport_rect().size
	var W := size.x; var H := size.y
	c = clampf(floorf(minf((H - 110) / 8.0, (W - 80) / 19.0)), 22, 44)
	frame = Rect2(10, 8, W - 20, H - 16)
	if body: body.queue_free()
	var sc := ScrollContainer.new(); body = sc
	sc.position = frame.position + Vector2(22, 50); sc.size = frame.size - Vector2(44, 64)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(sc)
	var root := hbox(); root.add_theme_constant_override("separation", 24); root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(root)
	var x := btn("닫기", close, false, 32, 80)
	x.position = Vector2(frame.end.x - 104, frame.position.y + 10); x.size = Vector2(80, 32)
	_add_close(x)
	match page:
		"inv", "shop", "stash", "smith", "merc": _page_items(root)
		"char": _page_char(root)
		"skills": _page_skills(root)
		"quest": _page_quest(root)
		"cube": _page_cube(root)
		"wp": _page_wp(root)
		"cfg": _page_cfg(root)
	queue_redraw()
	_focus_first.call_deferred(root)

var _close_btn: UBtn
func _add_close(x: UBtn) -> void:
	if _close_btn: _close_btn.queue_free()
	_close_btn = x; add_child(x)

func _focus_first(root: Control) -> void:
	if not G.has_meta("pad") or tip != null: return
	var f := _find_focusable(root)
	if f: f.grab_focus()
func _find_focusable(n: Node) -> Control:
	for ch in n.get_children():
		if ch is Control and ch.focus_mode == Control.FOCUS_ALL and ch.visible and not (ch is UBtn and ch.disabled): return ch
		var r := _find_focusable(ch)
		if r: return r
	return null

func _page_items(root: HBoxContainer) -> void:
	var left := vbox(); root.add_child(left)
	var P: Dictionary = G.P
	match page:
		"inv":
			left.add_child(dim("장비")); left.add_child(doll())
			left.add_child(btn("재련함 열기", func(): open("cube")))
		"shop":
			left.custom_minimum_size.x = 8*c
			left.add_child(dim("물약 · 상인과 대화하면 생명력과 마나가 회복됩니다"))
			left.add_child(btn("체력 물약 구매 · %d 금화 (%d/20)" % [G.pot_price("h"), P.pot.h], func(): G.buy_pot("h"); render()))
			left.add_child(btn("마나 물약 구매 · %d 금화 (%d/20)" % [G.pot_price("m"), P.pot.m], func(): G.buy_pot("m"); render()))
			left.add_child(btn("일반 등급 일괄 판매", _sell_all))
			left.add_child(dim("가방의 물건을 눌러 판매하세요"))
		"stash":
			left.add_child(dim("보관함 · 10×6")); left.add_child(grid(P.stash, 10, 6, "stash"))
		"smith":
			if G.stock.is_empty(): G.refresh_stock()
			left.add_child(dim("판매 물품 · 야영지에 돌아올 때마다 바뀝니다")); left.add_child(grid(G.stock, 10, 6, "stock"))
			if P.get("imbue", 0): left.add_child(btn("각인하기 (1회) · 일반 장비를 희귀로", _imbue_menu, true))
		"merc": _merc_info(left)
	var right := vbox(); root.add_child(right)
	right.add_child(dim("가방 · 10×4")); right.add_child(grid(P.inv, 10, 4, "inv"))
	if page == "inv":
		var row := hbox()
		row.add_child(btn("능력치", func(): open("char"))); row.add_child(btn("기술", func(): open("skills"))); row.add_child(btn("임무", func(): open("quest")))
		right.add_child(row)

func _sell_all() -> void:
	var g := 0
	for it in G.P.inv.duplicate():
		if it.r == 0 and it.b != "rune" and not it.has("rw") and not it.has("sk"):
			g += G.item_val(it); G.P.inv.erase(it)
	G.P.gold += g
	if g: Sfx.play("gold")
	render()

func _imbue_menu() -> void:
	var c2 = G.P.inv.filter(func(i): return i.r == 0 and D.BASES[i.b].has("slot") and not i.has("rw") and not (i.has("so") and not i.so.is_empty()))
	var items := []
	for o in c2: items.append([o.n, func(): G.imbue(o); _close_tip(); render()])
	_menu("각인할 장비", "일반 등급 장비가 희귀 장비로 다시 만들어집니다", items, "가방에 일반 등급 장비가 없습니다")

func _merc_info(left: VBoxContainer) -> void:
	left.custom_minimum_size.x = maxf(260, 8*c)
	var M: Dictionary = G.merc
	var s := G.merc_stats() if G.P.merc != null else {}
	if M.is_empty():
		var tmp_lvl: int = G.P.lvl
		left.add_child(lab("\"활 잘 쏘는 녀석이 하나 있지. 금화 %d이면 너와 함께 다닐 거야.\"" % G.merc_cost()))
		left.add_child(kv("궁수 · 레벨", str(tmp_lvl)))
		left.add_child(kv("생명력", str(45 + tmp_lvl*12)))
		left.add_child(kv("피해", "%d-%d" % [roundi(2*(1+.25*(tmp_lvl-1))), roundi(6*(1+.25*(tmp_lvl-1)))]))
		left.add_child(btn("고용 · %d 금화" % G.merc_cost(), func(): G.hire_merc(); render(), true))
		return
	left.add_child(lab(("\"%s이(가) 쓰러졌어. 금화 %d이면 다시 일으켜 세우지.\"" % [M.name, G.merc_revive_cost()]) if M.dead else ("\"%s은(는) 잘 따라다니고 있나?\"" % M.name)))
	var row := hbox(); left.add_child(row)
	var eq: Dictionary = G.P.merc.eq
	for sl in [["weapon",2,3,"무기"],["helm",2,2,"투구"],["armor",2,3,"갑옷"]]:
		var cell := ItemCell.new(); cell.it = eq.get(sl[0]); cell.src = "meq"; cell.slot = sl[0]; cell.empty_label = sl[3]
		cell.custom_minimum_size = Vector2(sl[1]*c*.8, sl[2]*c*.8); cell.pressed.connect(_cell_pressed.bind(cell)); row.add_child(cell)
	left.add_child(kv(M.name + " · 레벨", str(M.lvl)))
	left.add_child(kv("생명력", "%d / %d" % [ceili(M.hp), M.maxhp]))
	left.add_child(kv("피해", "%d-%d" % [roundi(M.d[0]), roundi(M.d[1])]))
	left.add_child(kv("명중률 / 방어력", "%d / %d" % [M.ar, M.def]))
	left.add_child(kv("저항 · 흡수", "%d%% · %d%%" % [M.res, M.leech]))
	left.add_child(kv("처치 수", str(M.get("kills", 0))))
	if M.dead: left.add_child(btn("되살리기 · %d 금화" % G.merc_revive_cost(), func(): G.revive_merc(); render(), true))
	left.add_child(dim("가방의 무기·투구·갑옷을 눌러 용병에게 줄 수 있어요"))

func _page_char(root: HBoxContainer) -> void:
	var P: Dictionary = G.P; var st: Dictionary = P.st
	var left := vbox(); left.custom_minimum_size.x = 300; root.add_child(left)
	left.add_child(lab(("남은 능력치 점수 %d" % P.sp) if P.sp else ("잿불 투사 · 레벨 %d" % P.lvl), 16, Color("#ffd28a")))
	for k in [["str","힘"],["dex","민첩"],["vit","활력"],["ene","에너지"]]:
		var row := hbox()
		var l := lab(k[1], 15); l.custom_minimum_size.x = 90; row.add_child(l)
		var bonus: int = st[k[0]] - P.base[k[0]]
		var v := lab(str(st[k[0]]) + (("  (+%d)" % bonus) if bonus else ""), 15, Color("#8d96ff") if bonus else Color("#e8dcc0")); v.custom_minimum_size.x = 110; row.add_child(v)
		if P.sp: row.add_child(btn("+", func(): P.base[k[0]] += 1; P.sp -= 1; G.recalc(); G.merc_sync(); render(), true, 30, 44))
		left.add_child(row)
	left.add_child(dim("힘: 피해 +1% · 민첩: 명중률·방어력 · 활력: 생명력 +4 · 에너지: 마나 +1"))
	left.add_child(btn("설정", func(): open("cfg")))
	var right := vbox(); right.size_flags_horizontal = Control.SIZE_EXPAND_FILL; root.add_child(right)
	right.add_child(kv("경험치", "%d / %d" % [P.exp, D.EXP[mini(100, P.lvl+1)]]))
	right.add_child(kv("피해", "%d-%d%s" % [st.dmin, st.dmax, (" (+화염 %d-%d)" % [st.fmin, st.fmax]) if st.fmax else ""]))
	right.add_child(kv("명중률", str(st.ar))); right.add_child(kv("공격 간격", "%.2f초" % st.aspd))
	right.add_child(kv("방어력", str(st.def))); right.add_child(kv("막기 확률", "%d%%" % roundi(st.blk)))
	right.add_child(kv("생명력", "%d / %d" % [ceili(P.life), st.maxLife])); right.add_child(kv("마나", "%d / %d" % [floori(P.mana), st.maxMana]))
	right.add_child(kv("화염 / 냉기 / 번개 저항", "%d%% / %d%% / %d%%" % [st.res.f, st.res.c, st.res.l]))
	right.add_child(kv("마법 아이템 발견", "%d%%" % st.mf)); right.add_child(kv("생명력 흡수", "%d%%" % st.leech)); right.add_child(kv("이동 속도", "+%d%%" % st.fr))
	right.add_child(dim("시험용 도구"))
	var fl := HFlowContainer.new(); right.add_child(fl)
	fl.add_child(btn("레벨 +1", func(): G.gain_exp(D.EXP[P.lvl+1] - P.exp); render(), false, 30))
	fl.add_child(btn("금화 +1000", func(): P.gold += 1000; render(), false, 30))
	fl.add_child(btn("희귀 아이템", func():
		var it := D.roll_item(maxi(P.lvl, D.mlvl(maxi(1, P.maxFloor))), P.st.mf, 2)
		G.toast(it.n + " 생성" if G.place(P.inv, 10, 4, it) else "가방이 가득 찼습니다"); render(), false, 30))
	fl.add_child(btn("고유 아이템", func():
		var u: Dictionary = D.pick(D.UNI); var it := D.mk_item(u.b, 3, u.lv, u)
		G.toast(it.n + " 생성" if G.place(P.inv, 10, 4, it) else "가방이 가득 찼습니다"); render(), false, 30))
	fl.add_child(btn("룬 3개", func():
		for i in 3: G.place(P.inv, 10, 4, D.mk_rune(D.RI(0, D.RUNES.size()-1)))
		G.toast("룬 3개 생성"); render(), false, 30))
	fl.add_child(btn("소켓 장비", func():
		var k: String = D.pick(["sword","broad","quilt","leather","hood","round"]); var it := D.mk_item(k, 0, P.lvl)
		it.sk = mini(D.BASES[k].w*D.BASES[k].h, D.RI(2, 3)); it.so = []
		G.toast(("소켓 %d개 %s 생성" % [it.sk, it.n]) if G.place(P.inv, 10, 4, it) else "가방이 가득 찼습니다"); render(), false, 30))

func _page_skills(root: HBoxContainer) -> void:
	var P: Dictionary = G.P
	var col := vbox(); col.size_flags_horizontal = Control.SIZE_EXPAND_FILL; root.add_child(col)
	col.add_child(lab(("남은 기술 점수 %d" % P.kp) if P.kp else "남은 기술 점수 없음", 16, Color("#ffd28a")))
	for i in 4:
		var s: Dictionary = D.SK[i]; var lv: int = P.sk[i]; var ok := G.can_learn(i)
		var row := hbox(); col.add_child(row)
		var ic := TextureRect.new(); ic.texture = AS.ui("sk_" + s.img + ".jpg"); ic.custom_minimum_size = Vector2(56, 56)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if lv == 0: ic.modulate = Color(.4, .4, .4)
		row.add_child(ic)
		var info := vbox(); info.size_flags_horizontal = Control.SIZE_EXPAND_FILL; row.add_child(info)
		info.add_child(lab("%s   %s" % [s.n, ("레벨 %d" % lv + ((" (+%d)" % P.st.allskill) if P.st.allskill else "")) if lv else "미습득"], 15, Color("#cfa765")))
		if lv: info.add_child(lab(sk_desc(i, G.sk_lv(i)), 13))
		info.add_child(lab(("다음: " + sk_desc(i, (G.sk_lv(i) if lv else 0) + 1)) if lv < 20 else "최대 레벨", 12, Color("#9ab0ff")))
		info.add_child(dim("마나 %d · 요구 레벨 %d%s" % [s.mana, s.req, (" · 선행: " + D.SK[s.pre].n) if s.pre >= 0 else ""]))
		if not ok[0] and P.kp: info.add_child(lab(ok[1], 12, Color("#e2554a")))
		if P.kp and ok[0]: row.add_child(btn("+", func(): P.sk[i] += 1; P.kp -= 1; Sfx.play("equip"); render(), true, 40, 50))

func _page_quest(root: HBoxContainer) -> void:
	var col := vbox(); col.size_flags_horizontal = Control.SIZE_EXPAND_FILL; root.add_child(col)
	for q in G.QUESTS:
		var st: int = G.P.q.get(q.k, 0)
		var row := hbox(); col.add_child(row)
		var tag := lab(["진행", "진행", "보고", "완료"][st], 13, [Color("#e8dcc0"), Color("#e8dcc0"), Color("#ffb867"), Color("#cfa765")][st])
		tag.custom_minimum_size.x = 44; row.add_child(tag)
		var info := vbox(); info.size_flags_horizontal = Control.SIZE_EXPAND_FILL; row.add_child(info)
		info.add_child(lab(q.n, 15, Color("#cfa765"))); info.add_child(lab(q.d[st], 13)); info.add_child(dim("의뢰: " + q.giver))
	col.add_child(dim("임무 보상은 의뢰한 사람과 이야기하면 받습니다"))

func _page_cube(root: HBoxContainer) -> void:
	var P: Dictionary = G.P
	var sel = P.inv.filter(func(i): return cube_sel.has(i.id))
	var left := vbox(); left.custom_minimum_size.x = maxf(280, 9*c); root.add_child(left)
	left.add_child(dim("재료를 눌러 고른 뒤 재련"))
	var names := ", ".join(sel.map(func(i): return i.n)) if not sel.is_empty() else "없음"
	left.add_child(lab("고른 재료: " + names, 13))
	var row := hbox(); left.add_child(row)
	var go := btn("재련", func(): G.cube(sel); cube_sel.clear(); render(), true); go.disabled = sel.is_empty(); row.add_child(go)
	row.add_child(btn("선택 해제", func(): cube_sel.clear(); render()))
	left.add_child(dim("조합법"))
	left.add_child(lab("같은 룬 3개 → 다음 룬 (최대 공)\n마법 아이템 + 룬 3개 → 마법 옵션 다시 굴림\n소켓 없는 일반 장비 + 룬 2개 → 소켓 뚫기 (1~4)\n소켓 장비 + 재 룬 → 박힌 룬 제거", 12))
	left.add_child(dim("룬워드 · 일반 등급 장비에 순서대로"))
	var t := ""
	for w in G.RWD:
		t += "%s · %s %d소켓 · %s\n" % [w.n, {"W":"무기","A":"갑옷","H":"투구","S":"방패"}[w.sl], w.r.size(), " + ".join(w.r.map(func(i): return D.RUNES[i].n))]
	left.add_child(lab(t.strip_edges(), 12, Color("#ffcf9a")))
	var right := vbox(); root.add_child(right)
	right.add_child(dim("가방")); right.add_child(grid(P.inv, 10, 4, "inv"))

func _page_wp(root: HBoxContainer) -> void:
	var col := vbox(); col.size_flags_horizontal = Control.SIZE_EXPAND_FILL; root.add_child(col)
	col.add_child(dim("활성화한 길목석 사이를 오갑니다 · 길목석은 들판 2구역, 그 뒤로 세 층마다 있습니다"))
	var cur: int = G.area.floor
	var lst := [0]
	for f in G.P.wps: lst.append(int(f))
	lst.sort()
	for f in lst:
		var name := "재의 야영지 · 마을" if f == 0 else "%s %s · 몬스터 레벨 %d" % [D.floor_info(f).name, D.floor_info(f).sub, D.mlvl(f)]
		var b := btn(name, func(): close(); G.travel(f, "wp"), false, 38)
		b.disabled = f == cur; col.add_child(b)

func _page_cfg(root: HBoxContainer) -> void:
	var col := vbox(); col.custom_minimum_size.x = 520; root.add_child(col)
	for r in [["persp","원근 효과","바닥을 비스듬히 기울여 먼 곳이 작아 보이게 합니다 (2.5D)"],
			["shadow","동적 그림자와 조명","횃불과 내 불빛 반대쪽으로 그림자가 늘어지고, 불가에서는 몸이 따뜻한 빛을 받습니다"],
			["hq","고화질","폰의 실제 해상도(최대 QHD+)로 그립니다. 끄면 해상도를 낮춰 발열과 배터리 소모를 줄입니다"]]:
		var row := hbox(); col.add_child(row)
		var info := vbox(); info.size_flags_horizontal = Control.SIZE_EXPAND_FILL; row.add_child(info)
		info.add_child(lab(r[1], 15)); info.add_child(dim(r[2]))
		var on: bool = G.cfg.get(r[0], 1) == 1
		row.add_child(btn("켜짐" if on else "꺼짐", func(): G.cfg[r[0]] = 0 if on else 1; G.save_cfg(); render(), on, 34, 90))

# ===================== tooltip =====================
func _close_tip() -> void:
	if tip: tip.queue_free(); tip = null

func tip_bbcode(it: Dictionary) -> String:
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
	add_child(pc); tip = pc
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
		if it.b == "rune" and page == "inv": act.call("소켓에 박기", func(): _socket_menu(it); tip.set_meta("keep", true), true)
		if b.has("slot"): act.call("장착", func(): G.equip(it), true, G.can_equip(it))
		if page == "shop" or page == "smith": act.call("판매 · %d 금화" % G.item_val(it), func(): P.gold += G.item_val(it); P.inv.erase(it); Sfx.play("gold"))
		if page == "merc" and not G.merc.is_empty() and b.get("slot", "") in ["weapon","helm","armor"]:
			act.call("용병에게 장착", func():
				var sl: String = b.slot; var old = P.merc.eq.get(sl); P.inv.erase(it)
				if old != null and not G.place(P.inv, 10, 4, old): P.inv.append(it); G.toast("가방에 자리가 없습니다")
				else: P.merc.eq[sl] = it; G.merc_sync(); Sfx.play("equip"), true, P.lvl >= it.req)
		if page == "stash":
			act.call("보관함으로", func():
				var t: Array = P.stash.duplicate()
				if G.place(t, 10, 6, it): P.stash = t; P.inv.erase(it)
				else: G.toast("보관함이 가득 찼습니다"))
		if page == "inv": act.call("바닥에 버리기", func(): P.inv.erase(it); G.drop(G.pl.x, G.pl.y, {"kind":"item","it":it}))
	elif src == "eq": act.call("해제", func(): G.unequip(slot), true)
	elif src == "stash":
		act.call("가방으로", func():
			var t: Array = P.inv.duplicate()
			if G.place(t, 10, 4, it): P.inv = t; P.stash.erase(it)
			else: G.toast("가방이 가득 찼습니다"), true)
	elif src == "meq":
		act.call("가방으로 해제", func():
			if G.place(P.inv, 10, 4, it): P.merc.eq.erase(slot); G.merc_sync()
			else: G.toast("가방이 가득 찼습니다"), true)
	elif src == "stock":
		var pr: int = G.item_val(it) * 3
		act.call("구매 · %d 금화" % pr, func():
			var t: Array = P.inv.duplicate()
			if P.gold < pr: G.toast("금화가 부족합니다")
			elif G.place(t, 10, 4, it): P.inv = t; P.gold -= pr; G.stock.erase(it); Sfx.play("gold")
			else: G.toast("가방이 가득 찼습니다"), true, P.gold >= pr)
	var cl := btn("닫기", func(): _close_tip(); render()); fl.add_child(cl)
	_place_tip()
	(fl.get_child(0) as Control).grab_focus.call_deferred() if G.has_meta("pad") else null

func _socket_menu(rune: Dictionary) -> void:
	var c2 := []
	for i in G.P.inv:
		if i.has("sk") and i.so.size() < i.sk: c2.append([i, "가방"])
	for s in G.P.eq:
		var i: Dictionary = G.P.eq[s]
		if i.has("sk") and i.so.size() < i.sk: c2.append([i, "장착"])
	var items := []
	for e in c2: items.append(["%s · %s · 소켓 %d/%d" % [e[0].n, e[1], e[0].so.size(), e[0].sk], func(): G.insert_rune(rune, e[0]); _close_tip(); render()])
	_menu(rune.n + " 박을 곳", "한 번 박은 룬은 재련함에서 재 룬으로만 뺄 수 있어요 (룬은 사라짐)", items, "빈 소켓이 있는 장비가 없습니다")

func _menu(title: String, sub: String, items: Array, empty: String) -> void:
	var pc := _tip_frame(360); var v := vbox(); pc.add_child(v)
	v.add_child(lab(title, 16, Color("#ffa64a"))); v.add_child(dim(sub))
	if items.is_empty(): v.add_child(lab(empty, 13))
	for e in items: v.add_child(btn(e[0], e[1], false, 34))
	v.add_child(btn("취소", func(): _close_tip(); render()))
	_place_tip()
	if G.has_meta("pad"): (v.get_child(2) as Control).grab_focus.call_deferred()
