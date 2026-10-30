extends Node
## Static game data + pure helpers (ported 1:1 from the web build's DATA section).

const TS := 48
const SPD := 3.1
const IW := 32.0
const IH := 16.0

var EXP: Array = [0,0,500,1500,3750,7875,14175,22680,32886,44396,57715,72144,90180,112725,140906,176132,220165,275207,344008,430010,537513]

func _init() -> void:
	for L in range(21, 101):
		EXP.append(roundi(EXP[L-1] + (EXP[L-1]-EXP[L-2]) * (1.18 if L < 40 else 1.08)))

func exp_inc(L: int) -> int:
	var l: int = mini(99, L)
	return EXP[l+1] - EXP[l]

# ---------- random helpers ----------
func R(a: float, b: float) -> float: return a + randf() * (b - a)
func RI(a: int, b: int) -> int: return a + randi() % (b - a + 1) if b >= a else a
func pick(a: Array): return a[randi() % a.size()]
func iso(x: float, y: float) -> Vector2: return Vector2((x - y) * IW, (x + y) * IH)
func dir_of(fx: float, fy: float) -> int:
	return int(posmod(roundi(atan2(fy, fx) / (PI / 4.0)) + 5, 8))

const BASES := {
	"dagger": {"n":"단검","cat":"dagger","slot":"weapon","w":1,"h":2,"min":2,"max":5,"spd":.42,"q":1,"str":0},
	"sword": {"n":"짧은 칼","cat":"sword","slot":"weapon","w":1,"h":3,"min":2,"max":7,"spd":.5,"q":1,"str":0},
	"axe": {"n":"손도끼","cat":"axe","slot":"weapon","w":1,"h":3,"min":3,"max":6,"spd":.5,"q":1,"str":0},
	"broad": {"n":"넓은 검","cat":"sword","slot":"weapon","w":2,"h":3,"min":5,"max":12,"spd":.55,"q":6,"str":30},
	"hammer": {"n":"전쟁 망치","cat":"hammer","slot":"weapon","w":2,"h":3,"min":7,"max":15,"spd":.68,"q":10,"str":45},
	"great": {"n":"대검","cat":"great","slot":"weapon","w":2,"h":4,"min":11,"max":25,"spd":.74,"q":16,"str":60,"two":1},
	"quilt": {"n":"누빈 갑옷","cat":"armor","slot":"armor","w":2,"h":3,"def":[8,11],"q":1,"str":12},
	"leather": {"n":"가죽 갑옷","cat":"armor","slot":"armor","w":2,"h":3,"def":[14,17],"q":3,"str":15},
	"chain": {"n":"사슬 갑옷","cat":"armor","slot":"armor","w":2,"h":3,"def":[26,32],"q":9,"str":35},
	"plate": {"n":"판금 갑옷","cat":"armor","slot":"armor","w":2,"h":3,"def":[48,58],"q":18,"str":60},
	"hood": {"n":"두건","cat":"helm","slot":"helm","w":2,"h":2,"def":[3,5],"q":1,"str":0},
	"helm": {"n":"철모","cat":"helm","slot":"helm","w":2,"h":2,"def":[9,12],"q":7,"str":25},
	"horn": {"n":"뿔 투구","cat":"helm","slot":"helm","w":2,"h":2,"def":[20,26],"q":16,"str":45},
	"buckler": {"n":"버클러","cat":"shield","slot":"shield","w":2,"h":2,"def":[4,6],"blk":20,"q":1,"str":12},
	"round": {"n":"원형 방패","cat":"shield","slot":"shield","w":2,"h":3,"def":[10,14],"blk":25,"q":8,"str":30},
	"tower": {"n":"탑 방패","cat":"shield","slot":"shield","w":2,"h":4,"def":[22,28],"blk":30,"q":17,"str":55},
	"lgloves": {"n":"가죽 장갑","cat":"gloves","slot":"gloves","w":2,"h":2,"def":[2,3],"q":1,"str":0},
	"cgloves": {"n":"사슬 장갑","cat":"gloves","slot":"gloves","w":2,"h":2,"def":[6,9],"q":10,"str":30},
	"lboots": {"n":"가죽 장화","cat":"boots","slot":"boots","w":2,"h":2,"def":[2,3],"q":1,"str":0},
	"cboots": {"n":"사슬 장화","cat":"boots","slot":"boots","w":2,"h":2,"def":[6,9],"q":10,"str":30},
	"sash": {"n":"허리띠","cat":"belt","slot":"belt","w":2,"h":1,"def":[2,2],"q":1,"str":0},
	"hbelt": {"n":"무거운 벨트","cat":"belt","slot":"belt","w":2,"h":1,"def":[6,8],"q":12,"str":30},
	"rune": {"n":"룬","cat":"rune","w":1,"h":1,"q":999,"str":0},
	"ring": {"n":"반지","cat":"ring","slot":"ring","w":1,"h":1,"q":1,"str":0,"jew":1},
	"amulet": {"n":"목걸이","cat":"amulet","slot":"amulet","w":1,"h":1,"q":3,"str":0,"jew":1},
}
const SG := {"weapon":"W","armor":"A","helm":"H","shield":"S","gloves":"G","boots":"B","belt":"L","ring":"R","amulet":"M"}
const AF := [
	{"k":"ed","n":"날선","p":1,"lv":1,"v":[15,25],"sl":"W"},{"k":"ed","n":"잔혹한","p":1,"lv":7,"v":[26,45],"sl":"W"},{"k":"ed","n":"흉포한","p":1,"lv":15,"v":[46,70],"sl":"W"},
	{"k":"maxd","n":"무거운","p":1,"lv":1,"v":[1,3],"sl":"W"},{"k":"maxd","n":"짓누르는","p":1,"lv":10,"v":[4,8],"sl":"W"},
	{"k":"ar","n":"정교한","p":1,"lv":1,"v":[15,40],"sl":"WGRM"},{"k":"ar","n":"명장의","p":1,"lv":10,"v":[41,100],"sl":"WGRM"},
	{"k":"edef","n":"단단한","p":1,"lv":1,"v":[10,25],"sl":"AHSGBL"},{"k":"edef","n":"강철의","p":1,"lv":9,"v":[26,50],"sl":"AHSGBL"},
	{"k":"allres","n":"빛나는","p":1,"lv":6,"v":[5,10],"sl":"AHSRM"},{"k":"allres","n":"찬란한","p":1,"lv":16,"v":[11,18],"sl":"AHSRM"},
	{"k":"mana","n":"푸른","p":1,"lv":1,"v":[5,15],"sl":"HRM"},{"k":"mana","n":"청금의","p":1,"lv":10,"v":[16,30],"sl":"HRM"},
	{"k":"mf","n":"행운의","p":1,"lv":4,"v":[5,15],"sl":"HBRMG"},{"k":"mf","n":"황금빛","p":1,"lv":14,"v":[16,30],"sl":"HBRMG"},
	{"k":"fdmg","n":"불타는","p":1,"lv":5,"v":[3,8],"sl":"W"},
	{"k":"str","n":"힘의","p":0,"lv":1,"v":[1,5],"sl":"WAHGBLRM"},{"k":"str","n":"거인의","p":0,"lv":12,"v":[6,12],"sl":"WAHGBLRM"},
	{"k":"dex","n":"여우의","p":0,"lv":1,"v":[1,5],"sl":"WGBRM"},{"k":"dex","n":"표범의","p":0,"lv":12,"v":[6,12],"sl":"WGBRM"},
	{"k":"vit","n":"곰의","p":0,"lv":3,"v":[2,6],"sl":"AHSLRM"},
	{"k":"life","n":"생명의","p":0,"lv":1,"v":[5,15],"sl":"AHSLRMB"},{"k":"life","n":"생기의","p":0,"lv":10,"v":[16,35],"sl":"AHSLRMB"},
	{"k":"leech","n":"거머리의","p":0,"lv":5,"v":[3,5],"sl":"WGR"},{"k":"leech","n":"흡혈귀의","p":0,"lv":14,"v":[6,8],"sl":"WGR"},
	{"k":"ias","n":"신속의","p":0,"lv":5,"v":[10,20],"sl":"WG"},
	{"k":"fr","n":"바람의","p":0,"lv":3,"v":[10,20],"sl":"B"},
	{"k":"fres","n":"불꽃막이의","p":0,"lv":1,"v":[10,25],"sl":"AHSBLRM"},{"k":"cres","n":"서리막이의","p":0,"lv":1,"v":[10,25],"sl":"AHSBLRM"},{"k":"lres","n":"번개막이의","p":0,"lv":1,"v":[10,25],"sl":"AHSBLRM"},
	{"k":"regen","n":"재생의","p":0,"lv":4,"v":[2,5],"sl":"AHSLRM"},
	{"k":"blk","n":"방벽의","p":0,"lv":4,"v":[5,10],"sl":"S"},
]
const RUNES := [
	{"n":"재","lv":1,"w":{"ar":50},"a":{"life":10}},{"n":"불","lv":3,"w":{"fdmg":8},"a":{"fres":25}},{"n":"숨","lv":5,"w":{"leech":5},"a":{"mana":15}},
	{"n":"뼈","lv":7,"w":{"maxd":5},"a":{"edef":15}},{"n":"달","lv":9,"w":{"ias":15},"a":{"cres":25}},{"n":"빛","lv":11,"w":{"ar":120},"a":{"lres":25}},
	{"n":"혼","lv":13,"w":{"ed":40},"a":{"regen":5}},{"n":"칼","lv":15,"w":{"ias":20},"a":{"str":8}},{"n":"피","lv":17,"w":{"leech":8},"a":{"vit":8}},
	{"n":"별","lv":19,"w":{"mf":25},"a":{"mf":20}},{"n":"왕","lv":21,"w":{"ed":60},"a":{"allres":10}},{"n":"공","lv":23,"w":{"allskill":1},"a":{"life":40}},
]
const UNI := [
	{"n":"재의 서약","b":"sword","lv":3,"m":{"ed":60,"fdmg":8,"ar":30}},
	{"n":"늑대의 송곳니","b":"axe","lv":5,"m":{"ed":45,"leech":6,"ias":20}},
	{"n":"파수꾼의 망치","b":"hammer","lv":12,"m":{"ed":90,"maxd":6,"str":8,"life":20}},
	{"n":"수도승의 두건","b":"hood","lv":2,"m":{"life":20,"mana":10,"allres":12}},
	{"n":"피 묻은 서원","b":"ring","lv":6,"m":{"life":20,"leech":4,"str":4}},
	{"n":"등불지기","b":"amulet","lv":10,"m":{"mf":30,"allres":10,"allskill":1}},
	{"n":"돌거북 껍질","b":"round","lv":9,"m":{"edef":80,"blk":10,"allres":15}},
	{"n":"방랑자의 장화","b":"lboots","lv":4,"m":{"fr":25,"life":25,"dex":5}},
	{"n":"잿불 왕관","b":"helm","lv":14,"m":{"edef":60,"fres":40,"str":10,"allskill":1}},
	{"n":"무덤지기의 손","b":"lgloves","lv":6,"m":{"ias":20,"ar":60,"leech":3}},
	{"n":"첫눈의 칼날","b":"great","lv":17,"m":{"ed":120,"maxd":10,"cres":30,"ias":15}},
]
const RN1 := ["핏빛","재앙","죽음","폭풍","어둠","한기","유령","뼈","잿빛","악몽","칼날","서리","저주","망령"]
const RN2 := {"dagger":["송곳니","가시"],"sword":["절단","심판","이빨"],"great":["처형","절단"],"axe":["갈퀴","도살"],"hammer":["분쇄","망치질"],
	"armor":["껍질","외피","비늘"],"helm":["왕관","가면","두개골"],"shield":["방벽","성채"],"gloves":["손아귀","주먹"],"boots":["발자국","질주"],
	"belt":["고리","띠"],"ring":["고리","눈동자","소용돌이"],"amulet":["부적","심장","눈"]}
