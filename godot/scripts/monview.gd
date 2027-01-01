extends Node2D
## Monster sprite view (8-dir Flare atlases) with rank aura, hit flash, death fade and HP sliver.

var m: Dictionary
var world
var ddir := -1
## 원칙 크기 균형: 몬스터 종류별 키 (주인공 = 1.0)
const SIZE := {"fallen": .82, "fshaman": .8, "qrat": .78, "brute": 1.22, "goat": 1.08, "bat": .9, "imp": .95, "archer": 1.0, "skel": 1.0, "zombie": 1.02, "zdark": 1.05}

func _process(_dt: float) -> void:
	position = D.iso(m.x, m.y) + (Vector2(0, -8) if m.dead else Vector2.ZERO)
	visible = Vector2(m.x - G.cam.x, m.y - G.cam.y).length() < 32
	if visible: queue_redraw()

const LAYERS := preload("res://scripts/heroview.gd").LAYERS
## 인간형(타락한 로그 등): 여성 레이어 스프라이트를 겹쳐 그린다
func _draw_rogue() -> void:
	var parts: Dictionary = m.rogue
	var A0: Dictionary = AS.A.heroF.leather_chest.a
	var dir := D.dir_of(m.fx, m.fy)
	var col: Color = m.get("tint", Color.WHITE)
	var sc: float = 1.15 if m.rank >= 2 else 1.0
	var an := "stance"; var idx := AS.aframe(A0.stance, G.time + m.hx)
	if m.dead:
		var a = A0.get("die")
		var k := clampi(int(m.deadT * 10), 0, int(a.n) - 1)
		col.a = clampf((118 - m.deadT)/3.0, 0, 1)
		for L in LAYERS[dir]:
			var key: String = parts.get(L, "")
			if key != "" and AS.A.heroF.has(key): AS.draw_spr(self, AS.A.heroF[key], "die", dir, k, Vector2(0, 8), sc, col)
		return
	var sw := "shoot" if m.t.kind == "archer" else "swing"
	if m.swing > 0 and A0.has(sw): an = sw; idx = mini(A0[sw].n - 1, int(floor((1 - m.swing/m.swMax) * A0[sw].n)))
	elif m.hitT > 0 and A0.has("hit"): an = "hit"; idx = 0
	elif G.time - m.mvT < .15: an = "run"; idx = AS.aframe(A0.run, G.time + m.walk*.1)
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, .5)); draw_circle(Vector2.ZERO, 12 * sc, Color(0,0,0,.45))
	if m.rank:
		var rc: Color = [Color(0,0,0,0), Color(.35,.42,1,.28), Color(.81,.65,.4,.28), Color(1,.42,.16,.3)][m.rank]
		draw_circle(Vector2.ZERO, 22*sc, rc)
	draw_set_transform(Vector2.ZERO)
	if m.hitT > 0: col = Color(1, .5, .5)
	for L in LAYERS[dir]:
		var key: String = parts.get(L, "")
		if key != "" and AS.A.heroF.has(key): AS.draw_spr(self, AS.A.heroF[key], an, dir, idx, Vector2.ZERO, sc, col)
	if m.hp < m.maxhp and not m.rank:
		draw_rect(Rect2(-14, -62, 28, 3), Color(0,0,0,.7))
		draw_rect(Rect2(-14, -62, 28 * maxf(0, m.hp/m.maxhp), 3), Color("#b8262c"))

