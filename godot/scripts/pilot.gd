extends Node
## 손으로 하듯 조작하는 점검 도구: godot --fixed-fps 20 -- --pilot=/폴더
## <폴더>/cmd 에 한 줄에 하나씩 적으면 차례로 하고 <폴더>/out 에 적음. 명령 사이에는 게임이 멈춰 있음
## tap x y | press x y 초 | stick dx dy 초 | atk 초 | go x y [가까이] | wait 초 | shot 이름 | film 이름 장수 간격 | state | key 이름 | gd 식 | quit   (x y 는 화면 2340x1080 자리, go 는 칸 자리)
var main
var dir := ""
var log_ := PackedStringArray()
func run(m, d: String) -> void:
	main = m; dir = d; DirAccess.make_dir_recursive_absolute(dir); process_mode = Node.PROCESS_MODE_ALWAYS
	G.toast_msg.connect(func(t): log_.append("  [알림] " + str(t)))
	G.area_entered.connect(func(): log_.append("  [지역] " + str(G.area.get("name", ""))))
	G.safe_gfx = false; G.cfg["safe"] = 0
	for i in 5: await get_tree().process_frame
	RenderingServer.render_loop_enabled = false
	while true:
		get_tree().paused = true
		while not FileAccess.file_exists(dir + "/cmd"): await get_tree().process_frame; OS.delay_msec(30)
		var lines := FileAccess.get_file_as_string(dir + "/cmd").split("\n", false); DirAccess.remove_absolute(dir + "/cmd")
		get_tree().paused = false; log_.clear()
		for l in lines: printerr("> ", l); await one(l.strip_edges())
		get_tree().paused = true
		var f := FileAccess.open(dir + "/out.tmp", FileAccess.WRITE); f.store_string("\n".join(log_) + "\n"); f.close(); DirAccess.rename_absolute(dir + "/out.tmp", dir + "/out")
func fr() -> void: await get_tree().process_frame
func secs(s: float) -> void:
	for i in maxi(1, int(s * 20)): await fr()
func touch(i: int, p: Vector2, d: bool) -> void:
	var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = d; Input.parse_input_event(e)
func drag(i: int, p: Vector2) -> void:
	var e := InputEventScreenDrag.new(); e.index = i; e.position = p; Input.parse_input_event(e)
func k_px() -> float: return get_window().size.x / main.hud.size.x
var JO := Vector2(420, 830)
func stick(v: Vector2) -> void: drag(1, JO + v.normalized() * 60.0 * k_px())
func grab(name: String) -> void:
	var was := get_tree().paused; get_tree().paused = true
	RenderingServer.render_loop_enabled = true; await fr(); await fr(); await fr(); await fr(); await fr(); await fr()
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image(); im.resize(1560, 720, Image.INTERPOLATE_BILINEAR); im.save_jpg("%s/%s.jpg" % [dir, name], .9)
	get_tree().paused = was
	RenderingServer.render_loop_enabled = false

