extends RefCounted
## 도트 야외 그리기: 바닥(셰이더로 도트 단위로 섞음) · 그림자 · 풀 · 소품 · 숲
const IW := 32.0
const IH := 16.0
const PX := 1.25              # 도트 1칸 = 월드 1.25
const PropS := preload("res://scripts/pxprop.gd")
const SHADER := """
shader_type canvas_item;
uniform sampler2D ground : filter_nearest, repeat_disable;
uniform sampler2D noise : filter_nearest, repeat_enable;
uniform sampler2D m1 : filter_linear, repeat_disable;   // r 길, g 숲, b 진흙, a 붉은 풀
uniform sampler2D m2 : filter_linear, repeat_disable;   // r 돌, g 재, b 물, a 갈라진 정도
uniform sampler2D ground2 : filter_nearest, repeat_disable;   // 다른 지역 바닥 8종(첫 지역: 왼쪽 서리 평원, 오른쪽 묘역)
uniform sampler2D ground3 : filter_nearest, repeat_disable;   // 또 다른 지역 바닥 8종
uniform int off3 = 2;          // ground3 안에서 시작하는 칸
uniform bool ice = true;       // 물 = 밟을 수 있는 얼음
uniform sampler2D m3 : filter_linear, repeat_disable;   // r 서리, g 묘역
uniform vec2 msize;
uniform bool hot = false;
uniform bool snowy = false;    // 4막이 끝난 뒤: 재 위에 눈이 쌓임
varying vec2 wp;
void vertex() { wp = VERTEX; }
vec3 lay2(int k, ivec2 p, int s) { ivec2 q = ivec2(((p.x % 832) + 832) % 832, ((p.y % 416) + 416) % 416); return s == 0 ? texelFetch(ground2, q + ivec2((k % 2) * 832, (k / 2) * 416), 0).rgb : texelFetch(ground3, q + ivec2((k % 2 + off3) * 832, (k / 2) * 416), 0).rgb; }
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
	float n = a.g * 0.5 + a.b * 0.35;
	vec2 zz = texture(m3, (t + j * 1.6) / msize).rg + n * 0.5;
	int st = zz.g > 0.5 ? 1 : (zz.r > 0.5 ? 0 : -1);
	// 어느 바닥인지 먼저 정하고 그림은 한 번만 읽음 (픽셀당 읽기 12 → 7번)
	int k = 0; float mu = 1.0;
	if (x.a + n > 0.5) k = 1;
	if (x.g + n * 0.6 > 0.45) k = 2;
	if (x.b + n * 0.6 > 0.45) k = 3;
	float edge = texture(m1, (t + j * 0.9) / msize).r;
	if (edge > 0.28) { k = 3; mu = 0.94; }
	float rd = texture(m1, (t + j * 0.5) / msize).r;             // 길은 끊기지 않고 또렷하게
	if (rd + n * 0.35 > 0.5) { k = 4; mu = 1.1; }
	if (y.g + n * 0.7 > 0.5) { k = 6; mu = 1.0; }
	if (y.r + n * 0.5 > 0.5) { k = 5; mu = 1.0; }
	float wa = texture(m2, (t + j * 0.35) / msize).b;
	if (wa > 0.30) { k = ice && st == 0 ? 1 : 3; mu = ice && st == 0 ? 0.9 : 0.62; }
	if (wa > 0.46) { k = 7; mu = 1.0; }
	vec3 c = (st < 0 ? lay(k, p) : lay2(k, p, st)) * mu;
	if (wa > 0.46 && hot) {                                  // 용암: 천천히 밝아졌다 어두워짐
		c *= vec3(1.25, 1.05, 0.95) * (1.0 + 0.16 * sin(w.y * 0.02 + w.x * 0.013 + TIME * 0.9 + a.r * 2.0));
	} else if (wa > 0.46 && !(ice && st == 0)) {
		c += vec3(0.02, 0.05, 0.06);
		float s = sin(w.y * 0.35 + w.x * 0.06 + TIME * 0.8 + a.r * 9.0);
		if (s > 0.93 && a.g > 0.05) c += vec3(0.10, 0.15, 0.16);
	}
	if (snowy && k != 7) {
		float l = dot(c, vec3(0.34, 0.4, 0.26)); float dep = (k == 0 || k == 1 || k == 4) ? 0.86 : 0.42; float pat = smoothstep(-0.25, 0.12, n + sin(w.x * 0.011) * 0.10 + cos(w.y * 0.017) * 0.10);
		c = mix(c, vec3(0.50, 0.56, 0.66) + (l - 0.3) * vec3(0.7, 0.7, 0.66), dep * mix(0.55, 1.0, pat));
	}
	COLOR = vec4(c, 1.0);
}
"""
var atlas := "px_props"
## 야외 묶음마다: 소품 묶음, 바닥(바탕 / 두 번째 지역 / 세 번째 지역)
const SETS := {"snow1": ["px_snow", "px_gnd_pass", "px_gnd_slope", 165, "px_gnd_birch", 166], "snow2": ["px_snow", "px_gnd_lake", "px_gnd_hang", 168, "px_gnd_glacier", 169], "snow3": ["px_snow", "px_gnd_ridge", "px_gnd_giant", 171, "px_gnd_summit", 172], "ash1": ["px_ash", "px_gnd_fort", "px_gnd_ash", 104, "px_gnd_sigh", 105], "ash2": ["px_ash", "px_gnd_black", "px_gnd_canyon", 141, "px_gnd_city", 106], "ash3": ["px_ash", "px_gnd_river", "px_gnd_hearth", 108, "", 0], "wet1": ["px_wet", "px_gnd_harbor", "px_gnd_jungle", 76, "px_gnd_bog", 77], "wet2": ["px_wet", "px_gnd_ruin", "px_gnd_jungle", 78, "", 0], "wet3": ["px_wet", "px_gnd_ruin", "px_gnd_holy", 83, "", 0], "kings": ["px_sand", "px_gnd_rock", "", 0, "", 0], "port": ["px_sand", "px_gnd_port", "px_gnd_dry", 41, "px_gnd_rock", 42], "dune": ["px_sand", "px_gnd_dune", "px_gnd_buried", 44, "px_gnd_scale", 45], "act1": ["px_props", "px_ground", "px_ground2", 3, "px_ground2", 17], "hill": ["px_wild", "px_gnd_hill", "", 0, "", 0], "wood": ["px_wild", "px_gnd_burn", "px_gnd_marsh", 6, "px_gnd_hill", 7], "fire": ["px_wild", "px_gnd_fire", "", 0, "", 0], "abbey": ["px_wild", "px_gnd_hill", "px_hg_yard", 27, "", 0]}
var out1 := true               # 첫 야외 묶음(마을·붉은 들·서리·묘역)
var frost := false            # 서리 평원(3)에서는 눈 덮인 그림(z_…)으로
var col := Color.WHITE       # 다음에 놓을 것의 빛깔(굴 갈래마다 바위 색)
var lowset: Array = LOW
var lights := {"greatlantern": [10.0, 110, Color(1, .7, .36)], "lanternpole": [3.8, 74, Color(1, .74, .4)], "peakhouse_a": [3.4, 40, Color(1, .76, .44)], "peakhouse_b": [3.2, 40, Color(1, .76, .44)], "peakhouse_c": [3.0, 36, Color(1, .76, .44)], "lanternstall": [3.8, 50, Color(1, .72, .4)], "icesmith": [3.8, 30, Color(1, .52, .22)], "teakettle": [2.6, 20, Color(1, .6, .3)], "frostcircle": [2.6, 30, Color(.55, .8, 1)], "keeperlamp": [3.2, 60, Color(1, .7, .36)], "goldcrack": [3.4, 8, Color(1, .66, .3)], "hearthpiece": [4.2, 60, Color(1, .6, .26)], "emberjar": [2.8, 20, Color(1, .52, .22)], "ice_a": [2.0, 50, Color(.5, .78, 1)], "g_sky": [8.0, 60, Color(1, .62, .28)], "g_mine5": [3.0, 50, Color(1, .7, .4)], "hotspring": [2.4, 20, Color(.9, .95, 1)], "townfire": [9.0, 60, Color(1, .62, .28)], "ironlamp": [3.6, 92, Color(1, .7, .38)], "helmforge": [3.8, 30, Color(1, .52, .22)], "emberpit": [3.0, 8, Color(1, .45, .18)], "lavarock": [2.8, 20, Color(1, .42, .15)], "slagrock": [2.4, 20, Color(1, .45, .18)], "shard_a": [4.2, 60, Color(1, .55, .22)], "shard_b": [3.2, 30, Color(1, .55, .22)], "shard_c": [2.2, 16, Color(1, .55, .22)], "g_hearth": [8.0, 60, Color(1, .5, .2)], "g_bigforge": [5.0, 40, Color(1, .5, .2)], "g_lavacave": [4.6, 36, Color(1, .45, .18)], "g_barrack": [3.6, 50, Color(1, .62, .3)], "barrack_a": [3.0, 40, Color(1, .7, .4)], "emberbush": [1.4, 14, Color(1, .45, .2)], "lanterntree": [8.0, 70, Color(1, .74, .38)], "lampost": [3.6, 52, Color(1, .74, .4)], "lighthouse": [7.0, 180, Color(1, .84, .5)], "anchorforge": [3.6, 26, Color(1, .52, .22)], "offerbowl": [3.4, 40, Color(1, .6, .28)], "dollpot": [3.0, 20, Color(1, .56, .24)], "g_temple": [4.0, 24, Color(1, .6, .28)], "glasskiln": [4.2, 34, Color(1, .55, .22)], "teahouse": [3.4, 60, Color(1, .78, .45)], "fire_a": [6.5, 90, Color(1, .55, .22)], "fire_b": [4.5, 60, Color(1, .6, .28)], "fire_c": [6.5, 80, Color(1, .52, .2)], "fire_cart": [4.6, 40, Color(1, .55, .22)], "fire_s": [3.6, 24, Color(1, .58, .25)], "burnt_s": [1.8, 26, Color(1, .5, .2)], "kiln": [3.0, 26, Color(1, .52, .22)], "swamptotem": [2.8, 48, Color(.8, 1, .6)], "tunnel_b": [3.0, 50, Color(1, .75, .42)], "chimney": [1.8, 70, Color(1, .5, .22)], "torch": [3.4, 62, Color(1, .62, .3)], "campfire": [5.0, 22, Color(1, .6, .28)], "lantern": [2.6, 48, Color(1, .8, .5)], "forge": [3.0, 34, Color(1, .5, .22)], "altar": [2.0, 24, Color(1, .4, .3)], "glamp": [3.2, 64, Color(1, .8, .5)], "ravenaltar": [2.8, 34, Color(.75, .45, 1)]}
var W := 0
var H := 0
var mp: Dictionary
var world
var mat: ShaderMaterial
var at: Texture2D
var J: Dictionary
var heath: PackedFloat32Array
var kind: PackedFloat32Array

