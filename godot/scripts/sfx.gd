extends Node
## 효과음: res://audio/sfx/<이름>_<번호>.ogg. 번호가 여러 개면 번갈아(같은 것 연속 금지) + 높낮이를 조금씩 바꿔 지루하지 않게.
## 배경 소리(amb_*)는 지역에 따라 서로 겹치며 바뀜. 크기는 설정의 효과음 값을 같이 씀

## 이름: [번호 개수, 크기 보정 dB, 같은 소리 최소 간격 초, 높낮이 흔들림]
const S := {
	"hit":[4,0,.05,.07], "crit":[1,0,.12,.05], "swing":[4,0,.08,.08], "bow":[1,0,.08,.07], "block":[3,0,.1,.06], "hurt":[3,0,.45,.05], "die":[1,0,1,0],
	"shout":[4,0,.3,.03], "whirl":[1,0,.25,.05], "slam":[1,0,.2,.05], "fire":[1,-4,.12,.08], "boom":[1,-3,.15,.08], "ice":[1,-3,.15,.06], "zap":[1,-3,.15,.08], "poison":[1,-3,.2,.06], "cast":[1,-3,.2,.05], "water":[1,-3,.15,.08],
	"beast_a":[3,0,.35,.08], "beast_d":[3,0,.12,.08], "imp_a":[3,0,.35,.08], "imp_d":[3,0,.12,.08], "undead_a":[3,0,.4,.08], "undead_d":[4,0,.12,.08], "bone_d":[3,0,.1,.08],
	"bug_a":[3,0,.35,.08], "bug_d":[3,0,.12,.08], "man_a":[3,0,.4,.06], "man_d":[3,0,.12,.06], "ogre_a":[3,0,.45,.07], "ogre_d":[2,0,.2,.07], "bat":[3,0,.35,.08], "ghost":[2,0,.5,.08],
	"boss":[1,0,1.5,.04], "boss_d":[1,0,1,0], "voice":[2,-2,.5,.05],
	"step":[4,0,.12,.08], "stepst":[4,0,.12,.08],
	"ui":[1,0,.04,.02], "pick":[2,0,.06,.05], "potion":[1,0,.06,.06], "coin":[4,0,.08,.06], "gem":[1,0,.06,.05], "rune":[1,0,.2,0], "rare":[1,0,.25,0], "drop":[2,0,.07,.07], "equip":[1,0,.08,.04], "drink":[1,0,.2,.05], "scroll":[1,0,.1,.04],
	"chest":[1,0,.2,.04], "crate":[3,0,.06,.08], "portal":[1,0,.3,0], "quest":[1,0,.6,0], "lvl":[1,0,.6,0], "anvil":[1,0,.2,.03], "altar":[1,0,.3,0], "bell":[1,0,1,0], "pig":[2,0,.4,.06]}
const FILE := {"lvl": "levelup"}
const MAX_V := 20
var streams := {}
var players: Array = []
var last := {}          # 이름 → 마지막 번호
var when := {}          # 이름 → 마지막 시각
var count := {}         # 점검용: 몇 번 났는지
var missing: Array = []
var amb: Array = []     # 배경 소리 두 칸 (겹치며 바뀜)
var amb_k := ""
var _i := 0
var _st := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var lim := AudioEffectHardLimiter.new(); lim.ceiling_db = -1.0; AudioServer.add_bus_effect(0, lim)      # 한꺼번에 울려도 찢어지지 않게
	for k in S:
		var a := []
		for i in S[k][0]:
			var p := "res://audio/sfx/%s_%d.ogg" % [FILE.get(k, k), i + 1]
			if ResourceLoader.exists(p): a.append(load(p))
			else: missing.append(p)
		streams[k] = a
	for i in MAX_V:
		var p := AudioStreamPlayer.new(); add_child(p); players.append(p)
	for i in 2:
		var p := AudioStreamPlayer.new(); p.volume_db = -60; add_child(p); amb.append(p)

func _vol() -> float: return linear_to_db(maxf(.001, G.cfg.get("sfx", 8) / 10.0))

func play(k: String, db := 0.0, pitch := 1.0) -> void:
	if not S.has(k): push_warning("효과음 없음: " + k); return
	var a: Array = streams[k]
	if a.is_empty() or int(G.cfg.get("sfx", 8)) <= 0: return
	var now := Time.get_ticks_msec() / 1000.0; var c: Array = S[k]
	if now - float(when.get(k, -9.0)) < c[2]: return
	when[k] = now; count[k] = int(count.get(k, 0)) + 1
	var n := randi() % a.size()
	if a.size() > 1 and n == int(last.get(k, -1)): n = (n + 1 + randi() % (a.size() - 1)) % a.size()
	last[k] = n
	var p: AudioStreamPlayer = null                      # 노는 칸 먼저, 없으면 가장 오래된 칸
	for j in MAX_V:
		var q: AudioStreamPlayer = players[(_i + j) % MAX_V]
		if not q.playing: p = q; _i = (_i + j + 1) % MAX_V; break
	if p == null: p = players[_i]; _i = (_i + 1) % MAX_V
	p.stream = a[n]; p.volume_db = _vol() + c[1] + db; p.pitch_scale = clampf(pitch * randf_range(1.0 - c[3], 1.0 + c[3]), .4, 2.5); p.play()

