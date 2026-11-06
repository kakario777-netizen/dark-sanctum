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
const TOWN_FIRE := Vector2(19.0, 16.0)
const TOWN_PORTAL := Vector2(18.5, 20.5)
const CFG_PATH := "user://emberfall_cfg.json"
var cfg := {"persp":1,"shadow":1,"hq":1,"bgm":7,"sfx":8,"skin":0}
signal cfg_changed
func save_cfg() -> void:
	var f := FileAccess.open(CFG_PATH, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(cfg))
	cfg_changed.emit()
func load_cfg() -> void:
	if not FileAccess.file_exists(CFG_PATH): return
	var j = JSON.parse_string(FileAccess.open(CFG_PATH, FileAccess.READ).get_as_text())
	if j is Dictionary:
		for k in j: cfg[k] = int(j[k])

func new_player() -> Dictionary:
	return {"lvl":1,"exp":0,"gold":20,"base":{"str":30,"dex":20,"vit":25,"ene":10},"sp":0,"kp":1,"sk":[0,0,0,0,0,0,0,0],"inv":[],"stash":[],"eq":{},
		"pot":{"h":4,"m":3},"maxFloor":0,"wps":[],"q":{"den":0,"boss":0},"merc":null,"life":55.0,"mana":10.0,"st":{}}

func reset_pl() -> void:
	pl = {"x":0.0,"y":0.0,"r":.32,"fx":0.0,"fy":1.0,"walk":0.0,"swing":0.0,"swingMax":.3,"spin":0.0,"actT":0.0,"chase":null,"chaseAct":null,
		"cast":null,"leap":null,"buff":null,"heal":null,"mheal":null,"hitT":0.0,"blockT":0.0,"dead":false,"goto":null,"ptile":-1,"castA":0.0,"mvT":-9.0,"deadAt":0.0}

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

func list_chars(sandbox := false) -> Array:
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
			"diff": int(p.get("diff", 0)), "dmax": int(p.get("dmax", 0)), "act": int(p.get("act", 1)), "time": float(j.get("time", 0))})
	out.sort_custom(func(a, b): return a.time > b.time)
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

## 저장된 캐릭터: 난이도 선택 후 시작
func start_slot(id: String, diff: int) -> void:
	slot = id
	start(true)
	P.diff = clampi(diff, 0, int(P.get("dmax", 0)) if not P.get("sandbox", false) else 2)
	save_game()

# ================= lifecycle =================
func start(cont: bool) -> void:
	areas = {}; town = {}; portal = null
	reset_pl()
	if cont and load_game():
		pass
	else:
		P = new_player(); D.UID = 1
		P.name = pending.get("name", "방랑자"); P.cls = pending.get("cls", "bar")
		P.diff = int(pending.get("diff", 0)); P.dmax = P.diff; P.act = 1
		P.sandbox = bool(pending.get("sandbox", false))
		if int(pending.get("lvl", 1)) > 1:
			P.lvl = int(pending.lvl); P.sp = (P.lvl - 1) * 5; P.kp = P.lvl - 1
			P.exp = DB.exp_for(P.lvl, P.cls)
		recalc()
		P.eq.weapon = D.mk_item("sword", 0, 1); P.eq.armor = D.mk_item("quilt", 0, 1)
		recalc(); P.life = P.st.maxLife; P.mana = P.st.maxMana
	for k in ["raven","smith","den","boss"]:
		if not P.q.has(k): P.q[k] = 0
	running = true
	merc = {}
	if P.merc != null and P.merc.get("hired"): mk_merc()
	stock = []
	travel(0, "start")
	if not cont: toast("동쪽 길을 따라 잿빛 들판으로 나가세요")

func has_save() -> bool: return slot != "" and FileAccess.file_exists(CHAR_DIR + slot + ".json")

func save_game() -> void:
	if P.is_empty(): return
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
	P = new_player()
	for k in j.P: P[k] = j.P[k]
	# JSON numbers come back as float — normalise the integer fields we index with
	for k in ["lvl","exp","gold","sp","kp","maxFloor","diff","dmax","act"]:
		if P.has(k): P[k] = int(P[k])
	if not P.has("name"): P.name = "방랑자"
	if not P.has("cls"): P.cls = "bar"
	for k in ["diff","dmax"]:
		if not P.has(k): P[k] = 0
	if not P.has("act"): P.act = 1
	for k in P.base: P.base[k] = int(P.base[k])
	P.sk = P.sk.map(func(v): return int(v))
	while P.sk.size() < D.SK.size(): P.sk.append(0)
	P.pot = {"h":int(P.pot.h),"m":int(P.pot.m)}
	P.wps = P.wps.map(func(v): return int(v))
	for k in P.q: P.q[k] = int(P.q[k])
	for it in P.inv: _fix_item(it)
	for it in P.stash: _fix_item(it)
	for s in P.eq: _fix_item(P.eq[s])
	if P.merc != null:
		if not P.merc.has("eq"): P.merc.eq = {}
		for s in P.merc.eq: _fix_item(P.merc.eq[s])
	if P.has("imbue"): P.imbue = int(P.imbue)
	D.UID = int(j.get("uid", 1000)) + 1
	recalc()
	return true

func _fix_item(it: Dictionary) -> void:
	for k in ["id","r","il","req","def","sk","rn","gx","gy"]:
		if it.has(k): it[k] = int(it[k])
	if it.has("so"): it.so = it.so.map(func(v): return int(v))
	for k in it.m: it.m[k] = int(it.m[k])

func toast(t: String) -> void: toast_msg.emit(t)

# ================= stats =================
func recalc() -> void:
	var m := {}
	var df := 0; var blk := 0
	for s in P.eq:
		var it: Dictionary = P.eq[s]
		for k in it.m:
			if k != "ed" and k != "maxd" and k != "edef": m[k] = m.get(k, 0) + it.m[k]
		if it.has("def"): df += D.def_of(it)
		if D.BASES[it.b].has("blk"): blk += D.BASES[it.b].blk
	var st := {}
	st.str = P.base.str + m.get("str", 0); st.dex = P.base.dex + m.get("dex", 0); st.vit = P.base.vit + m.get("vit", 0); st.ene = P.base.ene
	st.maxLife = roundi(55 + (P.lvl-1)*2 + (st.vit-25)*4 + m.get("life", 0))
	st.maxMana = roundi(10 + (P.lvl-1) + (st.ene-10) + m.get("mana", 0))
	var mn := 1; var mx := 2; var spd := .48
	if P.eq.has("weapon"):
		var dm := D.dmg_of(P.eq.weapon); mn = dm[0]; mx = dm[1]; spd = D.BASES[P.eq.weapon.b].spd
	var sb: float = 1 + st.str / 100.0
	# passive skills (D2 barbarian masteries)
	var pl_ws := _sk(4); var pl_is := _sk(5); var pl_sp := _sk(6); var pl_nr := _sk(7)
	if pl_ws: sb += (20 + 8*pl_ws) / 100.0
	st.dmin = maxi(1, int(floor(mn*sb))); st.dmax = maxi(st.dmin, int(floor(mx*sb)))
	st.fmax = m.get("fdmg", 0); st.fmin = int(ceil(st.fmax / 2.0))
	st.ar = maxi(10, (st.dex-7)*5 + m.get("ar", 0) + (25 + 10*pl_ws if pl_ws else 0))
	st.ias = m.get("ias", 0); st.aspd = spd * (1 - minf(.45, float(st.ias)/(st.ias+120)*1.3))
	st.def = roundi((df + st.dex/4.0) * (1 + (30 + 10*pl_is)/100.0 if pl_is else 1.0))
	st.blk = clampf(blk + m.get("blk", 0) + (st.dex-15)*.25, 0, 75) if P.eq.has("shield") else 0.0
	var ar: int = m.get("allres", 0) + (12 + 4*pl_nr if pl_nr else 0)
	st.res = {"f":mini(75, m.get("fres", 0)+ar),"c":mini(75, m.get("cres", 0)+ar),"l":mini(75, m.get("lres", 0)+ar)}
	st.mf = m.get("mf", 0); st.leech = m.get("leech", 0); st.fr = m.get("fr", 0) + (mini(40, 13 + 2*pl_sp) if pl_sp else 0); st.regen = m.get("regen", 0); st.allskill = m.get("allskill", 0)
	P.st = st
	P.life = minf(P.life, st.maxLife); P.mana = minf(P.mana, st.maxMana)

