extends RefCounted
## 직업 스킬 시스템 — 수치는 전부 skills.txt 계산식(DB.calc) 그대로.
## G.sks 로 접근.  D.SK(스킬트리 배치)도 여기서 만든다.

const FPS := 25.0          # 원칙 프레임 → 초
var YD := 0.5              # 원칙 야드 → 맵 칸 (1칸 = 2야드)
var cls := "bar"
var by_key := {}           # 스킬 키 → 인덱스

## 스킬 아이콘 (아이콘이 모자라는 동안은 기존 그림 + 색조로 구분)
## 스킬 아이콘: game-icons.net (CC-BY 3.0) 실루엣을 트리별 색으로 칠한 그림 (tools/ui_hd/sk_b_*.jpg)
const ICON := {
	"내려찍기": "bash", "뛰어넘기": "leap", "두 번 베기": "dswing", "머리 울리기": "stun", "두 자루 던지기": "dthrow", "덮쳐 찍기": "leapatk",
	"한 점 겨누기": "conc", "잿불 난타": "frenzy", "불티 맴돌이": "whirl", "몸 사르기": "berserk",
	"칼 손버릇": "mblade", "도끼 손버릇": "maxe", "망치 손버릇": "mmace", "긴날 손버릇": "mpole", "던지기 손버릇": "mthrow",
	"창 손버릇": "mspear", "질긴 숨": "incsta", "굳은살": "iron", "가벼운 발": "incspd", "그을린 살갗": "natres",
	"짐승 울음": "howl", "병 뒤지기": "fpot", "약 올리기": "taunt", "버티라는 외침": "shout", "주머니 뒤지기": "fitem", "기죽이는 외침": "bcry",
	"모닥불 맹세": "bo", "해골 허수아비": "grim", "땅울림 외침": "wcry", "앞장서기": "bcmd",
}
const MASTERY_OF := {"sword": "칼 손버릇", "dagger": "칼 손버릇", "great": "칼 손버릇", "axe": "도끼 손버릇", "hammer": "망치 손버릇"}
const TABS := {"bar": ["전투 기술", "전투 숙련", "함성"]}

func build(c: String) -> void:
	cls = c
	var list := DB.class_skills(c)
	by_key.clear()
	for i in list.size(): by_key[list[i].key] = i
	var out := []
	for s in list:
		out.append({"key": s.key, "n": DB.skill_name(s.key), "img": "b_" + ICON.get(s.key, "bash"), "tint": Color.WHITE, "req": s.req,
			"pre": s.pre_keys.map(func(k): return by_key.get(k, -1)).filter(func(x): return x >= 0),
			"tab": s.tab, "row": s.r, "col": s.c, "passive": s.passive, "data": s.row, "mana": 0})
	D.SK = out
	D.SK_TABS = TABS.get(c, ["1", "2", "3"])

func idx(key: String) -> int: return by_key.get(key, -1)

## 투자 레벨 / 실제 레벨(+모든 스킬)
func blvl(key: String) -> int:
	var i := idx(key)
	return G.P.sk[i] if i >= 0 and i < G.P.sk.size() else 0
func lvl(key: String) -> int:
	var b := blvl(key)
	return b + G.all_skills() if b > 0 else 0
func lvl_i(i: int) -> int:
	return lvl(D.SK[i].key) if i >= 0 and i < D.SK.size() else 0

func ctx(key: String, l: int) -> Dictionary:
	return {"row": D.SK[idx(key)].data, "lvl": l, "blvl": blvl(key), "sk": func(n, what): return blvl(n) if what == "blvl" else lvl(n)}

func c(key: String, col: String, l: int) -> float:
	var r: Dictionary = D.SK[idx(key)].data
	return DB.calc(r.get(col), ctx(key, l))

func par(key: String, n: int) -> float: return float(D.SK[idx(key)].data.get("Param%d" % n, 0))

## 마나: (mana + lvlmana×(lvl-1)) × 2^manashift / 256, 최소 minmana
func mana(i: int, l: int) -> float:
	var r: Dictionary = D.SK[i].data
	var raw := float(int(r.get("mana", 0)) + int(r.get("lvlmana", 0)) * (maxi(1, l) - 1))
	var v := raw * pow(2.0, int(r.get("manashift", 8))) / 256.0
	return maxf(v, float(r.get("minmana", 0)))

## 명중률 보너스 %
func tohit(key: String, l: int) -> float:
	var r: Dictionary = D.SK[idx(key)].data
	if r.has("ToHitCalc"): return c(key, "ToHitCalc", l)
	return float(r.get("ToHit", 0)) + float(r.get("LevToHit", 0)) * (l - 1)

