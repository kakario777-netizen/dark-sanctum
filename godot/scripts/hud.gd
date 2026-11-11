extends Control
## D2-style HUD drawn at native resolution: orbs, statues, stone bar, skill wheel, joystick,
## context button, minimap/automap, floating text, toasts, title & death screens, waypoint list.
## Also owns touch / keyboard / gamepad input.

var main
var panel
var font: Font
var font_b: Font
var font_num: Font
var toasts: Array = []
var mode := "menu"             # menu | play
var dead_lost := -1
var wp_open := false
var big_map := false
var label_rects: Array = []

# touch state
var joy_id := -1
var joy_o := Vector2.ZERO
var joy_p := Vector2.ZERO
var atk_id := -1
var pad_prev := {}
var buttons: Array = []         # [{id, c:Vector2, r:float, kind}]

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = load("res://fonts/NanumMyeongjo-Bold.ttf")
	font_b = load("res://fonts/NanumMyeongjo-ExtraBold.ttf")
	font_num = load("res://fonts/Cinzel.ttf")
	G.toast_msg.connect(func(t): toasts.append({"t":t,"time":0.0}); if toasts.size() > 4: toasts.pop_front())
	G.died.connect(func(lost): dead_lost = lost)
	G.wp_menu.connect(func(): wp_open = true)

var menu_k := 0.0          # 0 = 숨김, 1 = 다 나옴 (오른쪽에서 슬라이드)
var menu_since := 0.0
func _process(dt: float) -> void:
	size = get_viewport_rect().size
	menu_k = move_toward(menu_k, 1.0 if menu_open else 0.0, dt * 5.0)
	if menu_open:
		menu_since += dt
		if menu_since > 4.0 or (mode == "play" and (absf(G.inp.jx) + absf(G.inp.jy) > .3 or G.inp.atk)): menu_open = false
	else: menu_since = 0.0
	for t in toasts: t.time += dt
	toasts = toasts.filter(func(t): return t.time < 3.2)
	queue_redraw()

# ===================== layout =====================
## 이모탈식 배치: 좌상단 상태 아이콘(생명력·마나 한 구슬), 우상단 지도 + 메뉴 버튼, 우하단 공격·스킬 묶음
var menu_open := false
func L() -> Dictionary:
	var W := size.x; var H := size.y
	var u := H / 100.0                  # 화면 높이 1% 단위
	var d := {"u": u}
	d.panel = Rect2(0, H - 12*u, W, 12*u)                        # 아래 얇은 돌 패널
	d.orbr = 9.5*u
	d.lorb = Vector2(11*u, H - 11*u); d.morb = Vector2(W - 11*u, H - 11*u)
	var bs := 9.0*u; d.bs = bs
	var bx0 := W/2 - 2*bs - 1.5*u
	d.belt = []
	for i in 4: d.belt.append(Rect2(bx0 + i*(bs + u), H - 10.6*u, bs, bs))
	d.smr = 3.6*u
	d.tp = Vector2(bx0 - 6.5*u, H - 6.1*u)                        # 귀환
	d.run = Vector2(bx0 + 4*bs + 3*u + 6.5*u, H - 6.1*u)          # 걷기·달리기
	d.mm = Vector2(bx0 + 4*bs + 3*u + 15*u, H - 6.1*u)            # 미니 메뉴 ▲
	d.sta = Rect2(bx0, H - 1.3*u, 4*bs + 3*u, .7*u)
	d.exp = Rect2(21*u, H - 12.4*u, W - 42*u, .8*u)
	d.atk = Vector2(W - 31*u, H - 33*u); d.atkr = 10.0*u; d.skr = 5.6*u
	d.sk = []
	for i in 4:
		var a := deg_to_rad(180.0 + i * 32.0)
		d.sk.append(d.atk + Vector2(cos(a), sin(a)) * 21*u)
	d.page = d.atk + Vector2(cos(deg_to_rad(318.0)), sin(deg_to_rad(318.0))) * 17*u   # 스킬 묶음 바꾸기
	d.swap = d.atk + Vector2(cos(deg_to_rad(140.0)), sin(deg_to_rad(140.0))) * 15.5*u   # 무기 Ⅰ/Ⅱ
	d.ctx = d.atk + Vector2(-37*u, 11*u)
	d.mini = Rect2(W - 31*u, 1.8*u, 29*u, 20*u)
	d.merc = Rect2(2*u, 2*u, 9*u, 11*u)
	d.menu_r = 4.4*u
	d.menu_items = []
	for i in MENU_ITEMS.size(): d.menu_items.append(Vector2(W/2 + (i - 2.5) * 11*u, H - 21*u))
	return d

const MENU_ITEMS := [["char", "능력치", "ico_char.png"], ["inv", "가방", "ico_inv.png"], ["skills", "스킬", "ico_skill.png"], ["quest", "임무", "ico_quest.png"], ["map", "지도", ""], ["cfg", "설정", ""]]

# ===================== drawing =====================
func _str(p: Vector2, s: String, sz: int, col: Color, align := HORIZONTAL_ALIGNMENT_CENTER, f: Font = null, outline := 4) -> void:
	var fo: Font = f if f else font
	var w := 2000.0
	var pos := p
	if align == HORIZONTAL_ALIGNMENT_CENTER: pos.x -= w/2
	elif align == HORIZONTAL_ALIGNMENT_RIGHT: pos.x -= w
	if outline > 0: draw_string_outline(fo, pos, s, align, w, sz, outline, Color(0,0,0,.85))
	draw_string(fo, pos, s, align, w, sz, col)

