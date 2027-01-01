extends "res://scripts/pxout.gd"
## 도트 동굴: 이어진 암벽, 앞쪽은 낮은 바위와 어둠. 바닥 종류와 어둠은 흩뜨린 마스크로 경계가 안 보이게
const CSH := """
shader_type canvas_item;
uniform sampler2D ground : filter_nearest, repeat_disable;
uniform sampler2D noise : filter_nearest, repeat_enable;
uniform sampler2D m1 : filter_linear, repeat_disable;   // r 다져진 길, g 이끼, b 진흙, a 갈라진 바위
uniform sampler2D m2 : filter_linear, repeat_disable;   // r 썩은 살, b 물, a 벽에서의 거리(0.5 = 벽 선, 클수록 벽 속)
uniform vec2 msize;
uniform vec3 tint = vec3(1.0);
varying vec2 wp;
void vertex() { wp = VERTEX; }
vec3 lay(int k, ivec2 p) { ivec2 q = ivec2(((p.x % 832) + 832) % 832, ((p.y % 416) + 416) % 416); return texelFetch(ground, q + ivec2((k % 2) * 832, (k / 2) * 416), 0).rgb; }
void fragment() {
	ivec2 p = ivec2(floor(wp / 1.25));
	vec2 w = (vec2(p) + 0.5) * 1.25;
	vec2 t = vec2(w.x / 32.0 + w.y / 16.0, w.y / 16.0 - w.x / 32.0) * 0.5;
	vec3 a = texelFetch(noise, ivec2(p.x & 255, p.y & 255), 0).rgb - 0.5;
	vec3 b = texelFetch(noise, ivec2((p.x + 97) & 255, (p.y * 2 + 41) & 255), 0).rgb - 0.5;
	vec2 j = vec2(a.r * 2.6 + a.g * 1.3 + a.b * 0.55, b.r * 2.6 + b.g * 1.3 + b.b * 0.55);
	vec4 x = texture(m1, (t + j) / msize);
	vec4 y = texture(m2, (t + j * 0.8) / msize);
	float d = texture(m2, (t + j * 0.42) / msize).a;
	float n = a.g * 0.5 + a.b * 0.35;
	int k = 0; float mu = 1.0;
	if (x.a + n > 0.5) k = 1;
	if (x.g + n * 0.6 > 0.45) k = 2;
	if (x.b + n * 0.6 > 0.45) k = 3;
	if (x.r + n * 0.5 > 0.5) k = 4;
	if (y.r + n * 0.7 > 0.5) k = 5;
	float wa = texture(m2, (t + j * 0.35) / msize).b;
	if (wa > 0.30) { k = 3; mu = 0.62; }
	if (wa > 0.46) k = 7;
	mu *= mix(0.62, 1.0, smoothstep(0.49, 0.36, d));                       // 벽 밑 그늘
	if (d > 0.5) { k = 6; mu = floor(mix(1.0, 0.0, smoothstep(0.50, 0.74, d + a.b * 0.03)) * 7.0) / 7.0; }   // 바위 위 → 어둠
	vec3 c = lay(k, p) * mu * tint;
	if (k == 7) {
		float s = sin(w.y * 0.35 + w.x * 0.06 + TIME * 0.8 + a.r * 9.0);
		c = c * 1.1 + vec3(0.0, 0.02, 0.025);
		if (s > 0.94 && a.g > 0.05) c += vec3(0.07, 0.13, 0.13);
	}
	COLOR = vec4(c, 1.0);
}
"""
const CLOW := ["mudpit", "ember", "ice_b", "rails", "moss", "ritual", "fur", "rock_c", "mush_b", "fern", "bones", "skulls", "corpse", "skeleton", "shields", "wheel", "crow", "stump_seat"]
const CLIGHT := {"icepillar": [2.6, 50, Color(.5, .8, 1)], "icebloom": [1.8, 20, Color(.5, .8, 1)], "icepool": [2.4, 10, Color(.45, .7, 1)], "frozenman": [2.0, 40, Color(.55, .82, 1)], "glasspillar": [2.4, 50, Color(.45, .95, .8)], "glasstears": [3.4, 20, Color(.55, .85, 1)], "lavapool": [3.8, 10, Color(1, .45, .15)], "lavacol": [3.0, 60, Color(1, .45, .15)], "firecyst": [2.4, 20, Color(1, .48, .18)], "glowshroom": [3.2, 30, Color(.4, .75, 1)], "eggpile": [2.2, 26, Color(.75, .85, .95)], "eggs": [1.6, 16, Color(.8, .9, .9)], "motherweb": [4.0, 40, Color(.8, .88, 1)], "webpillar": [2.0, 50, Color(.7, .8, .95)], "mudpit": [2.2, 8, Color(.5, .9, .45)], "bogidol": [2.4, 40, Color(.5, .95, .5)], "slimepod": [2.6, 20, Color(.95, .9, .4)], "birthnest": [4.4, 40, Color(.9, .9, .5)], "eggwall": [2.4, 26, Color(.85, .95, .75)], "slimecol": [2.0, 50, Color(.9, .85, .4)], "coalcart": [3.4, 26, Color(1, .55, .22)], "kiln": [3.0, 26, Color(1, .52, .22)], "ladder": [4.4, 60, Color(.86, .93, 1)], "icecol": [2.6, 40, Color(.5, .8, 1)], "exit": [6.0, 40, Color(.86, .93, 1)], "mush_a": [3.2, 36, Color(.42, .95, .85)], "mush_c": [2.4, 34, Color(.62, .95, .42)], "brazier": [4.2, 44, Color(1, .55, .22)], "campfire": [5.0, 22, Color(1, .6, .28)],
	"torch": [3.6, 62, Color(1, .62, .3)], "candles": [1.8, 16, Color(1, .75, .4)], "ritual": [3.2, 4, Color(1, .25, .18)], "idol": [2.0, 60, Color(1, .28, .2)], "tools": [2.4, 24, Color(1, .8, .5)], "lantern": [2.6, 48, Color(1, .8, .5)]}