func one(l: String) -> void:
	var a := l.split(" ", false); if a.is_empty(): return
	match a[0]:
		"tap": await _press(Vector2(float(a[1]), float(a[2])), .1); await secs(.15)
		"press": await _press(Vector2(float(a[1]), float(a[2])), float(a[3]))
		"stick": touch(1, JO, true); await fr(); stick(Vector2(float(a[1]), float(a[2]))); await secs(float(a[3])); touch(1, JO, false); await fr()
		"atk":
			var p: Vector2 = main.hud.L().atk * k_px(); touch(2, p, true); await secs(float(a[1])); touch(2, p, false); await fr()
		"go": await go(Vector2(float(a[1]), float(a[2])), float(a[3]) if a.size() > 3 else .8)
		"fight": await fight(float(a[1]))
		"clear": await clear(float(a[1]), a[2] if a.size() > 2 else "")
		"link":            # link <구역> 초 : 그 구역으로 가는 문까지 가서 들어감
			for lk in G.area.map.get("links", []):
				if int(lk.to) == int(a[1]) or int(lk.get("z", lk.to)) == int(a[1]):
					await trek(Vector2(lk.x, lk.y), float(a[2]))
					for i in 40:
						if G.ctx_act != null and G.ctx_act.type == "link": break
						stick(D.iso(lk.x - G.pl.x, lk.y - G.pl.y)); touch(1, JO, true); await fr()
					touch(1, JO, false); await fr(); G.interact(); await secs(2); return
			log_.append("  그 문 없음 " + a[1])
		"talk":            # talk <사람> [사진이름]
			for n in G.area.npcs:
				if str(n.k) == a[1]:      # 사람
					await go(Vector2(n.x, n.y), 1.5); G.interact(); await secs(.6); var tn := 0
					while main.talk.visible:
						log_.append("  말: %s [%s] %s" % [main.talk.pages[main.talk.i].who, main.talk.pages[main.talk.i].sub, main.talk.pages[main.talk.i].t])
						if a.size() > 2: await secs(4); await grab("%s%d" % [a[2], tn]); tn += 1
						else: main.talk.next()
						main.talk.next(); await secs(.2)
					if main.panel.visible: log_.append("  창 열림 " + main.panel.page); main.panel.close()
					return
		"trek": await trek(Vector2(float(a[1]), float(a[2])), float(a[3]))
		"wait": await secs(float(a[1]))
		"shot": await grab(a[1])
		"film":
			for i in int(a[2 + 0]): await grab("%s_%02d" % [a[1], i]); await secs(float(a[3]))
		"key":
			var e := InputEventKey.new(); e.keycode = OS.find_keycode_from_string(a[1]); e.physical_keycode = e.keycode; e.pressed = true; Input.parse_input_event(e); await fr(); await fr(); e = e.duplicate(); e.pressed = false; Input.parse_input_event(e); await fr()
		"state": state()
		"gd":
			var x := Expression.new(); var s := l.substr(3)
			if x.parse(s, ["G", "D", "DB", "main"]) != OK: log_.append("식 오류 " + x.get_error_text())
			else: log_.append("= " + str(x.execute([G, D, DB, main], self)))
		"mon":            # 가까운 적 하나를 자세히 + 둘레 칸
			var L: Array = G.area.mons.filter(func(m): return not m.dead); L.sort_custom(func(x, y): return G._d(x, G.pl) < G._d(y, G.pl))
			for m in L.slice(0, int(a[1])):
				var o := {}
				for k in m: if not (m[k] is Dictionary) or k in ["st"]: o[k] = m[k]
				log_.append(str(o))
			for yy in range(-4, 5):
				var r := ""
				for xx in range(-5, 6): r += "#" if not G.tile_at(int(G.pl.x) + xx, int(G.pl.y) + yy) else "."
				log_.append(r)
		"learn":           # learn <기술 이름…> <칸>
			var nm := " ".join(a.slice(1, a.size() - 1))
			for i in D.SK.size():
				if D.SK[i].key == nm: G.P.sk[i] = 3; G.P.slots[int(a[-1])] = i; G.recalc(); log_.append("익힘 %d lv %d" % [i, G.sk_lv(i)])
		"sign":            # sign n : n번째 팻말 옆으로
			if G.area.map.get("signs", []).size() <= int(a[1]): log_.append("팻말 없음"); return
			var q: Array = G.area.map.signs[int(a[1])]; G.pl.x = q[0] + .3; G.pl.y = q[1] + 1.6; G.cam = Vector2(G.pl.x, G.pl.y); G.area.mons = G.area.mons.filter(func(m): return G._d(m, G.pl) > 12); await secs(1); log_.append("팻말 %s / 모두 %d" % [str(q), G.area.map.signs.size()])
		"chest":           # chest : 가까운 상자 옆으로
			for o in G.area.objs:
				if o.k in ["chest", "gchest"] and not o.used: G.pl.x = o.x + .9; G.pl.y = o.y + .9; G.cam = Vector2(G.pl.x, G.pl.y); await secs(.3); break
		"foe":             # foe dx dy : 앞에 튼튼한 적 하나
			for m in G.area.mons: m.dead = true
			var f: Dictionary = G.spawn_d2(G.area, "zombie1", 0, G.pl.x + float(a[1]), G.pl.y + float(a[2]), 9999, 2); f.hp = 9999.0; f.maxhp = 9999.0; f.spd = 0.0
		"quit": get_tree().quit()
		_: log_.append("모르는 명령 " + l)
## 메뉴·창은 마우스(폰에서는 엔진이 터치를 마우스로 바꿔 줌), 놀 때는 터치
func _press(p: Vector2, s: float) -> void:
	if main.hud.mode == "menu" or main.panel.visible or main.talk.visible:
		var vp := get_viewport(); var q: Vector2 = vp.get_final_transform().affine_inverse() * p
		var mo := InputEventMouseMotion.new(); mo.position = q; mo.global_position = q; vp.push_input(mo, true); await fr()
		for d in [true, false]:
			var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.position = q; e.global_position = q; e.pressed = d; e.button_mask = MOUSE_BUTTON_MASK_LEFT if d else 0; vp.push_input(e, true); await secs(s if d else .05)
	else: touch(0, p, true); await secs(s); touch(0, p, false); await fr()
