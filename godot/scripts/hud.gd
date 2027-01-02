extends Control
## D2-style HUD drawn at native resolution: orbs, statues, stone bar, skill wheel, joystick,
## context button, minimap/automap, floating text, toasts, title & death screens, waypoint list.
## Also owns touch / keyboard / gamepad input.

var main
var panel
var talk
func _modal() -> bool: return (panel and panel.visible) or (talk and talk.visible)
var font: Font
var font_b: Font
var font_num: Font
var toasts: Array = []
var mode := "menu"             # menu | play
var dead_lost := -1
var dead_ms := 0          # 쓰러진 실제 시각 (게임 시계는 죽으면 멈춤)
var wp_open := false
var big_map := false
var label_rects: Array = []

# touch state
var joy_id := -1
var joy_o := Vector2.ZERO
var joy_p := Vector2.ZERO
var atk_id := -1
var pad_prev := {}
var atk_pick := false
func _atk_opts() -> Array:
	var o := [-1]
	if str(G.P.st.get("rng", "")) == "throw": o.append(-2)       # 던지기
	for i in D.SK.size():
		if G.sk_lv(i) > 0 and not D.SK[i].passive: o.append(i)
	return o.slice(0, 11)
func _atk_opt_pos(l: Dictionary, k: int, n: int) -> Vector2:
	var a := deg_to_rad(lerpf(170.0, 285.0, float(k) / maxf(1, n - 1)))
	return l.atk + Vector2(cos(a), sin(a)) * l.atkr * 2.6
var buttons: Array = []         # [{id, c:Vector2, r:float, kind}]

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	font = load("res://fonts/Hahmlet-SemiBold.ttf")
	font_b = load("res://fonts/Hahmlet-ExtraBold.ttf")
	font_num = load("res://fonts/Hahmlet-ExtraBold.ttf")
	G.toast_msg.connect(func(t): toasts.append({"t":t,"time":0.0}); if toasts.size() > 4: toasts.pop_front())
	G.died.connect(func(lost): dead_lost = lost; dead_ms = Time.get_ticks_msec(); G.pl.deadMs = dead_ms)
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
	var d := {
		"orb": Vector2(12*u, 12*u), "orbr": 8.2*u,
		"atk": Vector2(W - 21*u, H - 21*u), "atkr": 11.5*u, "skr": 7.2*u,
		"mini": Rect2(W - 36*u, 2.5*u, 33*u, 22*u),
		"menu_btn": Vector2(W - 43*u, 8.5*u), "menu_r": 5.6*u,
	}
	var a: Vector2 = d.atk
	d.sk = [a + Vector2(-20.5*u, 9*u), a + Vector2(-20*u, -7*u), a + Vector2(-9*u, -19.5*u), a + Vector2(7*u, -22*u)]
	# 물약 벨트: 왼쪽 가운데 십자 (위·오른쪽·아래·왼쪽 = 벨트 1~4줄 = 패드 십자키)
	var bc := Vector2(17*u, 50*u); var bo := 10.6*u
	d.pots = [bc + Vector2(0, -bo), bc + Vector2(bo, 0), bc + Vector2(0, bo), bc + Vector2(-bo, 0)]
	d.potr = 5.4*u
	d.tp = Vector2(d.orb.x + d.orbr + 45*u, 9.5*u)     # 귀환: 이름·막대 옆
	d.swap = a + Vector2(15.5*u, 15.5*u)          # 무기 바꾸기
	d.page = a + Vector2(16.5*u, -10*u)           # 기술 묶음 1·2 바꾸기
	d.atksel = a + Vector2(-d.atkr * .8, -d.atkr * .8)   # 공격 버튼 기술 고르기
	d.ctx = a + Vector2(-44*u, 6*u)      # 말 걸기·줍기: 기술 버튼 왼쪽, 엄지로 누르기 좋은 크기
	var mb: Vector2 = d.menu_btn
	d.menu_items = []
	for i in MENU_ITEMS.size(): d.menu_items.append(mb + Vector2(-(i + 1) * 13.5*u, 0))
	return d

const MENU_ITEMS := [["char", "능력치", "ico_char"], ["inv", "가방", "ico_inv"], ["skills", "기술", "ico_skill"], ["quest", "임무", "ico_quest"], ["map", "지도", "item_quest_scroll"], ["cfg", "설정", "ico_opt"]]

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
	buttons.clear()                          # 이번 화면의 버튼만 (예전엔 계속 쌓였음)
	_draw_world_text()
	var l := L()
	_draw_status(l)
	_draw_actions(l)
	if not atk_pick: _draw_ctx(l)
	_draw_minimap(l)
	if not big_map: _draw_menu(l)
	# 경험치: 화면 맨 아래 얇은 줄
	var P0: Dictionary = G.P
	var e0: int = DB.exp_for(P0.lvl, P0.get("cls", "bar")); var e1: int = DB.exp_for(mini(99, P0.lvl+1), P0.get("cls", "bar"))
	var xk := clampf(float(P0.exp - e0) / maxf(1, e1 - e0), 0, 1)
	draw_rect(Rect2(0, size.y - 3, size.x, 3), Color(0, 0, 0, .55)); draw_rect(Rect2(0, size.y - 3, size.x * xk, 3), Color("#cfa765"))
	_draw_toasts()
	if G.cast_prog >= 0:
		var r := Rect2(size.x/2 - 90, size.y*.62, 180, 10)
		draw_rect(r, Color(0,0,0,.7)); draw_rect(Rect2(r.position, Vector2(r.size.x * G.cast_prog, r.size.y)), Color(.45, .55, 1))
		_str(r.position + Vector2(90, -6), "귀환 주문서", 13, Color("#c8d4ff"))
	if wp_open: _draw_wp()
	if dead_lost >= 0 and Time.get_ticks_msec() - dead_ms > 1000: _draw_death()     # 쓰러지는 모습을 먼저 보여주고 1초 뒤 안내
	elif dead_lost >= 0: buttons.clear()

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

func _btn(r: Rect2, label: String, id: String) -> void:
	Art.draw(self, "btn_menu", r, Color(1.5, 1.25, 1.05))
	_str(r.get_center() + Vector2(0, r.size.y * .14), label, int(r.size.y * .4), Color("#ffe6b4"), HORIZONTAL_ALIGNMENT_CENTER, font_b)
	buttons.append({"id":id, "rect":r})