const SOCKETABLE := {"weapon":1,"armor":1,"helm":1,"shield":1}

const MON := {
	"zombie": {"n":"썩은 송장","hp":14.0,"d":[2.0,4.0],"spd":.75,"cd":1.5,"r":.38,"xp":1.0,"kind":"melee"},
	"skel": {"n":"뼈 파수꾼","hp":10.0,"d":[2.0,5.0],"spd":1.25,"cd":1.1,"r":.33,"xp":1.0,"kind":"melee"},
	"bat": {"n":"불개미","hp":5.0,"d":[1.0,3.0],"spd":2.2,"cd":.85,"r":.27,"xp":.6,"kind":"melee"},
	"imp": {"n":"잿불 해골 주술사","hp":8.0,"d":[2.0,5.0],"spd":1.4,"cd":2.1,"r":.31,"xp":1.2,"kind":"caster"},
	"archer": {"n":"뼈 궁수","hp":8.0,"d":[2.0,4.0],"spd":1.25,"cd":1.7,"r":.32,"xp":1.1,"kind":"archer"},
	"brute": {"n":"무덤 미노타우르스","hp":30.0,"d":[4.0,9.0],"spd":1.05,"cd":1.7,"r":.5,"xp":2.0,"kind":"melee"},
	"boss": {"n":"잿불 비룡 모르그란","hp":70.0,"d":[6.0,12.0],"spd":1.25,"cd":1.4,"r":.75,"xp":25.0,"kind":"boss"},
}
const UMODS := ["빠름","강력함","돌 피부","화염 강화"]
const UN1 := ["검은","굶주린","뼈갈이","핏물","썩은 손","외눈"]
const UN2 := ["그륵","모라","악샤","바르그","텐","쿨돔"]

