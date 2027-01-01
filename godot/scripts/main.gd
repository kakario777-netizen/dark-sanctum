extends Node
## Root: owns the world SubViewport, the 2.5D re-projection, the HUD and the game loop.

const PK := 0.2   # perspective strength: far (top) rows shrink to (1-PK)

var svp: SubViewport
var world: Node2D
var screen: TextureRect
var hud: Control
var panel: Control
var talk: Control
func _open_panel(k: String) -> void:
	var q: Array = G.talk_q; G.talk_q = []
	if q.is_empty() or Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--playtest") or a.begins_with("--ux")):
		if k != "": panel.open(k)
		return
	talk.start(q)          # 가게 창은 다시 말을 걸면 열림
var menu: Control
var phys := Vector2(1280, 720)

const WARP := """
shader_type canvas_item;
uniform float pk = 0.2;
void fragment() {
	float e = 1.0 - UV.y;
	float v = e / (1.0 - pk * e);
	float k = 1.0 / (1.0 + pk * v);
	vec2 src = vec2((UV.x - 0.5) * (1.0 - pk) / k + 0.5, 1.0 - v * (1.0 - pk));
	COLOR = texture(TEXTURE, src);
}
"""

func _ready() -> void:
	svp = SubViewport.new()
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	svp.disable_3d = true
	add_child(svp)
	world = preload("res://scripts/world.gd").new()
	world.add_to_group("world")
	svp.add_child(world)
	screen = TextureRect.new()
	screen.texture = svp.get_texture()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	screen.stretch_mode = TextureRect.STRETCH_SCALE
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new(); var sh := Shader.new(); sh.code = WARP; sm.shader = sh; sm.set_shader_parameter("pk", PK)
	screen.material = sm
	add_child(screen)
	var layer := CanvasLayer.new(); layer.layer = 1; add_child(layer)
	hud = preload("res://scripts/hud.gd").new()
	hud.main = self
	layer.add_child(hud)
	panel = preload("res://scripts/panel.gd").new()
	layer.add_child(panel)
	hud.panel = panel
	var mlayer := CanvasLayer.new(); mlayer.layer = 3; add_child(mlayer)
	menu = preload("res://scripts/menu.gd").new()
	mlayer.add_child(menu)
	menu.started.connect(func(): hud.mode = "play")          # 점수는 플레이어가 직접 찍음
	G.to_menu.connect(func():
		G.save_game(); panel.close(); hud.mode = "menu"; hud.dead_lost = -1; G.running = false; G.area = {}
		menu.open_menu())
	if _shot.has("playtest"):
		var pt := preload("res://scripts/playtest.gd").new(); add_child(pt)
		pt.run.call_deferred(self, str(_shot.playtest), str(_shot.get("only", "")))
	if _shot.has("ux"):
		var ux := preload("res://scripts/uxtour.gd").new(); add_child(ux)
		ux.run.call_deferred(self, str(_shot.ux), str(_shot.get("only", "")))
	if _shot.has("pilot"):
		var pi := preload("res://scripts/pilot.gd").new(); add_child(pi); pi.run.call_deferred(self, str(_shot.pilot))
	if _shot.has("shot") or _shot.has("bot") or _shot.has("samples") or _shot.has("loadtest") or _shot.has("d2test"):
		menu.visible = false; menu.bgm.stop()
	talk = preload("res://scripts/talk.gd").new(); layer.add_child(talk); hud.talk = talk
	G.open_panel.connect(_open_panel)
	G.cfg_changed.connect(_resize)
	get_viewport().size_changed.connect(_resize)
	var lc := preload("res://scripts/loadcard.gd").new(); lc.visible = false; lc.add_to_group("loadcard")
	var llayer := CanvasLayer.new(); llayer.layer = 2; add_child(llayer); llayer.add_child(lc)
	G.area_entered.connect(func():
		if not _shot.has("d2test"): world.build(G.area)
		if (_shot.is_empty() or _shot.has("playtest") or _shot.has("ux") or _shot.has("pilot")) and G.area.has("name"): lc.show_for(str(G.area.name), 5 if int(G.area.get("floor", 0)) >= 164 else 4 if int(G.area.get("floor", 0)) >= 103 else 3 if int(G.area.get("floor", 0)) >= 75 else 2 if int(G.area.get("floor", 0)) >= 40 else 1))
	_resize()

var _upd_us := 0
var _upd_n := 0
var pk := PK
var rs := 1.0   # render scale (고화질 off → 0.6)
func _resize() -> void:
	pk = PK if G.cfg.get("persp", 1) and not G.safe_gfx else 0.0
	rs = 1.0 if G.cfg.get("hq", 1) and not G.safe_gfx else 0.6
	(screen.material as ShaderMaterial).set_shader_parameter("pk", pk)
	phys = Vector2(get_window().size) * rs
	svp.size = Vector2i(ceili(phys.x / (1.0 - pk)), ceili(phys.y / (1.0 - pk)))

## 화면 배율: 폰 화면에 맞춰 요즘 모바일 게임 정도로 가깝게. 설정의 '화면 거리'(0~20)로 미세 조절
## 0 = 원칙 원본(세로 560 월드 픽셀) … 20 = 가장 가깝게(세로 240)
func zoom() -> float:
	var view := 560.0 - float(G.cfg.get("zoom", 11)) * 16.0
	return clampf(phys.y / view, .6, 10.0)