## 좌상단: 생명력(왼쪽 반)·마나(오른쪽 반)를 한 구슬에, 옆에 레벨·수치·지구력, 아래 버프·용병
func _draw_status(l: Dictionary) -> void:
	var P: Dictionary = G.P
	var c: Vector2 = l.orb; var r: float = l.orbr
	var lf := clampf(P.life / maxf(1, P.st.maxLife), 0, 1); var mf := clampf(P.mana / maxf(1, P.st.maxMana), 0, 1)
	draw_circle(c, r * 1.05, Color(.03, .02, .02))
	var step := Art.ps(3)
	for side in 2:
		var frac := lf if side == 0 else mf
		var yy := c.y + r; var top := c.y + r - 2 * r * frac
		var col := Color(.74, .08, .07) if side == 0 else Color(.15, .27, .84)
		if side == 0 and lf < .3: col = col.lerp(Color(1, .35, .2), .5 + .5 * sin(G.time * 9))      # 위험하면 깜빡임
		while yy > top:
			var y0 := maxf(top, yy - step); var ym := (y0 + yy) / 2.0
			var hw := floorf(sqrt(maxf(0, r*r - (ym - c.y)*(ym - c.y))) / step) * step
			var sh := lerpf(.5, 1.05, clampf((c.y + r - ym) / (2*r), 0, 1))
			if yy - step <= top: sh *= 1.45
			draw_rect(Rect2(c.x - hw if side == 0 else c.x, y0, hw, yy - y0 + .5), Color(col.r * sh, col.g * sh, col.b * sh))
			yy = y0
	draw_rect(Rect2(c.x - step / 2, c.y - r, step, r * 2), Color(0, 0, 0, .75))
	Art.icon(self, "ring_orb", c, r * 3.36)
	var u := size.y / 100.0
	var lb := c + Vector2(0, r * 1.12)
	Art.draw(self, "win_tab", Rect2(lb - Vector2(5.2*u, 2.6*u), Vector2(10.4*u, 5.2*u)), Color(1.2, 1, .85)); _str(lb + Vector2(0, 1.2*u), str(P.lvl), int(3.5*u), Color("#ffe0a0"), HORIZONTAL_ALIGNMENT_CENTER, font_num, 3)
	# 이름과 막대
	var tx := c.x + r + 6.5*u; var bw := 31*u
	_str(Vector2(tx, 6*u), P.get("name", ""), int(4*u), Color("#f4ead2"), HORIZONTAL_ALIGNMENT_LEFT, font_b)
	_bar(Rect2(tx, 7.8*u, bw, 4*u), lf, Color("#b01e18"), "%d / %d" % [ceili(maxf(0, P.life)), P.st.maxLife], int(3.1*u))
	_bar(Rect2(tx, 13*u, bw, 3.4*u), mf, Color("#2a49c8"), "%d / %d" % [floori(P.mana), P.st.maxMana], int(2.9*u))
	var sfr: float = clampf(P.get("sta", 0.0) / maxf(1.0, P.st.get("maxSta", 1)), 0, 1)
	var trd: bool = G.pl.get("tired", false)
	_bar(Rect2(tx, 17.4*u, bw, 1.8*u), sfr, Color("#d8501c").lightened(.25 + .25 * sin(G.time * 8)) if trd else (Color("#c9a02a") if sfr > .3 else Color("#d8801c")))
	# 버프·성소
	var by := 24.6*u; var bx := tx
	var chips := []
	for k in G.pl.get("buffs", {}):
		chips.append([{"shout": "고함", "bo": "전투 명령", "bc": "전투 지휘", "frenzy": "광란", "berserk": "폭주", "conc": "집중", "stapot": "지구력 물약", "amp": "저주", "chill": "느려짐", "antidote": "해독", "thaw": "해동"}.get(k, k), ceili(G.pl.buffs[k].t), Color("#ff9a80") if k in ["amp", "chill"] else Color("#ffd28a")])
	if P.has("shr") and P.shr != null and P.shr.t > 0: chips.append([P.shr.n, ceili(P.shr.t), Color("#d8b8ff")])
	if trd: chips.push_front(["지침 · 걷는 중", -1, Color("#ffb060")])
	for ch in chips:
		var t: String = "%s %d" % [ch[0], ch[1]] if ch[1] >= 0 else str(ch[0])
		var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(3*u)).x + 3*u
		draw_rect(Rect2(bx, by - 3.3*u, w, 4.8*u), Color(0, 0, 0, .7)); draw_rect(Rect2(bx, by - 3.3*u, w, 4.8*u), Color(ch[2], .6), false, 1.0)
		_str(Vector2(bx + 1.5*u, by + .2*u), t, int(3*u), ch[2], HORIZONTAL_ALIGNMENT_LEFT); bx += w + u
	# 용병
	if not G.merc.is_empty():
		var M: Dictionary = G.merc
		_bar(Rect2(4*u, 27.6*u, 21*u, 3.4*u), M.hp / M.maxhp if not M.dead else 0.0, Color("#3c8038"), M.name + (" 쓰러짐" if M.dead else ""), int(2.9*u))

## 동그란 버튼 바탕 + 테두리

## 우상단 메뉴 버튼 → 펼치면 능력치·가방·스킬·임무·지도·설정
func _draw_menu(l: Dictionary) -> void:
	var P: Dictionary = G.P
	var c: Vector2 = l.menu_btn; var r: float = l.menu_r; var u := size.y / 100.0
	_ring("ring_skill", c, r); _round_icon("ico_inv", c, r)
	if (P.sp > 0 or P.kp > 0) and not menu_open: _dot(c + Vector2(r*.75, -r*.75), r*.3)
	if menu_k <= 0.0: return
	var ease := 1.0 - pow(1.0 - menu_k, 3)
	var x0: float = l.menu_items[-1].x - 8*u + (1.0 - ease) * 60*u
	draw_rect(Rect2(x0, 0, c.x - r - 2*u - x0, 21*u), Color(.02, .015, .012, .82 * ease)); draw_rect(Rect2(x0, 21*u, c.x - r - 2*u - x0, 1.5), Color("#6e5642", ease))
	for i in MENU_ITEMS.size():
		var it: Array = MENU_ITEMS[i]; var p: Vector2 = l.menu_items[i]
		p.x += (1.0 - ease) * (size.x - p.x + r * 2)        # 오른쪽 화면 밖에서 스르륵
		_ring("ring_skill", p, r); _round_icon(it[2], p, r)
		_str(p + Vector2(0, r + 4.6*u), it[1], int(3.6*u), Color("#f4ead2"))
		if (it[0] == "char" and P.sp > 0) or (it[0] == "skills" and P.kp > 0): _dot(p + Vector2(r*.75, -r*.75), r*.3)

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