func _sk(i: int) -> int: return P.sk[i] + P.get("st", {}).get("allskill", 0) if i < P.sk.size() and P.sk[i] > 0 else 0
func sk_lv(i: int) -> int: return P.sk[i] + P.st.allskill if P.sk[i] > 0 else 0
func shr(k: String) -> bool: return P.has("shr") and P.shr != null and P.shr.k == k and P.shr.t > 0
func buff_def() -> float: return (1 + (50 + 10*pl.buff.lv)/100.0 if pl.buff else 1.0) * (2.0 if shr("def") else 1.0)
func buff_dmg() -> float: return (1 + (8 + 3*pl.buff.lv)/100.0 if pl.buff else 1.0) * (1.5 if shr("dmg") else 1.0)

## Phase-1 stand-in for the skill tree panel: spend skill points automatically in D2 order.
func auto_skills() -> void:
	while P.kp > 0:
		var best := -1
		for i in D.SK.size():
			var s: Dictionary = D.SK[i]
			if P.lvl < s.req: continue
			if s.pre >= 0 and P.sk[s.pre] == 0: continue
			if P.sk[i] == 0: best = i; break
		if best < 0:
			for i in [2, 0, 3, 1]:
				if P.sk[i] > 0 and P.lvl >= D.SK[i].req: best = i; break
		if best < 0: return
		P.sk[best] += 1; P.kp -= 1
	# stat points: D2-ish auto split until the stat panel arrives
	while P.sp > 0:
		var k := "str" if P.sp % 3 == 0 else ("vit" if P.sp % 3 == 1 else "dex")
		P.base[k] += 1; P.sp -= 1
	recalc()

# ================= grid / inventory =================
const INV := Vector2i(10, 4)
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

# ================= areas =================
func mk_area(kind: String, f := 0) -> Dictionary:
	var a := {"kind":kind,"floor":f,"mons":[],"loot":[],"proj":[],"npcs":[],"objs":[],"decals":[],"noExit":false,"wp":false}
	if kind == "town":
		a.th = "town"; a.map = MapGen.gen_town(); a.name = "재의 야영지"; a.sub = "안전 지대"
		var F := TOWN_FIRE
		a.npcs = [{"k":"merchant","n":"상인 오르사","x":F.x-6.5,"y":F.y-4.0},{"k":"stash","n":"보관함","x":F.x+.0,"y":F.y-4.6},{"k":"wp","n":"길목석","x":F.x+6.5,"y":F.y-3.5},
			{"k":"fire","n":"","x":F.x,"y":F.y},{"k":"elder","n":"촌장 아르벤","x":F.x-6.0,"y":F.y+3.5},{"k":"captain","n":"용병대장 카이라","x":F.x+6.0,"y":F.y+3.5},{"k":"smith","n":"대장장이 그라엔","x":F.x-2.5,"y":F.y-6.8}]
	else:
		var fi := D.floor_info(f)
		a.th = fi.th; a.name = fi.name; a.sub = fi.sub
		a.map = MapGen.gen(fi.th, not D.SIDE.has(f))
		if D.SIDE.has(f):
			a.noExit = true
			var st: Vector2 = a.map.stairs
			a.map.t[int(st.y)*a.map.W + int(st.x)] = 1
		for k in D.SIDE:
			if D.SIDE[k].from == f:
				var rs: Array = a.map.rooms.filter(func(r): return r != a.map.rooms[0] and r != a.map.far)
				var r: Dictionary = rs[rs.size()/2] if not rs.is_empty() else a.map.rooms[1]
				a.map.t[r.cy*a.map.W + r.cx] = 4
				a.map.cave = {"x":r.cx+.5,"y":r.cy+.5,"to":k}
		a.wp = D.is_wp(f)
		if a.wp: a.npcs.append({"k":"wp","n":"길목석","x":a.map.wpPos.x,"y":a.map.wpPos.y})
		populate(a)
	a.exp = PackedByteArray(); a.exp.resize(a.map.W * a.map.H)
	return a

func tile_at_a(a: Dictionary, x: float, y: float) -> int:
	var m: Dictionary = a.map
	var ix := int(floor(x)); var iy := int(floor(y))
	if ix < 0 or iy < 0 or ix >= m.W or iy >= m.H: return 0
	return m.t[iy*m.W + ix]
func tile_at(x: float, y: float) -> int: return tile_at_a(area, x, y)
func free_at_a(a: Dictionary, x: float, y: float, r: float) -> bool:
	return tile_at_a(a, x-r, y-r) != 0 and tile_at_a(a, x+r, y-r) != 0 and tile_at_a(a, x-r, y+r) != 0 and tile_at_a(a, x+r, y+r) != 0
func free_at(x: float, y: float, r: float) -> bool: return free_at_a(area, x, y, r)
func try_move(e: Dictionary, dx: float, dy: float) -> void:
	if free_at(e.x+dx, e.y, e.r): e.x += dx
	if free_at(e.x, e.y+dy, e.r): e.y += dy

func spawn(a: Dictionary, type: String, L: int, rank: int, x: float, y: float, gid: int) -> Dictionary:
	var t: Dictionary = D.MON[type]
	var lvl := L + (2 if rank == 1 else (3 if rank == 2 else 0))
	var hp: float = t.hp * (1 + .33*(lvl-1)) * (3 if rank == 1 else (4 if rank == 2 else 1))
	var d: Array = [t.d[0]*(1+.2*(lvl-1)), t.d[1]*(1+.2*(lvl-1))]
	if rank: d = [d[0]*1.25, d[1]*1.25]
	var m := {"type":type,"t":t,"lvl":lvl,"rank":rank,"x":x,"y":y,"r":t.r*(1.15 if rank else 1.0),"hp":hp,"maxhp":hp,"d":d,"ar":12+lvl*10,"def":3+lvl*5,
		"spd":t.spd*(1.15 if rank == 1 else 1.0),"cd":t.cd,"atkT":randf(),"aggro":false,"mods":[],"name":t.n,"fx":0.0,"fy":1.0,"hitT":0.0,"walk":randf()*9,
		"dead":false,"deadT":0.0,"gid":gid,"fire":0,"bossT":4.0,"swing":0.0,"hx":x,"hy":y,"mvT":-9.0,"wt":0.0,"wx":0.0,"wy":0.0}
	if rank == 2:
		m.name = D.pick(D.UN1) + " " + D.pick(D.UN2)
		var pool: Array = D.UMODS.duplicate()
		for i in D.RI(1, 2):
			var md: String = pool.pop_at(D.RI(0, pool.size()-1)); m.mods.append(md)
			if md == "빠름": m.spd *= 1.5; m.cd *= .7
			if md == "강력함": m.d = [m.d[0]*1.6, m.d[1]*1.6]
			if md == "돌 피부": m.def *= 2.5; m.hp *= 1.3; m.maxhp = m.hp
			if md == "화염 강화": m.fire = 1
	if rank == 3:
		m.hp = t.hp*(1+.5*(lvl-1))*6; m.maxhp = m.hp; m.def *= 1.5; m.ar *= 1.3
	a.mons.append(m)
	return m