func setup(w, map: Dictionary) -> void:
	world = w; mp = map; W = mp.W; H = mp.H; var S: Array = SETS[str(mp.get("pxset", "act1"))]; atlas = S[0]; frost = atlas == "px_props"; out1 = frost
	at = Art.tex(atlas); J = JSON.parse_string(FileAccess.get_file_as_string("res://art/%s.json" % atlas))
	heath = MapGen.vnoise(W, H, 17, 771); kind = MapGen.vnoise(W, H, 29, 3391)
	var a := PackedByteArray(); a.resize(W * H * 4); var b := PackedByteArray(); b.resize(W * H * 4)
	var t: PackedByteArray = mp.t; var road: PackedByteArray = mp.road; var zone: PackedByteArray = mp.zone; var pxb: Dictionary = mp.pxb
	for i in W * H:
		var z := zone[i]
		if road[i]: a[i * 4] = 255
		if z == 1: a[i * 4 + 2] = 255
		elif t[i] == 0: a[i * 4 + 1] = 255
		elif z == 2 or z == 0: a[i * 4 + 3] = 255 if heath[i] > .53 else 0
		elif heath[i] > (.5 if z == 3 else (.56 if z != 17 else .6)): a[i * 4 + 3] = 255
		if z == 38 and t[i] != 0 and kind[i] > .6 and not road[i]: b[i * 4 + 1] = 255        # 아직 불씨가 남은 땅
	for k in pxb: if zone[k.y * W + k.x] != 1: a[(k.y * W + k.x) * 4 + 1] = 0
	for q in mp.get("sea", []): for y in range(q[1], q[2] if q.size() > 2 else H): b[(y * W + q[0]) * 4 + 2] = 255
	for q in mp.yards:
		var r: float = q[2]; var ch := int(q[3])
		for y in range(maxi(0, int(q[1] - r) - 1), mini(H, int(q[1] + r) + 2)):
			for x in range(maxi(0, int(q[0] - r) - 1), mini(W, int(q[0] + r) + 2)):
				if Vector2(x + .5 - q[0], y + .5 - q[1]).length() > r: continue
				var i := (y * W + x) * 4
				match ch:
					1: a[i + 3] = 255; a[i + 1] = 0
					2: a[i + 1] = 255
					3: a[i + 2] = 255
					4: a[i] = 255
					5: b[i] = 255
					6: b[i + 1] = 255
					7, 8: b[i + 2] = 255
	var z3 := PackedByteArray(); z3.resize(W * H * 2)
	for i in W * H:
		if S[3] and zone[i] == S[3]: z3[i * 2] = 255
		elif S[5] and zone[i] == S[5]: z3[i * 2 + 1] = 255
	mat = ShaderMaterial.new(); var sh := Shader.new(); sh.code = SHADER; mat.shader = sh
	if S[3]: mat.set_shader_parameter("ground2", Art.tex(S[2])); mat.set_shader_parameter("ground3", Art.tex(S[4] if S[4] != "" else S[2]))
	mat.set_shader_parameter("off3", 2 if out1 else 0); mat.set_shader_parameter("ice", out1); mat.set_shader_parameter("snowy", str(mp.get("pxset", "")).begins_with("ash") and int(G.P.q.get("mujin", 0)) >= 2); mat.set_shader_parameter("hot", str(mp.get("pxset", "")).begins_with("ash")); mat.set_shader_parameter("m3", ImageTexture.create_from_image(Image.create_from_data(W, H, false, Image.FORMAT_RG8, z3)))
	mat.set_shader_parameter("ground", Art.tex(S[1])); mat.set_shader_parameter("noise", Art.tex("px_noise")); mat.set_shader_parameter("msize", Vector2(W, H))
	mat.set_shader_parameter("m1", ImageTexture.create_from_image(Image.create_from_data(W, H, false, Image.FORMAT_RGBA8, a))); mat.set_shader_parameter("m2", ImageTexture.create_from_image(Image.create_from_data(W, H, false, Image.FORMAT_RGBA8, b)))