func _draw_actions(l: Dictionary) -> void:
	var a: Vector2 = l.atk; var ar: float = l.atkr; var sr: float = l.skr; var u := size.y / 100.0; var P: Dictionary = G.P
	# 공격: 지금 든 무기 그림
	var down := atk_id >= 0
	_ring("ring_attack", a, ar, Color(1.35, 1.1, .8) if down else Color.WHITE)
	var wp = P.eq.get("weapon"); var ik := ar * (1.18 if down else 1.3)
	var cx = G.atk_ctx()
	if cx != null:                                                  # 적이 없고 앞에 할 일이 있으면 버튼이 그 일로 바뀜
		var gl := .5 + .5 * sin(G.time * 5.0); draw_arc(a, ar * .98, 0, TAU, 48, Color(1, .82, .4, .35 + .4 * gl), 3.0)
		_act_icon(cx, a, ar)
	elif wp != null: ItemCell.draw_icon(self, wp, Rect2(a - Vector2(ik, ik) / 2, Vector2(ik, ik)))
	else: Art.icon(self, "item_gauntlets", a, ik)
	for k in 4:
		var c: Vector2 = l.sk[k]; var i: int = P.slots[k] if P.has("slots") and k < P.slots.size() else -1
		draw_circle(c, sr, Color(0, 0, 0, .85))
		if i >= 0 and i < D.SK.size():
			var lv := G.sk_lv(i); var no: bool = lv > 0 and P.mana < G.sks.mana(i, lv); var q := sr * .74
			Art.skill(self, i, Rect2(c - Vector2(q, q), Vector2(q, q) * 2), Color(.42, .42, .42) if lv <= 0 else (Color(.38, .45, .95) if no else Color.WHITE))
			Art.icon(self, "ring_skill", c, sr * 2.3)
		else: _ring("ring_skill", c, sr, Color(.6, .56, .52)); Art.icon(self, "ico_plus", c, sr * .8, Color(.5, .46, .4))
	if joy_id < 0 and mode == "play" and not big_map:
		var jc := Vector2(20*u, size.y - 20*u)
		draw_arc(jc, 12*u, 0, TAU, 40, Color(1, .9, .75, .16), 2.0); draw_circle(jc, 5*u, Color(1, .9, .75, .08))
	if joy_id >= 0:
		draw_arc(joy_o, 56, 0, TAU, 40, Color(1, .9, .75, .3), 2.5); draw_circle(joy_o + (joy_p - joy_o).limit_length(56), 22, Color(1, .9, .75, .22))
	var pr: float = l.potr
	# 무기 두 벌 바꾸기 · 기술 묶음 바꾸기
	for e in [[l.swap, str(int(P.get("wset", 0)) + 1), "무기"], [l.page, str(int(P.get("skpage", 0)) + 1), "기술"]]:
		_ring("ring_skill", e[0], pr * .9)
		_str(e[0] + Vector2(0, pr * .12), e[1], int(4*u), Color("#ffe0a0"), HORIZONTAL_ALIGNMENT_CENTER, font_num, 3); _str(e[0] + Vector2(0, pr * .62), e[2], int(2.4*u), Color("#d8c8a8"), HORIZONTAL_ALIGNMENT_CENTER, font, 3)
	# 공격 버튼에 넣을 기술 고르기
	var as_: Vector2 = l.atksel; var ai: int = G.atk_skill()
	_ring("ring_skill", as_, pr * .8)
	if ai >= 0: Art.skill(self, ai, Rect2(as_ - Vector2(pr, pr) * .52, Vector2(pr, pr) * 1.04))
	elif G.atk_throw(): ItemCell.draw_icon(self, wp, Rect2(as_ - Vector2(pr, pr) * .5, Vector2(pr, pr)))
	else: Art.icon(self, "ico_axe", as_, pr * .95)
	if atk_pick:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, .6)); _str(Vector2(size.x / 2, 34*u), "공격 버튼에 넣을 기술을 고르세요", int(4.4*u), Color("#ffe0a0"), HORIZONTAL_ALIGNMENT_CENTER, font_b)
		var op := _atk_opts()
		for k in op.size():
			var q := _atk_opt_pos(l, k, op.size()); var i: int = op[k]
			_ring("ring_skill", q, pr * 1.1, Color(1.6, 1.3, .8) if i == ai and (i != -1 or not G.atk_throw()) or (i == -2 and G.atk_throw()) else Color.WHITE)
			if i >= 0: Art.skill(self, i, Rect2(q - Vector2(pr, pr) * .74, Vector2(pr, pr) * 1.48))
			else: Art.icon(self, "ico_axe", q, pr * 1.3) if i == -1 else ItemCell.draw_icon(self, P.eq.weapon, Rect2(q - Vector2(pr, pr) * .7, Vector2(pr, pr) * 1.4))
			if i < 0: _str(q + Vector2(0, pr * 1.75), "기본" if i == -1 else "던지기", int(3.2*u), Color("#ffe0a0"), HORIZONTAL_ALIGNMENT_CENTER, font_b)
	# 물약 · 귀환
	for j in 5:
		var c: Vector2 = l.pots[j] if j < 4 else l.tp; var n := 0
		var col: Array = P.belt[j] if j < 4 else []
		_ring("ring_skill", c, pr, Color(.62, .58, .54) if j < 4 and col.is_empty() else Color.WHITE)
		if j == 4: n = int(P.scr.get("tsc", 0)); Art.icon(self, "ico_portal", c, pr * 1.25, Color.WHITE if n > 0 else Color(.4, .38, .36))
		elif col.is_empty():
			if G.has_meta("pad"): _str(c + Vector2(0, pr*.3), ["↑", "→", "↓", "←"][j], int(pr*.8), Color("#6a5a48"), HORIZONTAL_ALIGNMENT_CENTER, font, 2)
			continue
		else:
			n = col.size(); var id: String = "item_" + str(Art.ITEM_FAM.get(col[0], "pot_hp_s"))
			Art.icon(self, id, c, pr * 1.25)
		_str(c + Vector2(pr * .95, pr * .92), str(n), int(3.6*u), Color("#fff0d0") if n > 0 else Color("#ff6a58"), HORIZONTAL_ALIGNMENT_RIGHT, font_num, 5)