func _process(dt: float) -> void:
	hud.poll_input()
	var _t0 := Time.get_ticks_usec()
	# 원칙처럼 게임 속도는 화면 프레임과 무관: 느린 순간에는 잘게 나눠 여러 번 계산 (예전엔 20프레임 아래에서 슬로모션이 됐음)
	G.tick(dt)
	_upd_us += Time.get_ticks_usec() - _t0; _upd_n += 1
	if _shot.has("bot") and _upd_n % 500 == 0: print("update avg us ", _upd_us / _upd_n)
	if G.area.is_empty(): return
	var s := zoom()
	var RW := float(svp.size.x); var RH := float(svp.size.y)
	var cc := D.iso(G.cam.x, G.cam.y) + Vector2(0, -18)
	var sk := G.shake * (phys.y / 440.0)
	world.scale = Vector2(s, s)
	world.position = Vector2(RW/2 - cc.x*s + randf_range(-sk, sk), RH - (phys.y/2)/(1 - pk/2) - cc.y*s + randf_range(-sk, sk))

## world tile coords → HUD canvas coords (through the 2.5D warp)
func to_screen(x: float, y: float) -> Vector2:
	var p := world.position + D.iso(x, y) * world.scale.x
	var RW := float(svp.size.x); var RH := float(svp.size.y)
	var u := p.x - RW/2; var v := RH - p.y
	var k := 1.0 / (1.0 + pk / phys.y * v)
	var dp := Vector2(u*k + phys.x/2, phys.y - v*k)
	return dp * (hud.size.x / phys.x)

# ---------- headless screenshot harness: godot -- --shot=/path.png --floor=3 --frames=60 ----------
var _shot := {}
var _frames := 0
func _enter_tree() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		_shot[kv[0]] = kv[1] if kv.size() > 1 else "1"

func _physics_process(_dt: float) -> void:
	_menu_shots()
	_bot_step()
	_smp_step()
	if _shot.is_empty() or not _shot.has("shot"): return
	_frames += 1
	if _frames == 3:
		hud.mode = "play"; G.start(false)
		G.P.lvl = int(_shot.get("lvl", "14")); G.P.kp = G.P.lvl; G.P.sp = 0; G.auto_skills(); G.P.life = G.P.st.maxLife; G.P.mana = G.P.st.maxMana
		var f := int(_shot.get("floor", "0"))
		if f: G.travel(f, "entrance")
		if _shot.has("bigmap"): hud.big_map = true; G.area.exp.fill(1)
		if _shot.has("fight"):
			for i in 3:
				var m = G.spawn_d2(G.area, ["zombie1","cinder1","quillrat1"][i], i % 2, G.pl.x + 1.4 + i*.6, G.pl.y + 1.2 - i*.5, 999, 2)
				m.aggro = false
			G.toast("테스트 전투")
	if _frames == 6 and _shot.has("act"): G.act(int(_shot.act))
	if _frames == 6 and _shot.has("panel"):
		var P: Dictionary = G.P
		for i in 6: G.place(P.inv, G.INV.x, G.INV.y, D.roll_item(12, 200, 1 + i % 3))
		G.place(P.inv, G.INV.x, G.INV.y, D.mk_rune(3)); G.P.sp = 5; G.P.kp = 2
		P.merc = {"hired":1,"dead":0,"hp":null,"eq":{},"name":"궁수 세린"}; G.mk_merc()
		panel.open(_shot.panel)
		if _shot.has("tip"): panel.show_tip(P.inv[0], "inv", "")
	if _frames == int(_shot.get("frames", "40")):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_shot.shot)
		get_tree().quit()