func _tex_c(t: Texture2D, c: Vector2, sz: Vector2, col := Color.WHITE) -> void:
	draw_texture_rect(t, Rect2(c - sz/2, sz), false, col)

func _draw() -> void:
	if mode == "menu" or mode == "title": return
	if G.area.is_empty(): return
	_draw_world_text()
	var l := L()
	_draw_panel(l)
	_draw_status(l)
	_draw_actions(l)
	_draw_ctx(l)
	_draw_minimap(l)
	_draw_menu(l)
	_draw_toasts()
	if G.cast_prog >= 0:
		var r := Rect2(size.x/2 - 90, size.y*.62, 180, 10)
		draw_rect(r, Color(0,0,0,.7)); draw_rect(Rect2(r.position, Vector2(r.size.x * G.cast_prog, r.size.y)), Color(.45, .55, 1))
		_str(r.position + Vector2(90, -6), "귀환 주문서", 13, Color("#c8d4ff"))
	if wp_open: _draw_wp()
	if dead_lost >= 0: _draw_death()

func _draw_title() -> void:
	var t := AS.ui("title.jpg")
	var sc := maxf(size.x / t.get_width(), size.y / t.get_height())
	var ts := Vector2(t.get_width(), t.get_height()) * sc
	draw_texture_rect(t, Rect2((size - ts)/2, ts), false)
	draw_rect(Rect2(Vector2.ZERO, size), Color(.02, .01, .01, .55))
	_str(Vector2(size.x/2, size.y*.36), "엠 버 폴", 64, Color("#e8c890"), HORIZONTAL_ALIGNMENT_CENTER, font_b, 10)
	_str(Vector2(size.x/2, size.y*.36 + 34), "EMBERFALL", 20, Color("#a08860"), HORIZONTAL_ALIGNMENT_CENTER, font_num, 6)
	buttons.clear()
	var y := size.y * .62
	_btn(Rect2(size.x/2 - 110, y, 220, 42), "새로 시작", "new")
	if G.has_save(): _btn(Rect2(size.x/2 - 110, y + 54, 220, 42), "이어하기", "cont")
	_str(Vector2(size.x/2, size.y - 14), "고도 엔진판 1단계 · 핵심 플레이", 12, Color("#8a7a60"))

var _btn_sb: StyleBoxTexture
func _btn(r: Rect2, label: String, id: String) -> void:
	if _btn_sb == null:
		_btn_sb = StyleBoxTexture.new(); _btn_sb.texture = AS.ui("btn.png")
		_btn_sb.texture_margin_left = 168; _btn_sb.texture_margin_right = 168
	var s := r.size.y / 192.0
	draw_set_transform(r.position, 0, Vector2(s, s))
	draw_style_box(_btn_sb, Rect2(Vector2.ZERO, r.size / s))
	draw_set_transform(Vector2.ZERO)
	_str(r.get_center() + Vector2(0, 6), label, int(r.size.y * .42), Color("#e8d8b4"))
	buttons.append({"id":id, "rect":r})

## 아래 패널: 경험치 줄 · 벨트 4칸 · 기력 · 귀환 · 걷기/달리기 · 미니 메뉴, 양끝 생명·마나 구슬
func _draw_panel(l: Dictionary) -> void:
	var P: Dictionary = G.P; var u: float = l.u
	Art.draw(self, "hud_panel", l.panel)
	# 경험치
	var e0: int = DB.exp_for(P.lvl, P.get("cls", "bar")); var e1: int = DB.exp_for(mini(99, P.lvl+1), P.get("cls", "bar"))
	var xk := clampf(float(P.exp - e0) / maxf(1, e1 - e0), 0, 1)
	var xr: Rect2 = l.exp
	draw_rect(xr, Color(0, 0, 0, .7)); draw_rect(Rect2(xr.position, Vector2(xr.size.x * xk, xr.size.y)), Color("#cfa765"))
	# 벨트
	var LT: Dictionary = AS.A.loot
	for j in 4:
		var r: Rect2 = l.belt[j]
		Art.draw(self, "hud_belt_slot", r)
		var col: Array = P.belt[j]
		if col.is_empty():
			_str(r.get_center() + Vector2(0, r.size.y * .15), ["↑", "→", "↓", "←"][j] if G.has_meta("pad") else str(j + 1), int(r.size.y * .4), Color("#5a4a38"), HORIZONTAL_ALIGNMENT_CENTER, font, 2)
			continue
		var code: String = col[0]
		var f = LT.l.get(lootview_icon(code))
		if f != null:
			var s2 := r.size.y * .8 / maxf(f[2], f[3])
			draw_texture_rect_region(AS.tex(LT.img), Rect2(r.get_center() - Vector2(f[2], f[3])*s2/2, Vector2(f[2], f[3])*s2), Rect2(f[0], f[1], f[2], f[3]), pot_tint(code))
		_str(r.end - Vector2(3, 3), str(col.size()), int(r.size.y * .3), Color("#f0e0c0"), HORIZONTAL_ALIGNMENT_RIGHT, font_num, 3)
	# 기력
	var sr: Rect2 = l.sta
	var sfr: float = clampf(P.get("sta", 0.0) / maxf(1.0, P.st.get("maxSta", 1)), 0, 1)
	draw_rect(sr, Color(0, 0, 0, .7)); draw_rect(Rect2(sr.position, Vector2(sr.size.x * sfr, sr.size.y)), Color(.85, .7, .15) if sfr > .15 else Color(.85, .3, .1))
	# 작은 버튼: 귀환 · 걷기/달리기 · 미니 메뉴
	var tn: int = int(P.scr.get("tsc", 0))
	_small_btn(l.tp, l.smr, "귀환", str(tn), Color(.6, .8, 1))
	_small_btn(l.run, l.smr, "걷기" if P.get("walkmode", false) else "달리기", "", Color("#e8d8b4"))
	_small_btn(l.mm, l.smr, "▲" if not menu_open else "▼", "", Color("#e8d8b4"))
	if (P.sp > 0 or P.kp > 0) and not menu_open: draw_circle(l.mm + Vector2(l.smr*.75, -l.smr*.75), l.smr*.3, Color("#c0392b"))
	# 구슬
	_draw_orb2(l.lorb, l.orbr, P.life / maxf(1, P.st.maxLife), Color(.85, .1, .08), Color(.25, .01, .01), "hud_orb_l")
	_draw_orb2(l.morb, l.orbr, P.mana / maxf(1, P.st.maxMana), Color(.2, .32, .95), Color(.02, .03, .2), "hud_orb_r")
	_str(l.lorb + Vector2(0, -l.orbr - 1.4*u), "%d / %d" % [ceili(maxf(0, P.life)), P.st.maxLife], int(2.6*u), Color("#ff9a90"), HORIZONTAL_ALIGNMENT_CENTER, font_num, 3)
	_str(l.morb + Vector2(0, -l.orbr - 1.4*u), "%d / %d" % [floori(P.mana), P.st.maxMana], int(2.6*u), Color("#9eb4ff"), HORIZONTAL_ALIGNMENT_CENTER, font_num, 3)
	var lb: Vector2 = l.lorb + Vector2(l.orbr * .8, -l.orbr * .55)
	draw_circle(lb, 2.4*u, Color(.05, .03, .02)); draw_arc(lb, 2.4*u, 0, TAU, 20, Color("#a8864e"), 1.5)
	_str(lb + Vector2(0, .9*u), str(P.lvl), int(2.6*u), Color("#e8c890"), HORIZONTAL_ALIGNMENT_CENTER, font_num, 2)