## 공격 버튼 안의 그림과 글: 말 걸기 · 열기 · 줍기 · 들어가기
func _act_icon(c: Dictionary, a: Vector2, r: float) -> void:
	var t := "말 걸기"; var u := size.y / 100.0
	match c.type:
		"npc":
			if c.n.k == "wp": t = "화로"; Art.icon(self, "ico_portal", a - Vector2(0, r * .16), r * .95)
			else:
				if c.n.k == "pig": t = "쓰다듬기"
				var b := a - Vector2(0, r * .2); var w := r * .5                 # 말풍선
				draw_rect(Rect2(b - Vector2(w + 2, r * .34 + 2), Vector2(w * 2 + 4, r * .62 + 4)), Color("#1a100c")); draw_rect(Rect2(b - Vector2(w, r * .34), Vector2(w * 2, r * .62)), Color("#f0e2c0"))
				draw_colored_polygon(PackedVector2Array([b + Vector2(-w * .5, r * .27), b + Vector2(-w * .05, r * .27), b + Vector2(-w * .55, r * .52)]), Color("#f0e2c0"))
				for k in 3: draw_rect(Rect2(b + Vector2((k - 1) * r * .27 - r * .06, -r * .08), Vector2(r * .12, r * .12)), Color("#5a3a24"))
		"loot":
			t = "줍기"
			if c.l.kind == "item": ItemCell.draw_icon(self, c.l.it, Rect2(a - Vector2(r * .5, r * .72), Vector2(r, r)))
			else: Art.icon(self, "item_" + str(Art.ITEM_FAM.get(c.l.code, "pot_hp_s")), a - Vector2(0, r * .18), r * .9)
		"link", "portal": t = "들어가기"; Art.icon(self, "ico_portal", a - Vector2(0, r * .16), r * .95)
		"obj":
			t = {"chest": "열기", "gchest": "열기", "lchest": "열기", "cage": "열기", "barrel": "부수기", "crate": "부수기", "rportal": "들어가기", "shrine": "기도", "well": "마시기", "bportal": "들어가기", "corpse": "되찾기"}.get(c.o.k, "살피기")
			if c.o.k in ["chest", "gchest", "lchest"]: texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; Art.icon(self, "obj_" + c.o.k, a - Vector2(0, r * .16), r * 1.05)
			else: Art.icon(self, "ico_portal" if c.o.k in ["bportal", "rportal"] else ("ico_quest" if c.o.k == "shrine" else "ico_inv"), a - Vector2(0, r * .16), r * .95)
	_str(a + Vector2(0, r * .66), t, int(4.0*u), Color("#ffe6b4"), HORIZONTAL_ALIGNMENT_CENTER, font_b, 5)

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
	var u := size.y / 100.0; var fs := int(4*u)
	var lines := [txt]; var cut := txt.find(" · ")
	if cut > 0: lines = [txt.substr(0, cut), txt.substr(cut + 3)]
	elif font_b.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > 30*u:
		var mid := txt.length() / 2; var sp := txt.rfind(" ", mid)
		if sp < 0: sp = txt.find(" ", mid)
		if sp > 0: lines = [txt.substr(0, sp), txt.substr(sp + 1)]
	var tw := 0.0
	for ln in lines: tw = maxf(tw, font_b.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var w := clampf(tw + 8*u, 22*u, 44*u); var h := (14*u if lines.size() > 1 else 11*u)
	var r := Rect2(l.ctx.x + 13*u - w, l.ctx.y - h/2, w, h)            # 오른쪽 끝을 맞추고 글 길이만큼 왼쪽으로 늘어남
	buttons.append({"id": "ctx", "rect": r}); Art.draw(self, "btn_menu", r, Color(1.55, 1.3, 1.1))
	var col := G.loot_col(c.l) if c.type == "loot" else Color("#ffe6b4")
	for i in lines.size():
		var fs2 := fs if lines.size() == 1 or i == 1 else int(3.2*u)
		while fs2 > 9 and font_b.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs2).x > w - 5*u: fs2 -= 1
		_str(r.get_center() + Vector2(0, fs2*.36 + (i - (lines.size() - 1) / 2.0) * 5.2*u), lines[i], fs2, col if i == lines.size() - 1 else Color("#d8c8a8"), HORIZONTAL_ALIGNMENT_CENTER, font_b)
	if G.has_meta("pad"): _str(Vector2(r.end.x + 8, r.get_center().y + 6), "R2", 13, Color("#9ab0ff"), HORIZONTAL_ALIGNMENT_LEFT, font_num)