## 굴 갈래: 바닥 그림, 바닥 빛깔, 벽 빛깔, 바꿔 놓을 소품, 이끼 있음
const LOOK := {"snow": ["px_snowground", Vector3(1.1, 1.14, 1.22), Color(.86, .96, 1.14), {"mush_b": "ice_b", "fern": "ice_b", "stal_b": "icicles", "stal_c": "icicles", "mush_a": "nest5", "mush_c": "bonesnow"}, false],
	"ice5": ["px_ice5ground", Vector3(1.06, 1.14, 1.28), Color(.74, .96, 1.3), {"mush_b": "ice_b", "fern": "ice_b", "stal_b": "icicles", "stal_c": "icicles", "spk_c": "icicles", "spk_b": "icepillar", "mush_a": "icepillar", "mush_c": "icebloom"}, false],
	"glass": ["px_glassground", Vector3(1.1, 1.2, 1.16), Color(.62, .94, .84), {"mush_b": "rock_c", "fern": "rock_c", "mush_a": "glasspillar", "mush_c": "glassbloom", "stal_b": "glassbloom"}, false],
	"lava": ["px_lavaground", Vector3(1.24, 1.08, 1.0), Color(1.1, .8, .68), {"mush_b": "rock_c", "fern": "ember", "mush_a": "lavacol", "mush_c": "firecyst"}, false],
	"web": ["px_webground", Vector3(1.2, 1.18, 1.16), Color(.86, .9, .98), {"mush_b": "rock_c", "mush_a": "webpillar", "mush_c": "eggs"}, true],
	"bog": ["px_bogground", Vector3(1.2, 1.24, 1.12), Color(.8, 1.0, .84), {"mush_a": "glowshroom", "mush_c": "glowshroom", "rock_c": "fern"}, true],
	"worm": ["px_wground", Vector3(1, 1, 1), Color(1.12, .92, .72), {"mush_b": "rock_c", "fern": "rock_c", "mush_a": "slimepod", "mush_c": "slimepod"}, false],
	"den": ["px_cground", Vector3(1, 1, 1), Color.WHITE, {}, true],
	"ice": ["px_iground", Vector3(1, 1, 1), Color(.78, .98, 1.32), {"mush_b": "ice_b", "fern": "ice_b", "stal_b": "icicles", "stal_c": "icicles", "spk_c": "icicles", "spk_b": "icecol", "mush_a": "icecol", "mush_c": "icicles"}, true],
	"char": ["px_cground", Vector3(1.04, .9, .78), Color(1.04, .88, .74), {"mush_b": "rock_c", "fern": "ember", "mush_c": "rock_c"}, false],
	"well": ["px_cground", Vector3(.8, 1.04, .92), Color(.8, 1.02, .94), {"rock_c": "fern", "stal_b": "mush_b"}, true],
	"iron": ["px_cground", Vector3(1.12, .84, .72), Color(1.12, .82, .7), {"mush_b": "rock_c", "fern": "rock_c", "mush_a": "stal_b", "mush_c": "rock_c"}, false],
	"pit": ["px_cground", Vector3(.98, .92, .98), Color(.98, .9, .94), {"mush_b": "rock_c", "fern": "rock_c"}, false]}