func _small_btn(c: Vector2, r: float, label: String, num: String, col: Color) -> void:
	if not Art.draw(self, "hud_btn_small", Rect2(c - Vector2(r, r), Vector2(r, r) * 2)):
		draw_circle(c, r, Color(.08, .06, .04, .95)); draw_arc(c, r, 0, TAU, 24, Color("#a8864e"), 1.5)
	var fs := int(r * (.5 if label.length() > 1 else .8))
	_str(c + Vector2(0, fs * .36), label, fs, col, HORIZONTAL_ALIGNMENT_CENTER, font, 2)
	if num != "": _str(c + Vector2(r * .9, r * 1.05), num, int(r * .5), Color("#f0e0c0") if num != "0" else Color("#e2554a"), HORIZONTAL_ALIGNMENT_RIGHT, font_num, 3)

## 디아2식 구슬: 액체 + 유리 + 틀(그림 자리)
func _draw_orb2(c: Vector2, r: float, frac: float, col: Color, deep: Color, slot: String) -> void:
	frac = clampf(frac, 0, 1)
	draw_circle(c, r, Color(.02, .015, .015))
	var top := c.y + r - 2*r*frac + sin(G.time * 2.4) * r * .03
	if frac > .005:
		var s0 := clampf((top - c.y) / r, -1, 1)
		var a0 := asin(s0); var a1 := PI - a0
		var fp := PackedVector2Array(); var fc := PackedColorArray()
		for i in 41:
			var a := lerpf(a0, a1, i / 40.0)
			var p := c + Vector2(cos(a), sin(a)) * r
			fp.append(p); fc.append(deep.lerp(col, clampf((c.y + r - p.y) / (2*r), 0, 1) * .9 + .1))
		draw_polygon(fp, fc)
	draw_set_transform(c + Vector2(-r*.25, -r*.45), -.5, Vector2(1, .55)); draw_circle(Vector2.ZERO, r*.38, Color(1, 1, 1, .10)); draw_set_transform(Vector2.ZERO)
	var fr := r * 1.32
	if not Art.draw(self, slot, Rect2(c - Vector2(fr, fr), Vector2(fr, fr) * 2)):
		draw_arc(c, r + 2, 0, TAU, 48, Color("#8a6a3c"), 4.0); draw_arc(c, r + 6, 0, TAU, 48, Color("#3a2a18"), 3.0)

## 왼쪽 위: 용병 초상·체력, 버프 줄
func _draw_status(l: Dictionary) -> void:
	var P: Dictionary = G.P; var u: float = l.u
	var by := 2.0*u
	if not G.merc.is_empty():
		var M: Dictionary = G.merc; var mr: Rect2 = l.merc
		Art.draw(self, "hud_merc", mr)
		_str(mr.get_center() + Vector2(0, 1.2*u), "용병", int(2.4*u), Color("#a89878"))
		var hb := Rect2(mr.position.x, mr.end.y + .5*u, mr.size.x, 1.2*u)
		draw_rect(hb, Color(0, 0, 0, .7)); draw_rect(Rect2(hb.position, Vector2(hb.size.x * (M.hp / M.maxhp if not M.dead else 0.0), hb.size.y)), Color("#2f7a34"))
		by = hb.end.y + 3.6*u
	var bx := 2.0*u
	var chips := []
	for k in G.pl.get("buffs", {}):
		chips.append([{"shout": "고함", "bo": "전투 명령", "bc": "전투 지휘", "frenzy": "광란", "berserk": "폭주", "conc": "집중", "stapot": "지구력 물약", "amp": "저주(피해 증폭)", "chill": "냉기(느려짐)", "antidote": "해독", "thaw": "해동"}.get(k, k), ceili(G.pl.buffs[k].t), Color("#ffd28a")])
	if P.has("shr") and P.shr != null and P.shr.t > 0: chips.append([P.shr.n, ceili(P.shr.t), Color("#d8b8ff")])
	for ch in chips:
		var t: String = "%s %d" % [ch[0], ch[1]]
		var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(2.4*u)).x + 2*u
		var br := Rect2(bx, by - 2.6*u, w, 3.4*u)
		draw_rect(br, Color(0, 0, 0, .65)); draw_rect(br, Color("#8a6a3c"), false, 1.0)
		_str(Vector2(bx + u, by), t, int(2.4*u), ch[2], HORIZONTAL_ALIGNMENT_LEFT)
		bx += w + u

