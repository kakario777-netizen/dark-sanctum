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
	while true:
		get_tree().paused = true
		while not FileAccess.file_exists(dir + "/cmd"): await get_tree().process_frame; OS.delay_msec(30)
		var lines := FileAccess.get_file_as_string(dir + "/cmd").split("\n", false); DirAccess.remove_absolute(dir + "/cmd")
		get_tree().paused = false; log_.clear()
		for l in lines: await one(l.strip_edges())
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
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image(); im.resize(1560, 720, Image.INTERPOLATE_BILINEAR); im.save_jpg("%s/%s.jpg" % [dir, name], .9)
func one(l: String) -> void:
	var a := l.split(" ", false); if a.is_empty(): return
	match a[0]:
		"tap": await _press(Vector2(float(a[1]), float(a[2])), .1); await secs(.15)
		"press": await _press(Vector2(float(a[1]), float(a[2])), float(a[3]))
		"stick": touch(1, JO, true); await fr(); stick(Vector2(float(a[1]), float(a[2]))); await secs(float(a[3])); touch(1, JO, false); await fr()
		"atk":
			var p: Vector2 = main.hud.L().atk * k_px(); touch(2, p, true); await secs(float(a[1])); touch(2, p, false); await fr()
		"go": await go(Vector2(float(a[1]), float(a[2])), float(a[3]) if a.size() > 3 else .8)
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
func go(t: Vector2, near: float) -> void:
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
	var path := [s]; 
	while path[-1] != g: path.append(from[path[-1]])
	var i := 0; var life: float = G.P.life; var stuck := 0; var last := Vector2(G.pl.x, G.pl.y); touch(1, JO, true); await fr(); var why := "도착"
	while true:
		var p := Vector2(G.pl.x, G.pl.y)
		if G.area != ar: why = "지역 바뀜"; break
		if p.distance_to(t) <= near: break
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