## 알림 한 줄이 오른쪽 지역 이름까지 닿으면 " · " 나 낱말 사이에서 두 줄로 나눔
func _toast_lines(t: String, fs: int) -> Array:
	var wd := func(q): return font_b.get_string_size(q, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if wd.call(t) <= size.x * .5: return [t]
	var best := -1; var bd := 1e9
	for sep in [" · ", " "]:
		var k := t.find(sep)
		while k >= 0:
			var m: float = maxf(wd.call(t.left(k)), wd.call(t.substr(k + sep.length())))
			if m < bd and (sep == " · " or best < 0 or m < size.x * .5 and bd > size.x * .56): bd = m; best = k
			k = t.find(sep, k + 1)
		if best >= 0 and bd <= size.x * .56: break
	if best < 0: return [t]
	return [t.left(best), t.substr(best).trim_prefix(" · ").strip_edges()]
func _draw_toasts() -> void:
	var u := size.y / 100.0; var y := 22*u; var fs := int(4.2*u)
	for t in toasts:
		if not t.has("L"): t.L = _toast_lines(t.t, fs)
		var a := clampf(3.2 - t.time, 0, 1); var w := 0.0; var n: int = t.L.size(); var h := (7 + (n - 1) * 5.4) * u
		for q in t.L: w = maxf(w, font_b.get_string_size(q, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 12*u)
		draw_rect(Rect2(size.x/2 - w/2, y - 4.8*u, w, h), Color(0, 0, 0, .6 * a)); draw_rect(Rect2(size.x/2 - w/2, y - 4.8*u, w, 1), Color("#a07848", .8 * a)); draw_rect(Rect2(size.x/2 - w/2, y - 4.8*u + h, w, 1), Color("#a07848", .8 * a))
		for q in n: _str(Vector2(size.x/2, y + .3*u + q * 5.4*u), t.L[q], fs, Color(1, .9, .68, a), HORIZONTAL_ALIGNMENT_CENTER, font_b)
		y += h + u

func _draw_world_text() -> void:
	var A: Dictionary = G.area; var pl: Dictionary = G.pl
	label_rects.clear()
	var sc: float = main.zoom() * size.x / main.phys.x   # world px → hud units
	# loot labels (D2: items always named on the floor nearby)
	var ls := []; var plain := []
	var busy: bool = A.mons.any(func(m): return not m.dead and m.get("aggro", false) and absf(m.x - pl.x) < 7 and absf(m.y - pl.y) < 7)
	for l in A.loot:          # 흔한 물건 이름은 싸울 땐 숨기고, 평소에도 가까운 네 개만 (화면을 덮지 않게)
		if l.kind == "item" and G.D_plain(l): plain.append(l)
	plain.sort_custom(func(a, b): return Vector2(a.x - pl.x, a.y - pl.y).length() < Vector2(b.x - pl.x, b.y - pl.y).length())
	plain = [] if busy else plain.slice(0, 4)
	var pick = G.ctx_act.l if G.ctx_act != null and G.ctx_act.type == "loot" else null      # 줍기를 누르면 집을 바로 그 물건
	for l in A.loot:
		if not is_same(l, pick) and (l.kind != "item" or (G.D_plain(l) and not l in plain)): continue
		if Vector2(l.x - pl.x, l.y - pl.y).length() > 11: continue
		var p: Vector2 = main.to_screen(l.x, l.y)
		ls.append({"l":l, "p":p + Vector2(0, -18*sc/2.5), "t":G.loot_name(l)})
	ls.sort_custom(func(a, b): return a.p.y > b.p.y)
	var placed := []
	for o in ls:
		var w: float = font.get_string_size(o.t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 14
		var y: float = o.p.y
		for k in 12:
			var hit = null
			for r in placed:
				if absf(r.y - y) < 22 and absf(r.x - o.p.x) < (r.w + w)/2 + 2: hit = r; break
			if hit == null: break
			y = hit.y - 23
		placed.append({"x":o.p.x, "y":y, "w":w})
		var rr := Rect2(o.p.x - w/2, y - 11, w, 21)
		if is_same(o.l, pick):                       # 밝은 이름표 + 물건 둘레 고리
			var lc: Color = G.loot_col(o.l); var gp: Vector2 = main.to_screen(o.l.x, o.l.y); var pu := .5 + .5 * sin(G.time * 6.0)
			draw_set_transform(gp, 0, Vector2(1, .5)); draw_arc(Vector2.ZERO, (15.0 + 3.0 * pu) * sc, 0, TAU, 32, Color(lc, .9), 2.5); draw_set_transform(Vector2.ZERO)
			rr = rr.grow(3); draw_rect(rr, lc.darkened(.62)); draw_rect(rr, lc.lightened(.25), false, 2.0)
		else: draw_rect(rr, Color(0, 0, 0, .8)); draw_rect(rr, Color(G.loot_col(o.l), .45), false, 1.0)
		_str(Vector2(o.p.x, y + 5), o.t, 14, G.loot_col(o.l), HORIZONTAL_ALIGNMENT_CENTER, font, 0)
		label_rects.append({"r":rr.grow(4), "l":o.l})
	for n in A.npcs:
		if n.n == "" or (n.k == "pig" and Vector2(n.x - pl.x, n.y - pl.y).length() > 3.0): continue      # 돼지 이름은 가까이서만
		var p: Vector2 = main.to_screen(n.x, n.y)
		_str(p + Vector2(0, -((74.0 if Art.has("npc_" + str(n.k)) else 40.0) if n.k != "pig" else [58.0, 76.0, 104.0][G.pig_stage()]) * sc), n.n, 15, Color("#f4e4c0"), HORIZONTAL_ALIGNMENT_CENTER, font_b)
		var qs := G.quest_sign(n) if G.in_town() else 0          # 새 의뢰 !, 끝낸 의뢰 보고 ?
		if qs > 0: _str(p + Vector2(0, -94.0 * sc - 8.0 + 3.0 * sin(G.time * 4.0)), "!" if qs == 1 else "?", 30, Color("#ffd34a") if qs == 1 else Color("#9af07a"), HORIZONTAL_ALIGNMENT_CENTER, font_b)
	_draw_mutter(A, pl, sc)
	for q in A.map.get("signs", []):              # 갈림목 팻말: 어디로 가는 길인지
		if Vector2(q[0] - pl.x, q[1] - pl.y).length() > 9: continue
		if q.size() < 5: q.append(_sign_to(A, q))
		if q[4] is int: q[4] = DB.area_name(q[4])
		if q[4] == "": continue
		var v := D.iso(q[2] - q[0], q[3] - q[1]).normalized(); var p: Vector2 = main.to_screen(q[0], q[1]) + Vector2(0, -46.0 * sc)
		var tx: String = q[4]; var tw := font_b.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		_str(p, tx, 15, Color("#e8d0a0"), HORIZONTAL_ALIGNMENT_CENTER, font_b); var c0 := p + Vector2((tw / 2 + 14) * (1.0 if v.x >= 0 else -1.0), -5)
		draw_colored_polygon(PackedVector2Array([c0 + v * 9, c0 - v * 5 + v.orthogonal() * 6, c0 - v * 5 - v.orthogonal() * 6]), Color("#ffcf5a"))
	for f in G.floats:
		var p: Vector2 = main.to_screen(f.x, f.y)
		var c: Color = f.col; c = c.lightened(.25); c.a = clampf(1.6 - f.t * 1.6, 0, 1)
		var sz := int((24 if f.big else 18) * (1 + (.12 - f.t)*4 if f.t < .12 else 1.0))
		_str(p + Vector2(0, -f.t*30 - 14), f.txt, sz, c, HORIZONTAL_ALIGNMENT_CENTER, font_num)
	for m in A.mons:
		if m.dead or not m.rank or Vector2(m.x - pl.x, m.y - pl.y).length() > 8: continue
		var p: Vector2 = main.to_screen(m.x, m.y)
		_str(p + Vector2(0, -(m.r*48 + 40)*sc/2.6), "투사" if m.rank == 1 else m.name, 11, Color("#8d96ff") if m.rank == 1 else Color("#cfa765"))
	# boss / target bar (top centre)
	var t = G.target
	if t != null and not t.dead:
		var w := 250.0; var r := Rect2(size.x/2 - w/2 + 20, 12, w, 20)
		var nm: String = t.name
		if t.rank == 2 and not t.mods.is_empty(): nm += "  ·  " + ", ".join(t.mods)
		_bar(r, maxf(0, t.hp/t.maxhp), Color("#8a1418"))
		_str(r.get_center() + Vector2(0, 5), nm, 14, Color("#ffd890") if t.rank >= 2 else Color("#f4ead2"), HORIZONTAL_ALIGNMENT_CENTER, font_b)

## 마을 사람 혼잣말: 지나가다 가까이 선 한 사람 머리 위에 5초. 임무 표시가 떠 있거나 싸움·창이 열렸을 때는 안 나옴
var mut := {"n": null, "t": 0.0, "L": [], "wait": 2.0}
func _mutter_step(dt: float) -> void:
	if not G.in_town() or G.paused:
		if mut.n != null: mut.n = null; Voice.stop(1)
		return
	mut.t -= dt; mut.wait -= dt
	if mut.n != null and (mut.t <= 0 or not G.area.npcs.has(mut.n) or Vector2(mut.n.x - G.pl.x, mut.n.y - G.pl.y).length() > 7.5): mut.n = null; Voice.stop(1); mut.wait = randf_range(5.0, 9.0)
	if mut.n != null and Voice.lv == 1: Voice.far = maxf(0.0, Vector2(mut.n.x - G.pl.x, mut.n.y - G.pl.y).length() - 2.0) * 2.5
	if mut.n != null or mut.wait > 0: return
	mut.wait = .5; var b = null; var bd := 5.0
	for n in G.area.npcs:
		var d := Vector2(n.x - G.pl.x, n.y - G.pl.y).length()
		if d < bd and G.quest_sign(n) == 0 and not is_same(n, mut.get("last")) and G.Tales.SAY.get(G.TOWN_Z.find(G.zone_now()) + 1, {}).has(str(n.k)): b = n; bd = d
	if b == null: mut.last = null; return
	var s: String = G.say_of(b); if s == "": return
	if Voice.recent(s, 45.0): mut.wait = 4.0; return      # 방금 한 말은 되풀이하지 않음
	mut.n = b; mut.last = b; mut.L = []; var ln := ""                # 낱말 사이에서만, 한 줄 15자 안팎
	for w in s.split(" "):
		var c: String = w if ln == "" else ln + " " + w
		if ln != "" and font.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x > 220: mut.L.append(ln); ln = w
		else: ln = c
	mut.L.append(ln); mut.t = maxf(3.2 + s.length() * .07, Voice.say(s, 1) + .8)
func _draw_mutter(A: Dictionary, pl: Dictionary, sc: float) -> void:
	_mutter_step(get_process_delta_time()); if mut.n == null: return
	var n: Dictionary = mut.n; var w := 0.0
	for l in mut.L: w = maxf(w, font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x)
	var h: float = mut.L.size() * 21.0 + 12; w += 24; var al := clampf(mut.t * 3.0, 0, 1)
	var p: Vector2 = main.to_screen(n.x, n.y) + Vector2(0, -((74.0 if Art.has("npc_" + str(n.k)) else 40.0) * sc) - 24)
	var r := Rect2(clampf(p.x - w / 2, 8, size.x - w - 8), maxf(8, p.y - h), w, h); p.y = r.end.y
	draw_rect(r, Color(.93, .88, .76, .95 * al)); draw_rect(r, Color(.3, .2, .12, al), false, 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(p.x - 7, p.y - 1), Vector2(p.x + 7, p.y - 1), Vector2(p.x, p.y + 8)]), Color(.93, .88, .76, .95 * al))
	for i in mut.L.size(): draw_string(font, Vector2(r.position.x + 12, r.position.y + 22 + i * 21), mut.L[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(.16, .1, .06, al))

func _sign_to(A: Dictionary, q: Array) -> String:
	var b := 0; var bd := 14.0
	for l in A.map.get("links", []):
		var d := Vector2(l.x - q[2], l.y - q[3]).length()
		if d < bd: bd = d; b = int(l.get("z", l.to))
	if b > 0: return DB.area_name(b)
	for k in A.map.get("spots", {}):
		var v = A.map.spots[k]
		if v is Vector2 and v.distance_to(Vector2(q[2], q[3])) < 14: return {"tree": "그을린 고목", "cairn": "굴뚝돌"}.get(k, "")
	return ""

func _draw_minimap(l: Dictionary) -> void:
	var A: Dictionary = G.area; var mp: Dictionary = A.map
	var r: Rect2 = l.mini
	if big_map: r = Rect2(size.x*.15, size.y*.08, size.x*.7, size.y*.78)
	if big_map:
		r = Rect2(size.x*.09, size.y*.05, size.x*.82, size.y*.9)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, .72)); draw_rect(r.grow(-8), Color("#14100c"))
	else: draw_rect(r, Color(.03, .024, .02, .72))
	var inner := r.grow(-18 if big_map else -7)
	var IW := 32.0; var IH := 16.0
	var k: float; var ox: float; var oy: float
	var whole: bool = big_map and not mp.has("zone")
	if big_map and mp.has("zone"):
		k = (17.0 if G.in_town() else 8.0) / IW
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
	var lim := 100000 if whole else (70 if big_map else 34)
	var px := int(G.pl.x); var py := int(G.pl.y)
	var W: int = mp.W; var t: PackedByteArray = mp.t; var ex: PackedByteArray = A.exp
	var dw := IW*k; var dh := IH*k
	var rd_pts := PackedVector2Array(); var rd: PackedByteArray = mp.get("road", PackedByteArray())
	var fl_pts := PackedVector2Array(); var ed_pts := PackedVector2Array()
	for y in range(maxi(0, py - lim), mini(mp.H, py + lim)):
		for x in range(maxi(0, px - lim), mini(W, px + lim)):
			var i := y*W + x
			if ex[i] == 0: continue
			var c: Vector2 = P2.call(x + .5, y + .5)
			if not inner.has_point(c): continue
			if t[i] != 0:
				fl_pts.append(c)
				if not rd.is_empty() and rd[i] != 0 and mp.has("zone"): rd_pts.append(c)
			else:
				var e := false
				for o in [Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1)]:
					var xx: int = x + o.x; var yy: int = y + o.y
					if xx >= 0 and yy >= 0 and xx < W and yy < mp.H and t[yy*W + xx] != 0: e = true; break
				if e: ed_pts.append(c)
	for c in fl_pts: draw_rect(Rect2(c.x - dw, c.y - dh/2, dw * 2, dh), Color(.62, .5, .36, .5 if big_map else .34))
	for c in rd_pts: draw_rect(Rect2(c.x - dw, c.y - dh/2, dw * 2, dh), Color(.98, .84, .56, .34))      # 지도에도 길이 보이게
	for c in ed_pts: draw_rect(Rect2(c.x - dw/2, c.y - dh/2, dw, dh), Color(.95, .8, .55, .95))
	var dot := func(x: float, y: float, col: Color, rr: float) -> void:
		var c: Vector2 = P2.call(x, y)
		if inner.has_point(c): draw_circle(c, rr, col)
	var seen := func(x: float, y: float) -> bool: return ex[int(y)*W + int(x)] != 0
	for n in A.npcs:
		if n.k == "wp" and seen.call(n.x, n.y): dot.call(n.x, n.y, Color("#9ab0ff"), 3)
		elif G.in_town() and G.quest_sign(n) > 0: dot.call(n.x, n.y, Color("#ffd34a"), 3.4)
	for lk in mp.get("links", []):
		if seen.call(lk.x, lk.y): dot.call(lk.x, lk.y, Color("#ff5a4a") if lk.get("portal", false) else Color("#ffb867"), 3.2)
	for o in A.objs:
		if o.used or not seen.call(o.x, o.y): continue
		if o.k == "shrine": dot.call(o.x, o.y, Color("#c8a0ff"), 3)
		elif o.k == "well": dot.call(o.x, o.y, Color("#6ad0ff"), 3)
	for m in A.mons:
		if not m.dead and Vector2(m.x - G.pl.x, m.y - G.pl.y).length() < 8: dot.call(m.x, m.y, Color("#ff4040"), 3.0 if big_map else 2.2)
	var pc: Vector2 = P2.call(G.pl.x, G.pl.y)
	draw_line(pc - Vector2(4, 0), pc + Vector2(4, 0), Color.WHITE, 1.5); draw_line(pc - Vector2(0, 4), pc + Vector2(0, 4), Color.WHITE, 1.5)
	Art.draw(self, "win_frame" if big_map else "minimap", r.grow(3 if big_map else 4))
	if big_map: _map_names(P2, inner, seen)
	if not big_map:
		var z := G.zone_now()
		var u := size.y / 100.0
		_str(Vector2(r.end.x, r.end.y + 5.6*u), DB.area_name(z) if z > 0 else A.name, int(4.2*u), Color("#f4ead2"), HORIZONTAL_ALIGNMENT_RIGHT, font_b)
		if int(G.cfg.get("fps", 0)) == 1:
			var fp := int(Engine.get_frames_per_second()); _str(Vector2(r.end.x, r.end.y + 19.0*u), "초당 %d프레임" % fp, int(3.2*u), Color("#9ad07a") if fp >= 50 else (Color("#e0c060") if fp >= 28 else Color("#ff7a5a")), HORIZONTAL_ALIGNMENT_RIGHT, font)
		var sub: String = "안전 지대" if z in G.TOWN_Z else "%s · 레벨 %d 지역" % [DB.DIFF_NAME[clampi(int(G.P.get("diff", 0)), 0, 2)], G.zone_mlvl(z)]
		_str(Vector2(r.end.x, r.end.y + 9.6*u), sub, int(3.2*u), Color("#c8b898"), HORIZONTAL_ALIGNMENT_RIGHT)
		var gl := G.goal_line()
		if gl != "": _str(Vector2(r.end.x, r.end.y + 14.4*u), gl, int(3.3*u), Color("#ffcf5a"), HORIZONTAL_ALIGNMENT_RIGHT, font_b)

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
	var k := clampf((Time.get_ticks_msec() - dead_ms - 1000) / 500.0, 0, 1)
	draw_rect(Rect2(Vector2.ZERO, size), Color(.1, 0, 0, .72 * k))
	draw_rect(Rect2(0, size.y * .3, size.x, size.y * .44), Color(0, 0, 0, .55 * k))
	Art.icon(self, "item_gem_skull", Vector2(size.x / 2, size.y * .3), 58)
	_str(Vector2(size.x / 2, size.y * .47), "쓰러졌습니다", 40, Color("#e8a080"), HORIZONTAL_ALIGNMENT_CENTER, font_b, 8)
	_str(Vector2(size.x / 2, size.y * .555), (("금화 %s개를 잃었습니다.  " % preload("res://scripts/panel.gd")._num(dead_lost)) if dead_lost > 0 else "") + ("장비는 쓰러진 자리에 있고, 나갔다 들어오면 마을로 옮겨집니다." if not G.P.get("corpses", []).is_empty() else "야영지로 돌아갑니다."), 17, Color("#e0d0b4"))
	buttons.clear()
	_btn(Rect2(size.x/2 - 120, size.y * .61, 240, 50), "마을에서 다시 일어나기", "respawn")