func populate(a: Dictionary) -> void:
	var f: int = a.floor; var L := D.mlvl(f); var mp: Dictionary = a.map
	var types: Array
	if a.th == "field": types = ["zombie","bat","zombie","imp"] if f >= 2 else ["zombie","bat","zombie"]
	elif a.th == "crypt": types = ["skel","zombie","archer","bat","imp","brute"] if f >= 5 else ["skel","zombie","archer","bat","imp"]
	elif a.th == "cave": types = ["zombie","bat","skel","zombie"]
	else: types = ["imp","brute","skel","archer","bat"]
	var spot := func(r: Dictionary) -> Vector2:
		for k in 20:
			var x := D.R(r.x+.6, r.x+r.w-.6); var y := D.R(r.y+.6, r.y+r.h-.6)
			if free_at_a(a, x, y, .4): return Vector2(x, y)
		return Vector2(r.cx+.5, r.cy+.5)
	for r in mp.rooms.slice(1):
		if randf() < .3: continue
		var x := randf(); var gid := GID; GID += 1; var ty: String = D.pick(types)
		if x < .08:
			var p: Vector2 = spot.call(r); spawn(a, ty, L, 2, p.x, p.y, gid)
			for i in D.RI(2, 4): var q: Vector2 = spot.call(r); spawn(a, ty, L+1, 0, q.x, q.y, gid)
		elif x < .2:
			for i in D.RI(2, 3): var q: Vector2 = spot.call(r); spawn(a, ty, L, 1, q.x, q.y, gid)
		else:
			var n := D.RI(2, 4) if a.th == "field" else D.RI(2, 3)
			for i in n:
				var q: Vector2 = spot.call(r)
				spawn(a, ty if randf() < .7 else D.pick(types), L, 0, q.x, q.y, gid)
	var used := {}
	var ospot := func(r: Dictionary):
		for k in 30:
			var x := D.RI(r.x+1, r.x+r.w-2); var y := D.RI(r.y+1, r.y+r.h-2)
			if tile_at_a(a, x+.5, y+.5) == 1 and tile_at_a(a, x+1.5, y+.5) != 0 and tile_at_a(a, x+.5, y+1.5) != 0 and not used.has(Vector2i(x, y)):
				used[Vector2i(x, y)] = 1
				return Vector2(x+.5, y+.5)
		return null
	var rs: Array = mp.rooms.slice(1)
	for i in rs.size():
		var r: Dictionary = rs[i]; var rr := randf()
		if i % 7 == 3:
			var p = ospot.call(r)
			if p != null: a.objs.append({"k":"shrine","x":p.x,"y":p.y,"sk":D.pick(D.SHRINES).k,"used":false})
		if a.th == "field" and i % 13 == 6:
			var p = ospot.call(r)
			if p != null: a.objs.append({"k":"well","x":p.x,"y":p.y,"used":false})
		if rr < .22:
			var p = ospot.call(r)
			if p != null: a.objs.append({"k":"gchest" if randf() < .15 else "chest","x":p.x,"y":p.y,"used":false})
		if randf() < .3:
			for n in D.RI(1, 3):
				var p = ospot.call(r)
				if p != null: a.objs.append({"k":"crate" if a.th == "field" else "barrel","x":p.x,"y":p.y,"used":false})
		if a.th != "field" and randf() < .12:
			var p = ospot.call(r)
			if p != null: a.objs.append({"k":"bones","x":p.x,"y":p.y,"used":false})
	var far: Dictionary = mp.far
	if f == D.DEN:
		var gid := GID; GID += 1
		spawn(a, "zombie", L, 2, far.cx+.5, far.cy+.5, gid).name = "시체불 그륵"
		for i in 3: spawn(a, "zombie", L, 0, far.cx+D.R(-1.5,1.5), far.cy+D.R(-1.5,1.5), gid)
	if f == D.RAVEN:
		var gid := GID; GID += 1
		var b := spawn(a, "archer", L+1, 3, far.cx+.5, far.cy+.5, gid); b.name = "피까마귀 세라"; b.cd = 1.1
		for i in 5: spawn(a, D.pick(["zombie","skel"]), L, 0, far.cx+D.R(-2,2), far.cy+D.R(-2,2), gid)
	if f == D.BARRACK:
		var gid := GID; GID += 1
		var b := spawn(a, "brute", L+1, 3, far.cx+.5, far.cy+.5, gid); b.name = "도살자 하쿤"
		for i in 4: spawn(a, "skel", L, 0, far.cx+D.R(-2,2), far.cy+D.R(-2,2), gid)
	if f % 5 == 0 and not D.SIDE.has(f):
		var st: Vector2 = mp.stairs; var bp := st
		for o in [Vector2(1.5,0),Vector2(-1.5,0),Vector2(0,1.5),Vector2(0,-1.5)]:
			if free_at_a(a, st.x+o.x, st.y+o.y, .8): bp = st + o; break
		var b := spawn(a, "boss", L+2, 3, bp.x, bp.y, GID); GID += 1; b.name = D.MON.boss.n

func get_area(f: int) -> Dictionary:
	if f == 0:
		if town.is_empty(): town = mk_area("town")
		return town
	if not areas.has(f): areas[f] = mk_area("dungeon", f)
	return areas[f]

func enter(a: Dictionary, x: float, y: float) -> void:
	area = a; pl.x = x; pl.y = y; pl.chase = null; pl.goto = null; pl.cast = null; pl.leap = null
	cam = Vector2(x, y); target = null; pl.ptile = -1
	floats.clear(); parts.clear(); fx.clear()
	if not merc.is_empty():
		merc.x = x + .7; merc.y = y
		if not free_at(merc.x, merc.y, .3): merc.x = x; merc.y = y
	area_entered.emit()

func travel(f: int, at: String) -> void:
	var a := get_area(f)
	var p: Vector2
	if at == "cave": p = Vector2(a.map.cave.x, a.map.cave.y + 1)
	elif at == "exit": p = Vector2(a.map.stairs.x - (0.0 if f else 1.2), a.map.stairs.y + (1.0 if f else 0.0))
	elif at == "wp" and f: p = Vector2(a.map.wpPos.x, a.map.wpPos.y + 1)
	elif at == "wp": p = Vector2(TOWN_FIRE.x + 6.5, TOWN_FIRE.y - 2.2)
	else: p = a.map.start
	if f: P.maxFloor = maxi(P.maxFloor, f)
	area = a
	if not free_at(p.x, p.y, pl.r):
		var q: Vector2 = a.map.start
		if at == "cave": q = Vector2(a.map.cave.x, a.map.cave.y)
		elif at == "exit": q = a.map.stairs
		elif at == "wp" and f: q = a.map.wpPos
		p = q
	enter(a, p.x, p.y)
	if f: toast(a.name + " " + a.sub)
	else: refresh_stock()
	save_game()

func enter_town() -> void:
	travel(0, "start"); P.life = maxf(P.life, 1)

# ================= combat =================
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

func strike(m: Dictionary, mult: float, o := {}) -> void:
	var st: Dictionary = P.st
	var ar: float = st.ar * (1 + o.get("arb", 0)/100.0)
	target = m; target_t = 4
	if randf() > D.hit_chance(ar, m.def, P.lvl, m.lvl):
		float_txt(m.x, m.y-.6, "빗나감", Color("#9d9081")); return
	var dmg: float = D.RI(st.dmin, st.dmax) * mult * buff_dmg()
	if st.fmax: dmg += D.RI(st.fmin, st.fmax)
	var di := maxi(1, roundi(dmg))
	m.hp -= di; m.hitT = .15; m.aggro = true
	if st.leech: P.life = minf(st.maxLife, P.life + di*st.leech/100.0)
	decal(m)
	if randf() < .7: spawn_fx("spark_red", m.x, m.y, {"up":22.0,"sc":.7,"dir":D.RI(0,7)})
	float_txt(m.x, m.y-.6, str(di), Color("#ffb867") if st.fmax else Color("#f2ecdf"))
	burst(m.x, m.y-.2, Color("#ddd3bf") if (m.type == "skel" or m.type == "archer") else Color("#8a1f22"), 5, 2.5)
	if o.has("kb"):
		var a := atan2(m.y-pl.y, m.x-pl.x)
		for i in 4: try_move(m, cos(a)*o.kb/4, sin(a)*o.kb/4)
	for o2 in area.mons:
		if o2.gid == m.gid and _d(o2, m) < 4.5: o2.aggro = true
	Sfx.play("hit")
	if m.hp <= 0: kill(m)

func _d(a: Dictionary, b: Dictionary) -> float: return Vector2(a.x-b.x, a.y-b.y).length()
func drop(x: float, y: float, l: Dictionary) -> void:
	for k in 10:
		var a := randf()*TAU; var r := D.R(.2, 1)
		var nx := x + cos(a)*r; var ny := y + sin(a)*r
		if tile_at(nx, ny) != 0: l.x = nx; l.y = ny; area.loot.append(l); return
	l.x = x; l.y = y; area.loot.append(l)