## 미니 메뉴: 패널 위로 펼쳐지는 아이콘 줄 (캐릭터·가방·기술·퀘스트·지도·설정)
func _draw_menu(l: Dictionary) -> void:
	if menu_k <= 0.0: return
	var P: Dictionary = G.P; var r: float = l.menu_r
	var ease := 1.0 - pow(1.0 - menu_k, 3)
	for i in MENU_ITEMS.size():
		var it: Array = MENU_ITEMS[i]; var p: Vector2 = l.menu_items[i]
		p.y += (1.0 - ease) * 14 * l.u
		var a := ease
		if not Art.draw(self, "hud_menu_icons", Rect2(p - Vector2(r, r), Vector2(r, r) * 2), Color(1, 1, 1, a), i):
			draw_circle(p, r + 1, Color(0, 0, 0, .75 * a)); draw_circle(p, r, Color(.12, .09, .06, .95 * a)); draw_arc(p, r, 0, TAU, 24, Color("#6a5434"), 1.5)
			_str(p + Vector2(0, r*.25), it[1].left(1), int(r*.8), Color(.9, .85, .7, a))
		_str(p + Vector2(0, r + r*.75), it[1], int(r*.55), Color(.9, .86, .75, a))
		if (it[0] == "char" and P.sp > 0) or (it[0] == "skills" and P.kp > 0):
			draw_circle(p + Vector2(r*.75, -r*.75), r*.3, Color("#c0392b"))

func _draw_orb(c: Vector2, r: float, frac: float, col: Color, deep: Color, txt: String) -> void:
	frac = clampf(frac, 0, 1)
	draw_circle(c, r, Color(.02, .015, .015))
	# liquid: circle segment below the fill line, darker toward the bottom
	var rr := r - 3
	var top := c.y + rr - 2*rr*frac
	if frac > .005:
		var s0 := clampf((top - c.y) / rr, -1, 1)
		var a0 := asin(s0); var a1 := PI - a0
		var fp := PackedVector2Array(); var fc := PackedColorArray()
		for i in 41:
			var a := lerpf(a0, a1, i / 40.0)
			var p := c + Vector2(cos(a), sin(a)) * rr
			fp.append(p); fc.append(deep.lerp(col, clampf((c.y + rr - p.y) / (2*rr), 0, 1) * .9 + .1))
		draw_polygon(fp, fc)
		var hw := rr * cos(a0)
		draw_line(Vector2(c.x - hw, top), Vector2(c.x + hw, top), Color(1, 1, 1, .25), 1.5)
	# glass highlight
	draw_set_transform(c + Vector2(-r*.25, -r*.45), -.5, Vector2(1, .55))
	draw_circle(Vector2.ZERO, r*.38, Color(1, 1, 1, .10))
	draw_set_transform(Vector2.ZERO)
	_tex_c(AS.ui("ring.png"), c, Vector2(r*2 + 18, r*2 + 18))
	_str(c + Vector2(0, 5), txt, 13, Color("#f2ecdf"), HORIZONTAL_ALIGNMENT_CENTER, font_num)

## 오른쪽: 큰 공격 버튼 + 스킬 4칸 반원 + 스킬 묶음 바꾸기 + 무기 Ⅰ/Ⅱ, 왼쪽: 떠오르는 조이스틱
func _draw_actions(l: Dictionary) -> void:
	var a: Vector2 = l.atk; var ar: float = l.atkr; var sr: float = l.skr
	draw_circle(a, ar, Color(.06, .045, .04, .85))
	if not Art.draw(self, "hud_btn_atk", Rect2(a - Vector2(ar, ar) * 1.18, Vector2(ar, ar) * 2.36)):
		draw_arc(a, ar + 2, 0, TAU, 48, Color("#8a6a3c"), 3.0)
	_str(a + Vector2(0, ar*.18), "공격", int(ar*.42), Color("#e8dcc0") if atk_id < 0 else Color("#ffd28a"))
	for k in 4:
		var c: Vector2 = l.sk[k]
		var i: int = G.P.slots[k] if G.P.has("slots") and k < G.P.slots.size() else -1
		draw_circle(c, sr, Color(0, 0, 0, .85))
		if i >= 0 and i < D.SK.size():
			var S: Dictionary = D.SK[i]
			var lv := G.sk_lv(i)
			var tint: Color = S.tint if lv > 0 else Color(.35, .35, .35)
			var it: Texture2D = Art.tex("icon_sk_" + S.img)
			draw_texture_rect(it if it else AS.ui("sk_" + S.img + ".jpg"), Rect2(c - Vector2(sr, sr) * .9, Vector2(sr, sr) * 1.8), false, Color.WHITE if it and lv > 0 else tint)
			if lv > 0 and G.P.mana < G.sks.mana(i, lv): draw_circle(c, sr * .9, Color(0, 0, .3, .45))
		else:
			_str(c + Vector2(0, sr*.3), "+", int(sr*.8), Color("#6a5a44"))
		if not Art.draw(self, "hud_btn_skill", Rect2(c - Vector2(sr, sr) * 1.2, Vector2(sr, sr) * 2.4)):
			draw_arc(c, sr + 1, 0, TAU, 32, Color("#8a6a3c"), 2.0)
	_small_btn(l.page, l.smr, "%d" % (int(G.P.get("skpage", 0)) + 1), "", Color("#e8d8b4"))
	_str(l.page + Vector2(0, l.smr + 2.4*l.u), "묶음", int(2.0*l.u), Color("#a89878"))
	_small_btn(l.swap, l.smr, ["Ⅰ", "Ⅱ"][int(G.P.get("wset", 0))], "", Color("#e8d8b4"))
	# 조이스틱
	var u: float = l.u
	if joy_id < 0 and mode == "play" and not big_map:
		var jc := Vector2(26*u, size.y - 30*u)
		if not Art.draw(self, "hud_joy_base", Rect2(jc - Vector2(12*u, 12*u), Vector2(24*u, 24*u)), Color(1, 1, 1, .35)):
			draw_arc(jc, 12*u, 0, TAU, 40, Color(1, 1, 1, .12), 2.0); draw_circle(jc, 5*u, Color(1, 1, 1, .06))
	if joy_id >= 0:
		if not Art.draw(self, "hud_joy_base", Rect2(joy_o - Vector2(60, 60), Vector2(120, 120)), Color(1, 1, 1, .7)):
			draw_arc(joy_o, 56, 0, TAU, 40, Color(1, 1, 1, .22), 2.5)
		var kp := joy_o + (joy_p - joy_o).limit_length(56)
		if not Art.draw(self, "hud_joy_knob", Rect2(kp - Vector2(24, 24), Vector2(48, 48)), Color(1, 1, 1, .8)):
			draw_circle(kp, 22, Color(1, 1, 1, .16))

