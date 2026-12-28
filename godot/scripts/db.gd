extends Node
## 원칙(원칙) 데이터 엔진 — 오토로드 이름 DB
## data/ember/*.json (엠버폴 수치표)을 그대로 읽어 원칙 규칙대로 계산한다.
## - 몬스터 수치(monstats × monlvl, 난이도별)
## - 트레저 클래스 드랍(picks/nodrop/재귀/자동 weapN·armoN/레벨 업그레이드)
## - 품질 판정(itemratio + 매직 찾기 체감), 매직·레어 접사, 유니크·세트 선택, 능력치 굴림
## - 이름·문구: 엠버폴 이름표(data/names_ember.json, 직접 고침)만 씀. 표의 영어 이름은 열쇠일 뿐 화면에 나오지 않음

const DIR := "res://data/ember/"
var _t := {}
var _ix := {}
var SK: Dictionary = {}       # 능력치 문구 (이름표의 str)
var EM: Dictionary = {}       # 엠버폴 이름표

const DIFF_SUF := ["", "(N)", "(H)"]
const DIFF_NAME := ["첫 불씨", "되살아난 불씨", "큰불"]
const CLASSES := ["bar", "ama", "sor", "nec", "pal", "dru", "ass", "war"]

func _ready() -> void:
	var f := FileAccess.open("res://data/names_ember.json", FileAccess.READ)
	if f: EM = JSON.parse_string(f.get_as_text())
	SK = EM.get("str", {})

func _json(n: String):
	var f := FileAccess.open(DIR + n + ".json", FileAccess.READ)
	if f == null:
		push_error("데이터 없음: " + n); return []
	return JSON.parse_string(f.get_as_text())

## 테이블 (행 배열)
func tab_dict(n: String) -> Dictionary:
	if not _t.has(n): _t[n] = _json(n)
	return _t[n]
func tab(n: String) -> Array:
	if not _t.has(n): _t[n] = _json(n)
	return _t[n]

## 키 컬럼으로 색인한 테이블
func idx(n: String, key: String) -> Dictionary:
	var k := n + "|" + key
	if not _ix.has(k):
		var d := {}
		for r in tab(n):
			if r.has(key):
				var kv = _nk(r[key])
				if not d.has(kv): d[kv] = r
		_ix[k] = d
	return _ix[k]

func row(n: String, key: String, v) -> Dictionary:
	return idx(n, key).get(_nk(v), {})

## JSON 숫자는 float로 읽히므로 정수 키는 int로 통일
func _nk(v):
	if v is float and v == floorf(v): return int(v)
	return v

## 예전 저장의 열쇠(해시로만 남김)를 지금 열쇠로
func newkey(kind: String, v):
	if not v is String: return v
	return tab_dict("oldkeys").get(kind, {}).get(v.md5_text().left(10), v)
func fix_keys(d: Dictionary) -> void:
	for e in [["uniq", "unique"], ["set_item", "set"], ["set_name", "set"], ["pre", "pre"], ["suf", "suf"]]:
		if d.has(e[0]): d[e[0]] = newkey(e[1], d[e[0]])
	if d.has("rn") and d.rn is Array and d.rn.size() == 2: d.rn = [newkey("rarepre", d.rn[0]), newkey("raresuf", d.rn[1])]
	if d.has("affixes"): d.affixes = d.affixes.map(func(a): var b = newkey("pre", a); return newkey("suf", a) if b == a else b)
	for p in d.get("props", []): if p.has("p"): p.p = newkey("skill", p.p)

# ============================================================ 문자열·이름
func s(key) -> String:
	if key == null: return ""
	var k := str(key)
	return str(SK.get(k, "")).strip_edges()

## 이름표에 없으면 갈래별 기본 이름 (열쇠가 그대로 보이지 않게)
const NONAME := {"mon": "낯선 것", "area": "이름 없는 땅", "skill": "이름 없는 힘", "class": "떠돌이", "unique": "이름 없는 유품", "set": "이름 없는 유품", "runeword": "새김"}
func nm(kind: String, key) -> String: return str(EM.get(kind, {}).get(str(key), NONAME.get(kind, "")))

func base_name(code: String) -> String:
	var b := base(code)
	if b.is_empty(): return code
	var tb: Dictionary = EM.get("base", {})
	if tb.has(code): return tb[code]
	if EM.get("rune", {}).has(code): return EM.rune[code]
	# 둘째·셋째 등급은 첫 등급 이름 앞에 말을 붙임
	var nc: String = b.get("normcode", code)
	if nc != code and tb.has(nc): return ("벼린 " if b.get("ubercode", "") == code else "묵은 ") + tb[nc]
	return "낯선 물건"

func mon_name(id: String) -> String:
	var m := row("monstats", "Id", id)
	var k = m.get("NameStr", id)
	return nm("mon", k)

func area_name(lid: int) -> String:
	return nm("area", lid)

func class_name_ko(c: String) -> String:
	return nm("class", c)

func skill_name(sk: String) -> String:
	return nm("skill", sk)

# ============================================================ 아이템 베이스
func base(code: String) -> Dictionary:
	for t in ["weapons", "armor", "misc"]:
		var r := row(t, "code", code)
		if not r.is_empty(): return r
	return {}

func base_kind(code: String) -> String:
	if row("weapons", "code", code).size(): return "w"
	if row("armor", "code", code).size(): return "a"
	return "m"

## 아이템 타입 코드 → 상위 타입까지 전부 (Equiv 체인)
func types_of_type(tc: String) -> Dictionary:
	var k := "T|" + tc
	if _ix.has(k): return _ix[k]
	var out := {}
	var q := [tc]
	while q.size():
		var c = q.pop_back()
		if c == null or c == "" or out.has(c): continue
		out[c] = true
		var r := row("itemtypes", "Code", c)
		q.append(r.get("Equiv1")); q.append(r.get("Equiv2"))
	_ix[k] = out
	return out

