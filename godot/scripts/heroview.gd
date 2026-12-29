extends Node2D
## Layered paper-doll hero (equipment changes the visible armour pieces) with projected shadow + rim light.

var world
const LAYERS := [["main","feet","legs","hands","chest","off","head"],["main","feet","legs","hands","chest","off","head"],["main","feet","legs","hands","chest","off","head"],
	["feet","legs","hands","chest","off","head","main"],["feet","legs","hands","chest","off","head","main"],["feet","legs","hands","chest","off","head","main"],
	["feet","legs","hands","main","chest","head","off"],["main","feet","legs","hands","chest","head","off"]]

static func hero_parts(eq: Dictionary) -> Dictionary:
	var g := func(s: String): return eq[s].b if eq.has(s) else ""
	var ar: String = g.call("armor"); var hm: String = g.call("helm"); var bt: String = g.call("boots"); var gl: String = g.call("gloves"); var w: String = g.call("weapon"); var s: String = g.call("shield")
	return {
		"head": {"hood":"leather_hood","helm":"chain_coif","horn":"plate_helm"}.get(hm, "head_short"),
		"chest": {"quilt":"cloth_shirt","leather":"leather_chest","chain":"chain_cuirass","plate":"plate_cuirass"}.get(ar, "default_chest"),
		"legs": {"quilt":"cloth_pants","leather":"leather_pants","chain":"chain_greaves","plate":"plate_greaves"}.get(ar, "default_legs"),
		"feet": ("plate_boots" if ar == "plate" else "chain_boots") if bt == "cboots" else ("leather_boots" if bt == "lboots" else "default_feet"),
		"hands": ("plate_gauntlets" if ar == "plate" else "chain_gloves") if gl == "cgloves" else ("leather_gloves" if gl == "lgloves" else "default_hands"),
		"main": {"dagger":"dagger","sword":"shortsword","axe":"hand_axe","broad":"longsword","hammer":"war_hammer","great":"greatsword"}.get(w, ""),
		"off": {"buckler":"buckler","round":"shield","tower":"kite_shield"}.get(s, ""),
	}

## 앞에 선 적에게 가려지지 않게 무기·궤적만 적보다 위에 한 번 더 그림
var over := []
var top: Node2D
## 휘두른 궤적(px_slash_<무기>, 네 칸): 앞쪽을 칠 때는 적 위에, 뒷모습일 때는 몸 뒤에 그림
var slash := []
const SLT := [.22, .27, .39, .48, .58]
func _slash(ci: CanvasItem) -> void:
	ci.draw_set_transform(slash[3]); Art.draw_px(ci, slash[0], slash[1], slash[2], 80.0); ci.draw_set_transform(Vector2.ZERO)
func _ready() -> void:
	top = Node2D.new(); top.z_index = 4; top.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; add_child(top); top.draw.connect(_draw_top)
func _draw_top() -> void:
	if slash.size() > 0 and slash[4]: _slash(top)
	if over.is_empty(): return
	top.draw_set_transform(over[5]); Art.draw_px(top, over[0], over[1], over[2], over[3], Color.WHITE, over[4])

func _process(_dt: float) -> void:
	position = D.iso(G.pl.x, G.pl.y)
	over = []; slash = []; queue_redraw(); top.queue_redraw()

func anim() -> Array:
	var pl: Dictionary = G.pl
	var a0: Dictionary = AS.A.hero.default_chest.a
	if pl.dead: return ["die", AS.aframe(a0.die, G.time - pl.deadAt)]
	if pl.spin > 0: return ["swing", int(floor((1 - pl.spin/.38) * 2 * a0.swing.n)) % int(a0.swing.n)]
	if pl.leap != null: return ["run", 3]
	if pl.castA > 0: return ["cast", mini(a0.cast.n - 1, int(floor((1 - pl.castA/.5) * a0.cast.n)))]
	if pl.swing > 0: return ["swing", mini(a0.swing.n - 1, int(floor((1 - pl.swing/pl.swingMax) * a0.swing.n)))]
	if pl.blockT > 0: return ["block", 0]
	if G.time - pl.mvT < .12: return ["run", AS.aframe(a0.run, G.time)]
	return ["stance", AS.aframe(a0.stance, G.time)]

