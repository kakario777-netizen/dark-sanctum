extends "res://scripts/playtest.gd"
## 유저처럼 눌러 보는 화면 점검: godot -- --ux=/out/dir [--only=inv,cfg]
## 며칠 플레이한 캐릭터(레벨 14)를 만들고, 실제 터치로 창을 열고 아이템을 눌러 가며 찍는다.

var small := []           # 너무 작은 글자
func run(m, dir: String, only: String) -> void:
	main = m; out = dir; cur = "."
	DirAccess.make_dir_recursive_absolute(out)
	G.toast_msg.connect(func(t): print("UX TOAST ", t))
	main.menu.visible = false; main.menu.bgm.stop()
	await setup()
	var steps := {"voice": s_voice, "tales": s_tales, "act5q": s_act5q, "act4q": s_act4q, "bgm": s_bgm, "sfx": s_sfx, "gear": s_gear, "aim": s_aim, "play": s_play, "loot": s_loot, "menu": s_menu, "inv": s_inv, "char": s_char, "skills": s_skills, "quest": s_quest, "cfg": s_cfg,
		"shop": s_npc.bind("shop"), "smith": s_npc.bind("smith"), "gamble": s_npc.bind("gamble"), "merc": s_npc.bind("merc"), "sage": s_npc.bind("sage"), "stash": s_npc.bind("stash"), "wp": s_npc.bind("wp"), "field": s_field, "death": s_death, "extra": s_extra, "walk": s_walk, "cold": s_cold, "motion": s_motion, "fix1": s_fix1, "bal": s_bal, "perf": s_perf, "set1": s_set1, "den": s_den, "pig": s_pig, "port": s_port, "act2q": s_act2q, "act3": s_act3, "act3q": s_act3q, "lands": s_lands, "mobs": s_mobs, "qspots": s_qspots, "story": s_story, "title": s_title}
	for k in steps:
		if only != "" and not k in only.split(","): continue
		print("UX STEP ", k); await steps[k].call()
	print("UX DONE"); get_tree().quit()

func snap(n: String) -> void:
	await wait(3); await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
	_check_text(n)
## 화면에 보이는 글자가 칸을 넘는지 검사
func _check_text(n: String) -> void:
	var st: Array = [main.panel, main.menu]
	var vr: Rect2 = main.hud.get_viewport_rect()
	while not st.is_empty():
		var c = st.pop_back()
		if not (c is CanvasItem) or not c.visible: continue
		st.append_array(c.get_children())
		if c is Label and c.text != "" and c.autowrap_mode == TextServer.AUTOWRAP_OFF:
			var r: Rect2 = c.get_global_rect()
			if r.position.x < -1 or r.end.x > vr.size.x + 1: print("UX 넘침 ", n, " ", c.text.left(30))
func tap(p: Vector2) -> void:
	var w: Vector2 = get_viewport().get_final_transform() * p
	for d in [true, false]:
		var e := InputEventScreenTouch.new(); e.index = 0; e.position = w; e.pressed = d; Input.parse_input_event(e)
		var m := InputEventMouseButton.new(); m.button_index = MOUSE_BUTTON_LEFT; m.position = w; m.global_position = w; m.pressed = d; m.device = InputEvent.DEVICE_ID_EMULATION; Input.parse_input_event(m)
		await wait(2)
func tap_node(c) -> void:
	if c == null: print("UX 없음"); return
	await tap(c.get_global_rect().get_center()); await wait(4)
func find_label(n: Node, t: String) -> Control:
	for c in n.get_children():
		if c is CanvasItem and not c.visible: continue
		if c is BaseButton and "label" in c and str(c.label).begins_with(t): return c
		var r := find_label(c, t)
		if r: return r
	return null
func cells(n: Node, src: String, o := []) -> Array:
	for c in n.get_children():
		if c is ItemCell and c.src == src and c.it != null and not c.is_queued_for_deletion(): o.append(c)
		cells(c, src, o)
	return o

## 원하는 등급으로 만든 아이템 (감정 안 된 것은 그대로 둠)
func mk(code: String, q: String) -> Dictionary:
	if q == "normal": return D.d2_item(code, 14, "normal")
	return D.from_d2(DB.make_item(code, 20, 100, {"Unique" if q == "unique" else ("Set" if q == "set" else q.capitalize()): 1024}, 14))

func setup() -> void:
	seed(11)
	G.start_new("카일", "bar", 0, false, 7); main.hud.mode = "play"
	var P: Dictionary = G.P
	P.lvl = 14; P.exp = int(DB.exp_for(14, "bar") * .5 + DB.exp_for(15, "bar") * .5); P.base.str += 30; P.base.vit += 20; P.kp = 13; P.gold = 23480
	G.auto_skills(); P.kp = 2; P.sp = 5
	for e in [["armor", "scl", "magic"], ["helm", "hlm", "rare"], ["weapon", "2ax", "magic"], ["shield", "lrg", "normal"], ["gloves", "mgl", "magic"], ["boots", "mbt", "normal"], ["belt", "mbl", "magic"], ["ring1", "rin", "magic"], ["amulet", "amu", "rare"]]:
		var it: Dictionary = mk(e[1], e[2])
		if it.has("d2"): it.d2.id = true; D.refresh_d2(it)
		P.eq[e[0]] = it
	for e in [["bsd", "magic"], ["lax", "rare"], ["spr", "normal"], ["stu", "magic"], ["skp", "normal"], ["sml", "unique"], ["lgl", "set"], ["rin", "magic"], ["amu", "magic"], ["hbw", "magic"], ["gcr", "normal"], ["gfb", "normal"], ["r05", "normal"], ["r07", "normal"], ["hp3", "normal"], ["hp3", "normal"], ["mp2", "normal"], ["cm1", "magic"], ["lbt", "rare"]]:
		var it: Dictionary = mk(e[0], e[1])
		if it.has("d2") and e[0] in ["lax", "rin", "sml"]: it.d2.id = true; D.refresh_d2(it)
		G.place(P.inv, G.INV.x, G.INV.y, it)
	for c in ["cm1", "cm2", "cm3"]:
		var ch: Dictionary = mk(c, "magic"); ch.d2.id = true; D.refresh_d2(ch); G.place(P.charms, G.CHARM.x, G.CHARM.y, ch)
	for e in ["gfr", "r03", "brs", "hal"]: G.place(P.stash, G.STASH.x, G.STASH.y, mk(e, "magic" if e in ["brs", "hal"] else "normal"))
	for i in 4: P.belt[i] = [["hp2", "hp2", "hp2"], ["hp2", "hp2"], ["mp2", "mp2", "mp2"], ["rvs"]][i]
	P.scr.tsc = 12; P.scr.isc = 7; P.keys = 5; P.q.den = 2; P.wps = [1, 3, 4]
	P.merc = {"hired": 1, "dead": 0, "hp": null, "eq": {"weapon": mk("hbw", "magic"), "armor": D.d2_item("stu", 12, "normal")}, "name": "세린", "id": 0, "lvl": 12}
	G.recalc(); G.mk_merc(); P.life = P.st.maxLife * .72; P.mana = P.st.maxMana * .6
	G.travel(0, "start"); await secs(2.0)
	while get_tree().get_nodes_in_group("loadcard").any(func(c): return c.visible): await wait(2)

func s_play() -> void:
	await snap("01_마을")
	for n in G.area.npcs:
		if n.k == "smith" or n.k == "healer":
			G.pl.x = n.x + 1.0; G.pl.y = n.y + 1.0; G.cam = Vector2(G.pl.x, G.pl.y); await secs(.8); await snap("02_대화_" + n.k)
func s_loot() -> void:
	await to_field(); await secs(1.0)
	var i := 0
	for e in [["lax", "rare"], ["brs", "magic"], ["r05", "normal"], ["sml", "unique"], ["hp3", "normal"], ["lgl", "set"]]:
		G.drop(G.pl.x + 1.2 + i * .5, G.pl.y - 1 + i * .6, {"kind": "item", "it": mk(e[0], e[1])}); i += 1
	await secs(1.0); await snap("03_전리품")
	G.travel(0, "start"); await secs(1.0)
func s_menu() -> void:
	await tap(main.hud.L().menu_btn); await secs(.6); await snap("04_메뉴펼침"); main.hud.menu_open = false; await secs(.4)
	main.hud.big_map = true; await secs(.3); await snap("05_큰지도"); main.hud.big_map = false
func s_inv() -> void:
	main.panel.open("inv"); await secs(.3); await snap("10_가방")
	var cs := cells(main.panel, "inv")
	var i := 0
	for c in cs:
		if c.it.has("d2") and c.it.d2.code in ["lax", "r05", "bsd", "sml", "hp3"]:
			i += 1; var code: String = c.it.d2.code
			await tap_node(c); await secs(.5); await snap("11_아이템_" + code); main.panel._close_tip()
			if i >= 5: break
	main.panel.close()
func s_char() -> void:
	main.panel.open("char"); await secs(.3); await snap("12_능력치"); main.panel.close()
func s_skills() -> void:
	main.panel.open("skills"); await secs(.3); await snap("13_기술"); main.panel.close()
func s_quest() -> void:
	main.panel.open("quest"); await secs(.3); await snap("14_임무")
	for i in 6: main.panel.sel_quest = i; G.P.q[G.QUESTS[i].k] = 0; main.panel.render(); await secs(.2); await snap("15_임무%d" % i)
	main.panel.close()
func s_cfg() -> void:
	main.panel.open("cfg"); await secs(.3); await snap("15_설정"); main.panel.close()
func s_npc(k: String) -> void:
	main.panel.open(k); await secs(.3); await snap("20_" + k)
	if k in ["shop", "smith"]:
		var cs := cells(main.panel, "stock")
		if not cs.is_empty(): await tap_node(cs[0]); await secs(.5); await snap("21_%s_사기" % k)
	main.panel.close()
func s_field() -> void:
	await to_field(); await secs(1.0)
	var ms := near_spawn(["zombie1", "cinder1", "cinder1", "quillrat1"], 2.0)
	for m in ms: m.aggro = false
	await secs(.3); G.act("atk"); await secs(.2); await snap("30_전투")
	G.travel(0, "start"); await secs(1.0)
func s_death() -> void:
	G.hurt(999999, 0); await secs(2.2); await snap("31_죽음")
	main.hud.dead_lost = -1; G.respawn(); await secs(1.0)
func s_title() -> void:
	var mn = main.menu
	G.save_game(); G.to_menu.emit(); mn.t = 5.0; await secs(1.0); await snap("40_시작화면")
	for p in ["chars", "diff", "create", "options"]:
		mn.sel_cls = "bar"; mn.show_page(p); await secs(.5); await snap("41_" + p)

func s_extra() -> void:
	var p = main.panel
	for it in ["gcr", "gfb", "gsg", "gpy", "skz"]: G.shared.gems[it] = 3
	for n in [1, 3, 5, 8, 14]: G.shared.runes["r%02d" % n] = n
	p.open("stash"); p.stash_tab = "gems"; p.render(); await secs(.3); await snap("50_보석")
	p.stash_tab = "runes"; p.render(); await secs(.3); await snap("51_룬"); p.stash_tab = "cons"; p.render(); await secs(.3); await snap("52_소모품"); p.stash_tab = "p"; p.close()
	p.inv_tab = "charm"; p.open("inv"); await secs(.3); await snap("53_참")
	p.inv_tab = "bag"; p.render(); await wait(3); var e := cells(p, "eq"); await tap_node(e[0]); await secs(.4); await snap("54_낀장비"); p._close_tip()
	var it := D.d2_item("bsd", 10, "normal"); it.sk = 2; it.so = []; it.socks = []; G.place(G.P.inv, G.INV.x, G.INV.y, it)
	for c in cells(p, "inv"):
		if c.it.has("d2") and c.it.d2.code == "r07": p._socket_menu(c.it); break
	await secs(.4); await snap("55_홈"); p.close()
	p.open("cfg"); await wait(3); await tap_node(find_label(p, "저장하고")); await secs(.4); await snap("56_확인창"); p.close()
	for t in [1, 2]: p.sel_tab = t; p.open("skills"); await secs(.3); await snap("57_기술%d" % t); p.close()
	G.P.sp = 0; G.merc.dead = true; p.open("merc"); await secs(.3); await snap("58_길동무구하기"); p.close()