func types_of(code: String) -> Dictionary:
	var b := base(code)
	var out := types_of_type(b.get("type", "")).duplicate()
	if b.has("type2"): out.merge(types_of_type(b.type2))
	return out

func is_type(code: String, tc: String) -> bool:
	return types_of(code).has(tc)

func tier(code: String) -> int:   # 0 노말 1 익셉셔널 2 엘리트
	var b := base(code)
	if b.get("ubercode", "") == code: return 1
	if b.get("ultracode", "") == code: return 2
	return 0

# ============================================================ 몬스터
## 몬스터 레벨: 노말은 monstats Level, 나이트메어·헬은 지역 레벨(보스는 고유 레벨). 챔피언 +2, 유니크·하수인 +3
func mon_level(id: String, diff: int, area_id: int = 0, rank: int = 0) -> int:
	var m := row("monstats", "Id", id)
	var lv: int = int(m.get("Level" + DIFF_SUF[diff], 1))
	if diff > 0 and area_id > 0 and not m.get("boss", 0):
		var l := row("levels", "Id", area_id)
		lv = int(l.get("MonLvlEx" + DIFF_SUF[diff], lv))
	if rank == 1: lv += 2
	elif rank >= 2: lv += 3
	return mini(lv, 110)

## 실제 수치 (monstats의 % × monlvl 확장팩 기준값)
func mon_stats(id: String, diff: int, lvl: int) -> Dictionary:
	var m := row("monstats", "Id", id)
	var ml := row("monlvl", "Level", lvl)
	var su: String = DIFF_SUF[diff]
	var mn := "minHP" if diff == 0 else "MinHP" + su
	var mx := "maxHP" if diff == 0 else "MaxHP" + su
	var hpb: int = int(ml.get("L-HP" + su, 1))
	var dmb: int = int(ml.get("L-DM" + su, 1))
	var out := {
		"id": id, "lvl": lvl,
		"hp": [int(hpb * int(m.get(mn, 1)) / 100), int(hpb * int(m.get(mx, 1)) / 100)],
		"ac": int(int(ml.get("L-AC" + su, 1)) * int(m.get("AC" + su, 0)) / 100),
		"th": int(int(ml.get("L-TH" + su, 1)) * int(m.get("A1TH" + su, 0)) / 100),
		"d1": [int(dmb * int(m.get("A1MinD" + su, 0)) / 100), int(dmb * int(m.get("A1MaxD" + su, 0)) / 100)],
		"d2": [int(dmb * int(m.get("A2MinD" + su, 0)) / 100), int(dmb * int(m.get("A2MaxD" + su, 0)) / 100)],
		"xp": int(int(ml.get("L-XP" + su, 1)) * int(m.get("Exp" + su, 0)) / 100),
		"vel": int(m.get("Velocity", 6)), "run": int(m.get("Run", m.get("Velocity", 6))),
		"res": {"fire": int(m.get("ResFi" + su, 0)), "cold": int(m.get("ResCo" + su, 0)), "ltng": int(m.get("ResLi" + su, 0)),
			"pois": int(m.get("ResPo" + su, 0)), "mag": int(m.get("ResMa" + su, 0)), "phys": int(m.get("ResDm" + su, 0))},
		"grp": [int(m.get("MinGrp", 1)), int(m.get("MaxGrp", 1))],
		"ai": m.get("AI", ""), "boss": int(m.get("boss", 0)),
	}
	for i in range(1, 4):
		if m.has("Skill%d" % i): out["sk%d" % i] = [m["Skill%d" % i], int(m.get("Sk%dlvl" % i, 1))]
	if out.hp[0] < 1: out.hp[0] = 1
	if out.hp[1] < out.hp[0]: out.hp[1] = out.hp[0]
	return out

func mon_tc(id: String, diff: int, rank: int) -> String:
	var m := row("monstats", "Id", id)
	var col: String = ["TreasureClass", "TreasureClassChamp", "TreasureClassUnique"][clampi(rank, 0, 2)] + DIFF_SUF[diff]
	return str(m.get(col, ""))

# ============================================================ 트레저 클래스
## 같은 그룹에서 몬스터 레벨에 맞는 상위 TC로 올림 (나이트메어·헬 챔피언/유니크 등)
func tc_upgrade(tcn: String, mlvl: int) -> String:
	var t := row("treasureclassex", "Treasure Class", tcn)
	if t.is_empty() or not t.has("group"): return tcn
	var g = t.group
	var best := tcn; var bl: int = int(t.get("level", 0))
	for r in tab("treasureclassex"):
		if r.get("group") == g and int(r.get("level", 0)) <= mlvl and int(r.get("level", 0)) > bl:
			best = r["Treasure Class"]; bl = int(r.level)
	return best

## 자동 TC weapN/armoN/meleN/bowN : 레벨 N-2..N 의 베이스, 확률 = rarity
func _auto_tc(n: String) -> Array:
	if _ix.has("A|" + n): return _ix["A|" + n]
	var re := RegEx.create_from_string("^(weap|armo|mele|bow|miss)(\\d+)$")
	var m := re.search(n)
	var out := []
	if m:
		var cat := m.get_string(1); var lv := int(m.get_string(2))
		for t in ["weapons", "armor"]:
			for r in tab(t):
				var c: String = r.get("code", "")
				if not r.get("spawnable", 0) or not r.has("rarity"): continue
				var il := int(r.get("level", 0))
				if il > lv or il <= lv - 3: continue
				if not is_type(c, cat): continue
				out.append([c, int(r.rarity)])
	_ix["A|" + n] = out
	return out