const SK := [
	{"n":"일격","s":"일격","req":1,"pre":-1,"mana":2,"img":"bash","tab":0,"row":0,"col":1},
	{"n":"전투 함성","s":"함성","req":1,"pre":-1,"mana":6,"img":"shout","tab":2,"row":0,"col":1},
	{"n":"회전 베기","s":"회전","req":6,"pre":0,"mana":7,"img":"whirl","tab":0,"row":1,"col":1},
	{"n":"도약 강타","s":"도약","req":12,"pre":2,"mana":9,"img":"leap","tab":0,"row":2,"col":1},
	{"n":"무기 숙련","s":"숙련","req":1,"pre":-1,"mana":0,"img":"mastery","tab":1,"row":0,"col":0,"passive":1},
	{"n":"강철 피부","s":"피부","req":12,"pre":-1,"mana":0,"img":"iron","tab":1,"row":2,"col":2,"passive":1},
	{"n":"신속","s":"신속","req":18,"pre":-1,"mana":0,"img":"haste","tab":1,"row":3,"col":1,"passive":1},
	{"n":"천연 저항","s":"저항","req":24,"pre":5,"mana":0,"img":"resist","tab":1,"row":4,"col":2,"passive":1},
]
const SK_TABS := ["전투 기술", "전투 숙련", "함성"]
const SK_ROWS := [1, 6, 12, 18, 24, 30]
const THEMES := {
	"town": {"dark":.38,"light":13.0},
	"field": {"dark":.74,"light":8.0},
	"crypt": {"dark":.9,"light":6.5},
	"cave": {"dark":.88,"light":6.5},
	"abyss": {"dark":.87,"light":6.5},
}
const SHRINES := [{"k":"xp","n":"경험의 신전","d":"경험치 +50%","t":120},{"k":"dmg","n":"분노의 신전","d":"피해 +50%","t":96},{"k":"def","n":"수호의 신전","d":"방어력 +100%","t":96},
	{"k":"mana","n":"마나의 신전","d":"마나 재생 4배","t":120},{"k":"heal","n":"회복의 신전","d":"생명력·마나 완전 회복","t":0},{"k":"gem","n":"룬의 신전","d":"룬 1개","t":0}]