static func lootview_icon(c: String) -> String:
	if c.begins_with("mp"): return "mp_potion"
	if c in ["tsc", "isc"]: return "scroll"
	return "hp_potion"
## 물약 색: 체력 빨강 · 마나 파랑 · 회춘 보라 · 지구력 노랑 · 해독 초록 · 해동 주황 (단계가 높을수록 밝게)
static func pot_tint(c: String) -> Color:
	if c == "tsc": return Color(.8, .85, 1)
	if c.begins_with("rv"): return Color(1.0, .55, 1.2)
	if c == "vps": return Color(1.4, 1.2, .3)
	if c == "yps": return Color(.5, 1.3, .5)
	if c == "wms": return Color(1.4, .8, .35)
	var t := int(c.substr(2)) if c.length() > 2 else 1
	return Color.WHITE.lerp(Color(1.35, 1.35, 1.35), (t - 1) / 4.0)

func _draw_ctx(l: Dictionary) -> void:
	var c = G.ctx_act
	if c == null: return
	var txt: String = c.label
	var u := size.y / 100.0
	var fs := int(3.3*u)
	var lines := [txt]
	if font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > 20*u:      # 길면 두 줄
		var cut := txt.find(" · ")
		if cut > 0: lines = [txt.substr(0, cut), txt.substr(cut + 3)]
		else:
			var mid := txt.length() / 2; var sp := txt.rfind(" ", mid)
			if sp < 0: sp = txt.find(" ", mid)
			lines = [txt.substr(0, sp), txt.substr(sp + 1)] if sp > 0 else [txt.substr(0, mid), txt.substr(mid)]
	var tw := 0.0
	for ln in lines: tw = maxf(tw, font.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var w := clampf(tw + 6*u, 18*u, 26*u)
	var h := 12*u if lines.size() > 1 else 9.5*u
	var r := Rect2(l.ctx.x - w/2, l.ctx.y - h/2, w, h)
	_btn(r, "", "ctx")
	var col := G.loot_col(c.l) if c.type == "loot" else Color("#f0e0c0")
	for i in lines.size():
		var fs2 := fs
		while fs2 > 8 and font.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs2).x > w - 2*u: fs2 -= 1
		_str(r.get_center() + Vector2(0, fs2*.36 + (i - (lines.size() - 1) / 2.0) * fs * 1.15), lines[i], fs2, col)
	if G.has_meta("pad"): _str(r.get_center() + Vector2(w/2 + 14, 6), "R2", 11, Color("#9ab0ff"), HORIZONTAL_ALIGNMENT_LEFT, font_num)

func _draw_toasts() -> void:
	var y := 64.0
	for t in toasts:
		var a := clampf(3.2 - t.time, 0, 1)
		_str(Vector2(size.x/2, y), t.t, 16, Color(1, .88, .62, a))
		y += 24