## 2D 그림 자리: mon_<계열> (4방향 한 장), 인간형은 mon_<계열>_atk1·atk2 (휘두르기/쏘기/시전), 보스는 boss_<이름>
## 원칙 몬스터 id(숫자 뗀 것) → 계열. 단계(1·2·3…)는 같은 그림을 색만 바꿔 씀
const FAM := {"zombie": "zombie", "cinder": "fallen", "cindershaman": "shaman", "quillrat": "quillrat", "skeleton": "skeleton",
	"foulcrow": "bird", "brute": "beast", "goatman": "goatman", "wraith": "ghost", "corruptrogue": "rogue_melee", "cr_lancer": "rogue_spear",
	"cr_archer": "rogue_archer", "sk_archer": "skeleton", "bighead": "bird",
	"skmage_pois": "skeleton_mage", "skmage_fire": "skeleton_mage", "skmage_ltng": "skeleton_mage", "skmage_cold": "skeleton_mage",
	"sandraider": "sandraider", "pantherwoman": "huntress", "scarab": "scarab", "vulture": "vulture", "mummy": "mummy", "unraveler": "guardian",
	"clawviper": "viper", "sandmaggot": "maggot", "maggotqueen": "maggot", "sandleaper": "sandleaper", "darkelder": "mummy", "blunderbore": "beast",
	"swarm": "swarm", "wasp": "swarm", "batdemon": "bat", "doll": "doll"}
const BOSS := ["oven", "garam", "mujin", "gaon", "crowbride", "smith", "matron", "mayor", "embalmer", "summoner", "maw"]
const SU_ART := {"The Stargazer": "boss_stargazer", "Mayor": "boss_mayor"}
func art_id() -> String:
	var su := str(m.get("su", ""))
	if SU_ART.has(su): return SU_ART[su]
	var base := str(m.get("id", "")).rstrip("0123456789")
	if base in BOSS: return "boss_" + base
	return "mon_" + FAM.get(base, base)

func _draw_art() -> bool:
	var id := art_id()
	if not Art.has(id): return false
	var sc: float = 1.25 if m.type == "boss" or m.rank == 3 else (1.08 if m.rank else 1.0)   # 몸 크기 차이는 그림 키(art_spec MON_H)에 이미 들어 있음
	var H := 96.0 * sc
	var dir := Art.dir4(m.fx, m.fy)
	var tint: Color = m.get("tint", Color.WHITE)
	if m.rank == 1: tint = tint * Color(.8, .9, 1.3)        # 정예(투사): 푸르스름
	if m.hitT > 0: tint = tint.lightened(.5)
	var st := {"ph": float(m.hx) * 7.0, "mod": tint}
	var fly: bool = m.type in ["bat", "ghost"]
	if fly: st.lift = 18 + sin(G.time * 3 + m.hx * 5) * 6
	if m.type == "ghost": st.mod.a = .6
	if m.dead:
		st.dead = clampf(m.deadT / .4, 0, 1); st.mod = st.mod.darkened(.45); st.mod.a = clampf((118 - m.deadT) / 3.0, 0, 1) * (.6 if m.type == "ghost" else 1.0)
		if fly: st.lift = 0
		Art.draw_unit(self, id, dir, H, st); return true
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, .5)); draw_circle(Vector2.ZERO, H * .16, Color(0, 0, 0, .45)); draw_set_transform(Vector2.ZERO)
	var fid := id
	if m.swing > 0:
		var k: float = 1.0 - m.swing / m.swMax
		var a1 := id + "_atk1"; var a2 := id + "_atk2"
		if Art.has(a1): fid = a2 if k > .5 and Art.has(a2) else a1
		else:
			var sd := Art.scr_dir(m.fx, m.fy); st.lunge = sin(clampf(k, 0, 1) * PI); st.ldx = sd.x; st.ldy = sd.y
	elif G.time - m.mvT < .15: st.walk = G.time * 9 + m.walk
	Art.draw_unit(self, fid, dir, H, st)
	return true