func kill(m: Dictionary) -> void:
	m.dead = true; m.deadT = 0.0
	var xp: float = D.exp_inc(m.lvl) / 45.0 * m.t.xp * [1,3,5,20][m.rank]
	var df: int = P.lvl - m.lvl
	if df > 10: xp *= .05
	elif df > 5: xp *= .35
	gain_exp(maxi(1, roundi(xp)))
	var rolls: Array = [[.2,0],[.6,0],[.85,1],[1.0,2]][m.rank]; var n: int = [1,2,3,6][m.rank]
	for i in n:
		if randf() < rolls[0]: drop(m.x, m.y, {"kind":"item","it":D.roll_item(m.lvl, P.st.mf, rolls[1] if i < 2 else 0)})
	if randf() < .32 + m.rank*.3: drop(m.x, m.y, {"kind":"gold","amt":D.RI(1, 5*m.lvl+6) * (3 if m.rank else 1)})
	if randf() < .11 + m.rank*.2: drop(m.x, m.y, {"kind":"hp" if randf() < .6 else "mp"})
	for i in (2 if m.rank == 3 else 1):
		if randf() < [.035,.12,.25,1.0][m.rank]:
			var mx := mini(D.RUNES.size()-1, m.lvl/2)
			drop(m.x, m.y, {"kind":"item","it":D.mk_rune(mini(mx, int(floor((mx+1)*pow(randf(), 2)))))})
	burst(m.x, m.y, Color("#ff8a3c") if m.rank == 3 else Color("#6b1a1c"), 40 if m.rank == 3 else 10, 5 if m.rank == 3 else 3)
	if m.rank: spawn_fx("blast", m.x, m.y, {"sc":1.4 if m.rank == 3 else .8})
	var a := area
	if m.rank == 3:
		toast(m.name + " 처치!"); Sfx.play("lvl")
		if a.floor == 5 and P.q.get("boss",0) < 2: P.q.boss = 2; toast("임무 완료 · 촌장 아르벤에게 돌아가세요")
		if a.floor == D.RAVEN and P.q.get("raven",0) < 2: P.q.raven = 2; toast("임무 완료 · 용병대장 카이라에게 돌아가세요")
		if a.floor == D.BARRACK and P.q.get("smith",0) < 2: P.q.smith = 2; toast("대장장이의 망치를 되찾았습니다 · 대장장이 그라엔에게 돌아가세요")
	if a.floor == D.DEN and P.q.get("den",0) < 2 and (m.rank == 2 or not a.mons.any(func(o): return not o.dead)):
		P.q.den = 2; toast("굴이 정화되었습니다 · 촌장 아르벤에게 돌아가세요"); burst(pl.x, pl.y, Color("#ffe3a8"), 40, 5); Sfx.play("lvl")

func gain_exp(x: int) -> void:
	if P.lvl >= 99: return
	if shr("xp"): x = roundi(x*1.5)
	P.exp += x
	while P.lvl < 99 and P.exp >= D.EXP[P.lvl+1]:
		P.lvl += 1; P.sp += 5; P.kp += 1
		recalc(); merc_sync(); P.life = P.st.maxLife; P.mana = P.st.maxMana
		lvl_fx = time
		spawn_fx("runes_orange", 0, 0, {"follow":true,"dur":1.6,"sc":1.4}); spawn_fx("heal", 0, 0, {"follow":true,"sc":1.3}); spawn_fx("thunderstrike", pl.x, pl.y, {"al":.7})
		toast("레벨 " + str(P.lvl) + " 달성! 능력치 +5, 기술 +1"); burst(pl.x, pl.y, Color("#ffb867"), 30, 4); Sfx.play("lvl"); save_game()

func hurt(dmg: float, fire: float) -> void:
	if pl.dead: return
	var di := maxi(1, roundi(dmg + (fire*(1 - P.st.res.f/100.0) if fire > 0 else 0.0)))
	P.life -= di; pl.hitT = .15
	if di > P.st.maxLife*.12: shake = maxf(shake, 4)
	float_txt(pl.x, pl.y-.8, str(di), Color("#ff6a5a"))
	if P.life <= 0: die()

func mon_attack(m: Dictionary) -> void:
	if randf() > D.hit_chance(m.ar, P.st.def*buff_def(), m.lvl, P.lvl):
		float_txt(pl.x, pl.y-.8, "회피", Color("#9d9081")); return
	if P.st.blk > 0 and randf()*100 < P.st.blk:
		float_txt(pl.x, pl.y-.8, "막음", Color("#cfa765")); pl.blockT = .25; Sfx.play("block"); return
	hurt(D.R(m.d[0], m.d[1]), D.R(m.d[0], m.d[1])*.6 if m.fire else 0.0)

signal died(lost: int)
func die() -> void:
	pl.dead = true; pl.deadAt = time; P.life = 0
	var lost := int(P.gold*.15); P.gold -= lost
	save_game(); died.emit(lost)

func respawn() -> void:
	pl.dead = false; P.life = P.st.maxLife; P.mana = P.st.maxMana; enter_town()

# ================= player actions =================
func nearest_mon(rng: float):
	if target != null and not target.dead and _d(target, pl) < rng*.8: return target
	var best = null; var bd := rng
	for m in area.mons:
		if m.dead: continue
		var d := _d(m, pl)
		if d < bd: bd = d; best = m
	return best
func reach(m: Dictionary) -> float: return m.r + pl.r + .55
func face(m: Dictionary) -> void:
	var a := atan2(m.y-pl.y, m.x-pl.x); pl.fx = cos(a); pl.fy = sin(a)
func busy() -> bool: return pl.actT > 0 or pl.leap != null or pl.cast != null or pl.dead or paused

func act(kind) -> void:
	if busy() or area.kind == "town": return
	if kind is int:
		if kind == 1: return shout()
		if kind == 2: return whirl()
		if kind == 3: return leap()
		if kind == 0 and (sk_lv(0) == 0 or P.mana < 2):
			toast("일격을 아직 배우지 않았습니다" if sk_lv(0) == 0 else "마나가 부족합니다"); return
	var m = nearest_mon(8)
	if m == null:
		if kind is String:
			pl.swing = maxf(.3, P.st.aspd*.9); pl.swingMax = pl.swing; pl.actT = P.st.aspd
		return
	face(m)
	if _d(m, pl) > reach(m): pl.chase = m; pl.chaseAct = kind; return
	do_act(kind, m)

func do_act(kind, m: Dictionary) -> void:
	face(m); pl.swing = maxf(.3, P.st.aspd*.9); pl.swingMax = pl.swing; pl.actT = P.st.aspd
	if kind is int and kind == 0:
		var lv := sk_lv(0); P.mana -= 2
		var fa := atan2((pl.fx+pl.fy)*D.IH, (pl.fx-pl.fy)*D.IW*.5)
		arc_fx({"a0":fa-1.3,"span":2.6,"r":1.3,"w":11.0,"dur":.22})
		spawn_fx("cleave", pl.x, pl.y, {"dir":D.dir_of(pl.fx, pl.fy),"sc":2.0}); spawn_fx("spark_orange", m.x, m.y, {"up":24.0})
		strike(m, 1 + (.5 + .15*(lv-1)), {"arb":20 + 5*(lv-1), "kb":.7}); burst(m.x, m.y, Color("#ffcf8a"), 8, 3)
	else:
		strike(m, 1)

func need_skill(i: int) -> int:
	var lv := sk_lv(i)
	if lv == 0: toast(D.SK[i].n + "을(를) 아직 배우지 않았습니다"); return 0
	if P.mana < D.SK[i].mana: toast("마나가 부족합니다"); return 0
	return lv

var buff_fx = null
func shout() -> void:
	var lv := need_skill(1)
	if lv == 0: return
	P.mana -= 6; pl.buff = {"t":12.0 + 3*lv, "lv":lv}
	spawn_fx("runes_orange", pl.x, pl.y, {"follow":true,"dur":1.2,"sc":1.9}); spawn_fx("blast", pl.x, pl.y, {"sc":.7,"al":.6})
	if buff_fx is Dictionary and not buff_fx.is_empty(): buff_fx.t = buff_fx.dur
	buff_fx = spawn_fx("shield_orange", 0, 0, {"follow":true,"dur":pl.buff.t,"al":.5,"up":6.0})
	pl.actT = .5; pl.castA = .5
	for i in 24:
		var a := i/24.0*TAU
		parts.append({"x":pl.x,"y":pl.y,"vx":cos(a)*5,"vy":sin(a)*5,"t":0.0,"life":.45,"col":Color("#ffb867"),"sz":3.0})
	toast("전투 함성"); Sfx.play("shout")