func _draw_world_text() -> void:
	var A: Dictionary = G.area; var pl: Dictionary = G.pl
	label_rects.clear()
	var sc: float = main.zoom() * size.x / main.phys.x   # world px → hud units
	# loot labels (D2: items always named on the floor nearby)
	var ls := []
	for l in A.loot:
		if l.kind != "item": continue
		if Vector2(l.x - pl.x, l.y - pl.y).length() > 11: continue
		var p: Vector2 = main.to_screen(l.x, l.y)
		ls.append({"l":l, "p":p + Vector2(0, -18*sc/2.5), "t":G.loot_name(l)})
	ls.sort_custom(func(a, b): return a.p.y > b.p.y)
	var placed := []
	for o in ls:
		var w: float = font.get_string_size(o.t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 12
		var y: float = o.p.y
		for k in 12:
			var hit = null
			for r in placed:
				if absf(r.y - y) < 18 and absf(r.x - o.p.x) < (r.w + w)/2 + 2: hit = r; break
			if hit == null: break
			y = hit.y - 19
		placed.append({"x":o.p.x, "y":y, "w":w})
		var rr := Rect2(o.p.x - w/2, y - 9, w, 18)
		draw_rect(rr, Color(0, 0, 0, .78))
		_str(Vector2(o.p.x, y + 5), o.t, 12, G.loot_col(o.l), HORIZONTAL_ALIGNMENT_CENTER, font, 0)
		label_rects.append({"r":rr.grow(4), "l":o.l})
	for n in A.npcs:
		if n.n == "": continue
		var p: Vector2 = main.to_screen(n.x, n.y)
		_str(p + Vector2(0, -58*sc/2.6), n.n, 12, Color("#e8dcc0"))
	for f in G.floats:
		var p: Vector2 = main.to_screen(f.x, f.y)
		var c: Color = f.col; c.a = 1 - f.t
		var sz := int((17 if f.big else 13) * (1 + (.12 - f.t)*4 if f.t < .12 else 1.0))
		_str(p + Vector2(0, -f.t*30 - 14), f.txt, sz, c, HORIZONTAL_ALIGNMENT_CENTER, font_num)
	for m in A.mons:
		if m.dead or not m.rank or Vector2(m.x - pl.x, m.y - pl.y).length() > 8: continue
		var p: Vector2 = main.to_screen(m.x, m.y)
		_str(p + Vector2(0, -(m.r*48 + 40)*sc/2.6), "투사" if m.rank == 1 else m.name, 11, Color("#8d96ff") if m.rank == 1 else Color("#cfa765"))
	# boss / target bar (top centre)
	var t = G.target
	if t != null and not t.dead:
		var w := 260.0; var r := Rect2(size.x/2 - w/2, 12, w, 18)
		draw_rect(r, Color(0, 0, 0, .75)); draw_rect(Rect2(r.position, Vector2(w * maxf(0, t.hp/t.maxhp), r.size.y)), Color("#8a1418"))
		if not Art.draw(self, "hud_target", r.grow_individual(14, 8, 14, 8)): draw_rect(r, Color("#6a5434"), false, 1.0)
		var nm: String = t.name
		if t.rank == 2 and not t.mods.is_empty(): nm += "  ·  " + ", ".join(t.mods)
		_str(r.get_center() + Vector2(0, 5), nm, 12, Color("#cfa765") if t.rank >= 2 else Color("#e8dcc0"))

func _draw_minimap(l: Dictionary) -> void:
	var A: Dictionary = G.area; var mp: Dictionary = A.map
	var r: Rect2 = l.mini
	if big_map: r = Rect2(size.x*.15, size.y*.08, size.x*.7, size.y*.78)
	var fr := AS.ui("minimap.png")
	if big_map: draw_rect(r, Color(.024, .016, .008, .88)); draw_rect(r, Color("#6a5434"), false, 2.0)
	elif not Art.draw(self, "hud_minimap", r.grow(4)): draw_texture_rect(fr, r.grow(4), false)
	var inner := r.grow(-6)
	var IW := 32.0; var IH := 16.0
	var k: float; var ox: float; var oy: float
	var whole: bool = big_map and not mp.has("zone")
	if big_map and mp.has("zone"):
		k = 1.0 / IW
		ox = inner.get_center().x - (G.pl.x - G.pl.y)*IW*k
		oy = inner.get_center().y - (G.pl.x + G.pl.y)*IH*k
	elif whole:
		k = minf(inner.size.x / ((mp.W + mp.H)*IW), inner.size.y / ((mp.W + mp.H)*IH)) * .98
		ox = inner.position.x + mp.H*IW*k + (inner.size.x - (mp.W + mp.H)*IW*k)/2
		oy = inner.position.y + (inner.size.y - (mp.W + mp.H)*IH*k)/2
	else:
		k = 2.1 / IW
		ox = inner.get_center().x - (G.pl.x - G.pl.y)*IW*k
		oy = inner.get_center().y - (G.pl.x + G.pl.y)*IH*k
	var P2 := func(x: float, y: float) -> Vector2: return Vector2(ox + (x - y)*IW*k, oy + (x + y)*IH*k)
	var lim := 100000 if whole else (110 if big_map else 34)
	var px := int(G.pl.x); var py := int(G.pl.y)
	var W: int = mp.W; var t: PackedByteArray = mp.t; var ex: PackedByteArray = A.exp
	var dw := IW*k; var dh := IH*k
	var fl_pts := PackedVector2Array(); var ed_pts := PackedVector2Array()
	for y in range(maxi(0, py - lim), mini(mp.H, py + lim)):
		for x in range(maxi(0, px - lim), mini(W, px + lim)):
			var i := y*W + x
			if ex[i] == 0: continue
			var c: Vector2 = P2.call(x + .5, y + .5)
			if not inner.has_point(c): continue
			if t[i] != 0: fl_pts.append(c)
			else:
				var e := false
				for o in [Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1)]:
					var xx: int = x + o.x; var yy: int = y + o.y
					if xx >= 0 and yy >= 0 and xx < W and yy < mp.H and t[yy*W + xx] != 0: e = true; break
				if e: ed_pts.append(c)
	for c in fl_pts: draw_rect(Rect2(c.x - dw/2, c.y - dh/2, dw, dh), Color(.59, .51, .39, .22))
	for c in ed_pts: draw_rect(Rect2(c.x - dw/2, c.y - dh/2, dw, dh), Color(.84, .75, .55, .8))
	var dot := func(x: float, y: float, col: Color, rr: float) -> void:
		var c: Vector2 = P2.call(x, y)
		if inner.has_point(c): draw_circle(c, rr, col)
	var seen := func(x: float, y: float) -> bool: return ex[int(y)*W + int(x)] != 0
	for n in A.npcs:
		if n.k == "wp" and seen.call(n.x, n.y): dot.call(n.x, n.y, Color("#9ab0ff"), 3)
	for lk in mp.get("links", []):
		if seen.call(lk.x, lk.y): dot.call(lk.x, lk.y, Color("#ff5a4a") if lk.get("portal", false) else Color("#ffb867"), 3.2)
	for o in A.objs:
		if o.used or not seen.call(o.x, o.y): continue
		if o.k == "shrine": dot.call(o.x, o.y, Color("#c8a0ff"), 3)
		elif o.k == "well": dot.call(o.x, o.y, Color("#6ad0ff"), 3)
	for m in A.mons:
		if not m.dead and Vector2(m.x - G.pl.x, m.y - G.pl.y).length() < 8: dot.call(m.x, m.y, Color("#ff4040"), 1.8)
	var pc: Vector2 = P2.call(G.pl.x, G.pl.y)
	draw_line(pc - Vector2(4, 0), pc + Vector2(4, 0), Color.WHITE, 1.5); draw_line(pc - Vector2(0, 4), pc + Vector2(0, 4), Color.WHITE, 1.5)
	if not big_map:
		var z := G.zone_now()
		var u := size.y / 100.0
		_str(Vector2(r.end.x, r.end.y + 4.6*u), DB.area_name(z) if z > 0 else A.name, int(3.6*u), Color("#e8dcc0"), HORIZONTAL_ALIGNMENT_RIGHT)
		var sub: String = "안전 지대" if z in G.TOWN_Z else "%s · 몬스터 레벨 %d" % [DB.DIFF_NAME[clampi(int(G.P.get("diff", 0)), 0, 2)], G.zone_mlvl(z)]
		_str(Vector2(r.end.x, r.end.y + 8.2*u), sub, int(2.6*u), Color("#a89878"), HORIZONTAL_ALIGNMENT_RIGHT)

