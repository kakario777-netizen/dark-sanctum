extends Node
## Static game data + pure helpers (ported 1:1 from the web build's DATA section).

const TS := 48
const SPD := 4.5        # 달리기 9야드/초 = 4.5칸/초 (1칸 = 2야드)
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

var BASES := {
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
const UMODS := ["빠름","강력함","돌 피부","불 강화"]
const UN1 := ["검은","굶주린","뼈갈이","핏물","썩은 손","외눈"]
const UN2 := ["그륵","모라","악샤","바르그","텐","쿨돔"]

var SK: Array = []          # 직업 스킬 (G.sks.build 가 DB에서 채움)
var SK_TABS: Array = ["전투 기술", "전투 숙련", "함성"]
const SK_ROWS := [1, 6, 12, 18, 24, 30]
const THEMES := {
	"town": {"dark":.38,"light":13.0},
	"field": {"dark":.7,"light":12.0},
	"crypt": {"dark":.86,"light":10.0},
	"cave": {"dark":.84,"light":10.5},
	"abyss": {"dark":.87,"light":6.5},
}
## 원칙 shrines.txt 22종 (0 = 빈 성소 제외). t = Duration in frames / 25, rar = rarity, lv = LevelMin
const SHRINES := [
	{"k":1,"n":"되살림의 돌제단","d":"생명력·마나 완전 회복","t":0,"rar":1,"lv":1},
	{"k":2,"n":"생명의 돌제단","d":"생명력 완전 회복","t":0,"rar":2,"lv":1},
	{"k":3,"n":"정신의 돌제단","d":"마나 완전 회복","t":0,"rar":2,"lv":1},
	{"k":4,"n":"피의 교환 돌제단","d":"마나를 바쳐 생명력 완전 회복","t":0,"rar":3,"lv":2},
	{"k":5,"n":"정신의 교환 돌제단","d":"생명력을 바쳐 마나 완전 회복","t":0,"rar":3,"lv":2},
	{"k":6,"n":"수호의 돌제단","d":"방어력 +105%","t":100,"rar":2,"lv":5},
	{"k":7,"n":"전투의 돌제단","d":"피해 +190% · 명중률 +190%","t":100,"rar":2,"lv":8},
	{"k":8,"n":"불길 막이 돌제단","d":"불 저항 +72%","t":140,"rar":2,"lv":5},
	{"k":9,"n":"서리 막이 돌제단","d":"추위 저항 +72%","t":140,"rar":2,"lv":26},
	{"k":10,"n":"벼락 막이 돌제단","d":"번개 저항 +72%","t":140,"rar":2,"lv":32},
	{"k":11,"n":"독 막이 돌제단","d":"독 저항 +72%","t":140,"rar":2,"lv":21},
	{"k":12,"n":"기예의 돌제단","d":"모든 기술 레벨 +2","t":100,"rar":2,"lv":1},
	{"k":13,"n":"샘솟는 정신 돌제단","d":"마나 재생 +380%","t":100,"rar":2,"lv":1},
	{"k":14,"n":"질주의 돌제단","d":"지구력 소모 없음","t":185,"rar":3,"lv":1},
	{"k":15,"n":"깨달음의 돌제단","d":"경험치 +48%","t":140,"rar":3,"lv":1},
	{"k":16,"n":"뒤집힌 돌제단","d":"이름이 거꾸로 보입니다","t":0,"rar":3,"lv":1},
	{"k":17,"n":"귀로의 돌제단","d":"야영지로 가는 불문이 열립니다","t":0,"rar":2,"lv":3},
	{"k":18,"n":"보석의 돌제단","d":"가방의 보석 하나가 한 단계 좋아집니다 (없으면 보석 1개)","t":0,"rar":3,"lv":4},
	{"k":19,"n":"불의 돌제단","d":"불기둥이 터집니다! 주변 모두 불 피해","t":0,"rar":2,"lv":1},
	{"k":20,"n":"괴물의 돌제단","d":"근처 괴물이 정예로 변합니다","t":0,"rar":3,"lv":3},
	{"k":21,"n":"폭발의 돌제단","d":"주변이 폭발합니다","t":0,"rar":3,"lv":1},
	{"k":22,"n":"독기의 돌제단","d":"독구름이 퍼집니다","t":0,"rar":3,"lv":1}]
## 지역 레벨에 맞는 성소 하나 (rarity 1 = 흔함 → 가중치 높음)
func pick_shrine(lvl: int) -> int:
	var pool := SHRINES.filter(func(s): return s.lv <= maxi(1, lvl))
	var tot := 0.0
	for s in pool: tot += 4.0 - s.rar
	var x := randf() * tot
	for s in pool:
		x -= 4.0 - s.rar
		if x <= 0: return s.k
	return 1
const OBJ_LABEL := {"memo":"기록 읽기","hooks5":"쇠갈고리 꾸러미 들기","ropes5":"굵은 밧줄 지기","doll":"나무 인형 줍기","mitten":"빨간 벙어리장갑 줍기","namecup":"이름 새긴 컵 줍기","yeoni":"연이와 이야기하기","seedjar":"씨앗 단지 들기","teardrop":"굳은 눈물 줍기","coldanvil":"모루 위에서 눈물 깨기","beacon":"봉화 끄기","ovennote":"쪽지 읽기","corpse":"시체에서 장비 되찾기","cairn":"굴뚝돌 건드리기","tree":"그을린 나무 살피기","cage":"화로지기 오벤의 우리 열기","rportal":"붉은 불문","bportal":"불문","lchest":"잠긴 상자 열기","chest":"상자 열기","gchest":"장식 상자 열기","barrel":"통 부수기","crate":"궤짝 부수기","bones":"유골 뒤지기","well":"우물 마시기","hchest":"묵은 상자 열기","shaftbox":"긴 청동 상자 열기","eyealtar":"뱀 입의 눈돌 빼기","qbook":"펼쳐진 책 읽기","keystone":"둥근 구멍에 열쇠대 끼우기","urn":"항아리 깨기","bellbit":"깨진 종 조각 집기","sotdae":"빼앗긴 솟대 뽑기","flutebox":"나무 상자 열기","bellframe":"빈 종틀 살피기"}

const DEN := 101
const RAVEN := 102
const BARRACK := 103
const SIDE := {101:{"n":"썩은 굴","from":1,"th":"cave","ml":2},102:{"n":"잊힌 묘지","from":2,"th":"field","ml":4},103:{"n":"버려진 병영","from":4,"th":"crypt","ml":7}}

func shrine(k) -> Dictionary:
	for s in SHRINES:
		if s.k == int(k): return s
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
## 받침에 맞는 조사까지 붙여 줌: jo("붉은 들", "로") → 붉은 들로
func jo(w: String, k: String) -> String:
	var c := w.unicode_at(w.length() - 1) if w != "" else 0; var b := (c - 0xAC00) % 28 if c >= 0xAC00 and c <= 0xD7A3 else 0
	match k:
		"로": return w + ("로" if b == 0 or b == 8 else "으로")
		"을": return w + ("을" if b else "를")
		"은": return w + ("은" if b else "는")
		"이": return w + ("이" if b else "가")
	return w + k
func area_label(f: int) -> String:
	if f == 0: return "재의 야영지"
	if SIDE.has(f): return SIDE[f].n
	var fi := floor_info(f)
	return fi.name + " " + String(fi.sub).split(" · ")[0]

# ---------- items ----------
var UID := 1
func mk_rune(i: int) -> Dictionary:
	if i >= 0: return rune_d2(i)
	UID += 1
	return {"id":UID,"b":"rune","r":0,"il":RUNES[i].lv,"m":{},"n":RUNES[i].n+" 룬","rn":i,"req":RUNES[i].lv}

func mk_item(bk: String, rar: int, il: int, u = null) -> Dictionary:
	if OLD2D2.has(bk) and u == null:
		if rar == 0: return d2_item(OLD2D2[bk], il)
		var qm: Dictionary = [{}, {"Magic": 1024}, {"Rare": 1024}, {"Unique": 1024}][clampi(rar, 0, 3)]
		return from_d2(DB.make_item(OLD2D2[bk], il, 0, qm, 1))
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
	return roll_d2(L, mf, minR)

func roll_item_old(L: int, mf: float, minR := 0) -> Dictionary:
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
	if it.has("d2"):
		var eth := 1.5 if it.d2.get("eth", false) else 1.0
		var mn = int(floor(b.min * e * eth)) + it.m.get("mind", 0); var mx = int(floor(b.max * e * eth)) + it.m.get("maxd", 0)
		return [mn, maxi(mn, mx)]
	return [int(floor(b.min * e)), int(floor((b.max + it.m.get("maxd", 0)) * e))]
func def_of(it: Dictionary) -> int: return roundi(it.get("def", 0) * (1.0 + it.m.get("edef", 0) / 100.0)) + it.m.get("adef", 0)
func rcls(it: Dictionary) -> int: return 3 if it.has("rw") else it.r
func hit_chance(ar: float, df: float, al: float, dl: float) -> float:
	return clampf(2*ar/(ar+df)*al/(al+dl), .05, .95)

# ============================================================ 원칙 아이템 ↔ 게임 아이템 (3단계)
## 게임 안 아이템은 예전 모양({id,b,r,il,m,n,req,def,sk,so})을 유지하고, 원칙 원본은 it.d2 에 그대로 둔다.
## b = "d2:<코드>" (BASES 에 원칙 베이스를 동적으로 등록)
const OLD2D2 := {"dagger":"dgr","sword":"ssd","axe":"hax","broad":"bsd","hammer":"whm","great":"2hs","quilt":"qui","leather":"lea","chain":"chn",
	"plate":"plt","hood":"cap","helm":"hlm","horn":"fhl","buckler":"buc","round":"sml","tower":"tow","lgloves":"lgl","cgloves":"mgl","lboots":"lbt",
	"cboots":"mbt","sash":"lbl","hbelt":"tbl","ring":"rin","amulet":"amu"}
const D2_SLOT := {"tors":"armor","helm":"helm","circ":"helm","pelt":"helm","phlm":"helm","shie":"shield","ashd":"shield","head":"shield",
	"glov":"gloves","boot":"boots","belt":"belt","ring":"ring","amul":"amulet"}

func is_d2(it: Dictionary) -> bool: return it.has("d2")
func is_rune(it: Dictionary) -> bool: return it.b == "rune" or (it.has("d2") and DB.is_type(it.d2.code, "rune"))
func is_socketable(it: Dictionary) -> bool:
	return it.has("d2") and (DB.is_type(it.d2.code, "rune") or DB.is_type(it.d2.code, "gem") or DB.is_type(it.d2.code, "jewl"))

func _d2_cat(code: String) -> String:
	var ty := DB.types_of(code)
	for k in [["rune", "rune"], ["gem", "gem"], ["jewl", "jewel"], ["char", "charm"], ["ring", "ring"], ["amul", "amulet"], ["knif", "dagger"], ["swor", "sword"],
			["axe", "axe"], ["blun", "hammer"], ["spea", "spear"], ["pole", "pole"], ["bow", "bow"], ["xbow", "bow"], ["staf", "staff"], ["wand", "wand"],
			["thro", "throw"], ["h2h", "claw"], ["orb", "orb"], ["tors", "armor"], ["shld", "shield"], ["helm", "helm"], ["circ", "helm"], ["pelt", "helm"],
			["phlm", "helm"], ["glov", "gloves"], ["boot", "boots"], ["belt", "belt"]]:
		if ty.has(k[0]): return k[1]
	return "misc"

## 원칙 베이스 등록 → BASES 키
func d2key(code: String) -> String:
	var k := "d2:" + code
	if BASES.has(k): return k
	var r := DB.base(code)
	var kind := DB.base_kind(code)
	var b := {"n": DB.base_name(code), "cat": _d2_cat(code), "w": int(r.get("invwidth", 1)), "h": int(r.get("invheight", 1)),
		"q": int(r.get("level", 1)), "str": int(r.get("reqstr", 0)), "dex": int(r.get("reqdex", 0)), "code": code}
	if kind == "w":
		b.slot = "weapon"
		var nz := func(ks: Array, dv: int) -> int:     # JSON 빈 칸(null) 건너뛰기
			for kk in ks:
				if r.get(kk) != null: return int(r[kk])
			return dv
		var two: bool = nz.call(["2handed"], 0) == 1 and nz.call(["1or2handed"], 0) == 0
		if two: b.two = 1
		var wty := DB.types_of(code)
		if wty.has("thro"): b.throw = 1; b.tmin = nz.call(["minmisdam", "mindam"], 1); b.tmax = nz.call(["maxmisdam", "maxdam"], 2)
		if wty.has("bow"): b.ranged = "aqv"
		if wty.has("xbow"): b.ranged = "cqv"
		b.min = nz.call(["2handmindam", "mindam"] if two else ["mindam", "2handmindam"], 1)
		b.max = nz.call(["2handmaxdam", "maxdam"] if two else ["maxdam", "2handmaxdam"], 2)
		# 공격 간격(근사): 원칙 잿불 투사 한손 휘두르기 약 0.64초, 무기 속도(WSM) 1당 약 1.5%
		b.spd = snappedf(.64 * (100 + float(r.get("speed", 0)) * 1.5) / 100.0 * (1.12 if two else 1.0), .01)
	elif kind == "a":
		for t in DB.types_of(code):
			if D2_SLOT.has(t): b.slot = D2_SLOT[t]; break
		b.def = [int(r.get("minac", 0)), int(r.get("maxac", 0))]
		if r.has("block") and int(r.block) > 0: b.blk = int(r.block)
	else:
		var ty := DB.types_of(code)
		if ty.has("bowq") or ty.has("xboq"): b.slot = "shield"; b.quiver = 1      # 화살통·볼트통 (방패 자리)
		elif ty.has("ring"): b.slot = "ring"; b.jew = 1
		elif ty.has("amul"): b.slot = "amulet"; b.jew = 1
	BASES[k] = b
	return k

const RCOL := {"low": 0, "normal": 0, "superior": 0, "magic": 1, "rare": 2, "unique": 3, "set": 4}

## 원칙 아이템 → 게임 아이템
func from_d2(d: Dictionary) -> Dictionary:
	UID += 1
	var it := {"id": UID, "b": d2key(d.code), "d2": d, "il": int(d.ilvl), "m": {}, "n": "", "req": 1}
	if d.has("def"): it.def = int(d.def)
	var ns := 0
	for st in d.props:
		if st.s == "item_numsockets": ns = int(st.v)
	if ns > 0 or int(d.get("sock", 0)) > 0:
		it.sk = mini(maxi(ns, int(d.get("sock", 0))), BASES[it.b].w * BASES[it.b].h); it.so = []
	refresh_d2(it)
	return it

## 이름·색·요구 레벨·능력치(감정된 경우만, 원칙처럼 미확인 아이템은 효과 없음) 다시 계산
func refresh_d2(it: Dictionary) -> void:
	var d: Dictionary = it.d2
	it.r = RCOL.get(d.q, 0)
	it.n = DB.item_name(d) if d.id or d.q in ["low", "normal", "superior"] else DB.base_name(d.code)
	if it.has("rw"): it.n = DB.nm("runeword", it.rw)
	it.req = DB.req_level(d)
	var m := {}
	if d.id:
		var props: Array = d.props.duplicate()
		for x in it.get("sockprops", []): props.append(x)
		m = d2_mods(props)
	it.m = m

## 원칙 능력치 → 게임 능력치 키 (recalc 가 쓰는 것)
const STATMAP := {"strength":"str","dexterity":"dex","vitality":"vit","energy":"ene","maxhp":"life","maxmana":"mana","tohit":"ar",
	"item_fasterattackrate":"ias","fireresist":"fres","coldresist":"cres","lightresist":"lres","poisonresist":"pres","item_magicbonus":"mf",
	"lifedrainmindam":"leech","hpregen":"regen","item_fastermovevelocity":"fr","toblock":"blk","item_allskills":"allskill",
	"item_maxdamage_percent":"ed","maxdamage":"maxd","mindamage":"mind","item_armor_percent":"edef","armorclass":"adef","item_tohit_percent":"arp",
	"firemaxdam":"fdmg","manadrainmindam":"mleech","item_goldbonus":"gf","item_crushingblow":"cb","item_openwounds":"ow","item_deadlystrike":"ds",
	"normal_damage_reduction":"dr","magic_damage_reduction":"mdr","item_fastergethitrate":"fhr","item_fasterblockrate":"fbr","item_addclassskills":"clsk",
	"item_healafterkill":"laek","item_manaafterkill":"maek","item_attackertakesdamage":"thorns","damageresist":"drp","item_fastercastrate":"fcr",
	"item_poisonlengthresist":"plr","item_slow":"slow","item_preventheal":"pmh","item_freeze":"frz","item_cannotbefrozen":"cbf"}
func d2_mods(props: Array) -> Dictionary:
	var m := {}
	for st in props:
		var k: String = STATMAP.get(st.s, "")
		if k == "": continue
		var v := int(st.v)
		if st.get("perlvl", false): v = int(v * G.P.get("lvl", 1) / 8)
		m[k] = m.get(k, 0) + v
	# 모든 저항이 따로 들어오므로 allres 는 쓰지 않음
	return m

## 원칙 소켓 아이템(룬·보석·주얼)의 효과: gems.txt (무기 / 투구·갑옷 / 방패)
func sock_props(sock: Dictionary, host: Dictionary) -> Array:
	var cat: String = BASES[host.b].get("slot", "")
	var g := DB.row("gems", "code", sock.d2.code)
	var pre := "weapon" if cat == "weapon" else ("shield" if cat == "shield" else "helm")
	var out := []
	if g.is_empty():   # 주얼: 자기 능력치 그대로
		return sock.d2.props.duplicate()
	for i in range(1, 4):
		var c = g.get(pre + "Mod%dCode" % i)
		if c == null: continue
		out.append_array(DB.roll_prop(str(c), g.get(pre + "Mod%dParam" % i), g.get(pre + "Mod%dMin" % i), g.get(pre + "Mod%dMax" % i)))
	return out

## 예전 키(시작 장비 등)도 원칙 아이템으로
func d2_item(code: String, ilvl: int, q := "normal") -> Dictionary:
	var d := DB.make_item(code, ilvl, 0, {}, 1)
	if q == "normal" and d.q != "normal" and DB.base_kind(code) != "m":
		d = {"code": code, "ilvl": ilvl, "q": "normal", "props": [], "id": true, "sock": 0, "eth": false}
		var b := DB.base(code)
		if b.has("minac"): d.def = int(b.get("minac", 0))
		if b.has("durability"): d.dur = [int(b.durability), int(b.durability)]
		if b.get("stackable", 0): d.qty = int(b.get("maxstack", 1))
	return from_d2(d)

## 레벨 L 근처의 장비 하나 (상자·상점·시험용): 원칙 자동 TC(weapN/armoN) + 품질 판정
func roll_d2(L: int, mf: float, minR := 0) -> Dictionary:
	var band := clampi(int(ceil(L / 3.0)) * 3, 3, 87)
	var pool := ["weap%d" % band, "armo%d" % band]
	var code := ""
	for k in 6:
		var dr := DB.roll_tc(pool[randi() % 2], L)
		if dr.size() and dr[0].has("code"): code = dr[0].code; break
	if code == "": code = "hax"
	var qm := {}
	if minR >= 3: qm = {"Unique": 1024}
	elif minR == 2: qm = {"Rare": 1024}
	elif minR == 1: qm = {"Magic": 1024}
	var d := DB.make_item(code, L, int(mf), qm, G.P.get("lvl", 1))
	return from_d2(d)

func rune_d2(i: int) -> Dictionary:
	return from_d2(DB.make_item("r%02d" % (i + 1), 1))
