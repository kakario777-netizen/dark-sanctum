extends RefCounted
## 4막: 장면표(SC)와 재의 요새(fort). 형식은 pxwet.gd 와 같음. 층: 1 얼룩 2 숯가루 3 갈라진 탄 땅 4 길 5 돌바닥 6 유리·불씨 7 용암
const SC := {
	# 숲 대신: 탄 나무와 바위 무더기
	"grove_h": {"r": 3.8, "g": [[0, 0, 3.4, 2]], "p": [[-1.4, -1.6, "ashtree_a"], [1.8, -.8, "charpine"], [-.4, 1.2, "ashstump"], [2.4, 1.6, "ashbush"], [-2.6, .8, "ashrock_b"]]},
	"grove_i": {"r": 3.8, "g": [[0, 0, 3.4, 3]], "p": [[0, -1.8, "ashtree_b"], [-2.2, .2, "basalt_b"], [1.8, .6, "ashrock_a"], [-.4, 1.8, "emberbush"]]},
	"grove_j": {"r": 3.8, "g": [[0, 0, 3.2, 6]], "p": [[-1.0, -1.4, "glass_a"], [1.8, -.6, "glass_b"], [-2.2, 1.0, "glass_b~"], [.8, 1.6, "glassorb"]]},
	"grove_k": {"r": 3.8, "g": [[0, 0, 3.4, 3]], "p": [[-1.2, -1.4, "basalt_a"], [1.8, -.8, "basalt_b"], [-1.8, 1.4, "lavarock"], [1.4, 1.6, "ashrock_b"]]},
	"grove_h2": {"r": 3.6, "g": [[0, 0, 3.0, 2]], "p": [[1.2, -1.4, "ashtree_b~"], [-1.6, -.6, "ashrock_a"], [.2, 1.4, "ashbush"], [2.2, 1.2, "ashgrass"]]},
	"grove_h3": {"r": 3.2, "g": [[.4, 0, 2.6, 1]], "p": [[-.8, -1.2, "charpine"], [1.0, -.6, "charpine~"], [-1.4, 1.0, "ashgrass"], [.6, 1.4, "ashrock_b"]]},
	"grove_h4": {"r": 3.6, "g": [[0, 0, 2.8, 2]], "p": [[0, -1.2, "ashtree_a~"], [-1.8, .8, "ashstump"], [1.8, .6, "log"], [2.2, 1.8, "ashgrass"]]},
	"grove_i2": {"r": 3.4, "g": [[0, 0, 2.8, 3]], "p": [[-1.0, -1.0, "ashrock_a~"], [1.2, -.8, "basalt_b"], [0, 1.0, "ashrock_b~"], [1.8, 1.2, "ashbush"]]},
	"grove_i3": {"r": 3.4, "g": [[0, 0, 2.6, 1]], "p": [[.6, -1.4, "ashtree_b"], [-1.4, .2, "ashbush"], [1.4, 1.0, "ashgrass"], [-.4, 1.6, "ashgrass~"]]},
	"grove_j2": {"r": 3.6, "g": [[0, 0, 2.8, 6]], "p": [[.8, -1.4, "glasstree"], [-1.6, -.2, "glass_b"], [1.8, 1.0, "glass_b~"], [-.6, 1.4, "glassorb"]]},
	"grove_j3": {"r": 3.6, "g": [[0, 0, 2.6, 6]], "p": [[-.6, -.8, "glasswave"], [1.8, .6, "glass_a~"], [-1.6, 1.4, "glassorb"]]},
	"grove_j4": {"r": 3.2, "g": [[0, 0, 2.4, 2]], "p": [[0, -.8, "glass_a~"], [-1.6, .6, "ashrock_b"], [1.4, 1.2, "glass_b"]]},
	"grove_k2": {"r": 3.6, "g": [[0, 0, 2.8, 2]], "p": [[1.0, -1.2, "basalt_a~"], [-1.4, -.4, "slagrock"], [0, 1.4, "basalt_b~"]]},
	"grove_k3": {"r": 3.4, "g": [[0, 0, 2.6, 3]], "p": [[-1.0, -1.0, "basalt_b"], [1.2, -.6, "ashrock_a"], [-.2, 1.2, "emberpit"]]},
	"grove_k4": {"r": 3.4, "g": [[0, 0, 2.6, 2]], "p": [[0, -1.2, "ashtree_a"], [1.8, .6, "lavarock"], [-1.6, .8, "ashrock_b"]]},
	# 재의 벌판
	"frozenmarch": {"r": 6.0, "g": [[0, 0, 4.8, 1]], "p": [[-1.0, -2.2, "ashline"], [1.8, 1.0, "ashline"], [-3.6, .8, "ashcart"], [3.8, -2.0, "ashman_a"], [-1.2, 2.8, "ashman_c"], [3.6, 3.0, "bundles"]]},
	"coldfire": {"r": 5.6, "g": [[0, 0, 4.4, 3]], "p": [[0, 0, "ashring"], [-3.2, -2.4, "ashtent_b"], [2.8, -2.8, "ashtent_a"], [-3.4, 1.8, "bundles"], [3.2, 1.8, "ashman_b"], [0, 3.2, "sledge"]]},
	"lastcart": {"r": 5.2, "g": [[0, 0, 4.0, 1]], "p": [[-1.2, -1.4, "ashcart"], [2.2, -1.8, "ashman_b"], [2.6, .8, "bundles"], [-2.8, 1.4, "sledge"], [.4, 1.8, "ashman_c"], [-.8, 3.2, "bones"]]},
	"ashgraves": {"r": 5.4, "g": [[0, 0, 4.2, 2]], "p": [[-2.8, -2.4, "helmgrave"], [-.4, -2.6, "helmgrave"], [2.0, -2.4, "helmgrave"], [-2.8, .2, "helmgrave"], [-.4, .2, "helmgrave"], [2.2, .2, "helmgrave"], [3.6, 2.2, "crow"], [-1.6, 2.4, "swords"], [.8, 2.6, "shields"]]},
	"vents": {"r": 5.4, "g": [[0, 0, 4.4, 3]], "p": [[-2.0, -2.0, "fumarole"], [1.8, -1.4, "fumarole~"], [-.4, 1.4, "emberpit"], [3.0, 1.4, "fumarole"], [-3.0, 1.2, "slagrock"], [.8, 3.2, "ashrock_b"]]},
	"warline": {"r": 5.8, "g": [[0, 0, 4.6, 3]], "p": [[-1.6, -2.4, "shieldwall"], [2.4, -2.4, "genbanner"], [-3.2, .6, "warrack"], [1.2, .6, "corpse"], [-.8, 1.8, "swords"], [2.8, 1.6, "ashman_a"], [.4, 3.2, "shields"], [3.8, -.4, "helmgrave"]]},
	# 한숨 벌판
	"sighcamp": {"r": 6.2, "g": [[0, 0, 5.0, 1]], "p": [[-2.6, -2.6, "ashtent_a"], [1.6, -3.2, "ashtent_a~"], [3.8, -.4, "ashtent_b~"], [-.2, .2, "ashring"], [-3.8, 1.0, "clothline~"], [2.4, 2.4, "bundles"], [-1.6, 3.2, "ashman_c"], [.6, 3.8, "helmgrave"]]},
	"emberpits": {"r": 5.4, "g": [[0, 0, 4.4, 3]], "p": [[-1.6, -1.6, "emberpit"], [1.8, -.4, "emberpit~"], [-.6, 1.8, "emberpit"], [3.2, -2.6, "ashtree_a"], [-3.4, .6, "slagrock"], [2.8, 2.4, "ashman_c"], [-2.6, -3.2, "ashstump"]]},
	# 검은 유리 벌판
	"glassgrove": {"r": 5.8, "g": [[0, 0, 4.8, 6]], "p": [[-2.0, -2.2, "glasstree"], [1.8, -2.8, "glasstree~"], [3.4, .2, "glass_a"], [-3.4, .8, "glass_a~"], [0, .6, "glassman"], [-1.4, 2.6, "glass_b"], [1.8, 2.4, "glassorb"]]},
	"glasswaves": {"r": 5.8, "g": [[0, 0, 4.8, 6]], "p": [[-1.6, -2.0, "glasswave"], [1.8, .2, "glasswave"], [-3.0, 1.2, "glassorb"], [3.2, -2.6, "glass_b"], [-.4, 2.8, "glass_b~"]]},
	"glasspeople": {"r": 5.4, "g": [[0, 0, 4.4, 6]], "p": [[-1.8, -2.0, "glassman"], [.6, -2.4, "glassman~"], [2.6, -1.0, "glassman"], [-2.4, .6, "ashcart"], [.8, .8, "bundles"], [2.8, 1.8, "glass_b"], [-.8, 2.6, "glassorb"]]},
	# 뼈다리 협곡
	"bonegate": {"r": 6.2, "g": [[0, 0, 4.8, 1]], "p": [[0, -2.2, "bonearch"], [-3.6, .4, "bonespike"], [3.6, .4, "bonespike~"], [-1.6, 2.2, "bonepile"], [1.8, 2.4, "skulls"], [.2, 3.4, "bones"]]},
	"skullrest": {"r": 6.0, "g": [[0, 0, 4.8, 3]], "p": [[-.4, -1.6, "giantskull"], [3.4, -1.0, "bonespike"], [-3.4, 1.4, "bonespike~"], [1.6, 1.4, "corpse"], [-1.0, 2.4, "ribs"], [3.0, 2.6, "crow"]]},
	"spinefield": {"r": 5.8, "g": [[0, 0, 4.6, 1]], "p": [[-1.0, -2.0, "spine"], [1.2, .4, "spine"], [-3.4, .2, "bonespike"], [3.6, -1.8, "bonespike~"], [-1.6, 2.6, "bonepile"], [2.4, 2.8, "ashrock_b"]]},
	# 벌 받는 도시
	"burnstreet": {"r": 6.8, "g": [[0, 0, 5.8, 5]], "p": [[-2.6, -3.2, "burnhouse_a"], [3.0, -3.4, "burnhouse_b"], [-4.4, 1.6, "burnhouse_c~"], [1.6, .6, "pillory"], [4.2, .6, "ironlamp"], [-1.2, 1.6, "ashman_c"], [.8, 3.4, "corpse"], [-1.6, 4.0, "crate"], [3.0, 3.0, "accuseboard"]]},
	"judgesquare": {"r": 6.2, "g": [[0, 0, 5.4, 5]], "p": [[0, -1.6, "scalestatue"], [-3.0, -1.6, "pillory"], [3.0, -1.6, "pillory~"], [-3.6, 1.4, "accuseboard"], [3.8, 1.4, "ironlamp"], [-1.2, 1.8, "ashman_c"], [1.2, 2.2, "ashman_c~"], [0, 3.8, "skeleton"], [-4.4, -.2, "ironlamp"]]},
	"prisonroad": {"r": 5.8, "g": [[0, 0, 4.8, 5]], "p": [[-1.4, -1.8, "cagewagon"], [2.6, -2.2, "gibbet"], [-3.2, 1.2, "cage"], [1.8, 1.2, "pillory"], [-.4, 2.0, "corpse"], [3.2, 2.6, "skulls"], [.6, 3.4, "bones"]]},
	"drysquare": {"r": 6.2, "g": [[0, 0, 5.2, 5]], "p": [[0, 0, "dryfount"], [-3.0, -3.0, "burnhouse_b"], [3.4, -2.6, "ironlamp"], [-3.8, 1.8, "ironlamp"], [3.0, 2.0, "ashman_b"], [-.8, 3.2, "ashman_a"], [1.4, 3.8, "bundles"]]},
	# 불의 강·식은 둑·마지막 화로터
	"siege": {"r": 6.4, "g": [[0, 0, 5.2, 3]], "p": [[-2.0, -2.2, "warcata"], [2.6, -2.8, "warrack"], [3.6, .4, "shieldwall~"], [-3.6, 1.2, "crate"], [.4, 1.2, "corpse"], [-1.2, 2.8, "swords"], [2.0, 3.2, "genbanner"]]},
	"lavapits": {"r": 6.0, "g": [[0, 0, 5.0, 3], [-.2, -.2, 2.6, 7]], "p": [[-3.8, -1.8, "lavarock"], [3.4, -2.4, "basalt_a"], [-2.6, 3.0, "basalt_b"], [3.6, 1.8, "lavarock~"], [.4, 3.8, "ashrock_b"]]},
	"basaltrow": {"r": 5.6, "g": [[0, 0, 4.4, 3]], "p": [[-2.4, -2.2, "basalt_a"], [.4, -2.8, "basalt_a~"], [2.8, -1.8, "basalt_b"], [-3.0, .8, "basalt_b"], [1.6, 1.2, "lavarock"], [-.4, 2.6, "skeleton"]]},
	"gencamp": {"r": 6.6, "g": [[0, 0, 5.4, 4]], "p": [[-1.4, -3.0, "wartent"], [3.2, -2.8, "genbanner"], [-4.2, -.6, "genbanner~"], [3.4, .4, "warrack~"], [-.2, .6, "ashring"], [-3.2, 2.2, "bundles"], [2.4, 2.8, "ashman_a"], [.2, 3.8, "ashman_c"]]},
	"shards": {"r": 6.2, "g": [[0, 0, 5.0, 3], [0, -1, 2.4, 6]], "p": [[-.6, -2.0, "shard_a"], [2.8, -.6, "shard_b"], [-3.2, .8, "shard_c"], [1.0, 1.8, "ashman_c"], [-1.2, 2.6, "ashman_c~"], [3.2, 2.4, "shard_c~"]]},
	"bea_site": {"r": 5.8, "g": [[0, 0, 4.8, 5]], "p": [[-3.2, -2.6, "genbanner"], [3.2, -2.6, "genbanner~"], [-3.6, 1.4, "shieldwall"], [3.4, 1.8, "warrack"], [-1.6, 3.0, "helmgrave"], [1.6, 3.4, "swords"]]},
	# 들어가는 곳
	"d_trench": {"r": 6.2, "door": [0, 2.2], "g": [[0, 1.2, 4.8, 3], [0, 4.6, 1.8, 4]], "p": [[0, -.6, "g_trench"], [-3.6, 1.4, "sandbags"], [3.6, 1.6, "sandbags"], [-3.4, -2.2, "ashtree_a"], [-2.2, 3.8, "helmgrave"], [2.4, 3.8, "swords"], [3.8, -1.8, "genbanner"]]},
	"d_sigh": {"r": 7.0, "door": [0, 2.0], "g": [[0, 0, 5.4, 5], [0, 4.6, 2.0, 4]], "p": [[0, -.6, "g_sighwell"], [-3.6, -2.6, "ashtree_b"], [3.8, -2.4, "ashtree_a"], [-3.6, 1.2, "ashman_a"], [3.4, 1.4, "ashman_a~"], [-2.4, 3.8, "helmgrave"], [2.6, 4.0, "ashman_c"]]},
	"d_glass": {"r": 6.6, "door": [0, 2.4], "g": [[0, 1.8, 4.8, 6], [0, 5.0, 1.8, 4]], "p": [[0, -.4, "g_glasscave"], [-3.8, -1.6, "glass_a"], [3.8, -1.8, "glass_a~"], [-3.0, 2.4, "glass_b"], [3.2, 2.6, "glass_b~"], [-2.0, 4.6, "glassorb"], [2.2, 4.8, "skeleton"]]},
	"d_bone": {"r": 6.8, "door": [0, 2.6], "g": [[0, 1.8, 4.8, 3], [0, 5.2, 1.8, 4]], "p": [[0, -.6, "g_bonevault"], [-4.0, .2, "bonespike"], [4.0, .2, "bonespike~"], [-3.0, 3.0, "bonepile"], [3.0, 3.2, "skulls"], [-4.2, -2.4, "bonespike"], [1.8, 5.2, "bones"]]},
	"d_court": {"r": 9.0, "door": [0, 2.8], "g": [[0, 2.6, 7.0, 5], [0, 7.6, 2.4, 4]], "p": [[0, -1.6, "g_court"], [-5.4, .6, "scalestatue"], [5.4, .6, "scalestatue~"], [-3.8, 4.6, "pillory"], [4.0, 4.6, "pillory~"], [-6.0, 4.2, "ironlamp"], [6.2, 4.2, "ironlamp"], [-1.8, 6.8, "ashman_c"], [2.0, 7.0, "ashman_c~"]]},
	"d_forge4": {"r": 6.8, "door": [0, 2.6], "g": [[0, 1.6, 5.0, 5], [0, 5.2, 1.8, 4]], "p": [[0, -.8, "g_bigforge"], [-4.0, 1.4, "crate"], [4.0, 1.4, "barrel"], [-2.8, 3.6, "shields"], [2.8, 3.8, "swords"], [4.6, -1.6, "ironlamp"]]},
	"d_lava": {"r": 6.6, "door": [0, 2.4], "g": [[0, 1.8, 4.8, 3], [0, 5.0, 1.8, 4]], "p": [[0, -.4, "g_lavacave"], [-3.8, -1.6, "basalt_a"], [3.8, -1.8, "basalt_a~"], [-3.2, 2.4, "lavarock"], [3.2, 2.6, "basalt_b"], [2.0, 4.8, "skeleton"]]},
	"d_barrack": {"r": 6.8, "door": [0, 2.6], "g": [[0, 1.6, 5.0, 5], [0, 5.2, 1.8, 4]], "p": [[0, -.6, "g_barrack"], [-4.0, .8, "warrack~"], [4.0, 1.0, "crate"], [-3.0, 3.6, "helmgrave"], [3.0, 3.6, "genbanner"]]},
	"d_watch4": {"r": 6.2, "door": [0, 2.4], "g": [[0, 1.4, 4.8, 5]], "p": [[0, -.6, "g_barrack~"], [-3.6, 1.0, "sandbags"], [3.4, 1.6, "basalt_b"], [-2.0, 4.0, "swords"]]},
	"d_hearth": {"r": 11.0, "door": [0, 3.2], "g": [[0, 3.0, 8.8, 5], [0, 9.6, 2.8, 4]], "p": [[0, -1.8, "g_hearth"], [-6.8, -2.4, "shard_a"], [6.8, -2.6, "shard_a~"], [-5.6, 2.6, "shard_b"], [5.8, 3.0, "shard_b~"], [-3.6, 6.0, "ashman_c"], [3.8, 6.0, "ashman_c~"], [-5.4, 6.4, "ashring"], [6.2, 6.8, "ashman_b"], [-7.6, 4.8, "genbanner"], [8.0, 4.8, "genbanner~"]]},
}