var look: Array = LOOK.den
func _nm(n: String) -> String: var b := n.trim_suffix("~"); return look[3][b] + n.substr(b.length()) if look[3].has(b) else n
func _init() -> void: atlas = "px_cave"; lowset = CLOW; lights = CLIGHT

func setup(w, map: Dictionary) -> void:
	world = w; mp = map; W = mp.W; H = mp.H; look = look if mp.has("wall") else LOOK[str(mp.get("cth", "den"))]
	at = Art.tex(atlas); J = JSON.parse_string(FileAccess.get_file_as_string("res://art/%s.json" % atlas))
	heath = MapGen.vnoise(W, H, 13, 771); kind = MapGen.vnoise(W, H, 21, 3391)
	var a := PackedByteArray(); a.resize(W * H * 4); var b := PackedByteArray(); b.resize(W * H * 4)
	var sd := _dist()
	for i in W * H:
		if heath[i] > .56: a[i * 4 + 3] = 255
		if kind[i] > .66 and look[4]: a[i * 4 + 1] = 255
		if mp.road[i]: a[i * 4] = 255
		b[i * 4 + 3] = clampi(int(127.5 + sd[i] * 20.0), 0, 255)
	for q in mp.yards:
		var r: float = q[2]; var ch := int(q[3])
		for y in range(maxi(0, int(q[1] - r) - 1), mini(H, int(q[1] + r) + 2)):
			for x in range(maxi(0, int(q[0] - r) - 1), mini(W, int(q[0] + r) + 2)):
				if Vector2(x + .5 - q[0], y + .5 - q[1]).length() > r: continue
				var i := (y * W + x) * 4
				if ch == 7: b[i + 2] = 255
				elif ch == 5: b[i] = 255
				else:
					for z in 4: a[i + z] = 0
					if ch > 0: a[i + {1: 3, 2: 1, 3: 2, 4: 0}[ch]] = 255
	mat = ShaderMaterial.new(); var sh := Shader.new(); sh.code = CSH; mat.shader = sh
	mat.set_shader_parameter("ground", Art.tex(look[0])); mat.set_shader_parameter("noise", Art.tex("px_noise")); mat.set_shader_parameter("msize", Vector2(W, H)); mat.set_shader_parameter("tint", look[1])
	mat.set_shader_parameter("m1", ImageTexture.create_from_image(Image.create_from_data(W, H, false, Image.FORMAT_RGBA8, a))); mat.set_shader_parameter("m2", ImageTexture.create_from_image(Image.create_from_data(W, H, false, Image.FORMAT_RGBA8, b)))

func _rock(x: int, y: int) -> bool:
	return x < 0 or y < 0 or x >= W or y >= H or (mp.t[y * W + x] == 0 and not mp.pxb.has(Vector2i(x, y)))
## 벽 선까지의 거리: 바닥은 음수, 바위 속은 양수 (−4 … 6칸)
func _dist() -> PackedFloat32Array:
	var out := PackedFloat32Array(); out.resize(W * H)
	for side in 2:
		var q: Array[int] = []; var d := PackedInt32Array(); d.resize(W * H); d.fill(-1)
		for i in W * H: if _rock(i % W, i / W) == (side == 1): d[i] = 0; q.append(i)
		var h := 0
		while h < q.size():
			var i := q[h]; h += 1
			if d[i] >= 6: continue
			for n in ([i - 1] if i % W > 0 else []) + ([i + 1] if i % W < W - 1 else []) + ([i - W] if i >= W else []) + ([i + W] if i < W * (H - 1) else []):
				if d[n] < 0: d[n] = d[i] + 1; q.append(n)
		for i in W * H:
			var v := (6.0 if d[i] < 0 else float(d[i])) - .5
			if d[i] != 0: out[i] = v if side == 0 else -minf(4.0, v)
	return out

const NW := 40
func _open(x: int, y: int) -> bool: return not _rock(x, y)
## 이 바위 칸의 뒤쪽(화면 위)에 걸을 땅이 가까우면 높은 벽이 그 땅을 가림 → 낮은 벽으로
func _hides(x: int, y: int) -> bool:
	for k in range(1, 5):
		if _open(x - k, y - k) or _open(x - k, y - k + 1) or _open(x - k + 1, y - k): return true
	return false
func _face(n: String, tl: Vector2, p: Vector2, x: int, y: int, info: Dictionary) -> void:
	var e = J[n]; var s := PropS.new(); var r := Rect2(e.r[0], e.r[1], e.r[2], e.r[3])
	s.texture = at; s.region_enabled = true; s.region_rect = r; s.centered = false; s.scale = Vector2(PX, PX); s.position = p; s.offset = (tl - p) / PX - Vector2(0, r.size.y - 14.0)
	s.tx = x; s.ty = y; s.r0 = r; s.n = 1; s.set_process(false); s.modulate = look[2]; info.props.add_child(s)