func _wp_list() -> Array:
	var lst := [1]
	for f in G.P.wps:
		if int(f) != 1 and G.WPS.has(int(f)): lst.append(int(f))
	lst.sort()
	return lst

func _draw_wp() -> void:
	var lst := _wp_list()
	var h := 40.0 + lst.size() * 40
	var r := Rect2(size.x/2 - 160, size.y/2 - h/2, 320, h)
	draw_rect(r, Color(.05, .035, .025, .96)); draw_rect(r, Color("#6a5434"), false, 2.0)
	_str(Vector2(r.get_center().x, r.position.y + 26), "길목석", 18, Color("#cfa765"))
	buttons.clear()
	for i in lst.size():
		_btn(Rect2(r.position.x + 20, r.position.y + 40 + i*40, 280, 34), DB.area_name(lst[i]), "wp:" + str(lst[i]))

func _draw_death() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(.15, 0, 0, .55))
	_str(size/2 + Vector2(0, -20), "당신은 쓰러졌습니다", 34, Color("#d8b090"), HORIZONTAL_ALIGNMENT_CENTER, font_b, 8)
	_str(size/2 + Vector2(0, 16), (("금화 " + str(dead_lost) + "개를 잃었습니다. ") if dead_lost > 0 else "") + ("장비는 쓰러진 자리의 시체에 남았습니다." if not G.P.get("corpses", []).is_empty() else "야영지로 돌아갑니다."), 15, Color("#c8b8a0"))
	buttons.clear()
	_btn(Rect2(size.x/2 - 100, size.y/2 + 40, 200, 40), "야영지에서 부활", "respawn")

# ===================== input =====================
func _hit_button(p: Vector2) -> String:
	for b in buttons:
		if b.rect.has_point(p): return b.id
	return ""

func _press_ui(id: String) -> void:
	match id:
		"new": mode = "play"; G.start(false); G.auto_skills()
		"cont": mode = "play"; G.start(true); G.auto_skills()
		"respawn": dead_lost = -1; G.respawn()
		"ctx": G.interact()
	if id.begins_with("wp:"):
		wp_open = false
		G.wp_go(int(id.substr(3)))

func _input(ev: InputEvent) -> void:
	if mode == "menu": return
	if panel and panel.visible: return
	if (ev is InputEventMouseButton or ev is InputEventMouseMotion) and ev.device == InputEvent.DEVICE_ID_EMULATION: return
	var to_c := func(p: Vector2) -> Vector2: return get_global_transform_with_canvas().affine_inverse() * p
	if ev is InputEventScreenTouch:
		var p: Vector2 = to_c.call(ev.position)
		if ev.pressed: _touch_down(ev.index, p)
		else: _touch_up(ev.index)
	elif ev is InputEventScreenDrag:
		if ev.index == joy_id: joy_p = to_c.call(ev.position)
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = to_c.call(ev.position)
		if ev.pressed: _touch_down(99, p)
		else: _touch_up(99)
	elif ev is InputEventMouseMotion and joy_id == 99:
		joy_p = to_c.call(ev.position)
	elif ev is InputEventKey and ev.pressed and not ev.echo and mode == "play":
		match ev.keycode:
			KEY_1: G.act(0)
			KEY_2: G.act(1)
			KEY_3: G.act(2)
			KEY_4: G.act(3)
			KEY_Q: G.drink("h")
			KEY_E: G.drink("m")
			KEY_F: G.interact()
			KEY_T: G.town_portal()
			KEY_X: G.swap_weapons()
			KEY_M, KEY_TAB: big_map = not big_map
			KEY_I, KEY_B: panel.open("inv")
			KEY_C: panel.open("char")
			KEY_K: panel.open("skills")
			KEY_L: panel.open("quest")