## 스킬 고유 피해(MinDam/MaxDam + 레벨당, 시너지 %)
func flat_dmg(key: String, l: int) -> Vector2:
	var r: Dictionary = D.SK[idx(key)].data
	var mn := float(r.get("MinDam", 0)); var mx := float(r.get("MaxDam", 0))
	for k in range(2, l + 1):
		var band := 1 if k < 9 else (2 if k < 17 else (3 if k < 23 else (4 if k < 29 else 5)))
		mn += float(r.get("MinLevDam%d" % band, r.get("MinLevDam1", 0))); mx += float(r.get("MaxLevDam%d" % band, r.get("MaxLevDam1", 0)))
	var syn := c(key, "DmgSymPerCalc", l) if r.has("DmgSymPerCalc") else 0.0
	return Vector2(mn, mx) * (1 + syn / 100.0)

func frames(f: float) -> float: return f / FPS

# ============================================================ 패시브 (recalc에서 사용)
func passives(weapon_cat: String) -> Dictionary:
	var o := {"th": 0.0, "ed": 0.0, "crit": 0.0, "sta": 0.0, "def": 0.0, "vel": 0.0, "res": 0.0}
	var mk: String = MASTERY_OF.get(weapon_cat, "")
	if mk != "" and lvl(mk) > 0:
		var l := lvl(mk)
		o.th = c(mk, "passivecalc1", l); o.ed = c(mk, "passivecalc2", l); o.crit = c(mk, "passivecalc3", l)
	if lvl("질긴 숨") > 0: o.sta = c("질긴 숨", "passivecalc1", lvl("질긴 숨"))
	if lvl("굳은살") > 0: o.def = c("굳은살", "passivecalc1", lvl("굳은살"))
	if lvl("가벼운 발") > 0: o.vel = c("가벼운 발", "passivecalc1", lvl("가벼운 발"))
	if lvl("그을린 살갗") > 0: o.res = c("그을린 살갗", "passivecalc1", lvl("그을린 살갗"))
	return o