func _wall_at(x: int, y: int, h: int, info: Dictionary, sh: Flat, lows: Array) -> void:
	if not _rock(x, y) or mp.clr.has(Vector2i(x, y)): return
	var so := _open(x, y + 1); var ea := _open(x + 1, y)
	if not so and not ea: return
	var nb := 0
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: if _rock(x + d.x, y + d.y): nb += 1
	if nb == 0: _put(_nm(["spk_b", "spk_a", "low_a", "spk_c"][(h >> 5) % 4] + ("~" if h % 2 else "")), iso(x + .5, y + .5), x, y, info, sh, lows); return      # 홀로 선 바위
	var l := "l" if _hides(x, y) else ""; var p := iso(x + .5, y + .5)
	if so: _face("ws%s%d" % [l, posmod(x + y * 7, NW)], iso(x, y + 1) + Vector2(0, 2), p, x, y, info)
	if ea: _face("we%s%d" % [l, posmod(-y + x * 7, NW)], Vector2(iso(x + 1, y + 1).x, iso(x + 1, y).y + 2), p, x, y, info)
	# 벽 밑에 기댄 바위·석순: 곧은 벽 선을 깨뜨림
	if h % 100 < 24 and Vector2(x, y).distance_to(mp.entr) > 3.6:
		var L := ["low_b", "stal_c", "rim_d", "spk_c", "low_a", "low_c", "stal_b", "rim_d", "mush_b", "low_b"] if l != "" or h % 100 > 6 else ["wall_c", "spk_a", "spk_b"]
		_put(_nm(L[(h >> 7) % L.size()] + ("~" if h % 2 else "")), p + ((iso(0, .62) if so else Vector2.ZERO) + (iso(.62, 0) if ea else Vector2.ZERO)), x, y, info, sh, lows)
func _tree(x: int, y: int, _adj: bool, h: int) -> String:
	if not _rock(x, y) or _open(x + 1, y) or _open(x, y + 1): return ""
	if (_open(x - 1, y) or _open(x, y - 1) or _open(x - 1, y - 1)) and h % 100 < 46: return _nm(["low_a", "low_b", "rim_d", "low_c", "rim_a", "stal_c"][(h >> 7) % 6])      # 앞쪽 테두리
	return ""
func _tuft(x: int, y: int, h: int, near: bool) -> String:
	var i := y * W + x
	if mp.clr.has(Vector2i(x, y)) or mp.road[i] and h % 3: return ""
	var r := h % 100; var moss: bool = kind[i] > .66; var cl := kind[(y * 3 % H) * W + x * 3 % W]      # 작은 무리로만
	if near and r < 16: return _nm(["stal_c", "fern", "stal_b", "rock_c", "low_c", "mush_b"][(h >> 7) % 6])
	if moss and cl > .5 and r < 22: return _nm(["fern", "fern", "mush_b", "fern", "rock_c"][(h >> 7) % 5])
	if cl > .62 and r < 7: return _nm(["rock_c", "rock_c", "bones"][(h >> 7) % 3])
	return "bones" if r == 1 else ""

func _put(n: String, p: Vector2, x: int, y: int, info: Dictionary, sh: Flat, lows: Array) -> void:
	var bn := n.trim_suffix("~"); col = look[2] if bn.begins_with("low_") or bn.begins_with("spk_") or bn.begins_with("rim_") or bn.begins_with("stal_") or bn == "rock_c" or (bn == "exit" and look != LOOK.den) else Color.WHITE
	super(n, p, x, y, info, sh, lows)
	if bn == "ladder": var s2 := Shaft.new(); s2.position = p + Vector2(0, 1); s2.dir = 0.0; var m2 := CanvasItemMaterial.new(); m2.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; m2.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED; s2.material = m2; info.props.add_child(s2)
	if n.trim_suffix("~") != "exit": return
	var s := Shaft.new(); s.position = p + Vector2(0, 1); s.dir = 1.0 if n.ends_with("~") else -1.0; var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED; s.material = m
	info.props.add_child(s)
class Shaft extends Node2D:                               # 출구로 새어 드는 낮빛
	var dir := 1.0
	func _draw() -> void:
		for k in 3:
			var a := .05; var g := k * 14.0
			draw_polygon(PackedVector2Array([Vector2(-26 + g, -96), Vector2(26 - g, -96), Vector2(dir * 130 + 64 - g, 62), Vector2(dir * 130 - 64 + g, 62)]), PackedColorArray([Color(.8, .9, 1, a * 2), Color(.8, .9, 1, a * 2), Color(.6, .7, .9, 0), Color(.6, .7, .9, 0)]))