## 길을 찾아 스틱으로 걸어감. 맞거나 6초 막히면 멈추고 알려 줌
func go(t: Vector2, near: float, scout := false) -> void:
	var W: int = G.area.map.W; var H: int = G.area.map.H; var s := Vector2i(int(G.pl.x), int(G.pl.y)); var g := Vector2i(int(t.x), int(t.y)); var ar = G.area
	var from := {g: g}; var q: Array[Vector2i] = [g]; var qi := 0; var ok := s == g
	while qi < q.size() and not ok:
		var c := q[qi]; qi += 1
		for n in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
			var b: Vector2i = c + n
			if b.x < 0 or b.y < 0 or b.x >= W or b.y >= H or from.has(b): continue
			if not (G.free_at(b.x + .5, b.y + .5, .3) or b == s): continue
			if n.x != 0 and n.y != 0 and not (G.tile_at(c.x + n.x, c.y) and G.tile_at(c.x, c.y + n.y)): continue
			from[b] = c; q.append(b)
			if b == s: ok = true; break
	if not ok: log_.append("길 없음 " + str(t)); return
	near = maxf(near, .5); var fn := 0
	var path := [s]; 
	while path[-1] != g: path.append(from[path[-1]])
	var i := 0; var life: float = G.P.life; var stuck := 0; var last := Vector2(G.pl.x, G.pl.y); touch(1, JO, true); await fr(); var why := "도착"
	while true:
		var p := Vector2(G.pl.x, G.pl.y); fn += 1
		if fn > 2400: why = "2분 넘음"; break
		if G.area != ar: why = "지역 바뀜"; break
		if p.distance_to(t) <= near: break
		if scout and _near(6.0) != null: why = "적 발견"; break
		while i < path.size() - 1 and p.distance_to(Vector2(path[i]) + Vector2(.5, .5)) < .7: i += 1
		var w: Vector2 = Vector2(path[i]) + Vector2(.5, .5) if i < path.size() - 1 else t
		stick(D.iso(w.x - p.x, w.y - p.y)); await fr()
		if G.P.life < life - 1: why = "맞아서 멈춤 생명 %d → %d" % [life, G.P.life]; break
		life = G.P.life
		if p.distance_to(last) > .4: last = p; stuck = 0
		else: stuck += 1
		if stuck > 60: why = "막힘"; break
		if G.pl.dead: why = "죽음"; break
	touch(1, JO, false); await fr(); log_.append("  걷기: %s (%.1f, %.1f)" % [why, G.pl.x, G.pl.y])
func state() -> void:
	if G.area.is_empty(): log_.append("상태: 메뉴 " + str(main.menu.page)); return
	var P: Dictionary = G.P; var pl: Dictionary = G.pl; pass
	log_.append("상태: %s (%.1f,%.1f) 구역%s 레벨%d 경험%d 생명%d/%d 마나%d/%d 금%d 능력점%d 기술점%d 벨트%s 시간%.0f" % [G.area.get("name", ""), pl.x, pl.y, str(G.zone_now()), P.lvl, P.exp, P.life, P.st.maxLife, P.mana, P.st.maxMana, P.gold, P.sp, P.kp, str(P.belt.map(func(b): return b.size())), G.time])
	if G.ctx_act != null: log_.append("  버튼: " + str(G.ctx_act.get("label", G.ctx_act.type)))
	var L := []
	for m in G.area.mons:
		if not m.dead and G._d(m, pl) < 14: L.append([G._d(m, pl), "%s(%.0f,%.0f 거리%.1f 생명%d%s)" % [m.get("name", m.get("id", "?")), m.x, m.y, G._d(m, pl), m.hp, " 우두머리" if m.get("uq", m.get("boss", 0)) else ""]])
	L.sort(); log_.append("  적 %d: " % L.size() + ", ".join(L.slice(0, 8).map(func(z): return z[1])))
	log_.append("  사람: " + ", ".join(G.area.npcs.filter(func(n): return G._d(n, pl) < 30).map(func(n): return "%s(%.0f,%.0f)" % [n.get("n", n.get("name", n.k)), n.x, n.y])))
	log_.append("  물건: " + ", ".join(G.area.objs.filter(func(n): return G._d(n, pl) < 16).slice(0, 14).map(func(n): return "%s(%.0f,%.0f)" % [str(n.get("label", n.get("k", n.get("type", "?")))), n.x, n.y])))
	log_.append("  바닥: " + ", ".join(G.area.loot.filter(func(n): return G._d(n, pl) < 14).slice(0, 10).map(func(n): return "%s(%.0f,%.0f)" % [G.loot_name(n), n.x, n.y])))