func whirl() -> void:
	var lv := need_skill(2)
	if lv == 0: return
	P.mana -= 7
	arc_fx({"turns":2.0,"r":1.7,"w":12.0,"dur":.38}); arc_fx({"turns":2.0,"r":1.25,"w":7.0,"dur":.38,"a0":PI})
	for d in [0, 2, 4, 6]: spawn_fx("cleave", pl.x, pl.y, {"dir":d,"sc":2.4,"spd":1.1})
	spawn_fx("dark_mist", pl.x, pl.y, {"sc":1.2,"al":.6})
	shake = maxf(shake, 2); pl.spin = .38; pl.actT = maxf(.38, P.st.aspd)
	var mult: float = (.7 + .1*(lv-1)) * (1 + .06*P.sk[0])
	for m in area.mons.duplicate():
		if not m.dead and _d(m, pl) < 2.3 + m.r: strike(m, mult)
	for i in 30:
		var a := i/30.0*TAU
		parts.append({"x":pl.x+cos(a)*1.8,"y":pl.y+sin(a)*1.8,"vx":-sin(a)*3,"vy":cos(a)*3,"t":0.0,"life":.35,"col":Color("#e6dfd2"),"sz":2.5})
	Sfx.play("whirl")

func leap() -> void:
	var lv := need_skill(3)
	if lv == 0: return
	var m = nearest_mon(6)
	var tx: float; var ty: float
	if m != null: tx = m.x; ty = m.y; face(m)
	else: tx = pl.x + pl.fx*4; ty = pl.y + pl.fy*4
	var d := Vector2(tx-pl.x, ty-pl.y).length(); var mx := minf(5, d)
	var ux = (tx-pl.x)/(d if d > 0 else 1.0); var uy = (ty-pl.y)/(d if d > 0 else 1.0)
	var L := mx
	while L > 0 and not free_at(pl.x+ux*L, pl.y+uy*L, pl.r): L -= .2
	if m != null: L = maxf(0, L - m.r - .2)
	L = maxf(0, L)
	P.mana -= 9
	pl.leap = {"sx":pl.x,"sy":pl.y,"tx":pl.x+ux*L,"ty":pl.y+uy*L,"t":0.0,"dur":.4,"lv":lv}; pl.actT = .55; Sfx.play("whirl")

func land_leap(lv: int) -> void:
	burst(pl.x, pl.y, Color("#c9a463"), 26, 4.5); shake = 6
	spawn_fx("quake", pl.x, pl.y, {"sc":1.3}); spawn_fx("blast", pl.x, pl.y, {"sc":.9})
	for m in area.mons.duplicate():
		if not m.dead and _d(m, pl) < 1.7 + m.r: strike(m, 1 + .2*(lv-1), {"arb":100, "kb":.5})
	Sfx.play("hit")

func drink(k: String) -> void:
	if pl.dead or paused: return
	if P.pot[k] <= 0: toast("체력 물약이 없습니다" if k == "h" else "마나 물약이 없습니다"); return
	P.pot[k] -= 1
	if k == "h": pl.heal = {"t":4.0,"rate":(40 + P.lvl*6)/4.0}
	else: pl.mheal = {"t":4.0,"rate":(25 + P.lvl*3)/4.0}
	burst(pl.x, pl.y, Color("#d6383e") if k == "h" else Color("#4a6aea"), 12, 2); Sfx.play("drink")
	spawn_fx("heal" if k == "h" else "sparkle", 0, 0, {"follow":true,"up":4.0,"al":.9})

func town_portal() -> void:
	if area.kind == "town" or pl.dead or pl.cast != null: return
	pl.cast = {"t":1.2,"dur":1.2}
	spawn_fx("plasmaball", 0, 0, {"follow":true,"dur":1.2,"up":30.0,"al":.8}); spawn_fx("runes_orange", 0, 0, {"follow":true,"dur":1.2})

# ================= interaction =================
func use_obj(o: Dictionary) -> void:
	if o.used: return
	o.used = true
	var L := D.mlvl(area.floor)
	if o.k == "chest" or o.k == "gchest":
		Sfx.play("pick")
		var n := D.RI(3,5) if o.k == "gchest" else D.RI(1,3)
		for i in n: drop(o.x, o.y, {"kind":"item","it":D.roll_item(L + (2 if o.k == "gchest" else 0), P.st.mf, 2 if (o.k == "gchest" and i == 0) else 0)})
		drop(o.x, o.y, {"kind":"gold","amt":D.RI(5, 12*L+10) * (3 if o.k == "gchest" else 1)})
		if randf() < .25: drop(o.x, o.y, {"kind":"item","it":D.mk_rune(mini(D.RUNES.size()-1, D.RI(0, L/2)))})
		spawn_fx("sparkle", o.x, o.y, {"up":10.0})
	elif o.k in ["barrel","crate","bones"]:
		Sfx.play("hit"); burst(o.x, o.y, Color("#d8ccb4") if o.k == "bones" else Color("#8a6a44"), 14, 3)
		var r := randf()
		if r < .35: drop(o.x, o.y, {"kind":"gold","amt":D.RI(1, 6*L+4)})
		elif r < .55: drop(o.x, o.y, {"kind":"hp" if randf() < .6 else "mp"})
		elif r < .7: drop(o.x, o.y, {"kind":"item","it":D.roll_item(L, P.st.mf)})
		elif r < .76 and area.kind != "town":
			var m := spawn(area, "zombie", L, 0, o.x, o.y, GID); GID += 1; m.aggro = true; toast("통 안에서 무언가 튀어나왔습니다!")
	elif o.k == "shrine":
		var S := D.shrine(o.sk); Sfx.play("lvl")
		spawn_fx("runes_orange", o.x, o.y, {"dur":1.5,"sc":1.4}); spawn_fx("heal", 0, 0, {"follow":true})
		if S.k == "heal": P.life = P.st.maxLife; P.mana = P.st.maxMana
		elif S.k == "gem": drop(o.x, o.y, {"kind":"item","it":D.mk_rune(mini(D.RUNES.size()-1, D.RI(1, L/2+1)))})
		else: P.shr = {"k":S.k,"t":float(S.t),"n":S.n}
		toast(S.n + " · " + S.d)
	elif o.k == "well":
		P.life = P.st.maxLife; P.mana = P.st.maxMana; Sfx.play("drink"); spawn_fx("heal", 0, 0, {"follow":true,"sc":1.2}); toast("우물물을 마셨습니다 · 완전 회복")

func interact() -> void:
	var c = ctx_act
	if c == null: return
	match c.type:
		"loot": pick_up(c.l)
		"stairs": travel(1 if area.kind == "town" else area.floor + 1, "entrance")
		"entr": travel(D.prev_of(area.floor), "cave" if D.SIDE.has(area.floor) else "exit")
		"obj": use_obj(c.o)
		"cave": travel(area.map.cave.to, "entrance")
		"portal":
			var p = portal; portal = null; enter(p.area, p.x, p.y); toast("포털을 지나 돌아왔습니다")
		"npc":
			var k: String = c.n.k
			if k == "merchant": P.life = P.st.maxLife; P.mana = P.st.maxMana; open_panel.emit("shop")
			elif k == "stash": open_panel.emit("stash")
			elif k == "elder": claim_quests("elder"); open_panel.emit("quest")
			elif k == "captain": claim_quests("captain"); open_panel.emit("merc")
			elif k == "smith": claim_quests("smith"); open_panel.emit("smith")
			elif k == "wp":
				if area.floor and not P.wps.has(area.floor): P.wps.append(area.floor); toast("길목석이 활성화되었습니다")
				open_panel.emit("wp")

signal wp_menu
signal open_panel(k: String)