func _wpick(items: Array) -> int:  # [[x, w], ...] -> index
	var tot := 0
	for e in items: tot += int(e[1])
	if tot <= 0: return -1
	var r := randi() % tot
	for i in items.size():
		r -= int(items[i][1])
		if r < 0: return i
	return items.size() - 1

## TC 굴림 → 드랍 목록 [{code, q(품질 보정: unique/set/rare/magic)}] / {gold}
func roll_tc(tcn: String, mlvl: int, qmod: Dictionary = {}, depth: int = 0) -> Array:
	var out := []
	if depth > 12: return out
	var t := row("treasureclassex", "Treasure Class", tcn)
	if t.is_empty():
		var auto := _auto_tc(tcn)
		if auto.size():
			var i := _wpick(auto)
			if i >= 0: out.append({"code": auto[i][0], "q": qmod})
		elif tcn == "gld":
			out.append({"gold": maxi(1, int(mlvl * randf_range(1.2, 6.4)))})   # 근사치
		elif not base(tcn).is_empty():
			out.append({"code": tcn, "q": qmod})
		return out
	var q := qmod.duplicate()
	for k in ["Unique", "Set", "Rare", "Magic"]:
		if t.has(k): q[k] = maxi(int(q.get(k, 0)), int(t[k]))
	var items := []
	for i in range(1, 11):
		if t.has("Item%d" % i): items.append([str(t["Item%d" % i]), int(t.get("Prob%d" % i, 0))])
	var picks: int = int(t.get("Picks", 1))
	if picks < 0:   # 순서대로 정해진 횟수만큼
		var left := -picks
		for e in items:
			for _k in int(e[1]):
				if left <= 0: break
				out.append_array(_tc_entry(e[0], mlvl, q, depth)); left -= 1
	else:
		var nd: int = int(t.get("NoDrop", 0))
		var pool := items.duplicate()
		if nd > 0: pool.append(["", nd])
		for _p in picks:
			var i := _wpick(pool)
			if i < 0 or pool[i][0] == "": continue
			out.append_array(_tc_entry(pool[i][0], mlvl, q, depth))
	return out

func _tc_entry(name: String, mlvl: int, q: Dictionary, depth: int) -> Array:
	if name.begins_with("gld"): return [{"gold": maxi(1, int(mlvl * randf_range(1.2, 6.4)))}]
	if name.find(",") >= 0: name = name.split(",")[0]
	return roll_tc(name, mlvl, q, depth + 1)

## 몬스터 한 마리 처치 → 실제 아이템들
func kill_drops(mon_id: String, diff: int, mlvl: int, rank: int = 0, mf: int = 0, clvl: int = 1, tc_over: String = "") -> Array:
	var tcn: String = tc_upgrade(mon_tc(mon_id, diff, rank), mlvl) if tc_over == "" else tc_over + ("" if diff == 0 else " " + DIFF_SUF[diff])
	var res := []
	for d in roll_tc(tcn, mlvl):
		if d.has("gold"): res.append({"code": "gld", "gold": d.gold, "q": "normal"})
		else: res.append(make_item(d.code, mlvl, mf, d.q, clvl))
	return res

# ============================================================ 아이템 생성
func _ratio_row(code: String) -> Dictionary:
	var uber := tier(code) > 0
	var cls := false
	for tc in types_of(code):
		if row("itemtypes", "Code", tc).has("Class"): cls = true
	for r in tab("itemratio"):
		if int(r.get("Version", 0)) == 1 and int(r.get("Uber", 0)) == int(uber) and int(r.get("Class Specific", 0)) == int(cls): return r
	return tab("itemratio")[0]

func _qroll(base_v: int, div: int, minv: int, ilvl: int, qlvl: int, mfe: int, mod: int) -> bool:
	var c: int = (base_v - int((ilvl - qlvl) / maxi(1, div))) * 128
	c = int(c * 100 / (100 + mfe))
	c = maxi(c, minv)
	c = c - int(c * mod / 1024)
	if c <= 0: return true
	return randi() % c < 128

func _has_quality(code: String) -> bool:
	var k := base_kind(code)
	if k != "m": return true
	var ty := types_of(code)
	return ty.has("ring") or ty.has("amul") or ty.has("char") or ty.has("jewl")

## 아이템 1개 생성 (D2 품질 순서: 유니크 → 세트 → 레어 → 매직 → 상급 → 노말 → 하급)
func make_item(code: String, ilvl: int, mf: int = 0, qmod: Dictionary = {}, clvl: int = 1) -> Dictionary:
	var b := base(code)
	var it := {"code": code, "ilvl": mini(ilvl, 99), "q": "normal", "props": [], "id": true, "sock": 0, "eth": false}
	if b.has("maxstack") and b.get("stackable", 0): it.qty = int(b.get("spawnstack", b.get("minstack", 1)))
	if not _has_quality(code):
		return it
	var qlvl: int = int(b.get("level", 1))
	var r := _ratio_row(code)
	var ty := types_of(code)
	var always_magic := ty.has("ring") or ty.has("amul") or ty.has("char") or ty.has("jewl")
	var mu := mf * 250 / (mf + 250) if mf > 0 else mf
	var ms := mf * 500 / (mf + 500) if mf > 0 else mf
	var mr := mf * 600 / (mf + 600) if mf > 0 else mf
	if _qroll(r.Unique, r.UniqueDivisor, r.UniqueMin, ilvl, qlvl, mu, int(qmod.get("Unique", 0))):
		if _make_unique(it): return _finish(it)
		it.q = "rare"; _make_rare(it); return _finish(it)   # 유니크 실패 → 레어
	if _qroll(r.Set, r.SetDivisor, r.SetMin, ilvl, qlvl, ms, int(qmod.get("Set", 0))):
		if _make_set(it): return _finish(it)
		it.q = "magic"; _make_magic(it); return _finish(it)
	if _qroll(r.Rare, r.RareDivisor, r.RareMin, ilvl, qlvl, mr, int(qmod.get("Rare", 0))) and not ty.has("char"):
		it.q = "rare"; _make_rare(it); return _finish(it)
	if always_magic or _qroll(r.Magic, r.MagicDivisor, r.MagicMin, ilvl, qlvl, mf, int(qmod.get("Magic", 0))):
		it.q = "magic"; _make_magic(it); return _finish(it)
	if _qroll(r.HiQuality, r.HiQualityDivisor, 0, ilvl, qlvl, 0, 0):
		it.q = "superior"; _make_superior(it); return _finish(it)
	if _qroll(r.Normal, r.NormalDivisor, 0, ilvl, qlvl, 0, 0):
		it.q = "normal"; _normal_sockets(it); return _finish(it)
	it.q = "low"
	return _finish(it)