func iso(x: float, y: float) -> Vector2: return Vector2((x - y) * IW, (x + y) * IH)

const PINE := ["pine_a", "pine_b", "pine_c", "pine_a", "pine_b", "pine_c", "oak_a"]
const DEAD := ["dead_a", "tree_hang", "dead_b", "dead_a", "stump", "pine_c", "dead_b"]
const RED := ["tree_red", "oak_a", "tree_red", "dead_a", "bush_a", "pine_b", "tree_red"]
const ROCK := ["rocks", "rock_a", "cliff_a", "rock_d", "spire", "pine_c", "rock_b"]
const COLD := ["pine_a", "pine_b", "pine_c", "pine_a", "pine_b", "pine_c", "dead_a"]
const ICE := ["spire", "rock_a", "ice_a", "pine_b", "spire", "rock_d", "dead_a"]
const TOMB := ["dead_a", "tree_crow", "dead_b", "tree_hang", "dead_a", "tree_crow", "dead_a"]
## 지역별 [숲 종류 넓게, 숲 종류 섞임, 가장자리, 낮은 것(뒤에 땅이 있을 때)]
const FAR := {
	164: [["snowpine_a", "snowpine_b", "snowrock_a", "snowpine_a", "snowpine_b", "cliffrock", "snowpine_a"], ["snowpine_b", "snowpine_a", "snowpine_a", "snowrock_a", "snowpine_b", "snowpine_a", "cliffrock"], ["snowbush", "snowrock_b", "snowstump", "snowbush", "drift", "snowrock_b"], ["snowbush", "snowrock_b", "snowgrass", "snowbush", "snowrock_b", "snowstump", "snowgrass", "snowbush"]],
	165: [["snowpine_a", "snowpine_b", "cliffrock", "snowpine_a", "snowpine_b", "snowrock_a", "snowpine_a"], ["snowpine_b", "cliffrock", "snowpine_a", "snowpine_b", "snowpine_a", "snowpine_a", "snowrock_a"], ["snowbush", "snowrock_b", "snowstump", "snowbush", "drift", "snowrock_b"], ["snowbush", "snowrock_b", "snowgrass", "snowbush", "snowrock_b", "snowstump", "snowgrass", "snowbush"]],
	166: [["whitebirch", "snowpine_a", "whitebirch", "snowpine_b", "whitebirch", "frosttree", "snowpine_a"], ["snowpine_a", "whitebirch", "snowpine_b", "whitebirch", "snowpine_a", "whitebirch", "frosttree"], ["snowbush", "snowrock_b", "snowstump", "snowbush", "drift", "snowrock_b"], ["snowbush", "snowrock_b", "snowgrass", "snowbush", "snowrock_b", "snowstump", "snowgrass", "snowbush"]],
	167: [["ice_a", "snowpine_a", "snowrock_a", "ice_a", "iceblock", "snowpine_b", "cliffrock"], ["cliffrock", "ice_a", "snowpine_b", "ice_a", "snowrock_a", "iceblock", "ice_a"], ["icespike", "snowrock_b", "iceblock", "icespike", "drift", "snowrock_b"], ["icespike", "snowrock_b", "snowgrass", "icespike", "snowrock_b", "icespike", "snowgrass", "snowrock_b"]],
	168: [["hanghouse_b", "snowpine_a", "cliffrock", "snowpine_b", "hanghouse_c", "snowpine_a", "cliffrock"], ["cliffrock", "hanghouse_b", "snowpine_b", "snowpine_a", "cliffrock", "hanghouse_c", "snowpine_a"], ["snowbush", "snowrock_b", "snowstump", "snowbush", "drift", "snowrock_b"], ["snowbush", "snowrock_b", "snowgrass", "snowbush", "snowrock_b", "snowstump", "snowgrass", "snowbush"]],
	169: [["ice_a", "cliffrock", "ice_a", "iceblock", "ice_a", "cliffrock", "ice_a"], ["iceblock", "ice_a", "cliffrock", "ice_a", "ice_a", "iceblock", "ice_a"], ["icespike", "snowrock_b", "iceblock", "icespike", "drift", "snowrock_b"], ["icespike", "snowrock_b", "snowgrass", "icespike", "snowrock_b", "icespike", "snowgrass", "snowrock_b"]],
	170: [["cliffrock", "snowrock_a", "cliffrock", "ice_a", "cliffrock", "snowpine_b", "cliffrock"], ["cliffrock", "cliffrock", "snowrock_a", "cliffrock", "ice_a", "cliffrock", "snowpine_b"], ["snowbush", "snowrock_b", "snowstump", "snowbush", "drift", "snowrock_b"], ["icespike", "snowrock_b", "snowgrass", "icespike", "snowrock_b", "icespike", "snowgrass", "snowrock_b"]],
	171: [["cliffrock", "runepillar", "snowrock_a", "cliffrock", "giant_hand", "cliffrock", "snowrock_a"], ["snowrock_a", "cliffrock", "cliffrock", "runepillar", "cliffrock", "snowrock_a", "cliffrock"], ["snowbush", "snowrock_b", "snowstump", "snowbush", "drift", "snowrock_b"], ["icespike", "snowrock_b", "snowgrass", "icespike", "snowrock_b", "icespike", "snowgrass", "snowrock_b"]],
	172: [["cliffrock", "hearthpiece", "snowrock_a", "cliffrock", "keeperlamp", "cliffrock", "ice_a"], ["snowrock_a", "cliffrock", "ice_a", "cliffrock", "hearthpiece", "cliffrock", "cliffrock"], ["snowbush", "snowrock_b", "snowstump", "snowbush", "drift", "snowrock_b"], ["icespike", "snowrock_b", "snowgrass", "icespike", "snowrock_b", "icespike", "snowgrass", "snowrock_b"]],
	103: [["ashtree_a", "ashrock_a", "ashtree_b", "ashrock_a", "charpine", "basalt_b", "ashtree_a"], ["ashrock_a", "ashtree_b", "basalt_b", "ashtree_a", "ashrock_a", "charpine", "ashrock_a"], ["ashbush", "ashrock_b", "ashstump", "ashbush", "emberbush", "ashrock_b"], ["ashbush", "ashrock_b", "ashgrass", "emberbush", "ashrock_b", "ashstump", "ashgrass", "ashbush"]],
	104: [["ashtree_a", "ashrock_a", "charpine", "ashtree_b", "ashrock_a", "ashtree_a", "charpine"], ["ashtree_b", "charpine", "ashrock_a", "ashtree_a", "ashtree_b", "ashrock_a", "ashtree_a"], ["ashbush", "ashrock_b", "ashstump", "ashbush", "emberbush", "ashrock_b"], ["ashbush", "ashrock_b", "ashgrass", "emberbush", "ashrock_b", "ashstump", "ashgrass", "ashbush"]],
	105: [["ashrock_a", "ashtree_b", "slagrock", "ashrock_a", "ashtree_b", "fumarole", "ashrock_a"], ["ashtree_b", "ashrock_a", "fumarole", "slagrock", "ashtree_a", "ashrock_a", "ashtree_b"], ["ashrock_b", "emberbush", "ashstump", "ashrock_b", "ashbush", "slagrock"], ["ashbush", "ashrock_b", "ashgrass", "emberbush", "ashrock_b", "ashstump", "ashgrass", "ashbush"]],
	140: [["glass_a", "glasstree", "glasswave", "glass_a", "glass_a", "glasstree", "ashrock_a"], ["glasstree", "glass_a", "ashrock_a", "glasswave", "glass_a", "glass_a", "glasstree"], ["glass_b", "glassorb", "glass_b", "ashrock_b", "glass_b", "glassorb"], ["glass_b", "glassorb", "ashrock_b", "glass_b", "glassorb", "glass_b", "ashrock_b", "glassorb"]],
	141: [["basalt_a", "bonespike", "ashrock_a", "basalt_a", "bonespike", "basalt_b", "ashrock_a"], ["ashrock_a", "basalt_a", "bonespike", "basalt_a", "ashrock_a", "bonespike", "basalt_a"], ["ashrock_b", "basalt_b", "spine", "ashrock_b", "basalt_b", "bonespike"], ["ashrock_b", "basalt_b", "ashrock_b", "ashgrass", "ashrock_b", "emberbush", "basalt_b", "ashrock_b"]],
	106: [["burnhouse_b", "ashtree_a", "burnhouse_c", "ashrock_a", "burnhouse_b", "citywall", "ashtree_a"], ["burnhouse_c", "citywall", "ashtree_b", "burnhouse_b", "ashtree_a", "burnhouse_c", "ashrock_a"], ["citywall", "ashrock_b", "ashbush", "crate", "ashstump", "citywall"], ["ashbush", "ashrock_b", "ashgrass", "emberbush", "ashrock_b", "ashstump", "ashgrass", "ashbush"]],
	107: [["basalt_a", "lavarock", "basalt_a", "basalt_b", "basalt_a", "slagrock", "basalt_a"], ["basalt_a", "basalt_b", "lavarock", "basalt_a", "slagrock", "basalt_a", "ashtree_a"], ["basalt_b", "lavarock", "ashrock_b", "basalt_b", "slagrock", "emberbush"], ["ashrock_b", "basalt_b", "ashrock_b", "ashgrass", "ashrock_b", "emberbush", "basalt_b", "ashrock_b"]],
	142: [["basalt_a", "lavarock", "basalt_b", "basalt_a", "slagrock", "basalt_b", "basalt_a"], ["lavarock", "basalt_a", "basalt_b", "slagrock", "basalt_a", "basalt_b", "lavarock"], ["basalt_b", "lavarock", "ashrock_b", "basalt_b", "slagrock", "ashrock_b"], ["ashrock_b", "basalt_b", "ashrock_b", "ashgrass", "ashrock_b", "emberbush", "basalt_b", "ashrock_b"]],
	108: [["basalt_a", "shard_b", "basalt_a", "ashrock_a", "basalt_b", "shard_a", "basalt_a"], ["ashrock_a", "basalt_a", "shard_b", "basalt_b", "basalt_a", "ashtree_a", "basalt_a"], ["basalt_b", "ashrock_b", "shard_c", "basalt_b", "emberbush", "ashrock_b"], ["ashrock_b", "basalt_b", "ashrock_b", "ashgrass", "ashrock_b", "emberbush", "basalt_b", "ashrock_b"]],
	75: [["jtree_a", "banyan", "jtree_b", "bamboo", "jtree_a", "jpalm", "banyan"], ["jtree_b", "bamboo", "jpalm", "jtree_a", "bamboo", "jtree_b", "banyan"], ["jbush", "jfern", "bigleaf", "jbush", "mossrock_b", "jfern"], ["jfern", "bigleaf", "jbush", "mossrock_b", "jfern", "jroots", "jbush", "bush_b"]],
	76: [["banyan", "jtree_a", "jtree_b", "banyan", "jtree_a", "webtree2", "jtree_b"], ["jtree_b", "webtree2", "jtree_a", "banyan", "webtree2", "jtree_a", "bamboo"], ["jbush", "bigleaf", "jfern", "jroots", "jbush", "mossrock"], ["jfern", "bigleaf", "jbush", "mossrock_b", "jfern", "jroots", "jbush", "bush_b"]],
	77: [["mangrove_b", "jtree_b", "mangrove_b", "banyan", "mangrove_b", "jtree_b", "mangrove_b"], ["mangrove_b", "jtree_b", "mangrove_b", "jpalm", "mangrove_b", "banyan", "jtree_b"], ["reedbed", "jroots", "reedbed", "bigleaf", "reeds", "jfern"], ["reedbed", "jfern", "reeds", "jroots", "mossrock_b", "reedbed", "bigleaf", "reeds"]],
	78: [["bamboo", "jtree_a", "banyan", "bamboo", "jtree_b", "bamboo", "jtree_a"], ["banyan", "bamboo", "jtree_a", "tikipole", "bamboo", "jtree_b", "banyan"], ["bigleaf", "jbush", "jfern", "jbush", "jroots", "bigleaf"], ["jfern", "bigleaf", "jbush", "mossrock_b", "jfern", "jroots", "jbush", "bush_b"]],
	79: [["jpalm", "rottenhut", "jtree_a", "wetpillar", "jpalm", "jtree_b", "stupa"], ["jtree_b", "jpalm", "wetpillar", "rottenhut", "jtree_a", "jpalm", "bamboo"], ["jbush", "plankheap", "jfern", "mossrock", "wetruin", "bigleaf"], ["jfern", "mossrock_b", "jbush", "plankheap", "jfern", "jroots", "mossrock_b", "jbush"]],
	80: [["stilthut_c", "jpalm", "rottenhut", "wetpillar", "stupa", "jtree_a", "rottenhut"], ["jtree_b", "wetpillar", "jpalm", "rottenhut", "stupa", "jtree_a", "wetpillar"], ["jbush", "plankheap", "wetruin", "mossrock", "jfern", "crate"], ["jfern", "mossrock_b", "plankheap", "jbush", "jfern", "mossrock_b", "plankheap", "jbush"]],
	81: [["stupa", "jtree_a", "wetpillar", "banyan", "stupa", "jpalm", "wetpillar"], ["wetpillar", "stupa", "jtree_b", "jpalm", "wetpillar", "jtree_a", "stupa"], ["wetruin", "mossrock", "jbush", "jfern", "wetruin", "bigleaf"], ["jfern", "mossrock_b", "jbush", "mossrock_b", "jfern", "jbush", "mossrock_b", "jroots"]],
	82: [["jpalm", "wetpillar", "jtree_b", "jpalm", "mossrock", "wetpillar", "jpalm"], ["wetpillar", "jpalm", "mossrock", "jtree_b", "jpalm", "wetpillar", "mossrock"], ["jbush", "mossrock", "reedbed", "jfern", "plankheap", "reedbed"], ["jfern", "mossrock_b", "reedbed", "jbush", "mossrock_b", "reeds", "jfern", "reedbed"]],
	83: [["stupa", "wetpillar", "banyan", "stupa", "wetpillar", "jtree_a", "stonehead"], ["wetpillar", "stupa", "banyan", "wetpillar", "stupa", "jtree_b", "wetpillar"], ["wetruin", "mossrock", "jbush", "wetruin", "jfern", "mossrock"], ["mossrock_b", "jfern", "mossrock_b", "jbush", "mossrock_b", "jfern", "mossrock_b", "jbush"]],
	40: [["sandrock_a", "palm_a", "mesa", "sandrock_a", "cactus_a", "palm_b", "sandrock_a"], ["palm_a", "sandrock_a", "cactus_a", "palmdead", "sandrock_a", "mesa", "palm_b"], ["sandrock_b", "cactus_b", "grass_b", "cactus_a", "deadbush", "dryshrub"], ["grass_b", "sandrock_b", "dryshrub", "grass_a", "cactus_b", "rock_c", "grass_b", "deadbush"]],
	41: [["sandrock_a", "mesa", "cactus_a", "sandrock_a", "cactus_a", "sandrock_a", "palmdead"], ["mesa", "sandrock_a", "palmdead", "cactus_a", "sandrock_a", "mesa", "sandrock_a"], ["sandrock_b", "grass_b", "deadbush", "cactus_a", "bramble", "cactus_b"], ["sandrock_b", "grass_b", "cactus_b", "deadbush", "rock_c", "grass_a", "dryshrub", "grass_b"]],
	42: [["mesa", "sandrock_a", "mesa", "mesa", "sandrock_a", "palmdead", "mesa"], ["sandrock_a", "mesa", "vulttree", "mesa", "sandrock_a", "palmdead", "rockarch"], ["sandrock_b", "rock_c", "deadbush", "sandrock_a", "rock_c", "grass_b"], ["rock_c", "sandrock_b", "grass_b", "deadbush", "rock_c", "sandrock_b", "deadbush", "bramble"]],
	46: [["mesa", "sandrock_a", "mesa", "mesa", "sandrock_a", "palmdead", "mesa"], ["sandrock_a", "mesa", "vulttree", "mesa", "sandrock_a", "palmdead", "rockarch"], ["sandrock_b", "rock_c", "deadbush", "sandrock_a", "rock_c", "grass_b"], ["rock_c", "sandrock_b", "grass_b", "deadbush", "rock_c", "sandrock_b", "deadbush", "bramble"]],
	43: [["palm_a", "palm_b", "sandrock_a", "palm_a", "cactus_a", "palm_b", "palm_a"], ["sandrock_a", "palmdead", "palm_a", "mesa", "palm_b", "sandrock_a", "cactus_a"], ["reedbed", "dryshrub", "cactus_b", "sandrock_b", "reedbed", "dryshrub"], ["dryshrub", "reedbed", "cactus_b", "dryshrub", "sandrock_b", "reedbed", "dryshrub", "cactus_b"]],
	44: [["ruindome", "minaret", "mesa", "pillar_b", "sandrock_a", "palmdead", "sandrock_a"], ["pillar_b", "sandrock_a", "palmdead", "mesa", "pillar_a", "sandrock_a", "mesa"], ["sandrock_b", "grass_b", "pillar_b", "rock_c", "deadbush", "sandrock_b"], ["rock_c", "sandrock_b", "grass_b", "deadbush", "rock_c", "grass_b", "sandrock_b", "deadbush"]],
	45: [["mesa", "mesa", "sandrock_a", "mesa", "snakepole", "mesa", "sandrock_a"], ["mesa", "sandrock_a", "mesa", "snakepole", "mesa", "palmdead", "mesa"], ["sandrock_b", "rock_c", "deadbush", "sandrock_b", "rock_c", "deadbush"], ["rock_c", "sandrock_b", "deadbush", "rock_c", "deadbush", "rock_c", "sandrock_b", "bramble"]],
	26: [["cypress", "dead_a", "cypress", "pine_c", "cypress", "windtree", "crag"], ["dead_a", "cypress", "tree_crow", "cypress", "dead_b", "windtree", "cypress"], ["hedge", "boulder_b", "deadbush", "bush_a", "rock_c", "thorn"], ["hedge", "bush_a", "boulder_b", "deadbush", "rock_b", "thorn", "stump", "hedge"]],
	27: [["cypress", "cypress", "dead_a", "cypress", "hedge", "cypress", "statue"], ["cypress", "tree_crow", "cypress", "dead_b", "cypress", "hedge", "dead_a"], ["hedge", "hedge", "bush_a", "hedge", "rocks", "deadbush"], ["hedge", "bush_a", "hedge", "deadbush", "rock_b", "hedge", "stump", "bush_a"]],
	4: [["crag", "windtree", "boulder_c", "crag", "cliff_a", "windtree", "rock_d"], ["windtree", "pine_c", "dead_a", "windtree", "pine_b", "crag", "menhir"], ["boulder_b", "thorn", "rock_b", "boulder_c", "thorn", "rock_c"], ["boulder_c", "thorn", "boulder_b", "rock_b", "bramble", "thorn", "rock_a", "deadbush"]],
	5: [["burnt_a", "burnt_b", "burnt_b", "burnt_a", "burnt_b", "burnt_c", "burnt_b"], ["burnt_b", "dead_a", "burnt_a", "tree_hang", "burnt_b", "dead_b", "webtree"], ["ashbush", "burnt_c", "burnt_s", "ashbush", "rock_b", "burnt_c"], ["ashbush", "burnt_s", "rock_a", "ashbush", "burnt_l", "stump", "rock_b", "ashbush"]],
	6: [["mangrove_b", "willow", "mangrove_b", "dead_a", "mangrove_b", "willow", "reedbed"], ["dead_a", "mangrove_b", "dead_b", "tree_hang", "mangrove_b", "tree_crow", "dead_a"], ["reedbed", "reedbed", "bush_a", "reedbed", "stump", "deadbush"], ["reedbed", "bush_a", "reedbed", "stump", "reedbed", "rock_b", "bramble", "reedbed"]],
	7: [["crag", "pine_a", "crag", "cliff_a", "boulder_c", "windtree", "spire"], ["windtree", "dead_a", "windtree", "crag", "pine_c", "windtree", "dead_b"], ["thorn", "boulder_b", "thorn", "boulder_c", "rock_c", "deadbush"], ["boulder_c", "thorn", "boulder_b", "rock_b", "thorn", "deadbush", "rock_a", "thorn"]],
	38: [["burnt_a", "burnt_b", "ruin_a", "burnt_b", "burnt_c", "burnt_b", "burnt_a"], ["burnt_b", "burnt_c", "burnt_a", "burnt_b", "dead_a", "burnt_c", "burnt_b"], ["ashbush", "burnt_c", "ember", "ashbush", "burnt_s", "rock_b"], ["ashbush", "burnt_s", "burnt_l", "ashbush", "rock_b", "stump", "ashbush", "ember"]]}