func pick_up(l: Dictionary) -> void:
	if l.kind == "gold":
		P.gold += l.amt; float_txt(l.x, l.y-.4, "+" + str(l.amt) + " 금화", Color("#cfa765")); Sfx.play("gold")
	elif l.kind == "hp" or l.kind == "mp":
		var k := "h" if l.kind == "hp" else "m"
		if P.pot[k] >= 20: toast("물약을 더 들 수 없습니다"); return
		P.pot[k] += 1; Sfx.play("gold")
	else:
		if not place(P.inv, INV.x, INV.y, l.it): toast("가방이 가득 찼습니다"); return
		Sfx.play("pick")
		if l.it.r >= 2 or l.it.b == "rune": toast(l.it.n + " 획득")
	area.loot.erase(l)
	if pl.goto != null and pl.goto.get("l") == l: pl.goto = null

func loot_name(l: Dictionary) -> String:
	match l.kind:
		"gold": return str(l.amt) + " 금화"
		"hp": return "체력 물약"
		"mp": return "마나 물약"
	return l.it.n
func loot_col(l: Dictionary) -> Color:
	if l.kind == "item":
		if l.it.b == "rune": return Color("#ffa64a")
		return [Color("#e6dfd2"), Color("#8d96ff"), Color("#f0d95c"), Color("#cfa765")][D.rcls(l.it)]
	return Color("#cfa765") if l.kind == "gold" else (Color("#e2554a") if l.kind == "hp" else Color("#7f95ff"))

# ================= update =================
func update(dt: float) -> void:
	if not running or area.is_empty(): return
	if paused: return
	time += dt
	var A := area; var st: Dictionary = P.st
	if pl.dead: up_parts(dt); return
	P.mana = minf(st.maxMana, P.mana + st.maxMana/45.0*dt*(4.0 if shr("mana") else 1.0))
	if P.has("shr") and P.shr != null and P.shr.t > 0: P.shr.t -= dt
	P.life = minf(st.maxLife, P.life + st.regen*dt)
	if pl.heal:
		P.life = minf(st.maxLife, P.life + pl.heal.rate*dt); pl.heal.t -= dt
		if pl.heal.t <= 0: pl.heal = null
	if pl.mheal:
		P.mana = minf(st.maxMana, P.mana + pl.mheal.rate*dt); pl.mheal.t -= dt
		if pl.mheal.t <= 0: pl.mheal = null
	if pl.buff:
		pl.buff.t -= dt
		if pl.buff.t <= 0: pl.buff = null
	for k in ["actT","swing","castA","spin","hitT","blockT"]: pl[k] -= dt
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
				pl.cast = null; portal = {"area":A,"x":pl.x,"y":pl.y}; enter_town(); toast("야영지로 귀환했습니다"); return
	var speed: float = D.SPD * (1 + st.fr/100.0)
	if pl.leap != null:
		var L: Dictionary = pl.leap; L.t += dt; var k := minf(1, L.t/L.dur)
		pl.x = L.sx + (L.tx-L.sx)*k; pl.y = L.sy + (L.ty-L.sy)*k
		if k >= 1: pl.leap = null; land_leap(L.lv)
	elif mag > .15:
		pl.chase = null; pl.goto = null
		var n := minf(1, mag); var ux := mx/mag; var uy := my/mag
		var sp := speed * (.6 if n < .5 else 1.0) * dt
		try_move(pl, ux*sp, uy*sp); pl.fx = ux; pl.fy = uy; pl.walk += sp*3; pl.mvT = time
		if (A.th == "field" or A.th == "town") and randf() < dt*6:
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
				if k is int and k == 0 and P.mana < 2: do_act("atk", m)
				else: do_act(k, m)
	elif pl.goto != null:
		var g: Dictionary = pl.goto; var d := Vector2(g.x-pl.x, g.y-pl.y).length()
		if d < .6:
			if g.has("l") and A.loot.has(g.l): pick_up(g.l)
			pl.goto = null
		else:
			var ux: float = (g.x-pl.x)/d; var uy: float = (g.y-pl.y)/d; var sp := speed*dt; var ox: float = pl.x; var oy: float = pl.y
			try_move(pl, ux*sp, uy*sp); pl.fx = ux; pl.fy = uy; pl.walk += sp*3; pl.mvT = time
			if Vector2(pl.x-ox, pl.y-oy).length() < sp*.2: pl.goto = null
	if inp.atk: act("atk")
	_update_mons(A, dt)
	up_merc(dt)
	# projectiles
	for p in A.proj:
		p.x += p.vx*dt; p.y += p.vy*dt; p.life -= dt
		if tile_at(p.x, p.y) == 0:
			p.life = 0
			if p.kind == "fire": burst(p.x, p.y, Color("#ff8a3c"), 6, 2)
			continue
		if p.get("own") == "merc":
			for m in A.mons:
				if not m.dead and Vector2(p.x-m.x, p.y-m.y).length() < p.r + m.r: p.life = 0; merc_hit(m); break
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
			if p.kind == "fire": hurt(0, D.R(p.d[0], p.d[1])); burst(pl.x, pl.y, Color("#ff8a3c"), 10, 2.5)
			else: mon_attack(p.src)
	A.proj = A.proj.filter(func(p): return p.life > 0)
	# auto pickup gold/potions
	for l in A.loot.duplicate():
		if l.kind != "item" and Vector2(l.x-pl.x, l.y-pl.y).length() < .7 and not (l.kind == "hp" and P.pot.h >= 20) and not (l.kind == "mp" and P.pot.m >= 20):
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
	save_t += dt
	if save_t > 30: save_t = 0; save_game()

func _update_mons(A: Dictionary, dt: float) -> void:
	var n_eng := 0
	for m in A.mons:
		if not m.dead and m.aggro and m.t.kind == "melee" and _d(m, pl) < m.r + pl.r + .45: n_eng += 1
	for m in A.mons:
		if m.dead: m.deadT += dt; continue
		m.hitT -= dt; m.atkT -= dt; m.swing -= dt
		var d := _d(m, pl)
		if not m.aggro and d < (7.0 if m.rank == 3 else 5.5):
			m.aggro = true; m.atkT = maxf(m.atkT, .6)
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
		if k == "melee" or k == "boss":
			if d2 > m.r + T.r + .2:
				if not tm and k == "melee" and n_eng >= 3 and d < 2.4: m.walk += dt
				else: mv = 1
			elif m.atkT <= 0:
				m.atkT = m.cd; m.swing = .45
				if tm: merc_hurt(m, D.R(m.d[0], m.d[1]), D.R(m.d[0], m.d[1])*.6 if m.fire else 0.0)
				else: mon_attack(m)
			if k == "boss":
				m.bossT -= dt
				if m.bossT <= 0:
					m.bossT = D.R(4, 6); shake = maxf(shake, 5)
					for i in 10:
						var a := i/10.0*TAU
						A.proj.append({"x":m.x,"y":m.y,"vx":cos(a)*4.5,"vy":sin(a)*4.5,"r":.22,"life":3.0,"kind":"fire","d":[m.d[0]*.7, m.d[1]*.7],"src":m})
		else:
			if d2 > 6: mv = 1
			elif d2 < 2.6: mv = -1
			if m.atkT <= 0 and d2 < 7.5:
				m.atkT = m.cd; m.swing = .45; var s := 5.0 if k == "caster" else 8.0
				A.proj.append({"x":m.x,"y":m.y-.1,"vx":ux*s,"vy":uy*s,"r":.2 if k == "caster" else .1,"life":2.0,"kind":"fire" if k == "caster" else "arrow","d":m.d,"src":m})
		if mv != 0:
			try_move(m, ux*mv*m.spd*dt, uy*mv*m.spd*dt); m.walk += dt*m.spd*3; m.mvT = time
	# separation
	var ms: Array = A.mons
	for i in ms.size():
		var a: Dictionary = ms[i]
		if a.dead or not a.aggro: continue
		for j in range(i+1, ms.size()):
			var b: Dictionary = ms[j]
			if b.dead: continue
			var dx: float = b.x-a.x; var dy: float = b.y-a.y; var dd := Vector2(dx, dy).length(); var mn: float = a.r + b.r
			if dd < mn and dd > .001:
				var p := (mn-dd)/2/dd; try_move(a, -dx*p, -dy*p); try_move(b, dx*p, dy*p)
		var dx: float = pl.x-a.x; var dy: float = pl.y-a.y; var dd := Vector2(dx, dy).length(); var mn: float = a.r + pl.r
		if dd < mn and dd > .001:
			var p := (mn-dd)/dd; try_move(a, -dx*p, -dy*p)
	A.mons = ms.filter(func(m): return not m.dead or m.deadT < 8)

