extends Node
## 배경음악: res://audio/bgm/<이름>.ogg + loops.json(되돌아갈 자리, 초). 지역이 바뀌면 겹치며 바뀌고, 떠났던 지역에 곧 돌아오면 듣던 데서 이어짐.
## 첫 화면·이야기 음악(audio/intro.ogg)은 menu.gd / pxstory.gd 가 따로 냄

const BASE := -5.0                 # 효과음보다 한 걸음 뒤
const KEEP := 240.0                # 이 시간(초) 안에 돌아오면 이어서
const BOSS := {"matron": "boss1", "maw": "boss2", "gaon": "boss3", "mujin": "boss1", "garam": "boss2", "oven": "boss3"}
var loops := {}
var pls: Array = []                # 0 = 지금 곡, 1 = 사라지는 곡
var key := ""
var pos := {}                      # 곡 → [듣던 자리, 떠난 때]
var foe = null                     # 지금 음악을 부른 우두머리
var far_t := 0.0
var hush := 0.0                    # 우두머리를 쓰러뜨린 뒤 잠깐 조용히
var fin := 1.5; var fout := 1.5    # 커지는·작아지는 데 걸리는 초
var g := [0.0, 0.0]                # 두 곡의 지금 크기(0~1)
var _scan := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var j = JSON.parse_string(FileAccess.get_file_as_string("res://audio/bgm/loops.json"))
	if j is Dictionary: loops = j
	for i in 2:
		var p := AudioStreamPlayer.new(); p.volume_db = -80; add_child(p); pls.append(p)

func zone_track(z: int, th: String) -> String:
	if z == 1: return "town1"
	if z == 40: return "town2"
	if z == 75: return "town3"
	if z == 74: return "library"
	if z == 103 or z == 164: return "town1"
	if z >= 190 and z <= 192: return "temple3"
	if z >= 175 and z <= 177: return "abbey"
	if z >= 186 and z <= 188: return "tomb2"
	if z >= 165: return "field1" if th == "field" else "cave" if th == "cave" else "crypt1"
	if z >= 160 and z <= 162 or z == 156: return "ember4"
	if z in [143, 144, 145, 159] or (z >= 104 and z <= 108) or (z >= 140 and z <= 142): return "field4" if th == "field" else "crypt1"
	if z == 146 or z == 147 or z == 148 or z == 163: return "abbey"
	if th == "cave": return "cave"
	if th == "field":
		if z == 38 or z == 27 or z == 32: return "abbey"          # 꺼지지 않는 마을, 구휼원 뜰
		return "field3" if z >= 76 and z <= 83 else "field2" if z >= 41 and z <= 46 else "field1"
	if z >= 84 and z <= 102: return "temple3"
	if z >= 47 and z <= 73: return "tomb2"
	if (z >= 28 and z <= 33) or z == 37: return "abbey"
	return "crypt1"

func _find_foe() -> void:
	var best = null; var bs := -1
	for m in G.area.mons:
		if m.dead or not m.aggro or int(m.get("rank", 0)) < 2 or str(m.get("su", "")) == "": continue
		if Vector2(m.x - G.pl.x, m.y - G.pl.y).length() < 13.0 and int(m.rank) > bs: best = m; bs = int(m.rank)
	if best != null: foe = best; far_t = 0.0; hush = 0.0

func want(dt: float) -> String:
	if not G.running or G.area.is_empty(): foe = null; hush = 0.0; return ""
	if foe != null:
		if foe.dead: foe = null; hush = 5.0
		elif not G.area.mons.has(foe) or G.in_town(): foe = null
		else:
			far_t = far_t + dt if Vector2(foe.x - G.pl.x, foe.y - G.pl.y).length() > 19.0 else 0.0
			if far_t > 3.0: foe = null
	_scan -= dt
	if _scan <= 0.0 and not G.in_town():
		_scan = .3
		if foe == null or int(foe.rank) < 3: _find_foe_keep()
	if foe != null: return BOSS.get(str(foe.get("id", "")).rstrip("0123456789"), "named")
	if hush > 0.0: hush -= dt; return ""
	return zone_track(G.zone_now(), str(G.area.get("th", "")))
func _find_foe_keep() -> void:
	var old = foe; _find_foe()
	if old != null and not old.dead and foe != null and int(foe.rank) <= int(old.rank): foe = old

func _swap(w: String) -> void:
	if key != "": pos[key] = [pls[0].get_playback_position(), Time.get_ticks_msec() / 1000.0]
	var fight := w == "named" or w.begins_with("boss"); var was := key == "named" or key.begins_with("boss")
	fout = .5 if fight else 2.5 if was else 1.5
	fin = .15 if fight else 3.0 if key == "" else 1.8
	key = w; pls.reverse(); g.reverse()
	var p: AudioStreamPlayer = pls[0]; p.stop(); g[0] = 0.0
	if w == "": return
	var path := "res://audio/bgm/%s.ogg" % w
	if not ResourceLoader.exists(path): push_warning("음악 없음: " + w); return
	var s = load(path); s.loop = true; s.loop_offset = float(loops.get(w, 0.0)); p.stream = s
	var at := 0.0
	if not fight and pos.has(w) and Time.get_ticks_msec() / 1000.0 - pos[w][1] < KEEP: at = pos[w][0]
	p.volume_db = -80; p.play(at)

func _process(dt: float) -> void:
	var w := want(dt)
	if w != key: _swap(w)
	var c := int(G.cfg.get("bgm", 7)); var v := linear_to_db(maxf(.001, c / 10.0)) + BASE - maxf(5.0 if G.paused else 0.0, 9.0 * Voice.duck)
	g[0] = minf(1.0, g[0] + dt / fin); g[1] = maxf(0.0, g[1] - dt / fout)
	for i in 2:
		var p: AudioStreamPlayer = pls[i]
		if not p.playing: continue
		p.volume_db = v + linear_to_db(maxf(.0001, sqrt(g[i]))) if c > 0 else -80.0      # 곡이 겹치는 동안 소리가 푹 꺼지지 않게
		if i == 1 and g[1] <= 0.0: p.stop()