const TUFT := {165: ["snowgrass", "snowgrass", "snowbush", "snowgrass", "snowrock_b", "snowgrass"], 164: ["snowgrass", "snowbush", "snowgrass", "snowgrass", "snowrock_b", "snowgrass"], 166: ["snowgrass", "snowbush", "snowgrass", "snowgrass", "snowstump", "snowbush"], 167: ["icespike", "snowgrass", "snowrock_b", "icespike", "snowrock_b", "snowgrass"], 168: ["snowgrass", "snowgrass", "snowrock_b", "snowbush", "snowgrass", "snowgrass"], 169: ["icespike", "snowrock_b", "icespike", "icespike", "snowrock_b", "icespike"], 170: ["snowrock_b", "snowgrass", "snowrock_b", "snowgrass", "icespike", "snowrock_b"], 171: ["snowgrass", "snowrock_b", "snowgrass", "snowrock_b", "snowgrass", "snowbush"], 172: ["snowrock_b", "snowgrass", "snowgrass", "icespike", "snowrock_b", "snowgrass"], 103: ["ashgrass", "ashgrass", "ashrock_b", "ashgrass", "ashgrass", "ashbush"], 104: ["ashgrass", "ashgrass", "ashbush", "ashgrass", "ashrock_b", "ashgrass"], 105: ["ashgrass", "ashbush", "ashrock_b", "ashgrass", "ashgrass", "bones"], 140: ["glass_b", "glassorb", "ashgrass", "ashgrass", "glass_b", "ashgrass"], 141: ["ashgrass", "bones", "ashrock_b", "ashgrass", "ashgrass", "ashbush"], 106: ["ashgrass", "ashgrass", "ashrock_b", "ashbush", "ashgrass", "ashgrass"], 107: ["ashrock_b", "ashgrass", "emberbush", "ashrock_b", "ashgrass", "ashbush"], 142: ["ashrock_b", "ashgrass", "emberbush", "ashrock_b", "ashgrass", "ashrock_b"], 108: ["ashrock_b", "ashgrass", "ashgrass", "shard_c", "ashrock_b", "ashgrass"], 75: ["grass_b", "fern", "grass_a", "orchid", "jfern", "bush_b"], 76: ["fern", "grass_b", "jfern", "shroom", "orchid", "fern"], 77: ["reeds", "grass_b", "reeds", "fern", "jfern", "shroom"], 78: ["fern", "grass_a", "jfern", "orchid", "grass_b", "shroom"], 79: ["grass_b", "fern", "mossrock_b", "bones", "grass_a", "skulls"], 80: ["grass_b", "mossrock_b", "fern", "bones", "skulls", "grass_a"], 81: ["grass_b", "mossrock_b", "fern", "orchid", "bones", "grass_a"], 82: ["grass_b", "reeds", "mossrock_b", "bones", "fern", "grass_a"], 83: ["mossrock_b", "grass_b", "fern", "bones", "skulls", "grass_b"], 46: ["deadbush", "grass_b", "rock_c", "sandrock_b", "bones", "dryshrub"], 41: ["grass_b", "grass_a", "grass_b", "deadbush", "rock_c", "cactus_b"], 42: ["deadbush", "grass_b", "rock_c", "sandrock_b", "bones", "dryshrub"], 43: ["grass_a", "reedbed", "grass_b", "dryshrub", "cactus_b", "grass_a"], 44: ["grass_b", "rock_c", "deadbush", "skulls", "sandrock_b", "dryshrub"], 45: ["rock_c", "deadbush", "rock_c", "bones", "skulls", "sandrock_b"], 40: ["grass_b", "dryshrub", "grass_a", "rock_c", "cactus_b", "deadbush"], 26: ["grass_b", "thorn", "deadbush", "rock_c", "grass_b", "bones"], 27: ["fern", "grass_b", "deadbush", "fern", "rock_c", "grass_a"], 4: ["grass_a", "thorn", "grass_b", "rock_c", "grass_b", "heath_a"], 5: ["ashbush", "burnt_c", "ashbush", "ember", "rock_c", "deadbush"], 6: ["reedbed", "reed_b", "grass_b", "reed_b", "fern", "reed_b"], 7: ["thorn", "grass_b", "heath_a", "rock_c", "grass_b", "thorn"], 38: ["ashbush", "ashbush", "ember", "burnt_c", "bones", "rock_c"]}
const EDGE := {"COLD": ["bush_a", "rock_b", "pine_c", "bush_a", "rock_a", "dead_b"], "ICE": ["rock_b", "ice_b", "rock_a", "ice_a", "rock_c", "bush_a"], "TOMB": ["deadbush", "bramble", "stump", "grave_e", "rock_c", "deadbush"], "PINE": ["bush_a", "bush_b", "fern", "rock_c", "bush_a", "pine_c"], "DEAD": ["deadbush", "bramble", "stump", "rock_c", "deadbush", "log"], "RED": ["bush_b", "bramble", "deadbush", "rock_b", "bush_a", "heath_a"], "ROCK": ["rock_c", "rock_b", "rock_a", "bush_b", "rock_d", "deadbush"]}