func _finish(it: Dictionary) -> Dictionary:
	var b := base(it.code)
	if b.get("stackable", 0) and not it.has("qty"): it.qty = int(b.get("maxstack", 1))      # 상점·상자: 가득 찬 묶음
	if b.has("durability") and not b.get("nodurability", 0):
		var dur := int(b.durability)
		if it.q == "low": dur = maxi(1, dur * 2 / 3)
		it.dur = [dur, dur]
	if b.has("minac"):
		var d := randi_range(int(b.minac), int(b.get("maxac", b.minac)))
		if it.q == "superior" or it.q in ["magic", "rare", "set", "unique"]: d = int(b.get("maxac", d))
		it.def = d
	it.id = not (it.q in ["rare", "set", "unique", "magic"])
	return it

func _alvl(it: Dictionary) -> int:
	var b := base(it.code)
	var ilvl: int = mini(int(it.ilvl), 99)
	var qlvl: int = int(b.get("level", 1))
	if qlvl > ilvl: ilvl = qlvl
	var mlv: int = int(b.get("magic lvl", 0))
	var a: int
	if mlv > 0: a = ilvl + mlv
	elif ilvl < 99 - qlvl / 2: a = ilvl - qlvl / 2
	else: a = 2 * ilvl - 99
	return clampi(a, 1, 99)

func _affix_ok(a: Dictionary, ty: Dictionary, alvl: int, rare: bool) -> bool:
	if not a.get("spawnable", 0): return false
	if rare and not a.get("rare", 0): return false
	if int(a.get("level", 0)) > alvl: return false
	if a.has("maxlevel") and int(a.maxlevel) < alvl: return false
	if not a.has("frequency") or int(a.frequency) <= 0: return false
	var ok := false
	for i in range(1, 8):
		if a.has("itype%d" % i) and ty.has(a["itype%d" % i]): ok = true
	if not ok: return false
	for i in range(1, 6):
		if a.has("etype%d" % i) and ty.has(a["etype%d" % i]): return false
	return true

func _pick_affix(tbl: String, it: Dictionary, rare: bool, used_groups: Dictionary) -> Dictionary:
	var ty := types_of(it.code)
	var al := _alvl(it)
	var pool := []
	for a in tab(tbl):
		if _affix_ok(a, ty, al, rare) and not used_groups.has(a.get("group", -1)): pool.append([a, int(a.frequency)])
	var i := _wpick(pool)
	if i < 0: return {}
	return pool[i][0]

func _add_mods(it: Dictionary, src: Dictionary, fmt: String, n: int) -> void:
	for i in range(1, n + 1):
		var code_k := fmt.replace("#", str(i))
		if not src.has(code_k + "code") and not src.has(code_k): continue
		var pc = src.get(code_k + "code", src.get(code_k))
		var par = src.get(code_k + "param", src.get(fmt.replace("#", str(i)).replace("prop", "par"), null))
		var mn = src.get(code_k + "min", src.get(fmt.replace("#", str(i)).replace("prop", "min")))
		var mx = src.get(code_k + "max", src.get(fmt.replace("#", str(i)).replace("prop", "max")))
		it.props.append_array(roll_prop(str(pc), par, mn, mx))

func _apply_affix(it: Dictionary, a: Dictionary) -> void:
	for i in range(1, 4):
		if a.has("mod%dcode" % i):
			it.props.append_array(roll_prop(str(a["mod%dcode" % i]), a.get("mod%dparam" % i), a.get("mod%dmin" % i), a.get("mod%dmax" % i)))

func _make_magic(it: Dictionary) -> void:
	var hp := randf() < .5; var hs := randf() < .5
	if not hp and not hs:
		if randf() < .5: hp = true
		else: hs = true
	var g := {}
	if hp:
		var a := _pick_affix("magicprefix", it, false, g)
		if a.size(): it.pre = a.Name; g[a.get("group", -2)] = 1; _apply_affix(it, a)
	if hs:
		var a := _pick_affix("magicsuffix", it, false, g)
		if a.size(): it.suf = a.Name; g[a.get("group", -3)] = 1; _apply_affix(it, a)
	_auto_mods(it)

func _make_rare(it: Dictionary) -> void:
	var n := randi_range(3, 6)
	var ty := types_of(it.code)
	if ty.has("jewl"): n = mini(n, 4)
	var g := {}; var np := 0; var ns := 0
	it.affixes = []
	for _i in n:
		var want_p := (np < 3) and (ns >= 3 or randf() < .5)
		var a := _pick_affix("magicprefix" if want_p else "magicsuffix", it, true, g)
		if a.is_empty(): continue
		g[a.get("group", -1)] = 1; _apply_affix(it, a); it.affixes.append(a.Name)
		if want_p: np += 1
		else: ns += 1
	var rp := tab("rareprefix"); var rs := tab("raresuffix")
	it.rn = [rp[randi() % rp.size()].get("name", ""), rs[randi() % rs.size()].get("name", "")]
	_auto_mods(it)