## 도트 몬스터(8방향 기본 모습). 걷기 = 통통, 공격 = 앞으로 튀어나감
const PXM := {"sleeper": ["px_m_sleeper", 1.0, 1.4, .62], "yeti": ["px_m_yeti", 1.0, 1.7, .56], "icewolf": ["px_m_icewolf", 1.0, 1.0, .62], "iceworm": ["px_m_iceworm", 1.0, 1.2, .6], "owl": ["px_m_owl", 1.0, .1, .7], "icicle": ["px_m_icicle", 1.0, .9, .7], "stag": ["px_m_stag", 1.0, 1.6, .54], "golem": ["px_m_golem", 1.0, 1.7, .56], "wisp": ["px_m_wisp5", 1.0, .1, .66],
	"haesol": ["px_m_haesol", 1.06, 1.6, .58], "nuri": ["px_m_nuri", 1.06, 1.7, .56], "garam": ["px_m_garam", 1.06, 2.1, .5], "oven": ["px_m_oven", 1.0, 2.1, .5],
	"vilechild": ["px_m_hound", 1.0, 1.0, .62], "vilemother": ["px_m_houndma", 1.0, 1.6, .54], "fingermage": ["px_m_weeper", 1.0, 1.4, .62], "regurgitator": ["px_m_spitter", 1.0, 1.4, .56], "doomknight": ["px_m_knight", 1.02, 1.5, .62], "megademon": ["px_m_shoulder", 1.0, 1.7, .56], "glass": ["px_m_glass", 1.0, 1.4, .62], "convict": ["px_m_convict", 1.0, 1.4, .62],
	"seohan": ["px_m_seohan", 1.06, 1.6, .58], "judge": ["px_m_judge", 1.06, 1.7, .56], "forgeman": ["px_m_forgeman", 1.06, 1.7, .56], "mujin": ["px_m_mujin", 1.0, 2.1, .5], "council": ["px_m_council", 1.0, 1.4, .62], "gaon": ["px_m_gaon", 1.0, 2.0, .5], "mosquito": ["px_m_mosquito", .9, 1.5, .5], "thornhulk": ["px_m_hulk", 1.0, 1.7, .56], "dollblow": ["px_m_blow", .92, 1.0, .66], "dollshaman": ["px_m_dshaman", .96, 1.2, .62], "frogdemon": ["px_m_frog", 1.0, 1.6, .56], "zealot": ["px_m_zealot", 1.0, 1.4, .64], "cantor": ["px_m_cantor", 1.0, 1.4, .64], "bonedoll": ["px_m_bonedoll", .9, .9, .66], "willowisp": ["px_m_wisp", 1.0, .1, .7],
	"summoner": ["px_m_reader", 1.0, 1.5, .64], "maw": ["px_m_king", 1.0, 2.0, .5], "sandleaper": ["px_m_leaper", .92, 1.2, .62], "pantherwoman": ["px_m_panther", 1.0, 1.4, .66], "slinger": ["px_m_slinger", 1.0, 1.4, .66], "scarab": ["px_m_scarab", .94, 1.3, .6], "vulture": ["px_m_vulture", .92, 1.4, .6], "sandraider": ["px_m_raider", 1.06, 1.6, .6],
	"sandmaggot": ["px_m_maggot", 1.0, 1.4, .6], "maggotqueen": ["px_m_queen", 1.0, 2.2, .5], "batdemon": ["px_m_bat", 1.0, 1.4, .6], "embalmer": ["px_m_embalmer", 1.0, 1.6, .62], "darkelder": ["px_m_darkelder", 1.0, 1.4, .64], "baboon": ["px_m_baboon", 1.0, 1.4, .6], "blunderbore": ["px_m_brute2", 1.08, 1.7, .56], "swarm": ["px_m_swarm", 1.0, .1, .7], "clawviper": ["px_m_viper", 1.0, 1.5, .6], "mummy": ["px_m_mummy", 1.0, 1.4, .66], "unraveler": ["px_m_unraveler", 1.08, 1.7, .56],
	"zombie": ["px_m_zombie", 1.0, 1.0, .66], "cinder": ["px_m_imp", .86, 1.5, .72], "cindershaman": ["px_m_shaman", 1.0, 1.4, .72], "brute": ["px_m_brute", 1.0, 1.6, .62], "quillrat": ["px_m_quill", .8, 1.2, .6],
	"corruptrogue": ["px_m_rogue", 1.0, 1.4, .66], "cr_lancer": ["px_m_lancer", 1.0, 1.4, .66], "skeleton": ["px_m_skel", .96, 1.3, .66], "crowbride": ["px_m_raven", 1.0, 1.5, .66],
	"cr_archer": ["px_m_archer", 1.0, 1.4, .66], "goatman": ["px_m_goat", 1.08, 1.5, .62], "foulcrow": ["px_m_crow", .82, 1.3, .6], "sk_archer": ["px_m_skarcher", .96, 1.3, .66], "bighead": ["px_m_afflicted", 1.0, 1.4, .62], "wraith": ["px_m_wraith", 1.0, 1.2, .6],
	"skmage_fire": ["px_m_skmage", 1.0, 1.3, .66], "skmage_pois": ["px_m_skmage", 1.0, 1.3, .66], "skmage_ltng": ["px_m_skmage", 1.0, 1.3, .66], "skmage_cold": ["px_m_skmage", 1.0, 1.3, .66], "mayor": ["px_m_mayor", 1.0, 1.5, .62], "stargazer": ["px_m_stargazer", 1.0, 1.4, .66],
	"smith": ["px_m_smith", 1.0, 1.7, .6], "matron": ["px_m_matron", 1.0, 1.7, .62], "vampire": ["px_m_vampire", 1.0, 1.4, .66], "doll": ["px_m_doll", .86, .9, .66], "arach": ["px_m_arach", .92, 1.6, .5],
	"ironpig": ["px_m_pigs", 1.0, 1.0, .6], "ironhog": ["px_m_pigh", 1.0, 1.4, .56], "ironboar": ["px_m_pigi", 1.0, 1.8, .5], "hollow": ["px_m_hollow", 1.0, 1.4, .66]}