## 막힌 칸에 나무·바위: 3칸 묶음마다 하나(가장자리는 덤불로 메움). 숲 종류는 넓은 덩어리로 바뀜
func _tree(x: int, y: int, adj: bool, h: int) -> String:
	var k := kind[y * W + x]; var fam := "PINE" if k < .42 else ("RED" if k < .54 else ("DEAD" if k < .66 else "ROCK")); var z: int = mp.zone[y * W + x]
	if z == 3: fam = "COLD" if k < .56 else "ICE"
	elif z == 17: fam = "TOMB"
	var fz: Array = FAR.get(z, [])
	var bx := x / 3; var by := y / 3; var bh := world.hsh(bx * 3 + 1, by * 7 + 2) as int
	if x % 3 == (bh >> 2) % 3 and y % 3 == (bh >> 5) % 3:
		# 바로 뒤(화면 위)에 걸을 땅이 있으면 큰 나무 대신 낮은 것 → 주인공·몬스터를 가리지 않게
		for o in [1, 2, 3]:
			if mp.t[maxi(0, y - o) * W + maxi(0, x - o)] != 0 and not fz.is_empty(): return fz[3][(bh >> 8) % 8]
			if mp.t[maxi(0, y - o) * W + maxi(0, x - o)] != 0: return ["bush_a", "rock_a", "bramble" if z != 3 else "rock_b", "rock_b", "stump", "bush_a", "rocks", "deadbush"][(bh >> 8) % 8]
		if not fz.is_empty(): return fz[0 if k < .55 else 1][(bh >> 8) % 7]
		var L: Array = {"PINE": PINE, "RED": RED, "DEAD": DEAD, "ROCK": ROCK, "COLD": COLD, "ICE": ICE, "TOMB": TOMB}[fam]; return L[(bh >> 8) % L.size()]
	if not fz.is_empty(): return fz[2][(h >> 7) % 6] if adj and h % 100 < (44 if z >= 164 else 62 if z < 40 or z >= 75 else 40) else ("")
	if adj and h % 100 < 62: var E: Array = EDGE[fam]; return E[(h >> 7) % E.size()]
	if z == 3 or z == 17: return ""
	if not adj and h % 100 < 16: return ["fern", "bush_b", "shroom", "bush_a"][(h >> 7) % 4]
	return ""