func _near(r: float):
	var b = null; var bd := r
	for m in G.area.mons:
		if not m.dead and G._d(m, G.pl) < bd: b = m; bd = G._d(m, G.pl)
	return b
## 가까운 적에게 스틱을 밀며 공격 단추를 누름. 생명이 절반 아래면 물약 단추
func fight(s: float) -> void:
	var t0: float = G.time; var hp: float = G.P.life; var k0: int = G.area.mons.filter(func(m): return m.dead).size(); var low := hp; var pots := 0; var lv: int = G.P.lvl
	var ap: Vector2 = main.hud.L().atk * k_px(); touch(1, JO, true); touch(2, ap, true); await fr()
	while G.time - t0 < s and not G.pl.dead:
		var m = _near(9.0)
		if m == null: break
		stick(D.iso(m.x - G.pl.x, m.y - G.pl.y) if G._d(m, G.pl) > 1.3 else Vector2.ZERO); await fr(); low = minf(low, G.P.life)
		if G.P.life < G.P.st.maxLife * .5 and G.pl.heal == null:
			for i in 4:
				if G.P.belt[i].size() > 0: G.use_belt(i); pots += 1; break
	touch(2, ap, false); touch(1, JO, false); await fr()
	log_.append("  싸움 %.1f초 · 처치 %d · 생명 %d→%d (최저 %d) · 물약 %d%s%s" % [G.time - t0, G.area.mons.filter(func(m): return m.dead).size() - k0, hp, G.P.life, low, pots, " · 레벨 %d" % G.P.lvl if G.P.lvl != lv else "", " · 죽음" if G.pl.dead else ""])
## 목표까지 걷다가 적을 만나면 싸우고 다시 걸음
func trek(t: Vector2, s: float) -> void:
	var t0: float = G.time
	while G.time - t0 < s and not G.pl.dead and not G.paused:
		printerr("T ", G.time, " ", G.pl.x, ",", G.pl.y, " ", log_[-1] if log_.size() else "")
		if _near(6.0) != null: await fight(25.0)
		var ar = G.area; var n := log_.size(); await go(t, 1.2, true)
		if G.area != ar or Vector2(G.pl.x, G.pl.y).distance_to(t) < 1.8: break
		if log_.size() > n and str(log_[-1]).contains("길 없음"): break
	log_.append("  이동 끝 (%.0f,%.0f) %.0f초 걸림" % [G.pl.x, G.pl.y, G.time - t0])

## 이 곳의 적을 가까운 순서로 찾아가 싸움. 네 마리 넘게 모이면 한 장 찍음
func clear(s: float, tag: String) -> void:
	var t0: float = G.time; var ar = G.area; var shot := 0; var bad := {}
	while G.time - t0 < s and not G.pl.dead and G.area == ar and not G.paused:
		var L: Array = G.area.mons.filter(func(m): return not m.dead and not bad.has(m)); if L.is_empty(): break
		L.sort_custom(func(x, y): return G._d(x, G.pl) < G._d(y, G.pl)); var m: Dictionary = L[0]
		if G._d(m, G.pl) > 6.0:
			var n := log_.size(); await go(Vector2(m.x, m.y), 3.0, true)
			if log_.size() > n and (str(log_[-1]).contains("길 없음") or str(log_[-1]).contains("막힘")): bad[m] = 1; continue
			if log_.size() > n: log_.remove_at(log_.size() - 1)
		if tag != "" and shot < 4 and G.area.mons.filter(func(q): return not q.dead and G._d(q, G.pl) < 5).size() >= 4: await secs(.8); await grab("%s%d" % [tag, shot]); shot += 1
		await fight(20.0)
	log_.append("  청소 끝 %.0f초 · 남은 적 %d · 레벨 %d 경험 %d 금 %d 생명 %d/%d" % [G.time - t0, ar.mons.filter(func(m): return not m.dead).size(), G.P.lvl, G.P.exp, G.P.gold, G.P.life, G.P.st.maxLife])