func _auto_mods(it: Dictionary) -> void:   # 서클릿 등 자동 접사 (automagic)
	var b := base(it.code)
	if not b.has("auto prefix"): return
	var grp = b["auto prefix"]
	var pool := []
	for a in tab("automagic"):
		if a.get("group") == grp and int(a.get("level", 0)) <= int(it.ilvl) and a.get("spawnable", 0): pool.append([a, int(a.get("frequency", 1))])
	var i := _wpick(pool)
	if i >= 0: _apply_affix(it, pool[i][0])

func _make_unique(it: Dictionary) -> bool:
	var pool := []
	for u in tab("uniqueitems"):
		if u.get("code", "") == it.code and u.get("spawnable", 0) and int(u.get("lvl", 0)) <= int(it.ilvl):
			pool.append([u, int(u.get("rarity", 1))])
	var i := _wpick(pool)
	if i < 0: return false
	var u: Dictionary = pool[i][0]
	it.q = "unique"; it.uniq = u.index
	_add_mods(it, u, "prop#", 12)
	return true

func _make_set(it: Dictionary) -> bool:
	var pool := []
	for u in tab("setitems"):
		if u.get("item", "") == it.code and u.get("spawnable", 0) and int(u.get("lvl", 0)) <= int(it.ilvl):
			pool.append([u, int(u.get("rarity", 1))])
	var i := _wpick(pool)
	if i < 0: return false
	var u: Dictionary = pool[i][0]
	it.q = "set"; it.set_item = u.index; it.set_name = u.get("set", "")
	_add_mods(it, u, "prop#", 9)
	return true

func _make_superior(it: Dictionary) -> void:
	var ty := types_of(it.code)
	var pool := []
	for qi in tab("qualityitems"):
		var ok := false
		if ty.has("weap") and (qi.get("weapon", 0) or qi.get("weap", 0)): ok = true
		if ty.has("shld") and qi.get("shield", 0): ok = true
		if (ty.has("tors") or ty.has("helm") or ty.has("glov") or ty.has("boot") or ty.has("belt") or ty.has("pelt") or ty.has("phlm") or ty.has("circ")) and qi.get("armor", 0): ok = true
		if ok: pool.append(qi)
	if pool.size():
		var qi: Dictionary = pool[randi() % pool.size()]
		for i in range(1, 3):
			if qi.has("mod%dcode" % i):
				it.props.append_array(roll_prop(str(qi["mod%dcode" % i]), qi.get("mod%dparam" % i), qi.get("mod%dmin" % i), qi.get("mod%dmax" % i)))

func _normal_sockets(it: Dictionary) -> void:
	pass   # TODO(4단계): 노말 소켓 아이템 확률

## 속성 코드(properties.txt) → 능력치 목록 [{s, v, p}]
func roll_prop(pc: String, par, mn, mx) -> Array:
	var p := row("properties", "code", pc)
	var out := []
	if p.is_empty(): return out
	var lo := int(mn) if mn != null else 0
	var hi := int(mx) if mx != null else lo
	if hi < lo: var t := lo; lo = hi; hi = t
	var val := randi_range(lo, hi)
	for i in range(1, 8):
		if not p.has("func%d" % i): continue
		var f: int = int(p["func%d" % i])
		var st: String = str(p.get("stat%d" % i, ""))
		match f:
			5: out.append({"s": "mindamage", "v": val})
			6: out.append({"s": "maxdamage", "v": val})
			7: out.append({"s": "item_maxdamage_percent", "v": val}); out.append({"s": "item_mindamage_percent", "v": val})
			15: out.append({"s": st, "v": lo})
			16: out.append({"s": st, "v": hi})
			17: out.append({"s": st, "v": int(par) if par != null else val, "perlvl": true})
			11, 19: out.append({"s": st, "v": lo, "v2": hi, "p": par})
			10, 21, 22: out.append({"s": st, "v": val, "p": par})
			14: out.append({"s": "item_numsockets", "v": val})
			20: out.append({"s": "item_indesctructible", "v": 1})
			23: out.append({"s": "ethereal", "v": 1})
			3: out.append({"s": st, "v": val})
			_:
				if st != "": out.append({"s": st, "v": val, "p": par})
	return out

# ============================================================ 표시
const PCT_STATS := ["item_maxdamage_percent", "item_armor_percent", "item_magicbonus", "item_goldbonus", "fireresist", "coldresist",
	"lightresist", "poisonresist", "magicresist", "damageresist", "maxfireresist", "maxcoldresist", "maxlightresist", "maxpoisonresist",
	"item_fasterattackrate", "item_fastercastrate", "item_fastergethitrate", "item_fasterblockrate", "item_fastermovevelocity",
	"lifedrainmindam", "manadrainmindam", "item_crushingblow", "item_deadlystrike", "item_openwounds", "toblock", "item_tohit_percent",
	"item_req_percent", "item_demondamage_percent", "item_undeaddamage_percent", "item_pierce", "item_maxhp_percent", "item_maxmana_percent",
	"item_absorbfire_percent", "item_absorbcold_percent", "item_absorblight_percent", "item_damagetargetac", "item_reducedprices",
	"item_addexperience", "passive_fire_mastery", "passive_ltng_mastery", "passive_cold_mastery", "passive_pois_mastery",
	"passive_fire_pierce", "passive_ltng_pierce", "passive_cold_pierce", "passive_pois_pierce", "item_attackertakesdamage_percent"]
const ELEM_DMG := ["firemindam", "firemaxdam", "coldmindam", "coldmaxdam", "lightmindam", "lightmaxdam", "poisonmindam", "poisonmaxdam", "magicmindam", "magicmaxdam"]
const SKIP_STATS := ["item_mindamage_percent", "item_numsockets", "ethereal", "firelength", "coldlength", "poisonlength", "poison_count"]

