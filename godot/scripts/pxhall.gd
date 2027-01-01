extends "res://scripts/pxcave.gd"
## 벽돌로 지은 던전: 반듯한 벽, 앞쪽은 낮은 벽, 벽 위는 돌 윗면이 얇게 보이고 그 너머는 어둠
const HLOW := ["bonesnow", "sleeprow", "charskel", "clothheap", "prayermats", "fishbones", "jfern", "rugs", "bandages", "books", "chains", "starcircle", "ritual", "candles", "skulls", "bones", "corpse", "skeleton", "shields", "crow", "grass_a", "fern", "deadbush", "stretcher"]
const HLIGHT := {"nightlamp": [3.4, 30, Color(.6, .76, 1)], "censer5": [2.2, 30, Color(1, .66, .36)], "shrinealtar": [3.6, 50, Color(1, .74, .42)], "eyestone": [3.0, 30, Color(1, .8, .4)], "emberwall": [3.8, 50, Color(1, .56, .25)], "spillar": [2.8, 70, Color(1, .6, .28)], "firstseat": [7.0, 40, Color(1, .66, .32)], "birthmarks": [1.8, 50, Color(1, .8, .5)], "emberlamp": [4.4, 92, Color(1, .56, .25)], "hearthseat": [6.0, 70, Color(1, .55, .22)], "bronzewall": [3.0, 60, Color(1, .52, .22)], "cinderheap": [2.6, 16, Color(1, .45, .18)], "lavapool": [3.6, 12, Color(1, .45, .15)], "lavacol": [3.0, 60, Color(1, .45, .15)], "foundry": [4.6, 40, Color(1, .52, .2)], "crucible": [3.4, 50, Color(1, .55, .2)], "brandfire": [3.0, 34, Color(1, .5, .22)], "marrowvat": [3.0, 20, Color(1, .6, .28)], "ironlamp": [3.8, 92, Color(1, .72, .42)], "medals": [2.4, 40, Color(1, .76, .45)], "coldpool": [2.6, 20, Color(.6, .78, 1)], "maptable": [2.4, 36, Color(1, .76, .45)], "goldlamp": [4.2, 92, Color(1, .42, .3)], "priestseat": [5.4, 60, Color(1, .6, .32)], "bloodbasin": [2.4, 30, Color(1, .22, .2)], "incensetbl": [3.4, 40, Color(1, .74, .42)], "spit": [3.4, 22, Color(1, .58, .26)], "dollpot": [3.4, 20, Color(1, .56, .24)], "dollthrone": [3.6, 40, Color(1, .62, .3)], "relicbox": [2.6, 40, Color(.5, 1, .7)], "cgate": [2.0, 20, Color(.5, .95, .7)], "offerbowl": [3.4, 40, Color(1, .6, .28)], "gbrazier": [4.0, 44, Color(1, .66, .3)], "voidlamp": [3.4, 60, Color(.55, .78, 1)], "bigbook": [3.4, 40, Color(1, .86, .5)], "goldpile": [1.8, 16, Color(1, .84, .4)], "kingthrone": [4.4, 60, Color(.5, .85, 1)], "oillamp": [3.8, 62, Color(1, .74, .42)], "meltpot": [4.6, 44, Color(1, .66, .26)], "snakealtar": [4.0, 58, Color(.45, 1, .5)], "incense": [2.0, 40, Color(.6, 1, .75)], "sandfall": [2.6, 70, Color(1, .88, .66)], "lantern": [2.6, 48, Color(1, .8, .5)], "altar": [2.0, 24, Color(1, .4, .3)], "stairup": [4.6, 44, Color(.86, .93, 1)], "sconce": [3.8, 64, Color(1, .74, .42)], "torch": [3.6, 62, Color(1, .62, .3)], "brazier": [4.2, 44, Color(1, .55, .22)], "candles": [1.8, 16, Color(1, .75, .4)], "altarc": [3.4, 50, Color(1, .72, .4)], "saint": [2.6, 46, Color(1, .6, .28)], "glass": [3.0, 60, Color(1, .66, .4)],
	"matthrone": [5.0, 70, Color(1, .66, .36)], "starcircle": [3.6, 4, Color(.45, .65, 1)], "stardesk": [2.2, 36, Color(1, .76, .45)], "forge": [4.4, 34, Color(1, .5, .22)], "ritual": [3.2, 4, Color(1, .25, .18)], "lectern": [1.8, 40, Color(1, .8, .5)], "stairdown": [2.2, 10, Color(.6, .7, 1)], "eggs": [1.6, 16, Color(.8, .9, .8)]}