# ============================================================ 설명
func desc(i: int, l: int) -> Array:
	var key: String = D.SK[i].key
	var out := []
	if l <= 0: return out
	var sec := func(f: float) -> String: return "%.1f초" % frames(f)
	var yd := func(v: float) -> String: return "%.1f야드" % v
	match key:
		"내려찍기":
			out.append("피해 +%d%%" % c(key, "calc1", l)); out.append("피해 +%d" % c(key, "calc2", l)); out.append("명중률 +%d%%" % tohit(key, l)); out.append("적을 밀쳐냄")
		"두 번 베기":
			out.append("두 번 공격 (두 대상)"); out.append("피해 +%d%%" % c(key, "calc1", l)); out.append("명중률 +%d%%" % tohit(key, l))
		"머리 울리기":
			out.append("기절 %s" % sec.call(float(D.SK[i].data.get("ELen", 0)) + float(D.SK[i].data.get("ELevLen1", 0)) * (l - 1) + c(key, "ELenSymPerCalc", l)))
			out.append("피해 +%d%%" % c(key, "calc1", l)); out.append("명중률 +%d%%" % tohit(key, l))
		"한 점 겨누기":
			out.append("피해 +%d%%" % c(key, "calc1", l)); out.append("방어 +%d%% (공격 중)" % c(key, "aurastatcalc1", l)); out.append("명중률 +%d%%" % tohit(key, l)); out.append("공격이 끊기지 않음")
		"잿불 난타":
			out.append("두 번 공격, 맞힐 때마다 빨라짐"); out.append("피해 +%d%%" % c(key, "calc1", l)); out.append("이동 속도 최대 +%d%%" % c(key, "aurastatcalc1", l))
			out.append("공격 속도 최대 +%d%%" % c(key, "aurastatcalc2", l)); out.append("지속 %s" % sec.call(c(key, "auralencalc", l)))
		"몸 사르기":
			out.append("마법 피해로 공격"); out.append("피해 +%d%%" % c(key, "calc1", l)); out.append("명중률 +%d%%" % tohit(key, l)); out.append("방어 0 (%s)" % sec.call(c(key, "calc2", l)))
		"뛰어넘기":
			out.append("도약 거리 %s" % yd.call(leap_range(l))); out.append("착지 시 주변 적을 밀쳐냄")
		"덮쳐 찍기":
			var fd := flat_dmg(key, l)
			out.append("피해 +%d%%" % c(key, "calc1", l)); out.append("추가 피해 %d-%d" % [fd.x, fd.y]); out.append("명중률 +%d%%" % tohit(key, l))
		"불티 맴돌이":
			out.append("회전하며 지나가는 모든 적 공격"); out.append("피해 +%d%%" % c(key, "calc1", l)); out.append("명중률 +%d%%" % tohit(key, l))
		"두 자루 던지기":
			out.append("투척 무기 2개를 던짐 (투척 무기 필요)"); out.append("피해 +%d%%" % c(key, "calc1", l)); out.append("명중률 +%d%%" % tohit(key, l))
		"칼 손버릇", "도끼 손버릇", "망치 손버릇", "긴날 손버릇", "던지기 손버릇", "창 손버릇":
			out.append("피해 +%d%%" % c(key, "passivecalc2", l)); out.append("명중률 +%d%%" % c(key, "passivecalc1", l)); out.append("치명타 확률 %d%%" % c(key, "passivecalc3", l))
		"질긴 숨": out.append("지구력 +%d%%" % c(key, "passivecalc1", l))
		"굳은살": out.append("방어 +%d%%" % c(key, "passivecalc1", l))
		"가벼운 발": out.append("이동 속도 +%d%%" % c(key, "passivecalc1", l))
		"그을린 살갗": out.append("모든 저항 +%d%%" % c(key, "passivecalc1", l))
		"짐승 울음":
			out.append("주변 적이 공포에 질려 도망감"); out.append("반경 %s" % yd.call(howl_radius(l))); out.append("지속 %s" % sec.call(c(key, "calc3", l)))
		"병 뒤지기": out.append("시체에서 물약 찾기 확률 %d%%" % c(key, "calc1", l))
		"약 올리기":
			out.append("대상이 나에게 달려듦"); out.append("대상 피해 %d%%" % c(key, "aurastatcalc2", l)); out.append("대상 명중률 %d%%" % c(key, "aurastatcalc1", l))
		"버티라는 외침": out.append("방어 +%d%%" % c(key, "aurastatcalc1", l)); out.append("지속 %s" % sec.call(c(key, "auralencalc", l)))
		"주머니 뒤지기": out.append("시체에서 전리품 찾기 확률 %d%%" % c(key, "calc1", l))
		"기죽이는 외침":
			out.append("주변 적 방어 %d%%" % c(key, "aurastatcalc1", l)); out.append("주변 적 피해 %d%%" % c(key, "aurastatcalc2", l)); out.append("지속 %s" % sec.call(c(key, "auralencalc", l)))
		"모닥불 맹세":
			out.append("최대 생명력·마나·지구력 +%d%%" % c(key, "aurastatcalc1", l)); out.append("지속 %s" % sec.call(c(key, "auralencalc", l)))
		"해골 허수아비":
			out.append("시체로 토템을 세워 주변 적을 쫓아냄"); out.append("반경 %s" % yd.call(c(key, "calc2", l) * 2 / 3.0)); out.append("지속 %s" % sec.call(c(key, "calc1", l)))
		"땅울림 외침":
			var fd := flat_dmg(key, l)
			out.append("주변 적에게 피해 %d-%d" % [fd.x, fd.y]); out.append("기절 %s" % sec.call(c(key, "calc4", l)))
		"앞장서기": out.append("모든 기술 +%d" % par(key, 3)); out.append("지속 %s" % sec.call(c(key, "auralencalc", l)))
	if not D.SK[i].passive: out.append("마나 %s" % _fmt_mana(mana(i, l)))
	return out

func _fmt_mana(v: float) -> String: return str(int(v)) if v == floorf(v) else "%.1f" % v

func synergy_text(i: int) -> String:
	var key: String = D.SK[i].key
	var r: Dictionary = D.SK[i].data
	var names := []
	for col in ["calc1", "calc2", "DmgSymPerCalc", "ELenSymPerCalc", "auralencalc", "ToHitCalc"]:
		var e: String = str(r.get(col, ""))
		var at := 0
		while true:
			var p := e.find("skill('", at)
			if p < 0: break
			var q := e.find("'", p + 7)
			var nm := e.substr(p + 7, q - p - 7)
			if nm != key and idx(nm) >= 0 and not names.has(D.SK[idx(nm)].n): names.append(D.SK[idx(nm)].n)
			at = q
	return ("시너지: " + ", ".join(names)) if names.size() else ""

## 원칙 반경·거리 값은 대개 "값 × 2/3 = 야드"
func leap_range(l: int) -> float: return DB.calc("dm12", ctx("뛰어넘기", l)) * 2 / 3.0
func howl_radius(l: int) -> float: return c("짐승 울음", "calc2", l) * 2 / 3.0