func _layers(parts: Dictionary, an: String, dir: int, idx: int, p: Vector2, col: Color) -> void:
	for L in LAYERS[dir]:
		var key: String = parts[L]
		if key == "": continue
		AS.draw_spr(self, AS.A.hero[key], an, dir, idx, p, 1.0, col)

## 때리는 순간 한 발 내딛는 거리(그림자도 같이 움직임)
func step() -> Vector2:
	var pl: Dictionary = G.pl
	if pl.swing <= 0 or pl.spin > 0 or pl.dead or pl.castA > 0 or gear(G.P.eq) == "bow" or pl.get("atkk", "") == "throw": return Vector2.ZERO
	var fi := atk_frame(1 - pl.swing / pl.swingMax, 6); var o: Vector2 = D.iso(pl.fx, pl.fy).normalized() * [0.0, -2.5, 6.25, 5.0, 2.5, 0.0][fi]
	var a = pl.get("aim")
	if a is Vector2:                                 # 그림은 여덟 쪽뿐 → 무기 줄이 적 한가운데를 지나도록 옆으로 조금 비켜섬
		var d := Art.dir8(pl.fx, pl.fy); var u := Vector2.from_angle(deg_to_rad(ART_ANG[d])); var side := Vector2(float(SIDE_N.get(gear(G.P.eq), 0.0)), 0) if d == 4 else Vector2.ZERO
		o += (a - u * a.dot(u) - side).limit_length(16.0) * [0.0, .5, 1.0, 1.0, .5, 0.0][fi]
	return o.snapped(Vector2(1.25, 1.25))
const ART_ANG := [90.0, 30.0, 0.0, -30.0, -90.0, -150.0, 180.0, 150.0]      # 방향마다 그림 속 무기가 가리키는 화면 각도
const SIDE_N := {"spear": 11.0, "jav": 20.0, "fist": 13.0}                      # 뒷모습에서 무기가 몸 가운데보다 오른쪽에 있는 만큼

func _draw() -> void:
	var pl: Dictionary = G.pl
	var parts := hero_parts(G.P.eq)
	var lift := 0.0
	if pl.leap != null: lift = sin(pl.leap.t / pl.leap.dur * PI) * 30
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, .5)); draw_circle(Vector2(step().x, step().y * 2), 14, Color(0,0,0,.45)); draw_set_transform(Vector2.ZERO)
	if not pl.get("buffs", {}).is_empty():
		draw_set_transform(Vector2.ZERO, 0, Vector2(1, .5))
		var bi := 0
		for k in pl.buffs:
			var c: Color = {"shout": Color(1, .72, .4), "bo": Color(1, .85, .3), "bc": Color(.6, .8, 1), "frenzy": Color(1, .4, .4), "berserk": Color(.8, .4, 1), "conc": Color(.9, .9, .9)}.get(k, Color.WHITE)
			c.a = .35 + .15*sin(G.time*6 + bi)
			draw_arc(Vector2.ZERO, 22 + bi * 3, 0, TAU, 40, c, 2.0); bi += 1
		draw_set_transform(Vector2.ZERO)
	if _draw_art(pl, lift): return
	var dir := D.dir_of(pl.fx, pl.fy)
	if pl.spin > 0: dir = (dir + int(floor((1 - pl.spin/.38) * 16))) % 8
	var a := anim(); var an: String = a[0]; var idx: int = a[1]
	# projected silhouette shadow away from the nearest light
	var L: Array = world.light_at(pl.x, pl.y, true)
	var dv: Vector2 = L[0]; var ln: float = L[1]
	var d := -dv.y * ln * .55
	if absf(d) < .16: d = -.16 if d < 0 else .16
	if G.cfg.get("shadow", 1):
		draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(-dv.x*ln, d), Vector2.ZERO))
		_layers(parts, an, dir, idx, Vector2.ZERO, Color(0, 0, 0, .3))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var p := Vector2(0, -lift)
	_layers(parts, an, dir, idx, p, Color.WHITE)
	if L[2] > .08: _layers(parts, an, dir, idx, p, Color(1, .55, .27, L[2]*.13))
	if pl.hitT > 0: _layers(parts, an, dir, idx, p, Color(1, .4, .4, .35))
	if G.time - G.lvl_fx < 1.4:
		var k := (G.time - G.lvl_fx) / 1.4
		var w := 28 + k*12
		draw_rect(Rect2(-w/2, -160, w, 160), Color(1, .78, .47, .3*(1-k)))