## 멀수록 작게. 화면 밖 먼 소리는 안 냄
func at(k: String, x: float, y: float, db := 0.0, pitch := 1.0) -> void:
	var d := Vector2(x - G.pl.x, y - G.pl.y).length()
	if d < 13.0: play(k, db - maxf(0, d - 2.0) * 1.1, pitch)

## 몬스터 종류 → [공격 소리, 쓰러지는 소리, 높낮이]
const MON := {
	"sleeper":["undead_a","undead_d",1.05], "yeti":["ogre_a","ogre_d",.85], "icewolf":["beast_a","beast_d",1.15], "iceworm":["bug_a","bug_d",.7], "owl":["bat","bat",.7], "icicle":["swing","crate",1.7], "stag":["beast_a","ogre_d",.8], "golem":["ogre_a","crate",.6], "wisp":["ghost","ghost",.95], "haesol":["man_a","boss_d",1.1], "nuri":["ghost","boss_d",.9], "garam":["boss","boss_d",.6], "oven":["boss","boss_d",.95],
	"vilechild":["beast_a","beast_d",1.25], "vilemother":["beast_a","beast_d",.7], "fingermage":["ghost","ghost",.8], "regurgitator":["bug_a","beast_d",.7], "doomknight":["man_a","man_d",.75], "megademon":["ogre_a","ogre_d",.9], "glass":["swing","crate",1.4], "convict":["undead_a","man_d",.9], "seohan":["man_a","boss_d",1.0], "judge":["ogre_a","boss_d",.9], "forgeman":["ogre_a","boss_d",.75], "mujin":["boss","boss_d",.75],
	"skeleton":["swing","bone_d",.9], "sk_archer":["","bone_d",1.05], "skmage":["cast","bone_d",1.0], "bonedoll":["imp_a","bone_d",1.15], "zombie":["undead_a","undead_d",1.0], "mummy":["undead_a","undead_d",.88], "unraveler":["undead_a","undead_d",.76],
	"foulcrow":["bat","bug_d",1.15], "vulture":["bat","beast_d",.85], "bird":["bat","beast_d",1.2], "batdemon":["bat","bug_d",1.0], "bat":["bat","bug_d",1.15], "vampire":["man_a","man_d",.8],
	"cindershaman":["cast","imp_d",.85], "cinder":["imp_a","imp_d",1.0], "dollshaman":["cast","imp_d",1.1], "dollblow":["imp_a","imp_d",1.35], "doll":["imp_a","imp_d",1.3], "frogdemon":["imp_a","imp_d",.62],
	"brute":["ogre_a","ogre_d",1.0], "thornhulk":["ogre_a","ogre_d",.8], "blunderbore":["ogre_a","ogre_d",.92], "bighead":["ogre_a","ogre_d",1.25], "gorgon":["ogre_a","ogre_d",1.1],
	"wraith":["ghost","ghost",1.0], "willowisp":["ghost","zap",1.5], "summoner":["voice","man_d",1.0], "mayor":["man_a","man_d",.85], "darkelder":["undead_a","undead_d",.8],
	"corruptrogue":["man_a","man_d",1.45], "cr_":["","man_d",1.45], "sandraider":["man_a","man_d",1.0], "zealot":["man_a","man_d",.95], "cantor":["cast","man_d",.9], "council":["man_a","man_d",.8], "darkguard":["man_a","man_d",.85], "bloodmage":["cast","man_d",.85],
	"pantherwoman":["beast_a","beast_d",1.3], "baboon":["beast_a","beast_d",1.15], "goatman":["beast_a","beast_d",.82], "quillrat":["beast_a","beast_d",1.5], "clawviper":["bug_a","beast_d",.8],
	"sandmaggot":["bug_a","bug_d",.75], "maggot":["bug_a","bug_d",.7], "larva":["bug_a","bug_d",1.2], "sandleaper":["bug_a","bug_d",1.1], "scarab":["bug_a","bug_d",1.0], "arach":["bug_a","bug_d",.9], "swarm":["bug_a","bug_d",1.5], "mosquito":["bug_a","bug_d",1.6], "scorpion":["bug_a","bug_d",.95],
	"slinger":["","man_d",1.4], "iron":["pig","ogre_d",.9], "hollow":["undead_a","bone_d",.7],
	"crowbride":["voice","man_d",1.4], "smith":["ogre_a","boss_d",.85], "matron":["voice","boss_d",1.25], "embalmer":["undead_a","boss_d",.7], "maw":["boss","boss_d",.85], "gaon":["voice","boss_d",.9]}