const OBJ_LABEL := {"chest":"상자 열기","gchest":"장식 상자 열기","barrel":"통 부수기","crate":"궤짝 부수기","bones":"유골 뒤지기","well":"우물 마시기"}

const DEN := 101
const RAVEN := 102
const BARRACK := 103
const SIDE := {101:{"n":"썩은 굴","from":1,"th":"cave","ml":2},102:{"n":"잊힌 묘지","from":2,"th":"field","ml":4},103:{"n":"버려진 병영","from":4,"th":"crypt","ml":7}}

func shrine(k: String) -> Dictionary:
	for s in SHRINES:
		if s.k == k: return s
	return SHRINES[0]

func floor_info(f: int) -> Dictionary:
	if SIDE.has(f): return {"th":SIDE[f].th,"name":SIDE[f].n,"sub":"임무 지역"}
	var th: String; var nm: String; var sub: String
	if f <= 2: th = "field"; nm = "잿빛 들판"; sub = str(f) + "구역"
	elif f <= 9: th = "crypt"; nm = "무너진 납골당"; sub = str(f-2) + "층"
	else: th = "abyss"; nm = "불타는 심연"; sub = str(f-9) + "층"
	if f % 5 == 0: sub += " · 군주의 방"
	return {"th":th,"name":nm,"sub":sub}