# ---------- soak test bot: godot --headless -- --bot=4000 ----------
var _bot := 0
func _bot_step() -> void:
	if _shot.has("d2test") and _bot == 0:
		_bot = 1; _d2test(); get_tree().quit(); return
	if _shot.has("loadtest") and _bot == 0:
		_bot = 1
		G.slot = "zz_loadtest"
		G.start(false); G.P.gold = 777; G.P.merc = {"hired":1,"dead":0,"hp":null,"eq":{},"name":"궁수 하나"}; G.mk_merc()
		var it := D.mk_item("sword", 0, 5); it.sk = 2; it.so = []; G.place(G.P.inv, G.INV.x, G.INV.y, it); G.insert_rune(D.mk_rune(1), it); G.place(G.P.stash, 10, 6, D.mk_rune(2))
		G.P.q.den = 2; G.save_game()
		G.start(true)
		print("LOAD gold=", G.P.gold, " merc=", G.merc.get("name"), " inv=", G.P.inv.size(), " so=", G.P.inv[0].so, " stash=", G.P.stash.size(), " q=", G.P.q, " eq=", G.P.eq.keys())
		G.claim_quests("elder"); print("kp after den reward ", G.P.kp)
		G.delete_char("zz_loadtest")
		get_tree().quit(); return
	if not _shot.has("bot"): return
	_bot += 1
	if _bot == 2:
		hud.mode = "play"; G.start(false); G.P.lvl = 12; G.P.kp = 12; G.auto_skills(); G.P.life = G.P.st.maxLife
		_to_moor()
	if _bot < 3: return
	if G.pl.dead: hud.dead_lost = -1; G.respawn(); _to_moor(); return
	G.P.life = maxf(G.P.life, G.P.st.maxLife * .5)
	var tgt = G.nearest_mon(400)
	if tgt != null and G._d(tgt, G.pl) > 2.5 and G.free_at(tgt.x + .8, tgt.y, G.pl.r):
		G.pl.x = tgt.x + .8; G.pl.y = tgt.y
	var goal := Vector2(G.area.map.get("stairs", G.area.map.start)) if tgt == null else Vector2(tgt.x, tgt.y)
	if tgt == null and G.area.map.has("far") and G.area.map.far is Dictionary and G.area.map.far.has("cx"): goal = Vector2(G.area.map.far.cx, G.area.map.far.cy)
	var dv := goal - Vector2(G.pl.x, G.pl.y)
	var sv := D.iso(dv.x, dv.y).normalized()
	G.inp.jx = sv.x if dv.length() > 1.2 else 0.0; G.inp.jy = sv.y if dv.length() > 1.2 else 0.0
	if tgt != null and dv.length() < 3: G.act("atk")
	if _bot % 90 == 0: G.act(randi() % 4)
	if _bot % 40 == 0 and G.ctx_act != null and G.ctx_act.type in ["loot", "obj"]: G.interact()
	if _bot % 400 == 0: G.drink("h"); G.P.mana = G.P.st.maxMana
	if _bot % 600 == 0:
		var tour := [8, 4, 9, 13, 10, 5, 11, 12, 18, 21, 25, 27, 28, 29, 32, 33, 34, 37, 38, 40, 47, 49, 55, 56, 60, 43, 62, 64, 65, 58, 61, 0]
		var nx: int = tour[(_bot / 600) % tour.size()]
		G.travel(nx, "start"); print("TOUR ", nx, " ", G.area.name, " rooms ", G.area.map.rooms.size(), " mons ", G.area.mons.size(), " links ", G.area.map.get("links", []).map(func(l): return l.to), " wps ", G.area.map.get("wps", {}).keys())
	if _bot % 700 == 350:
		for pg in ["inv","char","skills","quest","shop","stash","smith","merc","gamble","sage","wp","cfg"]:
			for itab in ["bag","charm","cube"]:
				panel.inv_tab = itab; panel.open(pg)
				if not G.P.inv.is_empty(): panel.show_tip(G.P.inv[0], "inv", "")
				panel.close()
			panel.open(pg)
			if not G.P.inv.is_empty(): panel.show_tip(G.P.inv[0], "inv", "")
			panel.close()
		G.claim_quests("")
		if not G.P.inv.is_empty():
			var it: Dictionary = G.P.inv[0]
			if D.BASES[it.b].has("slot"): G.equip(it)
		G.cube(G.P.inv.slice(0, 3))
		if G.merc.is_empty(): G.P.gold += 5000; G.hire_merc()
	if _bot % 500 == 0: print("bot ", _bot, " floor ", G.area.floor, " lvl ", G.P.lvl, " mons ", G.area.mons.size(), " loot ", G.area.loot.size(), " inv ", G.P.inv.size())
	if _bot >= int(_shot.bot): get_tree().quit()

## 메뉴 화면 캡처: godot -- --menushots=/out/dir
var _ms_i := -1
var _ms_w := 0
var _ms_busy := false
func _menu_shots() -> void:
	if not _shot.has("menushots") or _ms_busy: return
	var steps := [
		["m0_intro", func(): menu.t = 3.8],
		["m1_main", func(): menu.show_page("main")],
		["m2_chars", func(): menu.show_page("chars")],
		["m3_create", func(): menu.sel_cls = "bar"; menu.show_page("create")],
		["m4_create_sor", func(): menu.sel_cls = "sor"; menu.show_page("create")],
		["m5_diff", func(): menu.sel_char = G.list_chars(false)[0].id if G.list_chars(false).size() else ""; menu.show_page("diff")],
		["m6_options", func(): menu.show_page("options")],
		["m7_sandbox", func(): menu.show_page("sandbox")],
		["m8_sim", func(): menu.show_page("sim"); menu.sim.n = 2000; menu._run_sim()],
		["m9_game", func(): menu._launch(func(): G.start_new("카일", "bar", 0, false, 1))],
	]
	if _ms_i == -1:
		DirAccess.make_dir_recursive_absolute(_shot.menushots)
		if G.list_chars(false).is_empty(): G.start_new("세린", "bar", 0, false, 7); G.save_game(); G.running = false
		_ms_i = 0; steps[0][1].call(); _ms_w = 0; return
	_ms_w += 1
	if _ms_w < 12: return
	_ms_busy = true
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shot.menushots + "/" + steps[_ms_i][0] + ".png")
	_ms_i += 1; _ms_w = 0; _ms_busy = false
	if _ms_i >= steps.size(): get_tree().quit(); return
	steps[_ms_i][1].call()