# ===================== 2D 그림 자리: cls_<직업>_t<갑옷 단계>_<자세> (4방향 한 장) =====================
## 갑옷 겉모습 4단계: 0 속옷 · 1 가죽 · 2 경갑 · 3 중갑 (원칙 갑옷 코드 → 단계, 익셉·엘리트 포함)
const T1 := ["qui","lea","hla","stu","xui","xea","xla","xtu","uui","uea","ula","utu"]
const T3 := ["plt","fld","gth","ful","aar","xlt","xld","xth","xul","xar","ult","uld","uth","uul","uar"]
static func armor_tier(eq: Dictionary) -> int:
	var a = eq.get("armor")
	if a == null: return 0
	var code: String = a.d2.code if a.has("d2") else str(a.get("b", ""))
	if code in T1: return 1
	if code in T3: return 3
	return 2
## 무기 든 모습 갈래 (px_bar_g<갑옷>_<갈래>_…): 손도끼·칼·철퇴·큰도끼·양손칼·창·활·투창·맨손
const GEAR := {"axe":"axe","taxe":"axe","club":"mace","scep":"mace","mace":"mace","hamm":"mace","wand":"mace","swor":"sword","knif":"sword","tkni":"sword",
	"spea":"spear","aspe":"spear","pole":"spear","staf":"spear","bow":"bow","xbow":"bow","abow":"bow","jave":"jav","ajav":"jav"}
static var _gk := {}
static func gear(eq: Dictionary) -> String:
	var w = eq.get("weapon")
	if w == null: return "fist"
	if not w.has("d2"): return {"axe":"axe","hammer":"mace","great":"sword2"}.get(w.b, "sword")
	var c := str(w.d2.code); var one := eq.has("shield"); var key := c + str(one)
	if not _gk.has(key):
		var r := DB.row("weapons", "code", c); var k: String = GEAR.get(str(r.get("type", "")), "fist")
		if (k == "axe" or k == "mace") and str(r.get("wclass", "")) == "stf": k = "axe2"
		if k == "sword" and str(r.get("2handedwclass", "")) == "2hs" and not one: k = "sword2"      # 양손칼도 방패를 들면 한 손으로 잡음
		_gk[key] = k
	return _gk[key]
## 이 갑옷·무기 그림의 앞 이름. 아직 안 만든 갑옷 단계는 예전 그림
static func px_base(cls: String, tier: int, eq: Dictionary) -> String:
	var b := "px_%s_g%d_%s_" % [cls, tier, gear(eq)]
	return b if Art.has(b + "idle") else "px_%s_t%d_" % [cls, tier]

## 무기 겹치기 계열: wpn_<계열>
static func weapon_fam(eq: Dictionary) -> String:
	var w = eq.get("weapon")
	if w == null: return ""
	var cat: String = str(D.BASES.get(w.b, {}).get("cat", ""))
	match cat:
		"axe", "axe2": return "axe"
		"mace", "club", "hammer", "scepter": return "mace"
		"pole": return "pole"
		"spear", "jav": return "spear"
		"throw", "knife": return "throw"
		"bow", "xbow": return "bow"
		"staff", "wand": return "staff"
	return "sword"