## 열린 땅의 낮은 풀: 붉은 풀밭은 빽빽하게, 초원은 무리 지어, 길 위에는 없음
func _tuft(x: int, y: int, h: int, near: bool) -> String:
	var i := y * W + x
	if mp.road[i] or mp.zone[i] == 1 or mp.clr.has(Vector2i(x, y)): return ""
	var r := h % 100; var red: bool = heath[i] > (.53 if mp.zone[i] == 2 else .66)
	var cr := kind[(y * 5 % H) * W + x * 5 % W]             # 붉은 풀도 무더기로: 짙은 곳과 빈 곳
	var z: int = mp.zone[i]; var c3 := kind[(y * 3 % H) * W + x * 3 % W]
	if TUFT.has(z):                                         # 지역 풀: 무리로만, 숲 가까이는 조금 더
		var T: Array = TUFT[z]
		if z >= 164:                                          # 눈밭: 더 비우고, 마른 풀은 좁은 무리로만
			if near and r < 5: return T[(h >> 7) % 6]
			return T[(h >> 7) % 3] if c3 > .71 and r < 26 else (T[(h >> 7) % 6] if r < 1 and h % 4 == 0 else "")
		if z >= 103:                                          # 재의 땅은 비어 있는 것이 맛: 좁은 무리로만 빽빽하게, 나머지는 거의 비움
			if near and r < 9: return T[(h >> 7) % 6]
			return T[(h >> 7) % 3] if c3 > .67 and r < 30 else (T[(h >> 7) % 6] if r < 1 and h % 3 == 0 else "")
		if near and r < (16 if z >= 103 else 30 if z < 40 or z >= 75 else 14): return T[(h >> 7) % 6]
		return T[(h >> 7) % 3] if c3 > .62 and r < (34 if z == 6 else (24 if z in [76, 77, 78] else 12 if z == 38 or z >= 40 else 22)) else (T[(h >> 7) % 6] if r < 1 or (r < 6 and c3 > .54) else "")
	if z == 3:                                              # 눈밭은 비우고, 서리 풀은 무리로만
		if near and r < 20: return ["grass_b", "bush_a", "rock_c", "deadbush", "grass_a"][(h >> 7) % 5]
		if heath[i] > .5: return ["grass_b", "ice_b", "rock_c"][(h >> 7) % 3] if r < 2 else ""
		return ["grass_b", "grass_a", "grass_a", "deadbush", "grass_b", "bush_a"][(h >> 7) % 6] if c3 > .6 and r < 24 else ""
	if z == 17:
		if near and r < 24: return ["deadbush", "grass_b", "grave_e", "rock_c", "deadbush"][(h >> 7) % 5]
		return ["grass_b", "deadbush", "grass_b", "bones"][(h >> 7) % 4] if c3 > .56 and r < 20 else ("wreath" if r == 1 and h % 3 == 0 else "")
	if red: return "" if r > (64 if cr > .56 else (14 if cr > .42 else 3)) else ("heath_a" if r % 9 < 7 else ("grass_b" if r % 9 < 8 else "deadbush"))
	if near and r < 40: return ["grass_a", "fern", "grass_b", "bush_b", "grass_a"][(h >> 7) % 5]
	var cl := kind[(y * 3 % H) * W + x * 3 % W]             # 작은 무리
	if cl > .6 and r < 34: return ["grass_a", "grass_b", "grass_b", "fern"][(h >> 7) % 4]
	if r < 2: return ["rock_c", "shroom", "rock_c", "grass_a", "bones", "stump_seat" if h % 3 == 0 else "grass_b"][(h >> 7) % 6]
	return ""