## 층 빛깔: 바닥, 벽
const HTINT := {175: [Vector3(1.24, 1.2, 1.24), Color(1.0, .98, 1.08)], 178: [Vector3(1.24, 1.22, 1.22), Color(1.0, 1.0, 1.04)], 189: [Vector3(1.18, 1.2, 1.26), Color(.96, 1.0, 1.08)], 181: [Vector3(1.14, 1.2, 1.3), Color(.94, 1.0, 1.1)], 183: [Vector3(1.18, 1.2, 1.26), Color(.98, 1.0, 1.06)], 186: [Vector3(1.2, 1.22, 1.26), Color(.98, 1.0, 1.06)], 190: [Vector3(1.4, 1.26, 1.1), Color(1.14, 1.04, .94)], 192: [Vector3(1.5, 1.32, 1.14), Color(1.18, 1.06, .96)],
	143: [Vector3(1.3, 1.22, 1.16), Color(1.05, 1, .96)], 145: [Vector3(1.3, 1.22, 1.16), Color(1.05, 1, .96)], 159: [Vector3(1.3, 1.2, 1.12), Color(1.05, 1, .95)], 146: [Vector3(1.12, 1.18, 1.28), Color(.94, 1.0, 1.1)], 163: [Vector3(1.16, 1.18, 1.24), Color(.96, 1.0, 1.06)], 151: [Vector3(1.28, 1.22, 1.12), Color(1.04, 1, .94)], 153: [Vector3(1.28, 1.2, 1.14), Color(1.06, 1, .96)], 156: [Vector3(1.4, 1.18, 1.04), Color(1.14, 1, .92)], 160: [Vector3(1.4, 1.2, 1.08), Color(1.14, 1, .94)], 162: [Vector3(1.5, 1.24, 1.08), Color(1.2, 1.02, .92)],
	88: [Vector3(1.3, 1.2, 1.06), Color(1.05, .98, .88)], 92: [Vector3(1.12, 1.18, 1.2), Color(.95, 1.02, 1.05)], 94: [Vector3(1.16, 1.22, 1.12), Color(1, 1.05, 1)], 100: [Vector3(1.3, 1.16, 1.16), Color(1.15, 1.0, 1.0)], 102: [Vector3(1.4, 1.2, 1.2), Color(1.2, 1.0, 1.0)], 51: [Vector3(1.35, 1.3, 1.24), Color(1, 1, 1)], 52: [Vector3(1.1, 1.06, 1), Color(1.1, 1.05, 1)], 66: [Vector3(1.24, 1.16, 1.04), Color(1.1, 1.05, 1)], 73: [Vector3(1.2, 1.14, 1.08), Color(1.1, 1.05, 1.05)], 74: [Vector3(1.15, 1.1, 1.25), Color(1.1, 1.0, 1.15)],
	47: [Vector3(1.15, 1.17, 1.12), Color(1, 1.04, 1)], 55: [Vector3(1.3, 1.24, 1.14), Color(1, 1, 1)], 56: [Vector3(1.3, 1.24, 1.22), Color(1, .98, .98)], 65: [Vector3(1.4, 1.22, 1.02), Color(1.05, .97, .9)], 58: [Vector3(1.15, 1.16, 1.12), Color(1, 1.08, 1)],
	18: [Vector3(1, 1, 1.02), Color(1, 1, 1.04)], 21: [Vector3(1, 1, 1.08), Color(1.1, 1.1, 1.2)], 25: [Vector3(1.05, 1.05, 1.12), Color(1.15, 1.15, 1.25)], 28: [Vector3(1, 1, .95), Color(1, 1, .96)], 29: [Vector3(1, .95, .9), Color(1, .95, .9)], 32: [Vector3(.96, 1.06, 1.1), Color(.92, 1.04, 1.14)], 33: [Vector3(1.04, 1, .96), Color(1.06, 1, .96)], 34: [Vector3(1.05, .86, .84), Color(1.05, .82, .8)], 37: [Vector3(1, .88, .88), Color(1, .86, .86)]}