var _lp := Vector2(-1e6, 0); var _dist := 0.0
const STINT := {2: Color(1.1, .94, .88), 3: Color(.82, .88, 1.2), 4: Color(1.16, .87, .8), 5: Color(1.2, 1.0, .78), 6: Color(.85, .82, 1.15)}      # 사막: 붉은·밤·불·모래
const WTINT := {2: Color(.95, 1.0, 1.1), 3: Color(.88, .92, 1.04), 5: Color(.55, .85, 1.5)}      # 5막: 더 시린 빛
const ATINT := {2: Color(1.14, .96, .86), 3: Color(.86, .8, .84)}      # 재의 땅: 달군 빛·숯 빛 (불붙은 몸이 파래지지 않게)
const PXTINT := {1: Color.WHITE, 2: Color(.8, .95, 1.25), 3: Color(1.2, 1.05, .7), 4: Color(1.1, .75, 1.2), 5: Color(.75, 1.15, .8)}
func _draw_px_mon() -> bool:
	var mid := str(m.get("id", "")); var q = PXM.get(mid.rstrip("0123456789"))
	if str(m.get("su", "")) == "The Stargazer": q = PXM.stargazer; mid = "stargazer"
	if q == null or not Art.has(q[0]): return false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sc: float = q[1] * (1.3 if m.type == "boss" or m.rank == 3 else (1.12 if m.rank else 1.0)); var dir := Art.dir8(m.fx, m.fy)
	var tint: Color = PXTINT.get(int(mid.right(1)), Color.WHITE)
	if G.zone_now() >= 40: tint = STINT.get(int(mid.right(1)), tint)
	if G.zone_now() >= 164: tint = WTINT.get(int(mid.right(1)), Color.WHITE)
	elif G.zone_now() >= 103: tint = ATINT.get(int(mid.right(1)), Color.WHITE)
	if mid.begins_with("vampire") or mid.begins_with("sandraider"): tint = Color(.94, .98, 1.04) if mid[0] == "s" else Color.WHITE
	if mid.begins_with("ironpig"): tint = Color(.86, .72, .7)     # 굴속 새끼는 녹물이 들어 칙칙함
	if m.rank == 1: tint = tint * Color(.75, .85, 1.4)
	elif mid == "crowbride": tint = Color(1.35, 1.25, 1.4)      # 검은 깃털이 밤 묘역에 묻히지 않게
	elif mid in ["oven", "garam", "nuri", "haesol", "mujin", "seohan", "judge", "forgeman", "gaon", "council1", "mayor", "stargazer", "smith", "matron", "embalmer", "darkelder", "summoner", "maw"] or mid.begins_with("maggotqueen"): tint = Color(1.12, 1.1, 1.1)
	elif m.rank >= 2: tint = tint * Color(1.3, 1.05, .7)
	var gh := mid.begins_with("wraith")                       # 넋: 비쳐 보이고 둥실거림
	if gh and not m.dead: tint = Color(tint.r * 1.15, tint.g * 1.15, tint.b * 1.2, .74)
	if m.dead:
		var a := clampf((118 - m.deadT) / 3.0, 0, 1); var dn: String = q[0] + "_die"
		if Art.has(dn):                                     # 쓰러지는 그림: 마지막 장면이 시체로 남음
			tint = tint.darkened(.35 * clampf((m.deadT - .4) / .6, 0, 1)); tint.a = a
			draw_set_transform(Vector2(0, -7), 0, Vector2(1, .36)); draw_circle(Vector2.ZERO, 20 * sc, Color(0, 0, 0, .3 * a)); draw_set_transform(Vector2.ZERO)
			var n := Art.frames(dn); Art.draw_px(self, dn, dir, mini(n - 1, int(m.deadT / .62 * n)), 80.0 * sc, tint, 0.0); return true
		var k := clampf(m.deadT / .3, 0, 1); tint = tint.darkened(.45 * k); tint.a = a
		draw_set_transform(Vector2(0, 2), (PI * .5 if (m.fx - m.fy) >= 0 else -PI * .5) * k, Vector2.ONE); Art.draw_px(self, q[0], dir, 0, 80.0 * sc, tint, -14.0 * k); draw_set_transform(Vector2.ZERO); return true
	draw_set_transform(Vector2(3, -4 * sc), 0, Vector2(1, .36)); draw_circle(Vector2.ZERO, 17 * sc, Color(0, 0, 0, .42))
	if m.rank: draw_arc(Vector2.ZERO, 23 * sc, 0, TAU, 28, [Color.WHITE, Color(.45, .6, 1, .7), Color(1, .8, .4, .7), Color(1, .45, .2, .8)][m.rank], 2.5)
	draw_set_transform(Vector2.ZERO)
	var off := Vector2.ZERO if not gh else Vector2(0, -6 + sin(G.time * 3 + m.hx * 5) * 4)
	if m.hitT > 0: tint = Color(2.2, 1.6, 1.6); off += Vector2(randf_range(-1.5, 1.5), 0)
	# 걸은 거리만큼 걷기 그림을 넘김 → 발이 미끄러지지 않음
	var p := Vector2(m.x, m.y)
	if _lp.x > -9e5 and p.distance_to(_lp) < 1.0: _dist += p.distance_to(_lp)
	_lp = p
	if m.swing > 0 and Art.has(q[0] + "_attack"):
		var n := Art.frames(q[0] + "_attack"); var u := clampf(1.0 - m.swing / m.swMax, 0, .999)
		var hf: float = m.get("hitF", .45); u = u / hf * .45 if u < hf else .45 + (u - hf) / (1.0 - hf) * .54; off += Art.scr_dir(m.fx, m.fy) * sin(u * PI) * (7.0 if m.t.kind == "melee" else 2.0)
		draw_set_transform(off.round()); Art.draw_px(self, q[0] + "_attack", dir, int(u * n), 80.0 * sc, tint)
	elif G.time - m.mvT < .15 and Art.has(q[0] + "_walk"):
		draw_set_transform(off.round()); Art.draw_px(self, q[0] + "_walk", dir, int(_dist / q[2] * 8.0 + m.hx * 3.0), 80.0 * sc, tint)
	else: draw_set_transform(off.round()); Art.draw_px_idle(self, q[0], dir, 80.0 * sc, tint, m.hx * 5.0, q[3])
	draw_set_transform(Vector2.ZERO)
	if m.hp < m.maxhp and not m.rank:
		var y := -70.0 * sc; draw_rect(Rect2(-17, y - 1, 34, 5), Color(0, 0, 0, .8)); draw_rect(Rect2(-16, y, 32 * maxf(0, m.hp / m.maxhp), 3), Color("#c8302c"))
	return true