## 원칙 데이터 검증: godot --headless -- --d2test
func _d2test() -> void:
	var t0 := Time.get_ticks_msec()
	for id in ["zombie1", "cinder1", "quillrat1", "cindershaman1", "crowbride", "matron"]:
		for d in 3:
			var lv := DB.mon_level(id, d, 2)
			var st := DB.mon_stats(id, d, lv)
			print("MON %s(%s) %s lv%d hp%s dmg%s xp%d vel%d" % [DB.mon_name(id), id, DB.DIFF_NAME[d], lv, st.hp, st.d1, st.xp, st.vel])
	print("load ms ", Time.get_ticks_msec() - t0)
	# 핏빛 황야 재꼬마 10000마리
	var cnt := {}
	var n := 10000
	t0 = Time.get_ticks_msec()
	for i in n:
		for it in DB.kill_drops("cinder1", 0, 1):
			var k: String = "gold" if it.code == "gld" else it.q
			if it.code != "gld" and DB.base_kind(it.code) == "m" and it.q == "normal": k = "misc:" + it.code
			cnt[k] = cnt.get(k, 0) + 1
	print("Cinder x%d (%dms): %s" % [n, Time.get_ticks_msec() - t0, cnt])
	# 원장 퀘스트 드랍 20회
	var qc := {}
	for i in 20:
		for it in DB.kill_drops("matron", 0, 12, 0, 0, 15):
			qc[it.q] = qc.get(it.q, 0) + 1
	print("Matron x20: ", qc)
	# 아이템 표시 견본
	for code in ["hax", "lea", "rin", "amu", "cap", "ssd"]:
		var it := DB.make_item(code, 30, 300)
		it.id = true
		print("ITEM ", DB.item_lines(it, 20))
	for i in 400:
		var it := DB.make_item(["lea", "cap", "lgl", "lbt", "hax", "ssd", "buc"][i % 7], 60, 2000)
		if it.q in ["unique", "set"]:
			it.id = true
			print("U/S ", DB.item_lines(it, 30));
			break
	print("RUNE ", DB.base_name("r08"))
	print("EXP lv2 ", DB.exp_for(2), " lv10 ", DB.exp_for(10), " lv99 ", DB.exp_for(99))
	print("BAR ", DB.char_row("bar").get("str"), " ", DB.class_name_ko("bar"), " ", DB.skill_name("내려찍기"), " ", DB.area_name(2))
	# 2단계 검증: 광전사 레벨별 수치 + 스킬 수치
	G.slot = ""; G.pending = {"name": "검증", "cls": "bar"}; G.start(false)
	for L in [1, 2, 6, 12]:
		G.P.lvl = L; G.recalc()
		print("BARB lv%d life %d mana %d sta %d ar %d def %d" % [L, G.P.st.maxLife, G.P.st.maxMana, G.P.st.maxSta, G.P.st.ar, G.P.st.def])
	G.P.base.vit += 10; G.P.base.ene += 5; G.recalc()
	print("BARB lv12 +10vit +5ene life %d mana %d sta %d" % [G.P.st.maxLife, G.P.st.maxMana, G.P.st.maxSta])
	for k in ["내려찍기", "두 번 베기", "머리 울리기", "뛰어넘기", "덮쳐 찍기", "불티 맴돌이", "몸 사르기", "잿불 난타", "칼 손버릇", "굳은살", "가벼운 발", "그을린 살갗", "짐승 울음", "버티라는 외침", "모닥불 맹세", "기죽이는 외침", "땅울림 외침", "해골 허수아비", "주머니 뒤지기"]:
		var i: int = G.sks.idx(k)
		G.P.sk[i] = 1
		print("SK %s(%s) L1: %s | L20: %s" % [D.SK[i].n, k, " / ".join(G.sks.desc(i, 1)), " / ".join(G.sks.desc(i, 20))])
	var cc := {}
	for i in 300:
		var x := D.roll_d2(12, 0, 0); cc[x.d2.code] = cc.get(x.d2.code, 0) + 1
	print("ROLL12 ", cc)
	# 3단계: 원칙 아이템 — 룬워드 '강철'(티르+엘, 2소켓 검)
	var sw: Dictionary = D.d2_item("ssd", 10); sw.sk = 2; sw.so = []
	G.P.inv = []; G.place(G.P.inv, G.INV.x, G.INV.y, sw)
	var tir := D.rune_d2(2); var el := D.rune_d2(0)
	G.place(G.P.inv, G.INV.x, G.INV.y, tir); G.place(G.P.inv, G.INV.x, G.INV.y, el)
	G.insert_sock(tir, sw); G.insert_sock(el, sw)
	print("RW ", sw.get("rw", "-"), " name ", sw.n, " m ", sw.m)
	print("TIP ", panel.tip_d2(sw).replace("\n", " | "))
	var mi := D.roll_d2(20, 300, 2); print("RARE unid ", mi.n, " m ", mi.m); G.P.scr = {"isc": 1}; G.identify(mi); print("RARE id ", mi.n, " m ", mi.m)
	G.P.eq.weapon = sw; G.recalc(); print("EQ dmg ", G.P.st.dmin, "-", G.P.st.dmax, " ias ", G.P.st.ias, " ar ", G.P.st.ar)
	G.P.sk[G.sks.idx("머리 울리기")] = 10
	print("BASH L1 w/ Stun 10 synergy: ", " / ".join(G.sks.desc(G.sks.idx("내려찍기"), 1)))
	# 3c: 참·큐브·상인·도박·수리·성소
	var ch := D.from_d2(DB.make_item("cm3", 40, 0, {"Magic": 1024})); ch.d2.id = true; D.refresh_d2(ch)
	G.recalc(); var l0: int = G.P.st.maxLife
	G.P.charms = []; G.place(G.P.charms, G.CHARM.x, G.CHARM.y, ch); G.recalc()
	print("CHARM ", ch.n, " m ", ch.m, " life ", l0, " -> ", G.P.st.maxLife, " is_charm ", G.is_charm(ch))
	G.P.cube = 1; G.P.cubebox = []
	for i in 3: G.place(G.P.cubebox, G.CUBE.x, G.CUBE.y, D.rune_d2(0))
	G.cube(G.P.cubebox.duplicate(), G.P.cubebox, G.CUBE.x, G.CUBE.y); print("CUBE box -> ", G.P.cubebox.map(func(i): return i.n))
	for v in ["재", "땜", "떠"]:
		var vs := DB.vendor_stock(v, 8); var cs := {}
		for d in vs: cs[d.code + ("*" if d.q == "magic" else "")] = 1
		print("VENDOR ", v, " ", vs.size(), " ", cs.keys())
	G.P.lvl = 20; G.P.gold = 2000000; G.refresh_stock()
	var gq := {}
	for i in 400:
		var gi: Dictionary = G.stocks.gamble[i % G.stocks.gamble.size()]
		var d := DB.gamble_roll(gi.d2.code, 20); gq[d.q] = gq.get(d.q, 0) + 1
	print("GAMBLE list ", G.stocks.gamble.size(), " price ring ", DB.gamble_price("rin", 20), " cap ", DB.gamble_price("cap", 20), " q ", gq)
	G.P.eq.weapon.d2.dur[0] = 0; G.recalc(); print("BROKEN dmg ", G.P.st.dmin, "-", G.P.st.dmax, " repair ", G.repair_all_cost()); G.repair_all(); print("REPAIRED dmg ", G.P.st.dmin, "-", G.P.st.dmax, " dur ", G.P.eq.weapon.d2.dur)
	G.travel(0, "start")
	for k in range(1, 23):
		var o := {"k":"shrine","x":G.pl.x,"y":G.pl.y,"sk":k,"used":false}
		if k == 17: continue
		G.shrine_fx(o, 10)
		if G.P.get("shr") != null and G.P.shr.t > 0: print("SHRINE ", k, " ", G.P.shr.n, " ar ", G.P.st.ar, " allsk ", G.P.st.allskill, " res ", G.P.st.res)
	var sc := {}
	for i in 1000: var kk := D.pick_shrine(5); sc[kk] = sc.get(kk, 0) + 1
	print("SHRINE pick lv5 ", sc)
	# 기본 시스템: 시작 아이템·벨트·물약·귀환 주문서·시체·용병·몬스터 속성·금화 한도
	G.slot = ""; G.pending = {"name": "검증2", "cls": "bar"}; G.start(false)
	print("KIT eq ", G.P.eq.keys().map(func(k): return G.P.eq[k].n), " belt ", G.P.belt, " scr ", G.P.scr, " rows ", G.belt_rows())
	G.P.life = 10; G.drink("h"); var hr: Dictionary = G.pl.heal; print("POT hp1 heal total ", hr.rate * hr.t, " over ", hr.t, "s  belt ", G.P.belt)
	G.P.eq.belt = D.d2_item("lbl", 1); G.recalc(); print("SASH rows ", G.belt_rows())
	for i in 9: G.get_pot("mp1", false)
	print("BELT after 9 mp1 ", G.P.belt, " inv pots ", G.P.inv.filter(func(i): return i.has("d2") and G.is_pot(i.d2.code)).size())
	G.P.eq.erase("belt"); G.recalc(); print("NO BELT ", G.P.belt, " inv ", G.P.inv.size())
	for id in [0, 1]:
		for lv in [3, 10, 30, 40]:
			var B: Dictionary = G.merc_base(id, lv); print("MERC id%d lv%d hp %d def %d ar %d dmg %d-%d res %d %s L%d %d%% price %d" % [id, lv, B.hp, B.def, B.ar, B.dmin, B.dmax, B.res, B.skill, B.sk_lv, B.sk_ch, G.merc_price(id, lv)])
	G.P.gold = 99999; G.refresh_merc_list(); G.hire(G.merc_list[0]); print("HIRED ", G.merc.name, " lvl ", G.merc.lvl, " skill ", G.merc.skill)
	var mm = G.spawn_d2(G.area, "cinder1", 2, G.pl.x + 3, G.pl.y, 997, 2); print("UNIQUE ", mm.name, " mods ", mm.mods)
	var mc = G.spawn_d2(G.area, "cinder1", 1, G.pl.x + 3, G.pl.y + 1, 996, 2); print("CHAMP ", mc.name)
	G.P.gold = 0; G.pick_up({"kind":"gold","amt":999999,"x":G.pl.x,"y":G.pl.y}); print("GOLD cap ", G.P.gold, " = ", G.gold_cap())
	G.P.scr.tsc = 0; G.area = G.areas.get(0, G.area); G.pl.x += 30; G.town_portal(); print("TP w/o scroll cast ", G.pl.cast)
	G.P.eq.weapon = D.d2_item("hax", 1); G.recalc(); G.die(); print("DIED corpses ", G.P.corpses.size(), " eq ", G.P.eq.keys(), " objs corpse ", G.area.objs.filter(func(o): return o.k == "corpse").size())
	var co = G.area.objs.filter(func(o): return o.k == "corpse")[0]; G.pl.dead = false; G.use_obj(co); print("RECOVER eq ", G.P.eq.keys(), " corpses ", G.P.corpses.size())
	# 액트 1 임무 사슬: 그을린 나무 → 해독 → 돌무덤 → 불타는 마을 → 케일 구출 → 보상
	G.P.q.keeper = 0; G.P.qf = {}
	G.travel(5, "start"); var tr = G.area.objs.filter(func(o): return o.k == "tree")[0]; G.use_obj(tr)
	G.claim_quests("healer"); print("Keeper q ", G.P.q.keeper, " qf ", G.P.qf)
	G.travel(4, "start")
	for o in G.area.objs.filter(func(o): return o.k == "cairn"): G.use_obj(o)
	print("CAIRN links ", G.area.map.links.map(func(l): return l.to), " qf ", G.P.qf)
	G.travel(38, "link", 4); var cg = G.area.objs.filter(func(o): return o.k == "cage")[0]; G.use_obj(cg)
	G.claim_quests("healer"); print("Keeper done q ", G.P.q.keeper, " town elder ", G.get_area(0).npcs.any(func(n): return n.k == "elder"))
	var gri = G.area.mons.filter(func(m): return m.get("su", "") == "Mayor"); print("Mayor ", gri.size(), " ", gri[0].name if gri.size() else "-")
	G.travel(25, "start"); var co2 = G.area.mons.filter(func(m): return m.get("su", "") == "The Stargazer")
	print("Stargazer ", co2.size(), " tc ", co2[0].tc if co2.size() else "-")
	var cd := {}
	for i in 30:
		for d in DB.kill_drops("corruptrogue3", 0, 11, 2, 0, 10, "Stargazer"): cd[d.code] = cd.get(d.code, 0) + 1
	print("Stargazer drops x30 ", cd)
	if co2.size(): G.kill(co2[0]); print("TOWER q ", G.P.q.tower)
	G.travel(37, "start"); var an = G.area.mons.filter(func(m): return m.get("su", "") == "Matron"); print("Matron ", an.size(), " hp ", an[0].hp if an.size() else 0)
	if an.size(): G.kill(an[0]); G.claim_quests("caravan"); print("BOSS q ", G.P.q.boss)
	G.P.keys = 1; var lc := {"k":"lchest","x":G.pl.x,"y":G.pl.y,"used":false}; G.use_obj(lc); print("LCHEST used ", lc.used, " keys ", G.P.keys, " loot ", G.area.loot.size())
	# 큐브 조합 (cubemain.txt)
	var mk := func(c: String, q := "normal") -> Dictionary:
		var d: Dictionary
		if q == "magic": d = DB.make_item(c, 20, 0, {"Magic": 1024})
		else:
			d = {"code": c, "ilvl": 20, "q": "normal", "props": [], "id": true, "sock": 0, "eth": false}; d = DB._finish(d)
		d.id = true; return D.from_d2(d)
	var tests := [["3 이빠진 자수정", ["gcv", "gcv", "gcv"]], ["물약 3+3+이빠진 보석", ["hp1", "hp1", "hp1", "mp1", "mp1", "mp1", "gcr"]], ["노말 무기 소켓", ["ssd", "r08", "r11", "gpv"]],
		["마법 아이템 재굴림", ["ring:magic", "gpr", "gpb", "gpg"]], ["피의 반지(제작)", ["ring:magic", "jew", "r12", "gpr"]], ["3 탈 룬", ["r07", "r07", "r07"]], ["오르트+무기 수리", ["ssd", "r09"]]]
	for t in tests:
		var box := []
		for c in t[1]:
			var ccode: String = c
			var it: Dictionary = mk.call("rin", "magic") if ccode == "ring:magic" else mk.call(ccode)
			if ccode == "jew": it = mk.call("jew", "magic")
			G.place(box, 3, 4, it)
		var before: String = box[0].n
		G.cube(box.duplicate(), box, 3, 4)
		print("CUBE ", t[0], " : ", before, " -> ", box.map(func(i): return i.n + ("[소켓%d]" % i.sk if i.has("sk") else "") + (" 제작" if i.d2.get("crafted", false) else "")))
	G.P.eq = {}; var tw: Dictionary = mk.call("ssd"); tw.d2.props.append({"s": "item_crushingblow", "v": 100}); tw.d2.props.append({"s": "item_openwounds", "v": 100}); tw.d2.props.append({"s": "item_healafterkill", "v": 7}); D.refresh_d2(tw); G.P.eq.weapon = tw; G.recalc()
	var tm = G.spawn_d2(G.area, "cinder1", 1, G.pl.x + 1, G.pl.y, 993, 2); tm.def = 0; var hp0: float = tm.hp
	for i in 5: G.strike(tm, 1)
	print("STATS cb ", G.P.st.cb, " ow ", G.P.st.ow, " laek ", G.P.st.laek, " mon hp ", hp0, " -> ", tm.hp, " bleed ", tm.has("bleed"))
	# 액트 2
	G.P.q.boss = 3; G.travel(0, "start"); G.P.act = 2; G.travel(40, "start")
	print("ACT2 town ", G.area.name, " zone ", G.zone_now(), " in_town ", G.in_town(), " npcs ", G.area.npcs.map(func(n): return n.n), " links ", G.area.map.links.map(func(l): return l.to), " wps ", G.area.map.wps.keys())
	G.refresh_merc_list(); print("MERC2 ", G.merc_list.map(func(c): return "%s L%d %s %d" % [c.name, c.lvl, G.merc_base(c.id, c.lvl, c.act).skill, c.price]))
	G.P.gold = 99999; var c2 = G.merc_list[0]; G.hire(c2); var d0: int = G.P.st.def; var ar0: int = G.P.st.ar
	print("HIRED2 ", G.merc.name, " melee ", G.merc.melee, " aura ", G.merc_aura(), " def ", G.P.st.def, " ar ", G.P.st.ar)
	G.refresh_stock(); print("VEND2 ", G.trade.keys(), " magic ", G.trade.magic.w.size() + G.trade.magic.m.size())
	G.travel(49, "start"); var ra = G.area.mons.filter(func(m): return m.get("su", "") == "Embalmer"); print("Embalmer ", ra.size())
	if ra.size(): G.kill(ra[0]); G.claim_quests("dye"); print("RAD q ", G.P.q.embalmer)
	G.P.cube = 0; G.travel(60, "start"); var hc = G.area.objs.filter(func(o): return o.k == "hchest"); print("HCHEST ", hc.size())
	if hc.size(): G.use_obj(hc[0]); print("cube loot ", G.area.loot.filter(func(l): return l.kind == "item" and G.is_cube(l.it)).size())
	G.travel(43, "start"); print("A2B links ", G.area.map.links.map(func(l): return l.to), " wps ", G.area.map.wps.keys(), " mons ", G.area.mons.size())
	G.P.act = 1
	# 포털·원거리·세트·무기 바꾸기
	G.travel(4, "start"); G.P.scr.tsc = 3; G.open_portal(); var bp = G.area.objs.filter(func(o): return o.k == "bportal" and not o.used)
	print("PORTAL objs here ", bp.size(), " town ", G.get_area(0).objs.filter(func(o): return o.k == "bportal" and not o.used).size())
	G.use_obj(bp[0]); print("IN TOWN ", G.in_town()); var tb = G.get_area(0).objs.filter(func(o): return o.k == "bportal" and not o.used)[0]; G.use_obj(tb); print("BACK zone ", G.zone_now())
	G.P.eq = {}; G.P.eq.weapon = D.d2_item("sbw", 1); G.equip(D.d2_item("aqv", 1)); G.recalc()
	print("BOW eq ", G.P.eq.keys(), " rng ", G.P.st.rng, " ammo ", G.ammo_item().d2.qty if G.ammo_item() else -1, " dmg ", G.P.st.dmin, "-", G.P.st.dmax)
	var mm2 = G.spawn_d2(G.area, "cinder1", 0, G.pl.x + 5, G.pl.y, 994, 4); G.pl.actT = 0; G.act("atk"); print("SHOT proj ", G.area.proj.filter(func(p): return p.get("own") == "pl").size(), " ammo ", G.ammo_item().d2.qty)
	G.swap_weapons(); print("SWAP set ", G.P.wset, " eq ", G.P.eq.keys(), " eq2 ", G.P.eq2.keys()); G.swap_weapons()
	G.P.eq = {}; G.P.eq.weapon = D.d2_item("tax", 1); G.recalc(); print("THROW rng ", G.P.st.rng, " qty ", G.P.eq.weapon.d2.get("qty"), " dmg ", G.P.st.dmin, "-", G.P.st.dmax)
	var si := []
	for r in DB.tab("setitems"):
		if str(r.get("set", "")) == "Civerb's Vestments": si.append(r)
	G.P.eq = {}
	for r in si:
		var d := {"code": r.item, "ilvl": 30, "q": "set", "props": [], "id": true, "sock": 0, "eth": false, "set_item": r.index, "set_name": r.set}
		var fd := DB._finish(d); fd.id = true; var it := D.from_d2(fd); var sl: String = D.BASES[it.b].slot
		if sl == "ring": sl = "ring1"
		G.P.eq[sl] = it
	G.recalc(); print("SET sigon ", G.set_info, " mods ", G.set_mods_cache)