const LOW := ["snowgrass", "snowbush", "snowrock_b", "icespike", "drift", "trapjaw", "goldcrack", "fishhole", "toypile", "sleepman_a", "ashgrass", "emberbush", "ashrock_b", "glass_b", "glassorb", "emberpit", "shard_c", "bundles", "sandbags", "deck", "deckw", "lily", "orchid", "jfern", "mossrock_b", "candles", "pier", "pier_s", "quay", "dryshrub", "cactus_b", "thorn", "ashbush", "ember", "reed_b", "ice_b", "wreath", "heath_a", "grass_a", "grass_b", "fern", "shroom", "bones", "skulls", "corpse", "skeleton", "wheel", "stump_seat", "rock_c", "shields", "crow"]

class Flat extends Node2D:          # 낮은 것·그림자를 한 번에 그리는 판
	var L: Array = []
	var tex: Texture2D
	func _draw() -> void:
		for q in L: draw_texture_rect_region(tex, q[0], q[1], q[3] if q.size() > 3 else Color.WHITE)
class Ground extends Node2D:
	var c0 := Vector2i.ZERO
	func _draw() -> void:
		var f := func(x: float, y: float) -> Vector2: return Vector2((x - y) * 32.0, (x + y) * 16.0)
		draw_colored_polygon(PackedVector2Array([f.call(c0.x, c0.y), f.call(c0.x + 16, c0.y), f.call(c0.x + 16, c0.y + 16), f.call(c0.x, c0.y + 16)]), Color.WHITE)