func item_name(it: Dictionary) -> String:
	if it.code == "gld": return "%d 금화" % it.get("gold", 0)
	var bn := base_name(it.code)
	match it.q:
		"unique": return nm("unique", it.uniq)
		"set": return nm("set", it.set_item)
		"rare": return nm("rarepre", it.rn[0]) + " " + nm("raresuf", it.rn[1])
		"magic":
			var n := bn
			if it.has("suf"): n = nm("suffix", it.suf) + " " + n      # 앞말 + 뒷말 + 밑감 (예: 짙은 불막이 힘샘의 손도끼)
			if it.has("pre"): n = nm("prefix", it.pre) + " " + n
			return n
		"superior": return "공들인 " + bn
		"low": return "허름한 " + bn
	if it.has("rw"): return nm("runeword", it.rw)
	return bn

const QCOL := {"low": "#8a8a8a", "normal": "#e6e0d0", "superior": "#e6e0d0", "magic": "#6f86ff", "rare": "#f2e34c", "set": "#3ce03c", "unique": "#c7b377", "craft": "#ffa000", "rw": "#c7b377"}
func item_color(it: Dictionary) -> String:
	if it.has("rw"): return QCOL.rw
	if it.has("sock") and it.sock > 0 and it.q == "normal": return "#8a8a8a"
	return QCOL.get(it.q, "#e6e0d0")

## 능력치 한 줄
func stat_line(st: Dictionary, clvl: int = 1) -> String:
	var sname: String = st.s
	if sname in SKIP_STATS: return ""
	var isc := row("itemstatcost", "Stat", sname)
	var v: int = int(st.v)
	if st.get("perlvl", false):
		var shown := int(v * clvl / 8)
		var lab := s(isc.get("descstrpos", sname))
		return "%s +%d %s" % [lab, shown, s(isc.get("descstr2", "t121"))]
	match sname:
		"item_maxdamage_percent": return "피해 +%d%%" % v
		"item_addskill_tab", "item_skillonhit", "item_skillongethit", "item_skillonattack", "item_skillonkill", "item_skillondeath", "item_skillonlevelup", "item_charged_skill", "item_aura", "item_singleskill", "item_nonclassskill", "item_addclassskills":
			return _skill_line(sname, st, isc)
	var lab2 := s(isc.get("descstrpos" if v >= 0 else "descstrneg", sname))
	if lab2.find("%d") >= 0:
		return lab2.replace("%+d", "%+d" % v).replace("%d", str(v)).replace("%%", "%")
	var pct := "%" if sname in PCT_STATS else ""
	return "%s %s%d%s" % [lab2, "+" if v >= 0 else "", v, pct]

func _skill_line(sname: String, st: Dictionary, isc: Dictionary) -> String:
	var par = st.get("p")
	var sk := _skill_by_par(par)
	var nm_s := skill_name(sk) if sk != "" else str(par)
	match sname:
		"item_singleskill", "item_nonclassskill": return "%s +%d" % [nm_s, int(st.v)]
		"item_addclassskills":
			var ci := int(par) if par != null else 0
			var cls: String = ["ama", "sor", "nec", "pal", "bar", "dru", "ass", "war"][clampi(ci, 0, 7)]
			return "%s 기술 +%d" % [class_name_ko(cls), int(st.v)]
		"item_aura": return "차고 있으면 %d레벨 %s" % [int(st.v), nm_s]
		"item_charged_skill": return "%d레벨 %s (%d회 충전)" % [int(st.get("v2", 1)), nm_s, int(st.v)]
		"item_addskill_tab": return "기술 갈래 +%d" % int(st.v)
	return "%d%% 확률로 %d레벨 %s 시전" % [int(st.v), int(st.get("v2", 1)), nm_s]

func _skill_by_par(par) -> String:
	if par == null: return ""
	var s2 := str(par)
	if s2.is_valid_float():                 # JSON 숫자는 44.0 처럼 들어옴 → 정수로
		return str(row("skills", "Id", int(float(s2))).get("skill", ""))
	return s2