func _smp_zoo() -> void:
	_to_moor()
	var ids := ["cinder1", "cindershaman1", "quillrat1", "corruptrogue1", "cr_archer1", "goatman1", "zombie2", "crowbride"]
	for i in ids.size():
		var mm = G.spawn_d2(G.area, ids[i], 0 if i < 7 else 3, G.pl.x + 2.0 + (i % 4) * 1.3, G.pl.y - 1.5 + (i / 4) * 2.2, 998, 2)
		mm.aggro = false; mm.fx = -1; mm.fy = .3

## 시험용: 핏빛 황야의 공터로 이동
func _to_moor() -> void:
	G.travel(0, "start")
	for r in G.area.map.rooms:
		if r.get("z", 0) == 2:
			G.enter(G.area, r.cx + .5, r.cy + .5); return

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if panel.visible: panel.close()
		elif hud.big_map: hud.big_map = false
		G.save_game()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		G.save_game()

# ---------- one-launch sample capture: godot -- --samples=/out/dir (all key screens in one run) ----------
var _smp := []
var _smp_i := -1
var _smp_wait := 0
var _smp_busy := false
func _smp_setup() -> void:
	var out: String = _shot.samples
	DirAccess.make_dir_recursive_absolute(out)
	var fight := func():
		for i in 3:
			var m = G.spawn_d2(G.area, ["zombie1","cinder1","quillrat1"][i], i % 2, G.pl.x + 1.4 + i*.6, G.pl.y + 1.2 - i*.5, 999, 2); m.aggro = false
	_smp = [
		["town", func(): G.travel(0, "start")],
		["field_fight", func(): _smp_zoo()],
		["field_map", func(): hud.big_map = true; G.area.exp.fill(1)],
		["den_cave", func(): hud.big_map = false; G.travel(8, "entrance")],
		["crypt_whirl", func(): hud.big_map = false; hud.menu_open = true; fight.call(); G.pl.actT = 0; G.act(1)],
		["automap", func(): hud.big_map = true; G.area.exp.fill(1)],
		["panel_inv", func(): hud.big_map = false; panel.open("inv")],
		["panel_char", func(): panel.open("char")],
		["panel_skills", func(): panel.open("skills")],
		["panel_tip", func(): panel.open("inv"); panel.show_tip(G.P.inv[0], "inv", "")],
		["panel_charm", func(): panel.close(); panel.inv_tab = "charm"; panel.open("inv")],
		["panel_cube", func(): panel.close(); panel.inv_tab = "cube"; panel.open("inv")],
		["panel_shop", func(): panel.close(); panel.inv_tab = "bag"; panel.open("shop")],
		["panel_smith", func(): panel.close(); panel.open("smith")],
		["panel_gamble", func(): panel.close(); panel.open("gamble")],
		["panel_sage", func(): panel.close(); panel.open("sage")],
		["panel_merc", func(): panel.close(); G.merc = {}; G.P.merc = null; G.refresh_merc_list(); panel.open("merc")],
		["fight_mods", func(): panel.close(); _smp_zoo(); var u = G.spawn_d2(G.area, "cinder1", 2, G.pl.x + 1.5, G.pl.y + 1.0, 995, 2); G.target = u; G.target_t = 9],
		["town_npcs", func(): panel.close(); G.travel(0, "start"); G.pl.x = G.TOWN_FIRE.x; G.pl.y = G.TOWN_FIRE.y + 1.0],
		["panel_quest", func(): panel.close(); G.P.q.den = 3; G.P.q.raven = 2; G.P.q.keeper = 1; G.P.qf = {"scroll": 1}; panel.sel_quest = 2; panel.open("quest")],
		["panel_stash", func(): panel.close(); G.shared.gems = {"gcv": 3, "gfr": 2, "gsb": 1, "glw": 1, "skc": 5}; G.shared.runes = {"r01": 4, "r02": 2, "r08": 1}; panel.stash_tab = "gems"; panel.open("stash")],
		["panel_stash_runes", func(): panel.close(); panel.stash_tab = "runes"; panel.open("stash")],
		["panel_test", func(): panel.close(); G.P.sandbox = true; panel.open("test")],
		["menu_slide", func(): panel.close(); G.P.sandbox = false; hud.menu_open = true; hud.menu_k = 1.0],
		["stony_cairn", func(): hud.menu_open = false; G.travel(4, "start"); var c: Vector2 = G.area.map.spots.cairn; G.enter(G.area, c.x + 2, c.y + 4)],
		["dark_wood", func(): G.travel(5, "start"); var t: Vector2 = G.area.map.spots.tree; G.enter(G.area, t.x + 1, t.y + 3)],
		["burning", func(): G.travel(38, "start"); var c: Vector2 = G.area.map.spots.cage; G.enter(G.area, c.x, c.y + 4)],
		["cloister", func(): G.travel(27, "wp", 27)],
		["catacombs", func(): G.travel(34, "start")],
		["act2_town", func(): panel.close(); G.P.act = 2; G.travel(40, "start")],
		["act2_town2", func(): hud.big_map = true; G.area.exp.fill(1)],
		["act2_palace", func(): hud.big_map = false; var np: Dictionary = G.area.map.npc_pos; G.enter(G.area, np.water.x, np.water.y + 4)],
		["act2_west", func(): var np: Dictionary = G.area.map.npc_pos; G.enter(G.area, np.dye.x + 3, np.dye.y + 3)],
		["act2_docks", func(): var np: Dictionary = G.area.map.npc_pos; G.enter(G.area, np.ferry.x - 2, np.ferry.y - 4)],
		["act2_rocky", func(): var r: Array = G.area.map.rooms.filter(func(q): return q.z == 41); G.enter(G.area, r[0].cx + .5, r[0].cy + .5)],
		["act2_merc", func(): G.merc = {}; G.P.merc = null; G.refresh_merc_list(); panel.open("merc")],
		["act2_sewer", func(): panel.close(); G.travel(47, "start")],
		["act2_oasis", func(): G.travel(43, "start")],
		["shop_tabs", func(): G.P.act = 1; G.travel(0, "start"); panel.vtab = "a"; panel.open("smith"); panel.vtab = "a"; panel.render()],
	]