## 정문에서 나가 길을 따라 걸으며 찍기 + 장면마다 옆에 서서 찍기
func s_walk() -> void:
	var mp: Dictionary = G.area.map; var F: Vector2 = mp.fire; var i := 0
	var at := func(p: Vector2) -> void:
		var q := p
		for r in range(0, 7):
			var ok := false
			for a in 12:
				var c := p + Vector2(cos(a * TAU / 12), sin(a * TAU / 12)) * r
				if G.free_at(c.x, c.y, .4): q = c; ok = true; break
			if ok: break
		G.pl.x = q.x; G.pl.y = q.y; G.cam = q; await secs(.5)
	for p in [F + Vector2(-3, 3), F + Vector2(-9, -4), F + Vector2(4, -10), F + Vector2(9, 9), F + Vector2(15, 1.8), F + Vector2(25, 1.8)]: i += 1; await at.call(p); await snap("60_마을%d" % i)
	print("UX 무게 노드 ", Performance.get_monitor(Performance.OBJECT_NODE_COUNT), " 그리기 ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " 그림메모리MB ", int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1e6), " 정적MB ", int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1e6))
	var tmg := Time.get_ticks_msec(); load("res://scripts/mapgen.gd").gen_act1(); print("UX 지도 만들기 ms ", Time.get_ticks_msec() - tmg)
	i = 0
	for k in range(38, mini(mp.path.size(), 330), 24): i += 1; await at.call(mp.path[k]); G.pl.life = G.P.st.maxLife; G.P.life = G.P.st.maxLife; await snap("61_길%02d" % i)
	print("UX 무게 필드 노드 ", Performance.get_monitor(Performance.OBJECT_NODE_COUNT), " 그리기 ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	i = 0
	for u in mp.scenes:
		if int(mp.zone[int(u[1]) * mp.W + int(u[0])]) != 2: continue
		i += 1; G.P.life = G.P.st.maxLife; await at.call(Vector2(u[0] + u[2] * .6, u[1] + u[2] * .6)); await snap("62_장면%02d" % i)

## 서리 평원·잊힌 묘역: 길과 장면마다
func s_cold() -> void:
	G.safe_gfx = false; G.cfg["safe"] = 0; G.travel(8, "start"); await gsecs(.3); G.travel(0, "start"); await gsecs(.5)      # 밝기·조명을 폰과 같게 다시 만듦
	var mp: Dictionary = G.area.map; var i := 0; var at := func(p: Vector2) -> void:
		var q := p
		for r in range(0, 7):
			var ok := false
			for a in 12:
				var c := p + Vector2(cos(a * TAU / 12), sin(a * TAU / 12)) * r
				if G.free_at(c.x, c.y, .4): q = c; ok = true; break
			if ok: break
		G.pl.x = q.x; G.pl.y = q.y; G.cam = q; G.P.life = G.P.st.maxLife; await gsecs(.6); G.P.life = G.P.st.maxLife
	var MG = load("res://scripts/mapgen.gd"); var bad := 0
	for q in 12:
		var c: Array = MG.gen_act1().crypts; if c.size() < 2: bad += 1
	print("UX 납골당 못 놓은 판 ", bad, "/12 · 이번 판 ", mp.crypts)
	var cnt := {}
	for m in G.area.mons: var z := int(mp.zone[int(m.y) * mp.W + int(m.x)]); cnt[[z, m.id]] = cnt.get([z, m.id], 0) + 1
	print("UX 몹 ", cnt)
	var ps := range(0, mp.path.size()).filter(func(k): return int(mp.zone[int(mp.path[k].y) * mp.W + int(mp.path[k].x)]) == 3); print("UX 서리길 ", ps.size())
	for k in range(0, ps.size(), maxi(1, ps.size() / 8)): i += 1; await at.call(mp.path[ps[k]]); await snap("65_길%02d" % i)
	for z in [3, 17]:
		i = 0
		for u in mp.scenes:
			if int(mp.zone[int(u[1]) * mp.W + int(u[0])]) != z: continue
			i += 1; await at.call(Vector2(u[0] + u[2] * .6, u[1] + u[2] * .6)); await snap("%s%02d" % ["66_장면" if z == 3 else "67_묘역", i])
	for sp in [[mp.path[ps[ps.size() / 2]], ["corruptrogue1", "cr_lancer1", "corruptrogue1", "cr_lancer1", "brute1"]], [mp.raven + Vector2(1, 2), ["skeleton1", "skeleton1", "zombie2", "skeleton1"]]]:
		await at.call(sp[0]); G.P.st.maxLife = 9000; G.P.life = 9000; i = 0
		for id in sp[1]:
			var a: float = i * TAU / sp[1].size() + .4; i += 1; var m: Dictionary = G.spawn_d2(G.area, id, 0, G.pl.x + cos(a) * 2.6, G.pl.y + sin(a) * 2.6, 9000, 3); m.aggro = true
			if not m in G.area.mons: G.area.mons.append(m)
		for q in 4: await gsecs(.45); G.P.life = 9000; await snap("69_싸움%d_%d" % [int(sp[0].x), q])
	for c in mp.crypts: await at.call(Vector2(c.x + .5, c.y + 2.5)); await snap("68_문%d" % c.x)

## 움직임 녹화용(--write-movie 와 같이): 마을에서 사람들이 걷는 모습 → 길에서 몬스터와 싸우는 모습
func s_motion() -> void:
	var mp: Dictionary = G.area.map; var F: Vector2 = mp.fire
	main.hud.visible = false
	G.pl.x = F.x - 1.0; G.pl.y = F.y + 2.0; G.cam = Vector2(G.pl.x, G.pl.y); await gsecs(.6)
	var c := 0
	for n in G.area.npcs:                                  # 다 같이 한 바퀴 (녹화용: 실제로는 쉬다 걷다 함)
		if not n.has("hx"): continue
		var ho: Vector2 = [Vector2(-5.2, 2.6), Vector2(3.6, -2.6), Vector2(-4.4, -2.2), Vector2(4.2, 2.2), Vector2(.4, 6.0), Vector2(-1, -4)][c % 6]; n.hx = F.x + ho.x; n.hy = F.y + ho.y; n.x = n.hx; n.y = n.hy; n.wait = 0.0; c += 1
	print("UX 녹화 마을 ", Engine.get_process_frames())
	for i in 14:
		for n in G.area.npcs:
			if n.has("hx") and Vector2(n.tx - n.x, n.ty - n.y).length() < .1: n.wait = 0.0
		await gsecs(.5)
	var q: Vector2 = mp.path[66]; G.pl.x = q.x; G.pl.y = q.y; G.cam = q
	for m in G.area.mons:
		if Vector2(m.x - q.x, m.y - q.y).length() < 16: m.dead = true; m.deadT = 119.0
	await gsecs(.8); G.P.st.maxLife = 9000; G.P.life = 9000; G.merc.hp = 9000
	print("UX 녹화 싸움 ", Engine.get_process_frames())
	var k := 0
	for id in ["zombie1", "cinder1", "quillrat1", "cinder1", "zombie1", "cinder1", "quillrat1"]:
		var a := k * TAU / 7; k += 1
		var m: Dictionary = G.spawn_d2(G.area, id, 0, q.x + cos(a) * 5.5, q.y + sin(a) * 5.5, 9000, 2); m.aggro = true; m.hp = 26.0; m.maxhp = 26.0
		if not m in G.area.mons: G.area.mons.append(m)
	await gsecs(3.4)
	key(KEY_SPACE, true); await gsecs(9.0); key(KEY_SPACE, false)
	await gsecs(1.0); print("UX 녹화 끝 ", Engine.get_process_frames())

## 12/27 고친 것 확인: 물약 줍기, 지구력, 룬 양, 상자 빛, 그림자
func s_fix1() -> void:
	var mp: Dictionary = G.area.map; var P: Dictionary = G.P
	var ch := {}; for o in G.area.objs: ch[o.k] = int(ch.get(o.k, 0)) + 1
	print("UX 물건 수 ", ch)
	for id in ["zombie1", "cinder1", "quillrat1"]:
		var c := {"룬": 0, "물약": 0, "합": 0}
		for i in 4000:
			for d in DB.kill_drops(id, 0, 2, 0, 0, 1):
				c["합"] += 1
				if DB.is_type(d.code, "rune"): c["룬"] += 1
				elif G.is_pot(d.code): c["물약"] += 1
		print("UX 드랍 4000마리 ", id, " ", c)
	var q: Vector2 = mp.path[66]; G.pl.x = q.x; G.pl.y = q.y; G.cam = q
	for m in G.area.mons:
		if Vector2(m.x - q.x, m.y - q.y).length() < 16: m.dead = true; m.deadT = 119.0
	P.belt = [["hp1"], ["hp1"], ["hp1"], ["hp1"]]; P.inv = P.inv.filter(func(i): return not (i.has("d2") and G.is_pot(str(i.d2.code))))
	for c in ["mp1", "mp1", "rvs", "vps", "yps", "hp1"]: G.area.loot.append({"kind": "pot", "code": c, "x": q.x + .2, "y": q.y})
	await gsecs(1.0)
	print("UX 물약 벨트 ", P.belt, " 가방 ", G.P.inv.filter(func(i): return i.has("d2") and G.is_pot(str(i.d2.code))).map(func(i): return i.d2.code), " 남은것 ", G.area.loot.filter(func(l): return l.kind == "pot" and Vector2(l.x - q.x, l.y - q.y).length() < 1).size())
	P.life = 5.0; P.mana = 0.0; var mi: int = 3
	for i in 4: if P.belt[i].size() and str(P.belt[i][0]).begins_with("mp"): mi = i
	G.use_belt(mi); print("UX 마나 마신 뒤 ", P.belt)
	# 지구력: 끝까지 뛰게 해서 뛰기·지침 속도 비교
	for ph in ["뛰기", "지침"]:
		if ph == "지침": P.sta = 0.0
		G.pl.x = q.x; G.pl.y = q.y; var last := Vector2(G.pl.x, G.pl.y); var dist := 0.0; var t0: float = G.time
		key(KEY_D, true)
		for i in 24:
			if i == 12: key(KEY_D, false); key(KEY_A, true)
			await main.get_tree().process_frame
			dist += Vector2(G.pl.x, G.pl.y).distance_to(last); last = Vector2(G.pl.x, G.pl.y)
			if ph == "지침" and i == 20: await snap("70_지침")
		key(KEY_A, false)
		print("UX 속도 ", ph, " ", snappedf(dist / maxf(.01, G.time - t0), .01), " 지침=", G.pl.get("tired", false), " 지구력 ", snappedf(P.sta, .1), "/", P.st.maxSta)
	G.pl.x = q.x; G.pl.y = q.y
	for a in [["chest", -3.2, .6], ["gchest", -.6, -2.8], ["crate", 2.6, -1.4], ["barrel", 1.4, 2.4], ["chest", -1.2, 3.2]]:
		G.area.objs.append({"k": a[0], "x": q.x + a[1], "y": q.y + a[2], "used": a[2] == 3.2})
	G.spawn_d2(G.area, "zombie1", 0, q.x + 3.4, q.y + 1.2, 9001, 2); P.life = P.st.maxLife
	await gsecs(1.2); await snap("71_상자빛")
	G.area = G.area

## 속도·난이도 재기: G.tick 을 직접 돌려 화면 프레임과 무관하게 잰다. 같은 조건의 주인공(시작 장비+레벨)으로 구역 순서대로
func s_bal() -> void:
	var mp: Dictionary = G.area.map; var P: Dictionary = G.P; var q: Vector2 = mp.path[66]
	main.set_process(false); G.merc = {}
	for zl in [[2, 1], [8, 2], [3, 3], [9, 4], [17, 4], [4, 5], [10, 6], [5, 7], [6, 9], [26, 11], [29, 13], [34, 15]]:
		P.lvl = zl[1]; P.base = {"str": 30 + zl[1], "dex": 20 + zl[1], "vit": 25 + zl[1] * 3, "ene": 10}; P.eq = {"weapon": D.from_d2(DB.make_item("hax" if zl[1] < 5 else ("axe" if zl[1] < 9 else "2ax"), 3)), "armor": D.from_d2(DB.make_item("qui" if zl[1] < 5 else "stu", 5))}
		P.sk = {}; G.pl.buffs = {}; P.shr = null; G.recalc()
		var row: Dictionary = DB.row("levels", "Id", zl[0]); var ids := []
		for i in range(1, 11): if row.get("mon%d" % i, "") != "": ids.append(str(row["mon%d" % i]))
		for fps in ([60.0, 10.0] if zl[0] == 2 else [60.0]):
			for id in ids:
				if id.begins_with("crownest"): continue
				var hp := 0.0; var loss := 0.0; var t := 0.0; var n := 0; var vv := 0.0; var arr := 0.0; var ttk := 0.0
				for rep in 8:
					G.area.mons.clear(); G.area.proj.clear(); G.hitstop = 0.0; G.pl.stag = 0.0
					var m: Dictionary = G.spawn_d2(G.area, id, 0, q.x + 4.0, q.y, 9100, zl[0]); m.aggro = true; hp += m.maxhp / 8.0; m.atkT = 0.0
					ttk += ceilf(m.maxhp / ((P.st.dmin + P.st.dmax) / 2.0)) / D.hit_chance(P.st.ar, m.def, P.lvl, m.lvl) * P.st.aspd / 8.0
					var u := 0.0; var sw := 0.0; var got := -1.0
					while u < 20.0:
						G.pl.x = q.x; G.pl.y = q.y; P.life = P.st.maxLife; G.pl.dead = false
						if G.has_method("tick"): G.call("tick", 1.0 / fps)
						else: G.update(minf(1.0 / fps, .05))
						u += 1.0 / fps
						loss += P.st.maxLife - P.life
						if m.swing > 0 and sw <= 0: n += 1; if got < 0: got = u
						sw = m.swing
						for p in G.area.proj: vv = Vector2(p.vx, p.vy).length()
					t += 20.0; arr += (got if got > 0 else 20.0) / 8.0
				print("UX BAL z%d L%d %d %s 첫공격 %.1f 간격 %.2f 발사체 %.1f 초당피해%% %.1f 처치 %.1f" % [zl[0], zl[1], fps, id, arr, t / maxf(1, n), vv, loss / t / P.st.maxLife * 100.0, ttk])
		print("UX BAL 주인공 L%d 공격 %.2f 피해 %d~%d 생명 %d" % [P.lvl, P.st.aspd, P.st.dmin, P.st.dmax, P.st.maxLife])
	main.set_process(true)

## 무게 재기: 필드와 던전에서 게임 계산·화면 준비 시간(CPU)
func s_perf() -> void:
	for w in ["필드", "굴", "언덕", "숲", "불마을", "얼음굴"]:
		if w not in ["필드", "굴"]:
			G.travel({"언덕": 4, "숲": 5, "불마을": 38, "얼음굴": 9}[w], "start"); await gsecs(.5)
			if G.area.map.has("path"): var q2: Vector2 = G.area.map.path[60]; G.pl.x = q2.x; G.pl.y = q2.y
			await gsecs(1.0)
		elif w == "굴": G.travel(8, "start"); await gsecs(1.0)
		else: var q: Vector2 = G.area.map.path[66]; G.pl.x = q.x; G.pl.y = q.y; await gsecs(1.0)
		for r in 2:
			var a := Time.get_ticks_usec()
			for i in 60: G.tick(.016)
			var b := Time.get_ticks_usec()
			for i in 60: main.world.sync_dynamic()
			var c := Time.get_ticks_usec(); var pr := 0.0
			for i in 12: await main.get_tree().process_frame; pr += Performance.get_monitor(Performance.TIME_PROCESS) / 12.0
			print("UX PERF ", w, " 게임계산 ", (b - a) / 60, "us 화면준비 ", (c - b) / 60, "us 프레임전체CPU ", snappedf(pr * 1000, .1), "ms 노드 ", Performance.get_monitor(Performance.OBJECT_NODE_COUNT), " 그리기 ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " 몹 ", G.area.mons.size(), " 빛 ", main.get_tree().root.find_children("*", "PointLight2D", true, false).filter(func(l): return l.is_visible_in_tree() and l.enabled).size())

func s_set1() -> void:
	G.cfg["fps"] = 1; var q: Vector2 = G.area.map.path[66]; G.pl.x = q.x; G.pl.y = q.y; G.cam = q; await gsecs(1.2); await snap("80_필드_프레임표시")
	var mn = main.menu; mn.visible = true; mn.show_page("options"); await secs(.6); await snap("81_설정"); mn.visible = false; G.cfg["fps"] = 0; G.save_cfg()

## 첫 던전(악의 소굴) 둘러보기
func s_den() -> void:
	G.safe_gfx = false; G.cfg["safe"] = 0
	var MG = load("res://scripts/mapgen.gd"); var bad := 0; var sc := 0
	for i in 60:                                          # 장면이 길을 막지 않나: 입구에서 못 가는 바닥 세기
		var q: Dictionary = MG.gen_den(); var d: PackedInt32Array = MG.bfs(q.t, q.W, q.H, int(q.start.x), int(q.start.y)); var n := 0
		for z in q.t.size(): if q.t[z] != 0 and d[z] < 0: n += 1
		if n > 6 or d[int(q.entr.y) * q.W + int(q.entr.x)] < 0: bad += 1; print("UX 굴 막힘 ", n)
		sc += q.px.size()
	print("UX 굴 60번 막힘 ", bad, " 평균 소품칸 ", sc / 60)
	G.travel(8, "start"); await gsecs(1.2); await snap("90_굴_입구")
	var mp: Dictionary = G.area.map; print("UX 굴 ", mp.W, "x", mp.H, " 키 ", mp.keys(), " 몹 ", G.area.mons.size())
	var c := {}; for m in G.area.mons: c[m.id if m.has("id") else m.t.n] = int(c.get(m.id if m.has("id") else m.t.n, 0)) + 1
	print("UX 굴 몹 ", c); var oc := {}; for o in G.area.objs: oc[o.k] = int(oc.get(o.k, 0)) + 1
	print("UX 굴 물건 ", oc)
	main.hud.visible = true
	var fl := []
	for y in range(2, mp.H - 2):
		for x in range(2, mp.W - 2):
			if mp.t[y * mp.W + x] != 0 and x % 9 == 4 and y % 9 == 4: fl.append(Vector2(x + .5, y + .5))
	print("UX 굴 바닥점 ", fl.size())
	var sl := []                                          # 장면 가운데마다
	for q in mp.yards: if q[2] >= 2.2 and sl.all(func(o): return o.distance_to(Vector2(q[0], q[1])) > 5): sl.append(Vector2(q[0], q[1]))
	print("UX 굴 장면 ", sl.size())
	for i in sl.size():
		var p: Vector2 = sl[i] + Vector2(1.2, 1.2)
		for z in 20:
			if G.free_at(p.x, p.y, .35): break
			p += Vector2(.4, .2)
		G.pl.x = p.x; G.pl.y = p.y; G.cam = p; G.P.life = G.P.st.maxLife; await gsecs(.7); G.P.life = G.P.st.maxLife; await snap("92_장면%02d" % i)
	for i in 10:
		var p: Vector2 = fl[i * fl.size() / 10]; G.pl.x = p.x; G.pl.y = p.y; G.cam = p; G.P.life = G.P.st.maxLife
		await gsecs(.7); G.P.life = G.P.st.maxLife; await snap("91_굴%02d" % i)

## 언덕·숲·늪·고개·불타는 마을·굴 네 갈래 둘러보기 (--only=lands / lands:4 처럼 한 곳만)
func s_lands() -> void:
	if OS.get_environment("DIFF") != "": G.P.diff = int(OS.get_environment("DIFF")); G.P.dmax = G.P.diff
	G.safe_gfx = false; G.cfg["safe"] = 0; var MG = load("res://scripts/mapgen.gd"); var env := OS.get_environment("LAND"); var only := env.split(",") if env != "" else PackedStringArray()
	if OS.get_environment("CHK") != "":
		for k in (["stony", "wood", "burning", "9", "13", "10", "14", "11", "15", "12", "16"] if only.is_empty() else Array(only)):
			var bad := 0; var t0 := Time.get_ticks_msec(); var mn := 99999; var nl := 0; var N := int(OS.get_environment("CHK"))
			for q in N:
				var id := int(k); var D4 := [143, 146, 147, 149, 151, 153, 154, 157, 160, 161, 173, 175, 176, 179, 181, 184, 186, 187, 190, 191]; var mp: Dictionary = MG.gen_act5a() if k == "act5a" else MG.gen_act5b() if k == "act5b" else MG.gen_act5c() if k == "act5c" else MG.gen_hearthhall(192) if k == "192" else MG.gen_act4a() if k == "act4a" else MG.gen_act4b() if k == "act4b" else MG.gen_act4c() if k == "act4c" else MG.gen_hearthhall() if k == "162" else MG.gen_cave2(140, 110, 9, id) if id in [149, 150, 157, 158, 173, 174, 179, 180, 184, 185] else MG.gen_hall(id in D4 or id in [144, 182], id, id in D4) if id >= 103 else MG.gen_stony() if k == "stony" else MG.gen_act2a() if k == "act2a" else MG.gen_act2b() if k == "act2b" else MG.gen_act3a() if k == "act3a" else MG.gen_act3b() if k == "act3b" else MG.gen_act3c() if k == "act3c" else MG.gen_act2c() if k == "46" else MG.gen_library() if k == "74" else MG.gen_kinghall() if k == "73" else MG.gen_faithhall() if k == "102" else MG.gen_cave2(66 if id == 90 else 140, 56 if id == 90 else 110, 3 if id == 90 else 9, id) if id in [84, 85, 86, 87, 90] else MG.gen_hall(id in [88, 89, 92, 100, 101], id, id in [88, 89, 92, 100]) if id >= 88 else MG.gen_hall(false, id, false) if id >= 66 else (MG.gen_wood() if k == "wood" else (MG.gen_burning() if k == "burning" else MG.gen_cloister() if k == "cloister" else MG.gen_hall(not id in [25, 32, 33, 37], id, id in [47, 48, 51, 52, 53, 55, 56, 57, 58] if id > 40 else not id in [18, 19, 25, 37]) if id > 17 and id != 39 and not id in [62, 63, 64] else MG.gen_cave2(140 if id < 13 or id >= 39 else 66, 110 if id < 13 or id >= 39 else 56, 9 if id < 13 or id >= 39 else 3, id)))
				var d: PackedInt32Array = MG.bfs(mp.t, mp.W, mp.H, int(mp.start.x), int(mp.start.y)); var pts := []; var fl := 0
				for z in mp.t: if z != 0: fl += 1
				mn = mini(mn, fl)
				for l in mp.get("links", []): pts.append(Vector2(l.x, l.y))
				for w in mp.get("wps", {}).values(): pts.append(w + Vector2(0, 1.4))
				for sp in mp.get("spots", {}).values(): pts.append(sp + Vector2(0, 2))
				for sp in ["stairs", "entr", "out_at", "portal_back"]: if mp.get(sp) is Vector2 and not (sp == "stairs" and id in [39, 64, 73, 74] or (sp == "stairs" and id >= 54 and not id in [86, 87, 88, 89, 92, 100, 101] and not id in D4)): pts.append(mp[sp])
				if mp.has("far") and (id < 18 or id == 39): pts.append(Vector2(mp.far.cx, mp.far.cy + 2))
				var lost := 0; for z in mp.t.size(): if mp.t[z] != 0 and d[z] < 0: lost += 1
				if lost > 3: pts.append(Vector2(1, 1)); print("UX 닿지 않는 바닥 ", k, " ", lost)
				var b := []
				for p in pts:
					var ok := false
					for v in [Vector2(0, 0), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 1)]: if d[int(p.y + v.y) * mp.W + int(p.x + v.x)] >= 0: ok = true
					if not ok: b.append(p)
				nl += pts.size()
				if not b.is_empty(): bad += 1; print("UX 못 가는 곳 ", k, b)
			print("UX 판 ", k, " ", N, "번 막힘 ", bad, " 확인한 자리 ", nl, " 가장 좁은 판 바닥 ", mn, " 한 판 ", (Time.get_ticks_msec() - t0) / N, "ms")
		return
	for f in ([4, 5, 38, 9, 13, 10, 11, 12] if only.is_empty() else Array(only).map(func(z): return int(z))):
		if not only.is_empty() and not str(f) in only: continue
		G.travel(f, "start"); main.hud.visible = true; await gsecs(1.0); await snap("a%02d_00시작" % f)
		var mp: Dictionary = G.area.map; var c := {}; for m in G.area.mons: c[m.id] = int(c.get(m.id, 0)) + 1
		print("UX 땅 ", f, " ", mp.W, "x", mp.H, " 몹 ", c, " 문 ", mp.links.map(func(l): return [l.to, int(l.x), int(l.y)]))
		var L: Array = mp.get("scenes", []).duplicate(); var i := 0
		if L.is_empty(): for q in mp.yards: if q[2] >= 2.4 and L.all(func(o): return Vector2(o[0], o[1]).distance_to(Vector2(q[0], q[1])) > 5): L.append([q[0], q[1], q[2]])
		if OS.get_environment("DOOR") != "": L = mp.links.map(func(l): return [l.x + 1.5, l.y + 2.0, 0.0])
		elif OS.get_environment("PTS") != "": L = Array(OS.get_environment("PTS").split(";")).map(func(q): return [float(q.split("/")[0]), float(q.split("/")[1]), 0.0])
		elif mp.has("path"): for k in range(12, mp.path.size() - 6, maxi(20, mp.path.size() / 7)): L.push_front([mp.path[k].x, mp.path[k].y, 0.0])
		var L2 := []
		for k in mini(24, L.size()): L2.append(L[k * L.size() / mini(24, L.size())])
		L = L2; main.hud.visible = false
		for u in L:
			i += 1; var p := Vector2(u[0], u[1] + u[2] * .35)
			for r in range(0, 9):
				var ok := false
				for a in 12:
					var q := p + Vector2(cos(a * TAU / 12 + .8), sin(a * TAU / 12 + .8)) * r * .7
					if G.free_at(q.x, q.y, .4): p = q; ok = true; break
				if ok: break
			G.P.st.maxLife = 9000; G.P.life = 9000; G.pl.x = p.x; G.pl.y = p.y; G.cam = p; await gsecs(.55); G.P.life = 9000; await snap("a%02d_%02d" % [f, i])

## 모래항구 사하르 한 바퀴
func s_port() -> void:
	G.safe_gfx = false; G.cfg["safe"] = 0; var a3 := OS.get_environment("LAND") == "3"; var a4 := OS.get_environment("LAND") == "4"; G.P.act = 5 if OS.get_environment("LAND") == "5" else 4 if a4 else 3 if a3 else 2; G.P.q.keeper = 3; G.travel(164 if OS.get_environment("LAND") == "5" else 103 if a4 else 75 if a3 else 40, "start"); await gsecs(1.0); await snap("p00")
	main.hud.visible = false; var F: Vector2 = G.area.map.fire; var z0 = G.cfg.get("zoom", 11); var i := 0
	for q in [[1, 1], [0, 0], [-12, -12], [12, -12], [12, 12], [-10, 14], [4, 25]]:
		i += 1; var p := F + Vector2(q[0], q[1] + 3); G.cfg["zoom"] = -10 if i == 1 else -14; G.pl.x = p.x; G.pl.y = p.y; G.cam = p; await gsecs(1.0); await snap("q%02d" % i)
	G.cfg["zoom"] = z0
	for q in [[-11, -11], [1.5, -14], [15, -14], [-14, -4], [-14, 8], [-6, 4], [9, -4], [20.5, .5], [26, .5], [10, 12], [16.5, 13], [-9, 14], [-9, 22], [2, 22], [7.8, 27], [15, 20]]:
		i += 1; var p := F + Vector2(q[0], q[1]); G.pl.x = p.x; G.pl.y = p.y; G.cam = p; await gsecs(.7); await snap("r%02d" % i)

## 2막 임무를 처음부터 끝까지 실제 흐름대로
func s_act2q() -> void:
	G.safe_gfx = false; G.cfg["safe"] = 0; var P: Dictionary = G.P; P.act = 2; P.q.boss = 3; P.cube = 0; P.qf = {}
	for k in ["embalmer", "hstaff", "sun", "arcane", "summoner", "tombs"]: P.q[k] = 0
	P.st.maxLife = 90000; P.life = 90000; main.hud.visible = true
	var at := func(k): return G.area.objs.filter(func(o): return o.k == k)
	var say := func(t): print("UX2 ", t, " | q ", [P.q.embalmer, P.q.hstaff, P.q.sun, P.q.arcane, P.q.summoner, P.q.tombs], " qf ", P.qf)
	var go := func(p: Vector2): G.pl.x = p.x; G.pl.y = p.y; G.cam = p
	G.travel(40, "start"); await gsecs(.4)
	for k in ["smith2", "magic", "water"]: G.claim_quests(k)
	say.call("마을에서 말 걸기"); var dl = G.area.map.links.filter(func(l): return l.to == 51)[0]; go.call(Vector2(dl.x, dl.y + .5)); await gsecs(.4); print("UX2 왕궁 문 이름표 ", G.ctx_act.get("label", "") if G.ctx_act != null else "없음"); G.interact(); print("UX2 잠김 ", G.area.floor == 40); await gsecs(.4); await snap("k01_왕궁문잠김")
	G.travel(43, "wp", 44); await gsecs(2.4); say.call("묻힌 도시"); await snap("k02_해꺼짐")
	G.travel(61, "start"); for m in G.area.mons.filter(func(m): return str(m.get("su", "")) == "허물 벗는 사제"): G.kill(m)
	G.use_obj(at.call("eyealtar")[0]); say.call("신전"); go.call(Vector2(at.call("eyealtar")[0].x + 1, at.call("eyealtar")[0].y + 2)); G.area.mons.clear(); await gsecs(1.0); await snap("k03_눈돌")
	G.travel(64, "start"); G.use_obj(at.call("shaftbox")[0]); var sb = at.call("shaftbox")[0]; go.call(Vector2(sb.x, sb.y + 2)); G.area.mons.clear(); await gsecs(1.0); await snap("k04_자루"); say.call("굴")
	G.travel(40, "start"); G.claim_quests("smith2"); say.call("하산(솥 없음)"); P.cube = 1; G.claim_quests("smith2"); G.claim_quests("magic"); G.claim_quests("water"); say.call("하산·마딘·나딤")
	go.call(Vector2(dl.x, dl.y + .5)); await gsecs(.4); G.interact(); print("UX2 왕궁 들어감 ", G.area.floor); await gsecs(1.0); await snap("k05_왕궁")
	for f in [52, 53, 54]: G.travel(f, "start")
	var pl4 = G.area.map.links.filter(func(l): return l.to == 74)[0]; G.area.mons.clear(); go.call(Vector2(pl4.x + 1, pl4.y + 1.6)); await gsecs(1.0); await snap("k06_서고문"); G.interact(); await gsecs(1.2); print("UX2 서고 ", G.area.floor); await snap("k07_서고"); say.call("서고 도착")
	G.use_obj(at.call("qbook")[0]); print("UX2 책 잠김 ", not int(P.qf.get("book", 0))); for m in G.area.mons.filter(func(m): return str(m.get("su", "")) == "Summoner"): G.kill(m)
	G.use_obj(at.call("qbook")[0]); G.area.mons.clear(); go.call(Vector2(at.call("qbook")[0].x + 2, at.call("qbook")[0].y + 3)); await gsecs(1.0); await snap("k08_책"); say.call("책"); main.panel.open("quest"); main.panel.sel_quest = 5; main.panel.render(); await gsecs(.3); await snap("k09_임무창"); main.panel.sel_quest = 1; main.panel.render(); await gsecs(.2); await snap("k10_임무창"); main.panel.close()
	G.travel(46, "link", 74); await gsecs(1.0); await snap("k11_골짜기"); var ti: int = G.tomb_id(); G.area.mons.clear()
	for l in G.area.map.links.filter(func(l): return l.to >= 66 and l.to <= 72): go.call(Vector2(l.x + .5, l.y + 2.5)); await gsecs(.5); await snap("k12_문%d" % l.to)
	G.travel(ti, "start"); G.use_obj(at.call("keystone")[0]); G.area.mons.clear(); go.call(Vector2(at.call("keystone")[0].x + 2, at.call("keystone")[0].y + 2)); await gsecs(1.0); await snap("k13_열쇠자리"); say.call("열쇠대"); G.travel(73, "link", ti); await gsecs(.8); await snap("k14_왕의방"); var kg = G.area.mons.filter(func(m): return str(m.get("su", "")) == "Maw")
	print("UX2 왕 ", kg.size(), " 생명 ", kg[0].hp if kg.size() else 0, " 돌아가는 문 ", G.area.map.links.map(func(l): return l.to)); go.call(Vector2(kg[0].x - 4, kg[0].y + 3)); kg[0].aggro = true
	for q in 6: await gsecs(.6); P.life = 90000; await snap("k15_왕%d" % q)
	G.kill(kg[0]); await gsecs(.8); await snap("k16_왕쓰러짐"); G.travel(ti, "link", 73); print("UX2 무덤으로 ", G.area.floor); G.travel(40, "start"); G.claim_quests("water"); say.call("끝"); G.travel(74, "wp", 74); print("UX2 화로 74 ", G.area.floor, " 책 다시 ", at.call("qbook")[0].used, " 문 ", G.area.map.links.map(func(l): return l.to))

## 새 몬스터 줄 세우기(네 방향) + 싸움
func s_mobs() -> void:
	G.safe_gfx = false; G.cfg["safe"] = 0; var i := 0
	for set_ in [[164, ["sleeper1", "icewolf1", "icicle1", "owl1"]], [167, ["yeti1", "iceworm1", "stag1", "wisp1"]], [170, ["golem1", "haesol", "nuri", "garam"]], [170, ["oven", "golem2", "yeti2", "stag3"]]] if OS.get_environment("LAND") == "act5" else [[103, ["vilechild1", "vilemother1", "fingermage1", "doomknight1"]], [140, ["glass1", "regurgitator1", "convict1", "megademon1"]], [107, ["seohan", "judge", "forgeman", "mujin"]]] if OS.get_environment("LAND") == "act4" else [[75, ["mosquito1", "thornhulk1", "dollblow2", "dollshaman2"]], [78, ["frogdemon1", "zealot1", "cantor1", "willowisp1"]]] if OS.get_environment("LAND") == "act3" else [[40, ["sandleaper1", "pantherwoman1", "slinger5", "vulture2"]], [43, ["sandmaggot1", "swarm1", "scarab2", "sandraider2"]], [43, ["clawviper2", "clawviper3", "mummy3", "unraveler2"]]] if OS.get_environment("LAND") == "act2" else [[4, ["cr_archer1", "goatman1", "foulcrow1", "skeleton1"]], [5, ["sk_archer1", "goatman2", "cr_archer2", "skmage_fire1"]], [38, ["mayor", "bighead3", "wraith1", "goatman3"]], [27, ["vampire5", "doll1", "arach1", "zombie3"]]]:
		G.travel(set_[0], "start"); main.hud.visible = false; var mp: Dictionary = G.area.map; var p: Vector2 = mp.path[mini(30, mp.path.size() - 1)]; G.area.mons.clear(); G.pl.x = p.x; G.pl.y = p.y; G.cam = p; await gsecs(.6)
		G.P.st.maxLife = 9000; G.P.life = 9000; var L := []; i = 0
		for id in set_[1]:
			for k in 4:
				var o := Vector2(-3.6 + i * 1.9, 3.6 - i * 1.9) + Vector2(-2.2 + k * 1.3, -2.2 + k * 1.3) - Vector2(1.2, 1.2); var m: Dictionary = G.spawn_d2(G.area, id, 0, p.x + o.x, p.y + o.y, 9000 + i, 4); m.fx = [0, -1, 0, 1][k]; m.fy = [1, 0, -1, 0][k]; L.append(m); G.area.mons.append(m) if not m in G.area.mons else null
			i += 1
		await gsecs(.05); await snap("m%02d%s_줄" % [set_[0], set_[1][0]])
		for m in L: m.aggro = true
		for q in 5: await gsecs(.5); G.P.life = 9000; await snap("m%02d%s_싸움%d" % [set_[0], set_[1][0], q])

## 퀘스트 자리와 문 앞: 실제로 눌러서 되는지까지
func s_qspots() -> void:
	G.safe_gfx = false; G.cfg["safe"] = 0; G.P.q.keeper = 1; G.P.qf = {"scroll": 1, "decoded": 1}
	var pick := OS.get_environment("LAND")
	if pick != "":                                          # 우두머리 방
		for f in ([74, 73] if pick == "boss3" else [49, 60, 61, 64, 65] if pick == "boss2" else [25, 28, 37]):
			G.travel(f, "start"); var b = G.area.mons.filter(func(m): return m.rank >= 2 and (m.type == "boss" or str(m.get("su", "")) != "")); if b.is_empty(): print("UX 우두머리 없음 ", f); continue
			b = b[0]; G.P.st.maxLife = 90000; G.P.life = 90000; var p := Vector2(b.x + 1.6, b.y + 1.6)
			for r in 20: if G.free_at(p.x, p.y, .4): break; p += Vector2(randf_range(-.6, .6), randf_range(-.4, .6))
			G.pl.x = p.x; G.pl.y = p.y; G.cam = p; main.hud.visible = true; print("UX 우두머리 ", f, " ", b.name, " ", b.hp)
			for q in 3: await gsecs(.5); G.P.life = 90000; await snap("b_%d_%d" % [f, q])
		return
	for q in [[4, "cairn", "굴뚝돌_자리"], [5, "tree", "고목"], [38, "cage", "우리"], [38, "mayor", "이장네"]]:
		G.travel(q[0], "start"); var c: Vector2 = G.area.map.spots[q[1]]; G.area.mons = G.area.mons.filter(func(m): return Vector2(m.x, m.y).distance_to(c) < 7 and q[1] == "mayor"); var p := c + Vector2(.6, 3.4)
		for r in 12: if G.free_at(p.x, p.y, .4): break; p += Vector2(.3, .3)
		G.P.st.maxLife = 9000; G.P.life = 9000; G.pl.x = p.x; G.pl.y = p.y; G.cam = p; main.hud.visible = true; await gsecs(1.6); await snap("q_" + q[2])
		if q[1] == "cairn":
			for o in G.area.objs.filter(func(o): return o.k == "cairn"): G.use_obj(o)
			await gsecs(1.0); await snap("q_불문열림"); print("UX 불문 ", G.area.map.links.any(func(l): return l.to == 38))
		if q[1] == "tree":
			var best := 99.0; var o = G.area.objs.filter(func(o): return o.k == "tree")[0]
			for a in 60: for r in 30: var z := Vector2(o.x + cos(a * .105) * r * .1, o.y + sin(a * .105) * r * .1); if G.free_at(z.x, z.y, G.pl.r): best = minf(best, r * .1)
			print("UX 고목까지 가장 가까이 ", best)
	for f in [4, 5, 10]:
		G.travel(f, "start")
		for l in G.area.map.links:
			G.travel(f, "link", l.to); G.area.mons.clear(); G.cam = Vector2(G.pl.x, G.pl.y); await gsecs(1.2); await snap("q_문_%d_%d" % [f, l.to]); print("UX 문 앞 거리 ", f, ">", l.to, " ", snappedf(Vector2(l.x - G.pl.x, l.y - G.pl.y).length(), .1))

func s_story() -> void:
	var st := preload("res://scripts/pxstory.gd").new(); main.hud.visible = false; main.menu.visible = true; main.menu.add_child(st)
	for k in 4: st.i = k; st.t = 2.4; await secs(.4); await snap("st_%d" % k)
	st.t = 9.5; var ok := [false]; st.done.connect(func(): ok[0] = true); await secs(.3); print("UX 이야기 끝남 ", ok[0]); st.queue_free()

## 쇠 먹는 돼지: 먹이고 키워서 굴이 열리고, 들어갔다 나오고, 저장·2막까지
func s_pig() -> void:
	G.safe_gfx = false; G.cfg["safe"] = 0; G.P.erase("pig"); G.travel(0, "start"); await gsecs(.5); G.travel(8, "start"); G.areas.clear(); G.travel(0, "start"); main.hud.visible = true
	var pg = func(): return G.area.npcs.filter(func(n): return n.k == "pig")[0]
	var near = func(): var n = pg.call(); G.pl.x = n.x + 1.0; G.pl.y = n.y + 1.0; G.cam = Vector2(n.x, n.y)
	near.call(); await gsecs(.8); await snap("p0_새끼"); print("UX 말 걸기 ", G.ctx_act.label if G.ctx_act != null else "없음")
	G.P.inv.clear(); var fill = func(q: String, n: int):
		for i in n: var it: Dictionary = G.D_item(q) if G.has_method("D_item") else D.d2_item(["hax", "buc", "cap", "lea", "ssd", "rin", "dgr", "lgl"][i % 8], 12, q); G.place(G.P.inv, G.INV.x, G.INV.y, it)
	fill.call("normal", 9); G.P.inv.append({}) if false else null
	main.panel.open("pig"); await secs(.4); await snap("p1_창"); var n0: int = G.P.inv.size(); main.panel._feed(main.panel._junk()); await secs(.3); await snap("p2_먹임"); print("UX 먹기 전 ", n0, " 뒤 ", G.P.inv.size(), " 돼지 ", G.P.pig)
	G.P.inv.clear(); var rr: Dictionary = D.roll_item(12, 50.0, 2); G.place(G.P.inv, G.INV.x, G.INV.y, rr); print("UX 희귀 r ", rr.r, " ", rr.d2.q); main.panel._feed(G.P.inv.duplicate()); await secs(.3); await snap("p3_귀한물건"); print("UX 희귀는 물어봄(그대로여야) ", G.P.inv.size()); main.panel.close(); await gsecs(.4); await snap("p4_뱉음")
	for st in [32, 101]:
		G.P.pig.fed = st - 2; near.call(); G.P.inv.clear(); fill.call("normal", 6); G.pig_feed(G.P.inv.duplicate()); await gsecs(.5); await snap("p5_자람%d" % G.pig_stage())
		G.pl.x -= 5; G.cam = Vector2(G.pl.x, G.pl.y)
		for k in 3: await gsecs(.4); G.cam = Vector2(G.pl.x, G.pl.y); await snap("p6_따라옴%d_%d" % [G.pig_stage(), k])
	main.panel.open("pig"); await secs(.4); await snap("p7_다자람"); main.panel.close()
	var b: Vector2 = G.area.map.burrow; G.pl.x = b.x + .3; G.pl.y = b.y + 1.6; G.cam = b; await gsecs(1.0); await snap("p8_굴"); print("UX 굴 앞 ", G.ctx_act.label if G.ctx_act != null else "없음", " 자리 ", b - G.TOWN_FIRE)
	G.use_ctx() if G.has_method("use_ctx") else G.travel(39, "link", 0); await gsecs(1.0); await snap("p9_쇠무덤"); print("UX 지금 ", G.area.name, " / ", G.area.sub, " 몹 ", G.area.mons.size())
	var c := {}; for m in G.area.mons: c[m.id + ("*" if m.rank == 2 else "")] = int(c.get(m.id + ("*" if m.rank == 2 else ""), 0)) + 1
	print("UX 몹 ", c); G.P.st.maxLife = 90000; G.P.life = 90000; var i := 0; main.hud.visible = false
	for u in G.area.map.yards.filter(func(y): return y[2] >= 4.0):
		i += 1
		if i > 11: break
		var p := Vector2(u[0], u[1] + 1.5)
		for r in 30: if G.free_at(p.x, p.y, .4): break; p += Vector2(randf_range(-.7, .7), randf_range(-.4, .7))
		G.pl.x = p.x; G.pl.y = p.y; G.cam = p; await gsecs(.6); G.P.life = 90000; await snap("pa_%02d" % i)
	var ts := 0; for k in 60: var t1 := Time.get_ticks_usec(); G.update(1.0 / 60) if G.has_method("update") else null; ts += Time.get_ticks_usec() - t1
	print("UX 한 장 계산 ", ts / 60, "us"); var bs = G.area.mons.filter(func(m): return str(m.get("su", "")) == "쇠산 어미")
	if not bs.is_empty(): G.pl.x = bs[0].x + 1.6; G.pl.y = bs[0].y + 1.6; G.cam = Vector2(G.pl.x, G.pl.y); main.hud.visible = true; await gsecs(.8); G.P.life = 90000; await snap("pb_어미"); print("UX 어미 ", bs[0].name, " ", bs[0].hp, " 레벨 ", bs[0].lvl)
	G.travel(0, "link", 39); await gsecs(.6); await snap("pc_나옴"); print("UX 나온 곳 ", G.area.name, " 굴까지 ", Vector2(G.pl.x, G.pl.y).distance_to(G.area.map.burrow))
	G.save_game(); G.areas.clear(); G.travel(0, "start"); print("UX 새 판에도 굴 ", G.area.map.links.any(func(l): return l.to == 39)); G.P.wps.append(40); G.P.act = 2; G.travel(40, "start"); near.call(); await gsecs(.8); await snap("pd_2막"); print("UX 2막 돼지 ", G.area.npcs.filter(func(n): return n.k == "pig").size(), " 굴 ", G.area.map.links.any(func(l): return l.to == 39))
	# 뱉는 것 통계
	var tl := {}; for q in 2000: var r: String = G._pig_gift(null); var l: Dictionary = G.area.loot[-1]; var kd: String = "금화" if l.kind == "gold" else ("룬" if D.is_rune(l.it) else ("보석" if DB.is_type(l.it.d2.code, "gem") else ["보통", "마법", "희귀", "고유"][clampi(int(l.it.r), 0, 3)])); tl[kd] = int(tl.get(kd, 0)) + 1
	G.area.loot.clear(); print("UX 뱉은 것 2000번 ", tl, " 레벨 ", G.P.lvl)

## 3막: 배로 건너가서 마을 사람·창·화로 확인
func s_act3() -> void:
	G.safe_gfx = false; G.cfg["safe"] = 0; var P: Dictionary = G.P; P.act = 2; P.q.boss = 3; P.q.keeper = 3; P.gold = 90000; main.hud.visible = true
	for k in ["embalmer", "hstaff", "sun", "arcane", "summoner", "tombs"]: P.q[k] = 3
	G.travel(40, "start"); await gsecs(.4)
	var near := func(k): var n = G.area.npcs.filter(func(z): return z.k == k)[0]; G.pl.x = n.x + .9; G.pl.y = n.y + .9; G.cam = Vector2(n.x, n.y)
	near.call("ferry"); await gsecs(.5); G.interact(); await gsecs(1.2); print("UX3 배 타고 ", G.area.floor, " 막 ", P.act, " 화로 ", P.wps, " 사람 ", G.area.npcs.map(func(n): return n.n)); await snap("t00_도착")
	for k in ["smith", "potion", "gambler", "captain", "magic", "chief", "netgran", "elder", "pig", "stash"]:
		if G.area.npcs.all(func(z): return z.k != k): print("UX3 없음 ", k); continue
		near.call(k); await gsecs(.6); print("UX3 ", k, " ", G.ctx_act.get("label", "") if G.ctx_act != null else "없음"); G.interact(); await gsecs(.7); await snap("t_" + k); main.panel.close(); await gsecs(.2)
	for k in ["quest", "wp", "map"]: main.panel.open(k); await gsecs(.5); await snap("t_창_" + k); main.panel.close()
	G.travel(75, "wp", 77); await gsecs(.8); print("UX3 화로 77 구역 ", G.area.floor); G.travel(78, "link", 75); await gsecs(.8); await snap("t_밀림"); G.travel(81, "link", 78); await gsecs(.8); await snap("t_윗나루"); G.travel(75, "start"); near.call("ferry"); await gsecs(.5); G.interact(); await gsecs(.8); print("UX3 돌아감 ", G.area.floor, " 막 ", P.act)

## 4막: 불문으로 들어가 사람들 → 임무 여섯 → 눈 내리는 마을까지
func _q4say(t: String) -> void: print("UX4 ", t, " | ", ["gaon", "sigh", "seed", "anvil", "judge", "beacon", "mujin"].map(func(k): return G.P.q.get(k, 0)), " qf ", G.P.qf, " 기술점 ", G.P.kp, " 능력점 ", G.P.sp)
func _q4go(x: float, y: float) -> void: G.pl.x = x; G.pl.y = y; G.cam = Vector2(x, y); G.P.st.maxLife = 90000; G.P.life = 90000
func _q4talk(k: String) -> void:
	var n: Dictionary = G.area.npcs.filter(func(z): return z.k == k)[0]; _q4go(n.x + .9, n.y + .9); await gsecs(.5)
	print("UX4  말 ", k, " [", G.ctx_act.get("label", "") if G.ctx_act != null else "없음", "] 표시 ", G.quest_sign(n)); G.interact(); await gsecs(.5)
	print("UX4  대사 ", main.talk.pages.map(func(q): return str(q.t).left(30))); await gsecs(1.5); await snap("v_말_" + k + str(G.P.q.get("mujin", 0)))
	for i in 20:
		if not main.talk.visible: break
		main.talk.next(); await get_tree().process_frame
	await gsecs(.3); main.panel.close(); await gsecs(.1)
func _q4obj(k: String, pic: String) -> void:
	var L: Array = G.area.objs.filter(func(o): return o.k == k)
	if L.is_empty(): print("UX4 !! 없음 ", k, " ", G.area.floor); return
	G.area.mons.clear(); _q4go(L[0].x + .5, L[0].y + 1.3); await gsecs(.8); print("UX4  물건 [", G.ctx_act.get("label", "") if G.ctx_act != null else "없음", "]"); await snap("v_" + pic); G.use_obj(L[0]); await gsecs(.5); await snap("v_" + pic + "_뒤"); _q4say(pic)
func _q4kill(su: String, pic: String) -> void:
	var L: Array = G.area.mons.filter(func(m): return str(m.get("su", "")) == su)
	if L.is_empty(): print("UX4 !! 없음 ", su, " ", G.area.floor); return
	_q4go(L[0].x - 2.2, L[0].y + 2.2); await gsecs(1.2); G.P.life = 90000; await snap("v_" + pic); G.kill(L[0]); await gsecs(1.0); G.P.life = 90000; await snap("v_" + pic + "_뒤"); _q4say(pic)
func s_act4q() -> void:
	G.safe_gfx = false; G.cfg["safe"] = 0; var P: Dictionary = G.P; P.act = 3; P.qf = {}; P.gold = 90000; main.hud.visible = true
	for k in ["boss", "tombs", "hands", "keeper"]: P.q[k] = 3
	for k in ["gaon", "sigh", "seed", "anvil", "judge", "beacon", "mujin"]: P.q[k] = 0
	G.travel(102, "start"); await gsecs(.5); await _q4kill("Gaon", "00_가온"); var l = G.area.map.links.filter(func(q): return q.to == 103)
	print("UX4 불문 ", l.size()); _q4go(l[0].x, l[0].y + 1.2); await gsecs(.8); await snap("v_01_불문"); print("UX4 이름표 ", G.ctx_act.get("label", "") if G.ctx_act != null else "없음"); G.interact(); await gsecs(1.2); print("UX4 도착 ", G.area.floor, " 막 ", P.act, " 화로 ", P.wps); await snap("v_02_도착")
	for k in ["captain", "potion", "smith", "watch", "chief", "magic", "gambler"]: await _q4talk(k)
	_q4say("마을 한 바퀴"); for k in ["quest", "wp", "map"]: main.panel.open(k); await gsecs(.5); await snap("v_창_" + k); main.panel.close()
	G.travel(148, "start"); await _q4kill("Seohan", "10_서한"); G.travel(144, "start"); await _q4obj("seedjar", "11_씨앗"); G.travel(150, "start"); await _q4obj("teardrop", "12_눈물")
	G.travel(140, "start"); var b = G.area.map.links.filter(func(q): return q.to == 107)[0]; G.area.mons.clear(); _q4go(b.x - 1.0, b.y); await gsecs(.5); G.interact(); print("UX4 철교 잠김 ", G.area.floor == 140); await gsecs(.4); await snap("v_13_철교")
	G.travel(156, "start"); await _q4kill("Forgeman", "14_모루지기"); await _q4obj("coldanvil", "15_모루"); G.travel(155, "start"); await _q4kill("Judge", "16_재판관")
	G.travel(103, "start"); await gsecs(.5); for k in ["captain", "potion", "watch", "chief"]: await _q4talk(k)
	_q4say("보고"); G.travel(107, "link", 140); await gsecs(.8); await snap("v_20_강"); await _q4obj("beacon", "21_봉화3"); var h = G.area.map.links.filter(func(q): return q.to == 160)[0]; _q4go(h.x, h.y + 1.2); await gsecs(.5); G.interact(); print("UX4 화로 잠김 ", G.area.floor == 107); await snap("v_22_화로문")
	G.travel(158, "start"); await _q4obj("beacon", "23_봉화1"); G.travel(159, "start"); await _q4obj("beacon", "24_봉화2"); G.travel(103, "start"); await gsecs(.4); await _q4talk("chief"); _q4say("봉화 보고")
	G.travel(107, "start"); h = G.area.map.links.filter(func(q): return q.to == 160)[0]; G.area.mons.clear(); _q4go(h.x, h.y + 1.2); await gsecs(.5); G.interact(); await gsecs(.6); print("UX4 화로 속으로 ", G.area.floor)
	G.travel(162, "start"); await gsecs(.8); await snap("v_30_심장"); _q4go(31, 23.5); await gsecs(.6); P.life = 90000; await snap("v_31_길"); await _q4kill("Mujin", "32_무진"); G.travel(103, "start"); await gsecs(1.5); await snap("v_33_눈"); await _q4obj("ovennote", "34_쪽지"); await _q4talk("chief"); _q4say("끝"); G.travel(103, "wp", 104); await gsecs(1.5); await snap("v_35_눈벌판")

## 3막 임무를 처음부터 끝까지 실제 흐름대로
func s_act3q() -> void:
	G.safe_gfx = false; G.cfg["safe"] = 0; var P: Dictionary = G.P; P.act = 3; P.cube = 0; P.qf = {}; P.wps.append(75); main.hud.visible = true
	for k in ["embalmer", "hstaff", "sun", "arcane", "summoner", "tombs", "boss", "keeper"]: P.q[k] = 3
	for k in ["shell", "sotdae", "flute", "bell", "hands", "gaon"]: P.q[k] = 0
	P.st.maxLife = 90000; P.life = 90000
	var at := func(k): return G.area.objs.filter(func(o): return o.k == k)
	var say := func(t): P.life = 90000; print("UX3Q ", t, " | q ", [P.q.shell, P.q.sotdae, P.q.flute, P.q.bell, P.q.hands, P.q.gaon], " qf ", P.qf)
	var go := func(p: Vector2): G.pl.x = p.x; G.pl.y = p.y; G.cam = p; P.life = 90000
	var talk := func(k): var n = G.area.npcs.filter(func(z): return z.k == k)[0]; G.pl.x = n.x + .8; G.pl.y = n.y + .8
	# 물건 앞에 실제로 다가가서 누름
	var touch := func(k): var o = at.call(k)[0]; G.area.loot.clear(); go.call(Vector2(o.x + .2, o.y + .9)); G._update_ctx(G.area); print("UX3Q 이름표 ", G.ctx_act.get("label", "") if G.ctx_act != null else "없음"); G.interact()
	G.travel(75, "start"); await gsecs(.5)
	for k in ["chief", "captain", "netgran", "magic", "potion"]: talk.call(k); G._update_ctx(G.area); G.interact(); await gsecs(.2); main.panel.close()
	say.call("마을에서 말 걸기")
	G.travel(78, "start"); await gsecs(.4); var u = G.area.mons.filter(func(m): return m.rank == 2); if u.size(): G.kill(u[0])
	say.call("조개등"); await gsecs(.4); go.call(Vector2(at.call("sotdae")[0].x + 1.6, at.call("sotdae")[0].y + 2.6)); await gsecs(.8); await snap("k01_솟대"); touch.call("sotdae"); await gsecs(.8); await snap("k02_솟대뽑음"); say.call("솟대")
	G.travel(75, "start"); await gsecs(.3)
	for k in ["captain", "chief", "magic", "potion"]: talk.call(k); G._update_ctx(G.area); G.interact(); await gsecs(.2); main.panel.close()
	say.call("보고"); print("UX3Q 생명 ", P.st.maxLife)
	P.st.maxLife = 90000
	for f in [85, 91, 93]: G.travel(f, "start"); await gsecs(.5); G.area.mons.clear(); go.call(Vector2(at.call("bellbit")[0].x - 1.5, at.call("bellbit")[0].y + 2.6)); await gsecs(.9); await snap("k03_조각%d" % f); touch.call("bellbit"); say.call("조각 %d" % f)
	G.travel(94, "start"); await gsecs(.5); G.area.mons.clear(); go.call(Vector2(at.call("flutebox")[0].x + 1.5, at.call("flutebox")[0].y + 2.4)); await gsecs(.8); await snap("k04_피리"); touch.call("flutebox"); say.call("피리")
	G.travel(81, "start"); await gsecs(.4); var sh = G.area.map.links.filter(func(l): return l.to == 100)[0]; go.call(Vector2(sh.x, sh.y + .6)); G._update_ctx(G.area); print("UX3Q 사당 문 ", G.ctx_act.get("label", "") if G.ctx_act != null else "없음"); G.interact(); await gsecs(.6); print("UX3Q 들어갔나 ", G.area.floor)
	touch.call("bellframe"); var cs = G.area.mons.filter(func(m): return str(m.get("su", "")) == "council"); print("UX3Q 원로 ", cs.map(func(m): return m.name)); go.call(Vector2(cs[1].x, cs[1].y + 3)); for c in cs: c.aggro = true
	for q in 3: await gsecs(.7); P.life = 90000; await snap("k05_원로%d" % q)
	for c in cs: G.kill(c)
	say.call("원로"); touch.call("bellframe"); P.cube = 1; G.area.mons = G.area.mons.filter(func(m): return Vector2(m.x - sh.x, m.y - sh.y).length() > 16); go.call(Vector2(at.call("bellframe")[0].x + 1.4, at.call("bellframe")[0].y + 2.2)); await gsecs(1.0); await snap("k06_종틀"); touch.call("bellframe"); await gsecs(.5); await snap("k07_종울림"); say.call("종")
	main.panel.open("quest"); main.panel.sel_quest = 3; main.panel.render(); await gsecs(.4); await snap("k08_임무창"); main.panel.close()
	G.area.mons.clear(); go.call(Vector2(sh.x, sh.y + .6)); G._update_ctx(G.area); G.interact(); await gsecs(1.0); print("UX3Q 계단 ", G.area.floor); await snap("k09_계단")
	G.travel(102, "start"); await gsecs(1.0); await snap("k10_맨밑"); go.call(Vector2(31, 23)); await gsecs(.8); await snap("k11_홀"); var kg = G.area.mons.filter(func(m): return m.id == "gaon")[0]; print("UX3Q 가온 생명 ", kg.hp, " 피해 ", kg.d, " 종류 ", kg.t.kind)
	go.call(Vector2(kg.x - 4, kg.y + 4)); kg.aggro = true
	for q in 6: await gsecs(.6); P.life = 90000; await snap("k12_가온%d" % q)
	kg.hp = kg.maxhp * .5; await gsecs(1.0); await snap("k13_신도부름"); G.kill(kg); await gsecs(1.0); await snap("k14_쓰러짐"); say.call("가온")
	G.travel(75, "start"); for k in ["chief", "netgran", "chief"]: talk.call(k); G._update_ctx(G.area); G.interact(); await gsecs(.2); main.panel.close()
	say.call("끝"); G.travel(75, "start"); await gsecs(2.4); await snap("k15_비그침"); main.panel.open("quest"); main.panel.sel_quest = 5; main.panel.render(); await gsecs(.4); await snap("k16_임무창")

## 소리 점검: 지역마다 배경 소리, 몬스터 종류마다 공격·쓰러짐, 물건 떨어짐, 불문·성소·상자. 섞인 소리를 녹음해 크기를 잰다
## 배경음악 점검: 지역마다 어떤 곡인지, 우두머리와 싸울 때·쓰러뜨린 뒤 바뀌는지
func s_bgm() -> void:
	G.safe_gfx = false; G.cfg["safe"] = 0; var P: Dictionary = G.P; var used := {}; var none := []
	var fl: Array = G.LV.keys(); fl.append(0); fl.sort()
	for f in fl:
		if f >= 103: continue
		G.travel(f, "start"); P.st.maxLife = 90000; P.life = 90000; await get_tree().process_frame; await get_tree().process_frame
		var z: int = G.zone_now(); used[Music.key] = used.get(Music.key, []) + [DB.area_name(z)]
		if not Music.pls[0].playing: none.append(z)
	for k in used: print("UXB ", k if k != "" else "(없음)", " ← ", used[k])
	print("UXB 안 나오는 곳 ", none)
	for f in [28, 37, 73, 102]:
		G.travel(f, "start"); await gsecs(1.0); var log := [Music.key]
		var b = null
		for m in G.area.mons:
			if str(m.get("su", "")) != "" and (b == null or m.rank > b.rank): b = m
		if b == null: print("UXB 우두머리 없음 ", f); continue
		P.life = 90000; G.pl.x = b.x - 3; G.pl.y = b.y; b.aggro = true; await gsecs(1.0); log.append(Music.key); P.life = 90000
		if not b.dead: G.kill(b)
		await gsecs(1.0); log.append("쓰러뜨림:" + Music.key); G.area.mons.clear(); await gsecs(5.5); log.append(Music.key); P.life = 90000
		print("UXB 싸움 ", f, " ", b.name, " ", log)

func s_sfx() -> void:
	G.safe_gfx = false; G.cfg["safe"] = 0; var P: Dictionary = G.P
	var rec := AudioEffectRecord.new(); AudioServer.add_bus_effect(0, rec)
	var seen := {}; var fell := {}
	for f in [0, 38, 18, 40, 41, 49, 60, 64, 74, 75, 78, 85, 90, 94, 100, 102]:
		G.travel(f, "start"); P.st.maxLife = 90000; P.life = 90000; await gsecs(.6)
		print("UXS 지역 ", G.zone_now(), " ", G.area.get("name", ""), " 배경=", Sfx.amb_k, " 소리중=", Sfx.amb[0].playing)
		for m in G.area.mons:
			if seen.has(m.id): continue
			seen[m.id] = Sfx.mon(m); var hit := false
			for k in Sfx.MON: if str(m.id).begins_with(k): hit = true
			if not hit: fell[m.id] = m.type
	for b in ["crowbride", "smith", "matron", "embalmer", "summoner", "maw", "gaon"]:
		var m = G.spawn_d2(G.area, b, 3, G.pl.x + 2, G.pl.y + 1, G.GID, 102); G.GID += 1; seen[b] = Sfx.mon(m)
	print("UXS 몬스터 ", seen.size(), "종 · 따로 안 정한 것 ", fell)
	G.area.mons.clear()
	for id in ["zombie1", "skeleton1", "cinder1", "brute2", "wraith1", "goatman1", "clawviper1", "scarab1", "vampire1", "batdemon1", "arach1", "doll1", "frogdemon1", "zealot1", "corruptrogue1", "maw", "gaon"]:
		var m = G.spawn_d2(G.area, id, 0, G.pl.x + 1.6, G.pl.y + 1, G.GID, 78); G.GID += 1; m.aggro = true
		rec.set_recording_active(true); G._mon_swing(m, "a1", "mel", false); Sfx.at(Sfx.mon(m)[0] if Sfx.mon(m)[0] != "" else "swing", m.x, m.y); await gsecs(.7); P.life = 90000; G.strike(m, 1, {"arb": 9999}); await gsecs(.4)
		if not m.dead: G.kill(m)
		await gsecs(.9); rec.set_recording_active(false); rec.get_recording().save_to_wav("%s/%s.wav" % [out, id]); G.area.mons.clear()
	G.travel(3 if G.LV.has(3) else 0, "start"); rec.set_recording_active(true)
	for c in ["r01", "gcv", "hax"]: G.drop(G.pl.x, G.pl.y, {"kind":"item","it":D.from_d2(DB.make_item(c, 1))}); await gsecs(.6)
	G.drop(G.pl.x, G.pl.y, {"kind":"gold","amt":30}); G.drop(G.pl.x, G.pl.y, {"kind":"pot","code":"hp1"}); G.drop(G.pl.x, G.pl.y, {"kind":"scroll","sc":"isc"}); await gsecs(.6)
	for o in [{"k":"chest"}, {"k":"crate"}, {"k":"bones"}, {"k":"well"}, {"k":"shrine","sk":22}, {"k":"shrine","sk":19}]:
		o.merge({"x":G.pl.x + 1, "y":G.pl.y, "used":false}); G.use_obj(o); await gsecs(.7); P.life = 90000
	G.open_portal(); await gsecs(1.0); G.gain_exp(200000); await gsecs(1.0); Sfx.play("bell"); await gsecs(1.0); Sfx.play("rare"); await gsecs(1.0)
	rec.set_recording_active(false); rec.get_recording().save_to_wav(out + "/objs.wav")
	print("UXS 횟수 ", Sfx.count); print("UXS 안난소리 ", Sfx.S.keys().filter(func(k): return not Sfx.count.has(k)))

## 장비 겉모습 점검: 무기 종류 × 서 있기·공격, 갑옷 단계, 투구·방패
func s_gear() -> void:
	G.safe_gfx = false; G.cfg["safe"] = 0; main.hud.visible = false; G.travel(0, "start"); G.area.mons.clear(); G.merc = {}; var wp: Vector2 = G.area.map.wps[3] + Vector2(1.5, 3); G.pl.x = wp.x; G.pl.y = wp.y; G.cam = wp; await gsecs(.8)
	var P: Dictionary = G.P; var mk := func(c): return D.from_d2(DB.make_item(c, 1))
	var W := [["", "맨손"], ["hax", "손도끼"], ["lax", "큰도끼"], ["ssd", "칼"], ["2hs", "양손칼"], ["mac", "철퇴"], ["mau", "양손망치"], ["spr", "창"], ["hal", "미늘창"], ["dgr", "단검"], ["sst", "지팡이"], ["sbw", "활"], ["jav", "투창"]]
	var A := [["", "맨몸"], ["lea", "가죽"], ["chn", "사슬"], ["plt", "판금"]]
	for w in W:
		P.eq = {"armor": mk.call("lea")}
		if w[0] != "": P.eq["weapon"] = mk.call(w[0])
		for q in [["서기", 0.0], ["공격", .4]]:
			G.pl.fx = 1.0; G.pl.fy = 0.0; G.paused = true; G.pl.swing = 0.0; G.pl.swingMax = 1.0
			if q[1] > 0: G.pl.swing = 1.0 - q[1]
			await snap("w_%s_%s" % [w[1], q[0]])
	for a in A:
		P.eq = {}; G.pl.swing = 0.0; G.pl.fx = 1.0; G.pl.fy = 1.0
		if a[0] != "": P.eq["armor"] = mk.call(a[0])
		await snap("a_%s" % a[1])
	P.eq = {"armor": mk.call("lea"), "helm": mk.call("ghm"), "shield": mk.call("kit"), "weapon": mk.call("ssd")}; await snap("a_투구방패")
	# 활·투창: 실제로 쏘고 던지고 찌르기
	for w in [["jav", "투창"], ["sbw", "활"], ["hax", "손도끼"], ["tax", "던지는도끼"]]:
		P.eq = {"armor": mk.call("lea"), "weapon": mk.call(w[0])}
		if w[0] == "sbw": P.eq["shield"] = mk.call("aqv")
		G.recalc(); G.paused = false; P.st.maxLife = 9000; P.life = 9000
		for far in [5.0, 1.0]:
			G.area.mons.clear(); G.area.proj.clear(); G.target = null; G.pl.actT = 0.0; G.pl.swing = 0.0
			var m = G.spawn_d2(G.area, "zombie1", 0, G.pl.x + far, G.pl.y, G.GID, 3); G.GID += 1; m.spd = 0.0; m.hp = 9999; G.act("atk")
			print("UXG ", w[1], " 거리 ", far, " 동작 ", G.pl.get("atkk", ""), " 날아가는 것 ", G.area.proj.size())
			while G.pl.swing > G.pl.swingMax * .66: await get_tree().process_frame
			G.paused = true; await snap("r_%s_%d" % [w[1], int(far)]); G.paused = false; await gsecs(.8)


## 겨냥 점검: 무기마다 적을 화면 여덟(던지기·활은 열여섯) 쪽에 세우고 실제로 공격 → 여섯 때를 잘라 한 장에
func s_aim() -> void:
	G.safe_gfx = false; G.cfg["safe"] = 0; main.hud.visible = false; G.travel(0, "start"); G.area.mons.clear(); G.merc = {}; await gsecs(4.0); var wp: Vector2 = G.area.map.wps[3] + Vector2(7, 7); var P: Dictionary = G.P
	for i in 400:
		var ok := true
		for y in range(-7, 8):
			for x in range(-7, 8): if G.tile_at(wp.x + x, wp.y + y) == 0: ok = false
		if ok: break
		wp = G.area.map.wps[3] + Vector2(i % 20 * 2 - 20, i / 20 * 2 - 20)
	for w in [["hax", "손도끼"], ["ssd", "칼"], ["mac", "철퇴"], ["lax", "큰도끼"], ["2hs", "양손칼"], ["spr", "창"], ["", "맨손"], ["jav", "투창찌르기"], ["jav", "투창던지기"], ["sbw", "활"]]:
		var far: bool = w[1] in ["투창던지기", "활"]; var n := 16 if far else 8
		P.eq = {"armor": D.from_d2(DB.make_item("lea", 1))}
		if w[0] != "": P.eq["weapon"] = D.from_d2(DB.make_item(w[0], 1))
		if w[0] == "sbw": P.eq["shield"] = D.from_d2(DB.make_item("aqv", 1))
		G.recalc(); P.st.maxLife = 9000; P.life = 9000; P.st.aspd = 1.0
		var CW := 460; var CH := 340; var sheet: Image = null; var T := [.05, .16, .3, .42, .7]
		for k in n:
			var sa := TAU * k / n; var s := Vector2(cos(sa), sin(sa))                 # 화면 쪽 → 바닥 쪽
			var wd := Vector2(s.x / D.IW + s.y / D.IH, s.y / D.IH - s.x / D.IW).normalized()
			G.paused = false; G.area.mons.clear(); G.area.proj.clear(); G.area.loot.clear(); G.target = null; G.fx.clear(); G.pl.actT = 0.0; G.pl.swing = 0.0; G.pl.hit = null; G.pl.x = wp.x; G.pl.y = wp.y; G.cam = wp; G.pl.goto = null; G.pl.chase = null
			var m = G.spawn_d2(G.area, "zombie1", 0, wp.x, wp.y, G.GID, 3); G.GID += 1; m.spd = 0.0; m.hp = 99999; var dist: float = 3.2 if far else G.reach(m) - .1
			m.x = wp.x + wd.x * dist; m.y = wp.y + wd.y * dist; m.stun = 99.0
			await wait(2); P.st.aspd = 1.0; G.act("atk")
			for j in T.size():
				while G.pl.swing > 0 and 1.0 - G.pl.swing / G.pl.swingMax < T[j]: await get_tree().process_frame
				G.paused = true; G.pl.swing = G.pl.swingMax * (1.0 - T[j]); await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw
				var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
				if sheet == null: sheet = Image.create(CW * T.size(), CH * n, false, Image.FORMAT_RGB8)
				sheet.blit_rect(im, Rect2i(im.get_width() / 2 - CW / 2, im.get_height() / 2 - CH / 2 - 40, CW, CH), Vector2i(j * CW, k * CH)); G.paused = false
			while G.pl.swing > 0: await get_tree().process_frame
		sheet.save_png("%s/aim_%s.png" % [out, w[1]])

## 5막: 쪽지 → 산 불문 → 사람들 → 임무 여섯 → 오벤 → 연이 → 난이도 열림
func _q5say(t: String) -> void: print("UX5 ", t, " | ", ["echo", "sleep", "rope", "giant", "yeoni", "oven"].map(func(k): return G.P.q.get(k, 0)), " qf ", G.P.qf, " 기술점 ", G.P.kp, " 능력점 ", G.P.sp, " 저항 ", G.P.st.res, " dmax ", G.P.dmax)
func s_act5q() -> void:
	G.safe_gfx = false; G.cfg["safe"] = 0; var P: Dictionary = G.P; P.act = 4; P.qf = {}; P.gold = 90000; main.hud.visible = true; P.sandbox = false; G.slot = ""
	for k in ["boss", "tombs", "hands", "keeper", "gaon", "sigh", "seed", "anvil", "judge", "beacon", "mujin"]: P.q[k] = 3
	for k in ["echo", "sleep", "rope", "giant", "yeoni", "oven"]: P.q[k] = 0
	G.travel(103, "start"); await gsecs(.6); await _q4obj("ovennote", "00_쪽지"); var l = G.area.map.links.filter(func(q): return q.to == 164); print("UX5 불문 ", l.size()); _q4go(l[0].x + .4, l[0].y + 1.2); await gsecs(.8); await snap("v_01_불문"); G.interact(); await gsecs(1.2)
	print("UX5 도착 ", G.area.floor, " 막 ", P.act, " 화로 ", P.wps); await snap("v_02_도착")
	for k in ["captain", "potion", "rope", "chief", "magic", "smith", "gambler"]: await _q4talk(k)
	_q5say("마을 한 바퀴"); for k in ["quest", "wp"]: main.panel.open(k); await gsecs(.5); await snap("v_창_" + k); main.panel.close()
	G.travel(174, "start"); await _q4kill("Haesol", "10_해솔"); G.travel(177, "start"); await _q4kill("Nuri", "11_누리")
	G.travel(167, "start"); var b = G.area.map.links.filter(func(q): return q.to == 170)[0]; G.area.mons.clear(); _q4go(b.x - 1.0, b.y); await gsecs(.5); G.interact(); print("UX5 빙하 잠김 ", G.area.floor == 167); await gsecs(.4); await snap("v_12_빙하")
	G.travel(182, "start"); await _q4obj("ropes5", "13_밧줄"); G.travel(180, "start"); await _q4obj("hooks5", "14_갈고리")
	G.travel(164, "start"); await gsecs(.5); for k in ["captain", "potion", "rope", "chief"]: await _q4talk(k)
	_q5say("보고"); G.travel(167, "start"); b = G.area.map.links.filter(func(q): return q.to == 170)[0]; G.area.mons.clear(); _q4go(b.x - 1.0, b.y); await gsecs(.5); G.interact(); await gsecs(.6); print("UX5 능선 ", G.area.floor)
	var h = G.area.map.links.filter(func(q): return q.to == 190)[0]; G.area.mons.clear(); _q4go(h.x, h.y + 1.2); await gsecs(.5); G.interact(); print("UX5 첫 화로 잠김 ", G.area.floor == 170); await gsecs(.3); await snap("v_15_문")
	G.travel(188, "start"); await _q4kill("Garam", "16_가람"); G.travel(178, "start"); await _q4obj("doll", "17_인형"); G.travel(185, "start"); await _q4obj("mitten", "18_장갑"); G.travel(189, "start"); await _q4obj("namecup", "19_컵")
	G.travel(164, "start"); await gsecs(.5); for k in ["chief", "magic"]: await _q4talk(k)
	_q5say("둘째 보고"); G.travel(170, "start"); h = G.area.map.links.filter(func(q): return q.to == 190)[0]; G.area.mons.clear(); _q4go(h.x, h.y + 1.2); await gsecs(.5); G.interact(); await gsecs(.6); print("UX5 첫 화로 속 ", G.area.floor)
	G.travel(192, "start"); await gsecs(.8); await snap("v_30_첫화로"); _q4go(31, 23.5); await gsecs(.6); P.life = 90000; await snap("v_31_길"); await _q4kill("Oven", "32_오벤")
	var y: Array = G.area.objs.filter(func(o): return o.k == "yeoni"); print("UX5 연이 ", y.size()); G.area.loot.clear(); _q4go(y[0].x - .3, y[0].y + 1.3); await gsecs(.6); await snap("v_33_연이"); G.talk_q = []; G.use_obj(y[0]); main.talk.start(G.talk_q); G.talk_q = []
	for i in 8:
		if not main.talk.visible: break
		main.talk.t = 99.0; await get_tree().process_frame; await get_tree().process_frame; await snap("v_34_끝%d" % i); main.talk.next(); await get_tree().process_frame
	_q5say("이야기 끝"); G.travel(164, "start"); await gsecs(1.5); await snap("v_35_아침"); await _q4talk("chief"); G.travel(164, "wp", 165); await gsecs(1.5); await snap("v_36_아침들")
	var was: Array = P.wps.duplicate(); G.swap_diff(1); print("UX5 둘째 난이도 ", P.diff, " 막 ", P.act, " 임무 ", P.q, " 화로 ", P.wps, " 조개 ", G.times_done("shell"), " 저항 ", G.times_done("yeoni")); G.swap_diff(0); print("UX5 되돌림 ", P.diff, " 막 ", P.act, " 화로 그대로 ", P.wps == was, " 임무 ", P.q.oven)

## 세상 이야기: 다섯 마을 혼잣말, 기록 스물넷 줍기, 들판의 이름난 적
func s_tales() -> void:
	G.safe_gfx = false; G.cfg["safe"] = 0; var P: Dictionary = G.P; main.hud.visible = true; P.sandbox = false; G.slot = ""; P.memo = []
	for z in G.TOWN_Z: if z > 1 and not P.wps.has(z): P.wps.append(z)
	for q in G.QUESTS + G.QUESTS2 + G.QUESTS3 + G.QUESTS4 + G.QUESTS5: P.q[q.k] = 3
	for z in G.TOWN_Z:
		P.act = G.TOWN_Z.find(z) + 1; G.travel(0 if z == 1 else z, "start"); await gsecs(.6); var miss := []; var k := 0
		for n in G.area.npcs: if not n.k in ["stash", "fire", "pig"] and G.say_of(n) == "": miss.append(n.k)
		print("UX이야기 마을 ", z, " 말 없는 사람 ", miss)
		for n in G.area.npcs:
			if n.k in ["stash", "fire", "pig"] or k >= 2: continue
			_q4go(n.x + .6, n.y + 1.6); main.hud.mut.n = null; main.hud.mut.last = null; main.hud.mut.wait = 0.0; await gsecs(.9); await snap("t%d_%s" % [z, n.k]); k += 1
	for f in [103, 140, 107, 164, 167, 170]: G.travel(f, "start"); await gsecs(.3); print("UX이야기 들판 ", f, " 이름난 적 ", G.area.mons.filter(func(m): return m.rank == 2 and m.has("su")).map(func(m): return [m.name, G.zone_at_a(G.area, m.x, m.y)]), " 기록 ", G.area.objs.filter(func(o): return o.k == "memo").map(func(o): return o.z))
	var first := true
	for z in G.Tales.MEMO:
		var f: int = z
		for m in G.ZSET: if G.ZSET[m].has(z): f = m
		G.travel(f, "start"); G.area.mons.clear(); var o: Array = G.area.objs.filter(func(q): return q.k == "memo" and q.z == z)
		if o.is_empty(): print("UX이야기 기록 없음 ", z); continue
		if first or z == 190: _q4go(o[0].x - .2, o[0].y + 1.5); await gsecs(.7); await snap("m%d_놓인" % z); print("UX이야기 단추 ", G.ctx_act.label if G.ctx_act != null else "없음")
		G.talk_q = []; G.use_obj(o[0])
		if first or z == 161 or z == 190: main.talk.start(G.talk_q); main.talk.t = 99.0; await get_tree().process_frame; await get_tree().process_frame; await snap("m%d_글" % z); main.talk.visible = false; main.talk.pages = []; G.paused = false
		first = false; G.talk_q = []
	print("UX이야기 모은 기록 ", P.memo.size()); main.panel.open("quest"); main.panel.q_act = 6; main.panel.sel_quest = 11; main.panel.render(); await gsecs(.5); await snap("p_기록"); P.memo = ["a1", "b3"]; main.panel.render(); await gsecs(.3); await snap("p_기록_조금"); main.panel.close()

## 목소리: 이야기 장면·혼잣말·대화창·우두머리·기록이 실제로 소리를 내는지, 대사마다 파일이 있는지
func s_voice() -> void:
	G.safe_gfx = false; G.cfg["safe"] = 0; var P: Dictionary = G.P; var no := []; var n := 0
	var all: Array = G.THANKS.values()
	for q in G.QUESTS + G.QUESTS2 + G.QUESTS3 + G.QUESTS4 + G.QUESTS5: all.append(q.d[0])
	for m in G.Tales.MEMO.values(): all.append(m[2])
	for a in G.Tales.SAY.values(): for k in a.values(): for e in k: all.append_array(e[1])
	for t in all: n += 1; if not Voice.has(t): no.append(t)
	print("UX목소리 대사 ", n, " 소리 없음 ", no)
	var rec := AudioEffectRecord.new(); AudioServer.add_bus_effect(0, rec); rec.set_recording_active(true)
	var st := preload("res://scripts/pxstory.gd").new(); main.hud.visible = false; main.menu.visible = true; main.menu.add_child(st); await secs(3.0); print("UX목소리 이야기 ", Voice.lv, " 줄임 ", Voice.duck, " 길이 ", st.hold); await secs(5.0); st._end(); await secs(.3); st.queue_free(); main.menu.visible = false; main.hud.visible = true
	P.sandbox = false; G.slot = ""; P.memo = []
	for z in G.TOWN_Z: if z > 1 and not P.wps.has(z): P.wps.append(z)
	for z in G.TOWN_Z:
		P.act = G.TOWN_Z.find(z) + 1; G.travel(0 if z == 1 else z, "start"); await gsecs(.6)
		for c in G.area.npcs:
			if G.say_of(c) == "" or G.quest_sign(c) != 0: continue
			_q4go(c.x + .6, c.y + 1.6); main.hud.mut.n = null; main.hud.mut.last = null; main.hud.mut.wait = 0.0; await gsecs(1.2); print("UX목소리 혼잣말 ", z, " ", c.n, " 소리 ", Voice.lv, " 말풍선 ", main.hud.mut.t); await gsecs(2.0); break
	G.travel(0, "start"); await gsecs(.5); G.talk_q = [{"n": G.area.npcs.filter(func(c): return c.k == "healer")[0], "who": "재지기 나린", "t": G.QUESTS[0].d[0], "sub": "새 임무", "goal": false}, {"n": {}, "who": "", "t": "할 일", "sub": "", "goal": true}]
	main.talk.start(G.talk_q); await secs(3.0); print("UX목소리 대화 ", Voice.lv, " 글 빠르기 ", main.talk.cps, " 줄임 ", Voice.duck); await snap("대화"); main.talk.t = 99.0; main.talk.next(); await secs(.2); print("UX목소리 넘긴 뒤 ", Voice.lv, Voice.p.playing); main.talk.next(); G.talk_q = []
	await secs(.5); G.toast("까마귀 신부가 쓰러졌습니다 · \"그이는… 왔나요?\" · 도하에게 돌아가세요"); await secs(.4); print("UX목소리 우두머리 ", Voice.lv); await secs(2.5)
	rec.set_recording_active(false); rec.get_recording().save_to_wav(out + "/voice.wav")
	main.panel.open("cfg"); await secs(.4); await snap("설정"); main.panel.close(); main.hud.visible = false; main.menu.visible = true; main.menu.show_page("options"); await secs(.5); await snap("첫화면설정"); main.menu.visible = false; main.hud.visible = true