func _draw_art(pl: Dictionary, lift: float) -> bool:
	var cls: String = G.P.get("cls", "bar")
	var tier := armor_tier(G.P.eq)
	if G.pl.dead and not G.P.get("corpses", []).is_empty(): tier = armor_tier(G.P.corpses[-1].eq)   # 쓰러질 때 입고 있던 갑옷 그대로
	if Art.has("px_%s_t%d_idle" % [cls, tier]): return _draw_px(pl, lift, cls, tier)
	var pose := "idle"; var sw := 0.0
	if pl.dead: pose = "idle"
	elif pl.castA > 0: pose = "cast"
	elif pl.spin > 0: sw = fmod((1 - pl.spin / .38) * 2, 1.0); pose = "swing1" if sw < .5 else "swing2"
	elif pl.swing > 0: sw = 1 - pl.swing / pl.swingMax; pose = "swing1" if sw < .5 else "swing2"
	var id := "cls_%s_t%d_%s" % [cls, tier, pose]
	if not Art.has(id): id = "cls_%s_t%d_idle" % [cls, tier]
	if not Art.has(id): return false
	var dir := Art.dir4(pl.fx, pl.fy)
	if pl.spin > 0: dir = int(floor((1 - pl.spin / .38) * 8)) % 4
	var H := 96.0
	var st := {"lift": lift, "ph": 0.0}
	if pl.dead: st.dead = clampf((G.time - pl.deadAt) / .4, 0, 1)
	elif G.time - pl.mvT < .12: st.walk = pl.walk * .9
	var wf := weapon_fam(G.P.eq)
	var behind := dir == 2
	if behind: _weapon(wf, dir, H, pose, sw, lift, id)
	Art.draw_unit(self, id, dir, H, st)
	if not behind: _weapon(wf, dir, H, pose, sw, lift, id)
	return true

## 픽셀랩 8방향 도트: 서 있기(숨쉬기)·걷기·공격·시전 애니메이션, 무기는 손 근처에 겹침
## 공격 여섯 칸 [준비, 치켜듦, 맞는 순간, 직후, 거둠, 처음 자세]의 끝나는 때(공격 시간의 비율). 모든 무기·방향이 같음
const ATKT := [.1, .22, .4, .58, .82, 1.0]
static func atk_frame(sw: float, n: int) -> int:
	if n != 6: return int(sw * n)
	for i in 6: if sw < ATKT[i]: return i
	return 5
const D8TO4 := [0, 0, 3, 2, 2, 2, 1, 0]          # 남·남동·동·북동·북·북서·서·남서 → 남서북동 손 표
func _draw_px(pl: Dictionary, lift: float, cls: String, tier: int) -> bool:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var gk := gear(G.P.eq); var base := px_base(cls, tier, G.P.eq); var armed := base.contains("_g")
	var atk := "px_%s_g%d_%s_attack" % [cls, tier, gk]                       # 맨손은 몸 그림은 예전 것 + 주먹질만 따로
	if pl.get("atkk", "") == "throw" and Art.has(base + "throw"): atk = base + "throw"
	if not Art.has(atk): atk = base + "attack"
	var dir := Art.dir8(pl.fx, pl.fy)
	var anim := "idle"; var fi := 0; var sw := 0.0; var pose := "idle"
	if pl.dead: anim = "idle"
	elif pl.castA > 0 and Art.has(base + "cast"):
		anim = "cast"; pose = "cast"; fi = int((1.0 - clampf(pl.castA / .5, 0, 1)) * Art.frames(base + "cast"))
	elif (pl.swing > 0 or pl.spin > 0) and Art.has(atk):
		sw = (1 - pl.swing / pl.swingMax) if pl.swing > 0 else fmod((1 - pl.spin / .38) * 2, 1.0)
		if pl.spin > 0: dir = int(floor((1 - pl.spin / .38) * 8)) % 8
		anim = "attack"; pose = "swing1" if sw < .5 else "swing2"; fi = 2 if pl.spin > 0 and Art.frames(atk) == 6 else atk_frame(sw, Art.frames(atk))
	elif G.time - pl.mvT < .12 and Art.has(base + "walk"):
		anim = "walk"; fi = int(G.time * (6.0 if pl.get("tired", false) else 10.0))
	elif not pl.dead and Art.has(base + "breathe"):
		anim = "breathe"; fi = int(G.time * 6.0)
	var id := atk if anim == "attack" else base + anim
	var H := 80.0                                   # 칸 64px → 80px(몸 약 60px): 문·상자·몬스터와 비율 맞춤
	if pl.dead:                                     # 쓰러짐: 옆으로 눕고 어두워짐 (실제 시간 0.4초, 1초 뒤 안내창)
		var k := clampf((Time.get_ticks_msec() - int(pl.get("deadMs", 0))) / 400.0, 0, 1)
		draw_set_transform(Vector2(0, -lift), -PI / 2 * k, Vector2.ONE)
		Art.draw_px(self, id, dir, 0, H, Color(1 - .45 * k, 1 - .5 * k, 1 - .5 * k), 0)
		draw_set_transform(Vector2.ZERO)
		return true
	var mod := Color.WHITE
	var wf := weapon_fam(G.P.eq); var d4: int = D8TO4[dir]
	if anim == "attack" or armed: wf = ""                    # 공격 그림에는 도끼가 그려져 있음 → 코드 무기는 숨김
	var off := Vector2.ZERO
	if d4 == 2: _weapon(wf, d4, H, pose, sw, lift, id)
	if anim == "attack" and pl.spin <= 0 and Art.frames(atk) == 6 and not (gk == "bow" or atk.ends_with("throw")):      # 때리는 순간 한 발 내딛음
		off = step(); draw_set_transform(off)
	if anim == "attack" and armed and pl.spin <= 0 and Art.has("px_slash_" + gk) and sw >= SLT[0] and sw < SLT[4]:
		var sf := 0
		for i in 4: if sw >= SLT[i]: sf = i
		slash = ["px_slash_" + gk, dir, sf, off, not dir in [3, 4, 5]]
		if not slash[4]: _slash(self); draw_set_transform(off)
	Art.draw_px(self, id, dir, fi, H, mod, lift); draw_set_transform(Vector2.ZERO)
	over = [atk + "_fx", dir, fi, H, lift, off] if anim == "attack" and pl.spin <= 0 and fi in [2, 3] and dir in [0, 1, 2, 6, 7] and Art.has(atk + "_fx") else []
	if d4 != 2: _weapon(wf, d4, H, pose, sw, lift, id)
	return true