func chunk(c: Vector2i, floor_p: Node2D, sh_p: Node2D, low_p: Node2D, ys: Node2D) -> Dictionary:
	var gnd := Ground.new(); gnd.c0 = c * 16; gnd.material = mat; floor_p.add_child(gnd)
	var sh := Flat.new(); sh.tex = at; var low := Flat.new(); low.tex = at; low.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; sh.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var props := Node2D.new(); props.y_sort_enabled = true; props.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; ys.add_child(props)
	var info := {"floor": gnd, "props": props, "torches": [], "walls": [], "more": [sh, low]}
	var t: PackedByteArray = mp.t; var lows := []
	var wall := func(x: int, y: int) -> bool: return x < 0 or y < 0 or x >= W or y >= H or t[y * W + x] == 0
	for y in range(c.y * 16, mini(H, c.y * 16 + 16)):
		for x in range(c.x * 16, mini(W, c.x * 16 + 16)):
			var k := Vector2i(x, y); var h: int = world.hsh(x, y)
			if mp.px.has(k): for q in mp.px[k]: _put(q[0], iso(q[1], q[2]), x, y, info, sh, lows)
			var n := ""; var hj := Vector2(float((h >> 9) % 37) - 18, float((h >> 14) % 15) - 7)
			if t[y * W + x] == 0:
				if mp.pxb.has(k) or mp.clr.has(k): continue
				var adj := false
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: if not wall.call(x + d.x, y + d.y): adj = true
				_wall_at(x, y, h >> 3, info, sh, lows)
				n = _tree(x, y, adj, h >> 3)
				if adj: hj *= .4
			elif t[y * W + x] == 1: n = _tuft(x, y, h >> 3, wall.call(x + 1, y) or wall.call(x - 1, y) or wall.call(x, y + 1) or wall.call(x, y - 1))
			if n != "": _put(n + ("~" if h % 2 else ""), iso(x + .5, y + .5) + hj, x, y, info, sh, lows)
	lows.sort_custom(func(a, b): return a[2] < b[2]); low.L = lows
	sh_p.add_child(sh); low_p.add_child(low)
	return info

## 동굴 벽처럼 칸 경계에 따로 세우는 것 (야외는 없음)
func _wall_at(_x: int, _y: int, _h: int, _info: Dictionary, _sh: Flat, _lows: Array) -> void: pass

func _put(n: String, p: Vector2, x: int, y: int, info: Dictionary, sh: Flat, lows: Array) -> void:
	if frost and int(mp.zone[y * W + x]) == 3 and J.has("z_" + n): n = "z_" + n
	var e = J.get(n)
	if e == null: return
	p = (p / PX).round() * PX
	var r := Rect2(e.r[0], e.r[1], float(e.r[2]) / int(e.n), e.r[3]); var fd := roundf((float(e.f[0]) + float(e.f[1])) * IH * .5 / PX)      # 자리 가운데 → 그림 밑변
	if e.has("s"): sh.L.append([Rect2(p + Vector2(e.o[0], e.o[1] + fd - 3) * PX, Vector2(e.s[2], e.s[3]) * PX), Rect2(e.s[0], e.s[1], e.s[2], e.s[3])])
	var off := Vector2(-floorf(r.size.x / 2), -r.size.y + fd); var base := n.trim_suffix("~").trim_prefix("z_")
	if base in lowset:
		lows.append([Rect2(p + off * PX, r.size * PX), r, p.y - (9999.0 if base.begins_with("deck") else 0.0), col])
		if lights.has(base): _light(base, p, x, y, info)
		return
	var s := PropS.new(); s.texture = at; s.region_enabled = true; s.region_rect = r; s.centered = false; s.offset = off; s.scale = Vector2(PX, PX); s.position = p; s.tx = x; s.ty = y
	s.r0 = r; s.modulate = col; s.n = int(e.n); s.ph = float((x * 7 + y * 3) % 8); s.set_process(s.n > 1); s.tall = r.size.y > 66 and base != "gate" and r.size.x > 30
	info.props.add_child(s)
	if s.tall: info.walls.append(s)
	_light(base, p, x, y, info)
func _light(base: String, p: Vector2, x: int, y: int, info: Dictionary) -> void:
	var lt = lights.get(base)
	if lt != null:
		var l: PointLight2D = world._mk_light(p + Vector2(0, -lt[1]), lt[0], .85 * world.dark + .15, lt[2]); info.props.add_child(l)
		var tr := [x + .5, y + .5, x * 13 + y, lt[1], l]; info.torches.append(tr); world.torches.append(tr)
