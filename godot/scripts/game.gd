extends Node
## Game state + simulation (ported from the web build's update/combat/area code).
## Views (world.gd / hud.gd) read this state every frame; they never own game rules.

signal area_entered
signal toast_msg(text: String)

var P: Dictionary = {}
var pl := {}
var area: Dictionary = {}
var areas := {}
var town: Dictionary = {}
var portal = null
var time := 0.0
var cam := Vector2.ZERO
var fx: Array = []
var floats: Array = []
var parts: Array = []
var target = null
var target_t := 0.0
var shake := 0.0
var ctx_act = null
var lvl_fx := -99.0
var save_t := 0.0
var GID := 1
var paused := false
var running := false
var inp := {"jx":0.0,"jy":0.0,"atk":false}
var cast_prog := -1.0

const SAVE_PATH := "user://emberfall_save.json"   # 예전 단일 저장 (캐릭터 슬롯으로 옮김)
const CHAR_DIR := "user://chars/"
var slot := ""                 # 지금 플레이 중인 캐릭터 파일 id
var pending := {}              # 새 캐릭터 생성 정보 {name, cls, diff, sandbox, lvl}
signal to_menu
var TOWN_FIRE := Vector2(19.0, 16.0)
var TOWN_PORTAL := Vector2(18.5, 20.5)
var last_zone := -1
const CFG_PATH := "user://emberfall_cfg.json"
var cfg := {"persp":1,"shadow":1,"hq":1,"bgm":7,"sfx":8,"vo":8,"zoom":11,"safe":0,"fps":0}
signal cfg_changed
var safe_gfx: bool:      # 안전 모드: 게임을 열다 튕기면 자동으로 켜짐 (조명·고화질·원근 끔). 설정에서 끌 수 있음
	get: return int(cfg.get("safe", 0)) == 1
func save_cfg() -> void:
	var f := FileAccess.open(CFG_PATH, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(cfg))
	cfg_changed.emit()
func load_cfg() -> void:
	if not FileAccess.file_exists(CFG_PATH): return
	var j = JSON.parse_string(FileAccess.open(CFG_PATH, FileAccess.READ).get_as_text())
	if j is Dictionary:
		for k in j: cfg[k] = int(j[k])

var sks = preload("res://scripts/skills.gd").new()

func new_player(cls := "bar") -> Dictionary:
	var cr := DB.char_row(cls)
	var b := {"str":int(cr.get("str", 30)),"dex":int(cr.get("dex", 20)),"vit":int(cr.get("vit", 25)),"ene":int(cr.get("int", 10))}
	return {"lvl":1,"exp":0,"gold":0,"base":b,"sp":0,"kp":0,"sk":[],"slots":[-1,-1,-1,-1],"inv":[],"stash":[],"corpses":[],"charms":[],"cube":0,"cubebox":[],"eq":{},"cls":cls,
		"belt":[[],[],[],[]],"scr":{"tsc":0,"isc":0},"maxFloor":0,"wps":[],"q":{"den":0,"boss":0},"merc":null,"life":float(b.vit + int(cr.get("hpadd", 30))),"mana":float(b.ene),"sta":float(cr.get("stamina", 80)),"st":{}}

## 스킬 배열 크기 맞추기 + 예전(8스킬) 저장은 스킬 점수 돌려받기
func _fit_skills() -> void:
	sks.build(P.get("cls", "bar"))
	if P.sk.size() != D.SK.size():
		var spent := 0
		for v in P.sk: spent += int(v)
		P.sk = []; P.sk.resize(D.SK.size()); P.sk.fill(0)
		P.kp = int(P.kp) + spent
		P.slots = [-1, -1, -1, -1]
	if not P.has("slots") or P.slots.size() != 4: P.slots = [-1, -1, -1, -1]
	for k in ["charms", "cubebox"]:
		if not P.has(k): P[k] = []
	if not P.has("cube"): P.cube = 0
	P.slots = P.slots.map(func(v): return int(v))
	if not P.has("sta"): P.sta = 100.0

func reset_pl() -> void:
	pl = {"x":0.0,"y":0.0,"r":.32,"fx":0.0,"fy":1.0,"walk":0.0,"swing":0.0,"swingMax":.3,"spin":0.0,"actT":0.0,"chase":null,"chaseAct":null,
		"cast":null,"leap":null,"buff":null,"heal":null,"mheal":null,"hitT":0.0,"blockT":0.0,"dead":false,"goto":null,"ptile":-1,"castA":0.0,"mvT":-9.0,"deadAt":0.0,"buffs":{},"ww":null}

func _ready() -> void:
	randomize()
	load_cfg()
	reset_pl()
	_migrate_old_save()

# ================= character slots =================
func _migrate_old_save() -> void:
	DirAccess.make_dir_recursive_absolute(CHAR_DIR)
	if not FileAccess.file_exists(SAVE_PATH): return
	var j = JSON.parse_string(FileAccess.open(SAVE_PATH, FileAccess.READ).get_as_text())
	if j is Dictionary and j.has("P"):
		j.P["name"] = j.P.get("name", "방랑자"); j.P["cls"] = j.P.get("cls", "bar")
		var f := FileAccess.open(CHAR_DIR + "c%d.json" % Time.get_unix_time_from_system(), FileAccess.WRITE)
		if f: f.store_string(JSON.stringify(j))
	DirAccess.remove_absolute(SAVE_PATH)

var _lc := {}          # 캐릭터 목록 (화면을 그릴 때마다 파일을 다시 읽지 않게 잠깐 기억)
func list_chars(sandbox := false) -> Array:
	var lk = _lc.get(sandbox)
	if lk != null and Time.get_ticks_msec() - int(lk[0]) < 1500 and lk[2] == DirAccess.get_files_at(CHAR_DIR).size(): return lk[1]
	var out := []
	var d := DirAccess.open(CHAR_DIR)
	if d == null: return out
	for fn in d.get_files():
		if not fn.ends_with(".json"): continue
		var f := FileAccess.open(CHAR_DIR + fn, FileAccess.READ)
		if f == null: continue
		var j = JSON.parse_string(f.get_as_text())
		if not (j is Dictionary and j.has("P")): continue
		var p: Dictionary = j.P
		if bool(p.get("sandbox", false)) != sandbox: continue
		out.append({"id": fn.get_basename(), "name": p.get("name", "방랑자"), "cls": p.get("cls", "bar"), "lvl": int(p.get("lvl", 1)),
			"diff": int(p.get("diff", 0)), "dmax": int(p.get("dmax", 0)), "act": int(p.get("act", 1)), "time": float(j.get("time", 0)), "eq": p.get("eq", {})})
	out.sort_custom(func(a, b): return a.time > b.time)
	_lc[sandbox] = [Time.get_ticks_msec(), out, DirAccess.get_files_at(CHAR_DIR).size()]
	return out

func delete_char(id: String) -> void:
	DirAccess.remove_absolute(CHAR_DIR + id + ".json")

func name_taken(n: String) -> bool:
	for c in list_chars(false) + list_chars(true):
		if c.name == n: return true
	return false

## 새 캐릭터: pending 정보로 시작
func start_new(name: String, cls: String, diff := 0, sandbox := false, lvl := 1) -> void:
	slot = ("s" if sandbox else "c") + str(Time.get_unix_time_from_system()).replace(".", "")
	pending = {"name": name, "cls": cls, "diff": diff, "sandbox": sandbox, "lvl": lvl}
	start(false)
	save_game()

## 난이도마다 이야기 진행(임무·화로·지금 막)을 따로 적어 둠. 영구 보상(생명력·저항)은 난이도마다 한 번씩 쌓임
const STORY := ["q", "qf", "wps", "act"]
func swap_diff(d: int) -> void:
	var o := int(P.get("diff", 0))
	if d == o or P.get("sandbox", false): return
	if not P.has("prog"): P.prog = {}
	var c := {}; for k in STORY: c[k] = P[k]
	P.prog[str(o)] = c; var n: Dictionary = P.prog.get(str(d), {}); var z := new_player(P.cls)
	P.q = {}; for k in n.get("q", z.q): P.q[k] = int(n.get("q", z.q)[k])
	P.qf = n.get("qf", {}); P.wps = n.get("wps", z.wps).map(func(v): return int(v)); P.act = int(n.get("act", 1)); P.prog.erase(str(d)); P.diff = d
func times_done(k: String) -> int:
	var c := 1 if int(P.q.get(k, 0)) >= 3 else 0
	for g in P.get("prog", {}).values(): if int(g.q.get(k, 0)) >= 3: c += 1
	return c

## 저장된 캐릭터: 난이도 선택 후 시작
var want_diff := -1
func start_slot(id: String, diff: int) -> void:
	slot = id
	want_diff = diff; start(true); want_diff = -1
	P.diff = clampi(diff, 0, int(P.get("dmax", 0)) if not P.get("sandbox", false) else 2)
	save_game()

# ================= lifecycle =================
func start(cont: bool) -> void:
	areas = {}; town = {}; portal = null
	load_shared(); test = {"spd": 1.0, "god": false, "mf": 0, "drop": 1}
	reset_pl()
	if cont and load_game():
		if want_diff >= 0: swap_diff(clampi(want_diff, 0, int(P.get("dmax", 0))))
	else:
		P = new_player(pending.get("cls", "bar")); D.UID = 1
		P.name = pending.get("name", "방랑자")
		_fit_skills()
		P.diff = int(pending.get("diff", 0)); P.dmax = P.diff; P.act = 1
		P.sandbox = bool(pending.get("sandbox", false))
		if int(pending.get("lvl", 1)) > 1:
			P.lvl = int(pending.lvl); P.sp = (P.lvl - 1) * 5; P.kp = P.lvl - 1
			P.exp = DB.exp_for(P.lvl, P.cls)
		recalc()
		start_kit()
		recalc(); P.life = P.st.maxLife; P.mana = P.st.maxMana
	if not P.has("qf"): P.qf = {}
	if not P.has("keys"): P.keys = 0
	for k in ["raven","smith","den","boss","keeper","tower","embalmer","hstaff","sun","arcane","summoner","tombs","shell","sotdae","flute","bell","hands","gaon","sigh","seed","anvil","judge","beacon","mujin","echo","sleep","rope","giant","yeoni","oven"]:
		if not P.q.has(k): P.q[k] = 0
	_fit_skills(); recalc()
	if float(P.life) < 1.0: P.life = P.st.maxLife; P.mana = P.st.maxMana      # 쓰러진 채 껐다 켜면 마을에서 온전히 일어남
	running = true
	merc = {}
	if P.merc != null and P.merc.get("hired"): mk_merc()
	stock = []; stocks = {"shop": [], "smith": [], "gamble": []}; trade = {}
	travel(0, "start")
	if not cont: toast("야영지 동문을 나서면 " + DB.area_name(2) + "입니다")

func has_save() -> bool: return slot != "" and FileAccess.file_exists(CHAR_DIR + slot + ".json")

# ================= 보관함 (원칙 최신: 개인 10×10 + 공유 5칸 + 보석·룬·소모품·재료 전용 탭, 계정 공용) =================
const STASH := Vector2i(10, 10)
const GEM_ROWS := [["자수정", ["gcv", "gfv", "gsv", "glv", "gpv"]], ["황옥", ["gcy", "gfy", "gsy", "gly", "gpy"]], ["사파이어", ["gcb", "gfb", "gsb", "glb", "gpb"]],
	["에메랄드", ["gcg", "gfg", "gsg", "glg", "gpg"]], ["루비", ["gcr", "gfr", "gsr", "glr", "gpr"]], ["다이아몬드", ["gcw", "gfw", "gsw", "glw", "gpw"]], ["해골", ["skc", "skf", "sku", "skl", "skz"]]]
var shared := {}
func load_shared() -> void:
	shared = {"tabs": [[], [], [], [], []], "gems": {}, "runes": {}, "cons": {"key": 0, "tsc": 0, "isc": 0}, "mats": {}}
	if not FileAccess.file_exists("user://shared_stash.json"): return
	var j = JSON.parse_string(FileAccess.open("user://shared_stash.json", FileAccess.READ).get_as_text())
	if j == null: return
	for k in j: shared[k] = j[k]
	for t in shared.tabs:
		for it in t: _fix_item(it)
	for k in ["gems", "runes", "cons", "mats"]:
		for c in shared[k]: shared[k][c] = int(shared[k][c])
func save_shared() -> void:
	if shared.is_empty() or P.get("sandbox", false): return
	var f := FileAccess.open("user://shared_stash.json", FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(shared))
## 보석·룬은 전용 탭에 99개씩 쌓임
func stack_kind(it: Dictionary) -> String:
	if not it.has("d2"): return ""
	if DB.is_type(it.d2.code, "rune"): return "runes"
	if DB.is_type(it.d2.code, "gem"): return "gems"
	return ""
func stack_put(it: Dictionary, from: Array) -> bool:
	var k := stack_kind(it)
	if k == "": return false
	var c: String = it.d2.code
	if int(shared[k].get(c, 0)) >= 99: toast("99개까지 보관됩니다"); return false
	shared[k][c] = int(shared[k].get(c, 0)) + 1; from.erase(it); Sfx.play("pick"); return true
func stack_take(k: String, c: String) -> void:
	if int(shared[k].get(c, 0)) <= 0: return
	var it := D.from_d2(DB.make_item(c, 1)); it.d2.id = true; D.refresh_d2(it)
	if not place(P.inv, INV.x, INV.y, it): toast("가방이 가득 찼습니다"); return
	shared[k][c] = int(shared[k][c]) - 1; Sfx.play("pick")
## 소모품 탭: 열쇠·귀환·감정 (가지고 있는 수 ↔ 보관함, 99개까지)
func cons_move(c: String, deposit: bool) -> void:
	var have: int = int(P.get("keys", 0)) if c == "key" else int(P.scr.get(c, 0))
	var cap: int = 12 if c == "key" else 50
	var st: int = int(shared.cons.get(c, 0))
	var n: int = mini(have, 99 - st) if deposit else mini(st, cap - have)
	if n <= 0: return
	have += -n if deposit else n; st += n if deposit else -n
	if c == "key": P.keys = have
	else: P.scr[c] = have
	shared.cons[c] = st; Sfx.play("pick")

## 시험 모드(샌드박스) 조절값
var test := {"spd": 1.0, "god": false, "mf": 0, "drop": 1}

func save_game() -> void:
	if P.is_empty(): return
	save_shared()
	if P.merc != null and not merc.is_empty(): P.merc.hp = merc.hp; P.merc.dead = 1 if merc.dead else 0; P.merc.kills = merc.get("kills", 0)
	if slot == "": return
	var d := P.duplicate(true); d.erase("st")
	var f := FileAccess.open(CHAR_DIR + slot + ".json", FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({"v":2,"P":d,"uid":D.UID,"time":Time.get_unix_time_from_system()}))

func load_game() -> bool:
	if not has_save(): return false
	var f := FileAccess.open(CHAR_DIR + slot + ".json", FileAccess.READ)
	var j = JSON.parse_string(f.get_as_text())
	if j == null or not j.has("P"): return false
	P = new_player(j.P.get("cls", "bar"))
	for k in j.P: P[k] = j.P[k]
	# JSON numbers come back as float — normalise the integer fields we index with
	for k in ["lvl","exp","gold","sgold","sp","kp","maxFloor","diff","dmax","act"]:
		if P.has(k): P[k] = int(P[k])
	if not P.has("name"): P.name = "방랑자"
	if not P.has("cls"): P.cls = "bar"
	for k in ["diff","dmax"]:
		if not P.has(k): P[k] = 0
	if not P.has("act"): P.act = 1
	for k in P.base: P.base[k] = int(P.base[k])
	P.sk = P.sk.map(func(v): return int(v))
	if not P.has("belt") or P.belt.size() != 4: P.belt = [[], [], [], []]
	P.belt = P.belt.map(func(c): return c.map(func(x): return str(x)))
	if P.has("pot"):     # 예전 저장(물약 개수) → 원칙 벨트
		for i in int(P.pot.get("h", 0)): get_pot("hp1", false)
		for i in int(P.pot.get("m", 0)): get_pot("mp1", false)
		P.erase("pot")
	if not P.has("scr"): P.scr = {"tsc": 0, "isc": 0}
	for k in ["tsc", "isc"]: P.scr[k] = int(P.scr.get(k, 0))
	P.wps = P.wps.map(func(v): return int(v))
	var oq: Dictionary = P.q; P.q = {}
	for k in oq: P.q[DB.newkey("q", k)] = int(oq[k])
	for it in P.inv: _fix_item(it)
	for it in P.stash: _fix_item(it)
	for k in ["charms", "cubebox"]:
		if not P.has(k): P[k] = []
		for it in P[k]: _fix_item(it)
	if not P.has("corpses"): P.corpses = []
	if not P.has("eq2"): P.eq2 = {}
	for sl in P.eq2: _fix_item(P.eq2[sl])
	P.wset = int(P.get("wset", 0))
	for cp in P.corpses:
		cp.f = 0; cp.town = true; cp.id = int(cp.id)       # 원칙: 새 게임에선 시체가 야영지에
		for sl in cp.eq: _fix_item(cp.eq[sl])
	P.cube = int(P.get("cube", 0))
	for s in P.eq: _fix_item(P.eq[s])
	if P.merc != null:
		if P.merc.has("skill"): P.merc.skill = DB.newkey("skill", P.merc.skill)
		if not P.merc.has("eq"): P.merc.eq = {}
		for s in P.merc.eq: _fix_item(P.merc.eq[s])
	if P.has("imbue"): P.imbue = int(P.imbue)
	D.UID = int(j.get("uid", 1000)) + 1
	recalc()
	return true

func _fix_item(it: Dictionary) -> void:
	if it.has("d2"):
		D.d2key(str(it.d2.code)); it.d2.ilvl = int(it.d2.ilvl)
		var d: Dictionary = it.d2; DB.fix_keys(d)
		if it.has("rw"): it.rw = DB.newkey("runeword", it.rw)
		for pr in it.get("sockprops", []): if pr.has("p"): pr.p = DB.newkey("skill", pr.p)
		# 이름표가 바뀌어도 예전 저장의 물건이 새 이름으로 보이게
		it.n = DB.nm("runeword", it.rw) if it.has("rw") else (DB.item_name(d) if d.get("id", false) or d.q in ["low", "normal", "superior"] else DB.base_name(d.code))
	for k in ["id","r","il","req","def","sk","rn","gx","gy"]:
		if it.has(k): it[k] = int(it[k])
	if it.has("so"): it.so = it.so.map(func(v): return int(v))
	for k in it.m: it.m[k] = int(it.m[k])

func toast(t: String) -> void:
	toast_msg.emit(t); var q := t.split("\"")                # 따옴표 안은 우두머리의 말: 목소리가 있으면 냄
	if q.size() >= 3 and Voice.has(q[1]): Voice.say(q[1], 2)

# ================= stats =================
func recalc() -> void:
	var m := {}
	var df := 0; var blk := 0
	var srcs: Array = P.eq.values().filter(func(i): return not broken(i)) + P.get("charms", [])
	for it in srcs:
		for k in it.m:
			if k != "ed" and k != "maxd" and k != "edef": m[k] = m.get(k, 0) + it.m[k]
		if is_charm(it): continue
		if it.has("def"): df += D.def_of(it)
		if D.BASES[it.b].has("blk"): blk += D.BASES[it.b].blk
	var cr := DB.char_row(P.get("cls", "bar"))
	var q := func(k: String) -> float: return float(cr.get(k, 0)) / 4.0       # charstats 값은 1/4 단위
	var vit0 := int(cr.get("vit", 25)); var ene0 := int(cr.get("int", 10))
	var st := {}
	for k in set_mods(): m[k] = m.get(k, 0) + set_mods_cache[k]
	for e in [[8, "fres"], [9, "cres"], [10, "lres"], [11, "pres"]]:
		if shr(e[0]): m[e[1]] = m.get(e[1], 0) + 72
	st.allskill = m.get("allskill", 0) + (1 if has_buff("bc") else 0) + (2 if shr(12) else 0)
	P.st = st   # 스킬 레벨 계산에 allskill 이 먼저 필요
	st.str = P.base.str + m.get("str", 0); st.dex = P.base.dex + m.get("dex", 0); st.vit = P.base.vit + m.get("vit", 0); st.ene = P.base.ene + m.get("ene", 0)
	var wcat: String = D.BASES[P.eq.weapon.b].cat if P.eq.has("weapon") else ""
	var pas: Dictionary = sks.passives(wcat)
	st.pas = pas
	var bo: float = buff_v("bo", "v")
	# 생명력·마나·지구력 (charstats: 시작 = 활력 + hpadd, 레벨·활력·에너지당 증가)
	var life: float = vit0 + int(cr.get("hpadd", 30)) + (st.vit - vit0) * q.call("LifePerVitality") + (P.lvl - 1) * q.call("LifePerLevel") + m.get("life", 0) + 22 * times_done("shell")
	var mana: float = ene0 + (st.ene - ene0) * q.call("ManaPerMagic") + (P.lvl - 1) * q.call("ManaPerLevel") + m.get("mana", 0)
	var sta: float = int(cr.get("stamina", 80)) + (st.vit - vit0) * q.call("StaminaPerVitality") + (P.lvl - 1) * q.call("StaminaPerLevel")
	st.maxLife = int(life * (1 + bo / 100.0)); st.maxMana = int(mana * (1 + bo / 100.0)); st.maxSta = int(sta * (1 + (pas.sta + bo) / 100.0))
	# 무기 피해: 무기(아이템 ED 포함) × (100 + 힘 + 숙련 + 버프)%
	var mn := 1; var mx := 2; var spd := .48
	if P.eq.has("weapon") and not broken(P.eq.weapon):
		var dm := D.dmg_of(P.eq.weapon)
		var wbb: Dictionary = D.BASES[P.eq.weapon.b]
		if wbb.has("throw"):
			var e: float = 1.0 + P.eq.weapon.m.get("ed", 0) / 100.0
			dm = [int(wbb.tmin * e) + P.eq.weapon.m.get("mind", 0), maxi(int(wbb.tmin * e), int(wbb.tmax * e)) + P.eq.weapon.m.get("maxd", 0)]
		mn = dm[0]; mx = dm[1]; spd = D.BASES[P.eq.weapon.b].spd
	st.wmin = mn; st.wmax = mx
	st.ed = float(st.str) + pas.ed      # 근접 무기: 힘 1당 1%
	st.rng = ""
	if P.eq.has("weapon") and not broken(P.eq.weapon):
		var wb: Dictionary = D.BASES[P.eq.weapon.b]
		if wb.has("ranged"): st.rng = "bow"; st.ed = float(st.dex) + pas.ed                          # 활·석궁: 민첩 1당 1%
		elif wb.has("throw"): st.rng = "throw"; st.ed = (st.str + st.dex) * .75 + pas.ed            # 투척: 힘·민첩 각 0.75%
	st.dmin = maxi(1, int(mn * (100 + st.ed) / 100.0)); st.dmax = maxi(st.dmin, int(mx * (100 + st.ed) / 100.0))
	st.fmax = m.get("fdmg", 0); st.fmin = int(ceil(st.fmax / 2.0))
	st.crit = pas.crit
	# 명중률: 민첩×5 − 35 + 직업 보정, 숙련 %
	st.ar = maxi(1, int((st.dex * 5 - 35 + int(cr.get("ToHitFactor", 0)) + m.get("ar", 0)) * (1 + (pas.th + m.get("arp", 0)) / 100.0)))
	var aura := merc_aura()
	if shr(7): st.ar *= 2.9
	if aura.k == "겨누는 등불": st.ar = int(st.ar * (1 + (75 + 15 * (aura.lv - 1)) / 100.0))
	var fz: Dictionary = pl.get("buffs", {}).get("frenzy", {})
	st.ias = m.get("ias", 0) + int(fz.get("ias", 0))
	st.aspd = _hero_aspd(float(m.get("ias", 0)), float(fz.get("ias", 0)), spd)
	# 방어: (방어구 + 민첩/4) × (1 + 강철 피부 + 고함 + 집중)%
	var defp: float = pas.def + buff_v("shout", "v") + (70 + 10 * (aura.lv - 1) if aura.k == "버티는 등불" else 0) + (buff_v("conc", "v") if has_buff("conc") else 0.0)
	st.def = roundi((df + st.dex/4.0) * (1 + defp / 100.0))
	if has_buff("berserk"): st.def = 0
	# 막기: (방패 + 직업 보정) × (민첩 − 15) / (레벨 × 2), 최대 75
	st.blk = clampf((blk + m.get("blk", 0) + int(cr.get("BlockFactor", 25))) * maxf(0, st.dex - 15) / (P.lvl * 2.0), 0, 75) if P.eq.has("shield") else 0.0
	# 저항: 아이템 + 천연 저항 − 난이도 페널티
	var pen := int(DB.tab("difficultylevels")[clampi(int(P.get("diff", 0)), 0, 2)].get("ResistPenalty", 0))
	var ar: int = m.get("allres", 0) + int(pas.res)
	pen += 8 * times_done("yeoni")
	st.res = {"f":mini(75, m.get("fres", 0)+ar+pen),"c":mini(75, m.get("cres", 0)+ar+pen),"l":mini(75, m.get("lres", 0)+ar+pen),"p":mini(75, m.get("pres", 0)+ar+pen)}
	# 이동 속도: 아이템(체감) + 스킬
	var fr: float = m.get("fr", 0)
	st.fr = int(150 * fr / (150 + fr) + pas.vel + float(fz.get("vel", 0))) if fr + pas.vel + float(fz.get("vel", 0)) != 0 else 0
	st.mf = m.get("mf", 0) + (int(test.mf) if P.get("sandbox", false) else 0); st.leech = m.get("leech", 0); st.regen = m.get("regen", 0); st.dr = m.get("dr", 0); st.cb = m.get("cb", 0); st.ds = m.get("ds", 0)
	# 원칙 특수 옵션: 상처 악화·처치 시 회복·가시·피해 감소·골드 발견·마나 흡수
	st.ow = m.get("ow", 0); st.laek = m.get("laek", 0); st.maek = m.get("maek", 0); st.thorns = m.get("thorns", 0); st.mdr = m.get("mdr", 0)
	st.drp = mini(50, m.get("drp", 0)); st.gf = m.get("gf", 0); st.mleech = m.get("mleech", 0); st.fhr = m.get("fhr", 0); st.cbf = m.get("cbf", 0)
	P.st = st
	P.life = minf(P.life, st.maxLife); P.mana = minf(P.mana, st.maxMana); P.sta = minf(float(P.get("sta", st.maxSta)), st.maxSta)
	if P.has("belt") and not pl.is_empty(): fit_belt()

## 원칙 세트 보너스: setitems.txt aprop(같은 세트 n개 이상 착용 시) + sets.txt 부분(PCode)·완성(FCode) 보너스
var set_mods_cache := {}
var set_info := {}      # 세트 이름 → [착용 수, 전체 수]
func set_mods() -> Dictionary:
	var cnt := {}
	for sl in P.eq:
		var it: Dictionary = P.eq[sl]
		if it.has("d2") and it.d2.q == "set" and it.d2.id and not broken(it): cnt[str(it.d2.get("set_name", ""))] = int(cnt.get(str(it.d2.get("set_name", "")), 0)) + 1
	var props := []
	set_info = {}
	for sn in cnt:
		var n: int = cnt[sn]
		var total := DB.tab("setitems").filter(func(r): return str(r.get("set", "")) == sn).size()
		set_info[sn] = [n, total]
		if n < 2: continue
		for sl in P.eq:
			var it: Dictionary = P.eq[sl]
			if not (it.has("d2") and it.d2.q == "set" and str(it.d2.get("set_name", "")) == sn): continue
			var r := DB.row("setitems", "index", it.d2.get("set_item", ""))
			for i in range(1, 6):
				if n >= i + 1:
					for ab in ["a", "b"]:
						var c = r.get("aprop%d%s" % [i, ab])
						if c != null: props.append_array(DB.roll_prop(str(c), r.get("apar%d%s" % [i, ab]), r.get("amin%d%s" % [i, ab]), r.get("amax%d%s" % [i, ab])))
		var sr := DB.row("sets", "index", sn)
		for i in range(2, 6):
			if n >= i:
				for ab in ["a", "b"]:
					var c = sr.get("PCode%d%s" % [i, ab])
					if c != null: props.append_array(DB.roll_prop(str(c), sr.get("PParam%d%s" % [i, ab]), sr.get("PMin%d%s" % [i, ab]), sr.get("PMax%d%s" % [i, ab])))
		if n >= total:
			for i in range(1, 9):
				var c = sr.get("FCode%d" % i)
				if c != null: props.append_array(DB.roll_prop(str(c), sr.get("FParam%d" % i), sr.get("FMin%d" % i), sr.get("FMax%d" % i)))
	set_mods_cache = D.d2_mods(props)
	return set_mods_cache

## 원칙 무기 바꾸기 (Ⅰ/Ⅱ): 무기·방패 두 벌
## 공격 버튼 기술(원칙 왼쪽 클릭 기술) — 무기 세트 Ⅰ·Ⅱ마다 따로 기억. -1 = 기본 공격
## 공격 버튼을 "던지기"로 골랐는지 (투창·던지는 도끼·칼을 들었을 때)
func atk_throw() -> bool: return int(P.get("atk_sk", [-1, -1])[clampi(int(P.get("wset", 0)), 0, 1)]) == -2 and str(P.st.get("rng", "")) == "throw"
func atk_skill() -> int:
	var a: Array = P.get("atk_sk", [-1, -1])
	var i := int(a[clampi(int(P.get("wset", 0)), 0, 1)])
	return i if i >= 0 and i < D.SK.size() and sk_lv(i) > 0 and not D.SK[i].passive else -1
func set_atk_skill(i: int) -> void:
	var a: Array = P.get("atk_sk", [-1, -1]).duplicate()
	a[clampi(int(P.get("wset", 0)), 0, 1)] = i
	P.atk_sk = a
	Sfx.play("pick"); toast("공격 버튼: " + (D.SK[i].n if i >= 0 else ("던지기" if i == -2 else "기본 공격")))

## 스킬 4칸 묶음 1·2 바꾸기 (무기 세트와 별개)
func swap_skill_page() -> void:
	var other: Array = P.get("slots_b", [-1, -1, -1, -1])
	P.slots_b = P.slots.duplicate()
	P.slots = other.map(func(v): return int(v))
	P.skpage = 1 - int(P.get("skpage", 0))
	Sfx.play("pick"); toast("기술 묶음 %d" % (P.skpage + 1))

func swap_weapons() -> void:
	if not P.has("eq2"): P.eq2 = {}
	var a: Dictionary = {}; var b: Dictionary = {}
	for k in ["weapon", "shield"]:
		if P.eq.has(k): a[k] = P.eq[k]
		if P.eq2.has(k): b[k] = P.eq2[k]
	for k in ["weapon", "shield"]:
		P.eq.erase(k)
		if b.has(k): P.eq[k] = b[k]
	P.eq2 = a; P.wset = 1 - int(P.get("wset", 0))
	recalc(); Sfx.play("equip"); toast("무기 " + ["Ⅰ", "Ⅱ"][P.wset])

## 원거리 무기 탄약: 활 → 화살통, 석궁 → 볼트통, 투척 무기 → 자기 수량
func ammo_item():
	if not P.eq.has("weapon"): return null
	var wb: Dictionary = D.BASES[P.eq.weapon.b]
	if wb.has("throw"): return P.eq.weapon
	if wb.has("ranged") and P.eq.has("shield") and P.eq.shield.has("d2") and P.eq.shield.d2.code == wb.ranged: return P.eq.shield
	return null
func ranged_attack(m: Dictionary, o := {}, turn := 0.0) -> bool:
	var am = ammo_item()
	if am == null or int(am.d2.get("qty", 0)) <= 0:
		toast("화살이 없습니다" if P.st.rng == "bow" else "던질 것이 없습니다"); return false
	am.d2.qty = int(am.d2.qty) - 1
	face(m); pl.swing = P.st.aspd; pl.swingMax = pl.swing; pl.actT = P.st.aspd
	var a := atan2(m.y - pl.y, m.x - pl.x)
	a += turn
	var ah := clampf(_d(m, pl) - m.r - .1, 0.0, 36.0 / Vector2((cos(a) - sin(a)) * D.IW, (cos(a) + sin(a)) * D.IH).length())          # 몸 한가운데가 아니라 뻗은 손 앞에서 나감
	area.proj.append({"x":pl.x + cos(a)*ah,"y":pl.y + sin(a)*ah,"vx":cos(a)*T2().arrow,"vy":sin(a)*T2().arrow,"r":.14,"life":T2().arrow_life,"kind":"arrow","own":"pl","o":o,"h0":40.0,"trip":maxf(.3, (_d(m, pl) - ah) / T2().arrow),"age":0.0,"wait":P.st.aspd*.22 + (.09 if turn > 0 else 0.0),"look":str(DB.row("weapons", "code", str(P.eq.weapon.d2.code)).get("type", "")) if P.st.rng == "throw" and P.eq.weapon.has("d2") else ""})
	pl.atkk = "throw" if P.st.rng == "throw" else ""
	Sfx.play("bow" if P.st.rng == "bow" else "swing")
	if int(am.d2.qty) == 0: toast(am.n + " 다 떨어짐"); recalc()
	return true

## 용병 오라 (살아 있고 가까이 있을 때): {k: 스킬 이름, lv}
func merc_aura() -> Dictionary:
	if merc.is_empty() or merc.dead or not merc.get("melee", false) or pl.is_empty(): return {"k": "", "lv": 0}
	return {"k": str(merc.get("skill", "")), "lv": int(merc.get("sk_lv", 1))}

func all_skills() -> int: return int(P.get("st", {}).get("allskill", 0))
func sk_lv(i: int) -> int: return sks.lvl_i(i)
func shr(k: int) -> bool: return P.has("shr") and P.shr != null and str(P.shr.k) == str(k) and P.shr.t > 0
func has_buff(k: String) -> bool: return pl.has("buffs") and pl.buffs.has(k)
func buff_v(k: String, f: String) -> float: return float(pl.buffs[k].get(f, 0)) if has_buff(k) else 0.0
func add_buff(k: String, t: float, o := {}) -> void:
	if not pl.has("buffs"): pl.buffs = {}
	o.t = t; pl.buffs[k] = o; recalc()
func buff_def() -> float: return 2.05 if shr(6) else 1.0      # 수호의 성소 +100%
func buff_dmg() -> float: return 2.9 if shr(7) else 1.0      # 전투의 성소 +200%

## 시험용(자동 플레이)만: 원칙 순서로 스킬 점수를 자동 분배
func auto_skills() -> void:
	var order := ["내려찍기", "짐승 울음", "뛰어넘기", "두 번 베기", "머리 울리기", "버티라는 외침", "칼 손버릇", "덮쳐 찍기", "한 점 겨누기", "굳은살", "기죽이는 외침", "모닥불 맹세", "불티 맴돌이", "그을린 살갗"]
	while P.kp > 0:
		var best := -1
		for k in order:
			var i: int = sks.idx(k)
			if i >= 0 and P.sk[i] == 0 and can_learn(i)[0]: best = i; break
		if best < 0:
			for k in ["불티 맴돌이", "내려찍기", "칼 손버릇"]:
				var i: int = sks.idx(k)
				if i >= 0 and can_learn(i)[0]: best = i; break
		if best < 0: break
		P.sk[best] += 1; P.kp -= 1
	var sl := []
	for k in ["내려찍기", "불티 맴돌이", "덮쳐 찍기", "버티라는 외침", "모닥불 맹세", "뛰어넘기", "짐승 울음"]:
		if sl.size() < 4 and sks.blvl(k) > 0: sl.append(sks.idx(k))
	while sl.size() < 4: sl.append(-1)
	P.slots = sl
	while P.sp > 0:
		var k := "str" if P.sp % 3 == 0 else ("vit" if P.sp % 3 == 1 else "dex")
		P.base[k] += 1; P.sp -= 1
	recalc()

# ================= grid / inventory =================
const INV := Vector2i(10, 8)
const CHARM := Vector2i(10, 4)    # 참 전용 가방 (여기 든 참만 효과)
const CUBE := Vector2i(3, 4)      # 녹임솥 내부 (원칙 크기)
func is_charm(it: Dictionary) -> bool: return it.has("d2") and D._d2_cat(it.d2.code) == "charm"
func is_cube(it: Dictionary) -> bool: return it.has("d2") and it.d2.code == "box"
## 내구력 0 = 원칙처럼 효과 없음
func broken(it: Dictionary) -> bool: return it.has("d2") and it.d2.has("dur") and int(it.d2.dur[0]) <= 0
func fits(list: Array, gw: int, gh: int, it: Dictionary, x: int, y: int, ign := -1) -> bool:
	var b: Dictionary = D.BASES[it.b]
	if x < 0 or y < 0 or x + b.w > gw or y + b.h > gh: return false
	for o in list:
		if o.id == ign: continue
		var ob: Dictionary = D.BASES[o.b]
		if x < o.gx + ob.w and x + b.w > o.gx and y < o.gy + ob.h and y + b.h > o.gy: return false
	return true
func place(list: Array, gw: int, gh: int, it: Dictionary) -> bool:
	for x in gw:
		for y in gh:
			if fits(list, gw, gh, it, x, y):
				it.gx = x; it.gy = y; list.append(it); return true
	return false

## Phase-1: equip upgrades automatically so drops matter before the inventory UI exists.
func auto_equip(it: Dictionary) -> void:
	var b: Dictionary = D.BASES[it.b]
	if not b.has("slot") or b.get("jew", 0) or it.req > P.lvl or P.st.str < b.str: return
	var slot: String = b.slot
	if slot == "ring": slot = "ring1" if not P.eq.has("ring1") else "ring2"
	if b.has("two") and P.eq.has("shield"): return
	if slot == "shield" and P.eq.has("weapon") and D.BASES[P.eq.weapon.b].has("two"): return
	var score := func(x) -> float:
		if x == null: return -1.0
		var v := 0.0
		if x.has("def"): v += D.def_of(x)
		if D.BASES[x.b].has("min"): var dm := D.dmg_of(x); v += (dm[0]+dm[1]) * 2.0
		for k in x.m: v += float(x.m[k]) * .6
		return v
	var cur = P.eq.get(slot)
	if score.call(it) > score.call(cur):
		P.inv.erase(it)
		if cur != null: place(P.inv, INV.x, INV.y, cur)
		P.eq[slot] = it
		recalc()
		toast(it.n + " 장착")

# ================= areas (3단계: 원칙 액트 1 — 야외 오픈맵 + 악의 굴) =================
## 지역 id = 원칙 levels.txt Id.  area 0 = 액트 1 야외 한 장(야영지 1, 핏빛 황야 2, 서리 평원 3, 잊힌 묘역 17)
## area 8 = 악의 굴.  1칸 = 원칙 2야드.
const AREA_OUT := 0
## 웨이포인트 (원칙 levels.txt Waypoint 순서): 지역 id → 그 웨이포인트가 있는 area 키
const WPS := {164: 164, 165: 164, 166: 164, 176: 176, 167: 167, 168: 167, 169: 167, 170: 170, 171: 170, 172: 170, 191: 191, 103: 103, 104: 103, 105: 103, 147: 147, 140: 140, 141: 140, 106: 140, 107: 107, 108: 107, 161: 161, 101: 101, 75: 75, 76: 75, 77: 75, 78: 78, 79: 78, 80: 78, 81: 81, 83: 81, 52: 52, 74: 74, 46: 46, 1: 0, 3: 0, 4: 4, 5: 5, 6: 5, 27: 27, 29: 29, 32: 32, 35: 35,
	40: 40, 48: 48, 42: 40, 57: 57, 43: 43, 44: 43}
const WP_ACT := {1: [1, 3, 4, 5, 6, 27, 29, 32, 35], 2: [40, 48, 42, 57, 43, 44, 52, 74, 46], 3: [75, 76, 77, 78, 79, 80, 81, 83, 101], 4: [103, 104, 105, 147, 140, 141, 106, 107, 108, 161], 5: [164, 165, 166, 176, 167, 168, 169, 170, 171, 172, 191]}
## 액트 1 지역 연결 (area 키 = 원칙 level id, 야외 묶음은 0·4·5·27).  up = 올라가는 곳, down = 다음 층, out = 다른 출구, pz/oz = 그 출구가 있는 지역 이름
const LV := {
	4: {"gen":"stony"}, 5: {"gen":"wood"}, 27: {"gen":"cloister"}, 38: {"gen":"burning"},
	8: {"gen":"den","up":0,"pz":2},
	9: {"gen":"cave","up":0,"pz":3,"down":13}, 13: {"gen":"cave_s","up":9},
	10: {"gen":"cave","up":4,"pz":4,"out":5,"oz":5,"down":14}, 14: {"gen":"cave_s","up":10},
	11: {"gen":"cave","up":5,"pz":6,"down":15}, 15: {"gen":"cave_s","up":11},
	12: {"gen":"cave","up":5,"pz":7,"down":16}, 16: {"gen":"cave_s","up":12},
	18: {"gen":"crypt","up":0,"pz":17}, 19: {"gen":"crypt","up":0,"pz":17},
	21: {"gen":"crypt","up":5,"pz":6,"down":22}, 22: {"gen":"crypt","up":21,"down":23}, 23: {"gen":"crypt","up":22,"down":24}, 24: {"gen":"crypt","up":23,"down":25}, 25: {"gen":"crypt_s","up":24},
	28: {"gen":"crypt","up":27,"pz":27,"down":29}, 29: {"gen":"crypt","up":28,"down":30}, 30: {"gen":"crypt","up":29,"down":31}, 31: {"gen":"crypt","up":30,"down":32},
	32: {"gen":"crypt_s","up":31,"down":33}, 33: {"gen":"crypt_s","up":32,"down":34},
	39: {"gen":"iron","up":0,"pz":1},                      # 숨은 곳: 쇠 무덤(쇠 먹는 돼지가 판 굴)
	# 액트 2
	84: {"gen":"cave","up":75,"pz":76}, 85: {"gen":"cave","up":75,"pz":76}, 86: {"gen":"cave","up":75,"pz":77,"down":87}, 87: {"gen":"cave","up":86,"down":90}, 90: {"gen":"cave_s","up":87},
	88: {"gen":"crypt","up":78,"pz":78,"down":89}, 89: {"gen":"crypt","up":88,"down":91}, 91: {"gen":"crypt_s","up":89}, 92: {"gen":"crypt","up":78,"pz":80,"down":93}, 93: {"gen":"crypt_s","up":92},
	94: {"gen":"crypt_s","up":78,"pz":80}, 95: {"gen":"crypt_s","up":78,"pz":80}, 96: {"gen":"crypt_s","up":81,"pz":81}, 97: {"gen":"crypt_s","up":81,"pz":81}, 98: {"gen":"crypt_s","up":81,"pz":82}, 99: {"gen":"crypt_s","up":81,"pz":82},
	100: {"gen":"crypt","up":81,"pz":83,"down":101}, 101: {"gen":"crypt","up":100,"down":102}, 102: {"gen":"faithhall","up":101},
	75: {"gen":"act3a"}, 78: {"gen":"act3b"}, 81: {"gen":"act3c"},
	40: {"gen":"act2a"}, 43: {"gen":"act2b"},
	47: {"gen":"crypt","up":40,"pz":40,"down":48}, 48: {"gen":"crypt","up":47,"down":49}, 49: {"gen":"crypt","up":48},
	55: {"gen":"crypt","up":40,"pz":41,"down":59}, 59: {"gen":"crypt","up":55},
	56: {"gen":"crypt","up":40,"pz":42,"down":57}, 57: {"gen":"crypt","up":56,"down":60}, 60: {"gen":"crypt","up":57},
	62: {"gen":"cave","up":43,"pz":43,"down":63}, 63: {"gen":"cave","up":62,"down":64}, 64: {"gen":"cave","up":63},
	65: {"gen":"crypt","up":43,"pz":44}, 58: {"gen":"crypt","up":43,"pz":45,"down":61}, 61: {"gen":"crypt","up":58},
	51: {"gen":"crypt","up":40,"pz":40,"down":52}, 52: {"gen":"crypt","up":51,"down":53}, 53: {"gen":"crypt","up":52,"down":54}, 54: {"gen":"crypt","up":53}, 74: {"gen":"library","up":54}, 46: {"gen":"act2c"},
	66: {"gen":"crypt_s","up":46,"pz":46}, 67: {"gen":"crypt_s","up":46,"pz":46}, 68: {"gen":"crypt_s","up":46,"pz":46}, 69: {"gen":"crypt_s","up":46,"pz":46}, 70: {"gen":"crypt_s","up":46,"pz":46}, 71: {"gen":"crypt_s","up":46,"pz":46}, 72: {"gen":"crypt_s","up":46,"pz":46}, 73: {"gen":"kinghall","up":66},
	# 액트 5
	164: {"gen":"act5a"}, 167: {"gen":"act5b"}, 170: {"gen":"act5c"},
	173: {"gen":"cave","up":164,"pz":165,"down":174}, 174: {"gen":"cave","up":173}, 178: {"gen":"crypt_s","up":164,"pz":165}, 175: {"gen":"crypt","up":164,"pz":166,"down":176}, 176: {"gen":"crypt","up":175,"down":177}, 177: {"gen":"crypt_s","up":176},
	179: {"gen":"cave","up":167,"pz":167,"down":180}, 180: {"gen":"cave","up":179}, 181: {"gen":"crypt","up":167,"pz":168,"down":182}, 182: {"gen":"crypt","up":181}, 183: {"gen":"crypt_s","up":167,"pz":168}, 184: {"gen":"cave","up":167,"pz":169,"down":185}, 185: {"gen":"cave","up":184},
	189: {"gen":"crypt_s","up":170,"pz":170}, 186: {"gen":"crypt","up":170,"pz":171,"down":187}, 187: {"gen":"crypt","up":186,"down":188}, 188: {"gen":"crypt_s","up":187}, 190: {"gen":"crypt","up":170,"pz":172,"down":191}, 191: {"gen":"crypt","up":190,"down":192}, 192: {"gen":"skyhall","up":191},
	# 액트 4
	103: {"gen":"act4a"}, 140: {"gen":"act4b"}, 107: {"gen":"act4c"},
	143: {"gen":"crypt","up":103,"pz":104,"down":144}, 144: {"gen":"crypt","up":143}, 145: {"gen":"crypt_s","up":103,"pz":105}, 146: {"gen":"crypt","up":103,"pz":105,"down":147}, 147: {"gen":"crypt","up":146,"down":148}, 148: {"gen":"crypt_s","up":147},
	149: {"gen":"cave","up":140,"pz":140,"down":150}, 150: {"gen":"cave","up":149}, 151: {"gen":"crypt","up":140,"pz":141,"down":152}, 152: {"gen":"crypt_s","up":151}, 153: {"gen":"crypt","up":140,"pz":106,"down":154}, 154: {"gen":"crypt","up":153,"down":155}, 155: {"gen":"crypt_s","up":154}, 156: {"gen":"crypt_s","up":140,"pz":106},
	157: {"gen":"cave","up":107,"pz":107,"down":158}, 158: {"gen":"cave","up":157}, 159: {"gen":"crypt_s","up":107,"pz":107}, 163: {"gen":"crypt_s","up":107,"pz":142}, 160: {"gen":"crypt","up":107,"pz":108,"down":161}, 161: {"gen":"crypt","up":160,"down":162}, 162: {"gen":"hearthhall","up":161},
	34: {"gen":"crypt","up":33,"down":35}, 35: {"gen":"crypt","up":34,"down":36}, 36: {"gen":"crypt","up":35,"down":37}, 37: {"gen":"crypt_s","up":36},
}
const OUTDOOR := [0, 4, 5, 27, 38, 40, 43, 46, 75, 78, 81, 103, 140, 107, 164, 167, 170]
const TOWNS := {1: 0, 2: 40, 3: 75, 4: 103, 5: 164}         # 액트 → 마을이 있는 야외 묶음
const TOWN_Z := [1, 40, 75, 103, 164]
## 야외끼리 이어지는 출구 이름 (어느 지역으로 나가는지)
const CZ := {"164>167": 167, "167>164": 166, "167>170": 170, "170>167": 169, "103>140": 140, "140>103": 105, "140>107": 107, "107>140": 106, "75>78": 78, "78>75": 77, "78>81": 81, "81>78": 80, "0>4": 4, "4>0": 3, "5>27": 26, "27>5": 7, "5>21": 20, "40>43": 43, "43>40": 42}
## 슈퍼유니크 (superuniques.txt): 지역 → [원칙 이름, monstats id, 엠버폴 이름, 보물 TC]
const SU := {173: ["굴 파는 어미", "iceworm1", "굴을 파는 어미", "막 5 이름 A"], 174: ["Haesol", "haesol", "메아리 사냥꾼 해솔", "막 5 이름 A"], 178: ["오두막 지키는 늑대", "icewolf2", "오두막을 지키는 늑대", "막 5 이름 A"], 177: ["Nuri", "nuri", "봄을 기다리는 산파 누리", "막 5 이름 A"],
	180: ["배를 삼킨 것", "iceworm2", "배를 삼킨 것", "막 5 이름 A"], 182: ["줄 쥔 광부", "sleeper3", "줄을 놓지 않는 광부", "막 5 이름 A"], 183: ["곳간 터는 꼬마", "icicle3", "곳간을 터는 고드름", "막 5 이름 A"], 185: ["틈 밑 올빼미", "owl3", "틈 밑의 올빼미", "막 5 이름 B"],
	189: ["초소 지키는 등불", "wisp2", "초소를 지키는 등불", "막 5 이름 B"], 188: ["Garam", "garam", "아무도 못 넘게 하는 가람", "막 5 이름 B"], 191: ["불씨 세는 파수", "golem3", "불씨를 세는 파수", "막 5 이름 B"],
	140: ["유리 삼킨 파수", "glass1", "유리를 삼킨 파수", "막 4 이름 A"], 107: ["강 건넌 기수", "doomknight2", "강을 못 건넌 기수", "막 4 이름 B"], 144: ["참호 어미", "vilemother1", "참호를 물려받은 어미", "막 4 이름 A"], 145: ["이불 걷는 손", "fingermage1", "이불을 걷는 손", "막 4 이름 A"],
	148: ["Seohan", "seohan", "떠나지 못한 부장 서한", "막 4 이름 A"], 150: ["눈물 지키는 유리", "glass2", "눈물을 지키는 유리", "막 4 이름 A"], 152: ["뼈 세는 외눈", "blunderbore4", "뼈를 세는 외눈", "막 4 이름 B"], 155: ["Judge", "judge", "모두를 벌준 재판관 선우", "막 4 이름 B"], 156: ["Forgeman", "forgeman", "모루를 삼킨 이", "막 4 이름 B"],
	158: ["불목 삼킨 것", "regurgitator3", "불목을 삼킨 것", "막 4 이름 B"], 159: ["점호하는 기사", "doomknight2", "아직 점호하는 기사", "막 4 이름 B"], 163: ["봉화 잃은 보초", "fingermage2", "봉화를 잃은 보초", "막 4 이름 B"], 161: ["담요 태운 어깨", "megademon3", "담요를 태운 어깨", "막 4 이름 B"],
	85: ["실 잣는 어미", "arach4", "실 잣는 어미", "막 3 이름 A"], 90: ["늪 밑 술래", "willowisp1", "늪 밑 술래", "막 3 이름 A"], 91: ["북 치는 어른", "dollshaman4", "북 치는 어른", "막 3 이름 B"], 78: ["벼락 맞은 가시", "thornhulk3", "벼락 맞은 가시나무", "막 3 이름 B"],
	92: ["물길 서리날개", "batdemon3", "물길의 서리날개", "막 3 이름 B"], 94: ["절 지키는 사라", "corruptrogue5", "절 지키는 사라", "막 3 이름 C"], 74: ["Summoner", "summoner", "서고의 미치광이 유진", "서고"], 39: ["쇠산 어미", "ironboar1", "쇠산 어미", "막 2 이름 A"], 9: ["고드름 시울", "cr_archer1", "고드름 활 시울", "막 1 이름 A"], 18: ["빗장뼈", "skeleton1", "빗장뼈", "막 1 이름 A"],
	4: ["벼락 숯꼬마", "cinder2", "벼락 맞은 숯꼬마", "막 1 이름 B"], 5: ["등걸머리", "brute2", "등걸머리", "막 1 이름 B"],
	38: ["Mayor", "mayor", "마을을 태운 이장", "Mayor"], 25: ["The Stargazer", "corruptrogue3", "별 읽는 여자 리안", "Stargazer"],
	28: ["The Smith", "smith", "쇠가 된 마르", "막 1 이름 B"], 30: ["격리실 문지기", "bighead2", "격리실 문지기", "막 1 이름 B"],
	33: ["녹슨 기도", "skmage_pois3", "녹슨 기도", "막 1 이름 C"],
	49: ["Embalmer", "embalmer", "물길의 염쟁이", "Embalmer"], 60: ["붉은 표범", "pantherwoman1", "붉은 표범", "막 2 이름 A"],
	64: ["알 품은 어미", "maggotqueen1", "알 품은 어미", "막 2 이름 B"], 61: ["허물 벗는 사제", "clawviper3", "허물 벗는 사제", "막 2 이름 B"],
	65: ["모래 밑 노인", "darkelder", "모래 밑 노인", "막 2 이름 B"], 43: ["불꽃 등딱지", "scarab2", "불꽃 등딱지", "막 2 이름 B"],
	59: ["붕대 끄는 이", "mummy2", "붕대 끄는 이", "막 2 이름 A"]}

const Tales := preload("res://scripts/tales.gd")
const ZSET := {103: [104, 105], 140: [140, 141, 106], 107: [142, 108], 164: [165, 166], 167: [167, 168, 169], 170: [170, 171]}      # 들판 지도 한 장에 든 지역들
## 지금 마을에서 그 사람이 할 만한 말. 끝낸 임무 가운데 가장 나중 것의 말을 먼저, 가끔 늘 하는 말도
func say_of(n: Dictionary) -> String:
	var act := TOWN_Z.find(zone_now()) + 1; var S: Array = Tales.SAY.get(act, {}).get(str(n.k), [])
	if S.is_empty(): return ""
	var on := S.filter(func(q): return q[0] == "" or int(P.q.get(q[0], 0)) >= 3); var L: Array = on[-1][1] if randf() < .7 else on[randi() % on.size()][1]
	return L[randi() % L.size()]
func read_memo(z: int) -> void:
	var M: Array = Tales.MEMO[z]; if not P.has("memo"): P.memo = []
	talk_q.append({"n": {"k":"memo"}, "who": M[1], "t": M[2], "sub": DB.area_name(z), "goal": false})
	if P.memo.has(M[0]): return
	P.memo.append(M[0]); gain_exp(40 * maxi(1, int(DB.row("levels", "Id", z).get("MonLvlEx", 1)))); var set_: Array = Tales.MEMO.values().filter(func(q): return q[0][0] == M[0][0]); var got: int = set_.filter(func(q): return P.memo.has(q[0])).size()
	toast("기록 %d/%d · 임무 창의 '기록'에서 다시 읽을 수 있습니다" % [got, set_.size()])
	if got == set_.size():
		drop(pl.x, pl.y, {"kind":"item","it":D.mk_rune(mini(D.RUNES.size() - 1, 13 if M[0][0] == "a" else 17))}); Sfx.play("rune")
		talk_q.append({"n": {"k":"memo"}, "who": "%s의 기록을 모두 모았습니다" % ("재의 땅" if M[0][0] == "a" else "눈 덮인 산"), "t": "종이 사이에 끼워져 있던 룬 하나가 발밑에 떨어집니다.", "sub": "", "goal": true})

func mk_area(kind: String, f := 0) -> Dictionary:
	var a := {"kind":kind,"floor":f,"mons":[],"loot":[],"proj":[],"npcs":[],"objs":[],"decals":[],"noExit":false,"wp":false}
	if f == AREA_OUT:
		a.th = "field"; a.map = MapGen.gen_act1(); a.name = DB.area_name(1); a.sub = "액트 1"
		TOWN_FIRE = a.map.fire; TOWN_PORTAL = a.map.portal
		var F := TOWN_FIRE
		# 원칙 로그 야영지 역할 그대로: 아카라(치유·물약·마법 지팡이) 찰시(대장장이·수리) 기드(도박) 카샤(용병) 와리브(상단) 화로지기(무료 감정). 자리는 town1.json
		a.npcs = [{"k":"stash","n":"보관함","x":a.map.stash.x,"y":a.map.stash.y}, {"k":"fire","n":"","x":F.x,"y":F.y}]
		for q in a.map.npc_at: a.npcs.append({"k": q[0], "n": NPC_NAME[q[0]], "x": q[1], "y": q[2], "fx": {"south": 1.0, "south-east": 1.0, "south-west": 0.0, "west": -1.0}.get(q[3], 1.0), "fy": {"south": 1.0, "south-east": 0.0, "south-west": 1.0, "west": 1.0}.get(q[3], 1.0)})
		_pig_npc(a, F)
		if int(P.q.get("keeper", 0)) < 3: a.npcs = a.npcs.filter(func(n): return n.k != "elder")   # 원칙: 화로지기은 구해 온 뒤에 야영지에
		var m: Dictionary = a.map
		m.wps = {1: m.town_wp, 3: m.wpPos}; m.links = []; m.spots = {}
		for cv in m.caves: m.links.append({"x": cv.x, "y": cv.y, "to": cv.to})
		m.links.append({"x": m.stairs.x, "y": m.stairs.y, "to": 4})
		var bg: Array = m.rooms.filter(func(r): return r.z == 17 and Vector2(r.cx, r.cy).distance_to(m.raven) > 12)
		bg.shuffle()
		if m.get("crypts", []).size() == 2:                     # 납골당·묘실 문 앞
			for i in 2: MapGen._link(m, m.crypts[i].x, m.crypts[i].y, [18, 19][i])
		else:
			for i in mini(2, bg.size()): MapGen._link(m, bg[i].cx, bg[i].cy, [18, 19][i])
		if bool(P.get("pig", {}).get("open", false)): _open_burrow(a)
		for l in m.links: l.z = CZ.get("0>%d" % l.to, l.to)
		_npc_wps(a)
		populate_d2(a)
	else:
		_mk_level(a, f)
	for cp in P.get("corpses", []):
		if int(cp.f) != f: continue
		if cp.get("town", false): cp.x = TOWN_FIRE.x + 2.0 + randf(); cp.y = TOWN_FIRE.y + 1.5
		a.objs.append({"k":"corpse","x":float(cp.x),"y":float(cp.y),"cid":cp.id,"used":false})
	a.exp = PackedByteArray(); a.exp.resize(a.map.W * a.map.H)
	return a

## 루트 골레인 NPC (원칙 액트 2 역할): 파라(대장장이·치유) 드로그난(마법 물품) 리산더(물약) 엘직(도박) 그레이즈(용병) 와리브(상단) 아트마(라다먼트 임무)
const NPC2 := {"smith":"유리장이 하산","magic":"별자리꾼 마딘","potion":"향료상 지라","gambler":"찻집 주인 오마르","captain":"창잡이 우두머리 가산","caravan":"소금장수 바릭","dye":"염색집 살마",
	"water":"물 배급관 나딤","ferry":"나룻배 주인 카림","elder":"화로지기 오벤"}
const NPC3 := {"smith":"닻장이 보라","potion":"이끼약사 노야","gambler":"앵무 장수 페페","captain":"둑지기 자하","magic":"등대지기 루마","chief":"나루 촌장 온다","netgran":"그물 깁는 소리 할멈","ferry":"나룻배 주인 카림","elder":"화로지기 오벤"}
const NPC4 := {"smith":"투구장이 하르","potion":"재 씻는 할멈 무아","gambler":"뼈 주사위 도르","captain":"요새지기 세단","magic":"유리 부는 리솔","chief":"장군의 부관 해인","watch":"연기 보는 타마","elder":"화로지기 오벤"}
const NPC5 := {"smith":"도끼장이 고로","potion":"산파 다온","gambler":"주전자 장수 무돌","captain":"고갯마루 파수 태오","magic":"서리 읽는 한결","chief":"등불지기 소연","rope":"줄잡이 바우네"}
const NPCS := {2: NPC2, 3: NPC3, 4: NPC4, 5: NPC5}
func _act5_npcs(a: Dictionary) -> void:
	var NP: Dictionary = a.map.npc_pos
	a.npcs.append({"k":"stash","n":"보관함","x":NP.stash.x,"y":NP.stash.y})
	for k in NPC5: a.npcs.append({"k":k,"n":NPC5[k],"x":NP[k].x,"y":NP[k].y,"act":5,"home":5,"fx":MapGen.PXN.FACE[k].x,"fy":MapGen.PXN.FACE[k].y})
	_pig_npc(a, NP.fire)
## 오벤이 산으로 가며 열고 간 불문: 쪽지를 읽으면 그 옆에 나타남
func _open_snow(a: Dictionary) -> void:
	if a.map.links.any(func(l): return l.to == 164): return
	var c: Vector2 = a.map.npc_pos.fire + Vector2(-2.4, 6.4); a.map.links.append({"x": c.x, "y": c.y, "to": 164, "z": 164, "portal": true}); a.objs.append({"k":"rportal","x":c.x,"y":c.y,"used":false})
## 연이의 물건: 지역 → [기억 이름, 물건, 있는 곳]
const KEEP := {178: ["doll", "나무 인형", "사냥꾼 오두막"], 185: ["mitten", "빨간 벙어리장갑", "빙하 틈 2층"], 189: ["namecup", "이름 새긴 컵", "꺼진 초소"]}
func _act4_npcs(a: Dictionary) -> void:
	var NP: Dictionary = a.map.npc_pos; var gone := int(P.q.get("mujin", 0)) >= 2      # 장군이 쓰러진 뒤: 오벤은 쪽지만 남기고 떠남
	a.npcs.append({"k":"stash","n":"보관함","x":NP.stash.x,"y":NP.stash.y})
	for k in ["smith", "potion", "gambler", "captain", "magic", "chief", "watch"]:
		a.npcs.append({"k":k,"n":NPC4[k],"x":NP[k].x,"y":NP[k].y,"act":4,"home":4,"fx":MapGen.PXA.FACE[k].x,"fy":MapGen.PXA.FACE[k].y})
	if gone: _oven_note(a)
	elif int(P.q.get("keeper", 0)) >= 3: a.npcs.append({"k":"elder","n":NPC4.elder,"x":NP.elder.x,"y":NP.elder.y,"act":1,"fx":.4,"fy":1.0})
	_pig_npc(a, NP.fire)
func _oven_note(a: Dictionary) -> void:
	a.npcs = a.npcs.filter(func(n): return n.k != "elder")
	if not a.objs.any(func(o): return o.k == "ovennote"): a.objs.append({"k":"ovennote","x":a.map.npc_pos.elder.x,"y":a.map.npc_pos.elder.y,"used":int(P.qf.get("note", 0)) == 1})
func _act3_npcs(a: Dictionary) -> void:
	var NP: Dictionary = a.map.npc_pos
	a.npcs.append({"k":"stash","n":"보관함","x":NP.stash.x,"y":NP.stash.y})
	for k in ["smith", "potion", "gambler", "captain", "magic", "chief", "netgran", "ferry"]:
		a.npcs.append({"k":k,"n":NPC3[k],"x":NP[k].x,"y":NP[k].y,"act":3 if k != "ferry" else 2,"home":3,"fx":MapGen.PXW.FACE[k].x,"fy":MapGen.PXW.FACE[k].y})
	if int(P.q.get("keeper", 0)) >= 3: a.npcs.append({"k":"elder","n":NPC3.elder,"x":NP.elder.x,"y":NP.elder.y,"act":1,"fx":.4,"fy":1.0})
	_pig_npc(a, NP.fire)
func _act2_npcs(a: Dictionary) -> void:
	var NP: Dictionary = a.map.npc_pos
	a.npcs.append({"k":"stash","n":"보관함","x":NP.stash.x,"y":NP.stash.y})
	for k in ["smith", "magic", "potion", "gambler", "captain", "caravan", "dye", "water", "ferry"]:
		a.npcs.append({"k":k,"n":NPC2[k],"x":NP[k].x,"y":NP[k].y,"act":2,"fx":MapGen.PXS.FACE[k].x,"fy":MapGen.PXS.FACE[k].y})
	if int(P.q.get("keeper", 0)) >= 3: a.npcs.append({"k":"elder","n":NPC2.elder,"x":NP.elder.x,"y":NP.elder.y,"act":1,"fx":.4,"fy":1.0})
	_pig_npc(a, NP.fire)

func _npc_wps(a: Dictionary) -> void:
	for wid in a.map.get("wps", {}):
		var wp: Vector2 = a.map.wps[wid]
		a.npcs.append({"k":"wp","n":"화로","x":wp.x,"y":wp.y,"wid":wid})
	a.wp = not a.map.get("wps", {}).is_empty()

## 액트 1 나머지 지역 만들기 (야외 묶음 · 동굴 · 지하 묘지 · 감옥 · 카타콤 …)
func _mk_level(a: Dictionary, f: int) -> void:
	var L: Dictionary = LV.get(f, {"gen": "crypt", "up": 0})
	a.lid = f
	a.name = DB.area_name(f); a.sub = "액트 1"
	match str(L.gen):
		"stony": a.th = "field"; a.map = MapGen.gen_stony()
		"wood": a.th = "field"; a.map = MapGen.gen_wood()
		"cloister": a.th = "field"; a.map = MapGen.gen_cloister()
		"burning": a.th = "field"; a.map = MapGen.gen_burning()
		"act2a": a.th = "field"; a.map = MapGen.gen_act2a(); a.name = DB.area_name(40); a.sub = "액트 2"
		"act3a": a.th = "field"; a.map = MapGen.gen_act3a(); a.name = DB.area_name(75)
		"act3b": a.th = "field"; a.map = MapGen.gen_act3b()
		"act3c": a.th = "field"; a.map = MapGen.gen_act3c()
		"act2c": a.th = "field"; a.map = MapGen.gen_act2c()
		"act4a": a.th = "field"; a.map = MapGen.gen_act4a(); a.name = DB.area_name(103)
		"act5a": a.th = "field"; a.map = MapGen.gen_act5a(); a.name = DB.area_name(164)
		"act5b": a.th = "field"; a.map = MapGen.gen_act5b()
		"act5c": a.th = "field"; a.map = MapGen.gen_act5c()
		"skyhall": a.th = "crypt"; a.map = MapGen.gen_hearthhall(192)
		"act4b": a.th = "field"; a.map = MapGen.gen_act4b()
		"act4c": a.th = "field"; a.map = MapGen.gen_act4c()
		"hearthhall": a.th = "crypt"; a.map = MapGen.gen_hearthhall()
		"library": a.th = "crypt"; a.map = MapGen.gen_library()
		"faithhall": a.th = "crypt"; a.map = MapGen.gen_faithhall()
		"kinghall": a.th = "crypt"; a.map = MapGen.gen_kinghall()
		"act2b": a.th = "field"; a.map = MapGen.gen_act2b(); a.sub = "액트 2"
		"den": a.th = "cave"; a.map = MapGen.gen_den()
		"cave": a.th = "cave"; a.map = MapGen.gen_cave2(140, 110, 9, f)
		"iron": a.th = "cave"; a.map = MapGen.gen_cave2(140, 110, 9, f); a.sub = "숨은 곳"
		"cave_s": a.th = "cave"; a.map = MapGen.gen_cave2(66, 56, 3, f)
		_ when f in range(18, 38) or f in range(47, 73) or f in range(88, 102) or f in range(143, 164) or f in range(175, 193): a.th = "crypt"; a.map = MapGen.gen_hall(L.gen != "crypt_s", f, L.has("down"))
		"crypt_s": a.th = "crypt"; a.map = MapGen.gen_dungeon(false)
		_: a.th = "crypt"; a.map = MapGen.gen_dungeon(true)
	var m: Dictionary = a.map
	if not m.has("links"):
		m.links = []; m.wps = {}; m.spots = {}; m.zone_id = f
		m.links.append({"x": m.entr.x, "y": m.entr.y, "to": int(L.up)})
		var st: Vector2 = m.stairs
		if L.has("down"): m.links.append({"x": st.x, "y": st.y, "to": int(L.down)})
		elif m.t[int(st.y) * m.W + int(st.x)] != 0: m.t[int(st.y) * m.W + int(st.x)] = 1      # 안 쓰는 계단 자리(물건이 놓였으면 그대로 막힘)
		if L.has("out"):
			var mid: Dictionary = m.rooms[m.rooms.size() / 2]; var oa: Vector2 = m.get("out_at", Vector2(mid.cx, mid.cy))
			MapGen._link(m, oa.x, oa.y, int(L.out))
		if WPS.has(f): m.wps[f] = m.wpPos
	m.links = m.links.filter(func(l): return LV.has(int(l.to)) or int(l.to) == 0)      # 아직 없는 곳으로 가는 문은 닫힘
	# 링크 이름(어느 지역으로 가는지)
	for l in m.links:
		var to: int = l.to
		if to in OUTDOOR:
			if L.get("up", -1) == to: l.z = L.get("pz", to)
			elif L.get("out", -1) == to: l.z = L.get("oz", to)
			else: l.z = CZ.get("%d>%d" % [f, to], to)
		else: l.z = CZ.get("%d>%d" % [f, to], to)
	if f == 38: m.links.append({"x": m.portal_back.x, "y": m.portal_back.y, "to": 4, "z": 4, "portal": true})
	if f == 73: for l in m.links: l.to = tomb_id(); l.z = l.to; l.portal = true
	if f == 74: for l in m.links: l.portal = true
	if f == 40: m.links.append({"x": m.npc_pos.palace.x, "y": m.npc_pos.palace.y, "to": 51, "z": 51})
	if f == 46: m.links.append({"x": m.portal_back.x, "y": m.portal_back.y, "to": 74, "z": 74, "portal": true})
	if f == 54: m.links.append({"x": m.far.cx + .5, "y": m.far.cy + .5, "to": 74, "z": 74, "portal": true})
	if f == 40: _act2_npcs(a)
	if f == 75: _act3_npcs(a)
	if f == 103: _act4_npcs(a); if int(P.qf.get("note", 0)) == 1: _open_snow(a)
	if f == 164: _act5_npcs(a)
	if f == 102 and int(P.q.get("gaon", 0)) >= 2: _open_ash(a)
	if f >= 40: a.sub = "액트 2" if f < 75 else ("액트 3" if f < 103 else ("액트 4" if f < 164 else "액트 5"))
	if f == 60: a.objs.append({"k":"hchest","x":m.far.cx + .5,"y":m.far.cy - 1.5,"used":false})
	if f == 4 and int(P.get("qf", {}).get("cairn", 0)): _open_burning(a)
	_npc_wps(a)
	populate_d2(a)

## 돌무덤 다섯 개를 모두 건드리면 붉은 포털(불타는 마을)
func _open_burning(a: Dictionary) -> void:
	var c: Vector2 = a.map.spots.cairn
	if a.map.links.any(func(l): return l.to == 38): return
	a.map.links.append({"x": c.x, "y": c.y, "to": 38, "z": 38, "portal": true})
	a.objs.append({"k":"rportal","x":c.x,"y":c.y,"used":false})

## 가온이 쓰러진 자리: 재의 땅(4막)으로 가는 붉은 불문
func _open_ash(a: Dictionary) -> void:
	if a.map.links.any(func(l): return l.to == 103): return
	var c := Vector2(a.map.far.cx + .5, a.map.far.cy + 5.5); a.map.links.append({"x": c.x, "y": c.y, "to": 103, "z": 103, "portal": true}); a.objs.append({"k":"rportal","x":c.x,"y":c.y,"used":false})
const BEACON := {158: ["bc1", "불목 굴 2층"], 159: ["bc2", "빈 병영"], 107: ["bc3", "식은 둑"]}
func beacons_left() -> Array: return BEACON.values().filter(func(b): return int(P.qf.get(b[0], 0)) == 0)

## 진짜 왕의 무덤: 캐릭터마다 일곱 중 하나 (66~72)
func tomb_id() -> int:
	if not P.has("qf"): P.qf = {}
	if not P.qf.has("tomb"): P.qf.tomb = 66 + randi() % 7
	return int(P.qf.tomb)
## 아직 못 지나가는 문이면 까닭, 지나갈 수 있으면 ""
func link_lock(l: Dictionary) -> String:
	if P.get("sandbox", false): return ""
	if int(l.to) == 51 and int(area.floor) == 40 and int(P.q.get("sun", 0)) < 2: return "왕궁 문이 잠겨 있습니다 · 마딘의 임무를 먼저 끝내세요"
	if int(l.to) == 100 and int(P.qf.get("bell", 0)) == 0: return "사당 문이 꿈쩍도 않습니다 · 문 앞 종틀에 걸 종이 있어야 합니다"
	if int(l.to) == 107 and int(area.floor) == 140 and int(P.q.get("judge", 0)) < 2: return "불의 강 철교가 올라가 있습니다 · 열쇠는 큰 재판소의 재판관이 갖고 있습니다"
	if int(l.to) == 170 and int(area.floor) == 167 and int(P.q.get("rope", 0)) < 3: return "빙하가 갈라져 건널 수 없습니다 · 줄잡이 바우네가 줄다리를 놓아야 합니다"
	if int(l.to) == 190 and int(area.floor) == 170 and (int(P.q.get("giant", 0)) < 2 or int(P.q.get("yeoni", 0)) < 2): return "문이 열리지 않습니다 · " + ("파수 가람이 아직 길을 막고 있습니다" if int(P.q.get("giant", 0)) < 2 else "문에 작은 손자국이 있습니다 · 연이의 물건 셋이 필요합니다")
	if int(l.to) == 160 and int(area.floor) == 107 and beacons_left().size(): return "봉화의 열기 때문에 다가갈 수 없습니다 · 남은 봉화: " + ", ".join(beacons_left().map(func(b): return b[1]))
	return ""
## 깨진 종 조각: 지역 → [기억 이름, 조각, 있는 곳]
const BELL := {85: ["b1", "종의 입", "거미 어미 굴"], 91: ["b2", "종의 어깨", "난쟁이 굴 3층"], 93: ["b3", "종의 고리", "나루 물길 2층"]}
func _council(a: Dictionary, c: Vector2, z: int, names: Array) -> void:
	for i in names.size():
		var p := c + Vector2(i * 2.4 - (names.size() - 1) * 1.2, (i % 2) * 1.6 if z == 83 else (i * 8.0 - 4.0))
		for t in 30:
			if free_at_a(a, p.x, p.y, .5): break
			p = c + Vector2(randf_range(-4, 4), randf_range(-4, 4))
		var m := spawn_d2(a, "council1", 2, p.x, p.y, GID, z); GID += 1; m.name = names[i]; m.su = "council"; m.tc = "막 3 이름 C"
		for k in (1 if z == 83 else 2): spawn_group(a, "zealot3" if z == 83 else "vampire4", 0, p + Vector2(0, 1.5), z, 2.0)
func _open_book(a: Dictionary) -> void:
	if a.map.links.any(func(l): return l.to == 46): return
	var c := Vector2(a.map.far.cx + .5, a.map.far.cy + 2.5); a.map.links.append({"x": c.x, "y": c.y, "to": 46, "z": 46, "portal": true}); a.objs.append({"k":"rportal","x":c.x,"y":c.y,"used":false})
func _open_king(a: Dictionary) -> void:
	if a.map.links.any(func(l): return l.to == 73): return
	var c := Vector2(a.map.far.cx + .5, a.map.far.cy + 2.0); a.map.links.append({"x": c.x, "y": c.y, "to": 73, "z": 73, "portal": true}); a.objs.append({"k":"rportal","x":c.x,"y":c.y,"used":false})

## 지역(원칙 level id)
func zone_at_a(a: Dictionary, x: float, y: float) -> int:
	var m: Dictionary = a.map
	if m.has("zone"):
		var ix := int(x); var iy := int(y)
		if ix < 0 or iy < 0 or ix >= m.W or iy >= m.H: return 0
		return m.zone[iy*m.W + ix]
	return int(m.get("zone_id", a.floor))
func zone_now() -> int: return zone_at_a(area, pl.x, pl.y) if not area.is_empty() else 0
func in_town() -> bool: return not area.is_empty() and zone_now() in TOWN_Z
func town_key() -> int: return int(TOWNS.get(int(P.get("act", 1)), 0))
func town_portal_pos() -> Vector2:
	var t := get_area(town_key())
	return t.map.portal if t.map.has("portal") else TOWN_PORTAL
## 지역 몬스터 레벨 (노말: 몬스터 고유 레벨이라 표시용으로 지역 값을 씀)
func zone_mlvl(z: int) -> int:
	var l := DB.row("levels", "Id", z)
	return int(l.get("MonLvlEx" + DB.DIFF_SUF[clampi(int(P.get("diff", 0)), 0, 2)], 0))

func tile_at_a(a: Dictionary, x: float, y: float) -> int:
	var m: Dictionary = a.map
	var ix := int(floor(x)); var iy := int(floor(y))
	if ix < 0 or iy < 0 or ix >= m.W or iy >= m.H: return 0
	return m.t[iy*m.W + ix]
func tile_at(x: float, y: float) -> int: return tile_at_a(area, x, y)
func free_at_a(a: Dictionary, x: float, y: float, r: float) -> bool:
	return tile_at_a(a, x-r, y-r) != 0 and tile_at_a(a, x+r, y-r) != 0 and tile_at_a(a, x-r, y+r) != 0 and tile_at_a(a, x+r, y+r) != 0
func free_at(x: float, y: float, r: float) -> bool: return free_at_a(area, x, y, r)
## 주인공에게 가는 길 (둘레 33칸만, 0.4초마다): 막힌 괴물이 이 숫자가 줄어드는 쪽으로 걸음
const FLW := 16
var _fl := PackedInt32Array()
var _flo := Vector2i(-999, -999)
var _flt := -9.0
func _flow_dir(m: Dictionary) -> Vector2:
	var N := FLW * 2 + 1; var pc := Vector2i(int(pl.x), int(pl.y))
	if time - _flt > .4 or time < _flt or (pc != _flo and time - _flt > .15):
		_flt = time; _flo = pc; _fl.resize(N * N); _fl.fill(9999); _fl[FLW * N + FLW] = 0
		var q := PackedInt32Array([FLW * N + FLW]); var i := 0
		while i < q.size():
			var c := q[i]; i += 1; var cx := c % N; var cy := c / N
			for d in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
				var nx: int = cx + d[0]; var ny: int = cy + d[1]
				if nx < 0 or ny < 0 or nx >= N or ny >= N or _fl[ny * N + nx] != 9999 or tile_at_a(area, pc.x + nx - FLW + .5, pc.y + ny - FLW + .5) == 0: continue
				_fl[ny * N + nx] = _fl[c] + 1; q.append(ny * N + nx)
	var mx := int(m.x) - _flo.x + FLW; var my := int(m.y) - _flo.y + FLW
	if mx < 1 or my < 1 or mx >= N - 1 or my >= N - 1: return Vector2.ZERO
	var best := _fl[my * N + mx]; var bd := Vector2i.ZERO
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var v := _fl[(my + d.y) * N + mx + d.x]
		if v < best: best = v; bd = d
	if bd == Vector2i.ZERO: return Vector2.ZERO
	return (Vector2(int(m.x) + bd.x + .5, int(m.y) + bd.y + .5) - Vector2(m.x, m.y)).normalized()
func try_move(e: Dictionary, dx: float, dy: float) -> void:
	if free_at(e.x+dx, e.y, e.r): e.x += dx
	if free_at(e.x, e.y+dy, e.r): e.y += dy


## 원칙 몬스터 생성 (monstats × monlvl, 난이도별). rank: 0 일반 1 챔피언 2 유니크/슈퍼유니크 3 보스
const VIS := [["sleeper", "zdark"], ["yeti", "brute"], ["icewolf", "qrat"], ["iceworm", "qrat"], ["owl", "bat"], ["icicle", "fallen"], ["stag", "qrat"], ["golem", "brute"], ["wisp", "fshaman"], ["haesol", "brute"], ["nuri", "brute"], ["garam", "boss"], ["oven", "boss"], ["vilemother", "brute"], ["vilechild", "qrat"], ["fingermage", "fshaman"], ["regurgitator", "qrat"], ["doomknight", "skel"], ["megademon", "brute"], ["glass", "skel"], ["convict", "brute"], ["seohan", "brute"], ["judge", "brute"], ["forgeman", "brute"], ["mujin", "boss"], ["ironpig", "qrat"], ["ironhog", "brute"], ["hollow", "skel"], ["ironboar", "brute"], ["cindershaman", "fshaman"], ["cinder", "fallen"], ["zombie1", "zombie"], ["zombie", "zdark"], ["quillrat", "qrat"], ["brute", "brute"],
	["corruptrogue", "skel"], ["cr_lancer", "skel"], ["cr_archer", "archer"], ["sk_archer", "archer"], ["skmage", "imp"], ["skeleton", "skel"],
	["goatman", "goat"], ["bighead", "bat"], ["foulcrow", "bat"], ["crowbride", "archer"], ["smith", "brute"], ["matron", "boss"], ["wraith", "imp"],
	["doll", "fallen"], ["arach", "qrat"],
	# 액트 2 (그림이 없는 사막 몬스터는 비슷한 체형 + 색)
	["sandleaper", "qrat"], ["pantherwoman", "skel"], ["scarab", "qrat"], ["vulture", "bat"], ["slinger", "fshaman"], ["sandraider", "brute"],
	["mummy", "zdark"], ["unraveler", "zdark"], ["batdemon", "bat"], ["clawviper", "goat"], ["sandmaggot", "qrat"], ["maggotqueen", "brute"], ["maw", "boss"], ["gaon", "boss"], ["council", "fshaman"], ["mosquito", "bat"], ["thornhulk", "brute"], ["dollshaman", "fshaman"], ["dollblow", "archer"], ["bonedoll", "skel"], ["frogdemon", "brute"], ["zealot", "brute"], ["cantor", "fshaman"], ["willowisp", "imp"], ["summoner", "fshaman"],
	["swarm", "bat"], ["baboon", "brute"], ["blunderbore", "brute"], ["embalmer", "zdark"], ["darkelder", "fshaman"], ["mayor", "zdark"]]
const TINT := {"cinder": Color(1.5, .7, .55), "cindershaman": Color(1.45, .62, .5), "corruptrogue": Color(.72, .55, .78), "cr_lancer": Color(.7, .62, .9),
	"cr_archer": Color(.82, .6, .72), "sandleaper": Color(1.3, 1.05, .6), "pantherwoman": Color(1.1, .85, .55), "scarab": Color(.55, .9, .7),
	"vulture": Color(.9, .75, .6), "slinger": Color(1.2, 1.0, .7), "sandraider": Color(1.15, .9, .6), "mummy": Color(1.25, 1.15, .8),
	"unraveler": Color(1.0, .8, 1.1), "batdemon": Color(.8, .5, .9), "clawviper": Color(.6, 1.15, .6), "sandmaggot": Color(1.2, 1.1, .8),
	"swarm": Color(.7, .7, .5), "embalmer": Color(1.3, 1.1, .6), "maggotqueen": Color(1.3, 1.2, .8), "darkelder": Color(.7, .5, 1.0), "goatman": Color(.95, .82, .7), "quillrat": Color(1.15, .72, .45), "crowbride": Color(1.35, .45, .45), "bighead": Color(.7, .85, .6)}
## 타락한 로그(여성 인간형) 레이어 구성
const ROGUE := {
	"corruptrogue": {"head":"leather_hood","chest":"leather_chest","legs":"leather_pants","feet":"leather_boots","hands":"leather_gloves","main":"shortsword","off":""},
	"cr_lancer": {"head":"head_long","chest":"chain_cuirass","legs":"leather_pants","feet":"leather_boots","hands":"leather_gloves","main":"greatstaff","off":""},
	"cr_archer": {"head":"leather_hood","chest":"leather_chest","legs":"leather_pants","feet":"leather_boots","hands":"default_hands","main":"shortbow","off":""},
	"crowbride": {"head":"mage_hood","chest":"mage_vest","legs":"mage_skirt","feet":"leather_boots","hands":"leather_gloves","main":"longbow","off":""},
}
func _vis(id: String) -> String:
	for v in VIS:
		if id.begins_with(v[0]): return v[1]
	return "zombie"
func _tint(id: String) -> Color:
	for k in ["cindershaman", "cinder", "corruptrogue", "cr_lancer", "cr_archer", "goatman", "quillrat", "crowbride", "bighead",
			"sandleaper", "pantherwoman", "scarab", "vulture", "slinger", "sandraider", "mummy", "unraveler", "batdemon", "clawviper", "sandmaggot", "swarm", "embalmer", "maggotqueen", "darkelder"]:
		if id.begins_with(k): return TINT[k]
	return Color.WHITE
func _ai_kind(id: String, ai: String) -> String:
	if ai in ["CinderShaman", "Council", "DollShaman", "ZakarumPriest", "WillOWisp", "FingerMage"] or id.begins_with("skmage") or id.begins_with("darkelder") or id == "summoner": return "caster"
	if ai in ["DollBlowgun", "CorruptArcher", "SkeletonBow", "Crowbride"] or id.begins_with("sk_archer") or id.begins_with("cr_archer") or id.begins_with("slinger"): return "archer"
	if ai == "QuillRat" or ai == "Regurgitator": return "spitter"
	if ai in ["Matron", "Maw", "Gaon", "Mujin", "Oven"]: return "boss"
	return "melee"

func spawn_d2(a: Dictionary, id: String, rank: int, x: float, y: float, gid: int, zid: int) -> Dictionary:
	var diff := clampi(int(P.get("diff", 0)), 0, 2)
	var lvl := DB.mon_level(id, diff, zid, rank)
	var st := DB.mon_stats(id, diff, lvl)
	var vis := _vis(id)
	var kind := _ai_kind(id, str(st.ai))
	var hpm: float = [1.0, 3.0, 4.0, 1.0][rank]
	var hp: float = randi_range(st.hp[0], st.hp[1]) * hpm
	var dm: float = [1.0, 1.5, 1.5, 1.0][rank]     # 원칙: 챔피언·유니크 피해 보정 (근사)
	var r: float = {"brute": .5, "boss": .75, "bat": .3}.get(vis, .36) * (1.1 if rank else 1.0)
	var t := {"n": DB.mon_name(id), "kind": kind, "r": r, "xp": 1.0}
	var m := {"type":vis,"id":id,"t":t,"lvl":lvl,"rank":rank,"x":x,"y":y,"r":r,"hp":hp,"maxhp":hp,
		"d":[float(st.d1[0]) * dm, float(maxi(st.d1[0], st.d1[1])) * dm],"ar":float(st.th),"def":float(st.ac),"xp":st.xp * [1, 3, 5, 1][rank],
		"spd":st.vel * .5 * (1.3 if rank == 1 else 1.0),"rr":maxf(1.0, float(st.run) / maxf(1, st.vel)),"asp":1.0,"tm":T2().mon.get(id, T2().mon.zombie1),"swMax":.45,"pend":0.0,"dmx":dm,"d2":[float(st.d2[0]) * dm, float(maxi(st.d2[0], st.d2[1])) * dm],"atkT":randf(),"aggro":false,"mods":[],"name":t.n,"fx":0.0,"fy":1.0,"hitT":0.0,"walk":randf()*9,
		"dead":false,"deadT":0.0,"gid":gid,"fire":0,"bossT":4.0,"swing":0.0,"hx":x,"hy":y,"mvT":-9.0,"wt":0.0,"wx":0.0,"wy":0.0,"tint":_tint(id),"uid":GID * 10000 + a.mons.size()}
	if kind == "caster": m.fire = 1
	for rk in ROGUE:
		if id.begins_with(rk): m.rogue = ROGUE[rk]
	if rank == 2:
		m.name = D.pick(D.UN1) + " " + D.pick(D.UN2)
		# 원칙 monumod: 유니크 무작위 속성 노말 1 · 나이트메어 2 · 헬 3개
		var pool: Array = UMOD.keys().filter(func(k): return k != "multishot" or kind == "archer")
		pool.shuffle()
		for i in mini(diff + 1, pool.size()): add_mod(m, pool[i])
	elif rank == 1:
		# 챔피언 종류 (monumod champion/ghostly/fanatic/possessed/berserk)
		var ct: String = D.pick(["champion", "champion", "champion", "ghostly", "fanatic", "berserk"] + (["possessed"] if diff > 0 else []))
		m.champ = ct; m.name = CHAMP[ct] + " " + m.name
		match ct:
			"ghostly": m.ghost = true; m.cold = 1
			"fanatic": m.asp *= 2.0
			"berserk": m.d = [m.d[0] * 2, m.d[1] * 2]; m.d2 = [m.d2[0] * 2, m.d2[1] * 2]
			"possessed": m.hp *= 2; m.maxhp = m.hp
	a.mons.append(m)
	return m

## 원칙 유니크 몬스터 속성 (monumod.txt) — 이름은 엠버폴식
const UMOD := {"strong":"강력함","fast":"빠름","curse":"저주","resist":"마법 저항","fire":"불 강화","lightning":"번개 강화","cold":"추위 강화",
	"manahit":"마나 소진","teleport":"순간이동","spectralhit":"망령의 일격","stoneskin":"돌 피부","multishot":"다중 사격","aura":"등불 강화"}
const CHAMP := {"champion":"용사","ghostly":"망령","fanatic":"광신자","possessed":"빙의된","berserk":"광분한"}
func add_mod(m: Dictionary, k: String) -> void:
	m.mods.append(UMOD[k]); m[k] = 1
	match k:
		"strong": m.d = [m.d[0] * 2, m.d[1] * 2]; m.d2 = [m.d2[0] * 2, m.d2[1] * 2]                 # 노말 +100%
		"fast": m.spd *= 1.5; m.asp *= 1.4
		"stoneskin": m.def *= 3.0
		"fire": m.fire = 1
		"aura": m.d = [m.d[0] * 1.5, m.d[1] * 1.5]               # 힘의 오라
		"resist": m.mres = 40

## 지역 몬스터 목록 (노말 mon1~, 나이트메어·헬 nmon1~)
func zone_mons(z: int) -> Array:
	var l := DB.row("levels", "Id", z)
	var pre := "mon" if int(P.get("diff", 0)) == 0 else "nmon"
	var out := []
	for i in range(1, 11):
		if l.has(pre + str(i)):
			var id := str(l[pre + str(i)])
			if id.begins_with("crownest"): id = "foulcrow" + id.substr(8)      # 까마귀 둥지 = 까마귀 떼
			out.append(id)
	if out.is_empty() and pre == "nmon":                       # 어려운 난이도용 목록이 따로 없으면 같은 몬스터
		for i in range(1, 11):
			if l.has("mon" + str(i)): out.append(str(l["mon" + str(i)]).replace("crownest", "foulcrow"))
	return out

## 무리 하나: 몬스터 + monstats 하수인(minion1, PartyMin~Max), 무리 크기 MinGrp~MaxGrp
func spawn_group(a: Dictionary, id: String, rank: int, c: Vector2, zid: int, rad := 2.5) -> Array:
	var ms := DB.row("monstats", "Id", id)
	var gid := GID; GID += 1
	var out := []
	var n := randi_range(int(ms.get("MinGrp", 1)), int(ms.get("MaxGrp", 1)))
	if rank == 1: n = randi_range(2, 4)
	if rank == 2: n = 1
	var put := func(mid: String, rk: int) -> void:
		for k in 12:
			var p := c + Vector2(randf_range(-rad, rad), randf_range(-rad, rad))
			if free_at_a(a, p.x, p.y, .4):
				out.append(spawn_d2(a, mid, rk, p.x, p.y, gid, zid)); return
	for i in n: put.call(id, rank)
	if ms.has("minion1") or rank == 2:
		var mid: String = str(ms.get("minion1", id))
		var pn := randi_range(int(ms.get("PartyMin", 2)), int(ms.get("PartyMax", 4))) if ms.has("minion1") else randi_range(2, 4)
		for i in pn: put.call(mid, 0)
	return out

func populate_d2(a: Dictionary) -> void:
	var mp: Dictionary = a.map
	var rooms: Array = mp.rooms if mp.has("zone") else mp.rooms.slice(1)
	var uniq_left := {}
	for r in rooms:
		var z: int = r.get("z", int(mp.get("zone_id", a.floor)))
		if z in TOWN_Z: continue
		if not uniq_left.has(z):
			var l := DB.row("levels", "Id", z)
			uniq_left[z] = randi_range(int(l.get("MonUMin", 0)), int(l.get("MonUMax", 0)))
		var list := zone_mons(z)
		if list.is_empty(): continue
		var id: String = list[randi() % list.size()]
		var c := Vector2(r.cx + .5, r.cy + .5)
		var rank := 0
		if uniq_left[z] > 0 and randf() < .12: rank = 2; uniq_left[z] -= 1
		elif randf() < .04: rank = 1
		spawn_group(a, id, rank, c, z)
		if z == 39:                                            # 쇠 무덤: 방마다 떼로 몰려 있음
			for k in 2: spawn_group(a, list[randi() % list.size()], 0, c, z, 5.0)
	# 야외 길가: 길을 따라가면 스무 칸 남짓마다 무리를 만남 (먼 길이 텅 비어 지루하지 않게)
	if mp.has("path") and mp.has("zone"):
		var pt: Array = mp.path; var next := 34
		for i in pt.size():
			if i < next: continue
			next = i + randi_range(20, 30); var q: Vector2 = pt[i]; var z2 := zone_at_a(a, q.x, q.y)
			if z2 in TOWN_Z: continue
			var L2 := zone_mons(z2)
			if L2.is_empty() or a.mons.any(func(m): return absf(m.x - q.x) < 9 and absf(m.y - q.y) < 9): continue
			var mid: String = L2[randi() % L2.size()]; var had: int = a.mons.size(); var c2 := q + Vector2(randf_range(-4, 4), randf_range(-4, 4))
			spawn_group(a, mid, 0, c2, z2)
			if a.mons.size() - had < 2: spawn_group(a, mid, 0, c2, z2)
	# 슈퍼유니크·퀘스트 몬스터
	if a.floor == AREA_OUT:
		var rv: Vector2 = mp.raven
		var b := spawn_d2(a, "crowbride", 3, rv.x, rv.y, GID, 17); b.name = DB.mon_name("crowbride"); GID += 1
		for i in 5: spawn_group(a, "zombie1", 0, rv + Vector2(randf_range(-4, 4), randf_range(-4, 4)), 17, 1.5)
		var cp := rooms.filter(func(r): return r.get("z", 0) == 3)
		if cp.size():
			var r0: Dictionary = cp[randi() % cp.size()]
			var g := spawn_group(a, "cindershaman1", 2, Vector2(r0.cx + .5, r0.cy + .5), 3)
			if g.size(): g[0].name = "불지기 홍두깨"; g[0].fire = 1
	var f: int = a.floor
	var spot_of := func() -> Vector2:
		if f == 4: return mp.spots.cairn + Vector2(5, 3)
		if f == 5: return mp.spots.tree + Vector2(4, 2)
		if f == 38 and mp.spots.has("mayor"): return mp.spots.mayor
		if f == 38:
			var b := Vector2(55, 30)
			for r in mp.rooms:
				if Vector2(r.cx, r.cy).distance_to(mp.start) > b.distance_to(mp.start): b = Vector2(r.cx + .5, r.cy + .5)
			return b
		if mp.has("far") and mp.far is Dictionary and mp.far.has("cx"): return Vector2(mp.far.cx + .5, mp.far.cy + .5)
		var rr: Dictionary = mp.rooms[randi() % mp.rooms.size()] if not mp.rooms.is_empty() else {"cx": mp.start.x, "cy": mp.start.y}
		return Vector2(rr.cx + .5, rr.cy + .5)
	for q in Tales.FOES.get(f, []):                          # 들판의 이름난 적: 그 지역의 빈터 하나(들머리에서 떨어진 곳)
		var rz: Array = mp.rooms.filter(func(r): return int(r.get("z", 0)) == q[0] and Vector2(r.cx, r.cy).distance_to(mp.start) > 30 and tile_at_a(a, r.cx + .5, r.cy + .5) == 1)
		if rz.is_empty(): continue
		var ro: Dictionary = rz[randi() % rz.size()]; var gg := spawn_group(a, q[2], 2, Vector2(ro.cx + .5, ro.cy + .5), q[0])
		if gg.size(): gg[0].name = q[3]; gg[0].su = q[1]; gg[0].tc = q[4]
	for zz in (ZSET.get(f, [f]) as Array):                   # 흩어진 기록
		if not Tales.MEMO.has(zz) or P.get("memo", []).has(Tales.MEMO[zz][0]): continue
		var rm: Array = mp.rooms.filter(func(r): return int(r.get("z", zz)) == zz and Vector2(r.cx, r.cy).distance_to(mp.start) > 12)
		if rm.is_empty(): rm = mp.rooms
		for t in 60:
			var re: Dictionary = rm[randi() % rm.size()]; var ex: float = D.RI(re.x + 1, re.x + re.w - 2) + .5; var ey: float = D.RI(re.y + 1, re.y + re.h - 2) + .5
			var ok: bool = not mp.get("clr", {}).has(Vector2i(int(ex), int(ey)))
			for q9 in 9: if tile_at_a(a, ex + q9 % 3 - 1, ey + q9 / 3 - 1) != 1: ok = false
			if ok: a.objs.append({"k":"memo","x":ex,"y":ey,"z":zz,"used":false}); break
	if SU.has(f):
		var su: Array = SU[f]
		var sp: Vector2 = spot_of.call()
		var sz: int = f if not mp.has("zone") else zone_at_a(a, sp.x, sp.y)
		var g := []
		var pal: Dictionary = {"haesol": "icewolf2", "nuri": "sleeper2", "garam": "golem2", "smith": "sk_archer3", "mayor": "skeleton2", "seohan": "wraith5", "judge": "convict1", "forgeman": "convict2", "embalmer": "mummy1", "summoner": "goatman4", "darkelder": "zombie5", "maggotqueen1": "sandmaggot1"}
		if pal.has(su[1]):                      # 세상에 한 사람뿐인 인물: 닮은 부하 없이 혼자, 곁에는 그 땅의 다른 무리
			g = [spawn_d2(a, su[1], 2, sp.x, sp.y, GID, sz)]; GID += 1
			spawn_group(a, pal[su[1]], 0, sp + Vector2(1.5, 1.5), sz)
		else: g = spawn_group(a, su[1], 2, sp, sz)
		if g.is_empty(): g = [spawn_d2(a, su[1], 2, sp.x, sp.y, GID, sz)]; GID += 1
		if g.size(): g[0].name = su[2]; g[0].su = su[0]; g[0].tc = su[3]
	if f == 37:
		var far2: Dictionary = mp.far
		var an := spawn_d2(a, "matron", 3, far2.cx + .5, far2.cy + .5, GID, 37); GID += 1
		an.name = "아픔을 짊어진 원장 이레"; an.su = "Matron"; an.tc = "Matronq" if int(P.q.get("boss", 0)) < 2 else "Matron"
	if f == 73:
		var fk: Dictionary = mp.far; var kg := spawn_d2(a, "maw", 3, fk.cx + .5, fk.cy + .5, GID, 73); GID += 1
		kg.name = "물을 다 마신 왕 사하르"; kg.su = "Maw"; kg.tc = "Mawq" if int(P.q.get("tombs", 0)) < 2 else "Maw"
	if f in [85, 91, 93]: a.objs.append({"k":"bellbit","x":mp.far.cx + (2.5 if f == 85 else .5),"y":mp.far.cy - .5,"used":int(P.qf.get(BELL[f][0], 0)) == 1})
	if f == 94: a.objs.append({"k":"flutebox","x":mp.far.cx + .5,"y":mp.far.cy - .5,"used":int(P.qf.get("flute", 0)) == 1})
	if f == 78 and int(P.qf.get("sotdae", 0)) == 0: a.objs.append({"k":"sotdae","x":mp.spots.sotdae.x,"y":mp.spots.sotdae.y,"used":false})
	if f == 81:
		a.objs.append({"k":"bellframe","x":mp.spots.bell.x,"y":mp.spots.bell.y,"used":int(P.qf.get("bell", 0)) == 1})
		if int(P.qf.get("ham", 0)) == 0: _council(a, mp.spots.council, 83, ["처음 고개 숙인 이", "두 번 절한 이", "세 번 대답한 이"])
	if f == 102:
		_council(a, Vector2(36, 23), 102, ["북쪽 귀를 막은 이", "남쪽 귀를 막은 이"])
		var fg: Dictionary = mp.far; var gn := spawn_d2(a, "gaon", 3, fg.cx + .5, fg.cy + .5, GID, 102); GID += 1
		gn.name = "대답만 들은 사제 가온"; gn.su = "Gaon"; gn.tc = "Gaonq" if int(P.q.get("gaon", 0)) < 2 else "Gaon"
	if f == 144: a.objs.append({"k":"seedjar","x":mp.far.cx + .5,"y":mp.far.cy - .5,"used":int(P.qf.get("seed", 0)) == 1})
	if f == 150: a.objs.append({"k":"teardrop","x":mp.far.cx + .5,"y":mp.far.cy - 1.5,"used":int(P.qf.get("tear", 0)) == 1})
	if f == 156: a.objs.append({"k":"coldanvil","x":mp.far.cx + .5,"y":mp.far.cy + .5,"used":int(P.qf.get("anvil", 0)) == 1})
	if BEACON.has(f):
		var bp: Vector2 = mp.spots.beacon if f == 107 else Vector2(mp.far.cx + .5, mp.far.cy + .5)
		a.objs.append({"k":"beacon","x":bp.x,"y":bp.y,"used":int(P.qf.get(BEACON[f][0], 0)) == 1})
	if f == 180: a.objs.append({"k":"hooks5","x":mp.far.cx + .5,"y":mp.far.cy + 1.5,"used":int(P.qf.get("hooks5", 0)) == 1})
	if f == 182: a.objs.append({"k":"ropes5","x":mp.far.cx + .5,"y":mp.far.cy + .5,"used":int(P.qf.get("ropes5", 0)) == 1})
	if KEEP.has(f): a.objs.append({"k":KEEP[f][0],"x":mp.far.cx + .5,"y":mp.far.cy + .5,"used":int(P.qf.get(KEEP[f][0], 0)) == 1})
	if f == 192:
		var fo: Dictionary = mp.far
		if int(P.q.get("oven", 0)) == 2: a.objs.append({"k":"yeoni","x":fo.cx + 2.5,"y":fo.cy - 1.5,"used":false})
		else:
			var ov := spawn_d2(a, "oven", 3, fo.cx + .5, fo.cy + 1.5, GID, 192); GID += 1
			ov.name = "첫 소원을 빈 화로지기 오벤"; ov.su = "Oven"; ov.tc = "Ovenq" if int(P.q.get("oven", 0)) < 2 else "Oven"
		for q in [Vector2(31, 20), Vector2(31, 27)]: spawn_group(a, "wisp3", 1, q, 192, 2.0)
	if f == 162:
		var fm: Dictionary = mp.far; var mj := spawn_d2(a, "mujin", 3, fm.cx + 2.5, fm.cy + .5, GID, 162); GID += 1
		mj.name = "춥지 않은 장군 무진"; mj.su = "Mujin"; mj.tc = "Mujinq" if int(P.q.get("mujin", 0)) < 2 else "Mujin"
		for q in [Vector2(31, 20), Vector2(31, 27)]: spawn_group(a, "doomknight3", 1, q, 162, 2.0)
	if f == 54: a.objs.append({"k":"rportal","x":mp.far.cx + .5,"y":mp.far.cy + .5,"used":false})
	if f == 74:
		a.objs.append({"k":"rportal","x":mp.entr.x,"y":mp.entr.y,"used":false}); a.objs.append({"k":"qbook","x":mp.far.cx + .5,"y":mp.far.cy - 1.5,"used":int(P.qf.get("book", 0)) == 1})
		if int(P.qf.get("book", 0)): _open_book(a)
	if f == 46: a.objs.append({"k":"rportal","x":mp.portal_back.x,"y":mp.portal_back.y,"used":false})
	if f == 73: a.objs.append({"k":"rportal","x":mp.entr.x,"y":mp.entr.y,"used":false})
	if f >= 66 and f <= 72:
		if f == tomb_id():
			a.objs.append({"k":"keystone","x":mp.far.cx + .5,"y":mp.far.cy - .5,"used":int(P.qf.get("kopen", 0)) == 1})
			if int(P.qf.get("kopen", 0)): _open_king(a)
		else: a.objs.append({"k":"gchest","x":mp.far.cx + .5,"y":mp.far.cy + .5,"used":false})
	if f == 64: a.objs.append({"k":"shaftbox","x":mp.far.cx + 2.5,"y":mp.far.cy - .5,"used":int(P.qf.get("shaft", 0)) == 1})
	if f == 61: a.objs.append({"k":"eyealtar","x":mp.far.cx + .5,"y":mp.far.cy - 1.5,"used":int(P.qf.get("eye", 0)) == 1})
	# 퀘스트 오브젝트
	if f == 4:
		var c: Vector2 = mp.spots.cairn
		for i in 5:
			var ang := TAU * i / 5.0 + .16                      # 앞쪽을 틔워 가운데 불문이 안 가림
			a.objs.append({"k":"cairn","x":c.x + cos(ang) * 4.2,"y":c.y + sin(ang) * 3.2,"used":int(P.get("qf", {}).get("cairn", 0)) == 1})
	if f == 5: a.objs.append({"k":"tree","x":mp.spots.tree.x,"y":mp.spots.tree.y - 1.0,"used":false})
	if f == 38 and int(P.q.get("keeper", 0)) < 2: a.objs.append({"k":"cage","x":mp.spots.cage.x,"y":mp.spots.cage.y,"used":false})
	if f == 38: a.objs.append({"k":"rportal","x":mp.portal_back.x,"y":mp.portal_back.y,"used":false})
	if a.floor == 8:
		var far: Dictionary = mp.far
		var g := spawn_group(a, "zombie1", 2, Vector2(far.cx + .5, far.cy + .5), 8)
		if g.size(): g[0].name = "솥 바닥 긁는 이"; g[0].hp *= 1.5; g[0].maxhp = g[0].hp; g[0].corpsefire = true
	var mp2 := mp
	var used := {}
	var ospot := func(r: Dictionary):
		for k in 30:
			var x := D.RI(r.x+1, r.x+r.w-2); var y := D.RI(r.y+1, r.y+r.h-2)
			if tile_at_a(a, x+.5, y+.5) == 1 and not mp.get("clr", {}).has(Vector2i(x, y)) and tile_at_a(a, x+1.5, y+.5) != 0 and tile_at_a(a, x+.5, y+1.5) != 0 and not used.has(Vector2i(x, y)):
				used[Vector2i(x, y)] = 1
				return Vector2(x+.5, y+.5)
		return null
	var rs: Array = rooms
	for i in rs.size():
		var r: Dictionary = rs[i]; var rr := randf()
		if i % 9 == 3:
			var p = ospot.call(r)
			if p != null and not r.get("z", 0) in TOWN_Z: a.objs.append({"k":"shrine","x":p.x,"y":p.y,"sk":D.pick_shrine(zone_mlvl(int(r.get("z", mp.get("zone_id", 2))))),"used":false})
		if a.th == "field" and i % 17 == 6:
			var p = ospot.call(r)
			if p != null: a.objs.append({"k":"well","x":p.x,"y":p.y,"used":false})
		if rr < .18:
			var p = ospot.call(r)
			if p != null: a.objs.append({"k":"gchest" if randf() < .12 else ("lchest" if randf() < .15 else "chest"),"x":p.x,"y":p.y,"used":false})
		if randf() < .25:
			for n in D.RI(1, 3):
				var p = ospot.call(r)
				if p != null: a.objs.append({"k":"crate" if a.th == "field" else "barrel","x":p.x,"y":p.y,"used":false})
		if a.th != "field" and randf() < .15:
			var p = ospot.call(r)
			if p != null: a.objs.append({"k":"bones","x":p.x,"y":p.y,"used":false})

func get_area(f: int) -> Dictionary:
	if f == AREA_OUT:
		if town.is_empty(): town = mk_area("field", AREA_OUT)
		return town
	if not areas.has(f): areas[f] = mk_area("dungeon", f)
	return areas[f]

func enter(a: Dictionary, x: float, y: float) -> void:
	area = a; pl.x = x; pl.y = y; pl.chase = null; pl.goto = null; pl.cast = null; pl.leap = null; pl.ww = null
	cam = Vector2(x, y); target = null; pl.ptile = -1
	floats.clear(); parts.clear(); fx.clear()
	if not merc.is_empty():
		merc.x = x + .7; merc.y = y
		if not free_at(merc.x, merc.y, .3): merc.x = x; merc.y = y
	last_zone = -1
	area_entered.emit()

## at: "start"(야영지) / "wp"(웨이포인트 wid) / "cave"(던전에서 나와 입구 앞) / "entrance"(던전 입구)
## at: "start" | "wp"(wid = 웨이포인트) | "link"(wid = 떠나온 area 키 → 그쪽으로 이어진 출입구 앞)
func travel(f: int, at: String, wid := 0) -> void:
	var a := get_area(f)
	var p: Vector2 = a.map.start
	if at == "wp" and a.map.get("wps", {}).has(wid): p = a.map.wps[wid] + Vector2(0, 1.4)
	elif at == "link" or at == "cave":
		for l in a.map.get("links", []):
			if l.to == wid: p = Vector2(l.x, l.y + 1.4); break
	area = a
	if not free_at(p.x, p.y, pl.r):
		for k in 40:
			var q := p + Vector2(randf_range(-2, 2), randf_range(-2, 2))
			if free_at(q.x, q.y, pl.r): p = q; break
	enter(a, p.x, p.y)
	if f in TOWNS.values(): P.act = 1 + TOWNS.values().find(f) if zone_at_a(a, p.x, p.y) in TOWN_Z else P.act
	if f == 103 and not P.wps.has(103): P.wps.append(103); P.act = 4; toast("재의 요새 · 재가 눈처럼 내리는 땅")
	if f == 164 and not P.wps.has(164): P.wps.append(164); P.act = 5; toast("등불 고개 · 산꼭대기 바로 아래 마지막 마을")
	if f == 74 and int(P.q.get("arcane", 0)) < 3: P.q.arcane = 3; Sfx.play("quest"); toast("뜬 서고 · 물 마시는 왕의 이야기가 적힌 책을 찾으세요"); if int(P.q.get("summoner", 0)) == 0: P.q.summoner = 1
	elif not (zone_at_a(a, p.x, p.y) in TOWN_Z): toast(DB.area_name(zone_at_a(a, p.x, p.y)))
	else: refresh_stock(); refresh_merc_list()
	save_game()

func enter_town() -> void:
	travel(town_key(), "start"); P.life = maxf(P.life, 1)

func wp_go(wid: int) -> void:
	if not WPS.has(wid): return
	travel(int(WPS[wid]), "wp", wid)

func float_txt(x: float, y: float, txt: String, col: Color, big := false) -> void:
	floats.append({"x":x,"y":y,"txt":txt,"col":col,"t":0.0,"big":big})
func burst(x: float, y: float, col: Color, n: int, sp := 3.0) -> void:
	for i in n:
		var a := randf()*TAU; var s := D.R(.5, 1)*sp
		parts.append({"x":x,"y":y,"vx":cos(a)*s,"vy":sin(a)*s,"t":0.0,"life":D.R(.3,.7),"col":col,"sz":D.R(2,4)})
func decal(m: Dictionary) -> void:
	var bone: bool = m.type == "skel" or m.type == "archer"
	if randf() < .6: area.decals.append({"x":m.x+D.R(-.3,.3),"y":m.y+D.R(-.3,.3),"r":D.R(.12,.3),"rot":randf()*3,"t":time,"b":bone})
	if area.decals.size() > 80: area.decals.pop_front()
func spawn_fx(k: String, x: float, y: float, o := {}) -> Dictionary:
	var S = AS.A.fx.get(k)
	if S == null: return {}
	var a: Dictionary = S.a.power
	var f := {"k":k,"x":x,"y":y,"t":0.0,"dir":o.get("dir",0),"sc":o.get("sc",1.0),"up":o.get("up",0.0),"follow":o.get("follow",false),
		"dur":o.get("dur", (a.d/1000.0) * (1.0 if a.t == "play_once" else 1.5)),"al":o.get("al",1.0),"spd":o.get("spd",1.0)}
	fx.append(f)
	if fx.size() > 90: fx.pop_front()
	return f
func arc_fx(o: Dictionary) -> void:
	fx.append({"k":"arc","t":0.0,"dur":o.get("dur",.35),"spd":1.0,"follow":true,"x":0.0,"y":0.0,"a0":o.get("a0",0.0),"span":o.get("span",TAU),
		"turns":o.get("turns",1.0),"r":o.get("r",1.6),"w":o.get("w",10.0),"col":o.get("col",Color8(255,190,110))})

## 근접 타격 (원칙): 무기 피해 × (100 + 힘 + 숙련 + 스킬 %) + 스킬 고정 피해, 치명타 ×2
## o: ed(스킬 피해%), flat(Vector2), arb(명중 %), kb(밀쳐내기), mag(마법 피해로)
func strike(m: Dictionary, mult: float, o := {}) -> bool:
	var st: Dictionary = P.st
	var ar: float = st.ar * (1 + o.get("arb", 0)/100.0)
	target = m; target_t = 4
	var mdef: float = m.def * (1 + float(m.get("bcry", {}).get("def", 0)) / 100.0)
	if randf() > D.hit_chance(ar, mdef, P.lvl, m.lvl):
		float_txt(m.x, m.y-.6, "빗나감", Color("#9d9081")); return false
	var dmg: float = D.RI(st.wmin, st.wmax) * (100 + st.ed + o.get("ed", 0.0)) / 100.0
	var fl = o.get("flat", Vector2.ZERO)
	if fl is Vector2: dmg += randf_range(fl.x, fl.y)
	else: dmg += float(fl)
	var crit: bool = randf() * 100 < st.get("crit", 0) or randf() * 100 < st.get("ds", 0)      # 치명타 · 죽음의 일격 = 피해 2배
	if crit: dmg *= 2
	dmg *= mult * buff_dmg()
	if st.fmax: dmg += D.RI(st.fmin, st.fmax) * (1 - m.get("mres", 0) / 100.0)
	var di := maxi(1, roundi(dmg))
	if P.eq.has("weapon") and randf() < .04: wear(P.eq.weapon)
	m.hp -= di; m.hitT = .15; m.aggro = true
	hitstop = maxf(hitstop, .05 if crit else .03)
	if crit: shake = maxf(shake, 2.5)
	if di >= m.maxhp / 8.0 and m.rank < 2 and m.t.kind != "boss":      # 원칙 GetHit: 최대 생명력 1/8 이상 맞으면 경직, 공격이 끊김
		m.stag = float(m.tm.gh); m.hitT = m.stag; m.swing = 0.0; m.pend = 0.0; m.atkT = maxf(m.atkT, m.stag)
	if m.get("lightning", 0) and randf() < .35 and _d(m, pl) < 4:     # 번개 강화: 맞으면 전하 화살
		var ld: float = D.R(1, m.lvl * 2.5) * (1 - P.st.res.l / 100.0); hurt(ld, 0); Sfx.play("zap"); burst(pl.x, pl.y, Color("#c8d8ff"), 8, 2)
	if m.get("teleport", 0) and m.hp > 0 and randf() < .15:
		for k in 10:
			var tx: float = m.x + randf_range(-5, 5); var ty: float = m.y + randf_range(-5, 5)
			if free_at(tx, ty, m.r): burst(m.x, m.y, Color("#b0a0ff"), 10, 2); m.x = tx; m.y = ty; break
	if st.leech: P.life = minf(st.maxLife, P.life + di*st.leech/100.0)
	if st.get("mleech", 0): P.mana = minf(st.maxMana, P.mana + di*st.mleech/100.0)
	# 강타(크러싱 블로): 현재 생명력의 1/4 (보스·챔피언은 1/8)
	if st.get("cb", 0) and randf() * 100 < st.cb and m.hp > 0:
		var cbd: float = m.hp * (.125 if m.rank > 0 else .25); m.hp -= cbd; float_txt(m.x, m.y - .9, "강타 " + str(roundi(cbd)), Color("#ff6a3a"))
	# 상처 악화: 8초 동안 출혈 (원칙: (9×레벨+31)/256 × 25 초당)
	if st.get("ow", 0) and randf() * 100 < st.ow: m.bleed = {"t": 8.0, "dps": (9.0 * P.lvl + 31) / 256.0 * 25.0 * (.5 if m.rank > 0 else 1.0)}
	decal(m)
	if randf() < .7: spawn_fx("spark_red", m.x, m.y, {"up":22.0,"sc":.7,"dir":D.RI(0,7)})
	float_txt(m.x, m.y-.6, ("치명 " if crit else "") + str(di), Color("#c8a0ff") if o.get("mag", false) else (Color("#ffb867") if st.fmax or crit else Color("#f2ecdf")), crit)
	burst(m.x, m.y-.2, Color("#ddd3bf") if (m.type == "skel" or m.type == "archer") else Color("#8a1f22"), 5, 2.5)
	if o.has("kb"):
		var a := atan2(m.y-pl.y, m.x-pl.x)
		for i in 4: try_move(m, cos(a)*o.kb/4, sin(a)*o.kb/4)
	for o2 in area.mons:
		if o2.gid == m.gid and _d(o2, m) < 4.5: o2.aggro = true
	Sfx.mon_hit(m, crit)
	if m.hp <= 0: kill(m)
	return true

func _d(a: Dictionary, b: Dictionary) -> float: return Vector2(a.x-b.x, a.y-b.y).length()
## 원칙 드랍 하나를 땅에 떨굼: 금화 / 물약(벨트) / 주문서 / 장비·룬·보석
func drop_d2(x: float, y: float, d: Dictionary) -> void:
	if d.code == "gld": drop(x, y, {"kind":"gold","amt":int(int(d.gold) * (100 + P.st.get("gf", 0)) / 100.0)}); return
	var c: String = d.code
	if is_pot(c): drop(x, y, {"kind":"pot","code":c}); return
	if c in ["tsc", "isc"]: drop(x, y, {"kind":"scroll","sc":c}); return
	if c == "key": drop(x, y, {"kind":"key","amt":int(d.get("qty", 1))}); return
	if c in ["aqv", "cqv", "tbk", "ibk"]: return     # 아직 쓰지 않는 소모품
	drop(x, y, {"kind":"item","it":D.from_d2(d)})
func drop(x: float, y: float, l: Dictionary) -> void:
	for k in 10:
		var a := randf()*TAU; var r := D.R(.2, 1)
		var nx := x + cos(a)*r; var ny := y + sin(a)*r
		if tile_at(nx, ny) != 0: l.x = nx; l.y = ny; area.loot.append(l); Sfx.loot(l); return
	l.x = x; l.y = y; area.loot.append(l); Sfx.loot(l)

## 원칙 경험치: 몬스터 경험치 × 레벨 차 보정 × ExpRatio
const XP_LOW := [1.0, .81, .62, .43, .24, .05]
func kill_xp(m: Dictionary) -> int:
	var xp: float = float(m.get("xp", 1))
	var dl: int = P.lvl - m.lvl
	if dl > 5: xp *= XP_LOW[mini(dl - 5, 5)]
	elif dl < -5: xp *= float(P.lvl) / m.lvl
	xp *= float(DB.row("experience", "Level", P.lvl).get("ExpRatio", 1024)) / 1024.0
	return maxi(1, int(xp))

func kill(m: Dictionary) -> void:
	m.dead = true; m.deadT = 0.0; Sfx.mon_die(m)
	if P.st.get("laek", 0): P.life = minf(P.st.maxLife, P.life + P.st.laek)
	if P.st.get("maek", 0): P.mana = minf(P.st.maxMana, P.mana + P.st.maek)
	if not merc.is_empty() and not merc.dead and _d(merc, m) < 14 and not m.get("again", false): merc_gain(kill_xp(m))
	if (m.get("fire", 0) and m.rank == 2 and "불 강화" in m.mods) or m.get("cold", 0) and m.rank == 2:
		var cold: bool = m.get("cold", 0) and not ("불 강화" in m.mods)
		burst(m.x, m.y, Color("#9ad0ff") if cold else Color("#ff8a3a"), 30, 3.5); shake = maxf(shake, 4); Sfx.at("ice" if cold else "boom", m.x, m.y)
		if _d(m, pl) < 2.5:
			if cold: hurt(D.R(m.d[0], m.d[1]) * (1 - P.st.res.c / 100.0), 0); add_buff("chill", 5.0)
			else: hurt(0, D.R(m.d[0], m.d[1]) * 1.5)
	var again: bool = m.get("again", false)      # 불지기가 되살린 것은 경험·물건을 다시 주지 않음 (끝없이 불리기 방지)
	if not again: gain_exp(kill_xp(m))
	# 원칙 트레저 클래스 그대로 (몬스터 TC → 품질 → 옵션)
	if m.has("id") and not again:
		var diff := clampi(int(P.get("diff", 0)), 0, 2)
		var rolls: Array = []
		for ri in (int(test.drop) if P.get("sandbox", false) else 1): rolls.append_array(DB.kill_drops(m.id, diff, m.lvl, mini(m.rank, 2), int(P.st.mf), P.lvl, str(m.get("tc", ""))))
		for d in rolls:
			drop_d2(m.x, m.y, d)
	burst(m.x, m.y, Color("#ff8a3c") if m.rank == 3 else Color("#6b1a1c"), 40 if m.rank == 3 else 10, 5 if m.rank == 3 else 3)
	if m.rank: spawn_fx("blast", m.x, m.y, {"sc":1.4 if m.rank == 3 else .8})
	# 원칙 재꼬마: 동료가 죽으면 주변 재꼬마이 비명을 지르며 흩어짐
	if str(m.get("id", "")).begins_with("cinder") and not str(m.id).begins_with("cindershaman"):
		for o in area.mons:
			if not o.dead and o.gid == m.gid and str(o.get("id", "")).begins_with("cinder") and _d(o, m) < 6 and randf() < .7: o.flee = randf_range(1.5, 3.0)
	var a := area
	if str(m.get("id", "")).begins_with("glass") and not m.get("again", false):      # 유리 병사: 깨지며 조각이 여섯 쪽으로 튐
		burst(m.x, m.y, Color("#6fb89a"), 18, 4); Sfx.at("crate", m.x, m.y, -2, 1.5)
		for gi in 6: a.proj.append({"x":m.x,"y":m.y,"vx":cos(gi * TAU / 6) * 4.2,"vy":sin(gi * TAU / 6) * 4.2,"r":.12,"life":.8,"kind":"shard","d":[m.d[0]*.35, m.d[1]*.35],"src":m})
	if m.rank >= 2 or m.rank == 3: toast(m.name + " 처치!")
	if false:
		# 임시: 원칙에선 액트2 망자의 전당. 액트2가 열리기 전까지 피까마귀가 떨어뜨림
		var cb := D.from_d2(DB.make_item("box", 1)); cb.d2.id = true; D.refresh_d2(cb)
		drop(m.x, m.y, {"kind":"item","it":cb})
	match str(m.get("su", "")):
		"Embalmer":
			if P.q.get("embalmer", 0) < 2: P.q.embalmer = 2; toast("물길의 염쟁이가 쓰러졌습니다 · 살마에게 돌아가세요"); Sfx.play("quest")
		"허물 벗는 사제":
			if P.q.get("sun", 0) < 2: P.q.sun = 2; toast("\"밤이… 끝나 버렸어…\" 해가 돌아왔습니다 · 마딘에게 알려 주세요"); Sfx.play("quest")
		"Summoner":
			if P.q.get("summoner", 0) < 2: P.q.summoner = 2; toast("\"아직… 한 장이 남았는데…\" · 뒤에 펼쳐진 책을 읽어 보세요"); Sfx.play("quest")
		"Maw":
			if P.q.get("tombs", 0) < 2: P.q.tombs = 2; toast("\"…이제 목마르지 않다.\" 왕이 쓰러졌습니다 · 나딤에게 돌아가세요"); Sfx.play("quest"); shake = 10
		"The Stargazer":
			if P.q.get("tower", 0) < 3: P.q.tower = 3; toast("별 읽는 여자 완료 · \"이제 내일이 안 보여. 다행이다.\""); Sfx.play("quest")
		"The Smith":
			if P.q.get("smith", 0) < 2: P.q.smith = 2; toast("마르의 가슴에서 쇠심장 보석을 꺼냈습니다 · 마로에게 돌아가세요"); Sfx.play("quest")
		"Matron":
			if P.q.get("boss", 0) < 2: P.q.boss = 2; toast("\"이제… 다들 아프지 않니?\" 원장이 쓰러졌습니다 · 바릭에게 돌아가세요"); Sfx.play("quest"); shake = 10
	if a.floor >= 75 and a.floor < 103 and m.rank == 2 and int(P.qf.get("shell", 0)) == 0 and int(P.q.get("shell", 0)) < 2:
		P.qf.shell = 1; P.q.shell = 1; toast("불 꺼진 조개등을 주웠습니다 · 나루 촌장 온다에게 물어보세요"); Sfx.play("quest"); burst(m.x, m.y, Color("#9fe0e8"), 20, 3)
	if str(m.get("su", "")) == "council" and a.floor == 81 and int(P.qf.get("ham", 0)) == 0 and not a.mons.any(func(o): return not o.dead and str(o.get("su", "")) == "council"):
		P.qf.ham = 1; P.q.hands = maxi(int(P.q.get("hands", 0)), 2); toast("세 원로가 쓰러졌습니다 · 종을 칠 공이를 얻었습니다"); Sfx.play("quest"); shake = 6
	if str(m.get("su", "")) == "Gaon" and int(P.q.get("gaon", 0)) < 2:
		P.q.gaon = 2; toast("\"…아무도 내 말을 듣지 않는구나. 다행이다.\" · 비가 그쳤습니다 · 온다에게 돌아가세요"); Sfx.play("quest"); shake = 10
	if str(m.get("su", "")) == "Gaon" and a.floor == 102 and not a.map.links.any(func(l): return l.to == 103): _open_ash(a); area_entered.emit.call_deferred()
	match str(m.get("su", "")):
		"Seohan":
			if int(P.q.get("sigh", 0)) < 2: P.q.sigh = 2; Sfx.play("quest"); shake = 6; toast("\"…화로는 떨어진 게 아니다. 안에서 누가 깼다. 장군님께… 전해 다오.\" · 세단에게 돌아가세요")
		"Haesol":
			if int(P.q.get("echo", 0)) < 2: P.q.echo = 2; Sfx.play("quest"); shake = 6; toast("\"…대답했다. 방금, 대답했어.\" · 산이 조용해졌습니다 · 태오에게 돌아가세요")
		"Nuri":
			if int(P.q.get("sleep", 0)) < 2: P.q.sleep = 2; Sfx.play("quest"); shake = 8; toast("\"벌써… 봄이냐?\" · 사당 여기저기서 기침 소리가 납니다 · 다온에게 돌아가세요")
		"Garam":
			if int(P.q.get("giant", 0)) < 2: P.q.giant = 2; Sfx.play("quest"); shake = 12; toast("\"…넘어가라. 죽지만 마라.\" · 산마루 길이 열렸습니다 · 소연에게 돌아가세요")
		"Oven":
			if int(P.q.get("oven", 0)) < 2:
				P.q.oven = 2; Sfx.play("quest"); shake = 14; toast("\"연아… 불이, 꺼진다…\" · 식은 침대 옆에 누가 서 있습니다")
				a.objs.append({"k":"yeoni","x":a.map.far.cx + 2.5,"y":a.map.far.cy - 1.5,"used":false}); spawn_fx("sparkle", a.map.far.cx + 2.5, a.map.far.cy - 1.5, {"up":10.0})
				for o in a.mons: if not o.dead and o != m: o.hp = 0; kill(o)
		"Judge":
			if int(P.q.get("judge", 0)) < 2: P.q.judge = 2; Sfx.play("quest"); shake = 8; toast("\"…나는, 무죄인가?\" · 철교 열쇠를 얻었습니다 · 연기 보는 타마에게 돌아가세요")
		"Forgeman":
			if int(P.qf.get("anvil", 0)) == 0: toast("모루가 아직 벌겋습니다" + (" · 굳은 눈물을 올려놓으세요" if int(P.qf.get("tear", 0)) else " · 유리 굴 2층의 굳은 눈물이 필요합니다"))
		"Mujin":
			if int(P.q.get("mujin", 0)) < 2:
				P.q.mujin = 2; Sfx.play("quest"); shake = 14; toast("\"…춥지 않으냐? …그래. 그럼 됐다.\" · 재가 그치고 눈이 내립니다 · 해인에게 돌아가세요")
				if areas.has(103): _oven_note(areas[103])
	if m.get("id", "") == "crowbride" and P.q.get("raven",0) < 2:
		P.q.raven = 2; toast("까마귀 신부가 쓰러졌습니다 · \"그이는… 왔나요?\" · 도하에게 돌아가세요"); Sfx.play("quest")
	if a.floor == 8 and P.q.get("den",0) < 2 and not a.mons.any(func(o): return not o.dead):
		P.q.den = 2; toast("굴이 조용해졌습니다 · 나린에게 돌아가세요"); burst(pl.x, pl.y, Color("#ffe3a8"), 40, 5); Sfx.play("quest")

func gain_exp(x: int) -> void:
	if P.lvl >= 99: return
	if shr(15): x = roundi(x*1.48)
	P.exp += x
	while P.lvl < 99 and P.exp >= DB.exp_for(P.lvl + 1, P.cls):
		P.lvl += 1; P.sp += 5; P.kp += 1
		recalc(); merc_sync()     # 원칙: 레벨업해도 생명력·마나는 채워지지 않음
		lvl_fx = time
		spawn_fx("runes_orange", 0, 0, {"follow":true,"dur":1.6,"sc":1.4}); spawn_fx("heal", 0, 0, {"follow":true,"sc":1.3}); spawn_fx("thunderstrike", pl.x, pl.y, {"al":.7})
		toast("레벨 " + str(P.lvl) + " 달성! 능력치 +5, 기술 +1"); burst(pl.x, pl.y, Color("#ffb867"), 30, 4); Sfx.play("lvl"); save_game()

## 원칙 시간표 (timing.json): 모든 속도는 초당 25프레임 기준
func T2() -> Dictionary: return DB.tab_dict("timing")
## 공격 한 번에 걸리는 초 = {프레임×256 ÷ [속도×(100+공속−무기속도)%]} − 1 프레임. 공속은 체감, 최대 +75%
func _hero_aspd(item_ias: float, skill_ias: float, fallback: float) -> float:
	var h: Dictionary = T2().hero.get(P.get("cls", "bar"), T2().hero.bar); var wc := "HTH"; var wsm := 0.0
	if P.eq.has("weapon") and not broken(P.eq.weapon):
		if not P.eq.weapon.has("d2"): return fallback
		var r := DB.row("weapons", "code", str(P.eq.weapon.d2.code))
		wc = str(r.get("2handedwclass" if int(r.get("2handed", 0)) and not P.eq.has("shield") else "wclass", "1hs")).to_upper(); wsm = float(r.get("speed", 0))
	var a: Array = h.atk.get(wc, h.atk.get("1HS", [16, 256]))
	var e := clampf(120.0 * item_ias / (120.0 + item_ias) + skill_ias - wsm, -85, 75)
	return maxf(5, ceilf(a[0] * 256.0 / floorf(a[1] * (100.0 + e) / 100.0)) - 1) / 25.0
## 맞고 움찔하는 초: 빠른 회복(FHR) 체감 적용
func _hero_stag() -> float:
	var g: Array = T2().hero.get(P.get("cls", "bar"), T2().hero.bar).gh; var f := float(P.st.get("fhr", 0))
	return maxf(2, ceilf(g[0] * 256.0 / floorf(g[1] * (50.0 + 120.0 * f / (120.0 + f)) / 100.0)) - 1) / 25.0

func hurt(dmg: float, fire: float) -> void:
	if pl.dead: return
	if P.get("sandbox", false) and test.god: return
	var phys: float = maxf(0, dmg * (1 - P.st.get("drp", 0) / 100.0) - P.st.get("dr", 0))        # 피해 감소 % → 고정 감소
	var fd: float = maxf(0, fire*(1 - P.st.res.f/100.0) - P.st.get("mdr", 0)) if fire > 0 else 0.0
	var di := maxi(1, roundi(phys + fd))
	P.life -= di; pl.hitT = .15
	if di >= P.st.maxLife / 12.0 and pl.leap == null and pl.get("ww") == null:      # 원칙 피격 경직 (생명력 1/12 이상), 빠른 회복(FHR)이 줄임
		pl.stag = _hero_stag(); pl.hitT = pl.stag; pl.swing = 0; pl.actT = 0
	if randf() < .1:
		var arm: Array = ["helm", "armor", "shield", "gloves", "boots", "belt"].filter(func(k): return P.eq.has(k))
		if not arm.is_empty(): wear(P.eq[D.pick(arm)])
	if di > P.st.maxLife*.12: shake = maxf(shake, 4)
	float_txt(pl.x, pl.y-.8, str(di), Color("#ff6a5a"))
	if P.life <= 0: die()
	elif di >= P.st.maxLife / 25.0 or randf() < .3: Sfx.play("hurt", 0.0 if di >= P.st.maxLife / 12.0 else -4.0)

func mon_attack(m: Dictionary, dr: Array = []) -> void:
	if dr.is_empty(): dr = m.d
	var tar: float = m.ar * (1 + float(m.get("taunt", {}).get("ar", 0)) / 100.0)
	if randf() > D.hit_chance(tar, P.st.def*buff_def(), m.lvl, P.lvl):
		float_txt(pl.x, pl.y-.8, "회피", Color("#9d9081")); return
	if P.st.blk > 0 and randf()*100 < P.st.blk:
		float_txt(pl.x, pl.y-.8, "막음", Color("#cfa765")); pl.blockT = .25; Sfx.play("block"); return
	var dm: float = 1 + (float(m.get("bcry", {}).get("dmg", 0)) + float(m.get("taunt", {}).get("dmg", 0))) / 100.0
	var phys: float = D.R(dr[0], dr[1]) * dm * (2.0 if has_buff("amp") else 1.0)
	var el := 0.0
	if m.get("cold", 0):
		el += D.R(dr[0], dr[1]) * .5 * (1 - P.st.res.c / 100.0); add_buff("chill", 4.0 * (0.5 if has_buff("thaw") else 1.0))
	if m.get("spectralhit", 0): el += D.R(dr[0], dr[1]) * .6
	if m.get("manahit", 0): P.mana = maxf(0, P.mana - phys)
	if m.get("curse", 0) and randf() < .25: add_buff("amp", 8.0); float_txt(pl.x, pl.y - 1.1, "저주: 피해 증폭", Color("#d07aff"))
	hurt(phys + el, D.R(dr[0], dr[1])*.6*dm if m.fire else 0.0)
	if P.st.get("thorns", 0) and not m.dead and _d(m, pl) < 3:      # 공격자가 피해를 받음
		m.hp -= P.st.thorns; m.hitT = .15
		if m.hp <= 0: kill(m)

signal died(lost: int)
func die() -> void:
	pl.dead = true; pl.deadAt = time; P.life = 0; Sfx.play("die")
	# 원칙: 착용 장비는 시체에 남음 → 시체를 눌러 되찾기 (게임을 다시 켜면 시체는 야영지로)
	if not P.eq.is_empty():
		var cp := {"f": area.floor, "x": pl.x, "y": pl.y, "eq": P.eq.duplicate(), "eq2": P.get("eq2", {}).duplicate(), "id": randi()}
		P.eq2 = {}
		P.corpses.append(cp); P.eq = {}; area.objs.append({"k":"corpse","x":cp.x,"y":cp.y,"cid":cp.id,"used":false})
		recalc()
	var lost := int(P.gold*.15); P.gold -= lost
	# 나이트메어·헬: 다음 레벨까지 필요한 경험치의 일부를 잃음 (difficultylevels DeathExpPenalty)
	var pen := int(DB.tab("difficultylevels")[clampi(int(P.get("diff", 0)), 0, 2)].get("DeathExpPenalty", 0))
	if pen > 0 and P.lvl < 99:
		var need: int = DB.exp_for(P.lvl + 1, P.cls) - DB.exp_for(P.lvl, P.cls)
		P.exp = maxi(DB.exp_for(P.lvl, P.cls), P.exp - need * pen / 100)
	pl.buffs = {}
	save_game(); died.emit(lost)

func respawn() -> void:
	pl.dead = false; recalc(); P.life = P.st.maxLife; P.mana = P.st.maxMana; P.sta = P.st.maxSta; enter_town()

# ================= player actions =================
func nearest_mon(rng: float):
	if target != null and not target.dead and _d(target, pl) < rng*.8: return target
	var best = null; var bd := rng
	for m in area.mons:
		if m.dead: continue
		var d := _d(m, pl)
		if d < bd: bd = d; best = m
	return best
## 긴 무기는 조금 더 멀리서 때림 (그림에서 무기 끝이 적에게 닿는 거리)
const LONG := {"spear": .6, "sword2": .4, "axe2": .3, "jav": .25, "sword": .1}
func reach(m: Dictionary) -> float: return m.r + pl.r + .75 + float(LONG.get(preload("res://scripts/heroview.gd").gear(P.eq), 0.0))
func face(m: Dictionary) -> void:
	var a := atan2(m.y-pl.y, m.x-pl.x); pl.fx = cos(a); pl.fy = sin(a)
func busy() -> bool: return pl.actT > 0 or pl.leap != null or pl.get("ww") != null or pl.cast != null or pl.dead or paused or pl.get("stag", 0.0) > 0

const MELEE_SK := ["내려찍기", "두 번 베기", "머리 울리기", "한 점 겨누기", "잿불 난타", "몸 사르기"]
const CRY_SK := ["짐승 울음", "약 올리기", "버티라는 외침", "기죽이는 외침", "모닥불 맹세", "땅울림 외침", "앞장서기"]
const CORPSE_SK := ["병 뒤지기", "주머니 뒤지기", "해골 허수아비"]

## kind: "atk"(기본 공격) 또는 단축 버튼 번호 0~3
func act(kind) -> void:
	if busy(): return
	if kind is int:
		var i: int = P.slots[kind] if kind < P.slots.size() else -1
		if i < 0: toast("기술 창에서 이 버튼에 기술을 넣으세요"); return
		return use_skill(i)
	if in_town(): return
	pl.atkAt = time
	var ask := atk_skill()
	if ask >= 0: return use_skill(ask)
	if str(P.st.get("rng", "")) != "":
		var rm = nearest_mon(11)
		if atk_throw():                          # 던지기: 붙어 있어도, 적이 없어도 던짐
			ranged_attack(rm if rm != null else {"x": pl.x + pl.fx * 6, "y": pl.y + pl.fy * 6, "r": .3}); return
		if rm != null and P.st.rng == "throw" and _d(rm, pl) <= reach(rm): do_act(kind, rm); return      # 던지는 무기도 붙은 적은 손에 쥐고 때림
		if rm != null and ammo_item() != null and int(ammo_item().d2.get("qty", 0)) > 0: ranged_attack(rm); return
	var m = nearest_mon(8)
	if m == null:
		pl.swing = P.st.aspd; pl.swingMax = pl.swing; pl.actT = P.st.aspd; pl.atkk = ""; pl.aim = null
		return
	face(m)
	if _d(m, pl) > reach(m): pl.chase = m; pl.chaseAct = kind; return
	do_act(kind, m)

func use_skill(i: int) -> void:
	var S: Dictionary = D.SK[i]; var key: String = S.key
	var l := sk_lv(i)
	if l == 0: toast(D.jo(S.n, "을") + " 아직 배우지 않았습니다"); return
	if S.passive: toast(D.jo(S.n, "은") + " 지속 효과 기술입니다"); return
	if in_town() and not key in ["버티라는 외침", "모닥불 맹세", "앞장서기"]: toast("마을에서는 쓸 수 없습니다"); return
	if P.mana < sks.mana(i, l): toast("마나가 부족합니다"); return
	if key in MELEE_SK:
		var m = nearest_mon(8)
		if m == null: return
		face(m)
		if _d(m, pl) > reach(m): pl.chase = m; pl.chaseAct = i; return
		do_act(i, m)
	elif key == "뛰어넘기" or key == "덮쳐 찍기": leap(i, l)
	elif key == "불티 맴돌이": whirl(i, l)
	elif key == "두 자루 던지기":
		if str(P.st.get("rng", "")) != "throw": toast("투창이나 던지는 도끼·칼을 들어야 합니다"); return
		var tm = nearest_mon(11)
		if tm == null: tm = {"x": pl.x + pl.fx * 6, "y": pl.y + pl.fy * 6, "r": .3}
		var o := {"ed": sks.c(key, "calc1", l), "arb": sks.tohit(key, l)}
		if ranged_attack(tm, o, -.09):
			_pay(i, l)
			if ammo_item() != null and int(ammo_item().d2.get("qty", 0)) > 0: ranged_attack(tm, o, .09)
	elif key in CRY_SK: cry(i, l)
	elif key in CORPSE_SK: corpse_skill(i, l)

func _pay(i: int, l: int) -> void: P.mana -= sks.mana(i, l)

func do_act(kind, m: Dictionary) -> void:
	face(m); pl.swing = P.st.aspd; pl.swingMax = pl.swing; pl.actT = P.st.aspd; Sfx.play("swing"); pl.atkk = ""
	if kind is int:
		if P.mana < sks.mana(kind, sk_lv(kind)): kind = "atk"
		else: _pay(kind, sk_lv(kind))
	pl.aim = D.iso(m.x - pl.x, m.y - pl.y)
	pl.hit = {"t": P.st.aspd * HIT_AT, "kind": kind, "m": m}

## 피해는 무기가 닿는 그림(공격 셋째 칸)이 나올 때 들어감. 그새 죽었으면 곁의 다른 적이 맞음
const HIT_AT := .24
func _up_hit(dt: float) -> void:
	var h = pl.get("hit")
	if h == null: return
	h.t -= dt
	if h.t > 0 and not pl.dead: return
	pl.hit = null
	if pl.dead: return
	var m = h.m
	if m.dead or not m in area.mons:
		m = null; var bd := 99.0
		for o in area.mons:
			if not o.dead and _d(o, pl) <= reach(o) and _d(o, pl) < bd: bd = _d(o, pl); m = o
	if m != null: _land(h.kind, m)

func _land(kind, m: Dictionary) -> void:
	if not kind is int:
		if strike(m, 1): spawn_fx("spark_orange", m.x, m.y, {"up": 12.0, "sc": 1.1})
		return
	var i: int = kind; var key: String = D.SK[i].key; var l := sk_lv(i)
	var ar := sks.tohit(key, l)
	var fa := atan2((pl.fx+pl.fy)*D.IH, (pl.fx-pl.fy)*D.IW*.5)
	match key:
		"내려찍기":
			arc_fx({"a0":fa-1.3,"span":2.6,"r":1.3,"w":11.0,"dur":.22})
			spawn_fx("cleave", pl.x, pl.y, {"dir":D.dir_of(pl.fx, pl.fy),"sc":2.0}); spawn_fx("spark_orange", m.x, m.y, {"up":24.0})
			strike(m, 1, {"ed": sks.c(key, "calc1", l), "flat": sks.c(key, "calc2", l), "arb": ar, "kb": .7}); burst(m.x, m.y, Color("#ffcf8a"), 8, 3)
		"두 번 베기":
			arc_fx({"a0":fa-1.3,"span":2.6,"r":1.3,"w":9.0,"dur":.18})
			strike(m, 1, {"ed": sks.c(key, "calc1", l), "arb": ar})
			var m2 = m
			for o in area.mons:
				if not o.dead and o != m and _d(o, pl) < reach(o) + .3: m2 = o; break
			if not m2.dead: arc_fx({"a0":fa+1.3,"span":-2.6,"r":1.2,"w":9.0,"dur":.18}); strike(m2, 1, {"ed": sks.c(key, "calc1", l), "arb": ar})
		"머리 울리기":
			spawn_fx("spark_orange", m.x, m.y, {"up":24.0})
			if strike(m, 1, {"ed": sks.c(key, "calc1", l), "arb": ar}) and not m.dead:
				var r: Dictionary = D.SK[i].data
				m.stun = sks.frames(float(r.get("ELen", 0)) + float(r.get("ELevLen1", 0)) * (l - 1) + sks.c(key, "ELenSymPerCalc", l))
				float_txt(m.x, m.y-1.0, "기절", Color("#a0c8ff"))
		"한 점 겨누기":
			add_buff("conc", 1.0, {"v": sks.c(key, "aurastatcalc1", l)})
			strike(m, 1, {"ed": sks.c(key, "calc1", l), "arb": ar})
		"잿불 난타":
			var hit1 := strike(m, 1, {"ed": sks.c(key, "calc1", l), "arb": ar})
			var hit2 := false
			if not m.dead: hit2 = strike(m, 1, {"ed": sks.c(key, "calc1", l), "arb": ar})
			if hit1 or hit2:
				var fz: Dictionary = pl.get("buffs", {}).get("frenzy", {"k": 0.0})
				var k: float = minf(1.0, float(fz.get("k", 0)) + .25)
				add_buff("frenzy", sks.frames(sks.c(key, "auralencalc", l)), {"k": k, "vel": sks.c(key, "aurastatcalc1", l) * k, "ias": sks.c(key, "aurastatcalc2", l) * k})
		"몸 사르기":
			spawn_fx("spark_red", m.x, m.y, {"up":24.0,"sc":1.2})
			strike(m, 1, {"ed": sks.c(key, "calc1", l), "arb": ar, "mag": true})
			add_buff("berserk", sks.frames(sks.c(key, "calc2", l)))

func leap(i: int, l: int) -> void:
	var key: String = D.SK[i].key
	var m = nearest_mon(8 if key == "덮쳐 찍기" else 6)
	var tx: float; var ty: float
	if m != null: tx = m.x; ty = m.y; face(m)
	else: tx = pl.x + pl.fx*4; ty = pl.y + pl.fy*4
	var rng: float = sks.leap_range(sks.lvl("뛰어넘기") if key == "뛰어넘기" else maxi(1, sks.lvl("뛰어넘기"))) * sks.YD + 1.5
	var d := Vector2(tx-pl.x, ty-pl.y).length(); var mx := minf(rng, d)
	var ux = (tx-pl.x)/(d if d > 0 else 1.0); var uy = (ty-pl.y)/(d if d > 0 else 1.0)
	var L := mx
	while L > 0 and not free_at(pl.x+ux*L, pl.y+uy*L, pl.r): L -= .2
	if m != null: L = maxf(0, L - m.r - .2)
	L = maxf(0, L)
	_pay(i, l)
	pl.leap = {"sx":pl.x,"sy":pl.y,"tx":pl.x+ux*L,"ty":pl.y+uy*L,"t":0.0,"dur":.4,"lv":l,"key":key,"m":m}; pl.actT = .55; Sfx.play("swing", 3, .75); Sfx.play("hurt", -5, .85)

func land_leap(L: Dictionary) -> void:
	burst(pl.x, pl.y, Color("#c9a463"), 26, 4.5); shake = 6
	spawn_fx("quake", pl.x, pl.y, {"sc":1.3}); spawn_fx("blast", pl.x, pl.y, {"sc":.9})
	var l: int = L.lv
	if L.key == "덮쳐 찍기":
		var m = L.m
		if m != null and not m.dead and _d(m, pl) < reach(m) + .6:
			strike(m, 1, {"ed": sks.c("덮쳐 찍기", "calc1", l), "flat": sks.flat_dmg("덮쳐 찍기", l), "arb": sks.tohit("덮쳐 찍기", l), "kb": .4})
	else:
		var rad: float = sks.c("뛰어넘기", "calc1", l) * 2 / 3.0 * sks.YD
		for m in area.mons:
			if not m.dead and _d(m, pl) < rad + m.r:
				var a := atan2(m.y-pl.y, m.x-pl.x)
				for k in 4: try_move(m, cos(a)*.3, sin(a)*.3)
	Sfx.play("slam")

func whirl(i: int, l: int) -> void:
	var m = nearest_mon(7)
	var tx: float = pl.x + pl.fx * 4; var ty: float = pl.y + pl.fy * 4
	if m != null:
		var d := _d(m, pl); var ux: float = (m.x - pl.x) / maxf(d, .01); var uy: float = (m.y - pl.y) / maxf(d, .01)
		tx = m.x + ux * 1.5; ty = m.y + uy * 1.5
	_pay(i, l)
	pl.ww = {"t": 0.0, "dur": .7, "sx": pl.x, "sy": pl.y, "tx": tx, "ty": ty, "hit": {}, "lv": l, "tick": 0.0}
	pl.actT = .7
	arc_fx({"turns":3.0,"r":1.7,"w":12.0,"dur":.7}); arc_fx({"turns":3.0,"r":1.25,"w":7.0,"dur":.7,"a0":PI})
	spawn_fx("dark_mist", pl.x, pl.y, {"sc":1.2,"al":.6}); Sfx.play("whirl")

func _ww_step(dt: float) -> void:
	var W: Dictionary = pl.ww
	W.t += dt
	var k := minf(1.0, W.t / W.dur)
	var nx: float = W.sx + (W.tx - W.sx) * k; var ny: float = W.sy + (W.ty - W.sy) * k
	try_move(pl, nx - pl.x, ny - pl.y)
	pl.spin = .38 * (1.0 - fmod(W.t * 2.6, 1.0))
	W.tick -= dt
	if W.tick <= 0:
		W.tick = .16    # 원칙: 4프레임마다 타격 판정
		for m in area.mons.duplicate():
			if m.dead or _d(m, pl) > 1.6 + m.r: continue
			if W.hit.get(m.get("uid", m.gid * 1000 + int(m.x * 10)), 0) >= 2: continue
			var key2 = m.get("uid", m.gid * 1000 + int(m.x * 10))
			W.hit[key2] = W.hit.get(key2, 0) + 1
			strike(m, 1, {"ed": sks.c("불티 맴돌이", "calc1", W.lv), "arb": sks.tohit("불티 맴돌이", W.lv)})
	if k >= 1: pl.ww = null

## 함성 계열
func cry(i: int, l: int) -> void:
	var key: String = D.SK[i].key
	_pay(i, l)
	pl.actT = .52; pl.castA = .52
	spawn_fx("runes_orange", pl.x, pl.y, {"follow":true,"dur":1.0,"sc":1.6})
	for k in 20:
		var a := k/20.0*TAU
		parts.append({"x":pl.x,"y":pl.y,"vx":cos(a)*5,"vy":sin(a)*5,"t":0.0,"life":.45,"col":Color("#ffb867"),"sz":3.0})
	Sfx.play("shout")
	var rad: float = 8.0 * sks.YD    # 함성 기본 반경 근사(원칙 약 8야드)
	match key:
		"짐승 울음":
			rad = minf(sks.howl_radius(l), 26.0) * sks.YD
			for m in area.mons:
				if not m.dead and _d(m, pl) < rad and m.rank < 3:
					m.flee = sks.frames(sks.c(key, "calc3", l)); m.aggro = true
		"약 올리기":
			var m = nearest_mon(8)
			if m != null:
				m.taunt = {"t": 10.0, "ar": sks.c(key, "aurastatcalc1", l), "dmg": sks.c(key, "aurastatcalc2", l)}; m.aggro = true; m.flee = 0.0
				float_txt(m.x, m.y-1.0, "도발", Color("#ff9090"))
		"버티라는 외침": add_buff("shout", sks.frames(sks.c(key, "auralencalc", l)), {"v": sks.c(key, "aurastatcalc1", l)}); toast(D.SK[i].n)
		"모닥불 맹세":
			var ol: float = P.st.maxLife; var om: float = P.st.maxMana
			add_buff("bo", sks.frames(sks.c(key, "auralencalc", l)), {"v": sks.c(key, "aurastatcalc1", l)})
			P.life *= P.st.maxLife / ol; P.mana *= P.st.maxMana / maxf(1, om); toast(D.SK[i].n)
		"앞장서기": add_buff("bc", sks.frames(sks.c(key, "auralencalc", l))); toast(D.SK[i].n)
		"기죽이는 외침":
			for m in area.mons:
				if not m.dead and _d(m, pl) < rad:
					m.bcry = {"t": sks.frames(sks.c(key, "auralencalc", l)), "def": sks.c(key, "aurastatcalc1", l), "dmg": sks.c(key, "aurastatcalc2", l)}; m.aggro = true
		"땅울림 외침":
			var fd: Vector2 = sks.flat_dmg(key, l)
			shake = maxf(shake, 4); Sfx.play("slam"); spawn_fx("blast", pl.x, pl.y, {"sc":1.3})
			for m in area.mons.duplicate():
				if m.dead or _d(m, pl) > rad * .7: continue
				var di := maxi(1, int(randf_range(fd.x, fd.y)))
				m.hp -= di; m.aggro = true; float_txt(m.x, m.y-.6, str(di), Color("#ffd28a"))
				if m.hp <= 0: kill(m)
				else: m.stun = sks.frames(sks.c(key, "calc4", l))

## 시체 스킬: 물약 찾기 / 전리품 찾기 / 공포의 토템
func corpse_skill(i: int, l: int) -> void:
	var key: String = D.SK[i].key
	var best = null; var bd := 3.0
	for m in area.mons:
		if m.dead and not m.get("used", false) and _d(m, pl) < bd: bd = _d(m, pl); best = m
	if best == null: toast("가까운 시체가 없습니다"); return
	_pay(i, l)
	best.used = true; pl.actT = .5; pl.castA = .5; Sfx.play("cast" if key == "해골 허수아비" else "bone_d", -3)
	spawn_fx("sparkle", best.x, best.y, {"sc":1.2})
	match key:
		"병 뒤지기":
			if randf() * 100 < sks.c(key, "calc1", l): drop(best.x, best.y, {"kind":"pot","code":pot_tier("hp" if randf() < .6 else "mp", best.get("lvl", P.lvl))})
			else: float_txt(best.x, best.y-.6, "없음", Color("#9d9081"))
		"주머니 뒤지기":
			if randf() * 100 < sks.c(key, "calc1", l):
				if randf() < .5: drop(best.x, best.y, {"kind":"item","it":D.roll_item(best.lvl, P.st.mf, best.rank)})
				else: drop(best.x, best.y, {"kind":"gold","amt":D.RI(1, 5*best.lvl+6)})
			else: float_txt(best.x, best.y-.6, "없음", Color("#9d9081"))
		"해골 허수아비":
			if not area.has("wards"): area.wards = []
			area.wards.append({"x": best.x, "y": best.y, "t": sks.frames(sks.c(key, "calc1", l)), "r": sks.c(key, "calc2", l) * 2 / 3.0 * sks.YD})
			float_txt(best.x, best.y-.8, D.SK[i].n, Color("#d0d0d0"))

## 원칙 시작 아이템 (charstats item1~10): 잿불 투사 = 손도끼·버클러·초급 치유 물약 4·귀환/감정 주문서
func start_kit() -> void:
	var cr := DB.char_row(P.cls)
	for i in range(1, 11):
		var c := str(cr.get("item%d" % i, "0"))
		if c == "0" or c == "": continue
		var n := int(cr.get("item%dcount" % i, 1)); var loc := str(cr.get("item%dloc" % i, ""))
		if c in ["tsc", "isc"]: P.scr[c] = int(P.scr.get(c, 0)) + n; continue
		if DB.base(c).get("belt", 0) and DB.base_kind(c) == "m":
			for k in n: get_pot(c, false)
			continue
		var it := D.d2_item(c, 1)
		match loc:
			"rarm": P.eq.weapon = it
			"larm": P.eq.shield = it
			_:
				for k in n: place(P.inv, INV.x, INV.y, D.d2_item(c, 1))

# ================= 원칙 벨트 (belts.txt: 없음 1줄·띠 2줄·허리띠 3줄·거들 4줄) =================
func belt_rows() -> int:
	if not P.eq.has("belt") or not P.eq.belt.has("d2"): return 1
	var bi := int(DB.base(P.eq.belt.d2.code).get("belt", 2)); var bt := DB.tab("belts")
	return clampi(int(bt[bi].get("numboxes", 4)) / 4, 1, 4) if bi < bt.size() else 1
func is_pot(c: String) -> bool: return DB.base_kind(c) == "m" and int(DB.base(c).get("belt", 0)) == 1 and not c in ["tsc", "isc"]
func pot_item(c: String) -> Dictionary:
	return D.from_d2({"code": c, "ilvl": 1, "q": "normal", "props": [], "id": true, "sock": 0, "eth": false})
func belt_room(c: String) -> int:
	var rows := belt_rows()
	for i in 4:
		var col: Array = P.belt[i]
		if col.size() and col.size() < rows and col[0] == c: return i
	for i in 4:
		if P.belt[i].is_empty(): return i
	return -1
func pot_fam(c: String) -> String: return c.substr(0, 2)
func bag_pots(fam: String) -> Array: return P.inv.filter(func(i): return i.has("d2") and is_pot(str(i.d2.code)) and pot_fam(str(i.d2.code)) == fam)
const BAG_POTS := 4      # 자동으로 가방에 챙기는 물약: 종류(체력·마나·회춘·기타)마다 이만큼까지. 더는 손으로 줍기
## 벨트가 한 종류로만 거의 찼을 때(세 줄 이상) 처음 줍는 다른 종류가 들어갈 줄을 비움
func _belt_make_room(c: String) -> void:
	var fam := pot_fam(c)
	if belt_room(c) >= 0 or not fam in ["hp", "mp", "rv"]: return
	var cnt := {}
	for col in P.belt: cnt[pot_fam(str(col[0]))] = int(cnt.get(pot_fam(str(col[0])), 0)) + 1
	if cnt.has(fam): return
	for i in [3, 2, 1, 0]:
		if cnt[pot_fam(str(P.belt[i][0]))] < 3: continue
		while P.belt[i].size():
			if not place(P.inv, INV.x, INV.y, pot_item(P.belt[i][-1])): return
			P.belt[i].pop_back()
		return
## 저절로 주울 물약인가: 벨트에 자리가 있거나, 가방에 그 종류가 아직 적을 때
func pot_auto(c: String) -> bool:
	return belt_room(c) >= 0 or bag_pots(pot_fam(c)).size() < BAG_POTS and not place_at(pot_item(c)).is_empty()
func place_at(it: Dictionary) -> Array:
	var t: Array = P.inv.duplicate(); return [1] if place(t, INV.x, INV.y, it) else []
## 비운 벨트 줄을 가방의 같은 종류 물약으로 채움
func _belt_refill(i: int, c: String) -> void:
	if not P.belt[i].is_empty(): return
	var b := bag_pots(pot_fam(c))
	if b.size(): P.inv.erase(b[0]); P.belt[i].append(str(b[0].d2.code))
## 물약 줍기: 벨트(같은 물약 줄 → 빈 줄) → 가방
func get_pot(c: String, msg := true) -> bool:
	var i := belt_room(c)
	if i >= 0: P.belt[i].append(c); return true
	if place(P.inv, INV.x, INV.y, pot_item(c)): return true
	if msg: toast("벨트와 가방이 가득 찼습니다")
	return false
## 벨트에 안 들어가는 물약은 가방으로 (허리띠를 벗었을 때)
func fit_belt() -> void:
	var rows := belt_rows()
	for col in P.belt:
		while col.size() > rows:
			var c: String = col.pop_back()
			if not place(P.inv, INV.x, INV.y, pot_item(c)) and not area.is_empty(): drop(pl.x, pl.y, {"kind":"pot","code":c})
func use_belt(i: int) -> void:
	if pl.dead or paused or i < 0 or i > 3 or P.belt[i].is_empty(): return
	var c: String = P.belt[i].pop_front(); quaff(c); _belt_refill(i, c)
## Q/E·패드: 체력(h)·마나(m) 물약이 맨 아래 있는 줄을 찾아 마심 (회춘 물약은 둘 다)
func drink(k: String) -> void:
	if pl.dead or paused: return
	for want in [k, "rv"]:
		for i in 4:
			var col: Array = P.belt[i]
			if col.size() and (str(col[0]).begins_with("hp" if want == "h" else ("mp" if want == "m" else "rv"))): use_belt(i); return
	var bg := bag_pots("hp" if k == "h" else "mp")           # 벨트에 없으면 가방 것을 마심
	if bg.size(): P.inv.erase(bg[0]); quaff(str(bg[0].d2.code)); return
	toast("벨트에 체력 물약이 없습니다" if k == "h" else "벨트에 마나 물약이 없습니다")
## 물약 효과: misc.txt calc1 × charstats 물약 효율(바바 체력 200%) 을 len 프레임 동안
func quaff(c: String) -> void:
	var b := DB.base(c); var cr := DB.char_row(P.cls); var st: Dictionary = P.st
	var amt := float(b.get("calc1", 0)); var dur := maxf(.2, float(b.get("len", 25)) / 25.0)
	var k := "h"
	if c.begins_with("hp"):
		amt *= float(cr.get("HealthPotionPercent", 100)) / 100.0
		var left: float = pl.heal.rate * pl.heal.t if pl.heal else 0.0
		var t: float = maxf(dur, pl.heal.t if pl.heal else 0.0); pl.heal = {"t": t, "rate": (left + amt) / t}
	elif c.begins_with("mp"):
		k = "m"; amt *= float(cr.get("ManaPotionPercent", 100)) / 100.0
		var left: float = pl.mheal.rate * pl.mheal.t if pl.mheal else 0.0
		var t: float = maxf(dur, pl.mheal.t if pl.mheal else 0.0); pl.mheal = {"t": t, "rate": (left + amt) / t}
	elif c in ["rvs", "rvl"]:
		P.life = minf(st.maxLife, P.life + st.maxLife * amt / 100.0); P.mana = minf(st.maxMana, P.mana + st.maxMana * float(b.get("calc2", amt)) / 100.0)
	elif c == "vps": P.sta = st.maxSta; add_buff("stapot", dur)
	elif c in ["yps", "wms"]: add_buff("antidote" if c == "yps" else "thaw", dur); toast(DB.base_name(c))
	burst(pl.x, pl.y, Color("#d6383e") if k == "h" else Color("#4a6aea"), 12, 2); Sfx.play("drink")
	spawn_fx("heal" if k == "h" else "sparkle", 0, 0, {"follow":true,"up":4.0,"al":.9})

## 원칙 귀환 포털: 지금 자리에 파란 포털, 야영지에도 짝 포털. 들어가면 오가고, 새로 열면 이전 것은 닫힘
func open_portal() -> void:
	if portal != null:
		for o in portal.area.objs:
			if o.k == "bportal": o.used = true
		for tk in TOWNS.values():
			if tk == AREA_OUT or areas.has(tk):
				for o in get_area(tk).objs:
					if o.k == "bportal": o.used = true
	portal = {"area":area,"x":pl.x,"y":pl.y}
	area.objs.append({"k":"bportal","x":pl.x,"y":pl.y - .6,"used":false,"dest":"town"})
	var tp := town_portal_pos()
	get_area(town_key()).objs.append({"k":"bportal","x":tp.x,"y":tp.y,"used":false,"dest":"back"})
	Sfx.play("portal"); toast("불문이 열렸습니다 · 들어가면 마을로")
func town_portal() -> void:
	if in_town() or pl.dead or pl.cast != null: return
	if int(P.scr.get("tsc", 0)) <= 0: toast("귀환 주문서가 없습니다 · 약방에서 사세요"); return
	P.scr.tsc = int(P.scr.tsc) - 1
	pl.cast = {"t":1.2,"dur":1.2}
	spawn_fx("plasmaball", 0, 0, {"follow":true,"dur":1.2,"up":30.0,"al":.8}); spawn_fx("runes_orange", 0, 0, {"follow":true,"dur":1.2})

# ================= interaction =================
func use_obj(o: Dictionary) -> void:
	if o.used: return
	o.used = true
	var L := maxi(1, zone_mlvl(zone_at_a(area, o.x, o.y)))
	if int(P.get("diff", 0)) == 0: L = maxi(1, int(DB.row("levels", "Id", zone_at_a(area, o.x, o.y)).get("MonLvlEx", 1)))
	if o.k == "chest" or o.k == "gchest":
		Sfx.play("chest")
		var n := D.RI(3,5) if o.k == "gchest" else D.RI(1,3)
		for i in n: drop(o.x, o.y, {"kind":"item","it":D.roll_item(L + (2 if o.k == "gchest" else 0), P.st.mf, 2 if (o.k == "gchest" and i == 0) else 0)})
		drop(o.x, o.y, {"kind":"gold","amt":D.RI(5, 12*L+10) * (3 if o.k == "gchest" else 1)})
		if randf() < (.05 if o.k == "gchest" else .02): drop(o.x, o.y, {"kind":"item","it":D.mk_rune(mini(D.RUNES.size()-1, D.RI(0, L/2)))})
		spawn_fx("sparkle", o.x, o.y, {"up":10.0})
	elif o.k in ["barrel","crate","bones"]:
		Sfx.play("bone_d" if o.k == "bones" else "crate"); burst(o.x, o.y, Color("#d8ccb4") if o.k == "bones" else Color("#8a6a44"), 14, 3)
		var r := randf()
		if r < .35: drop(o.x, o.y, {"kind":"gold","amt":D.RI(1, 6*L+4)})
		elif r < .55: drop(o.x, o.y, {"kind":"pot","code":pot_tier("hp" if randf() < .6 else "mp", L)})
		elif r < .7: drop(o.x, o.y, {"kind":"item","it":D.roll_item(L, P.st.mf)})
		elif r < .76 and not in_town():
			var m := spawn_d2(area, "zombie1", 0, o.x, o.y, GID, zone_at_a(area, o.x, o.y)); GID += 1; m.aggro = true; toast("통 안에서 무언가 튀어나왔습니다!")
	elif o.k == "shrine":
		shrine_fx(o, L)
	elif o.k == "cairn":
		if not int(P.qf.get("decoded", 0)): o.used = false; toast("돌이 꿈쩍도 않습니다 · 나린이 읽은 나무패가 필요합니다"); return
		Sfx.play("quest"); spawn_fx("runes_orange", o.x, o.y, {"dur":1.2})
		if area.objs.filter(func(x): return x.k == "cairn" and not x.used).is_empty():
			P.qf.cairn = 1; _open_burning(area); toast("붉은 불문이 열렸습니다 · 꺼지지 않는 마을로!"); shake = 6
	elif o.k == "tree":
		o.used = false
		if int(P.qf.get("scroll", 0)): toast("그을린 나무 · 이미 나무패를 뽑았습니다"); return
		P.qf.scroll = 1
		if P.q.get("keeper", 0) == 0: P.q.keeper = 1
		Sfx.play("quest"); toast("그을린 나무패를 뽑았습니다 · 재지기 나린에게 가져가세요")
	elif o.k == "cage":
		P.q.keeper = 2; Sfx.play("quest"); burst(o.x, o.y, Color("#ffe3a8"), 30, 4)
		toast("화로지기 오벤을 꺼냈습니다 · \"…왜 나를 꺼냈나.\" · 나린에게 알려 주세요")
	elif o.k == "rportal": o.used = false
	elif o.k == "shaftbox" or o.k == "eyealtar":
		P.qf["shaft" if o.k == "shaftbox" else "eye"] = 1; Sfx.play("quest"); spawn_fx("runes_orange", o.x, o.y, {"dur":1.2})
		if P.q.get("hstaff", 0) == 0: P.q.hstaff = 1
		toast(("열쇠대 자루를 찾았습니다" if o.k == "shaftbox" else "뱀 입에 물린 초록 눈돌을 빼냈습니다") + (" · 유리장이 하산에게 가져가세요" if int(P.qf.get("shaft", 0)) and int(P.qf.get("eye", 0)) else (" · 비늘 신전 맨 아래에 나머지 반쪽이 있습니다" if o.k == "shaftbox" else " · 애벌레 굴 맨 아래에 나머지 반쪽이 있습니다")))
	elif o.k == "qbook":
		if area.mons.any(func(q): return not q.dead and str(q.get("su", "")) == "Summoner"): o.used = false; toast("유진이 책에서 손을 떼지 않습니다"); return
		P.qf.book = 1; P.q.summoner = 3; tomb_id(); Sfx.play("quest"); shake = 4; _open_book(area)
		toast("\"왕은 %s에 잠들었다\" · 골짜기로 가는 불문이 열렸습니다" % DB.area_name(tomb_id()))
		if P.q.get("tombs", 0) == 0: P.q.tombs = 1
	elif o.k == "bellbit":
		var bq: Array = BELL[int(area.floor)]; P.qf[bq[0]] = 1; Sfx.play("quest"); spawn_fx("runes_orange", o.x, o.y, {"dur":1.2})
		if int(P.q.get("bell", 0)) == 0: P.q.bell = 1
		var left := BELL.values().filter(func(b): return int(P.qf.get(b[0], 0)) == 0)
		toast("깨진 종 조각을 찾았습니다 (%s) · %s" % [bq[1], ("남은 조각: " + left[0][2]) if left.size() else "사당 앞 종틀로 가세요"])
	elif o.k == "flutebox":
		P.qf.flute = 1; P.q.flute = maxi(int(P.q.get("flute", 0)), 2); Sfx.play("quest"); spawn_fx("sparkle", o.x, o.y, {"up":10.0}); toast("상자 안에 대나무 피리가 있습니다 · 소리 할멈에게 가져가세요")
	elif o.k == "sotdae":
		P.qf.sotdae = 1; P.q.sotdae = maxi(int(P.q.get("sotdae", 0)), 2); Sfx.play("quest"); shake = 4; area.objs.erase(o); burst(o.x, o.y, Color("#e8d8a8"), 24, 3)
		for i in 3: for mm in spawn_group(area, ["dollshaman3", "doll4", "dollblow3"][i], 0, Vector2(o.x, o.y) + Vector2(cos(i * 2.1), sin(i * 2.1)) * 4.0, 78, 2.0): mm.aggro = true
		toast("솟대를 뽑자 사방에서 북이 울립니다 · 둑지기 자하에게 가져가세요")
	elif o.k == "seedjar":
		P.qf.seed = 1; P.q.seed = maxi(int(P.q.get("seed", 0)), 2); Sfx.play("quest"); spawn_fx("sparkle", o.x, o.y, {"up":10.0}); toast("씨앗 단지를 찾았습니다 · 재 씻는 할멈 무아에게 가져가세요")
	elif o.k == "teardrop":
		P.qf.tear = 1; P.q.anvil = maxi(int(P.q.get("anvil", 0)), 1); Sfx.play("quest"); spawn_fx("runes_orange", o.x, o.y, {"dur":1.2}); toast("장군의 굳은 눈물을 주웠습니다 · 벌 받는 도시의 식지 않는 대장간으로 가세요")
	elif o.k == "coldanvil":
		if area.mons.any(func(q): return not q.dead and str(q.get("su", "")) == "Forgeman"): o.used = false; toast("모루를 삼킨 이가 지키고 있습니다"); return
		if int(P.qf.get("tear", 0)) == 0 and not P.get("sandbox", false): o.used = false; P.q.anvil = maxi(int(P.q.get("anvil", 0)), 1); toast("깰 것이 없습니다 · 유리 굴 2층에서 굳은 눈물을 찾으세요"); return
		P.qf.anvil = 1; P.q.anvil = 3; Sfx.play("anvil"); shake = 10; spawn_fx("fireball", o.x, o.y, {"sc":1.6}); burst(o.x, o.y, Color("#9fe0ff"), 50, 6)
		drop(o.x, o.y, {"kind":"item","it":D.mk_rune(clampi(6 + randi() % 6 + clampi(int(P.get("diff", 0)), 0, 2) * 5, 0, D.RUNES.size() - 1))})
		for c in ["gzv", "glg", "glr"]: drop(o.x, o.y, {"kind":"item","it":D.from_d2(DB.make_item(c, 1))})
		toast("눈물이 깨지며 갇혀 있던 불씨가 흩어집니다 · 룬 하나와 보석 셋")
	elif o.k == "beacon":
		P.qf[BEACON[int(area.floor)][0]] = 1; Sfx.play("quest"); shake = 7; burst(o.x, o.y, Color("#c8c8c8"), 40, 4); spawn_fx("dark_mist", o.x, o.y, {"sc":1.6})
		if int(P.q.get("beacon", 0)) == 0: P.q.beacon = 1
		for i in 3:
			for mm in spawn_group(area, ["doomknight2", "vilechild2", "megademon2"][i], 0, Vector2(o.x, o.y) + Vector2(cos(i * 2.1 + .5), sin(i * 2.1 + .5)) * 4.5, 107, 2.0): mm.aggro = true
		var bl := beacons_left()
		if bl.is_empty(): P.q.beacon = maxi(int(P.q.beacon), 2)
		toast("봉화가 꺼지자 둘레의 재가 일어섭니다 · " + ("남은 봉화: " + ", ".join(bl.map(func(b): return b[1])) if bl.size() else "화로터로 가는 길이 식었습니다 · 해인에게 알려 주세요"))
	elif o.k == "memo": Sfx.play("scroll"); read_memo(int(o.z))
	elif o.k == "ovennote":
		P.qf.note = 1; Sfx.play("scroll"); toast("\"불씨들은 내가 가져가네. 딸아이가 산 위에서 아직 떨고 있어. 미안하네.\""); toast("쪽지 옆에 산으로 가는 불문이 남아 있습니다"); _open_snow(area); area_entered.emit.call_deferred()
	elif o.k == "hooks5" or o.k == "ropes5":
		P.qf[o.k] = 1; Sfx.play("quest"); spawn_fx("sparkle", o.x, o.y, {"up":10.0}); if int(P.q.get("rope", 0)) == 0: P.q.rope = 1
		var both: bool = int(P.qf.get("hooks5", 0)) == 1 and int(P.qf.get("ropes5", 0)) == 1
		if both: P.q.rope = maxi(int(P.q.rope), 2)
		toast(("쇠갈고리를 찾았습니다" if o.k == "hooks5" else "굵은 밧줄을 찾았습니다") + (" · 다 모았습니다 · 바우네에게 돌아가세요" if both else " · 굵은 밧줄은 얼음 광산 2층에 있습니다" if o.k == "hooks5" else " · 쇠갈고리는 호수 밑 길 2층에 있습니다"))
	elif o.k in ["doll", "mitten", "namecup"]:
		P.qf[o.k] = 1; Sfx.play("quest"); spawn_fx("sparkle", o.x, o.y, {"up":10.0}); if int(P.q.get("yeoni", 0)) == 0: P.q.yeoni = 1
		var kl: Array = KEEP.values().filter(func(b): return int(P.qf.get(b[0], 0)) == 0)
		if kl.is_empty(): P.q.yeoni = maxi(int(P.q.yeoni), 2)
		toast({"doll": "인형 등에 서툰 칼자국으로 '연이'라고 새겨져 있습니다", "mitten": "벙어리장갑 한 짝입니다 · 아직 작습니다", "namecup": "컵 밑에 눈금이 있습니다 · 해마다 그은 키 눈금이 어느 해부터 그대로입니다"}[o.k] + (" · 남은 물건: " + ", ".join(kl.map(func(b): return b[2])) if kl.size() else " · 한결에게 보여 주세요"))
	elif o.k == "yeoni": _ending(o)
	elif o.k == "bellframe":
		o.used = false; var need := []
		for b in BELL.values(): if int(P.qf.get(b[0], 0)) == 0: need.append(b[1])
		if int(P.qf.get("ham", 0)) == 0: need.append("종 공이")
		if int(P.q.get("bell", 0)) == 0: P.q.bell = 1
		if not P.get("sandbox", false):
			if need.size(): toast("종틀이 비어 있습니다 · 모자란 것: " + ", ".join(need)); return
			if not int(P.get("cube", 0)): toast("종 조각을 녹여 붙일 녹임솥이 필요합니다"); return
		o.used = true; P.qf.bell = 1; P.q.bell = 3; Sfx.play("bell"); shake = 14; spawn_fx("runes_orange", o.x, o.y, {"dur":1.8}); burst(o.x, o.y, Color("#ffe0a0"), 50, 6)
		for mm in area.mons: if not mm.dead and Vector2(mm.x - o.x, mm.y - o.y).length() < 14 and mm.rank < 2: mm.flee = randf_range(2.0, 4.0)
		toast("\"아니.\" 종이 한마디를 합니다 · 사당 문이 열렸습니다")
		if int(P.q.get("gaon", 0)) == 0: P.q.gaon = 1
	elif o.k == "keystone":
		if not int(P.qf.get("staff", 0)) and not P.get("sandbox", false): o.used = false; toast("둥근 구멍에 끼울 열쇠대가 필요합니다 · 유리장이 하산이 만들 수 있습니다"); return
		P.qf.kopen = 1; Sfx.play("altar"); shake = 8; spawn_fx("runes_orange", o.x, o.y, {"dur":1.6}); _open_king(area); toast("벽 너머에서 물 넘기는 소리가 들립니다 · 잠긴 방이 열렸습니다")
	elif o.k == "hchest":
		Sfx.play("chest")
		if not int(P.get("cube", 0)):
			var cb := D.from_d2(DB.make_item("box", 1)); cb.d2.id = true; D.refresh_d2(cb)
			drop(o.x, o.y, {"kind":"item","it":cb}); toast("묵은 상자에서 녹임솥이 나왔습니다")
		for i in 2: drop(o.x, o.y, {"kind":"item","it":D.roll_item(L + 2, P.st.mf, 1)})
	elif o.k == "bportal":
		o.used = false
		if o.dest == "town":
			var tp2 := town_portal_pos(); travel(town_key(), "start"); enter(area, tp2.x, tp2.y + 1.3); Sfx.play("portal", -4); toast("불문을 지나 마을로")
		elif portal != null:
			var pa: Dictionary = portal.area
			if pa.is_empty(): return
			area = pa; enter(pa, portal.x, portal.y + .6); Sfx.play("portal", -4); toast("불문을 지나 " + D.jo(DB.area_name(zone_at_a(pa, portal.x, portal.y)), "로"))
	elif o.k == "lchest":
		if int(P.get("keys", 0)) <= 0: o.used = false; toast("잠겨 있습니다 · 열쇠가 필요합니다 (재지기·떠돌이 상인)"); return
		P.keys = int(P.keys) - 1; Sfx.play("chest")
		for i in D.RI(2, 4): drop(o.x, o.y, {"kind":"item","it":D.roll_item(L + 2, P.st.mf, 1 if i == 0 else 0)})
		drop(o.x, o.y, {"kind":"gold","amt":D.RI(10, 16*L+20)})
	elif o.k == "corpse":
		for cp in P.corpses.duplicate():
			if cp.id != o.cid: continue
			for sl in cp.eq:
				var it: Dictionary = cp.eq[sl]
				if not P.eq.has(sl): P.eq[sl] = it
				elif not place(P.inv, INV.x, INV.y, it): drop(o.x, o.y, {"kind":"item","it":it})
			for sl in cp.get("eq2", {}):
				if not P.has("eq2"): P.eq2 = {}
				if not P.eq2.has(sl): P.eq2[sl] = cp.eq2[sl]
				elif not place(P.inv, INV.x, INV.y, cp.eq2[sl]): drop(o.x, o.y, {"kind":"item","it":cp.eq2[sl]})
			P.corpses.erase(cp)
		recalc(); Sfx.play("equip"); toast("장비를 되찾았습니다")
	elif o.k == "well":
		P.life = P.st.maxLife; P.mana = P.st.maxMana; Sfx.play("drink"); spawn_fx("heal", 0, 0, {"follow":true,"sc":1.2}); toast("우물물을 마셨습니다 · 완전 회복")

## 원칙 성소 22종 효과 (지속형은 하나만 — 새 성소가 이전 것을 덮어씀)
func shrine_fx(o: Dictionary, L: int) -> void:
	var S := D.shrine(o.sk); var k: int = S.k
	Sfx.play("altar"); spawn_fx("runes_orange", o.x, o.y, {"dur":1.5,"sc":1.4})
	var st: Dictionary = P.st
	var aoe := func(r: float, dmg: float, col: Color):
		burst(o.x, o.y, col, 40, r); shake = maxf(shake, 5)
		for m in area.mons:
			if not m.dead and _d(m, {"x":o.x,"y":o.y}) < r:
				m.hp -= dmg; m.hitT = .15; m.aggro = true; float_txt(m.x, m.y-.6, str(roundi(dmg)), col)
				if m.hp <= 0: kill(m)
	match k:
		1: P.life = st.maxLife; P.mana = st.maxMana; spawn_fx("heal", 0, 0, {"follow":true})
		2: P.life = st.maxLife; spawn_fx("heal", 0, 0, {"follow":true})
		3: P.mana = st.maxMana; spawn_fx("sparkle", 0, 0, {"follow":true})
		4: P.life = st.maxLife; P.mana = 0.0; spawn_fx("heal", 0, 0, {"follow":true})
		5: P.mana = st.maxMana; P.life = maxf(1.0, P.life * .5); spawn_fx("sparkle", 0, 0, {"follow":true})
		16: pass
		17: open_portal(); toast(S.n + " · " + S.d); return
		18:
			var up := false
			for it in P.inv:
				if it.has("d2") and DB.is_type(it.d2.code, "gem"):
					var nx := str(DB.base(it.d2.code).get("BetterGem", ""))
					if nx != "" and nx != "non" and not DB.base(nx).is_empty():
						var n := D.from_d2(DB.make_item(nx, 1)); n.gx = it.gx; n.gy = it.gy; P.inv[P.inv.find(it)] = n
						toast(S.n + " · " + it.n + " → " + n.n); up = true; break
			if not up:
				var gm := D.from_d2(DB.make_item(D.pick(["gcv", "gcy", "gcb", "gcg", "gcr", "gcw", "skc"]), 1)); drop(o.x, o.y, {"kind":"item","it":gm})
				toast(S.n + " · " + gm.n)
			return
		19:
			aoe.call(4.0, 8.0 + L * 6.0, Color("#ff8a3a")); Sfx.play("boom", 3); spawn_fx("fireball", o.x, o.y, {"sc":2.0})
			if _d(pl, {"x":o.x,"y":o.y}) < 4.0: hurt(0, 5.0 + L * 3.0)
		20:
			var list := zone_mons(zone_at_a(area, o.x, o.y))
			if not list.is_empty(): spawn_group(area, list[randi() % list.size()], 1, Vector2(o.x + 3, o.y + 1), zone_at_a(area, o.x, o.y))
		21: aoe.call(5.0, 10.0 + L * 5.0, Color("#ffd27a")); Sfx.play("boom", 3); spawn_fx("blast", o.x, o.y, {"sc":2.0})
		22: aoe.call(5.0, 6.0 + L * 4.0, Color("#7ad04a")); Sfx.play("poison", 3); spawn_fx("dark_mist", o.x, o.y, {"sc":2.0})
		_: P.shr = {"k":k,"t":float(S.t),"n":S.n}; recalc()
	toast(S.n + " · " + S.d)

func interact() -> void:
	talk_q = []; _interact()
	if not talk_q.is_empty(): open_panel.emit("")
func _interact() -> void:
	var c = ctx_act
	if c == null: return
	match c.type:
		"loot": pick_up(c.l)
		"link":
			var why := link_lock(c.l)
			if why != "": toast(why); return
			travel(int(c.l.to), "link", int(area.floor))
		"obj": use_obj(c.o)
		"portal":
			var p = portal; portal = null; enter(p.area, p.x, p.y); toast("불문을 지나 돌아왔습니다")
		"npc":
			var k: String = c.n.k
			if k == "pig": open_panel.emit("pig"); return
			if c.n.get("home", 0) == 3:
				match k:
					"smith": P.life = P.st.maxLife; P.mana = P.st.maxMana; open_panel.emit("smith")
					"magic": claim_quests("magic3"); open_panel.emit("magic")
					"potion": claim_quests("potion3"); open_panel.emit("shop")
					"gambler": open_panel.emit("gamble")
					"captain": claim_quests("captain3"); open_panel.emit("merc")
					"chief": claim_quests("chief"); open_panel.emit("quest")
					"netgran": claim_quests("netgran"); open_panel.emit("quest")
					"ferry": travel(40, "start"); toast("배를 타고 모래항구 사하르로")
				return
			if c.n.get("home", 0) >= 4:
				claim_quests(k + str(c.n.home))
				match k:
					"smith": P.life = P.st.maxLife; P.mana = P.st.maxMana; open_panel.emit("smith")
					"magic": open_panel.emit("magic")
					"potion": open_panel.emit("shop")
					"gambler": open_panel.emit("gamble")
					"captain": open_panel.emit("merc")
					_:
						var sv := say_of(c.n) if talk_q.is_empty() else ""
						if sv != "": _say(sv)
						open_panel.emit("quest")
				return
			if c.n.get("act", 1) == 2:
				match k:
					"smith": P.life = P.st.maxLife; P.mana = P.st.maxMana; claim_quests("smith2"); open_panel.emit("smith")
					"magic": claim_quests("magic"); open_panel.emit("magic")
					"potion": open_panel.emit("shop")
					"gambler": open_panel.emit("gamble")
					"captain": open_panel.emit("merc")
					"dye": claim_quests("dye"); open_panel.emit("quest")
					"caravan": travel(0, "start"); P.act = 1; toast("상단을 타고 재 야영지로")
					"water": claim_quests("water"); open_panel.emit("quest")
					"ferry" when int(P.q.get("tombs", 0)) >= 3 or P.get("sandbox", false):
						if not P.wps.has(75): P.wps.append(75)
						travel(75, "start"); toast("배를 타고 젖은 나루로")
					"ferry": _say("바다 건너 젖은 나루로 가는 배요. 여기 일이 끝나면 태워 드리지."); open_panel.emit("")
					"elder":
						claim_quests("elder"); if talk_q.is_empty(): _say(say_of(c.n))
						var n2 := 0
						for it in P.inv + P.eq.values():
							if identify(it, true): n2 += 1
						if n2: toast(NPC2.elder + " · 아이템 %d개를 무료로 감정했습니다" % n2)
						open_panel.emit("sage")
				return
			if k == "healer" or k == "merchant":
				P.life = P.st.maxLife; P.mana = P.st.maxMana; pl.heal = null; claim_quests("healer"); open_panel.emit("shop")
			elif k == "gambler": open_panel.emit("gamble")
			elif k == "caravan":
				claim_quests("caravan")
				if (int(P.q.get("boss", 0)) >= 2 or P.get("sandbox", false)) and talk_q.is_empty():      # 고맙다는 말을 들은 다음, 한 번 더 말을 걸면 떠남
					P.act = 2
					if not P.wps.has(40): P.wps.append(40)
					travel(40, "start"); toast("소금 수레를 타고 모래항구 사하르로")
				elif talk_q.is_empty(): _say("고갯길이 아직 막혔소. 구휼원만 조용해지면 수레를 띄우지."); open_panel.emit("")
				else: open_panel.emit("")
			elif k == "stash": open_panel.emit("stash")
			elif k == "elder":
				claim_quests("elder"); if talk_q.is_empty(): _say(say_of(c.n))
				var n := 0
				for it in P.inv + P.eq.values():
					if identify(it, true): n += 1
				if n: toast(NPC_NAME.elder + " · 아이템 %d개를 무료로 감정했습니다" % n); Sfx.play("scroll")
				open_panel.emit("sage")
			elif k == "captain": claim_quests("captain"); open_panel.emit("merc")
			elif k == "smith": claim_quests("smith"); open_panel.emit("smith")
			elif k == "wp":
				var wid: int = c.n.get("wid", 1)
				if not P.wps.has(wid): P.wps.append(wid); toast("화로에 불을 붙였습니다 · 이제 여기로 올 수 있습니다")
				open_panel.emit("wp")

signal wp_menu
signal open_panel(k: String)

## 원칙: 들고 다닐 수 있는 금화 = 레벨 × 10000, 보관함 = 2,500,000 (원칙)
func gold_cap() -> int: return P.lvl * 10000
const STASH_GOLD := 2500000
func stash_gold(dep: bool) -> void:
	if not P.has("sgold"): P.sgold = 0
	if dep:
		var n: int = mini(int(P.gold), STASH_GOLD - int(P.sgold)); P.gold -= n; P.sgold = int(P.sgold) + n
	else:
		var n: int = mini(int(P.sgold), gold_cap() - int(P.gold)); P.sgold = int(P.sgold) - n; P.gold += n
	Sfx.play("coin")

func pick_up(l: Dictionary) -> void:
	if l.kind == "gold":
		var cap: int = gold_cap() - int(P.gold)
		if cap <= 0: toast("금화를 더 들 수 없습니다 (레벨 × 10000)"); return
		if l.amt > cap: l.amt -= cap; P.gold += cap; float_txt(l.x, l.y-.4, "+" + str(cap) + " 금화", Color("#cfa765")); Sfx.play("coin"); return
		P.gold += l.amt; float_txt(l.x, l.y-.4, "+" + str(l.amt) + " 금화", Color("#cfa765")); Sfx.play("coin")
	elif l.kind == "scroll":
		if not P.has("scr"): P.scr = {"tsc": 0, "isc": 0}
		if int(P.scr.get(l.sc, 0)) >= 50: toast("주문서는 50장까지"); return
		P.scr[l.sc] = int(P.scr.get(l.sc, 0)) + 1; Sfx.play("scroll")
		float_txt(l.x, l.y-.4, "감정 주문서" if l.sc == "isc" else "귀환 주문서", Color("#c8d4ff"))
	elif l.kind == "key":
		if int(P.get("keys", 0)) >= 12: toast("열쇠를 더 들 수 없습니다"); return
		P.keys = mini(12, int(P.get("keys", 0)) + int(l.amt)); Sfx.play("pick"); float_txt(l.x, l.y-.4, "열쇠", Color("#e8dcc0"))
	elif l.kind == "pot":
		_belt_make_room(l.code)
		if not get_pot(l.code): return
		Sfx.play("potion"); float_txt(l.x, l.y-.4, DB.base_name(l.code), loot_col(l))
	elif is_cube(l.it):
		P.cube = 1; Sfx.play("quest"); toast("녹임솥 획득 · 가방 위에 솥 탭이 생겼습니다")
	elif stack_kind(l.it) != "" and int(shared[stack_kind(l.it)].get(l.it.d2.code, 0)) < 99:
		var sk := stack_kind(l.it)                                   # 보석·룬은 재료 주머니(보관함 보석·룬 탭)로 바로
		shared[sk][l.it.d2.code] = int(shared[sk].get(l.it.d2.code, 0)) + 1
		Sfx.play("pick"); toast(l.it.n + " → 재료 주머니")
	else:
		if not place(P.inv, INV.x, INV.y, l.it): toast("가방이 가득 찼습니다"); return
		Sfx.play("pick")
		if l.it.r >= 2 or D.is_rune(l.it): toast(l.it.n + " 획득")
	area.loot.erase(l)
	if pl.goto != null and pl.goto.get("l") == l: pl.goto = null

func loot_name(l: Dictionary) -> String:
	match l.kind:
		"gold": return str(l.amt) + " 금화"
		"pot": return DB.base_name(l.code)
		"key": return "열쇠"
		"scroll": return "감정 주문서" if l.sc == "isc" else "귀환 주문서"
	return l.it.n
## 감정: 주문서 1장 (화로지기은 무료 — NPC 단계)
func identify(it: Dictionary, free := false) -> bool:
	if not it.has("d2") or it.d2.id: return false
	if not free:
		if int(P.get("scr", {}).get("isc", 0)) <= 0: toast("감정 주문서가 없습니다"); return false
		P.scr.isc = int(P.scr.isc) - 1
	it.d2.id = true; D.refresh_d2(it); recalc(); Sfx.play("scroll")
	return true

func D_plain(l: Dictionary) -> bool: return not D.is_rune(l.it) and D.rcls(l.it) == 0 and not l.it.get("quest", false) and not (l.it.has("d2") and int(l.it.d2.get("sock", 0)) > 0)
func loot_col(l: Dictionary) -> Color:
	if l.kind == "item":
		if D.is_rune(l.it): return Color("#ffa64a")
		if l.it.has("sk") and l.it.r == 0: return Color("#9a9a9a")
		return [Color("#e6dfd2"), Color("#6f86ff"), Color("#f2e34c"), Color("#c7b377"), Color("#3ce03c")][D.rcls(l.it)]
	if l.kind == "pot": return Color("#7f95ff") if str(l.code).begins_with("mp") else (Color("#c890ff") if str(l.code).begins_with("rv") else Color("#e2554a"))
	return Color("#cfa765") if l.kind == "gold" else Color("#c8d4ff")

# ================= update =================
var hitstop := 0.0
func tick(dt: float) -> void:
	var left := minf(dt, .25)
	while left > .0001:
		var st := minf(left, .04); left -= st; update(st)
func update(dt: float) -> void:
	if not running or area.is_empty(): return
	if paused: return
	if hitstop > 0:          # 타격 정지(히트 스톱): 맞는 순간 아주 짧게 멈춰 손맛을 준다
		hitstop -= dt; return
	time += dt
	if in_town(): _update_npcs(dt)
	var A := area; var st: Dictionary = P.st
	if pl.dead: up_parts(dt); return
	P.mana = minf(st.maxMana, P.mana + st.maxMana/45.0*dt*(4.8 if shr(13) else 1.0))
	if P.has("shr") and P.shr != null and P.shr.t > 0:
		P.shr.t -= dt
		if P.shr.t <= 0: recalc()
	P.life = minf(st.maxLife, P.life + st.regen*dt)
	var au := merc_aura()
	if au.k == "낫게 하는 등불":      # 기도 오라: 나와 용병의 생명력 회복 (원칙 근사 2+레벨/2초)
		P.life = minf(st.maxLife, P.life + (2.0 + au.lv) * .5 * dt); merc.hp = minf(merc.maxhp, merc.hp + (2.0 + au.lv) * .5 * dt)
	if pl.heal:
		P.life = minf(st.maxLife, P.life + pl.heal.rate*dt); pl.heal.t -= dt
		if pl.heal.t <= 0: pl.heal = null
	if pl.mheal:
		P.mana = minf(st.maxMana, P.mana + pl.mheal.rate*dt); pl.mheal.t -= dt
		if pl.mheal.t <= 0: pl.mheal = null
	var bchg := false
	for k in pl.buffs.keys():
		pl.buffs[k].t -= dt
		if pl.buffs[k].t <= 0:
			pl.buffs.erase(k); bchg = true
			if k == "bo": P.life = minf(P.life, P.st.maxLife)
	if bchg: recalc()
	# 지구력: 달리면 소모(RunDrain), 멈추거나 걸으면 회복. 마을에서는 소모 없음
	var moving := Vector2(inp.jx, inp.jy).length() > .15 or pl.chase != null or pl.goto != null
	# 바닥나면 지침 상태: 30% 찰 때까지 걸음. (예전엔 0이 되자마자 조금 차서 매 순간 뛰다 걷다 했음)
	if in_town() or P.sta >= st.maxSta * .3: pl.tired = false
	if P.sta <= 0 and not in_town(): pl.tired = true
	var tired: bool = pl.get("tired", false)
	var no_foe: bool = not area.mons.any(func(m): return not m.dead and absf(m.x - pl.x) < 13 and absf(m.y - pl.y) < 13)
	var running_now: bool = moving and not tired and not in_town() and not P.get("walkmode", false)
	if no_foe and running_now: P.sta = minf(float(st.maxSta), P.sta + (1.0 + st.maxSta * .02) * dt)      # 적이 없으면 뛰어도 지치지 않음 (먼 길이 지루하지 않게)
	elif running_now and not shr(14) and not has_buff("stapot"): P.sta = maxf(0.0, P.sta - float(DB.char_row(P.cls).get("RunDrain", 20)) * 25.0 / 256.0 * dt)
	elif not moving or tired or in_town(): P.sta = minf(float(st.maxSta), P.sta + (1.0 + st.maxSta * .02) * dt)
	if A.has("wards"):
		for w in A.wards: w.t -= dt
		A.wards = A.wards.filter(func(w): return w.t > 0)
	for k in ["actT","swing","castA","spin","hitT","blockT"]: pl[k] -= dt
	if pl.get("stag", 0.0) > 0: pl.stag -= dt
	# input: screen-space stick → world (iso) direction
	var mx: float = inp.jx; var my: float = inp.jy
	var ml := Vector2(mx, my).length()
	if ml > 0:
		var wx := (mx/D.IW + my/D.IH)/2; var wy := (my/D.IH - mx/D.IW)/2; var wl := Vector2(wx, wy).length()
		mx = wx/wl*ml; my = wy/wl*ml
	var mag := Vector2(mx, my).length()
	cast_prog = -1.0
	if pl.cast != null:
		if mag > .2: pl.cast = null
		else:
			pl.cast.t -= dt; cast_prog = 1 - pl.cast.t/pl.cast.dur
			if pl.cast.t <= 0:
				pl.cast = null; open_portal(); return
	# 원칙: 달리기 9 / 걷기 6 야드/초, 이동 속도% 는 걷기 기준으로 더함
	var base_spd: float = (D.SPD if not P.get("walkmode", false) else D.SPD * 6.0 / 9.0)
	var speed: float = (base_spd + D.SPD * 6.0 / 9.0 * st.fr / 100.0) * (.55 if tired else 1.0) * (.5 if has_buff("chill") else 1.0) * (float(test.spd) if P.get("sandbox", false) else 1.0)
	if pl.get("ww") != null:
		_ww_step(dt)
	elif pl.leap != null:
		var L: Dictionary = pl.leap; L.t += dt; var k := minf(1, L.t/L.dur)
		pl.x = L.sx + (L.tx-L.sx)*k; pl.y = L.sy + (L.ty-L.sy)*k
		if k >= 1: pl.leap = null; land_leap(L)
	elif pl.actT > 0 or pl.get("stag", 0.0) > 0:
		pass      # 원칙: 공격·피격 동작 중에는 제자리 (이동 공격은 돌진류 스킬만)
	elif mag > .15:
		pl.chase = null; pl.goto = null
		var n := minf(1, mag); var ux := mx/mag; var uy := my/mag
		var sp := speed * (.6 if n < .5 else 1.0) * dt
		try_move(pl, ux*sp, uy*sp); pl.fx = ux; pl.fy = uy; pl.walk += sp*3; pl.mvT = time
		if A.th == "field" and randf() < dt*6:
			parts.append({"x":pl.x+D.R(-.15,.15),"y":pl.y+D.R(-.15,.15),"vx":D.R(-.3,.3),"vy":D.R(-.3,.3),"t":0.0,"life":.5,"col":Color(150/255.0,135/255.0,110/255.0,.6),"sz":3.0})
	elif pl.chase != null:
		var m: Dictionary = pl.chase
		if m.dead: pl.chase = null
		else:
			var d := _d(m, pl)
			if d > reach(m):
				if d > 10: pl.chase = null
				else:
					face(m); var sp := speed*dt; try_move(pl, pl.fx*sp, pl.fy*sp); pl.walk += sp*3; pl.mvT = time
			elif pl.actT <= 0:
				var k = pl.chaseAct; pl.chase = null
				do_act(k, m)
	elif pl.goto != null:
		var g: Dictionary = pl.goto; var d := Vector2(g.x-pl.x, g.y-pl.y).length()
		if d < .6:
			if g.has("l") and A.loot.has(g.l): pick_up(g.l)
			pl.goto = null
		else:
			var ux: float = (g.x-pl.x)/d; var uy: float = (g.y-pl.y)/d; var sp := speed*dt; var ox: float = pl.x; var oy: float = pl.y
			try_move(pl, ux*sp, uy*sp); pl.fx = ux; pl.fy = uy; pl.walk += sp*3; pl.mvT = time
			if Vector2(pl.x-ox, pl.y-oy).length() < sp*.2: pl.goto = null
	if time - pl.mvT < .05 and pl.leap == null: Sfx.steps(pl.walk, A.th != "field")
	_up_hit(dt)
	if inp.atk: act("atk")
	_update_mons(A, dt)
	up_merc(dt)
	# projectiles
	for p in A.proj:
		if p.get("wait", 0.0) > 0: p.wait -= dt; continue      # 화살·투창은 손을 떠나는 순간부터 날아감
		p.x += p.vx*dt; p.y += p.vy*dt; p.life -= dt
		if p.has("age"): p.age += dt
		if tile_at(p.x, p.y) == 0:
			p.life = 0
			if p.kind == "fire" or p.kind == "water": Sfx.at("boom" if p.kind == "fire" else "water", p.x, p.y, -6); burst(p.x, p.y, Color("#ff8a3c" if p.kind == "fire" else "#7fd6e8"), 6, 2)
			continue
		if p.get("own") == "pl":
			for m in A.mons:
				if not m.dead and Vector2(p.x-m.x, p.y-m.y).length() < p.r + m.r: p.life = 0; strike(m, 1, p.get("o", {})); break
			continue
		if p.get("own") == "merc":
			for m in A.mons:
				if not m.dead and Vector2(p.x-m.x, p.y-m.y).length() < p.r + m.r: p.life = 0; merc_hit(m, p.get("sk", false)); break
			continue
		if not merc.is_empty() and not merc.dead and Vector2(p.x-merc.x, p.y-merc.y).length() < p.r + merc.r:
			p.life = 0
			if p.kind == "fire": merc_hurt(p.src, 0, D.R(p.d[0], p.d[1]))
			else: merc_hurt(p.src, D.R(p.d[0], p.d[1]), 0)
			continue
		if p.kind == "fire" and randf() < .5:
			parts.append({"x":p.x,"y":p.y,"vx":D.R(-.5,.5),"vy":D.R(-.5,.5),"t":0.0,"life":.3,"col":Color("#ffb867"),"sz":2.5})
		if Vector2(p.x-pl.x, p.y-pl.y).length() < p.r + pl.r and pl.leap == null:
			p.life = 0
			if p.kind == "fire": hurt(0, D.R(p.d[0], p.d[1])); Sfx.play("boom"); burst(pl.x, pl.y, Color("#ff8a3c"), 10, 2.5)
			elif p.kind == "water": hurt(D.R(p.d[0], p.d[1]) * (1 - P.st.res.c / 100.0), 0); add_buff("chill", 1.5); Sfx.play("water"); burst(pl.x, pl.y, Color("#7fd6e8"), 10, 2.5)      # 찬물: 추위 저항으로 막음
			elif p.kind == "voice": hurt(D.R(p.d[0], p.d[1]) * (1 - P.st.res.l / 100.0), 0); burst(pl.x, pl.y, Color("#e8c8ff"), 10, 2.5)      # 목소리: 번개 저항으로 막음
			else: mon_attack(p.src, p.d)
	A.proj = A.proj.filter(func(p): return p.life > 0)
	# auto pickup gold/potions
	for l in A.loot.duplicate():
		if l.kind != "item" and Vector2(l.x-pl.x, l.y-pl.y).length() < .7 and not (l.kind == "pot" and not pot_auto(l.code)) and not (l.kind == "gold" and P.gold >= gold_cap()):
			pick_up(l)
	up_parts(dt)
	cam += (Vector2(pl.x, pl.y) - cam) * minf(1, dt*8)
	var ti = int(floor(pl.y))*A.map.W + int(floor(pl.x))
	if ti != pl.ptile:
		pl.ptile = ti
		var R2 := 9; var px := int(floor(pl.x)); var py := int(floor(pl.y))
		for y in range(py-R2, py+R2+1):
			for x in range(px-R2, px+R2+1):
				if x >= 0 and y >= 0 and x < A.map.W and y < A.map.H and (x-px)*(x-px)+(y-py)*(y-py) <= R2*R2: A.exp[y*A.map.W+x] = 1
	if target != null:
		if target.dead: target_t = minf(target_t, 1)
		target_t -= dt
		if target_t <= 0: target = null
	_update_ctx(A)
	var zn := zone_now()
	if zn != last_zone:
		if last_zone != -1 and zn > 0: toast(DB.area_name(zn))
		last_zone = zn
		if zn == 83 and int(P.q.get("hands", 0)) == 0: P.q.hands = 1
		if zn in [44, 45] and int(P.q.get("sun", 0)) == 0: P.q.sun = 1; shake = 5; toast("해가 꺼졌습니다 · 북쪽 비늘 골짜기에서 누군가 밤을 빌었습니다"); Sfx.play("quest")
	save_t += dt
	if save_t > 30: save_t = 0; save_game()

func _update_mons(A: Dictionary, dt: float) -> void:
	# 오픈맵: 플레이어 근처(약 70야드) 몬스터만 움직인다
	var act: Array = []
	for m in A.mons:
		if absf(m.x - pl.x) < 36 and absf(m.y - pl.y) < 36: act.append(m)
		elif m.dead: m.deadT += dt
	var n_eng := 0
	for m in act:
		if not m.dead and m.aggro and m.t.kind == "melee" and _d(m, pl) < m.r + pl.r + .65: n_eng += 1
	for m in act:
		if m.dead: m.deadT += dt; continue
		m.hitT -= dt; m.atkT -= dt; m.swing -= dt
		if m.has("bleed"):
			m.bleed.t -= dt; m.hp -= m.bleed.dps * dt
			if randf() < dt * 3: burst(m.x, m.y - .2, Color("#8a1f22"), 2, 1.5)
			if m.bleed.t <= 0: m.erase("bleed")
			if m.hp <= 0: kill(m); continue
		if m.has("spd0"):
			m.chillT -= dt
			if m.chillT <= 0: m.spd = m.spd0; m.erase("spd0")
		var d := _d(m, pl)
		# 상태이상: 기절 / 공포(울부짖음·공포의 토템) / 전투의 외침 / 도발
		if m.has("bcry"):
			m.bcry.t -= dt
			if m.bcry.t <= 0: m.erase("bcry")
		if m.has("taunt"):
			m.taunt.t -= dt
			if m.taunt.t <= 0: m.erase("taunt")
		if m.get("stun", 0.0) > 0:
			m.stun -= dt; continue
		if m.get("stag", 0.0) > 0:
			m.stag -= dt; continue
		if A.has("wards") and m.rank < 3:
			for w in A.wards:
				if Vector2(m.x - w.x, m.y - w.y).length() < w.r: m.flee = maxf(m.get("flee", 0.0), .5)
		if m.get("flee", 0.0) > 0:
			m.flee -= dt
			var fd := maxf(d, .01)
			var fsp: float = m.spd * dt
			try_move(m, (m.x - pl.x) / fd * fsp, (m.y - pl.y) / fd * fsp); m.walk += dt * m.spd * 3; m.mvT = time
			m.fx = (m.x - pl.x) / fd; m.fy = (m.y - pl.y) / fd
			continue
		if not m.aggro and d < (10.0 if m.rank == 3 else 8.0):
			m.aggro = true; m.atkT = maxf(m.atkT, .6)
			if m.rank == 3 or k_boss(m): Sfx.at("boss", m.x, m.y, 2, Sfx.mon(m)[2])
			elif randf() < .4 and Sfx.mon(m)[0] != "swing" and Sfx.mon(m)[0] != "": Sfx.at(Sfx.mon(m)[0], m.x, m.y, -5, Sfx.mon(m)[2])
			for o in A.mons:
				if o.gid == m.gid and _d(o, m) < 4.5: o.aggro = true
		if not m.aggro:
			if randf() < dt*.3:
				var a := randf()*TAU; m.wx = cos(a); m.wy = sin(a); m.wt = D.R(.4, 1.2)
			if m.wt > 0:
				m.wt -= dt; try_move(m, m.wx*m.spd*.35*dt, m.wy*m.spd*.35*dt); m.walk += dt*3; m.mvT = time
			continue
		var tm: bool = not merc.is_empty() and not merc.dead and _d(m, merc) < d - .3
		var T: Dictionary = merc if tm else pl
		var d2: float = _d(m, merc) if tm else d
		var ux: float = (T.x-m.x)/(d2 if d2 > 0 else 1.0); var uy: float = (T.y-m.y)/(d2 if d2 > 0 else 1.0)
		m.fx = ux; m.fy = uy
		var k: String = m.t.kind; var mv := 0
		if m.pend > 0:                                            # 타격 순간(원칙 액션 프레임)에 맞거나 쏨
			m.pend -= dt
			if m.pend <= 0: _mon_hit(m, T, tm, d2, ux, uy)
		if k == "melee" or k == "boss":
			if d2 > m.r + T.r + .42:           # 도트 몸집만큼 떨어져 서서 때림 (겹쳐 보이지 않게)
				if not tm and k == "melee" and n_eng >= 6 and d < 2.4: m.walk += dt
				else: mv = 1
			elif m.atkT <= 0 and m.swing <= 0:
				# 원칙 AI: 생각할 때마다 pa% 로 공격, 아니면 dl 만큼 쉼. 공격1/공격2 는 w1% 로 고름
				if randf() * 100 < m.tm.pa: _mon_swing(m, "a1" if randf() * 100 < m.tm.w1 or not m.tm.has("a2") else "a2", "mel", tm)
				else: m.atkT = m.tm.dl / m.asp
			if m.tm.has("r") and m.tm.r.has("hurt") and m.hp < m.maxhp * m.tm.r.hurt / 100.0 and m.atkT <= 0 and m.swing <= 0 and d2 < m.tm.r.far:
				if randf() * 100 < m.tm.r.p: _mon_swing(m, m.tm.r.a, "shot", tm)
				else: m.atkT = m.tm.dl / m.asp
			if m.get("id", "") == "nuri":                            # 산파 누리: 싸우는 동안 잠든 사람들을 셋까지 일으킴
				m.bossT -= dt
				if m.bossT <= 0 and m.swing <= 0:
					m.bossT = D.R(5, 7)
					if A.mons.filter(func(o): return not o.dead and o.get("mom", -1) == m.uid).size() < 3:
						var z := spawn_d2(A, "sleeper2", 0, m.x + ux * .9, m.y + uy * .9, m.gid, zone_now()); z.mom = m.uid; z.again = true; z.aggro = true; spawn_fx("dark_mist", z.x, z.y, {"sc":.8}); Sfx.at("undead_a", z.x, z.y, -2)
			if m.get("id", "") == "garam":                           # 가람: 땅을 내리쳐 돌을 여덟 쪽으로 튀김
				m.bossT -= dt
				if m.bossT <= 0 and m.swing <= 0 and d2 < 7.0:
					m.bossT = D.R(4, 6); shake = maxf(shake, 7); Sfx.at("boom", m.x, m.y, 0, .7); burst(m.x, m.y, Color("#a8a49c"), 30, 5)
					for i in 8: var a := i / 8.0 * TAU + .2; A.proj.append({"x":m.x,"y":m.y,"vx":cos(a)*4.6,"vy":sin(a)*4.6,"r":.18,"life":1.5,"kind":"rock","d":[m.d[0]*.6, m.d[1]*.6],"src":m})
			if str(m.get("id", "")).begins_with("vilemother"):      # 재개 어미: 싸우는 동안 재개를 셋까지 부름 (경험·물건 없음)
				m.bossT -= dt
				if m.bossT <= 0 and m.swing <= 0:
					m.bossT = D.R(5, 8); var mine: int = A.mons.filter(func(o): return not o.dead and o.get("mom", -1) == m.uid).size()
					if mine < 3:
						var z := spawn_d2(A, "vilechild" + str(m.id).right(1), 0, m.x + ux * .9, m.y + uy * .9, m.gid, zone_now()); z.mom = m.uid; z.again = true; z.aggro = true; spawn_fx("dark_mist", z.x, z.y, {"sc":.8}); Sfx.at("beast_a", z.x, z.y, -2)
			if k == "boss":
				if m.get("id", "") == "maw":                       # 사하르 왕: 멀어지면 배를 앞세워 달려듦
					m.rushT = m.get("rushT", 3.0) - dt
					if m.rushT <= 0 and d2 > 2.6 and d2 < 9.0 and m.swing <= 0: m.rushT = D.R(4.5, 6.5); m.rush = .7; Sfx.at("boss", m.x, m.y, 0, .85)
					if m.get("rush", 0.0) > 0:
						m.rush -= dt; try_move(m, ux * 8.5 * dt, uy * 8.5 * dt); m.mvT = time; m.walk += dt * 8
						if randf() < .5: parts.append({"x":m.x,"y":m.y,"vx":D.R(-1,1),"vy":D.R(-1,1),"t":0.0,"life":.5,"col":Color("#7fd6e8"),"sz":3.0})
				if m.get("id", "") == "gaon":                      # 가온: 떨어져 있으면 목소리를 세 갈래로, 지치면 신도를 부름
					m.volT = m.get("volT", 1.5) - dt
					if m.volT <= 0 and d2 > 2.2 and d2 < 10.0 and m.swing <= 0: m.volT = D.R(1.7, 2.4); _mon_swing(m, "a1", "voice", tm)
					for th_ in [66, 33]:
						if m.hp < m.maxhp * th_ / 100.0 and not m.has("call%d" % th_):
							m["call%d" % th_] = true; shake = 6; toast("\"너희는 나를 믿느냐.\"")
							for i in 3: var ang := i * TAU / 3 + 1.0; for mm in spawn_group(area, "zealot3", 0, Vector2(m.x + cos(ang) * 5, m.y + sin(ang) * 5), 102, 1.5): mm.aggro = true
				if m.get("id", "") == "mujin":                     # 무진: 멀면 불덩이 세 갈래, 지치면 재가 된 병사들을 일으킴. 아플수록 불고리가 잦아짐
					m.volT = m.get("volT", 1.5) - dt
					if m.volT <= 0 and d2 > 2.4 and d2 < 10.0 and m.swing <= 0: m.volT = D.R(2.0, 2.8); _mon_swing(m, "a1", "flame", tm)
					for th_ in [66, 33]:
						if m.hp < m.maxhp * th_ / 100.0 and not m.has("call%d" % th_):
							m["call%d" % th_] = true; shake = 8; toast("\"덮어 주어라. 다들 떨고 있다.\"" if th_ == 66 else "\"왜… 아무도 대답이 없느냐.\"")
							for i in 3: var ang := i * TAU / 3 + .6; for mm in spawn_group(area, "doomknight3", 0, Vector2(m.x + cos(ang) * 5, m.y + sin(ang) * 5), 162, 1.5).slice(0, 1): mm.aggro = true; mm.again = true; spawn_fx("dark_mist", mm.x, mm.y, {"sc":1.0})
					if m.hp < m.maxhp * .33: m.bossT -= dt * .6
				if m.get("id", "") == "oven":                      # 오벤: 불씨를 던지다가, 지칠수록 불이 식어 찬 서리를 뿜음. 반쯤 지치면 등불들을 부름
					m.volT = m.get("volT", 1.5) - dt; var tired: bool = m.hp < m.maxhp * .5
					if m.volT <= 0 and d2 > 2.4 and d2 < 10.0 and m.swing <= 0: m.volT = D.R(1.8, 2.5); _mon_swing(m, "a1", "frost" if tired and randf() < .6 else "flame", tm)
					for th_ in [75, 50, 25]:
						if m.hp < m.maxhp * th_ / 100.0 and not m.has("call%d" % th_):
							m["call%d" % th_] = true; shake = 8; toast({75: "\"한 줌만 더. 한 줌만 더 있으면 애가 안 떨어.\"", 50: "\"자네 불씨도 주게. 제발.\"", 25: "\"…연아, 아직 춥니?\""}[th_])
							for i in 2: var ang := i * PI + .6; for mm in spawn_group(area, "wisp3", 0, Vector2(m.x + cos(ang) * 5, m.y + sin(ang) * 5), 192, 1.5).slice(0, 1): mm.aggro = true; mm.again = true; spawn_fx("dark_mist", mm.x, mm.y, {"sc":1.0})
				m.bossT -= dt
				if m.bossT <= 0:
					m.bossT = D.R(4, 6); shake = maxf(shake, 5); Sfx.at({"maw": "water", "gaon": "voice"}.get(m.get("id", ""), "boom"), m.x, m.y)
					for i in 10:
						var a := i/10.0*TAU
						A.proj.append({"x":m.x,"y":m.y,"vx":cos(a)*4.5,"vy":sin(a)*4.5,"r":.22,"life":3.0,"kind":{"maw": "water", "gaon": "voice", "oven": "water" if m.hp < m.maxhp * .5 and i % 2 else "fire"}.get(m.get("id", ""), "fire"),"d":[m.d[0]*.7, m.d[1]*.7],"src":m})
		else:
			# 원거리: 사거리·물러나는 거리·쏠 확률·쉬는 시간 모두 원칙 값
			var rt: Dictionary = m.tm.get("r", {"a":"a1","p":60,"far":6.0,"near":2.5,"v":5.5,"life":1.6})
			if d2 > rt.far: mv = 1
			elif d2 < rt.near: mv = -1 if m.get("away", false) else 0
			if m.atkT <= 0 and m.swing <= 0:
				m.away = randf() * 100 < rt.get("away", 100)
				if d2 < rt.far + .8:
					if randf() * 100 < rt.p: _mon_swing(m, rt.a, "shot", tm)
					elif k == "spitter" and d2 < m.r + T.r + .5: _mon_swing(m, "a1", "mel", tm)
					else: m.atkT = m.tm.dl / m.asp
			# 재꼬마 주술사: 쓰러진 재꼬마을 되살림 (원칙 Resurrect)
			if str(m.get("id", "")).begins_with("cindershaman"):
				m.bossT -= dt
				if m.bossT <= 0 and m.swing <= 0:
					m.bossT = maxf(2.0, (m.tm.cast[0] + m.tm.dl) * 100.0 / maxf(20, m.tm.res[0]))
					for o in A.mons:
						if o.dead and o.deadT < 60 and _d(o, m) < 7 and str(o.get("id", "")).begins_with("cinder") and not str(o.id).begins_with("cindershaman"):
							o.dead = false; o.again = true; o.hp = o.maxhp; o.deadT = 0.0; o.aggro = true; o.flee = 0.0; Sfx.at("cast", m.x, m.y, -2)
							spawn_fx("heal", o.x, o.y, {"sc":.8}); m.swing = m.tm.cast[0]; m.swMax = m.swing; m.atkT = m.swing
							break
			# 피의 까마귀: 주변에 좀비를 불러냄
			if m.get("id", "") == "crowbride":
				m.bossT -= dt
				if m.bossT <= 0:
					m.bossT = D.R(6, 9)
					for i in 2:
						var z := spawn_d2(A, "zombie1", 0, m.x + D.R(-2, 2), m.y + D.R(-2, 2), m.gid, 17)
						z.aggro = true; Sfx.at("undead_a", z.x, z.y, -2); spawn_fx("dark_mist", z.x, z.y, {"sc":.8})
		if m.swing > 0 and not m.get("mvatk", false): mv = 0      # 공격 동작 중 정지 (원칙)
		if mv == 1 and k != "boss" and m.rank != 3:               # 다가가기: ap% 로 걷고, 아니면 dl 만큼 머뭇거림
			m.apT = m.get("apT", 0.0) - dt
			if m.apT <= 0:
				m.apGo = not m.get("apGo", true) or randf() * 100 < m.tm.ap; m.apT = 1.0 if m.apGo else m.tm.dl
				m.runs = randf() * 100 < m.tm.get("runp", 0)
			if not m.apGo: mv = 0
		if mv != 0:
			var ms2: float = m.spd * (m.rr if m.get("runs", false) or d2 < m.tm.get("runin", 0.0) else 1.0)
			var go := Vector2(ux * mv, uy * mv); var o0 := Vector2(m.x, m.y)
			if m.get("detT", 0.0) > 0: m.detT -= dt; go = _flow_dir(m) if mv == 1 and not tm else Vector2.ZERO         # 막히면 담·묘비를 돌아서 다가옴
			if go == Vector2.ZERO: go = Vector2(ux * mv, uy * mv).rotated(float(m.get("side", 0)) * 1.4 if m.get("detT", 0.0) > 0 else 0.0)
			try_move(m, go.x*ms2*dt, go.y*ms2*dt); m.walk += dt*ms2*3; m.mvT = time
			if Vector2(m.x, m.y).distance_to(o0) < ms2 * dt * .45:
				var sd: int = m.get("side", 0)
				if sd == 0 or m.get("detT", 0.0) > 0: sd = -sd if sd != 0 else (1 if randf() < .5 else -1)
				var q := Vector2(ux * mv, uy * mv).rotated(sd * 1.4) * .5
				if not free_at(m.x + q.x, m.y + q.y, m.r): sd = -sd
				m.side = sd; m.detT = randf_range(1.0, 1.6)
	# separation
	var ms: Array = act
	for i in ms.size():
		var a: Dictionary = ms[i]
		if a.dead or not a.aggro: continue
		for j in range(i+1, ms.size()):
			var b: Dictionary = ms[j]
			if b.dead: continue
			var dx: float = b.x-a.x; var dy: float = b.y-a.y; var dd := Vector2(dx, dy).length(); var mn: float = a.r + b.r + .2
			if dd < mn and dd > .001:
				var p := (mn-dd)/2/dd; try_move(a, -dx*p, -dy*p); try_move(b, dx*p, dy*p)
		var dx: float = pl.x-a.x; var dy: float = pl.y-a.y; var dd := Vector2(dx, dy).length(); var mn: float = a.r + pl.r + .28
		if dd < mn and dd > .001:
			var p := (mn-dd)/dd; try_move(a, -dx*p, -dy*p)
	A.mons = A.mons.filter(func(m): return not m.dead or m.deadT < 120)   # 원칙처럼 시체가 남음 (시체 스킬용)

## 공격 동작 시작: 길이와 타격 순간은 원칙 동작 프레임 그대로
func k_boss(m: Dictionary) -> bool: return m.t.kind == "boss"
func _mon_swing(m: Dictionary, an: String, how: String, tm: bool) -> void:
	var t: Array = m.tm.get(an, m.tm.get("a1", [.6, .3]))
	m.swing = t[0] / m.asp; m.swMax = m.swing; m.pend = maxf(.04, t[1] / m.asp); m.hitF = clampf(t[1] / t[0], .1, .9)
	m.atkT = m.swing + m.tm.dl / m.asp; m.how = how; m.an = an; Sfx.mon_atk(m, how)
func _mon_hit(m: Dictionary, T: Dictionary, tm: bool, d2: float, ux: float, uy: float) -> void:
	m.pend = 0.0
	var dr: Array = m.d2 if m.an == "a2" and m.d2[1] > 0 else m.d
	if m.how == "mel":
		if d2 > m.r + T.r + 1.0: return                       # 휘두르는 사이 벗어나면 안 맞음
		if tm: merc_hurt(m, D.R(dr[0], dr[1]), D.R(dr[0], dr[1])*.6 if m.fire and m.t.kind != "caster" else 0.0)
		else: mon_attack(m, dr)
		return
	if m.how == "flame":
		for sa in [-.3, 0.0, .3]: area.proj.append({"x":m.x,"y":m.y-.1,"vx":(ux*cos(sa) - uy*sin(sa))*5.6,"vy":(ux*sin(sa) + uy*cos(sa))*5.6,"r":.28,"life":2.4,"kind":"fire","d":[m.d[0]*.7, m.d[1]*.7],"src":m})
		return
	if m.how == "frost":                                     # 오벤의 식은 불: 다섯 갈래 서리
		for sa in [-.5, -.25, 0.0, .25, .5]: area.proj.append({"x":m.x,"y":m.y-.1,"vx":(ux*cos(sa) - uy*sin(sa))*5.0,"vy":(ux*sin(sa) + uy*cos(sa))*5.0,"r":.22,"life":2.4,"kind":"water","d":[m.d[0]*.55, m.d[1]*.55],"src":m})
		return
	if m.how == "voice":
		for sa in [-.28, 0.0, .28]: area.proj.append({"x":m.x,"y":m.y-.1,"vx":(ux*cos(sa) - uy*sin(sa))*6.4,"vy":(ux*sin(sa) + uy*cos(sa))*6.4,"r":.24,"life":2.2,"kind":"voice","d":[m.d[0]*.75, m.d[1]*.75],"src":m})
		return
	var rt: Dictionary = m.tm.get("r", {"v":5.5,"life":1.6}); var fire: bool = m.t.kind == "caster"
	if rt.has("d"): dr = [float(rt.d[0]) * m.dmx, float(rt.d[1]) * m.dmx]
	elif rt.has("el"):
		var db: float = float(DB.row("monlvl", "Level", m.lvl).get("L-DM" + DB.DIFF_SUF[clampi(int(P.get("diff", 0)), 0, 2)], 2)) / 100.0 * m.dmx
		dr = [rt.el[0] * db, rt.el[1] * db]
	for sa in ([0.0, -.25, .25] if m.get("multishot", 0) else [0.0]):
		var cx := cos(sa); var sx := sin(sa)
		area.proj.append({"x":m.x,"y":m.y-.1,"vx":(ux*cx - uy*sx)*rt.v,"vy":(ux*sx + uy*cx)*rt.v,"r":.2 if fire else .1,"life":rt.life,"kind":("water" if str(m.get("id", "")).left(4) in ["wisp", "icew"] or str(m.get("id", "")).begins_with("skmage_cold") else "voice" if m.get("id", "") == "haesol" else "fire") if fire or str(m.get("id", "")).begins_with("iceworm") else "arrow","d":dr,"src":m})

func _update_ctx(A: Dictionary) -> void:
	var c = null
	var pp := Vector2(pl.x, pl.y)
	var nd := 2.4
	for n in A.npcs:
		var dn := pp.distance_to(Vector2(n.x, n.y)) + (.8 if n.k == "pig" else 0.0)      # 가장 가까운 사람. 졸졸 따라온 돼지는 사람보다 뒤로
		if n.n != "" and dn < nd:
			nd = dn
			var lab: String = n.n
			if n.k == "wp": lab = "화로" if P.wps.has(n.get("wid", 1)) else "꺼진 화로에 불 붙이기"
			c = {"type":"npc","n":n,"label":lab}
	if c == null:                                # 문·상자·물건은 가장 가까운 것
		var bd := 9.0
		for l in A.map.get("links", []):
			var d := pp.distance_to(Vector2(l.x, l.y))
			if d < (2.2 if l.get("portal", false) else 1.7) and d < bd:
				bd = d; c = {"type":"link","l":l,"label":("붉은 불문 · " if l.get("portal", false) else "") + D.jo(DB.area_name(int(l.get("z", l.to))), "로")}
		for o in A.objs:
			if o.used: continue
			var d := pp.distance_to(Vector2(o.x, o.y))
			if d < 1.9 and d < bd:
				bd = d; var lab: String
				if o.k == "shrine": var S := D.shrine(o.sk); lab = S.n + " · " + S.d
				elif o.k == "bportal": lab = "불문 · " + ("마을로" if o.dest == "town" else (D.jo(DB.area_name(zone_at_a(portal.area, portal.x, portal.y)), "로") if portal != null else "닫힘"))
				else: lab = D.OBJ_LABEL[o.k]
				c = {"type":"obj","o":o,"label":lab}
		for l in A.loot:
			if l.kind != "item" and l.kind != "pot": continue
			var d := pp.distance_to(Vector2(l.x, l.y))
			if d < 2.2 and d < bd and not (l.kind == "pot" and pot_auto(l.code)): bd = d; c = {"type":"loot","l":l,"label":"줍기 · " + loot_name(l)}
	ctx_act = c

## 공격 버튼이 지금 할 일: 둘레에 적이 있으면 늘 공격(null), 없으면 앞에 있는 사람·상자·물건·문
func atk_ctx():
	if ctx_act == null or area.is_empty() or pl.dead or time - float(pl.get("atkAt", -9.0)) < .7: return null
	for m in area.mons:
		if m.dead: continue
		var d := _d(m, pl)
		if d < 7.0 or (d < 9.0 and m.get("aggro", false)): return null
	return ctx_act

func up_parts(dt: float) -> void:
	for f in fx: f.t += dt * f.spd
	fx = fx.filter(func(f): return f.t < f.dur)
	shake = maxf(0, shake - dt*18)
	for p in parts:
		p.t += dt; p.x += p.vx*dt; p.y += p.vy*dt; p.vx *= .92; p.vy *= .92
	parts = parts.filter(func(p): return p.t < p.life)
	for f in floats: f.t += dt
	floats = floats.filter(func(f): return f.t < 1)


# ================= equipment rules (D2) =================
## 착용 비교: 대략적인 점수(무기 = 평균 피해, 방어구 = 방어 + 생명·저항 약간)
func item_score(it: Dictionary) -> float:
	if not it.has("d2"): return 0.0
	var d: Dictionary = it.d2
	var b := DB.base(d.code)
	if b.is_empty(): return 0.0
	var m: Dictionary = it.get("m", {})
	var extra := float(m.get("life", 0)) * .5 + float(m.get("fres", 0) + m.get("cres", 0) + m.get("lres", 0) + m.get("pres", 0)) * .3 + float(m.get("str", 0) + m.get("dex", 0) + m.get("vit", 0)) * .5
	if d.has("def"): return (float(d.def) + float(m.get("adef", 0))) * (1 + float(m.get("edef", 0)) / 100.0) + extra
	if b.has("mindam") or b.has("2handmindam"):
		var lo := float(b.get("mindam", b.get("2handmindam", 0))); var hi := float(b.get("maxdam", b.get("2handmaxdam", 0)))
		return ((lo + hi) * .5 * (1 + float(m.get("ed", 0)) / 100.0) + float(m.get("maxd", 0)) * .5) * (1 + float(m.get("ias", 0)) / 200.0) + extra
	return extra
func better_than_eq(it: Dictionary) -> bool:
	var B: Dictionary = D.BASES.get(it.get("b", ""), {})
	if not B.has("slot") or not it.has("d2"): return false
	var sl: String = B.slot
	if sl in ["ring", "amulet"] or not can_equip(it): return false
	var cur = P.eq.get(sl)
	if cur == null: return true
	return item_score(it) > item_score(cur) * 1.05 + .5

## ================= 쇠 먹는 돼지 =================
## 장비를 먹이면 자라고(새끼 → 쇠등 돼지 → 쇠털 멧돼지), 배가 차면 물건을 뱉는다.
## 다 자라면 1막 마을 울타리 밑에 굴을 파서 숨은 곳(쇠 무덤, 39)이 열린다. 저장은 P.pig 하나라 난이도·막이 바뀌어도 이어짐
const PIG_UP := [30, 100]          # 자라는 데 필요한 쇠
const PIG_FULL := 14               # 이만큼 먹을 때마다 하나 뱉음
const PIG_NAME := ["새끼 돼지", "쇠등 돼지", "쇠털 멧돼지"]
func pig() -> Dictionary:
	if not P.has("pig"): P.pig = {"fed": 0, "belly": 0, "open": false}
	return P.pig
func pig_stage() -> int: var f := int(pig().fed); return 0 if f < PIG_UP[0] else (1 if f < PIG_UP[1] else 2)
func pig_eats(it: Dictionary) -> bool:
	if not it.has("d2") or is_charm(it) or is_pot(it.d2.code): return false
	return DB.base_kind(it.d2.code) in ["w", "a"] or DB.is_type(it.d2.code, "ring") or DB.is_type(it.d2.code, "amul")
func pig_value(it: Dictionary) -> int: return 2 + int(DB.base(it.d2.code).get("level", 1)) / 8 + [0, 2, 5, 10][clampi(int(it.r), 0, 3)]
func _pig_npc(a: Dictionary, c: Vector2) -> void:
	var p := c + Vector2(3, 5); var st0 = a.map.get("start", c)
	for k in 60:
		var q := c + Vector2(randf_range(-6, 6), randf_range(-6, 6))
		if q.distance_to(c) > 3.5 and q.distance_to(st0) > 4.0 and free_at_a(a, q.x, q.y, .5) and a.npcs.all(func(n): return Vector2(n.x, n.y).distance_to(q) > 2.2): p = q; break
	a.npcs.append({"k": "pig", "n": "쇠 먹는 돼지", "x": p.x, "y": p.y, "act": 1, "fx": 1.0, "fy": 0.0})
func _update_pig(n: Dictionary, dt: float) -> void:
	if not n.has("hx"): n.hx = n.x; n.hy = n.y; n.tx = n.x; n.ty = n.y; n.wait = randf_range(1, 4)
	if n.has("eatT") and time - n.eatT < .9: return
	var dp := Vector2(pl.x - n.x, pl.y - n.y); var dl := dp.length(); var sp := 1.1
	if int(pig().fed) > 0 and dl > 2.6 and dl < 13.0:         # 한 번 얻어먹으면 졸졸 따라옴
		if dl > 3.4 or n.get("chase", false): n.chase = true; n.tx = pl.x; n.ty = pl.y; sp = 3.4
	elif dl < 2.6 and n.get("chase", false): n.chase = false; n.tx = n.x; n.ty = n.y; n.hx = n.x; n.hy = n.y; n.fx = dp.x; n.fy = dp.y; n.wait = randf_range(2, 5)
	if dl < 1.7: n.fx = dp.x; n.fy = dp.y; return
	var to := Vector2(n.tx - n.x, n.ty - n.y)
	if to.length() < .1:
		n.wait -= dt
		if n.wait <= 0:
			var q := Vector2(n.hx, n.hy) + Vector2.from_angle(randf() * TAU) * randf_range(1, 5)
			if free_at(q.x, q.y, .45) and _npc_clear(n, q.x, q.y): n.tx = q.x; n.ty = q.y
			n.wait = randf_range(1.5, 6)
		return
	var st := to.normalized() * minf(to.length(), sp * dt); var ox: float = n.x; var oy: float = n.y
	if free_at(n.x + st.x, n.y, .4) and _npc_clear(n, n.x + st.x, n.y): n.x += st.x
	if free_at(n.x, n.y + st.y, .4) and _npc_clear(n, n.x, n.y + st.y): n.y += st.y
	if Vector2(n.x - ox, n.y - oy).length() < sp * dt * .2:
		if not n.get("chase", false): n.tx = n.x; n.ty = n.y
		return
	n.fx = to.x; n.fy = to.y; n.mvT = time
## 먹이기: 뱉은 물건 이름들을 돌려줌
func pig_feed(list: Array) -> Array:
	var g := pig(); var before := pig_stage(); var got := []; var n = null
	for q in area.npcs: if q.k == "pig": n = q
	for it in list:
		if not pig_eats(it): continue
		var v := pig_value(it); P.inv.erase(it); g.fed = int(g.fed) + v; g.belly = int(g.belly) + v
	while int(g.belly) >= PIG_FULL: g.belly = int(g.belly) - PIG_FULL; got.append(_pig_gift(n))
	if n != null: n.eatT = time; burst(n.x, n.y, Color("#c88a5a"), 10, 2.0)
	Sfx.play("pig")
	if pig_stage() > before:
		Sfx.play("quest"); toast(["", "돼지 등에 쇠가 돋았습니다", "돼지가 온몸에 쇠를 둘렀습니다"][pig_stage()])
		if n != null: burst(n.x, n.y, Color("#ffb867"), 40, 4.0)
	if pig_stage() == 2 and not bool(g.open):
		g.open = true; toast("돼지가 야영지 울타리 밑에 큰 굴을 팠습니다")
		if areas.has(0) or area.floor == 0:
			var t := get_area(0); _open_burrow(t)
			if area == t: area_entered.emit()
	return got
func _pig_gift(n) -> String:
	var L: int = P.lvl; var d := int(P.get("diff", 0)); var r := randf(); var x: float = n.x if n != null else pl.x; var y: float = n.y if n != null else pl.y
	if r < .15: var amt := randi_range(30, 60) * L; drop(x, y, {"kind": "gold", "amt": amt}); return "금화"
	var it: Dictionary
	if r < .60: it = D.d2_item("g" + ["c", "f", "s", "l"][clampi(L / 14 + d, 0, 3)] + D.pick(["v", "y", "b", "g", "r", "w"]), L)
	elif r < .80: var mx := clampi(L / 5 + d * 5, 2, 24); it = D.mk_rune(mini(randi() % (mx + 1), randi() % (mx + 1)))
	else: it = D.roll_item(L + 2, 40.0, 1)
	drop(x, y, {"kind": "item", "it": it}); return str(it.n) if it.has("n") else "물건"
## 울타리 안쪽 빈 땅에 굴 (숨은 곳으로 가는 문)
func _open_burrow(a: Dictionary) -> void:
	if a.map.links.any(func(l): return l.to == 39): return
	var F := TOWN_FIRE; var best := F + Vector2(-9, 9); var bs := -1e9
	for y in range(-15, 16):
		for x in range(-15, 13):
			var q := Vector2(floorf(F.x) + x + .5, floorf(F.y) + y + .5); var ok := true
			for yy in range(-3, 3): for xx in range(-2, 3): if tile_at_a(a, q.x + xx, q.y + yy) == 0: ok = false
			if not ok or a.npcs.any(func(n): return n.k != "pig" and Vector2(n.x, n.y).distance_to(q) < 5.0): continue
			var sc := q.distance_to(F) - (6.0 if y > 11 or x > 9 else 0.0)      # 모닥불에서 멀고, 앞쪽 울타리에 안 가리는 곳
			if sc > bs: bs = sc; best = q
	for c in [Vector2(-1, -1), Vector2(0, -1), Vector2(-1, -2), Vector2(0, -2)]: var p: Vector2 = best + c; a.map.t[int(p.y) * a.map.W + int(p.x)] = 0
	a.objs.append({"k": "burrow", "x": best.x, "y": best.y - .4, "used": true})
	a.map.links.append({"x": best.x, "y": best.y + .3, "to": 39, "z": 39}); a.map.burrow = best

## 마을 NPC: 자기 자리 근처를 천천히 오가다가, 플레이어가 다가오면 멈춰서 바라봄 (원칙)
const WALKERS := ["rope", "watch", "chief", "netgran", "healer", "smith", "gambler", "captain", "caravan", "elder", "magic", "potion", "dye", "water"]
## 보관함·모닥불·웨이포인트·다른 사람을 뚫고 지나가지 않게
func _npc_clear(n: Dictionary, x: float, y: float) -> bool:
	for o in area.npcs:
		if o != n and Vector2(o.x - x, o.y - y).length() < (1.5 if o.k == "wp" else 1.15): return false
	return true
func _update_npcs(dt: float) -> void:
	for n in area.npcs:
		if n.k == "pig": _update_pig(n, dt); continue
		if not str(n.k) in WALKERS: continue
		if not n.has("hx"): n.hx = n.x; n.hy = n.y; n.tx = n.x; n.ty = n.y; n.wait = randf_range(1, 5); n.fx = n.get("fx", 0.0); n.fy = n.get("fy", 1.0)
		var dp := Vector2(pl.x - n.x, pl.y - n.y)
		if dp.length() < 3.2:
			n.fx = dp.x; n.fy = dp.y; continue
		var to := Vector2(n.tx - n.x, n.ty - n.y)
		if to.length() < .08:
			n.wait -= dt
			if n.wait <= 0:
				var a := randf() * TAU; var r := randf_range(.6, 2.6)
				var tx: float = n.hx + cos(a) * r; var ty: float = n.hy + sin(a) * r
				if free_at(tx, ty, .3) and _npc_clear(n, tx, ty): n.tx = tx; n.ty = ty
				n.wait = randf_range(3, 8)
			continue
		var st := minf(to.length(), .9 * dt)
		var nx: float = n.x + to.x / to.length() * st; var ny: float = n.y + to.y / to.length() * st
		if not free_at(nx, ny, .3) or (not _npc_clear(n, nx, ny) and _npc_clear(n, n.x, n.y)): n.tx = n.x; n.ty = n.y; continue
		n.x = nx; n.y = ny; n.fx = to.x; n.fy = to.y; n.mvT = time

func can_equip(it: Dictionary) -> bool:
	var b: Dictionary = D.BASES[it.b]
	if it.has("d2") and not it.d2.id and it.d2.q in ["magic", "rare", "set", "unique"]: return P.lvl >= it.req and P.st.str >= b.str and P.st.dex >= b.get("dex", 0)
	if b.has("code"):
		for t in DB.types_of(b.code):
			var ic := DB.row("itemtypes", "Code", t)
			if ic.has("Class") and ic.Class != P.get("cls", "bar"): return false
	return P.lvl >= it.req and P.st.str >= b.str and P.st.dex >= b.get("dex", 0)

func equip(it: Dictionary) -> void:
	var b: Dictionary = D.BASES[it.b]
	if not can_equip(it): toast("요구 조건이 부족합니다"); return
	var slot: String = b.slot
	if slot == "ring": slot = "ring1" if not P.eq.has("ring1") else ("ring2" if not P.eq.has("ring2") else "ring1")
	P.inv.erase(it)
	var back := []
	if P.eq.has(slot): back.append(P.eq[slot])
	# 원칙: 양손 무기는 방패와 같이 못 들지만 활 + 화살통은 함께
	if b.has("two") and P.eq.has("shield") and not (b.has("ranged") and D.BASES[P.eq.shield.b].has("quiver")): back.append(P.eq.shield)
	if slot == "shield" and P.eq.has("weapon") and D.BASES[P.eq.weapon.b].has("two") and not (b.has("quiver") and D.BASES[P.eq.weapon.b].has("ranged")): back.append(P.eq.weapon)
	var tmp: Array = P.inv.duplicate()
	for o in back:
		if not place(tmp, INV.x, INV.y, o):
			P.inv.append(it); toast("가방에 자리가 없습니다"); return
	P.inv = tmp
	for o in back:
		for s in P.eq.keys():
			if P.eq[s] == o: P.eq.erase(s)
	P.eq[slot] = it
	recalc(); Sfx.play("equip")

func unequip(slot: String) -> void:
	var it: Dictionary = P.eq[slot]
	if not place(P.inv, INV.x, INV.y, it): toast("가방에 자리가 없습니다"); return
	P.eq.erase(slot); recalc()

## 원칙 내구력: 무기는 타격 시, 방어구는 맞을 때 가끔 1씩 닳음. 0 이 되면 효과 없음 → 대장장이 수리
func wear(it: Dictionary) -> void:
	if not it.has("d2") or not it.d2.has("dur") or int(it.d2.dur[0]) <= 0: return
	it.d2.dur[0] = int(it.d2.dur[0]) - 1
	if it.d2.dur[0] == 0: toast(it.n + " 부서짐 · 땜장이에게 수리하세요"); recalc()
	elif it.d2.dur[0] == 10: toast(it.n + " 내구력이 얼마 남지 않았습니다")
func repair_cost(it: Dictionary) -> int:
	if not it.has("d2") or not it.d2.has("dur"): return 0
	var miss: int = int(it.d2.dur[1]) - int(it.d2.dur[0])
	if miss <= 0: return 0
	return maxi(1, int(item_val(it) * 4 * miss / float(maxi(1, int(it.d2.dur[1]))) / 2.0) + 1)
func repair_all_cost() -> int:
	var t := 0
	for s in P.eq: t += repair_cost(P.eq[s])
	for it in P.inv: t += repair_cost(it)
	return t
func repair_all() -> void:
	var c := repair_all_cost()
	if c == 0: toast("수리할 장비가 없습니다"); return
	if P.gold < c: toast("금화가 부족합니다"); return
	P.gold -= c
	for it in P.eq.values() + P.inv:
		if it.has("d2") and it.d2.has("dur"): it.d2.dur[0] = it.d2.dur[1]
	recalc(); Sfx.play("anvil"); toast("모두 수리했습니다 · %d 금화" % c)

## 원칙 상점 가격: 베이스 cost × 품질 + 접사 비용(magicprefix/suffix의 multiply/1024 · add), 내구도 반영.
## 미감정 아이템은 베이스 값으로만 친다. 판매가 = 구매가의 1/4
func buy_val(it: Dictionary) -> int:
	if not it.has("d2"): return item_val(it) * 3
	var d: Dictionary = it.d2
	var c := float(DB.base(d.code).get("cost", 10))
	var p: float = c * {"low": .5, "normal": 1.0, "superior": 1.5, "magic": 1.0, "rare": 1.5, "set": 3.0, "unique": 4.0}.get(d.q, 1.0)
	if d.get("id", true):
		var names := []
		if d.has("pre"): names.append(["magicprefix", d.pre])
		if d.has("suf"): names.append(["magicsuffix", d.suf])
		for a in d.get("affixes", []):
			var r := DB.row("magicprefix", "Name", a)
			names.append(["magicprefix" if r.size() else "magicsuffix", a])
		for nm in names:
			var r := DB.row(nm[0], "Name", nm[1])
			p += c * float(r.get("multiply", 0)) / 1024.0 + float(r.get("add", 0))
		if d.q in ["set", "unique"]: p += c * 2.0
		p += int(d.get("sock", 0)) * c * .1
	if d.has("dur") and int(d.dur[1]) > 0: p *= .5 + .5 * float(d.dur[0]) / float(d.dur[1])
	if d.has("qty") and DB.base(d.code).get("stackable", 0): p = maxf(p, c)
	return maxi(1, int(p))

func item_val(it: Dictionary) -> int:
	if it.has("d2"): return maxi(1, int(buy_val(it) / 4.0))
	if it.b == "rune": return roundi(15 * pow(it.rn + 1, 1.6))
	var b: Dictionary = D.BASES[it.b]
	return roundi((8 + it.il*3) * [1,3,6,12][it.r] + b.get("max", 0)*3 + it.get("def", 0)*2)

func _rune_fx(i: int, it: Dictionary) -> Dictionary: return D.RUNES[i].w if D.BASES[it.b].slot == "weapon" else D.RUNES[i].a
func _add_m(it: Dictionary, m: Dictionary, sg: int) -> void:
	for k in m:
		it.m[k] = it.m.get(k, 0) + sg * m[k]
		if it.m[k] == 0: it.m.erase(k)

## 원칙 소켓: 룬·보석·주얼 효과(gems.txt), 노말 아이템 + 룬 순서가 맞으면 룬워드(runes.txt)
func insert_sock(sock: Dictionary, it: Dictionary) -> void:
	P.inv.erase(sock)
	if not it.has("sockprops"): it.sockprops = []
	if not it.has("socks"): it.socks = []
	it.socks.append(sock.d2.code)
	it.so.append(it.socks.size() - 1)
	it.sockprops.append_array(D.sock_props(sock, it))
	if it.socks.size() == it.sk and it.d2.q in ["normal", "superior"]:
		var rw := _find_runeword(it)
		if not rw.is_empty():
			it.rw = rw.Name
			for i in range(1, 8):
				if rw.has("T1Code%d" % i): it.sockprops.append_array(DB.roll_prop(str(rw["T1Code%d" % i]), rw.get("T1Param%d" % i), rw.get("T1Min%d" % i), rw.get("T1Max%d" % i)))
			toast("룬 새김 완성 · " + DB.nm("runeword", rw.Name)); Sfx.play("anvil"); Sfx.play("altar", -3)
	D.refresh_d2(it)
	var rq := 1
	for c in it.socks: rq = maxi(rq, int(DB.base(c).get("levelreq", 1)))
	it.req = maxi(it.req, rq)
	Sfx.play("equip"); recalc()

func _find_runeword(it: Dictionary) -> Dictionary:
	var ty := DB.types_of(it.d2.code)
	for rw in DB.tab("runes"):
		if not rw.get("complete", 0): continue
		var rs := []
		for i in range(1, 7):
			if rw.has("Rune%d" % i): rs.append(str(rw["Rune%d" % i]))
		if rs != it.socks: continue
		for i in range(1, 7):
			if rw.has("itype%d" % i) and ty.has(rw["itype%d" % i]): return rw
	return {}

func insert_rune(rune: Dictionary, it: Dictionary) -> void:
	if rune.has("d2") or it.has("d2"):
		if rune.has("d2") and it.has("d2"): insert_sock(rune, it)
		else: toast("이 장비에는 넣을 수 없습니다")
		return
	P.inv.erase(rune); it.so.append(rune.rn); _add_m(it, _rune_fx(rune.rn, it), 1); it.req = maxi(it.req, D.RUNES[rune.rn].lv)
	if it.r == 0 and it.so.size() == it.sk:
		var g: String = D.SG[D.BASES[it.b].slot]
		for w in RWD:
			if w.sl == g and w.r.size() == it.sk and w.r == it.so:
				it.rw = w.n; it.n = w.n; _add_m(it, w.m, 1); toast("룬 새김 완성 · " + w.n); Sfx.play("anvil"); Sfx.play("altar", -3); break
	Sfx.play("equip"); recalc()

func strip_runes(it: Dictionary) -> void:
	if it.has("rw"):
		for w in RWD:
			if w.n == it.rw: _add_m(it, w.m, -1)
		it.erase("rw"); it.n = D.BASES[it.b].n
	for i in it.so: _add_m(it, _rune_fx(i, it), -1)
	it.so = []; it.req = 1; recalc()

const RWD := [
	{"n":"첫 불씨","r":[1,0],"sl":"W","m":{"ed":40,"fdmg":12,"ar":60}},
	{"n":"돌방패","r":[3,0],"sl":"S","m":{"edef":60,"blk":10,"life":20}},
	{"n":"바람길","r":[2,4],"sl":"W","m":{"ias":30,"fr":15,"dex":5}},
	{"n":"수호의 맹세","r":[0,3,5],"sl":"A","m":{"edef":60,"allres":15,"life":30}},
	{"n":"사냥꾼의 눈","r":[5,9],"sl":"H","m":{"ar":100,"mf":30,"dex":6}},
	{"n":"피의 계약","r":[8,6,7],"sl":"W","m":{"ed":110,"leech":10,"ias":25,"str":10}},
	{"n":"별빛 장막","r":[9,5,10],"sl":"A","m":{"allres":30,"mf":40,"edef":80}},
	{"n":"왕의 귀환","r":[10,11,6,0],"sl":"W","m":{"ed":180,"allskill":2,"ias":30,"life":50}},
]

## ===== 원칙 녹임솥: cubemain.txt 조합법 그대로 해석 =====
## 입력 "종류코드,조건,qty=N" (조건: low nor hiq mag rar set uni crf sock nos eth noe bas exc eli)
## 출력 "useitem"(그 아이템을 고침) / "usetype"(같은 베이스 새로) / 아이템 코드 + mag·rar·crf·nor·sock=N·exc·eli·rep·uns 등
func _cube_spec(v) -> Dictionary:
	var t := str(v).strip_edges().trim_prefix("\"").trim_suffix("\"")
	var parts := t.split(",")
	var o := {"base": parts[0], "f": {}, "qty": 1}
	for i in range(1, parts.size()):
		var kv := parts[i].split("=")
		if kv[0] == "qty": o.qty = int(kv[1])
		else: o.f[kv[0]] = kv[1] if kv.size() > 1 else true
	return o
func _cube_match(it: Dictionary, sp: Dictionary) -> bool:
	if not it.has("d2"): return false
	var d: Dictionary = it.d2; var c: String = d.code
	var b: String = sp.base
	if b != "any" and b != c and not DB.is_type(c, b): return false
	var f: Dictionary = sp.f
	var qm := {"low": "low", "nor": "normal", "hiq": "superior", "mag": "magic", "rar": "rare", "set": "set", "uni": "unique"}
	for k in qm:
		if f.has(k) and d.q != qm[k]: return false
	if f.has("crf") and not d.get("crafted", false): return false
	if f.has("sock") and not it.has("sk"): return false
	if f.has("nos") and it.has("sk"): return false
	if f.has("eth") and not d.get("eth", false): return false
	if f.has("noe") and d.get("eth", false): return false
	var tier := DB.tier(c)
	if f.has("bas") and tier != 0: return false
	if f.has("exc") and tier != 1: return false
	if f.has("eli") and tier != 2: return false
	return true
var _cube_rows: Array = []
func cube_d2(sel: Array, box: Array, bw: int, bh: int) -> bool:
	if _cube_rows.is_empty():
		for r in DB.tab("cubemain"):
			if not int(r.get("enabled", 0)): continue
			var outs := str(r.get("output", "")).strip_edges().trim_prefix("\"").split(",")[0]
			if outs.ends_with("Portal") or outs.begins_with("Crafted ") or outs in ["hst", "qf2"]: continue
			var ins := []
			for k in 7:
				var v = r.get("input %d" % (k + 1))
				if v != null and str(v) != "": ins.append(_cube_spec(v))
			_cube_rows.append({"r": r, "ins": ins})
	var d2s: Array = sel.filter(func(i): return i.has("d2"))
	if d2s.size() != sel.size() or d2s.is_empty(): return false
	for row in _cube_rows:
		var need := 0
		for sp in row.ins: need += int(sp.qty)
		if need != sel.size(): continue
		var used := {}; var first = null; var ok := true
		for sp in row.ins:
			for q in int(sp.qty):
				var hit = null
				for it in sel:
					if not used.has(it.id) and _cube_match(it, sp): hit = it; break
				if hit == null: ok = false; break
				used[hit.id] = true
				if first == null: first = hit
			if not ok: break
		if not ok: continue
		return _cube_make(row.r, first, sel, box, bw, bh)
	return false
func _cube_make(r: Dictionary, first: Dictionary, sel: Array, box: Array, bw: int, bh: int) -> bool:
	var o := _cube_spec(r.output)
	var f: Dictionary = o.f
	var ilvl := int(r.get("lvl", 0) if r.get("lvl") != null else 0) + int(P.lvl * int(r.get("plvl", 0) if r.get("plvl") != null else 0) / 100) + int(int(first.d2.ilvl) * int(r.get("ilvl", 0) if r.get("ilvl") != null else 0) / 100)
	if ilvl <= 0: ilvl = int(first.d2.ilvl)
	var mods := []
	var socks := 0
	for k in range(1, 6):
		var mc = r.get("mod %d" % k)
		if mc == null: continue
		if str(mc) == "sock": socks += randi_range(int(r.get("mod %d min" % k, 1)), int(r.get("mod %d max" % k, 1))); continue
		mods.append_array(DB.roll_prop(str(mc), r.get("mod %d param" % k), r.get("mod %d min" % k), r.get("mod %d max" % k)))
	var res: Dictionary
	if o.base == "useitem":
		res = first
		for it in sel:
			if it != first: box.erase(it)
		var d: Dictionary = res.d2
		if f.has("exc") or f.has("eli"):
			var nb: String = str(DB.base(d.code).get("ubercode" if f.has("exc") else "ultracode", d.code))
			if not DB.base(nb).is_empty(): d.code = nb; res.b = D.d2key(nb)
		if f.has("rep") and d.has("dur"): d.dur[0] = d.dur[1]
		if f.has("qty") or str(r.output).contains("qty="): d.qty = int(DB.base(d.code).get("maxstack", d.get("qty", 1)))
		if f.has("uns") and res.has("socks"): strip_runes(res)
		if f.has("sock"): socks += int(f.sock)
		d.props.append_array(mods)
		if socks > 0:
			var mx: int = int(DB.base(d.code).get("gemsockets", 2))
			res.sk = mini(int(res.get("sk", 0)) + socks, maxi(1, mx))
			if not res.has("so"): res.so = []
		D.refresh_d2(res)
		toast(res.n + " · 솥에서 녹여 냈습니다"); Sfx.play("anvil"); recalc(); return true
	var code: String = first.d2.code if o.base == "usetype" else str(o.base)
	if DB.base(code).is_empty(): return false
	var q := {"mag": "Magic", "rar": "Rare", "crf": "Rare"}
	var qm := {}
	for k in q:
		if f.has(k): qm[q[k]] = 1024
	var d2: Dictionary
	if f.has("nor") or qm.is_empty() and DB.base_kind(code) != "m":
		d2 = {"code": code, "ilvl": ilvl, "q": "normal", "props": [], "id": true, "sock": 0, "eth": false}; d2 = DB._finish(d2)
	elif f.has("mag"):
		d2 = {"code": code, "ilvl": ilvl, "q": "magic", "props": [], "id": true, "sock": 0, "eth": false}; DB._make_magic(d2); d2 = DB._finish(d2)
	elif f.has("rar") or f.has("crf"):
		d2 = {"code": code, "ilvl": ilvl, "q": "rare", "props": [], "id": true, "sock": 0, "eth": false}; DB._make_rare(d2); d2 = DB._finish(d2)
		if f.has("crf"):          # 제작: 무작위 옵션 1~4개 + 고정 옵션
			d2.crafted = true
			while d2.props.size() > 4: d2.props.pop_back()
	else: d2 = DB.make_item(code, ilvl, 0, {}, P.lvl)
	d2.id = true; d2.props.append_array(mods)
	var n := D.from_d2(d2)
	if socks > 0: n.sk = mini(socks, maxi(1, int(DB.base(code).get("gemsockets", 2)))); n.so = []
	for it in sel: box.erase(it)
	if not place(box, bw, bh, n) and not place(P.inv, INV.x, INV.y, n): drop(pl.x, pl.y, {"kind":"item","it":n})
	toast(n.n + " · 솥에서 녹여 냈습니다"); Sfx.play("anvil")
	return true

func cube(sel: Array, box: Array = [], bw := 0, bh := 0) -> void:
	if bw == 0: box = P.inv; bw = INV.x; bh = INV.y
	if cube_d2(sel, box, bw, bh): return
	# 원칙 녹임솥 기본 조합: 같은 룬 3개 → 다음 룬 (엘~암), 같은 보석 3개 → 한 단계 위 보석
	var d2s: Array = sel.filter(func(i): return i.has("d2"))
	if d2s.size() == 3 and d2s.size() == sel.size() and d2s.all(func(i): return i.d2.code == d2s[0].d2.code):
		var c: String = d2s[0].d2.code
		var nxt := ""
		if DB.is_type(c, "rune"):
			var n := int(c.substr(1))
			if n < 11: nxt = "r%02d" % (n + 1)      # 1.10 기준 3:1 은 앰(11)까지, 이후는 보석이 필요
		else: nxt = str(DB.base(c).get("BetterGem", ""))
		if nxt != "" and nxt != "non" and not DB.base(nxt).is_empty():
			for x in d2s: box.erase(x)
			var it := D.from_d2(DB.make_item(nxt, 1)); place(box, bw, bh, it); toast(it.n + " 완성"); Sfx.play("anvil"); return
	var runes := sel.filter(func(i): return i.b == "rune"); var its := sel.filter(func(i): return i.b != "rune")
	if its.is_empty() and runes.size() == 3 and runes.all(func(r): return r.rn == runes[0].rn):
		if runes[0].rn >= D.RUNES.size() - 1: toast("가장 높은 룬입니다"); return
		for x in runes: box.erase(x)
		var n := D.mk_rune(runes[0].rn + 1); place(box, bw, bh, n); toast(n.n + " 완성"); Sfx.play("anvil"); return
	if its.size() == 1:
		var it: Dictionary = its[0]
		if it.r == 1 and not it.has("sk") and runes.size() == 3:
			for x in runes: box.erase(x)
			box.erase(it); var n := D.mk_item(it.b, 1, it.il); n.erase("sk"); n.erase("so"); place(box, bw, bh, n)
			toast(D.jo(n.n, "로") + " 바뀌었습니다"); Sfx.play("anvil"); return
		if it.r == 0 and not it.has("sk") and D.BASES[it.b].has("slot") and D.SOCKETABLE.has(D.BASES[it.b].slot) and runes.size() == 2:
			for x in runes: box.erase(x)
			it.sk = D.RI(1, mini(D.BASES[it.b].w * D.BASES[it.b].h, 4)); it.so = []; toast("홈 " + str(it.sk) + "개를 뚫었습니다"); Sfx.play("anvil"); return
		if it.has("so") and not it.so.is_empty() and runes.size() == 1 and runes[0].rn == 0:
			for x in runes: box.erase(x)
			strip_runes(it); toast("박힌 룬을 제거했습니다"); Sfx.play("equip"); return
	toast("맞는 조합법이 없습니다")

# ================= town services =================
const STA := Vector2i(10, 6)
var stock: Array = []            # 대장장이(찰시 역할)
var stocks := {"shop": [], "smith": [], "gamble": []}
var trade := {}                          # 상인별 {w: 무기, a: 방어구, m: 기타}
const VTAB := Vector2i(10, 10)
func vtab_of(it: Dictionary) -> String:
	if not it.has("d2"): return "m"
	var k := DB.base_kind(it.d2.code)
	return "w" if k == "w" else ("a" if k == "a" else "m")
func vendor_tabs(k: String) -> Dictionary:
	if trade.is_empty() or not trade.has(k): refresh_stock()
	return trade[k]
## 원칙: 상인에게 판 물건은 그 상인 진열대에 올라가 다시 살 수 있음 (마을을 나갔다 오면 사라짐)
func sell_to(k: String, it: Dictionary) -> void:
	P.gold += item_val(it); P.inv.erase(it); Sfx.play("coin")
	if it.has("d2"): it.d2.id = true      # 원칙: 상인에게 판 물건은 감정되어 되사기 목록에 오른다
	if not trade.has(k): return
	var tk := vtab_of(it); it.vtab = tk; it.sold = true
	place(trade[k][tk], VTAB.x, VTAB.y, it)
## 원칙 상점: 마을에 돌아올 때마다 새로 진열. 상인별 품목은 weapons/armor/misc.txt 의 상인 열 그대로
func refresh_stock() -> void:
	var L: int = P.lvl
	trade = {}
	for k in VENDOR:
		var tabs := {"w": [], "a": [], "m": []}
		var its: Array = DB.vendor_stock(VENDOR[k], L).map(func(d): return D.from_d2(d))
		# 원칙 상점 창: 무기·방어구·기타 탭 (각 10×10), 큰 물건부터 채움
		its.sort_custom(func(a, b): return D.BASES[a.b].w * D.BASES[a.b].h > D.BASES[b.b].w * D.BASES[b.b].h)
		for it in its:
			var tk := vtab_of(it); it.vtab = tk
			place(tabs[tk], VTAB.x, VTAB.y, it)
		trade[k] = tabs
	stocks.shop = trade.shop.w; stocks.smith = trade.smith.w
	stock = stocks.smith
	var g := []
	for c in DB.gamble_list(L):
		var b := DB.base(c)
		var it := D.from_d2({"code": c, "ilvl": L, "q": "normal", "props": [], "id": true, "sock": 0, "eth": false})
		it.gamble = DB.gamble_price(c, L); it.n = DB.base_name(c) if b.size() else c
		place(g, STA.x, STA.y, it)
	stocks.gamble = g
func gamble(it: Dictionary) -> void:
	var pr: int = it.gamble
	if P.gold < pr: toast("금화가 부족합니다"); return
	var n := D.from_d2(DB.gamble_roll(it.d2.code, P.lvl))
	var t: Array = P.inv.duplicate()
	if not place(t, INV.x, INV.y, n): toast("가방에 자리가 없습니다"); return
	P.inv = t; P.gold -= pr; Sfx.play("coin")
	toast("도박 · " + n.n + (" !!" if n.r >= 2 else ""))
	if n.r >= 3: Sfx.play("rare")
func buy_key() -> void:
	if int(P.get("keys", 0)) >= 12: toast("열쇠는 12개까지"); return
	if P.gold < 45: toast("금화가 부족합니다"); return
	P.gold -= 45; P.keys = int(P.get("keys", 0)) + 1; Sfx.play("coin")
func buy_scroll(k: String) -> void:
	var pr := 100 if k == "tsc" else 80        # misc.txt cost
	if not P.has("scr"): P.scr = {"tsc": 0, "isc": 0}
	if int(P.scr.get(k, 0)) >= 50: toast("50장까지 가질 수 있습니다"); return
	if P.gold < pr: toast("금화가 부족합니다"); return
	P.gold -= pr; P.scr[k] = int(P.scr.get(k, 0)) + 1; Sfx.play("coin")
## 레벨에 맞는 물약 단계 (원칙 hpot1~5 TC 근사)
func pot_tier(kind: String, lvl: int) -> String: return kind + str(clampi(1 + int(lvl / 12), 1, 5))
func pot_price(c: String) -> int: return int(DB.base(c).get("cost", 30))      # misc.txt cost
func buy_pot(c: String) -> void:
	var p := pot_price(c)
	if P.gold < p: toast("금화가 부족합니다"); return
	if not get_pot(c): return
	P.gold -= p; Sfx.play("coin")
func can_learn(i: int) -> Array:
	var s: Dictionary = D.SK[i]
	if P.sk[i] >= 20: return [false, "최대 레벨"]
	if P.lvl < s.req: return [false, "레벨 " + str(s.req) + " 필요"]
	for pi in s.pre:
		if P.sk[pi] == 0: return [false, D.SK[pi].n + " 1레벨 이상 필요"]
	return [true, ""]

const NPC_NAME := {"healer":"재지기 나린","smith":"땜장이 마로","gambler":"떠돌이 상인 게른","captain":"밤파수 도하","caravan":"소금장수 바릭","elder":"화로지기 오벤"}
## 원칙 상인 이름 (vendor 열 이름) ↔ 엠버폴 NPC
const VENDORS := {1: {"shop":"재","smith":"땜","gamble":"떠"}, 2: {"shop":"향","smith":"유","gamble":"찻","magic":"별"}, 3: {"shop":"재","smith":"유","gamble":"찻","magic":"별"}, 4: {"shop":"재","smith":"유","gamble":"찻","magic":"별"}, 5: {"shop":"재","smith":"유","gamble":"찻","magic":"별"}}
var VENDOR: Dictionary:
	get: return VENDORS.get(int(P.get("act", 1)), VENDORS[1])
## 원칙 액트 1 임무 6개 (순서·의뢰인·보상 그대로, 이름만 엠버폴식)
const QUESTS := [
	{"k":"den","n":"빈 솥","npc":"healer","giver":"재지기 나린","d":["저 굴에 한 마을이 통째로 들어가 살아요. 흉년에 \"배불리 먹게 해 달라\"고 빌었대요. 소원은 이루어졌죠. 아직도 먹고 있으니까. …이제 그만 쉬게 해 주세요.","붉은 들의 빈 솥 굴에 있는 괴물을 모두 처치하세요.","굴이 조용해졌습니다. 나린에게 돌아가세요.","완료 · 보상: 기술 점수 +1"]},
	{"k":"raven","n":"까마귀 신부","npc":"captain","giver":"밤파수 도하","d":["혼례 날 신랑이 죽었어. 신부는 돌려 달라고 빌었고, 묘역의 모두가 일어났지. 신랑만 빼고. …그 신랑이 내 동생이야. 올케를 이제 재워 줘.","서리 벌판 북쪽 까마귀 묘역에서 까마귀 신부를 쓰러뜨리세요.","신부가 쓰러졌습니다. 도하에게 돌아가세요.","완료 · 보상: 길동무 한 명이 거저 따라나섬"]},
	{"k":"keeper","n":"꺼지지 않는 마을","npc":"healer","giver":"재지기 나린","d":["몇 해째 불타는 마을이 있어요. 그 불 속에 화로지기 한 사람이 갇혀 있대요. 왜 가뒀는지는 아무도 말을 안 해요. 그을린 숲의 나무에 박힌 나무패를 뽑아 오세요. 길이 새겨져 있을 거예요.","그을린 숲의 나무에서 나무패를 뽑아 나린에게 가져가세요. 그다음 길은 나린이 읽어 줍니다.","오벤을 꺼냈습니다. 나린에게 알려 주세요.","완료 · 보상: 오벤의 무료 감정, 목걸이"]},
	{"k":"tower","n":"별 읽는 여자","npc":"","giver":"탑 앞에 떨어진 별자리 쪽지","d":["\"내일을 보게 해 주세요.\" 그 뒤로 보이는 건 내가 죽는 날뿐이다. 하늘이 안 보이는 데까지 파 내려가면 괜찮을까.","거꾸로 선 탑의 맨 아래, 별 읽는 방에서 리안을 쓰러뜨리세요.","","완료 · 보상: 별을 새긴 돌 (룬)"]},
	{"k":"smith","n":"쇠심장","npc":"smith","giver":"땜장이 마로","d":["우리 오빠는 다치지 않는 몸을 빌었어. 온몸이 쇠가 됐지. 이젠 나도 못 알아보고 병동에 서 있어. 가슴에 박힌 붉은 보석만 빼 줘. 그게 오빠를 붙들고 있어.","구휼원 버려진 병동에서 쇠가 된 마르를 쓰러뜨리고 쇠심장 보석을 꺼내세요.","쇠심장 보석을 꺼냈습니다. 마로에게 돌아가세요.","완료 · 보상: 보석 조각을 박아 일반 장비 1개를 희귀 장비로"]},
	{"k":"boss","act":1,"n":"아픔을 짊어진 원장","npc":"caravan","giver":"소금장수 바릭","d":["고개 너머 구휼원 원장은 내가 아는 가장 착한 사람이었소. 병자들 아픔을 대신 지겠다고 빌었다지. 몇천 명 몫을 혼자 지고 지하실에 앉아 있소. 그 비명 때문에 아무도 고개를 못 넘소.","구휼원 지하 맨 아래, 원장의 방에서 원장 이레를 쓰러뜨리세요.","원장이 쓰러졌습니다. 바릭에게 돌아가세요.","완료 · 보상: 고갯길(2막)이 열림"]},
]
const QUESTS2 := [
	{"k":"embalmer","n":"물길의 염쟁이","npc":"dye","giver":"염색집 살마","d":["도시 밑 물길에서 죽은 사람을 감아 모으는 자가 있어요. 우리 식구도 거기 있어요. 데려와 달라곤 안 해요. 그 손만 멈춰 주세요.","모래항구 사하르의 도시 밑 물길 3층에서 염쟁이를 쓰러뜨리세요.","염쟁이가 쓰러졌습니다. 살마에게 돌아가세요.","완료 · 보상: 기술 점수 +1"]},
	{"k":"hstaff","n":"일곱 문의 열쇠대","npc":"smith2","giver":"유리장이 하산","d":["잠든 왕의 문은 우리 할아버지가 만든 열쇠대로만 열리오. 다시는 못 열게 두 쪽을 내서 멀리 버렸다더군. 하나는 벌레들이, 하나는 뱀을 모시는 자들이 갖고 있소.","애벌레 굴 3층의 자루와 비늘 신전 2층의 눈돌을 찾고, 이름 없는 회당 3층의 녹임솥을 챙겨 하산에게 가져가세요.","하산에게 가져가세요.","완료 · 보상: 잠긴 방을 여는 열쇠대"]},
	{"k":"sun","n":"낮이 오지 않는 날","npc":"magic","giver":"별자리꾼 마딘","d":["북쪽 골짜기에 뱀을 모시는 사제가 있소. 늙는 게 무서워 허물을 벗게 해 달라고 빌었지. 허물은 밤에만 벗을 수 있다오. 언젠가 낮을 없애 버릴 거요.","비늘 골짜기의 비늘 신전 2층에서 허물 벗는 사제를 쓰러뜨리세요.","해가 돌아왔습니다. 마딘에게 알려 주세요.","완료 · 보상: 별빛이 든 보석, 왕궁 문이 열림"]},
	{"k":"arcane","n":"뜬 서고","npc":"water","need":"sun","giver":"물 배급관 나딤","d":["우물이 하루에 한 뼘씩 줄고 있소. 왕궁 밑에서 물 넘기는 소리가 난다는데, 내려간 사람은 안 돌아오오. 까닭을 적은 책이 땅에 닿지 않는 서고에 있다 하오.","모래항구 사하르의 왕궁으로 들어가 왕궁 밑 3층의 붉은 불문을 찾으세요.","","완료 · 보상: 뜬 서고로 가는 길"]},
	{"k":"summoner","n":"서고의 미치광이","npc":"","giver":"뜬 서고 벽에 적힌 글","d":["\"세상의 책을 모두 읽게 해 주세요.\" 유진은 소원대로 읽기 시작했다. 다 읽어 갈 때마다 책이 늘어난다. 다 읽기 전에는 죽을 수도 없다.","뜬 서고의 네 갈래 길 가운데 하나의 끝에서 유진을 쓰러뜨리고, 펼쳐진 책을 읽으세요.","유진 뒤에 펼쳐진 책을 읽으세요.","완료 · 보상: 왕이 잠든 무덤의 이름, 일곱 문 골짜기로 가는 불문"]},
	{"k":"tombs","n":"물을 다 마신 왕","npc":"water","need":"summoner","giver":"물 배급관 나딤","d":["이 도시 이름이 왜 사하르인 줄 아오? 사막에 우물을 판 첫 왕 이름이오.","사하르 왕은 다시는 목마르지 않게 해 달라고 빌었습니다. 그래서 지금도 마시고 있습니다. 일곱 문 골짜기에서 진짜 무덤을 찾아 열쇠대로 잠긴 방을 여세요.","왕이 쓰러지고 물이 돌아옵니다. 나딤에게 돌아가세요.","완료 · 보상: 희귀 목걸이, 젖은 나루로 가는 뱃길"]},
]
const QUESTS3 := [
	{"k":"shell","n":"불 꺼진 조개등","npc":"potion3","giver":"나루 촌장 온다","d":["비가 오고부터 나루의 불이 하나씩 꺼졌소. 등대 불도 겨우 버티오. 숲에서 이상한 걸 주우면 나한테 보여 주시오.","","","완료 · 보상: 최대 생명력 +22"]},
	{"k":"sotdae","n":"빼앗긴 솟대","npc":"captain3","giver":"둑지기 자하","d":["나루 어귀에 솟대가 있었소. 그 새가 지켜 줄 땐 난쟁이들이 둑을 못 넘었지. 놈들이 솟대를 뽑아 간 뒤로 밤마다 북소리가 가까워지오.","난쟁이 밀림 깊은 곳, 난쟁이들이 둘러앉은 자리에서 솟대를 되찾으세요.","솟대를 되찾았습니다. 둑지기 자하에게 가져가세요.","완료 · 보상: 희귀 장갑, 길동무 회복"]},
	{"k":"flute","n":"손주의 피리","npc":"netgran","giver":"그물 깁는 소리 할멈","d":["우리 손주가 피리를 불면 새들이 와서 앉았어. 눈을 가리던 날, 이젠 이런 거 필요 없다면서 들고 나갔지.","나루 장터의 무너진 절 안쪽에서 손주가 두고 간 상자를 찾으세요.","피리를 찾았습니다. 소리 할멈에게 가져가세요.","완료 · 보상: 능력 점수 +5"]},
	{"k":"bell","n":"아니라고 말하는 종","npc":"magic3","giver":"등대지기 루마","d":["옛날 사당에 종이 하나 있었어요. 모두가 고개를 끄덕일 때 혼자 '아니' 하고 울렸대요. 그래서 깨뜨려 세 군데에 버렸고요.","종 조각 셋과 종 공이를 모아 녹임솥으로 붙이고, 닫힌 사당 앞 종틀에 거세요.","","완료 · 보상: 사당 문이 열림"]},
	{"k":"hands","n":"세 번 대답한 이들","npc":"chief","need":"sotdae","giver":"나루 촌장 온다","d":["사당 앞을 원로 셋이 지키오. 맨 처음 고개를 숙인 사람들이지. 원래는 나루에서 제일 말 많던 양반들이었소.","닫힌 사당 앞에서 원로 셋을 쓰러뜨리세요. 종 공이도 그들이 갖고 있습니다.","원로들이 쓰러졌습니다. 온다에게 알려 주세요.","완료 · 보상: 금화"]},
	{"k":"gaon","n":"대답만 들은 사제","npc":"chief","need":"hands","giver":"나루 촌장 온다","d":["가온은 착한 사람이었소. 아무도 제 말을 안 들어 줘서 그렇지. 비가 그치게 해 달라고 석 달을 외쳤는데, 다들 지붕만 고쳤다오.","가온은 모두가 자기 말을 믿게 해 달라고 빌었습니다. 이제 아무도 아니라고 말해 주지 않습니다. 믿음의 계단 맨 밑으로 내려가세요.","비가 그쳤습니다. 온다에게 돌아가세요.","완료 · 보상: 희귀 반지. 가온이 쓰러진 자리에 재의 땅으로 가는 불문이 열림"]},
]
const QUESTS4 := [
	{"k":"sigh","n":"우물 속의 한숨","npc":"captain4","giver":"요새지기 세단","d":["밤마다 우물에서 한숨 소리가 올라와. 서한 부장이야. 장군님 곁을 끝까지 안 떠나게 해 달라고 빌었거든. 장군님이 가라고 하셨을 때도 못 떠났지. …이제 놓아줘.","한숨 벌판의 한숨의 우물 맨 밑에서 부장 서한을 쓰러뜨리세요.","서한이 사슬에서 풀려났습니다. 세단에게 알려 주세요.","완료 · 보상: 기술 점수 +2"]},
	{"k":"seed","n":"재 밑의 씨앗","npc":"potion4","giver":"재 씻는 할멈 무아","d":["여긴 삼 년째 아무것도 안 나. 재를 씻고 또 씻어도 흙이 안 돼. 병사들이 씨앗 단지를 참호에 묻어 뒀다는데, 찾으러 간 애들이 안 나오네.","재의 벌판에 있는 재 밑 참호 2층에서 씨앗 단지를 찾으세요.","씨앗 단지를 찾았습니다. 무아 할멈에게 가져가세요.","완료 · 보상: 능력 점수 +5"]},
	{"k":"anvil","n":"굳은 눈물","npc":"smith4","giver":"투구장이 하르","d":["투구는 만들어 줄 때마다 임자 없이 돌아오더라. 장군님이 흘린 눈물이 유리가 돼서 굴속에 남았대. 절대 안 식는 모루가 하나 있는데, 그 위에서 깨면 속에 갇힌 불씨가 쓸 만한 게 된다더군.","유리 굴 2층에서 굳은 눈물을 줍고, 벌 받는 도시의 식지 않는 대장간 모루 위에서 깨세요.","","완료 · 보상: 룬 하나와 보석 셋"]},
	{"k":"judge","n":"모두 벌 받는 도시","npc":"watch4","giver":"연기 보는 타마","d":["저기 검은 연기가 벌 받는 도시야. 재판관 하나가 죄지은 사람은 모두 벌받게 해 달라고 빌었지. 하룻밤 새 도시에 남은 사람이 없었어. 죄 없는 사람이 없었던 거야. 그 양반까지.","벌 받는 도시의 큰 재판소 판결방에서 재판관 선우를 쓰러뜨리세요. 불의 강 철교 열쇠도 그가 갖고 있습니다.","재판이 끝났습니다. 타마에게 알려 주세요.","완료 · 보상: 희귀 투구, 불의 강 철교"]},
	{"k":"beacon","n":"춥지 말라고 켜 둔 불","npc":"chief4","need":"judge","giver":"장군의 부관 해인","d":["장군님 둘레에 봉화 셋이 타고 있어. 우리 춥지 말라고 켜 두신 거야. 그 열기 때문에 아무도 못 다가가. 꺼 줘. …내 손으로는 못 하겠더라.","봉화 셋을 끄세요: 불목 굴 2층, 빈 병영, 식은 둑.","봉화 셋이 꺼졌습니다. 해인에게 돌아가세요.","완료 · 보상: 금화"]},
	{"k":"mujin","n":"아무도 춥지 않게","npc":"chief4","need":"beacon","giver":"장군의 부관 해인","d":["그 겨울에 삼천 명이 얼어 가고 있었어. 장군님은 떨어진 화로 조각을 안고 빌었지. 다시는 아무도 춥지 않게 해 달라고. 그날 밤은 정말 따뜻했어. 아침에 보니 다들 재가 돼 있었고. …장군님은 아직 모르셔. 자는 줄 알고 담요를 덮어 주셔.","마지막 화로터의 계단을 내려가 화로의 심장에서 장군 무진을 쓰러뜨리세요.","불이 꺼졌습니다. 해인에게 돌아가세요.","완료 · 보상: 희귀 장화. 오벤의 쪽지 옆에 산으로 가는 불문이 열림"]},
]
const QUESTS5 := [
	{"k":"echo","n":"대답하면 안 되는 목소리","npc":"captain5","giver":"고갯마루 파수 태오","d":["밤에 산에서 누가 이름을 부를 거야. 대답하지 마. 해솔이야. 눈보라에 동생을 잃고, 동생이 어디 있든 내 목소리를 듣게 해 달라고 빌었대. 이제 온 산이 그 목소리를 들어. 다들 제 이름인 줄 알고 따라가.","눈보라 비탈의 눈 밑 땅굴 2층에서 메아리 사냥꾼 해솔을 쓰러뜨리세요.","산이 조용해졌습니다. 태오에게 돌아가세요.","완료 · 보상: 기술 점수 +2"]},
	{"k":"sleep","n":"봄이 올 때까지","npc":"potion5","giver":"산파 다온","d":["하얀 숲 사당에 제 스승님이 계세요. 굶던 겨울에, 봄이 올 때까지 다들 자게 해 달라고 비셨지요. 자면 배가 안 고프니까요. …그런데 봄이 안 왔어요. 그 마을 아이들, 지금쯤 저만 해야 하는데.","하얀 숲의 겨울잠 사당 안방에서 산파 누리를 쓰러뜨리세요.","잠든 사람들이 뒤척이기 시작했습니다. 다온에게 돌아가세요.","완료 · 보상: 희귀 갑옷"]},
	{"k":"rope","n":"빙하 건너기","npc":"rope5","giver":"줄잡이 바우네","d":["빙하가 쩍 갈라졌어. 그 영감은 어떻게 건넜나 몰라. 줄다리만 놓으면 되는데, 굵은 밧줄은 매달린 마을 광산에 두고 왔고 쇠갈고리는 배랑 같이 호수 밑에 가라앉았지. 둘 다 가져와. 다리는 내가 놓을게.","얼음 광산 2층의 굵은 밧줄과 호수 밑 길 2층의 쇠갈고리를 찾으세요.","밧줄과 갈고리를 다 모았습니다. 바우네에게 가져가세요.","완료 · 보상: 능력 점수 +5, 빙하를 건너는 줄다리"]},
	{"k":"giant","n":"아무도 못 넘는 산","npc":"chief5","need":"rope","giver":"등불지기 소연","d":["가람은 원래 길잡이였어요. 데려가던 사람이 셋이나 산에서 죽자, 이 산에서 더는 아무도 죽지 않게, 아무도 못 넘게 해 달라고 빌었지요. 지금은 넘으려는 사람을 다 죽여요. 죽지 말라고요.","거인이 잠든 터의 거인의 무덤 맨 밑에서 파수 가람을 쓰러뜨리세요.","산마루 길이 열렸습니다. 소연에게 돌아가세요.","완료 · 보상: 희귀 목걸이"]},
	{"k":"yeoni","n":"서리에 새겨지는 이름","npc":"magic5","giver":"서리 읽는 한결","d":["창에 낀 서리에 자꾸 같은 이름이 나와요. 연이. 오벤 할아버지가 산에서 잃어버린 아이래요. 할아버지가 지나간 자리마다 아이 물건이 떨어져 있었어요. 찾아서 보여 주세요. 그 아이가 뭘 말하고 싶은지 읽어 볼게요.","연이의 물건 셋을 찾으세요: 사냥꾼 오두막, 빙하 틈 2층, 꺼진 초소.","물건 셋을 다 찾았습니다. 한결에게 보여 주세요.","완료 · 보상: 모든 저항 +8"]},
	{"k":"oven","n":"첫 소원","npc":"chief5","need":"giant","giver":"등불지기 소연","d":["첫 화로를 깬 게 누군지 이제 아시겠지요. 오벤 할아버지는 화로지기였어요. 딸이 얼어 가던 밤에 신의 불을 한 줌 훔치려다 화로가 통째로 깨졌대요. 그 뒤로 당신이 거둔 불씨를 전부 산꼭대기로 나르고 있어요. 아이는 이미 오래전에… 그 말은 아무도 못 했어요.","마지막 산마루의 첫 화로로 들어가 오벤을 만나세요.","연이가 기다리고 있습니다.","완료 · 첫 화로에 다시 불이 켜졌습니다"]},
]
## 이 사람에게 새 의뢰가 있으면 1, 끝낸 의뢰를 알려 줄 게 있으면 2
func quest_sign(n: Dictionary) -> int:
	var k := str(n.k); var out := 0
	if n.get("home", 0) >= 4: k += str(n.home)
	elif n.get("home", 0) == 3: k = {"magic": "magic3", "potion": "potion3", "captain": "captain3"}.get(k, k)
	elif int(n.get("act", 1)) == 2: k = {"smith": "smith2"}.get(k, k)
	if not k in ["captain5", "potion5", "rope5", "chief5", "magic5", "captain4", "potion4", "smith4", "watch4", "chief4", "magic3", "potion3", "captain3", "chief", "netgran", "smith2", "magic", "dye", "water", "healer", "captain", "smith", "caravan"]: return 0
	if n.get("home", 0) == 3 and k == "smith" or int(n.get("act", 1)) == 2 and k == "caravan": return 0
	var sh := int(P.qf.get("shell", 0))
	if (k == "chief" and sh == 1) or (k == "magic3" and sh == 2) or (k == "potion3" and sh == 3): return 2
	if k == "healer" and int(P.qf.get("scroll", 0)) and int(P.qf.get("decoded", 0)) == 0: return 2
	if k == "smith2" and int(P.q.get("hstaff", 0)) < 3 and int(P.qf.get("shaft", 0)) and int(P.qf.get("eye", 0)) and int(P.get("cube", 0)): return 2
	for Q in [QUESTS, QUESTS2, QUESTS3, QUESTS4, QUESTS5]:
		var prev := 3
		for q in Q:
			var v := int(P.q.get(q.k, 0))
			if q.npc == k:
				if v == 2: return 2
				if q.k == "keeper": prev = int(P.q.get("den", 0))
				if v == 0 and q.k != "shell" and (prev >= 2 or n.get("home", 0) >= 4) and int(P.q.get(q.get("need", ""), 3)) >= 2: out = 1
			if q.npc != "": prev = v
	return out
## 의뢰를 마치고 돌아왔을 때 하는 말
const THANKS := {"echo": "…들었어? 아무 소리도 안 나. 몇 년 만에 처음이야. 오늘 밤은 다들 푹 자겠네. 동생은… 그래, 못 찾았구나. 그래도 대답은 했나 봐.", "sleep": "깼어요! 첫마디가 '배고파'였대요. …스승님은 웃고 계셨다고요? 그럼 됐어요. 그 애들 밥은 제가 할게요.",
	"rope": "줄 좋고, 갈고리 좋고. 반나절이면 돼. …다 됐어. 아래는 보지 말고 건너. 아, 영감 발자국이 저쪽까지 나 있더라. 혼자가 아니라 꼭 둘이 걸은 것처럼 찍혔던데.", "giant": "비켜 준 거예요, 그분이. 이제 산꼭대기까지 길이 나요. …남은 건 할아버지뿐이네요.", "yeoni": "읽혀요. '아빠, 나 안 추워.' …그게 다예요. 몇 번을 읽어도 그 말뿐이에요. 할아버지한테는 안 들렸던 거예요. 불 타는 소리가 너무 커서. 이건 아이가 당신한테 주는 온기예요. 가져가요.",
	"oven": "눈이 그쳤어요. …저기 봐요, 산꼭대기에 불이 켜졌어요. 이번엔 아무도 훔쳐 가지 않아도 되게, 여기까지 따뜻하네요.",
	"sigh": "한숨이 멎었어. …서한이 뭐라고 했다고? 화로가 안에서 깨졌다고? 그 얘긴 나만 들은 걸로 하자. 저기 불가에 앉은 영감, 아까부터 이쪽을 보고 있거든.", "seed": "어머나, 벌써 싹이 텄네. 재 밑에서도 살아 있었구나. …너도 그래라.", "judge": "연기가 희어졌어. 그 양반, 마지막에 뭐래? '나는 무죄인가'? …뭐라고 대답해 줬어? 아니, 말하지 마.", "beacon": "불이 꺼지는 게 여기서도 보였어. 이제 문까지 걸어갈 수 있을 거야. 장군님은 늘 불가에 앉아 계셔. 담요를 개면서.",
	"mujin": "눈이네. …삼 년 만이야. 차갑다, 그치. 근데 오벤 영감이 안 보여. 화롯가에 쪽지만 남기고 갔어. 읽어 봐.", "den": "…조용하네요. 솥 긁는 소리가 밤마다 여기까지 들렸어요. 이제 다들 배고프지 않겠지요. 고마워요.", "raven": "…재워 줬구나. 고맙다. 동생 옆에 묻어 줄게. 우리 애 하나 데려가. 솜씨는 내가 보증해.", "keeper": "오벤을 데려왔군요! 살아 있을 줄 몰랐어요. …왜 갇혔는지 물어도 대답을 안 하네요. 이 목걸이는 받아 두세요.", "smith": "…그 보석이네. 오빠 가슴에 있던 거. 이제 안 아프겠지. 아끼는 물건 하나 가져와. 이 보석, 네가 써 줬으면 좋겠어.", "boss": "비명이 그쳤소. …그 양반, 이제야 쉬는구려. 약속대로 수레를 띄우겠소. 모래항구 사하르까지 갑시다.", "embalmer": "물길이 조용해졌어요. 우리 식구들, 이제 제가 데려올게요. 천으로 감싸는 일은… 제가 더 잘하거든요.", "sun": "해가 돌아왔구려. 별 보는 사람이 낮을 이렇게 반길 줄은 몰랐소. 왕궁에 말해 두었으니 문이 열릴 거요.", "tombs": "물이 다시 차오르오. 아이들이 우물가에서 뛰고 있소. …왕도 이제 목마르지 않겠지. 바다 건너 나루에는 비가 그치지 않는다 하오. 카림이 배를 띄울 거요.", "shell": "이 기름은… 아주 오래 산 조개에서 나온 거야. 마셔 봐. 쓰지만 몸에 불이 오래 남을 게다.", "sotdae": "솟대가 돌아왔군. 오늘 밤은 북소리를 들어도 잠이 오겠소. 이 장갑, 둑 쌓을 때 끼던 거요. 가져가시오.", "flute": "우리 손주 피리구나. …소리가 그대로야. 그 애는 그대로가 아닐 텐데. 자, 할미 힘 좀 나눠 주마.", "hands": "셋 다 쉬게 됐구려. 말 많던 양반들이라 저승길이 심심하진 않을 거요. 많지 않지만 받으시오.", "gaon": "비가 그쳤소. …가온도 이제 누가 '아니'라고 말해 주는 곳에 있겠지. 고맙소."}
var talk_q: Array = []        # 이번에 나눌 대화. main이 대화창으로 보여 준 뒤 원래 창을 엶
func _say(t: String, sub := "", goal := false) -> void:
	if ctx_act != null and ctx_act.get("type", "") == "npc": talk_q.append({"n": ctx_act.n, "who": ctx_act.n.n, "t": t, "sub": sub, "goal": goal})
func _say_give(q: Dictionary) -> void:
	_say(q.d[0], "새 임무 · " + q.n)
	if q.d[1] != "": _say(q.d[1], "할 일", true)
## 화면 오른쪽 위에 늘 보이는 지금 할 일 한 줄
const GOAL := {"echo":"눈 밑 땅굴 2층의 해솔", "sleep":"겨울잠 사당 안방", "rope":"밧줄과 쇠갈고리", "giant":"거인의 무덤 맨 밑", "yeoni":"연이의 물건 셋", "oven":"첫 불이 켜진 자리", "sigh":"한숨의 우물 맨 밑", "seed":"재 밑 참호 2층의 씨앗", "anvil":"굳은 눈물과 식지 않는 모루", "judge":"큰 재판소의 판결방", "beacon":"봉화 셋 끄기", "mujin":"화로의 심장", "den":"빈 솥 굴 비우기", "raven":"까마귀 묘역의 신부", "keeper":"그을린 숲의 나무패", "tower":"거꾸로 선 탑 맨 아래", "smith":"구휼원 병동의 마르", "boss":"구휼원 지하의 원장",
	"embalmer":"도시 밑 물길 3층", "hstaff":"열쇠대 두 조각과 녹임솥", "sun":"비늘 신전 2층의 사제", "arcane":"왕궁 밑 붉은 불문", "summoner":"뜬 서고의 유진", "tombs":"일곱 문 골짜기의 진짜 무덤",
	"shell":"조개등 보여 주기", "sotdae":"난쟁이 밀림의 솟대", "flute":"무너진 절의 상자", "bell":"종 조각 셋과 공이", "hands":"닫힌 사당의 원로 셋", "gaon":"믿음의 계단 맨 밑"}
func goal_line() -> String:
	var act := int(P.get("act", 1)); var QL := act_quests(act)
	for q in QL: if int(P.q.get(q.k, 0)) == 2 and q.npc != "": return "%s에게 돌아가기" % str(q.giver).get_slice(" ", str(q.giver).get_slice_count(" ") - 1)
	for q in QL:
		if int(P.q.get(q.k, 0)) != 1: continue
		if q.k == "keeper":
			if int(P.qf.get("decoded", 0)): return "꺼지지 않는 마을의 오벤" if int(P.qf.get("cairn", 0)) else "돌무더기 언덕 굴뚝돌 다섯"
			if int(P.qf.get("scroll", 0)): return "나무패를 나린에게"
		return GOAL.get(q.k, "")
	return "느낌표 뜬 사람과 이야기하기" if in_town() and area.npcs.any(func(n): return quest_sign(n) > 0) else ""
func act_quests(act: int) -> Array: return [QUESTS, QUESTS2, QUESTS3, QUESTS4, QUESTS5][clampi(act - 1, 0, 4)]

func _quest_reward(k: String) -> String:
	match k:
		"den": P.kp += 1; return "기술 점수 +1"
		"keeper":
			var rg := D.from_d2(DB.make_item("amu", P.lvl, 0, {"Magic": 1024}, P.lvl)); rg.d2.id = true; D.refresh_d2(rg)
			if not place(P.inv, INV.x, INV.y, rg): drop(pl.x, pl.y, {"kind":"item","it":rg})
			var t := get_area(AREA_OUT); var F := TOWN_FIRE
			if not t.npcs.any(func(n): return n.k == "elder"): t.npcs.append({"k":"elder","n":NPC_NAME.elder,"x":F.x-3.0,"y":F.y+2.6}); area_entered.emit()
			return "목걸이 " + rg.n + " · 화로지기 오벤이 야영지에 머뭅니다"
		"raven":
			if merc.is_empty():
				P.merc = {"hired":1,"dead":0,"hp":null,"name":D.pick(MERC_NAMES),"eq":{},"id":randi() % 2,"lvl":P.lvl,"exp":merc_exp_for_l(0, P.lvl)}
				mk_merc(); return merc.name + " 합류"
			if merc.dead: merc.dead = false; merc.hp = merc.maxhp; P.merc.dead = 0; merc.x = pl.x + .7; merc.y = pl.y
			return "길동무 회복"
		"smith": P.imbue = 1; return "보석 박기 1회 (땜장이 창에서 사용)"
		"boss": return "고갯길이 열렸습니다 · 이제 모래항구 사하르로 갈 수 있습니다"
		"embalmer": P.kp += 1; return "기술 점수 +1"
		"shell": recalc(); P.life = P.st.maxLife; return "최대 생명력 +22"
		"yeoni": recalc(); return "모든 저항 +8"
		"oven": return "첫 화로의 불"
		"sigh", "echo": P.kp += 2; return "기술 점수 +2"
		"flute", "seed", "rope": P.sp += 5; return "능력 점수 +5"
		"hands", "beacon": var gd: int = 900 + P.lvl * 60; P.gold = mini(gold_cap(), P.gold + gd); return "금화 %d" % gd
		"sotdae", "gaon", "judge", "mujin", "sleep", "giant":
			var gj := D.from_d2(DB.make_item({"gaon": "rin", "judge": "ghm", "mujin": "tbt", "sleep": "plt", "giant": "amu"}.get(k, "tgl"), maxi(25, P.lvl), 0, {"Rare": 1024}, P.lvl)); gj.d2.id = true; D.refresh_d2(gj)
			if not place(P.inv, INV.x, INV.y, gj): drop(pl.x, pl.y, {"kind":"item","it":gj})
			if k == "sotdae" and not merc.is_empty() and merc.dead: merc.dead = false; merc.hp = merc.maxhp; P.merc.dead = 0; merc.x = pl.x + .7; merc.y = pl.y
			return gj.n + {"gaon": " · 비가 그친 나루에 불이 켜졌습니다", "sotdae": " · 솟대가 다시 나루를 지킵니다", "judge": " · 불의 강 철교가 내려왔습니다", "mujin": " · 재의 땅에 눈이 내립니다"}.get(k, "")
		"sun", "tombs":
			var gi := D.from_d2(DB.make_item("jew", maxi(18, P.lvl), 0, {"Magic": 1024}, P.lvl) if k == "sun" else DB.make_item("amu", maxi(22, P.lvl), 0, {"Rare": 1024}, P.lvl)); gi.d2.id = true; D.refresh_d2(gi)
			if not place(P.inv, INV.x, INV.y, gi): drop(pl.x, pl.y, {"kind":"item","it":gi})
			return gi.n + (" · 왕궁 문이 열렸습니다" if k == "sun" else " · 물이 도시로 돌아왔습니다")
	return ""
func claim_quests(npc: String) -> void:
	if npc == "chief" and int(P.qf.get("shell", 0)) == 1: P.qf.shell = 2; _say("조개등이군. 불씨만 붙으면 살아날 텐데. 등대지기 루마에게 보여 주시오.", "불 꺼진 조개등"); Sfx.play("quest"); save_game(); return
	if npc == "magic3" and int(P.qf.get("shell", 0)) == 2: P.qf.shell = 3; _say("불은 붙였는데 기름이 특이해요. 이끼약사 노야 할아버지가 약으로 쓰실 거예요.", "불 꺼진 조개등"); Sfx.play("quest")
	if npc == "potion3" and int(P.qf.get("shell", 0)) == 3: P.qf.shell = 4; P.q.shell = 2
	for q in QUESTS2 + QUESTS3 + QUESTS4 + QUESTS5:
		if q.k == "shell" and int(P.q.get("shell", 0)) == 0 and npc != "": continue
		if q.npc == "" or (npc != "" and q.npc != npc): continue
		if q.has("need") and int(P.q.get(q.need, 0)) < 2 and int(P.q.get(q.k, 0)) == 0: continue
		if P.q.get(q.k, 0) == 0: P.q[q.k] = 1; _say_give(q)
		if P.q[q.k] == 2:
			P.q[q.k] = 3; var rw := _quest_reward(q.k); toast(q.n + " 완료 · " + rw); Sfx.play("quest")
			if THANKS.has(q.k): _say(THANKS[q.k], "임무 완료 · " + q.n)
			_say("받은 것: " + rw, "임무 완료 · " + q.n, true)
	if npc == "smith2" and int(P.q.get("hstaff", 0)) < 3 and int(P.qf.get("shaft", 0)) and int(P.qf.get("eye", 0)):
		if not int(P.get("cube", 0)): _say("녹임솥이 있어야 하오. 이름 없는 회당 맨 아래에 있소.", "일곱 문의 열쇠대")
		else: P.qf.staff = 1; P.q.hstaff = 3; _say("자루와 눈돌이 다시 붙었소. 할아버지가 아시면 노하시겠지만… 왕을 깨우러 가는 게 아니라 재우러 가는 거라고 말씀드리리다.", "임무 완료 · 일곱 문의 열쇠대"); toast("하산이 자루와 눈돌을 솥에 녹여 열쇠대를 만들었습니다"); Sfx.play("quest")
	if npc == "healer" and int(P.qf.get("scroll", 0)) and int(P.qf.get("decoded", 0)) == 0:
		P.qf.decoded = 1; _say("나무패에 새겨진 건 길이에요. 돌무더기 언덕에 굴뚝돌 다섯 개가 서 있을 거예요. 하나씩 손을 대 보세요. 문이 열릴 거예요.", "꺼지지 않는 마을"); toast("나린이 나무패를 읽었습니다 · 돌무더기 언덕의 굴뚝돌 다섯 개를 건드리세요"); Sfx.play("quest")
	for q in QUESTS:
		if npc != "" and q.npc != npc: continue
		if npc != "" and q.k == "keeper" and int(P.q.get("keeper", 0)) == 0 and int(P.q.get("den", 0)) < 2: continue      # 빈 솥을 먼저, 끝내고 오면 다음 이야기
		if P.q.get(q.k, 0) == 0: P.q[q.k] = 1; _say_give(q)
		if P.q[q.k] == 2:
			P.q[q.k] = 3; var rw := _quest_reward(q.k); toast(q.n + " 완료 · " + rw); Sfx.play("quest")
			if THANKS.has(q.k): _say(THANKS[q.k], "임무 완료 · " + q.n)
			_say("받은 것: " + rw, "임무 완료 · " + q.n, true)
	save_game()

func imbue(o: Dictionary) -> void:
	# 원칙 찰시 임뷰: 같은 베이스를 레어로 (아이템 레벨 = 캐릭터 레벨 + 4)
	var n: Dictionary
	if o.has("d2"):
		var d := DB.make_item(o.d2.code, maxi(P.lvl + 4, o.il), 0, {"Rare": 1024}, P.lvl)
		if d.q != "rare": d.q = "rare"; d.props = []; DB._make_rare(d)
		d.id = true; n = D.from_d2(d); n.erase("sk"); n.erase("so")
	else: n = D.mk_item(o.b, 2, maxi(P.lvl + 4, o.il)); n.erase("sk"); n.erase("so")
	n.gx = o.gx; n.gy = o.gy
	P.inv[P.inv.find(o)] = n; P.imbue = 0; toast(n.n + " · 쇠심장 조각을 박았습니다"); Sfx.play("anvil")

# ================= mercenary (D2 rogue-style archer) =================
signal merc_changed
var merc: Dictionary = {}
## 원칙 hireling.txt (원칙 Version 100): 로그 정찰병 — 불화살형(Id 0) · 얼음 화살형(Id 1)
## 능력치 = 기준값 + 레벨당 값 × (레벨 − 구간 시작 레벨). 피해/레벨은 1/8 단위, 저항/레벨은 1/4 단위
const MERC_NAMES := ["세린", "하나", "도란", "미르", "아린", "리라", "소야", "단비", "가람", "누리", "보라", "새봄", "이슬", "하람", "다온", "나래"]
## 액트별 용병: 액트 1 로그 정찰병(불화살·얼음 화살), 액트 2 사막 용병(기도·저항·축복받은 조준 오라)
func merc_act() -> int: return int(P.merc.get("act", 1)) if P.merc != null else int(P.get("act", 1))
func hire_row(id: int, lvl: int, act := 0) -> Dictionary:
	if act == 0: act = merc_act()
	if act == 4: act = 3                                    # 4막 요새의 병사는 3막 길동무 표를 같이 씀
	var diff := clampi(int(P.get("diff", 0)), 0, 2) + 1
	var rows: Array = DB.tab("hireling").filter(func(r): return int(r.get("Version", 0)) == 100 and int(r.get("Act", 0)) == act)
	var dr: Array = rows.filter(func(r): return int(r.get("Difficulty", 0)) == diff)
	if dr.is_empty(): dr = rows
	var ids := []
	for r in dr:
		if not int(r.Id) in ids: ids.append(int(r.Id))
	ids.sort()
	var tid: int = ids[id % ids.size()]
	var best := {}; var low := {}
	for r in dr:
		if int(r.Id) != tid: continue
		if low.is_empty() or int(r.Level) < int(low.Level): low = r
		if int(r.Level) <= lvl and (best.is_empty() or int(r.Level) > int(best.Level)): best = r
	return best if not best.is_empty() else low
func merc_types(act: int) -> int:
	if act == 4: act = 3
	var diff := clampi(int(P.get("diff", 0)), 0, 2) + 1
	var ids := {}
	for r in DB.tab("hireling"):
		if int(r.get("Version", 0)) == 100 and int(r.get("Act", 0)) == act and int(r.get("Difficulty", 0)) == diff: ids[int(r.Id)] = 1
	return maxi(1, ids.size())
const MERC_SK := {"불깃 화살": "불깃 화살", "서리깃 화살": "서리깃 화살", "낫게 하는 등불": "낫게 하는 등불", "버티는 등불": "버티는 등불", "겨누는 등불": "겨누는 등불",
	"가시 등불": "가시 등불", "시린 등불": "시린 등불", "힘 북돋는 등불": "힘 북돋는 등불"}
func merc_base(id: int, lvl: int, act := 0) -> Dictionary:
	var r := hire_row(id, lvl, act); var dl: int = maxi(0, lvl - int(r.Level))
	var sk_lv: int = int(r.get("Level2", 1)) + dl / maxi(1, int(r.get("LvlPerLvl2", 10)))
	return {"hp": int(r.HP) + int(r["HP/Lvl"]) * dl, "def": int(r.Defense) + int(r["Def/Lvl"]) * dl, "ar": int(r.AR) + int(r["AR/Lvl"]) * dl,
		"dmin": int(r["Dmg-Min"]) + int(r["Dmg/Lvl"]) * dl / 8, "dmax": int(r["Dmg-Max"]) + int(r["Dmg/Lvl"]) * dl / 8,
		"res": mini(75, int(r.get("ResistFire", 0)) + int(r.get("ResistFire/Lvl", 0)) * dl / 4), "skill": str(r.get("Skill2", "불깃 화살")), "sk_lv": sk_lv,
		"sk_ch": mini(100, int(r.get("Chance2", 25)) + int(r.get("ChancePerLvl2", 0)) * dl), "gold": int(r.Gold), "xpl": int(r["Exp/Lvl"]),
		"melee": int(r.get("Act", 1)) == 2 or int(r.get("Act", 1)) == 5, "act": int(r.get("Act", 1))}
## 원칙 용병 경험치: Exp/Lvl × L² × (L+1)
func merc_exp_for(lvl: int) -> int: return int(merc_base(int(P.merc.get("id", 0)), lvl).xpl) * lvl * lvl * (lvl + 1)
## 고용 가격 (원칙 근사: 기준 금화 × 레벨에 따라 증가)
func merc_price(id: int, lvl: int, act := 0) -> int: return int(merc_base(id, 1, act).gold * (1.0 + lvl * lvl / 16.0))
func merc_cost() -> int: return merc_price(0, P.lvl)
func merc_revive_cost() -> int: return mini(50000, int(merc_price(int(P.merc.get("id", 0)) if P.merc != null else 0, int(P.merc.get("lvl", P.lvl)) if P.merc != null else P.lvl) * 15 / 2 / 10))
## 카샤처럼 고용 후보 목록 (마을에 올 때마다 바뀜): 레벨 = 내 레벨 −3 ~ 내 레벨
var merc_list: Array = []
func refresh_merc_list() -> void:
	merc_list = []
	var names := MERC_NAMES.duplicate(); names.shuffle()
	var act: int = int(P.get("act", 1)); var nt := merc_types(act)
	for i in randi_range(6, 9):
		var id := randi() % nt; var lv := clampi(P.lvl - randi_range(0, 3), 1, 98)
		var nm: String = names[i]
		merc_list.append({"id": id, "lvl": lv, "name": nm, "act": act, "price": merc_price(id, lv, act)})
func hire(c: Dictionary) -> void:
	if P.gold < c.price: toast("금화가 부족합니다"); return
	var keep_eq: Dictionary = P.merc.eq if P.merc != null and P.merc.has("eq") else {}
	P.gold -= c.price
	if int(c.get("act", 1)) != merc_act(): keep_eq = {}       # 다른 액트 용병은 장비가 다름 (활 ↔ 창)
	P.merc = {"hired":1,"dead":0,"hp":null,"eq":keep_eq,"name":c.name,"id":c.id,"lvl":c.lvl,"act":int(c.get("act", 1)),"exp":merc_exp_for_l(c.id, c.lvl, int(c.get("act", 1)))}
	merc_list.erase(c); mk_merc(); toast(D.jo(merc.name, "을") + " 고용했습니다"); Sfx.play("coin")
func merc_exp_for_l(id: int, lvl: int, act := 0) -> int: return int(merc_base(id, lvl, act).xpl) * lvl * lvl * (lvl + 1)
func merc_gain(x: int) -> void:
	if merc.is_empty() or merc.dead or P.merc == null: return
	if not P.merc.has("lvl"): P.merc.lvl = P.lvl
	if not P.merc.has("id"): P.merc.id = 0
	P.merc.exp = int(P.merc.get("exp", 0)) + x
	while int(P.merc.get("lvl", 1)) < P.lvl and P.merc.exp >= merc_exp_for(int(P.merc.lvl) + 1):
		P.merc.lvl = int(P.merc.lvl) + 1; merc_sync(); toast(merc.name + " 레벨 " + str(P.merc.lvl)); burst(merc.x, merc.y, Color("#ffd28a"), 14, 2)
func merc_stats() -> Dictionary:
	var id: int = int(P.merc.get("id", 0)) if P.merc != null else 0
	var L: int = int(P.merc.get("lvl", P.lvl)) if P.merc != null else P.lvl
	var B := merc_base(id, L)
	var eq: Dictionary = P.merc.eq if (P.merc != null and P.merc.has("eq")) else {}
	var m := {}; var df: int = B.def; var d := [float(B.dmin), float(B.dmax)]
	for k in eq:
		var it: Dictionary = eq[k]
		if broken(it): continue
		for q in it.m: m[q] = m.get(q, 0) + it.m[q]
		if it.has("def"): df += D.def_of(it)
		if k == "weapon":
			var dm := D.dmg_of(it); d = [d[0] + dm[0], d[1] + dm[1]]
	var ias: float = m.get("ias", 0)
	return {"lvl":L,"maxhp":roundi(B.hp + m.get("life", 0) + m.get("vit", 0)*2),"d":[d[0] + m.get("fdmg", 0)/2.0, d[1] + m.get("fdmg", 0)],
		"ar":B.ar + m.get("ar", 0),"def":df,"res":mini(75, B.res + m.get("allres", 0) + m.get("fres", 0)),"leech":m.get("leech", 0),"aspd":(T2().merc_bow[0] / (1.0 + 120.0*ias/(120.0+ias)/100.0) + .4) if not B.melee else 1.0/(1.0 + 120.0*ias/(120.0+ias)/100.0),
		"skill":B.skill,"sk_lv":B.sk_lv,"sk_ch":B.sk_ch,"melee":B.melee}
func mk_merc() -> void:
	var s := merc_stats()
	merc = {"x":pl.x+.7,"y":pl.y,"r":.3,"fx":0.0,"fy":1.0,"walk":0.0,"swing":0.0,"hitT":0.0,"atkT":0.0,"mvT":-9.0,"kills":int(P.merc.get("kills", 0)),"name":P.merc.name,"dead":bool(P.merc.get("dead", 0))}
	for k in s: merc[k] = s[k]
	var hp = P.merc.get("hp")
	merc.hp = minf(s.maxhp, float(hp)) if hp != null else float(s.maxhp)
	merc_changed.emit(); recalc()
func merc_sync() -> void:
	if merc.is_empty(): return
	var k: float = merc.hp / merc.maxhp if merc.maxhp else 1.0
	var s := merc_stats()
	for q in s: merc[q] = s[q]
	merc.hp = maxf(1, roundf(merc.maxhp * k))
func merc_hurt(m: Dictionary, dmg: float, fire: float) -> void:
	if merc.is_empty() or merc.dead: return
	if fire <= 0 and randf() > D.hit_chance(m.ar, merc.def, m.lvl, merc.lvl): float_txt(merc.x, merc.y-.8, "회피", Color("#9d9081")); return
	var di := maxi(1, roundi(dmg + fire*.7*(1 - merc.res/100.0)))
	merc.hp -= di; merc.hitT = .15; float_txt(merc.x, merc.y-.8, str(di), Color("#ff9a8a"))
	if merc.hp <= 0:
		merc.dead = true; merc.hp = 0; P.merc.dead = 1; toast(D.jo(merc.name, "이") + " 쓰러졌습니다 · 마을에서 되살릴 수 있어요")
func up_merc(dt: float) -> void:
	var M := merc
	if M.is_empty() or M.dead: return
	var A := area
	M.atkT -= dt; M.swing -= dt; M.hitT -= dt; M.hp = minf(M.maxhp, M.hp + M.maxhp*.012*dt)
	var dp := _d(M, pl)
	if dp > 12 or dp < .05:                               # 곁으로 불러올 때 주인공과 겹치지 않는 빈자리
		M.x = pl.x; M.y = pl.y
		for o in [[-1.3, .5], [.5, -1.3], [-1.0, -1.0], [1.3, -.5], [-.5, 1.3], [1.0, 1.0], [.7, 0.0], [0.0, .7]]:
			if free_at(pl.x + o[0], pl.y + o[1], .3): M.x = pl.x + o[0]; M.y = pl.y + o[1]; break
		dp = _d(M, pl)
	var tg = null; var bd := 7.0
	if not in_town():
		for m in A.mons:
			if m.dead: continue
			var d := _d(m, M)
			if d < bd and _d(m, pl) < 9: bd = d; tg = m
	if tg != null:
		var a := atan2(tg.y - M.y, tg.x - M.x); M.fx = cos(a); M.fy = sin(a)
		if M.get("melee", false):
			if bd <= M.r + tg.r + .5 and M.atkT <= 0: M.atkT = M.aspd; M.swing = .45; merc_hit(tg)
		elif M.atkT <= 0:
			M.atkT = M.aspd; M.swing = .45
			var sk: bool = randf() * 100 < M.get("sk_ch", 0)
			A.proj.append({"x":M.x,"y":M.y-.1,"vx":M.fx*T2().arrow,"vy":M.fy*T2().arrow,"r":.12,"life":T2().arrow_life,"kind":("fire" if M.skill == "불깃 화살" else "cold") if sk else "arrow","own":"merc","sk":sk})
	var mv := 0.0; var ux := 0.0; var uy := 0.0
	if dp > 2.6: ux = (pl.x-M.x)/dp; uy = (pl.y-M.y)/dp; mv = 1
	elif tg != null and M.get("melee", false) and bd > M.r + tg.r + .4: ux = (tg.x-M.x)/bd; uy = (tg.y-M.y)/bd; mv = 1.0
	elif tg != null and bd < 2 and not M.get("melee", false): ux = (M.x-tg.x)/bd; uy = (M.y-tg.y)/bd; mv = .8
	elif dp < 1.1 and dp > .05: ux = (M.x-pl.x)/dp; uy = (M.y-pl.y)/dp; mv = .6    # 너무 붙으면 비켜섬
	if mv > 0:
		var sp := D.SPD*1.05*mv*dt; try_move(M, ux*sp, uy*sp); M.walk += sp*3; M.mvT = time
		if tg == null: M.fx = ux; M.fy = uy
func merc_hit(m: Dictionary, sk := false) -> void:
	var M := merc
	m.aggro = true
	if randf() > D.hit_chance(M.ar * (1.0 + (.1 * M.sk_lv if sk else 0.0)), m.def, M.lvl, m.lvl): float_txt(m.x, m.y-.6, "빗나감", Color("#9d9081")); return
	var di := maxi(1, roundi(D.R(M.d[0], M.d[1])))
	if sk:   # 불화살: 화염 피해 추가 · 얼음 화살: 냉기 피해 + 느려짐 (스킬 레벨 비례, 원칙 근사)
		var el: float = D.R(1 + M.sk_lv, 4 + M.sk_lv * 2) * (1 - m.get("mres", 0) / 100.0)
		di += roundi(el)
		if M.skill == "서리깃 화살":
			if not m.has("spd0"): m.spd0 = m.spd; m.spd *= .5
			m.chillT = 3.0; Sfx.at("ice", m.x, m.y, -8); burst(m.x, m.y, Color("#9ad0ff"), 6, 2)
		else: Sfx.at("fire", m.x, m.y, -8); burst(m.x, m.y, Color("#ff8a3a"), 6, 2)
	Sfx.at("hit", m.x, m.y, -7, 1.12); m.hp -= di
	if M.leech: M.hp = minf(M.maxhp, M.hp + di*M.leech/100.0)
	m.hitT = .15; float_txt(m.x, m.y-.6, str(di), Color("#b8c4ff")); burst(m.x, m.y-.2, Color("#8a1f22"), 4, 2)
	if m.hp <= 0: M.kills = M.get("kills", 0) + 1; kill(m)
func hire_merc() -> void:
	if merc_list.is_empty(): refresh_merc_list()
	hire(merc_list[0])
func revive_merc() -> void:
	if P.gold < merc_revive_cost(): toast("금화가 부족합니다"); return
	P.gold -= merc_revive_cost(); merc.dead = false; merc.hp = merc.maxhp; P.merc.dead = 0; merc.x = pl.x + .7; merc.y = pl.y
	toast(D.jo(merc.name, "이") + " 다시 일어섰습니다"); Sfx.play("quest")

## 마지막: 오벤이 쓰러진 뒤 침대 옆에 선 연이와 나누는 말. 끝나면 첫 화로에 불이 켜지고 다음 난이도가 열림
func _ending(o: Dictionary) -> void:
	var y := {"k":"yeoni","n":"연이","act":5,"home":5}; var ov := {"k":"elder","n":"오벤","act":1}
	for q in [[y, "연이", "아빠."], [ov, "오벤", "…연아. 조금만 기다려라. 불이, 불이 금방 다시 붙을 게다."], [y, "연이", "아빠, 나 안 추워. 처음부터 안 추웠어. 아빠가 안고 있었잖아."], [ov, "오벤", "……."], [y, "연이", "그러니까 이제 불 돌려주자. 저 아래 사람들이 춥대."],
		[ov, "오벤", "…자네. 자네가 모은 불씨까지 해서, 화로 하나는 켤 수 있을 걸세. 부탁해도 되겠나."], [y, "연이", "고마워요. 인형도 찾아 줘서."]]: talk_q.append({"n": q[0], "who": q[1], "t": q[2], "sub": "", "goal": false})
	P.q.oven = 3; Sfx.play("quest"); Sfx.play("lvl"); shake = 4; spawn_fx("fireball", area.map.far.cx + .5, area.map.far.cy - 5.0, {"sc":2.0}); burst(o.x, o.y, Color("#ffd98a"), 60, 5)
	var nd := mini(2, int(P.get("diff", 0)) + 1); var opened: bool = nd > int(P.get("dmax", 0)) and not P.get("sandbox", false)
	if opened: P.dmax = nd
	talk_q.append({"n": y, "who": "첫 화로에 다시 불이 켜졌습니다", "t": "산에 눈이 그치고 아침이 옵니다. 이야기는 여기까지입니다." + (" 이제 캐릭터를 고를 때 '%s' 난이도로 처음부터 다시 걸을 수 있습니다." % DB.DIFF_NAME[nd] if opened else ""), "sub": "엠버폴 끝", "goal": true})
	toast("첫 소원 완료 · 첫 화로에 다시 불이 켜졌습니다" + (" · '%s' 난이도가 열렸습니다" % DB.DIFF_NAME[nd] if opened else "")); save_game()
