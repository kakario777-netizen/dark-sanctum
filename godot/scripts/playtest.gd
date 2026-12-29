extends Node
## 자동 플레이 테스트: godot -- --playtest=/out/dir [--only=03]
## 인트로부터 실제 조작처럼 진행하며 테스트마다 몇 장씩 찍고 통과/실패를 남긴다.
## 결과: <out>/<테스트>/<번호>_<이름>.png, <out>/result.md, 출력 줄 "PT ..."

var main
var out := ""
var cur := ""
var shot_n := 0
var fails := 0
var md := PackedStringArray()

func run(m, dir: String, only: String) -> void:
	main = m; out = dir
	DirAccess.make_dir_recursive_absolute(out)
	G.toast_msg.connect(func(t): print("PT TOAST ", cur, " ", t))
	md.append("| 테스트 | 결과 | 내용 |"); md.append("|---|---|---|")
	var tests := [
		["01_인트로메뉴", t_intro], ["02_새게임시작", t_newgame], ["03_마을걷기", t_walk],
		["04_필드전투", t_fight], ["05_기술", t_skills], ["06_갑옷단계", t_tiers],
		["07_피격죽음", t_death], ["08_던전이동", t_dungeons], ["09_창화면", t_panels],
		["10_이어하기_난이도", t_continue], ["11_먼거리이동", t_far],
	]
	for t in tests:
		if only != "" and not str(t[0]).begins_with(only): continue
		cur = t[0]; shot_n = 0
		DirAccess.make_dir_recursive_absolute(out + "/" + cur)
		print("PT START ", cur)
		var f0 := fails
		await t[1].call()
		md.append("| %s | %s | |" % [cur, "통과" if fails == f0 else "실패 %d" % (fails - f0)])
	var f := FileAccess.open(out + "/result.md", FileAccess.WRITE)
	f.store_string("\n".join(md) + "\n"); f.close()
	print("PT SFX 없는파일=", Sfx.missing, " 안난소리=", Sfx.S.keys().filter(func(k): return not Sfx.count.has(k)), " 횟수=", Sfx.count)
	print("PT DONE fails=", fails)
	get_tree().quit(1 if fails > 0 else 0)

# ---------- 도구
func wait(n: int) -> void:
	for i in n: await get_tree().process_frame