## 재의 요새: 무쇠 화로 F(정수 칸)를 가운데로 ±22칸. 네 변 = 성벽, 오른쪽 아래 = 성문, 왼쪽 아래 변은 무너져 모래 자루로 막음
const R := 22
const ITEMS := [[0, 0, "townfire"],
	[-10.0, -16.6, "barrack_a"], [-.6, -16.8, "barrack_b"], [8.0, -16.8, "barrack_a"], [16.4, -17.0, "fortower"], [3.8, -18.6, "woodstack"], [-5.4, -18.4, "barrel"], [-4.2, -18.4, "crate"], [-16.8, -17.0, "fortower"],
	[-16.8, -8.4, "barrack_b~"], [-17.0, .6, "barrack_a~"], [-17.0, 9.2, "barrack_b~"], [-18.4, -3.8, "crate"], [-18.4, 5.0, "woodstack~"], [-18.0, 14.0, "ashtree_b"],
	[9.6, -9.4, "ashwash"], [14.0, -10.0, "fortwell"], [6.0, -11.2, "clothline"], [13.4, -6.8, "sproutbox"],
	[-10.0, 3.0, "dicetable"], [-12.0, 5.4, "fortstall~"], [-10.4, -2.8, "bundles"],
	[11.2, 8.4, "helmforge"], [14.6, 7.0, "woodstack"], [14.4, 10.2, "barrel"], [15.6, 14.6, "fortstall"], [18.0, 17.6, "crate"], [18.6, 10.6, "sandbags~"],
	[18.6, -7.6, "sandbags~"], [18.8, 5.6, "sandbags~"], [18.4, -12.6, "crate"], [18.6, -3.6, "ironlamp"], [18.6, 4.0, "ironlamp"],
	[-12.6, 15.0, "glasskiln"], [-16.0, 17.6, "crate"], [-8.4, 17.4, "barrel"], [-3.2, 15.6, "sickbed"], [3.2, 16.4, "sickbed"], [9.0, 17.2, "clothline"], [-6.0, 10.6, "woodstack"], [5.6, 11.6, "bundles"],
	[6.0, -6.0, "ironlamp"], [-6.0, -6.4, "ironlamp"], [-6.2, 6.2, "ironlamp"], [7.4, 4.4, "bench"], [-1.4, 11.4, "ironlamp"], [9.6, 13.6, "ironlamp"], [-10.6, 11.4, "ironlamp"], [3.0, -11.6, "ironlamp"], [-11.0, -11.6, "ironlamp"],
	[-4.0, -11.8, "ashman_b"], [-13.0, -8.0, "ashtent_a~"], [-12.6, -4.6, "bundles"], [-13.0, 9.4, "ashtent_a~"], [5.4, -13.6, "crate"], [12.6, -17.2, "ashtent_b"], [-6.4, -13.8, "warrack"], [-2.0, 19.0, "ashtent_a"], [2.6, 19.4, "ashtent_b"], [6.4, 18.8, "bundles"], [12.8, 18.4, "ashtent_a"], [-13.4, 19.0, "ashtent_b"], [17.4, -9.6, "warrack~"], [17.0, 8.0, "crate"], [7.0, 8.6, "helmgrave"], [-7.4, -9.4, "woodstack"], [3.4, 9.2, "bench"], [-4.6, 9.0, "barrel"], [-4.0, 8.0, "crate"], [13.8, 2.8, "ironlamp"], [-14.6, 2.6, "ironlamp"], [15.6, -12.4, "ironlamp"], [16.4, .8, "genbanner~"], [-14.0, -12.4, "ashbush"], [12.6, -13.8, "ashbush"], [-14.2, 11.6, "ashbush"], [17.6, -14.8, "ashrock_b"]]