var th := "crypt"
func _init() -> void: atlas = "px_hall"; lowset = HLOW; lights = HLIGHT
func setup(w, map: Dictionary) -> void:
	if int(map.hf) >= 40: atlas = load("res://scripts/pxmap.gd").atlas_of(int(map.hf))
	th = map.wall; var c: Array = HTINT[load("res://scripts/pxmap.gd").hall_of(int(map.hf))]; look = ["px_hg_" + str(map.hgnd), c[0], c[1], {}, true]
	super(w, map)
	# 경계를 반듯하게, 벽 위 돌 윗면
	var sh := Shader.new(); sh.code = CSH.replace("t + j * 0.42)", "t + j * 0.03)").replace("t + j) / msize", "t + j * 0.35) / msize").replace("t + j * 0.8)", "t + j * 0.5)").replace("k = 6; mu = floor(mix(1.0, 0.0, smoothstep(0.50, 0.74, d + a.b * 0.03)) * 7.0) / 7.0;", "k = 6; mu = d < 0.516 ? 0.25 : (d < 0.545 ? 0.9 : 0.0);")
	if th == "void": sh.code = sh.code.replace("k = 6; mu = d < 0.516", "k = 6; vo = 1.0; mu = d < 0.516").replace("int k = 0;", "int k = 0; float vo = 0.0;").replace("	if (k == 7) {", "	if (d > 0.522) {\n		float h = fract(sin(dot(vec2(p), vec2(12.9898, 78.233))) * 43758.5453); vec2 q = vec2(p) * 0.011;\n		float nb = sin(q.x * 1.7 + sin(q.y * 2.3)) * sin(q.y * 1.9 - sin(q.x * 1.3));\n		c = mix(vec3(0.035, 0.028, 0.085), vec3(0.17, 0.09, 0.30), floor(clamp(nb, 0.0, 1.0) * 5.0 + a.r * 0.8) / 5.0);\n		if (h > 0.9975) c = vec3(0.75, 0.8, 1.1) * (0.6 + 0.4 * sin(TIME * 1.6 + h * 9000.0));\n	}\n	if (k == 7) {")
	(mat as ShaderMaterial).shader = sh
func _pick_look(_m) -> void: pass
func _face(n: String, tl: Vector2, p: Vector2, x: int, y: int, info: Dictionary) -> void: super(n, tl, p, x, y, info)
func _wall_at(x: int, y: int, h: int, info: Dictionary, sh: Flat, lows: Array) -> void:
	if th == "void":                                       # 바닥 끝에서 아래로 드리운 옆면
		if not _rock(x, y): return
		var q := iso(x + .5, y + .5) - Vector2(0, 30); var hh := 46.0 * PX
		if y > 0 and not _rock(x, y - 1): _face("voids%d" % posmod(x, 10), iso(x, y) + Vector2(0, hh), q, x, y, info)
		if x > 0 and not _rock(x - 1, y): _face("voide%d" % posmod(-y, 10), Vector2(iso(x, y + 1).x, iso(x, y).y + hh), q, x, y, info)
		return
	if not _rock(x, y) or mp.clr.has(Vector2i(x, y)): return
	var so := _open(x, y + 1); var ea := _open(x + 1, y); var nb := 0
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: if _rock(x + d.x, y + d.y): nb += 1
	if nb == 0: _put({"giant": "gpillar", "sky": "spillar", "mine": "post", "post": "post", "shrine": "pillar"}.get(th, ("f" if th == "faith" else "") + ["pillar", "pillar", "pillar", "pillarb"][(h >> 5) % 4]), iso(x + .5, y + .5), x, y, info, sh, lows); return      # 방 안 기둥
	if not so and not ea: return
	var l := "l" if _hides(x, y) else ""; var p := iso(x + .5, y + .5)
	if so: _face("%ss%s%d" % [th, l, posmod(x, 10)], iso(x, y + 1) + Vector2(0, 2), p, x, y, info)
	if ea: _face("%se%s%d" % [th, l, posmod(-y, 10)], Vector2(iso(x + 1, y + 1).x, iso(x + 1, y).y + 2), p, x, y, info)
func _tree(_x: int, _y: int, _adj: bool, _h: int) -> String: return ""
func _tuft(x: int, y: int, h: int, near: bool) -> String:
	if mp.clr.has(Vector2i(x, y)): return ""
	var r := h % 100
	if int(mp.hf) == 32: return ["grass_a", "fern", "deadbush"][(h >> 7) % 3] if (near and r < 22) or (kind[y * W + x] > .6 and r < 26) else ""
	if near and r < 3: return ["bones", "skulls", "books" if th == "tower" else "bones"][(h >> 7) % 3]
	return ""