# ===================== input =====================
func _hit_button(p: Vector2) -> String:
	for b in buttons:
		if b.rect.has_point(p): return b.id
	return ""

func _press_ui(id: String) -> void:
	match id:
		"new": mode = "play"; G.start(false)
		"cont": mode = "play"; G.start(true)
		"respawn": dead_lost = -1; G.respawn()
		"ctx": G.interact()
	if id.begins_with("wp:"):
		wp_open = false
		G.wp_go(int(id.substr(3)))

func _input(ev: InputEvent) -> void:
	if mode == "menu": return
	if _modal(): return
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
		if menu_k < .8: return
		for i in MENU_ITEMS.size():
			if p.distance_to(l.menu_items[i]) < l.menu_r + 6:
				var k: String = MENU_ITEMS[i][0]
				if k == "map": big_map = true
				else: panel.open(k)
				return
		if p.distance_to(l.menu_btn) < l.menu_r + 8: return
	if p.distance_to(l.menu_btn) < l.menu_r + 8: menu_open = true; menu_since = 0.0; return
	if big_map: big_map = false; return
	if l.mini.grow(6).has_point(p): big_map = true; return
	if atk_pick:
		var op := _atk_opts()
		for k in op.size():
			if p.distance_to(_atk_opt_pos(l, k, op.size())) < l.potr * 1.2: G.set_atk_skill(op[k]); break
		atk_pick = false; return
	if p.distance_to(l.atksel) < l.potr * .9 + 4: atk_pick = true; return
	if p.distance_to(l.atk) < l.atkr + 8: atk_id = id; atk_tap = true; return
	for i in 4:
		if p.distance_to(l.sk[i]) < l.skr + 6: G.act(i); return
	for i in 4:
		if p.distance_to(l.pots[i]) < l.potr + 4: G.use_belt(i); return
	if p.distance_to(l.tp) < l.potr + 6: G.town_portal(); return
	if p.distance_to(l.swap) < l.potr + 4: G.swap_weapons(); return
	if p.distance_to(l.page) < l.potr + 4: G.swap_skill_page(); return
	if G.ctx_act != null:
		var b := _hit_button(p)
		if b == "ctx": G.interact(); return
	for lr in label_rects:
		if lr.r.has_point(p): G.pl.goto = {"x":lr.l.x, "y":lr.l.y, "l":lr.l}; G.pl.chase = null; return
	if p.x < size.x * .55 and joy_id < 0:
		joy_id = id; joy_o = p; joy_p = p