var _mc := {}
func mon(m: Dictionary) -> Array:
	var id := str(m.get("id", ""))
	if not _mc.has(id):
		var best := ""
		for k in MON:
			if id.begins_with(k) and k.length() > best.length(): best = k
		_mc[id] = MON[best] if best != "" else (["swing", "bone_d", 1.0] if m.get("type", "") in ["skel", "archer"] else ["beast_a", "beast_d", 1.0])
	return _mc[id]
func mon_atk(m: Dictionary, how: String) -> void:
	var g := mon(m); var big: bool = m.get("rank", 0) >= 2
	if how == "shot": at("fire" if m.t.kind == "caster" else "bow", m.x, m.y, -5)
	if g[0] != "" and (big or how == "voice" or randf() < .5): at(g[0], m.x, m.y, -1.0 if big else -4.0, g[2] * (.9 if big else 1.0))
	elif how == "mel": at("swing", m.x, m.y, -4, .9)
func mon_die(m: Dictionary) -> void:
	var g := mon(m); at(g[1], m.x, m.y, 0.0 if m.get("rank", 0) >= 2 else -2.0, g[2] * (.9 if m.get("rank", 0) >= 2 else 1.0))
func mon_hit(m: Dictionary, crit: bool) -> void:
	var w = G.P.eq.get("weapon"); var blunt: bool = w != null and w.has("d2") and DB.is_type(w.d2.code, "blun")
	at("hit", m.x, m.y, 0, .8 if blunt else 1.0)
	if crit: at("crit", m.x, m.y, -2)
	if mon(m)[1] == "bone_d" and randf() < .5: at("bone_d", m.x, m.y, -11, 1.25)

## 땅에 떨어질 때: 좋은 물건일수록 귀에 띄게
func loot(l: Dictionary) -> void:
	match l.kind:
		"gold": at("coin", l.x, l.y, -6)
		"pot": at("potion", l.x, l.y)
		"scroll": at("scroll", l.x, l.y, -6)
		"item":
			if D.is_rune(l.it): at("rune", l.x, l.y)
			elif l.it.has("d2") and (DB.is_type(l.it.d2.code, "gem") or DB.is_type(l.it.d2.code, "jewl")): at("gem", l.x, l.y)
			else:
				at("drop", l.x, l.y, -2)
				if int(l.it.get("r", 0)) >= 3: at("rare", l.x, l.y)
		_: at("drop", l.x, l.y, -6, 1.5)

## 발소리: 한 걸음마다 (pl.walk 는 걸은 거리×3)
func steps(walk: float, stone: bool) -> void:
	if walk < _st: _st = walk
	if walk - _st < 4.6: return
	_st = walk; play("stepst" if stone else "step")

func _amb_want() -> String:
	if not G.running or G.area.is_empty(): return ""
	var z: int = G.zone_now(); var th := str(G.area.get("th", ""))
	if z == 1 or z == 38: return "amb_fire"
	if z == 103 or z == 164: return "amb_fire"
	if z >= 165 and z <= 172: return "amb_field"
	if z >= 104 and z <= 142 and th == "field": return "amb_desert" if int(G.P.q.get("mujin", 0)) < 2 else "amb_field"
	if z == 40: return "amb_harbor"
	if z >= 75 and z <= 83: return "amb_rain" if int(G.P.q.get("gaon", 0)) < 2 else "amb_harbor"
	if z in [100, 101, 102]: return "amb_chant"
	if z >= 41 and z <= 46: return "amb_desert"
	if th == "cave": return "amb_cave"
	return "amb_field" if th == "field" else "amb_dungeon"
func _process(dt: float) -> void:
	var w := _amb_want()
	if w != amb_k:
		amb_k = w; amb.reverse()                       # 0 = 지금 나는 것, 1 = 사라지는 것
		var p: AudioStreamPlayer = amb[0]; p.stop()
		if w != "":
			var s = load("res://audio/sfx/%s_1.ogg" % w)
			if s is AudioStreamOggVorbis: s.loop = true
			p.stream = s; p.volume_db = -50; p.play()
	var on: bool = amb_k != "" and int(G.cfg.get("sfx", 8)) > 0
	amb[0].volume_db = move_toward(amb[0].volume_db, _vol() - (4.0 if G.paused else 0.0) if on else -60.0, dt * 30)
	if amb[1].playing:
		amb[1].volume_db = move_toward(amb[1].volume_db, -60.0, dt * 26)
		if amb[1].volume_db <= -59: amb[1].stop()