func _draw() -> void:
	if _draw_px_mon(): return
	if _draw_art(): return
	if m.has("rogue"): _draw_rogue(); return
	var S: Dictionary = AS.A.spr[m.type]
	var dir := D.dir_of(m.fx, m.fy)
	var sc: float = (1.5 if m.type == "boss" else (1.25 if m.rank == 3 and m.type != "brute" else (1.08 if m.rank else 1.0))) * float(SIZE.get(m.type, 1.0))
	var base := Vector2(0, 8) if m.dead else Vector2.ZERO
	if m.dead:
		var a = S.a.get("die")
		if a == null: return
		if ddir < 0: ddir = dir
		AS.draw_spr(self, S, "die", ddir, AS.aframe(a, m.deadT), base, sc, Color(m.get("tint", Color.WHITE), clampf((118 - m.deadT)/3.0, 0, 1)))   # 시체는 남음
		return
	var shr := 13 * sc * (2.2 if m.type == "boss" else (1.5 if m.type == "brute" else 1.0))
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, .5)); draw_circle(Vector2.ZERO, shr, Color(0,0,0,.45))
	if m.rank:
		var rc: Color = [Color(0,0,0,0), Color(.35,.42,1,.28), Color(.81,.65,.4,.28), Color(1,.42,.16,.3)][m.rank]
		draw_circle(Vector2.ZERO, 22*sc, rc)
	draw_set_transform(Vector2.ZERO)
	var an := "stance"; var idx := 0
	var k: String = m.t.kind
	var sw := "shoot" if k == "archer" else ("cast" if k == "caster" else "swing")
	if m.swing > 0 and S.a.has(sw):
		an = sw; idx = mini(S.a[sw].n - 1, int(floor((1 - m.swing/m.swMax) * S.a[sw].n)))
	elif m.hitT > 0 and S.a.has("hit"): an = "hit"
	elif G.time - m.mvT < .15 and S.a.has("run"): an = "run"; idx = AS.aframe(S.a.run, G.time + m.walk*.1)
	else: idx = AS.aframe(S.a.stance, G.time + m.hx)
	var L: Array = world.light_at(m.x, m.y, false)
	var dv: Vector2 = L[0]; var ln: float = L[1]
	var d := -dv.y * ln * .55
	if absf(d) < .16: d = -.16 if d < 0 else .16
	if G.cfg.get("shadow", 1):
		draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(-dv.x*ln, d), Vector2.ZERO))
		AS.draw_spr(self, S, an, dir, idx, Vector2.ZERO, sc, Color(0, 0, 0, .34))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	AS.draw_spr(self, S, an, dir, idx, Vector2.ZERO, sc, m.get("tint", Color.WHITE))
	if m.get("stun", 0.0) > 0: draw_arc(Vector2(0, -58), 9, 0, TAU, 12, Color(1, .9, .4, .8), 2.0)
	if L[2] > .08: AS.draw_spr(self, S, an, dir, idx, Vector2.ZERO, sc, Color(1, .55, .27, L[2]*.13))
	if m.hitT > 0: AS.draw_spr(self, S, an, dir, idx, Vector2.ZERO, sc, Color(1, .5, .5, .45))
	if m.hp < m.maxhp and not m.rank:
		draw_rect(Rect2(-14, -62, 28, 3), Color(0,0,0,.7))
		draw_rect(Rect2(-14, -62, 28 * maxf(0, m.hp/m.maxhp), 3), Color("#b8262c"))