func secs(s: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < s * 1000.0: await get_tree().process_frame
## 게임 시계 기준 기다리기 (느린 컴퓨터에서도 동작이 끝까지 진행되게)
func gsecs(s: float) -> void:
	var t0: float = G.time; var w := Time.get_ticks_msec()
	while G.time - t0 < s and Time.get_ticks_msec() - w < s * 8000.0: await get_tree().process_frame
func shot(name: String) -> void:
	var w := Time.get_ticks_msec()                 # 로딩 카드가 가리면 사라질 때까지
	while get_tree().get_nodes_in_group("loadcard").any(func(c): return c.visible) and Time.get_ticks_msec() - w < 8000: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	shot_n += 1
	get_viewport().get_texture().get_image().save_png("%s/%s/%d_%s.png" % [out, cur, shot_n, name])
func check(ok: bool, what: String) -> void:
	if ok: print("PT OK   ", cur, " ", what)
	else:
		fails += 1; print("PT FAIL ", cur, " ", what); md.append("| %s | 실패 | %s |" % [cur, what])
## 실제 키보드 입력처럼 누르기 (WASD·스페이스)
var _held := []
func key(k: int, down: bool) -> void:
	var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = down
	Input.parse_input_event(e)
	if down and k not in _held: _held.append(k)
	elif not down: _held.erase(k)
func hold(jx: float, jy: float, s: float) -> void:
	release()
	if jx > .3: key(KEY_D, true)
	if jx < -.3: key(KEY_A, true)
	if jy > .3: key(KEY_S, true)
	if jy < -.3: key(KEY_W, true)
	await secs(s)
func release() -> void:
	for k in _held.duplicate(): key(k, false)
## 마을 밖 들판(핏빛 황야)으로
func to_field() -> void:
	G.travel(0, "start")
	for r in G.area.map.rooms:
		if r.get("z", 0) == 2: G.enter(G.area, r.cx + .5, r.cy + .5); break
	await secs(1.0)
func near_spawn(ids: Array, d := 1.6) -> Array:
	var r := []
	for i in ids.size():
		var a := TAU * i / ids.size()
		var m = G.spawn_d2(G.area, ids[i], 0, G.pl.x + cos(a) * d, G.pl.y + sin(a) * d, 900 + i, 2)
		r.append(m)
	return r

# ---------- 01 인트로·메뉴
func t_intro() -> void:
	var mn = main.menu
	mn.visible = true
	mn.t = 0.5; await wait(10); await shot("인트로_시작")
	mn.t = 3.8; await wait(10); await shot("인트로_끝")
	if G.list_chars(false).is_empty(): G.start_new("세린", "bar", 0, false, 7); G.save_game(); G.running = false
	mn.last_err = "[지난 실행이 여기서 멈춤] 게임 시작 중 (c1)\nSCRIPT ERROR: 예시 오류"
	mn.show_page("options"); await wait(12); await shot("설정_오류버튼")
	check(_find_btn(mn, "오류 기록 보기 (있음)") != null, "설정에 오류 기록 버튼")
	mn.show_page("errlog"); await wait(12); await shot("오류기록창")
	mn.last_err = ""
	mn.show_page("chars"); await wait(12); await shot("캐릭터선택")
	mn.sel_cls = "bar"; mn.show_page("create"); await wait(12); await shot("잿불 투사_생성")
	check(Art.has("px_bar_t0_idle"), "잿불 투사 1단계 그림 있음")
	for t in 4:
		for a in ["walk", "attack", "cast", "breathe"]: check(Art.has("px_bar_t%d_%s" % [t, a]), "%d단계 %s 동작 있음" % [t + 1, a])

# ---------- 02 새 게임 시작
func t_newgame() -> void:
	main.menu._launch(func(): G.start_new("카일", "bar", 0, false, 1))
	await secs(1.5)
	check(G.running and not G.area.is_empty(), "게임 시작됨")
	check(G.in_town(), "마을에서 시작")
	check(main.hud.mode == "play", "조작 화면")
	check(G.P.cls == "bar", "직업이 잿불 투사")
	await shot("마을_첫화면")

# ---------- 03 마을 걷기 (8방향)
func t_walk() -> void:
	var x0: float = G.pl.x; var y0: float = G.pl.y
	var dirs := [["아래", 0.0, 1.0], ["오른쪽", 1.0, 0.0], ["위", 0.0, -1.0], ["왼쪽", -1.0, 0.0]]
	for d in dirs:
		await hold(d[1], d[2], .5)
		check(G.time - G.pl.mvT < .2, "%s로 걷는 중" % d[0])
		await shot("걷기_" + d[0])
	release(); await secs(.4)
	check(Vector2(G.pl.x - x0, G.pl.y - y0).length() < 50, "위치 정상")
	await shot("멈춤")

# ---------- 04 필드 전투
func t_fight() -> void:
	await to_field()
	check(not G.in_town(), "필드로 이동")
	await shot("필드_도착")
	var ms := near_spawn(["zombie1", "cinder1", "quillrat1"])
	await secs(.3); await shot("몬스터_등장")
	var hp0 := 0.0
	for m in ms: hp0 += float(m.hp)
	key(KEY_SPACE, true)                       # 공격 버튼 누르고 있기
	for i in 50:
		if ms.all(func(m): return m.dead): break
		await secs(.12)
		if i == 4: await shot("공격중")
	key(KEY_SPACE, false)
	var hp1 := 0.0
	for m in ms: hp1 += maxf(0.0, float(m.hp))
	check(hp1 < hp0, "몬스터가 피해를 입음 (%d → %d)" % [hp0, hp1])
	check(ms.filter(func(m): return m.dead).size() >= 1, "몬스터 처치")
	await secs(.5); await shot("전투후")

# ---------- 05 스킬
func t_skills() -> void:
	G.P.lvl = 30; G.P.kp = 30; G.P.sp = 0; G.auto_skills(); G.recalc()
	G.P.life = G.P.st.maxLife; G.P.mana = G.P.st.maxMana
	await to_field()
	check(G.P.slots.filter(func(s): return s >= 0).size() >= 3, "단축 기술 3개 이상")
	for k in 4:
		var s: int = G.P.slots[k]
		if s < 0: continue
		for m in near_spawn(["cinder1", "cinder1"], 1.4): m.aggro = false
		for w in 40:
			if not G.busy(): break
			await secs(.05)
		G.P.mana = G.P.st.maxMana
		var mana0: float = G.P.mana
		G.act(k); await secs(.15)
		await shot("기술%d_%s" % [k + 1, DB.skill_name(D.SK[s].key).replace(" ", "")])
		check(G.P.mana < mana0 or G.pl.swing > 0 or G.pl.spin > 0 or G.pl.castA > 0 or G.pl.leap != null or G.pl.get("ww") != null, "기술 %d 사용됨" % (k + 1))
		await secs(1.2)

# ---------- 06 갑옷 단계 (0 속옷 · 1 가죽 · 2 경갑 · 3 중갑)
func t_tiers() -> void:
	G.travel(0, "start"); await secs(1.0)
	var hv = preload("res://scripts/heroview.gd")
	for c in [["", 0], ["lea", 1], ["scl", 2], ["plt", 3]]:
		if c[0] == "": G.P.eq.erase("armor")
		else: G.P.eq.armor = D.d2_item(c[0], 30)
		G.recalc()
		check(hv.armor_tier(G.P.eq) == c[1], "갑옷 %s → %d단계" % [c[0], c[1]])
		check(Art.has("px_bar_t%d_idle" % c[1]), "%d단계 그림 있음" % c[1])
		await hold(1.0, .3, .35)
		await shot("%d단계_걷기" % (c[1] + 1))
		release()

# ---------- 07 피격·죽음·부활
func t_death() -> void:
	await to_field()
	near_spawn(["cinder1"], 1.6)
	G.hurt(G.P.st.maxLife * .3, 0); await secs(.1)
	check(G.P.life < G.P.st.maxLife, "피격 시 생명력 감소")
	await shot("피격")
	G.hurt(999999, 0); await secs(.6)
	check(G.pl.dead, "쓰러짐")
	check(main.hud.buttons.all(func(b): return str(b.get("id", "")) != "respawn"), "쓰러지는 동안 안내창 아직 안 뜸")
	await shot("쓰러짐")
	await secs(1.2)
	check(main.hud.dead_lost >= 0, "사망 안내 화면")
	await shot("사망화면")
	check(main.hud.buttons.any(func(b): return str(b.get("id", "")) == "respawn"), "부활 버튼 있음")
	main.hud.dead_lost = -1; G.respawn(); await secs(1.0)
	check(not G.pl.dead and G.in_town(), "마을에서 부활")
	check(G.P.life >= G.P.st.maxLife - 1, "생명력 가득")
	await shot("부활")

# ---------- 08 던전 이동
func t_dungeons() -> void:
	for f in [[8, "entrance", "동굴"], [34, "start", "지하묘지"], [40, "start", "2막마을"]]:
		if f[0] == 40: G.P.act = 2
		G.travel(f[0], f[1]); await secs(1.0)
		check(int(G.area.get("floor", -1)) == f[0], "%s 도착" % f[2])
		await hold(.7, .7, .4); release()
		await shot(f[2])
	G.P.act = 1

# ---------- 09 창 화면 (캐릭터가 나오는 창)
func t_panels() -> void:
	G.travel(0, "start"); await secs(.8)
	for p in ["inv", "char", "skills"]:
		main.panel.open(p); await secs(.3)
		check(main.panel.visible, "%s 창 열림" % p)
		await shot("창_" + p)
		main.panel.close()

# ---------- 10 메뉴로 나가서 캐릭터 고르고 난이도 눌러 이어하기 (실제 버튼 누르기)
func _find_btn(n: Node, text: String) -> BaseButton:
	for c in n.get_children():
		if c is BaseButton and c.visible and not c.disabled and (str(c.get("text")) == text or str(c.get_meta("label", "")) == text): return c
		var r := _find_btn(c, text)
		if r: return r
	return null
func t_continue() -> void:
	var nm: String = G.P.name; var lvl: int = G.P.lvl
	G.to_menu.emit(); await secs(1.0)
	check(main.menu.visible, "메뉴로 나감")
	var mn = main.menu
	mn.show_page("chars"); await secs(.5)
	await shot("캐릭터선택")
	var id := ""
	for c in G.list_chars(false):
		if c.name == nm and int(c.lvl) == lvl: id = c.id
	check(id != "", "저장된 캐릭터 목록에 있음")
	mn.sel_char = id; mn.show_page("diff"); await secs(.5)
	await shot("난이도창")
	var b := _find_btn(mn, DB.DIFF_NAME[0])
	check(b != null, "난이도 버튼 있음")
	if b == null: return
	b.pressed.emit(); await secs(2.0)
	check(G.running and not G.area.is_empty(), "이어하기로 게임 시작")
	check(G.P.name == nm and G.P.lvl == lvl, "같은 캐릭터 (%s Lv%d)" % [G.P.name, G.P.lvl])
	await hold(1, 0, .5); release()
	await shot("이어하기_마을")

# ---------- 11 멀리 이동: 주변 구역이 제때 생기고 지나간 구역은 지워지는지
func t_far() -> void:
	G.travel(0, "start"); await secs(2.0)
	var w = main.world; var n := 0
	for r in G.area.map.rooms:
		n += 1
		if n % 3 != 0 or n > 12: continue
		G.pl.x = r.cx + .5; G.pl.y = r.cy + .5; G.cam = Vector2(G.pl.x, G.pl.y); await secs(1.5)
		var cc := Vector2i(int(G.pl.x) / 16, int(G.pl.y) / 16)
		check(w.chunks.has(cc) and w.chunks[cc].floor.visible, "구역 %s 그려짐" % str(cc))
		await shot("이동%d" % n)
	await secs(3.0)
	check(w.chunks.size() <= 81, "지나온 구역 정리됨 (%d개)" % w.chunks.size())
	check(get_tree().get_node_count() < 20000, "개체 수 %d" % get_tree().get_node_count())