func _touch_up(id: int) -> void:
	if id == joy_id: joy_id = -1
	if id == atk_id: atk_id = -1

var atk_tap := false      # 아주 짧게 눌렀다 떼도 한 번은 들어가게
var atk_was := false
var atk_did := false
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
	var atk := atk_id >= 0 or atk_tap or Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_J)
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
		if talk and talk.visible:
			if pr.call(JOY_BUTTON_A) or pr.call(JOY_BUTTON_B): talk.next()
		elif panel and panel.visible:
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
			# 원칙 컨트롤러: 십자키 = 벨트 (위 1 · 오른쪽 2 · 아래 3 · 왼쪽 4)
			if pr.call(JOY_BUTTON_DPAD_UP): G.use_belt(0)
			if pr.call(JOY_BUTTON_DPAD_RIGHT): G.use_belt(1)
			if pr.call(JOY_BUTTON_DPAD_DOWN): G.use_belt(2)
			if pr.call(JOY_BUTTON_DPAD_LEFT): G.use_belt(3)
			if pr.call(JOY_BUTTON_START): panel.open("inv")
			if pr.call(JOY_BUTTON_BACK): panel.open("char")
			if pr.call(JOY_BUTTON_RIGHT_STICK): G.swap_weapons()
		pad_prev = cur
	atk_tap = false
	if _modal(): jx = 0; jy = 0; atk = false; joy_id = -1; atk_id = -1
	if not atk: atk_did = false
	elif not atk_was and mode == "play" and dead_lost < 0 and not wp_open and G.atk_ctx() != null: atk_did = true; G.interact()      # 새로 누른 순간에만. 누르고 있는 동안 공격으로 이어지지 않음
	atk_was = atk
	if atk_did: atk = false
	G.inp.jx = jx; G.inp.jy = jy; G.inp.atk = atk and mode == "play" and dead_lost < 0