## 손 위치(그림 칸 384×960 기준: 칸 가운데에서 x만큼, 위에서 y) — 순서 남·서·북·동. tools/art_spec.py HAND 와 같은 값
const HAND := {"idle": [[120, 700], [-110, 690], [-120, 700], [110, 690]],
	"swing1": [[90, 470], [60, 450], [-90, 470], [-60, 450]],
	"swing2": [[40, 740], [-170, 700], [-40, 640], [170, 700]],
	"cast": [[130, 560], [-160, 560], [-130, 560], [160, 560]]}
## 무기 계열별 [길이(그림 px, 주인공 키 720 기준), 손잡이 위치(무기 위끝에서 비율)] — art_spec.py WPN 과 같은 값
const WPN := {"sword": [520, .85], "axe": [480, .82], "mace": [460, .82], "pole": [900, .62], "spear": [900, .62],
	"throw": [260, .78], "bow": [640, .5], "staff": [760, .6]}

## 무기는 손 위치에 겹쳐 그림 (휘두를 때 각도 회전)
func _weapon(fam: String, dir: int, H: float, pose: String, sw: float, lift: float, id := "") -> void:
	if fam == "" or pl_dead(): return
	var t := Art.tex("wpn_" + fam)
	if t == null: return
	var hp: Array = HAND.get(pose, HAND.idle)[dir]
	var ov = Art.slots.get(id, {}).get("hand")            # 그림마다 손 위치가 다르면 slots.json "hand"([남,서,북,동] 칸 기준 [x,y])로 덮어씀
	if ov is Array and ov.size() == 4: hp = ov[dir]        # 그림 칸(384×960, 발끝 y=960) 기준 손 위치 → 게임 좌표
	var hand := Vector2(float(hp[0]) * H / 960.0, -(960.0 - float(hp[1])) * H / 960.0) + Vector2(0, -lift)
	var ang := -.5
	if pose.begins_with("swing"): ang = lerpf(-1.9, 1.3, sw)
	elif pose == "cast": ang = -1.2
	if dir == 1: ang = PI - ang
	var wl: Array = WPN.get(fam, WPN.sword)               # [무기 길이(그림 px), 손잡이 위치(위에서 비율)]
	var L := float(wl[0]) * H / 960.0
	var s := t.get_size() * (L / t.get_size().y)
	draw_set_transform(hand, ang + PI * .5, Vector2.ONE)
	draw_texture_rect(t, Rect2(-s.x / 2, -s.y * float(wl[1]), s.x, s.y), false)
	draw_set_transform(Vector2.ZERO)
func pl_dead() -> bool: return G.pl.dead