func _touch_down(id: int, p: Vector2) -> void:
	G.remove_meta("pad") if G.has_meta("pad") else null
	if mode == "title" or dead_lost >= 0 or wp_open:
		var b := _hit_button(p)
		if b != "": _press_ui(b)
		elif wp_open: wp_open = false
		return
	var l := L()
	if menu_open:
		menu_open = false
		for i in MENU_ITEMS.size():
			if p.distance_to(l.menu_items[i]) < l.menu_r + 8:
				var k: String = MENU_ITEMS[i][0]
				if k == "map": big_map = true
				else: panel.open(k)
				return
		if p.distance_to(l.mm) < l.smr + 8: return
	if p.distance_to(l.mm) < l.smr + 8: menu_open = true; menu_since = 0.0; return
	if big_map: big_map = false; return
	if l.mini.grow(6).has_point(p): big_map = true; return
	if p.distance_to(l.atk) < l.atkr + 8: atk_id = id; return
	for i in 4:
		if p.distance_to(l.sk[i]) < l.skr + 6: G.act(i); return
	for i in 4:
		if l.belt[i].grow(3).has_point(p): G.use_belt(i); return
	if p.distance_to(l.tp) < l.smr + 6: G.town_portal(); return
	if p.distance_to(l.run) < l.smr + 6: G.P.walkmode = not G.P.get("walkmode", false); return
	if p.distance_to(l.swap) < l.smr + 6: G.swap_weapons(); return
	if p.distance_to(l.page) < l.smr + 6: G.swap_skill_page(); return
	if G.ctx_act != null:
		var b := _hit_button(p)
		if b == "ctx": G.interact(); return
	for lr in label_rects:
		if lr.r.has_point(p): G.pl.goto = {"x":lr.l.x, "y":lr.l.y, "l":lr.l}; G.pl.chase = null; return
	if p.x < size.x * .55 and p.y < l.panel.position.y and p.distance_to(l.lorb) > l.orbr * 1.4 and joy_id < 0:
		joy_id = id; joy_o = p; joy_p = p

func _touch_up(id: int) -> void:
	if id == joy_id: joy_id = -1
	if id == atk_id: atk_id = -1

func poll_input() -> void:
	var jx := 0.0; var jy := 0.0
	if joy_id >= 0:
		var v := (joy_p - joy_o) / 56.0
		if v.length() > 1: v = v.normalized()
		jx = v.x; jy = v.y
	# keyboard
	if mode == "play":
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): jx -= 1
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): jx += 1
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): jy -= 1
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): jy += 1
	var atk := atk_id >= 0 or Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_J)
	# gamepad (wired / bluetooth — Godot reads Android gamepads natively)
	var pads := Input.get_connected_joypads()
	if not pads.is_empty():
		var d: int = pads[0]
		var ax := Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), Input.get_joy_axis(d, JOY_AXIS_LEFT_Y))
		if ax.length() > .2: jx = ax.x; jy = ax.y; G.set_meta("pad", true)
		var cur := {}
		for b in [JOY_BUTTON_RIGHT_STICK, JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_START, JOY_BUTTON_BACK]:
			cur[b] = Input.is_joy_button_pressed(d, b)
		cur["l2"] = Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT) > .5
		cur["r2"] = Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT) > .5
		var pr := func(k) -> bool: return cur[k] and not pad_prev.get(k, false)
		for k in cur:
			if cur[k]: G.set_meta("pad", true)
		if panel and panel.visible:
			if pr.call(JOY_BUTTON_START) or pr.call(JOY_BUTTON_BACK): panel.close()
		elif mode == "title":
			if pr.call(JOY_BUTTON_A): _press_ui("cont" if G.has_save() else "new")
		elif dead_lost >= 0:
			if pr.call(JOY_BUTTON_A): _press_ui("respawn")
		elif wp_open:
			if pr.call(JOY_BUTTON_B): wp_open = false
			if pr.call(JOY_BUTTON_A):
				var lst := _wp_list(); wp_open = false
				if lst.size() > 1: G.wp_go(lst[-1] if G.zone_now() != lst[-1] else 1)
		else:
			if cur[JOY_BUTTON_A]: atk = true
			if pr.call(JOY_BUTTON_X): G.act(0)
			if pr.call(JOY_BUTTON_Y): G.act(1)
			if pr.call(JOY_BUTTON_B): G.act(2)
			if pr.call(JOY_BUTTON_RIGHT_SHOULDER): G.act(3)
			if pr.call(JOY_BUTTON_LEFT_SHOULDER): G.town_portal()
			if pr.call("l2"): big_map = not big_map
			if pr.call("r2"): G.interact()
			# 디아2R 컨트롤러: 십자키 = 벨트 (위 1 · 오른쪽 2 · 아래 3 · 왼쪽 4)
			if pr.call(JOY_BUTTON_DPAD_UP): G.use_belt(0)
			if pr.call(JOY_BUTTON_DPAD_RIGHT): G.use_belt(1)
			if pr.call(JOY_BUTTON_DPAD_DOWN): G.use_belt(2)
			if pr.call(JOY_BUTTON_DPAD_LEFT): G.use_belt(3)
			if pr.call(JOY_BUTTON_START): panel.open("inv")
			if pr.call(JOY_BUTTON_BACK): panel.open("char")
			if pr.call(JOY_BUTTON_RIGHT_STICK): G.swap_weapons()
		pad_prev = cur
	if panel and panel.visible: jx = 0; jy = 0; atk = false; joy_id = -1; atk_id = -1
	G.inp.jx = jx; G.inp.jy = jy; G.inp.atk = atk and mode == "play" and dead_lost < 0