func _bar(r: Rect2, k: float, col: Color, txt := "", fs := 12) -> void:
	draw_rect(r.grow(2), Color(0, 0, 0, .85)); draw_rect(r, Color("#1a120e"))
	var f := Rect2(r.position, Vector2(floorf(r.size.x * clampf(k, 0, 1)), r.size.y))
	draw_rect(f, col); draw_rect(Rect2(f.position, Vector2(f.size.x, r.size.y * .3)), Color(1, 1, 1, .16)); draw_rect(Rect2(f.position + Vector2(0, r.size.y * .75), Vector2(f.size.x, r.size.y * .25)), Color(0, 0, 0, .25))
	draw_rect(r.grow(1), Color("#6e5642"), false, 1.0)
	if txt != "": _str(r.get_center() + Vector2(0, fs * .36), txt, fs, Color("#fff4e0"), HORIZONTAL_ALIGNMENT_CENTER, font_num, 4)

## 왼쪽 위: 생명력(왼쪽 반)·마나(오른쪽 반) 구슬 + 이름과 숫자 막대, 아래에 버프·용병

func _ring(id: String, c: Vector2, r: float, mod := Color.WHITE) -> void:
	draw_circle(c, r * .96, Color(.045, .035, .03, .9)); Art.icon(self, id, c, r * 2.2, mod)

func _round_icon(id: String, c: Vector2, r: float, mod := Color.WHITE) -> void: Art.icon(self, id, c, r * 1.2, mod)

func _dot(p: Vector2, r: float) -> void: draw_circle(p, r + 1.5, Color(0, 0, 0)); draw_circle(p, r, Color("#e04830"))

## 큰 지도의 이름표: 지역 이름, 사람, 다른 곳으로 가는 길
func _map_names(P2: Callable, inner: Rect2, seen: Callable) -> void:
	var A: Dictionary = G.area; var z := G.zone_now()
	var used: Array = []
	var tag := func(x: float, y: float, t: String, col: Color) -> void:      # 이름표끼리 겹치면 위아래로 비켜서 놓음
		var c: Vector2 = P2.call(x, y)
		if t == "" or not inner.grow(-14).has_point(c): return
		var w := font_b.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 8; var r := Rect2()
		for o in [-24, 6, -42, 24, -60, 42, -78, 60]:
			r = Rect2(c.x - w / 2, c.y + o, w, 18)
			if not used.any(func(q): return q.intersects(r)): break
		used.append(r); used.append(Rect2(c - Vector2(6, 6), Vector2(12, 12)))
		draw_circle(c, 6, Color(0, 0, 0)); draw_circle(c, 4.2, col); _str(Vector2(c.x, r.position.y + 14), t, 15, col, HORIZONTAL_ALIGNMENT_CENTER, font_b)
	for n in A.npcs:
		if seen.call(n.x, n.y): tag.call(n.x, n.y, str(n.n), Color("#ffe0a0") if n.k != "wp" else Color("#8ad8ff"))
	for lk in A.map.get("links", []):
		if seen.call(lk.x, lk.y): tag.call(lk.x, lk.y, DB.area_name(int(lk.to)) if lk.has("to") else "", Color("#ffb060"))
	Art.draw(self, "win_header", Rect2(size.x / 2 - 130, 4, 260, 38), Color(1.2, 1.1, 1)); draw_rect(Rect2(size.x / 2 - 96, 12, 192, 22), Color("#0d0a08"))
	_str(Vector2(size.x / 2, 29), DB.area_name(z) if z > 0 else A.name, 18, Color("#f0c27a"), HORIZONTAL_ALIGNMENT_CENTER, font_b)
	_str(Vector2(size.x / 2, size.y - 26), "아무 곳이나 누르면 닫힙니다", 13, Color("#a89878"))