func _update_ctx(A: Dictionary) -> void:
	var c = null
	var pp := Vector2(pl.x, pl.y)
	if A.kind == "town":
		for n in A.npcs:
			if n.n != "" and pp.distance_to(Vector2(n.x, n.y)) < 1.6: c = {"type":"npc","n":n,"label":n.n}
		if portal != null and pp.distance_to(TOWN_PORTAL) < 1.4: c = {"type":"portal","label":"포털 · " + portal.area.name + " " + portal.area.sub}
		if c == null and pp.distance_to(A.map.stairs) < 2.2: c = {"type":"stairs","label":"잿빛 들판으로"}
	else:
		for n in A.npcs:
			if pp.distance_to(Vector2(n.x, n.y)) < 1.4: c = {"type":"npc","n":n,"label":"길목석" if P.wps.has(A.floor) else "길목석 활성화"}
		if not A.noExit and pp.distance_to(A.map.stairs) < 1.3: c = {"type":"stairs","label":D.area_label(A.floor+1) + "(으)로"}
		elif pp.distance_to(A.map.entr) < 1.3: c = {"type":"entr","label":D.area_label(D.prev_of(A.floor)) + "(으)로"}
		elif A.map.has("cave") and pp.distance_to(Vector2(A.map.cave.x, A.map.cave.y)) < 1.3: c = {"type":"cave","label":D.SIDE[A.map.cave.to].n + "(으)로"}
	if c == null:
		var bo = null; var bd := 1.25
		for o in A.objs:
			if o.used: continue
			var d := pp.distance_to(Vector2(o.x, o.y))
			if d < bd: bd = d; bo = o
		if bo != null:
			var lab: String
			if bo.k == "shrine": var S := D.shrine(bo.sk); lab = S.n + " · " + S.d
			else: lab = D.OBJ_LABEL[bo.k]
			c = {"type":"obj","o":bo,"label":lab}
	if c == null:
		var bl = null; var bd := 1.5
		for l in A.loot:
			if l.kind != "item": continue
			var d := pp.distance_to(Vector2(l.x, l.y))
			if d < bd: bd = d; bl = l
		if bl != null: c = {"type":"loot","l":bl,"label":"줍기 · " + bl.it.n}
	ctx_act = c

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
func can_equip(it: Dictionary) -> bool:
	var b: Dictionary = D.BASES[it.b]
	return P.lvl >= it.req and P.st.str >= b.str

func equip(it: Dictionary) -> void:
	var b: Dictionary = D.BASES[it.b]
	if not can_equip(it): toast("요구 조건이 부족합니다"); return
	var slot: String = b.slot
	if slot == "ring": slot = "ring1" if not P.eq.has("ring1") else ("ring2" if not P.eq.has("ring2") else "ring1")
	P.inv.erase(it)
	var back := []
	if P.eq.has(slot): back.append(P.eq[slot])
	if b.has("two") and P.eq.has("shield"): back.append(P.eq.shield)
	if slot == "shield" and P.eq.has("weapon") and D.BASES[P.eq.weapon.b].has("two"): back.append(P.eq.weapon)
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

func item_val(it: Dictionary) -> int:
	if it.b == "rune": return roundi(15 * pow(it.rn + 1, 1.6))
	var b: Dictionary = D.BASES[it.b]
	return roundi((8 + it.il*3) * [1,3,6,12][it.r] + b.get("max", 0)*3 + it.get("def", 0)*2)

func _rune_fx(i: int, it: Dictionary) -> Dictionary: return D.RUNES[i].w if D.BASES[it.b].slot == "weapon" else D.RUNES[i].a
func _add_m(it: Dictionary, m: Dictionary, sg: int) -> void:
	for k in m:
		it.m[k] = it.m.get(k, 0) + sg * m[k]
		if it.m[k] == 0: it.m.erase(k)

func insert_rune(rune: Dictionary, it: Dictionary) -> void:
	P.inv.erase(rune); it.so.append(rune.rn); _add_m(it, _rune_fx(rune.rn, it), 1); it.req = maxi(it.req, D.RUNES[rune.rn].lv)
	if it.r == 0 and it.so.size() == it.sk:
		var g: String = D.SG[D.BASES[it.b].slot]
		for w in RWD:
			if w.sl == g and w.r.size() == it.sk and w.r == it.so:
				it.rw = w.n; it.n = w.n; _add_m(it, w.m, 1); toast("룬워드 완성 · " + w.n); Sfx.play("lvl"); break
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

func cube(sel: Array) -> void:
	var runes := sel.filter(func(i): return i.b == "rune"); var its := sel.filter(func(i): return i.b != "rune")
	if its.is_empty() and runes.size() == 3 and runes.all(func(r): return r.rn == runes[0].rn):
		if runes[0].rn >= D.RUNES.size() - 1: toast("가장 높은 룬입니다"); return
		for x in runes: P.inv.erase(x)
		var n := D.mk_rune(runes[0].rn + 1); place(P.inv, INV.x, INV.y, n); toast(n.n + " 완성"); Sfx.play("lvl"); return
	if its.size() == 1:
		var it: Dictionary = its[0]
		if it.r == 1 and not it.has("sk") and runes.size() == 3:
			for x in runes: P.inv.erase(x)
			P.inv.erase(it); var n := D.mk_item(it.b, 1, it.il); n.erase("sk"); n.erase("so"); place(P.inv, INV.x, INV.y, n)
			toast(n.n + " (으)로 바뀌었습니다"); Sfx.play("lvl"); return
		if it.r == 0 and not it.has("sk") and D.BASES[it.b].has("slot") and D.SOCKETABLE.has(D.BASES[it.b].slot) and runes.size() == 2:
			for x in runes: P.inv.erase(x)
			it.sk = D.RI(1, mini(D.BASES[it.b].w * D.BASES[it.b].h, 4)); it.so = []; toast("소켓 " + str(it.sk) + "개를 뚫었습니다"); Sfx.play("lvl"); return
		if it.has("so") and not it.so.is_empty() and runes.size() == 1 and runes[0].rn == 0:
			for x in runes: P.inv.erase(x)
			strip_runes(it); toast("박힌 룬을 제거했습니다"); Sfx.play("equip"); return
	toast("맞는 조합법이 없습니다")

# ================= town services =================
const STA := Vector2i(10, 6)
var stock: Array = []
func refresh_stock() -> void:
	var L := maxi(1, P.lvl + 1); stock = []
	for i in 9:
		var it := D.roll_item(L, 0)
		place(stock, STA.x, STA.y, D.mk_item(it.b, 1, L) if it.r > 1 else it)
func pot_price(k: String) -> int: return 20 + P.lvl*4 if k == "h" else 25 + P.lvl*4
func buy_pot(k: String) -> void:
	var p := pot_price(k)
	if P.pot[k] >= 20: toast("더 들 수 없습니다"); return
	if P.gold < p: toast("금화가 부족합니다"); return
	P.gold -= p; P.pot[k] += 1; Sfx.play("gold")
func can_learn(i: int) -> Array:
	var s: Dictionary = D.SK[i]
	if P.sk[i] >= 20: return [false, "최대 레벨"]
	if P.lvl < s.req: return [false, "레벨 " + str(s.req) + " 필요"]
	if s.pre >= 0 and P.sk[s.pre] == 0: return [false, D.SK[s.pre].n + " 1레벨 이상 필요"]
	return [true, ""]