const NPC := {"potion": Vector2(9.4, -6.6), "gambler": Vector2(-8.0, 2.0), "smith": Vector2(10.8, 11.2), "captain": Vector2(16.4, -2.4), "magic": Vector2(-10.2, 13.4), "chief": Vector2(4.4, -3.8), "watch": Vector2(13.2, -14.6), "elder": Vector2(-4.4, 3.6),
	"stash": Vector2(5.0, 3.6), "wp": Vector2(-5.5, -3.5), "fire": Vector2(0, 0), "portal": Vector2(1.5, 7.9), "start": Vector2(3.4, 5.8)}
const FACE := {"potion": Vector2(-.3, 1), "gambler": Vector2(1, .2), "smith": Vector2(-.2, 1), "captain": Vector2(-1, .3), "magic": Vector2(1, .2), "chief": Vector2(.4, 1), "watch": Vector2(-.6, 1), "elder": Vector2(.4, 1)}

static func fort(m, o, F: Vector2) -> Dictionary:
	var g = o.g; var fx := int(F.x); var fy := int(F.y)
	for y in range(-R - 1, R + 2):
		for x in range(-R - 1, R + 2):
			var k := Vector2i(fx + x, fy + y); m.clr[k] = true; o.zone[k.y * o.W + k.x] = 103
			if x <= -R or y <= -R or x >= R or y >= R: g.s(k.x, k.y, 0); m.pxb[k] = true
			else: g.s(k.x, k.y, 1)
	var st := 42.0 / 25.6; var n := int(R * 2 / st)
	for i in n + 1:
		var c := -R + (i + .5) * (R * 2.0 / (n + 1)); var nm := "pw%d" % (i % 3)
		m.put(F.x + c, F.y - R, nm, false); m.put(F.x - R, F.y + c, nm + "~", false)
	for sd in [-1.0, 1.0]:
		var a0: float = .5 + sd * (140.0 / 51.2 + st / 2 - .1); var ln := absf(sd * R - a0); var cn := int(ceilf(ln / (st - .02)))
		for i in cn: m.put(F.x + R, F.y + a0 + sd * i * ln / cn, "pw%d~" % (i % 3), false)
	var at := .5 - 140.0 / 51.2
	for i in 5: var w: float = [22, 22, 52, 22, 22][i] / 25.6; m.put(F.x + R, F.y + at + w / 2, "pg%d~" % i, false); at += w
	for y in range(-1, 2):
		for x in range(R - 1, R + 7): var k := Vector2i(fx + x, fy + y); g.s(k.x, k.y, 1); m.pxb.erase(k); m.clr[k] = true
	for i in n + 1:                                         # 왼쪽 아래 변: 두 군데가 무너져 바위와 모래 자루로 막음
		var c := -R + (i + .5) * (R * 2.0 / (n + 1))
		if absf(c + 9.0) > 3.2 and absf(c - 7.0) > 2.6: m.put(F.x + c, F.y + R, "pw%d" % (i % 3), false)
	for q in [[-11.0, -.4, "ashrock_a"], [-9.2, .3, "sandbags"], [-7.6, -.2, "sandbags"], [-9.6, 1.6, "ashrock_b"], [5.6, 0, "sandbags"], [7.2, .2, "ashrock_a"], [8.6, -.2, "sandbags"], [6.4, 1.6, "ashrock_b"]]: m.put(F.x + q[0], F.y + R + q[1], q[2], false)
	for q in ITEMS: m.put(F.x + q[0], F.y + q[1], q[2])
	for q in [[24.8, -2.8, "torch"], [24.8, 3.8, "torch"], [26.0, -5.6, "ashtree_a"], [27.0, 6.6, "ashtree_b"], [28.4, -4.0, "ashcart"], [29.0, 5.2, "ashman_a"]]: m.put(F.x + q[0], F.y + q[1], q[2])
	for q in [[4, .5, 26, .5, 1.5], [-4, .5, -14, .5, 1.3], [.5, 4, .5, 14, 1.3], [.5, -4, .5, -14, 1.3], [-14, -13.6, 17, -13.6, 1.4], [-13.8, -13, -13.8, 14, 1.3], [-12, 12.6, 14, 12.8, 1.3], [9, 0, 9.4, -7.0, 1.2], [10, .5, 10.8, 9, 1.2], [-8, 1, -8.0, 5, 1.1], [13, -13, 16, -14.6, 1.1]]:
		var a := Vector2(q[0], q[1]); var b := Vector2(q[2], q[3]); var cnt := int(a.distance_to(b))
		for i in cnt + 1: var p := a.lerp(b, float(i) / maxi(1, cnt)); m.yards.append([F.x + p.x, F.y + p.y, q[4], 4])
	m.yards.append_array([[F.x, F.y, 7.0, 5], [F.x + 11.0, F.y + 10.0, 3.6, 5], [F.x + 10.6, F.y - 8.4, 3.6, 5], [F.x - 12.4, F.y + 14.4, 3.6, 5], [F.x, F.y + 16.0, 4.0, 1]])
	m.used.append([F.x, F.y, R * 1.45])
	var out := {}
	for k in NPC: out[k] = F + NPC[k]
	out.town_wp = out.wp; return out