## 툴팁용 줄 목록 [[텍스트, 색]]
func item_lines(it: Dictionary, clvl: int = 1) -> Array:
	var out := []
	var col := item_color(it)
	out.append([item_name(it), col])
	if it.q in ["unique", "set", "rare", "magic"] or it.has("rw"):
		if it.q != "magic": out.append([base_name(it.code), col])
	if it.code == "gld": return out
	var b := base(it.code)
	if base_kind(it.code) == "w" and (b.has("mindam") or b.has("2handmindam")):
		var mn := int(b.get("mindam", b.get("2handmindam", 0))); var mx := int(b.get("maxdam", b.get("2handmaxdam", 0)))
		var ed := 0; var addmin := 0; var addmax := 0
		for st in it.props:
			if st.s == "item_maxdamage_percent": ed += int(st.v)
			if st.s == "mindamage": addmin += int(st.v)
			if st.s == "maxdamage": addmax += int(st.v)
		mn = int(mn * (100 + ed) / 100) + addmin; mx = int(mx * (100 + ed) / 100) + addmax
		out.append(["%s %d - %d" % ["양손 피해:" if b.get("2handed", 0) else "한손 피해:", mn, maxi(mn, mx)], "#ffffff"])
	if it.has("def"):
		var d: int = it.def
		for st in it.props:
			if st.s == "item_armor_percent": d = int(d * (100 + int(st.v)) / 100)
			if st.s == "armorclass": d += int(st.v)
		out.append(["방어: %d" % d, "#ffffff"])
	if it.has("dur"): out.append(["내구력: %d / %d" % [it.dur[0], it.dur[1]], "#ffffff"])
	if it.has("qty"): out.append(["수량: %d / %d" % [int(it.qty), int(base(it.code).get("maxstack", it.qty))], "#ffffff"])
	if b.get("reqstr", 0): out.append(["착용 가능한 힘: %d" % int(b.reqstr), "#ffffff"])
	if b.get("reqdex", 0): out.append(["착용 가능한 날램: %d" % int(b.reqdex), "#ffffff"])
	var rl := req_level(it)
	if rl > 1: out.append(["착용 가능한 레벨: %d" % rl, "#ffffff"])
	if not it.id:
		out.append(["미확인", "#e2554a"]); return out
	var lines := []
	var minmax := {}
	for st in it.props:
		if st.s in ["mindamage", "maxdamage"]:
			if base_kind(it.code) != "w": lines.append([125, ("최소" if st.s == "mindamage" else "최대") + " 피해 +%d" % int(st.v)])
			continue
		if st.s in ELEM_DMG:
			var key: String = st.s.replace("mindam", "").replace("maxdam", "")
			if not minmax.has(key): minmax[key] = [0, 0]
			if st.s.ends_with("mindam"): minmax[key][0] += int(st.v)
			else: minmax[key][1] += int(st.v)
			continue
		var t := stat_line(st, clvl)
		if t != "": lines.append([int(row("itemstatcost", "Stat", st.s).get("descpriority", 0)), t])
	for k in minmax:
		var e = {"fire": "파이어", "cold": "콜드", "light": "라이트닝", "poison": "포이즌", "magic": "마법"}.get(k, k)
		lines.append([110, "%d - %d %s 피해 추가" % [minmax[k][0], maxi(minmax[k][0], minmax[k][1]), e]])
	lines.sort_custom(func(a, c): return a[0] > c[0])
	for l in lines: out.append([l[1], "#6f86ff"])
	if it.get("eth", false): out.append(["에테리얼 (수리 불가)", "#6f86ff"])
	if int(it.get("sock", 0)) > 0: out.append(["홈 (%d)" % int(it.sock), "#6f86ff"])
	return out

func req_level(it: Dictionary) -> int:
	var b := base(it.code)
	var r: int = int(b.get("levelreq", 0))
	match it.q:
		"unique": r = maxi(r, int(row("uniqueitems", "index", it.uniq).get("lvl req", 0)))
		"set": r = maxi(r, int(row("setitems", "index", it.set_item).get("lvl req", 0)))
	for n in ["pre", "suf"]:
		if it.has(n):
			for t in ["magicprefix", "magicsuffix"]:
				for a in tab(t):
					if a.get("Name") == it[n]: r = maxi(r, int(a.get("levelreq", 0))); break
	return maxi(1, r)

# ============================================================ 성장
func exp_for(level: int, cls: String = "bar") -> int:   # 해당 레벨에 도달하는 데 필요한 누적 경험치
	var e := row("experience", "Level", level - 1)
	return int(e.get(cls, 0))

func char_row(cls: String) -> Dictionary:
	return row("charstats", "class", cls)

# ============================================================ 스킬 계산식 (skills.txt calc 문자열)
## 지원: 숫자, + - * / ( ), min/max, lnXY, dmXY, parN, lvl, blvl, skill('이름'.blvl/.lvl), 단항 -
## ctx: {"row": skills 행, "lvl": 스킬 레벨(장비 포함), "blvl": 투자 레벨, "sk": Callable(이름, "blvl"/"lvl") -> int}
func calc(expr, ctx: Dictionary) -> float:
	if expr == null: return 0.0
	if expr is float or expr is int: return float(expr)
	var s: String = str(expr).replace("\"", "").strip_edges()
	if s == "": return 0.0
	var p := {"s": s, "i": 0, "ctx": ctx}
	return _c_expr(p)

func _c_ws(p: Dictionary) -> void:
	while p.i < p.s.length() and p.s[p.i] == " ": p.i += 1

func _c_expr(p: Dictionary) -> float:
	var v := _c_term(p)
	while true:
		_c_ws(p)
		if p.i >= p.s.length(): break
		var c: String = p.s[p.i]
		if c == "+": p.i += 1; v += _c_term(p)
		elif c == "-": p.i += 1; v -= _c_term(p)
		else: break
	return v

func _c_term(p: Dictionary) -> float:
	var v := _c_unary(p)
	while true:
		_c_ws(p)
		if p.i >= p.s.length(): break
		var c: String = p.s[p.i]
		if c == "*": p.i += 1; v *= _c_unary(p)
		elif c == "/":
			p.i += 1; var d := _c_unary(p)
			v = float(int(v / d)) if d != 0 else 0.0     # D2는 정수 나눗셈
		else: break
	return v

func _c_unary(p: Dictionary) -> float:
	_c_ws(p)
	if p.i < p.s.length() and p.s[p.i] == "-": p.i += 1; return -_c_unary(p)
	if p.i < p.s.length() and p.s[p.i] == "+": p.i += 1; return _c_unary(p)
	return _c_atom(p)