func _smp_step() -> void:
	if not _shot.has("samples"): return
	if _smp_i == -1:
		_smp_i = 0; _smp_setup()
		hud.mode = "play"; G.start(false)
		G.P.lvl = 14; G.P.kp = 14; G.auto_skills(); G.P.sp = 5; G.P.kp = 2
		for i in 14: G.place(G.P.inv, G.INV.x, G.INV.y, D.roll_item(12, 200, 1 + i % 3))
		for c in ["cm1", "cm2", "cm3", "cm1"]:
			var ch := D.from_d2(DB.make_item(c, 40, 0, {"Magic": 1024})); ch.d2.id = true; D.refresh_d2(ch)
			G.place(G.P.charms if c != "cm2" else G.P.inv, G.CHARM.x if c != "cm2" else G.INV.x, G.CHARM.y if c != "cm2" else G.INV.y, ch)
		G.P.cube = 1
		for i in 3: G.place(G.P.cubebox, G.CUBE.x, G.CUBE.y, D.rune_d2(1))
		G.P.gold = 25000; G.P.eq.belt = D.d2_item("mbl", 5); G.P.belt = [["hp1", "hp1", "hp2"], ["mp1", "mp1"], ["rvs"], ["hp3", "hp3", "hp3"]]; G.recalc()
		G.P.merc = {"hired":1,"dead":0,"hp":null,"eq":{},"name":"궁수 세린"}; G.mk_merc()
		_smp[0][1].call(); _smp_wait = 0
		return
	if _smp_busy: return
	_smp_wait += 1
	if _smp_wait < 14: return      # let lights/anims settle a few frames
	_smp_busy = true
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shot.samples + "/" + _smp[_smp_i][0] + ".png")
	if panel.visible and _smp_i + 1 < _smp.size() and not _smp[_smp_i + 1][0].begins_with("panel"): panel.close()
	_smp_i += 1; _smp_wait = 0; _smp_busy = false
	if _smp_i >= _smp.size(): get_tree().quit(); return
	_smp[_smp_i][1].call()