const QUESTS := [
	{"k":"den","n":"썩은 굴","npc":"elder","giver":"촌장 아르벤","d":["잿빛 들판 1구역 어딘가의 굴에서 송장들이 기어 나옵니다. 굴 가장 깊은 곳의 시체불 그륵을 쓰러뜨려 주세요.","썩은 굴 가장 안쪽의 시체불 그륵을 쓰러뜨리세요.","굴이 정화되었습니다. 촌장에게 돌아가세요.","완료 · 보상: 기술 점수 +1"]},
	{"k":"raven","n":"피까마귀","npc":"captain","giver":"용병대장 카이라","d":["내 부하였던 세라가 미쳐서 잿빛 들판 2구역의 묘지로 들어갔어. 시체들을 일으키고 있지. 끝내 줘.","잿빛 들판 2구역의 잊힌 묘지에서 피까마귀 세라를 쓰러뜨리세요.","세라가 쓰러졌습니다. 카이라에게 돌아가세요.","완료 · 보상: 용병 무료 고용(또는 부활), 금화 300"]},
	{"k":"smith","n":"대장장이의 망치","npc":"smith","giver":"대장장이 그라엔","d":["내 망치를 납골당 2층 근처 버려진 병영의 도살자가 가져갔소. 되찾아 주면 장비 하나에 각인을 새겨 주지.","납골당 2층의 버려진 병영에서 도살자 하쿤을 쓰러뜨리세요.","망치를 되찾았습니다. 그라엔에게 돌아가세요.","완료 · 보상: 일반 장비 1개를 희귀 장비로 각인"]},
	{"k":"boss","n":"잿불 군주","npc":"elder","giver":"촌장 아르벤","d":["납골당 깊은 곳, 3층의 군주의 방에 잿불 비룡 모르그란이 깨어났습니다.","무너진 납골당 3층에서 모르그란을 쓰러뜨리세요.","모르그란이 쓰러졌습니다. 촌장에게 돌아가세요.","완료 · 보상: 능력치 점수 +5, 금화 500"]},
]
func _quest_reward(k: String) -> String:
	match k:
		"den": P.kp += 1; return "기술 점수 +1"
		"raven":
			P.gold += 300
			if merc.is_empty():
				P.merc = {"hired":1,"dead":0,"hp":null,"name":D.pick(["궁수 세린","궁수 하나","궁수 도란","궁수 미르"]),"eq":{}}
				mk_merc(); return merc.name + " 합류, 금화 300"
			if merc.dead: merc.dead = false; merc.hp = merc.maxhp; P.merc.dead = 0; merc.x = pl.x + .7; merc.y = pl.y
			return "용병 회복, 금화 300"
		"smith": P.imbue = 1; return "각인 1회 (대장장이 창에서 사용)"
		"boss": P.sp += 5; P.gold += 500; return "능력치 점수 +5, 금화 500"
	return ""
func claim_quests(npc: String) -> void:
	for q in QUESTS:
		if npc != "" and q.npc != npc: continue
		if P.q.get(q.k, 0) == 0: P.q[q.k] = 1
		if P.q[q.k] == 2:
			P.q[q.k] = 3; toast(q.n + " 완료 · " + _quest_reward(q.k)); Sfx.play("lvl")
	save_game()

func imbue(o: Dictionary) -> void:
	var n := D.mk_item(o.b, 2, maxi(P.lvl + 4, o.il)); n.gx = o.gx; n.gy = o.gy; n.erase("sk"); n.erase("so")
	P.inv[P.inv.find(o)] = n; P.imbue = 0; toast(n.n + " 각인 완료"); Sfx.play("lvl")

# ================= mercenary (D2 rogue-style archer) =================
signal merc_changed
var merc: Dictionary = {}
func merc_cost() -> int: return 150 + P.lvl*40
func merc_revive_cost() -> int: return 80 + P.lvl*30
func merc_stats() -> Dictionary:
	var L: int = P.lvl
	var eq: Dictionary = P.merc.eq if (P.merc != null and P.merc.has("eq")) else {}
	var m := {}; var df := 10 + L*5; var d := [2*(1+.25*(L-1)), 6*(1+.25*(L-1))]
	for k in eq:
		var it: Dictionary = eq[k]
		for q in it.m: m[q] = m.get(q, 0) + it.m[q]
		if it.has("def"): df += D.def_of(it)
		if k == "weapon":
			var dm := D.dmg_of(it); d = [d[0] + dm[0]*.6, d[1] + dm[1]*.6]
	var ias: float = m.get("ias", 0)
	return {"lvl":L,"maxhp":roundi(45 + L*12 + m.get("life", 0) + m.get("vit", 0)*3),"d":[d[0] + m.get("fdmg", 0)/2.0, d[1] + m.get("fdmg", 0)],
		"ar":40 + L*14 + m.get("ar", 0),"def":df,"res":mini(75, m.get("allres", 0) + m.get("fres", 0)),"leech":m.get("leech", 0),"aspd":1.2*(1 - minf(.45, ias/(ias+120)*1.3))}
func mk_merc() -> void:
	var s := merc_stats()
	merc = {"x":pl.x+.7,"y":pl.y,"r":.3,"fx":0.0,"fy":1.0,"walk":0.0,"swing":0.0,"hitT":0.0,"atkT":0.0,"mvT":-9.0,"kills":int(P.merc.get("kills", 0)),"name":P.merc.name,"dead":bool(P.merc.get("dead", 0))}
	for k in s: merc[k] = s[k]
	var hp = P.merc.get("hp")
	merc.hp = minf(s.maxhp, float(hp)) if hp != null else float(s.maxhp)
	merc_changed.emit()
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
		merc.dead = true; merc.hp = 0; P.merc.dead = 1; toast(merc.name + "이(가) 쓰러졌습니다 · 야영지에서 되살릴 수 있어요")
func up_merc(dt: float) -> void:
	var M := merc
	if M.is_empty() or M.dead: return
	var A := area
	M.atkT -= dt; M.swing -= dt; M.hitT -= dt; M.hp = minf(M.maxhp, M.hp + M.maxhp*.012*dt)
	var dp := _d(M, pl)
	if dp > 12: M.x = pl.x; M.y = pl.y
	var tg = null; var bd := 7.0
	if A.kind != "town":
		for m in A.mons:
			if m.dead: continue
			var d := _d(m, M)
			if d < bd and _d(m, pl) < 9: bd = d; tg = m
	if tg != null:
		var a := atan2(tg.y - M.y, tg.x - M.x); M.fx = cos(a); M.fy = sin(a)
		if M.atkT <= 0:
			M.atkT = M.aspd; M.swing = .45
			A.proj.append({"x":M.x,"y":M.y-.1,"vx":M.fx*9,"vy":M.fy*9,"r":.12,"life":1.2,"kind":"arrow","own":"merc"})
	var mv := 0.0; var ux := 0.0; var uy := 0.0
	if dp > 2.6: ux = (pl.x-M.x)/dp; uy = (pl.y-M.y)/dp; mv = 1
	elif tg != null and bd < 2: ux = (M.x-tg.x)/bd; uy = (M.y-tg.y)/bd; mv = .8
	if mv > 0:
		var sp := D.SPD*1.05*mv*dt; try_move(M, ux*sp, uy*sp); M.walk += sp*3; M.mvT = time
		if tg == null: M.fx = ux; M.fy = uy
func merc_hit(m: Dictionary) -> void:
	var M := merc
	m.aggro = true
	if randf() > D.hit_chance(M.ar, m.def, M.lvl, m.lvl): float_txt(m.x, m.y-.6, "빗나감", Color("#9d9081")); return
	var di := maxi(1, roundi(D.R(M.d[0], M.d[1])))
	m.hp -= di
	if M.leech: M.hp = minf(M.maxhp, M.hp + di*M.leech/100.0)
	m.hitT = .15; float_txt(m.x, m.y-.6, str(di), Color("#b8c4ff")); burst(m.x, m.y-.2, Color("#8a1f22"), 4, 2)
	if m.hp <= 0: M.kills = M.get("kills", 0) + 1; kill(m)
func hire_merc() -> void:
	if P.gold < merc_cost(): toast("금화가 부족합니다"); return
	P.gold -= merc_cost()
	P.merc = {"hired":1,"dead":0,"hp":null,"eq":{},"name":D.pick(["궁수 세린","궁수 하나","궁수 도란","궁수 미르"])}
	mk_merc(); toast(merc.name + "을(를) 고용했습니다"); Sfx.play("gold")
func revive_merc() -> void:
	if P.gold < merc_revive_cost(): toast("금화가 부족합니다"); return
	P.gold -= merc_revive_cost(); merc.dead = false; merc.hp = merc.maxhp; P.merc.dead = 0; merc.x = pl.x + .7; merc.y = pl.y
	toast(merc.name + "이(가) 다시 일어섰습니다"); Sfx.play("lvl")