func _c_atom(p: Dictionary) -> float:
	_c_ws(p)
	var s: String = p.s
	if p.i >= s.length(): return 0.0
	var c: String = s[p.i]
	if c == "(":
		p.i += 1; var v := _c_expr(p); _c_ws(p)
		if p.i < s.length() and s[p.i] == ")": p.i += 1
		return v
	if c.is_valid_int():
		var j: int = p.i
		while j < s.length() and (s[j].is_valid_int() or s[j] == "."): j += 1
		var v := float(s.substr(p.i, j - p.i)); p.i = j
		return v
	var j2: int = p.i
	while j2 < s.length() and (s[j2].is_valid_identifier() or s[j2].is_valid_int() or s[j2] == "_"): j2 += 1
	var id := s.substr(p.i, j2 - p.i); p.i = j2
	var ctx: Dictionary = p.ctx
	var r: Dictionary = ctx.get("row", {})
	var lvl: int = int(ctx.get("lvl", 1))
	var par := func(n: int) -> float: return float(r.get("Param%d" % n, 0))
	if id == "skill":
		# skill('Name'.blvl)
		_c_ws(p); if s[p.i] == "(": p.i += 1
		var q1 := s.find("'", p.i); var q2 := s.find("'", q1 + 1)
		var nm := s.substr(q1 + 1, q2 - q1 - 1)
		var dot := s.find(".", q2); var cl := s.find(")", dot)
		var what := s.substr(dot + 1, cl - dot - 1)
		p.i = cl + 1
		var f: Callable = ctx.get("sk", Callable())
		return float(f.call(nm, what)) if f.is_valid() else 0.0
	if id == "min" or id == "max":
		_c_ws(p); p.i += 1
		var a := _c_expr(p); _c_ws(p); p.i += 1   # ,
		var b := _c_expr(p); _c_ws(p); p.i += 1   # )
		return minf(a, b) if id == "min" else maxf(a, b)
	if id == "lvl": return float(lvl)
	if id == "blvl": return float(ctx.get("blvl", lvl))
	if id.begins_with("par") and id.length() == 4: return par.call(int(id[3]))
	if id.length() == 4 and (id.begins_with("ln") or id.begins_with("dm")):
		var a: float = par.call(int(id[2])); var b: float = par.call(int(id[3]))
		if id.begins_with("ln"): return a + (lvl - 1) * b
		return a + float(int((b - a) * int(110 * lvl / (lvl + 6)) / 100))
	return 0.0

## 직업 스킬 목록 (스킬트리 배치 포함)
func class_skills(cls: String) -> Array:
	var out := []
	for r in tab("skills"):
		if r.get("charclass", "") != cls: continue
		var d := row("skilldesc", "skilldesc", r.get("skilldesc", ""))
		out.append({"key": r.skill, "id": int(r.get("Id", 0)), "row": r, "tab": int(d.get("SkillPage", 1)) - 1,
			"r": int(d.get("SkillRow", 1)) - 1, "c": int(d.get("SkillColumn", 1)) - 1, "req": int(r.get("reqlevel", 1)),
			"passive": r.has("passivestat1") or r.get("passive", 0) == 1, "pre_keys": [r.get("reqskill1"), r.get("reqskill2"), r.get("reqskill3")].filter(func(x): return x != null)})
	return out

# ============================================================ 상인 (weapons/armor/misc.txt 의 <상인>Min/Max·MagicMin/Max 열)
## 상인 진열품: 노말 Min~Max 개, 매직 MagicMin~MagicMax 개. 아이템 레벨 = 캐릭터 레벨 + 5 (원칙 상점 규칙)
func vendor_stock(v: String, clvl: int) -> Array:
	var out := []
	var il := mini(99, clvl + 5)
	for t in ["weapons", "armor", "misc"]:
		for r in tab(t):
			var code := str(r.get("code", ""))
			if code == "" or code in ["hp1", "mp1", "tsc", "isc", "key"]: continue   # 물약·주문서는 버튼으로 판매
			var nmin := int(r.get(v + "Min", 0)); var nmax := int(r.get(v + "Max", 0))
			var mmin := int(r.get(v + "MagicMin", 0)); var mmax := int(r.get(v + "MagicMax", 0))
			if nmax <= 0 and mmax <= 0: continue
			if int(r.get("level", 1)) > il: continue
			for i in randi_range(nmin, maxi(nmin, nmax)):
				var d := {"code": code, "ilvl": il, "q": "normal", "props": [], "id": true, "sock": 0, "eth": false}
				out.append(_finish(d))
			for i in randi_range(mmin, maxi(mmin, mmax)):
				var d := {"code": code, "ilvl": il, "q": "magic", "props": [], "id": true, "sock": 0, "eth": false}
				_make_magic(d); var f := _finish(d); f.id = true; out.append(f)      # 상점 물건은 감정된 상태
	out.shuffle()
	return out

## 도박 목록: 반지·목걸이·서클릿 + 캐릭터 레벨 이하 장비 베이스 (노말 → 익셉셔널 → 엘리트 순으로 열림)
func gamble_list(clvl: int) -> Array:
	var pool := []
	for t in ["weapons", "armor"]:
		for r in tab(t):
			var c := str(r.get("code", ""))
			if c == "" or c == "ci0" or not int(r.get("spawnable", 0)) or int(r.get("gamble cost", 0)) <= 0: continue
			if int(r.get("level", 1)) <= maxi(1, clvl): pool.append(c)
	pool.shuffle()
	return ["rin", "amu", "ci0"] + pool.slice(0, 21)

## 원칙 도박: 아이템 레벨 = 캐릭터 레벨 −5~+4, 대부분 매직 · 레어 약 10% · 세트/유니크 아주 드묾. 감정된 상태로 나옴
func gamble_roll(code: String, clvl: int) -> Dictionary:
	var il := clampi(clvl + randi_range(-5, 4), 1, 99)
	var x := randf(); var d: Dictionary
	if x < .0005: d = make_item(code, il, 0, {"Unique": 1024}, clvl)
	elif x < .0015: d = make_item(code, il, 0, {"Set": 1024}, clvl)
	elif x < .1015: d = make_item(code, il, 0, {"Rare": 1024}, clvl)
	else:
		d = {"code": code, "ilvl": il, "q": "magic", "props": [], "id": true, "sock": 0, "eth": false}
		_make_magic(d); d = _finish(d)
	d.id = true
	return d

func gamble_price(code: String, clvl: int) -> int:
	var b := base(code)
	var gc := int(b.get("gamble cost", 0))     # 원칙 gamble cost 열 (반지 50000, 모자 3016 …)
	if gc <= 0: gc = int(b.get("cost", 100)) * 8
	return maxi(100, int(gc * (0.25 + 0.75 * clampf(clvl / 70.0, 0, 1))))