func prev_of(f: int) -> int: return SIDE[f].from if SIDE.has(f) else f - 1
func is_wp(f: int) -> bool: return not SIDE.has(f) and (f == 2 or (f >= 4 and (f-1) % 3 == 0))
func mlvl(f: int) -> int: return SIDE[f].ml if SIDE.has(f) else 1 + int(floor((f-1) * 1.4))
func area_label(f: int) -> String:
	if f == 0: return "재의 야영지"
	if SIDE.has(f): return SIDE[f].n
	var fi := floor_info(f)
	return fi.name + " " + String(fi.sub).split(" · ")[0]

# ---------- items ----------
var UID := 1
func mk_rune(i: int) -> Dictionary:
	UID += 1
	return {"id":UID,"b":"rune","r":0,"il":RUNES[i].lv,"m":{},"n":RUNES[i].n+" 룬","rn":i,"req":RUNES[i].lv}

func mk_item(bk: String, rar: int, il: int, u = null) -> Dictionary:
	var b: Dictionary = BASES[bk]
	UID += 1
	var it := {"id":UID,"b":bk,"r":rar,"il":il,"m":{},"n":""}
	if b.has("def"): it.def = RI(b.def[0], b.def[1])
	var req := 1
	if rar == 3:
		it.n = u.n; it.m = u.m.duplicate(); req = u.lv
	elif rar > 0:
		var g: String = SG[b.slot]
		var used := {}
		var np := 0; var ns := 0
		if rar == 1:
			var x := randf(); np = 1 if x < .75 else 0; ns = 1 if x > .4 else 0
			if np == 0 and ns == 0: ns = 1
		else:
			var tot := RI(3,5); np = mini(3, RI(1, tot-1)); ns = mini(3, tot-np)
		var pn := ""; var sn := ""
		for pc in [[1,np],[0,ns]]:
			for i in pc[1]:
				var cs := AF.filter(func(a): return a.p == pc[0] and a.lv <= il and g in a.sl and not used.has(a.k))
				if cs.is_empty(): break
				var a: Dictionary = pick(cs); used[a.k] = 1
				it.m[a.k] = it.m.get(a.k, 0) + RI(a.v[0], a.v[1])
				req = maxi(req, int(a.lv * .85))
				if pc[0] == 1 and pn == "": pn = a.n
				if pc[0] == 0 and sn == "": sn = a.n
		if rar == 1:
			it.n = " ".join([sn, pn, b.n].filter(func(s): return s != ""))
		else:
			it.n = pick(RN1) + " " + pick(RN2[b.cat])
	else:
		it.n = b.n
	it.req = maxi(req, maxi(1, int(b.q * .8)))
	if rar <= 1 and b.has("slot") and SOCKETABLE.has(b.slot) and randf() < (.12 if rar else .3):
		it.sk = RI(1, mini(b.w * b.h, 2 if rar else 4)); it.so = []
	return it

func roll_item(L: int, mf: float, minR := 0) -> Dictionary:
	var el: Array = BASES.keys().filter(func(k): return BASES[k].q <= L)
	var w: Array = el.map(func(k): return 1 + (2 if L - BASES[k].q < 6 else 0))
	var tot := 0.0
	for v in w: tot += v
	var x := randf() * tot; var bk: String = el[0]
	for i in el.size():
		x -= w[i]
		if x <= 0: bk = el[i]; break
	var eu := mf*250/(mf+250); var er := mf*600/(mf+600)
	var r := 0; var y := randf()
	if y < .012*(1+eu/100): r = 3
	elif y < .07*(1+er/100): r = 2
	elif y < .32*(1+mf/100): r = 1
	r = maxi(r, minR)
	if BASES[bk].has("jew") and r == 0: r = 1
	if r == 3:
		var us := UNI.filter(func(u): return u.lv <= L+3)
		if not us.is_empty():
			var u: Dictionary = pick(us)
			return mk_item(u.b, 3, L, u)
		r = 2
	return mk_item(bk, r, L)

func dmg_of(it: Dictionary) -> Array:
	var b: Dictionary = BASES[it.b]; var e = 1.0 + it.m.get("ed", 0) / 100.0
	return [int(floor(b.min * e)), int(floor((b.max + it.m.get("maxd", 0)) * e))]
func def_of(it: Dictionary) -> int: return roundi(it.def * (1.0 + it.m.get("edef", 0) / 100.0))
func rcls(it: Dictionary) -> int: return 3 if it.has("rw") else it.r
func hit_chance(ar: float, df: float, al: float, dl: float) -> float:
	return clampf(2*ar/(ar+df)*al/(al+dl), .05, .95)
