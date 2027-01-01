extends RefCounted
## 5막: 장면표(SC)와 등불 고개(pass_town). 형식은 pxash.gd 와 같음. 층: 1 다져진 눈 2 언 땅 3 솔잎 눈 4 눈길 5 돌바닥 6 얼음 7 찬물
const SC := {
	# 숲 대신
	"grove_l": {"r": 3.8, "g": [[0, 0, 3.4, 3]], "p": [[-1.4, -1.6, "snowpine_a"], [1.6, -1.0, "snowpine_b"], [-.4, 1.2, "snowpine_b~"], [2.2, 1.6, "snowbush"], [-2.4, .8, "snowrock_b"]]},
	"grove_l2": {"r": 3.6, "g": [[0, 0, 3.0, 3]], "p": [[.6, -1.6, "snowpine_a~"], [-1.6, -.4, "snowpine_b"], [1.8, .8, "snowstump"], [-.4, 1.6, "snowbush~"]]},
	"grove_l3": {"r": 3.4, "g": [[0, 0, 2.6, 1]], "p": [[-1.0, -1.0, "snowpine_b"], [1.2, -.6, "snowpine_a"], [-1.2, 1.2, "drift"], [1.4, 1.4, "snowgrass"]]},
	"grove_l4": {"r": 3.6, "g": [[0, 0, 3.0, 3]], "p": [[0, -1.4, "snowpine_a"], [-1.8, .4, "fallenpine"], [1.8, .4, "snowrock_a"], [.4, 1.8, "snowgrass"]]},
	"grove_m": {"r": 3.8, "g": [[0, 0, 3.0, 1]], "p": [[-1.4, -1.4, "whitebirch"], [1.2, -1.6, "whitebirch~"], [2.0, .6, "whitebirch"], [-1.0, 1.2, "snowbush"], [.6, 1.8, "snowgrass"]]},
	"grove_m2": {"r": 3.6, "g": [[0, 0, 2.8, 3]], "p": [[0, -1.4, "whitebirch~"], [-1.8, .2, "snowstump"], [1.6, -.2, "frosttree"], [-.4, 1.6, "snowgrass~"]]},
	"grove_n": {"r": 3.8, "g": [[0, 0, 3.0, 6]], "p": [[-1.0, -1.4, "ice_a"], [1.6, -.8, "icespike"], [-2.0, .8, "icespike~"], [.8, 1.4, "iceblock"]]},
	"grove_n2": {"r": 3.6, "g": [[0, 0, 2.6, 2]], "p": [[.8, -1.2, "snowrock_a"], [-1.4, -.6, "ice_a~"], [0, 1.2, "icespike"], [1.8, 1.0, "snowrock_b"]]},
	"grove_n3": {"r": 3.4, "g": [[0, 0, 2.6, 6]], "p": [[-.6, -.8, "iceblock~"], [1.6, .4, "icespike"], [-1.4, 1.2, "drift"]]},
	"grove_o": {"r": 3.8, "g": [[0, 0, 3.0, 2]], "p": [[-1.0, -1.4, "cliffrock"], [1.8, -.8, "snowrock_a"], [-1.8, 1.0, "snowrock_b"], [1.0, 1.4, "drift"]]},
	"grove_o2": {"r": 3.6, "g": [[0, 0, 2.8, 2]], "p": [[1.0, -1.2, "cliffrock~"], [-1.4, -.6, "snowpine_b"], [-.2, 1.2, "snowrock_a~"]]},
	"grove_o3": {"r": 3.4, "g": [[0, 0, 2.6, 1]], "p": [[0, -1.0, "snowrock_a"], [-1.8, .4, "snowrock_b"], [1.4, .8, "snowbush"]]},
	# 눈보라 비탈
	"lostcamp": {"r": 5.6, "g": [[0, 0, 4.4, 1]], "p": [[-1.6, -2.2, "climbtent"], [2.2, -2.6, "climbtent~"], [0, .4, "deadcamp"], [-3.0, .8, "sleepman_a"], [2.6, 1.0, "sleepman_b"], [-.8, 2.8, "snowshoes"], [1.8, 3.0, "snowsled"]]},
	"flagcairn": {"r": 5.4, "g": [[0, 0, 4.2, 2]], "p": [[0, -1.2, "cairnflag"], [-2.8, -2.2, "flagrope"], [3.0, -.8, "snowrock_a"], [-2.8, 1.2, "snowrock_b"], [1.4, 1.8, "sleepman_a"], [-.6, 2.8, "snowgrass"]]},
	"hunters": {"r": 5.4, "g": [[0, 0, 4.2, 2]], "p": [[-1.4, -2.2, "huntrack"], [2.4, -1.8, "snowsled~"], [-2.8, .8, "trapjaw"], [1.2, .6, "deadcamp"], [3.0, 1.4, "trapjaw~"], [-.8, 2.4, "snowstump"], [1.4, 3.0, "bones"]]},
	"lanternrow": {"r": 5.6, "g": [[0, 0, 4.4, 1]], "p": [[-3.2, -1.6, "lanternpole"], [-.8, -2.4, "deadlantern"], [1.8, -2.2, "lanternpole"], [3.4, -.2, "deadlantern~"], [-1.8, 1.0, "sleepman_b"], [1.2, 1.6, "snowsled"], [-.4, 3.0, "snowsign"]]},
	"slide": {"r": 5.6, "g": [[0, 0, 4.4, 1]], "p": [[-1.8, -1.8, "fallenpine"], [1.8, -2.4, "fallenpine~"], [.4, .4, "drift"], [-2.8, 1.0, "drift~"], [2.6, 1.2, "snowshoes"], [-.6, 2.6, "snowsled~"]]},
	# 하얀 숲
	"sleepers": {"r": 5.8, "g": [[0, 0, 4.6, 3]], "p": [[-2.2, -2.0, "sleepbed"], [1.2, -2.6, "sleepbed~"], [3.2, -.2, "sleepbed"], [-2.8, 1.0, "sleepman_a"], [.2, .6, "snowcradle"], [1.6, 2.4, "sleepman_b"], [-1.0, 3.0, "lanternpole"]]},
	"birchring": {"r": 5.6, "g": [[0, 0, 4.4, 1]], "p": [[-2.8, -2.2, "whitebirch"], [.4, -3.0, "whitebirch~"], [3.0, -1.6, "whitebirch"], [-3.4, .8, "whitebirch~"], [0, .2, "cairnflag"], [2.2, 1.6, "snowbush"], [-1.0, 2.4, "snowstump"]]},
	"frostgrove": {"r": 5.4, "g": [[0, 0, 4.2, 6]], "p": [[0, -1.4, "frosttree"], [-2.6, -.6, "icespike"], [2.6, -.4, "icespike~"], [-1.4, 1.8, "sleepman_a"], [1.6, 2.0, "drift"]]},
	"cradles": {"r": 5.2, "g": [[0, 0, 4.0, 3]], "p": [[-2.0, -1.8, "snowcradle"], [.4, -2.2, "snowcradle~"], [2.4, -1.0, "snowcradle"], [-2.6, .8, "sleepbed"], [1.0, 1.2, "toypile"], [-.4, 2.8, "deadlantern"]]},
	# 얼어붙은 호수
	"boats": {"r": 6.2, "g": [[0, 0, 5.4, 6]], "p": [[-2.2, -2.0, "boat_ice"], [2.2, -1.2, "boat_ice~"], [0, 1.0, "fishhole"], [-3.0, 1.8, "fishhole~"], [3.2, 2.2, "sleepman_b"], [-.8, 3.2, "iceblock"]]},
	"deepfish": {"r": 5.8, "g": [[0, 0, 5.0, 6]], "p": [[0, -1.2, "icefish"], [-3.0, -1.2, "icespike"], [3.0, -1.4, "iceblock"], [-1.8, 1.8, "fishhole"], [1.8, 2.0, "snowsled"]]},
	"sunken": {"r": 6.0, "g": [[0, 0, 5.2, 6], [.4, -.6, 2.0, 7]], "p": [[.4, -1.0, "icehand"], [-2.8, -1.8, "iceblock~"], [3.0, .2, "iceblock"], [-2.4, 1.6, "boat_ice"], [1.2, 2.8, "icespike"]]},
	"icefishers": {"r": 5.6, "g": [[0, 0, 4.8, 6]], "p": [[-2.0, -2.0, "climbtent"], [1.8, -1.8, "huntrack"], [-.4, .6, "fishhole"], [2.8, .8, "fishhole~"], [-2.8, 1.4, "sleepman_a"], [.8, 2.8, "snowsled~"]]},
	# 매달린 마을
	"hangstreet": {"r": 6.8, "g": [[0, 0, 5.8, 5]], "p": [[-2.8, -3.2, "hanghouse_a"], [2.8, -3.4, "hanghouse_b"], [-4.4, 1.4, "hanghouse_c~"], [1.4, .6, "sleepman_b"], [4.0, .6, "lanternpole"], [-1.0, 1.8, "snowwell"], [2.6, 3.0, "deadlantern"], [-1.8, 4.0, "snowsled"]]},
	"hoist": {"r": 6.2, "g": [[0, 0, 5.2, 5]], "p": [[-.6, -2.0, "pulley"], [2.8, -1.6, "ropepile"], [-3.4, -.4, "minecart"], [2.6, 1.4, "minecart~"], [-1.6, 2.0, "ropepile~"], [.8, 3.0, "crate"], [3.8, 3.0, "deadlantern"]]},
	"brokenbridge": {"r": 6.0, "g": [[0, 0, 5.0, 2]], "p": [[-1.6, -2.0, "ropebridge"], [2.0, -2.2, "ropebridge~"], [-3.2, .8, "ropepile"], [.4, .8, "sleepman_a"], [3.0, 1.4, "snowsign"], [-1.0, 2.8, "drift"]]},
	"emptyyard": {"r": 6.2, "g": [[0, 0, 5.2, 5]], "p": [[-2.4, -2.8, "hanghouse_c"], [2.6, -2.8, "hanghouse_b~"], [0, .4, "snowwell"], [-3.2, 1.4, "sleepbed"], [3.0, 1.6, "snowcradle"], [-.8, 3.2, "snowfence"]]},
	# 푸른 빙하
	"icegate": {"r": 6.0, "g": [[0, 0, 4.8, 6]], "p": [[0, -2.0, "icearch"], [-3.4, .6, "ice_a"], [3.4, .6, "ice_a~"], [-1.2, 2.4, "icespike"], [1.8, 2.6, "iceblock"]]},
	"iceteeth": {"r": 5.6, "g": [[0, 0, 4.6, 6]], "p": [[-2.4, -2.2, "ice_a"], [.4, -2.8, "ice_a~"], [2.8, -1.8, "iceblock"], [-3.0, .8, "icespike"], [1.6, 1.2, "icespike~"], [-.4, 2.6, "sleepman_a"]]},
	# 바람받이 능선
	"fallsite": {"r": 6.0, "g": [[0, 0, 4.8, 6]], "p": [[0, -2.0, "frozenfall"], [-3.4, .4, "snowrock_a"], [3.4, .6, "iceblock"], [-1.4, 2.0, "icespike"], [1.6, 2.4, "snowrock_b"]]},
	"flagpass": {"r": 5.8, "g": [[0, 0, 4.6, 2]], "p": [[-1.8, -2.4, "flagrope"], [2.0, -2.0, "flagrope"], [-3.2, .4, "cairnflag"], [3.2, .6, "cairnflag~"], [0, 1.2, "sleepman_b"], [-1.4, 2.8, "snowshoes"]]},
	"keepersway": {"r": 5.8, "g": [[0, 0, 4.6, 5]], "p": [[-3.0, -2.0, "keeperlamp"], [3.0, -2.0, "keeperlamp~"], [0, -1.0, "emberjar"], [-3.0, 1.6, "keeperlamp"], [3.0, 1.6, "keeperlamp~"], [0, 2.4, "toypile"]]},
	# 거인이 잠든 터
	"giantsit": {"r": 6.6, "g": [[0, 0, 5.4, 2]], "p": [[-.4, -1.8, "giant_sit"], [-4.0, .8, "runepillar"], [3.8, .6, "runepillar~"], [-1.8, 2.6, "sleepman_a"], [1.8, 3.0, "snowrock_b"]]},
	"gianthandsc": {"r": 6.2, "g": [[0, 0, 5.0, 1]], "p": [[-1.4, -1.6, "giant_hand"], [2.6, -1.8, "giant_head"], [-3.4, 1.4, "snowrock_a"], [1.0, 2.0, "drift"], [3.4, 2.2, "runepillar"]]},
	"giantfall": {"r": 6.4, "g": [[0, 0, 5.2, 2]], "p": [[-2.2, -2.0, "giant_foot"], [2.0, -2.2, "giant_hand~"], [0, .8, "giant_head~"], [-3.8, 1.8, "runepillar"], [3.4, 2.0, "snowrock_b"], [-1.0, 3.4, "bones"]]},
	# 마지막 산마루
	"goldshards": {"r": 6.2, "g": [[0, 0, 5.0, 5]], "p": [[-1.0, -2.0, "hearthpiece"], [2.6, -1.0, "goldcrack"], [-3.2, .8, "goldcrack~"], [1.0, 1.8, "emberjar"], [-1.6, 2.6, "toypile"], [3.4, 2.2, "snowrock_b"]]},
	"graves5": {"r": 5.6, "g": [[0, 0, 4.4, 1]], "p": [[0, -.8, "smallgrave"], [-2.6, -2.0, "keeperlamp"], [2.6, -2.0, "keeperlamp~"], [-1.6, 1.6, "toypile"], [1.8, 1.8, "emberjar"], [0, 3.0, "snowgrass"]]},
	# 들어가는 곳
	"d_burrow": {"r": 6.2, "door": [0, 2.2], "g": [[0, 1.2, 4.8, 1], [0, 4.6, 1.8, 4]], "p": [[0, -.6, "g_burrow"], [-3.6, 1.4, "snowrock_a"], [3.6, 1.6, "drift"], [-3.4, -2.2, "snowpine_a"], [-2.2, 3.8, "snowshoes"], [2.4, 3.8, "sleepman_a"], [3.8, -1.8, "snowpine_b"]]},
	"d_shrine5": {"r": 7.6, "door": [0, 2.8], "g": [[0, 1.8, 5.8, 5], [0, 5.8, 2.0, 4]], "p": [[0, -1.0, "g_shrine5"], [-4.6, .6, "lanternpole"], [4.6, .6, "lanternpole~"], [-3.4, 3.4, "sleepbed"], [3.4, 3.6, "sleepman_b"], [-5.0, -2.2, "whitebirch"], [5.0, -2.4, "whitebirch~"]]},
	"d_hunter": {"r": 6.8, "door": [0, 2.6], "g": [[0, 1.6, 4.8, 2], [0, 5.2, 1.8, 4]], "p": [[0, -.8, "g_hunter"], [-4.0, 1.0, "huntrack~"], [3.8, 1.2, "woodsnow"], [-2.8, 3.6, "trapjaw"], [2.8, 3.8, "snowsled"], [4.4, -2.0, "snowpine_a"]]},
	"d_lake": {"r": 6.6, "door": [0, 2.0], "g": [[0, 0, 5.4, 6], [0, 4.6, 1.8, 4]], "p": [[0, -.6, "g_lake"], [-3.8, -1.6, "iceblock"], [3.8, -1.8, "ice_a"], [-3.0, 2.6, "boat_ice"], [3.2, 2.8, "fishhole"]]},
	"d_mine5": {"r": 6.8, "door": [0, 2.6], "g": [[0, 1.6, 5.0, 2], [0, 5.2, 1.8, 4]], "p": [[0, -.6, "g_mine5"], [-4.0, 1.0, "minecart"], [4.0, 1.2, "ropepile"], [-3.0, 3.6, "minecart~"], [3.0, 3.8, "lanternpole"], [-4.4, -2.2, "cliffrock"], [4.4, -2.4, "cliffrock~"]]},
	"d_store5": {"r": 6.4, "door": [0, 2.4], "g": [[0, 1.4, 4.8, 5], [0, 5.0, 1.8, 4]], "p": [[0, -.6, "g_store5"], [-3.8, .8, "snowfence"], [3.8, 1.2, "crate"], [-2.6, 3.4, "woodsnow"], [2.8, 3.6, "sleepman_a"]]},
	"d_crevasse": {"r": 6.6, "door": [0, 2.6], "g": [[0, 1.8, 4.8, 6], [0, 5.2, 1.8, 4]], "p": [[0, -.4, "g_crevasse"], [-3.8, -1.6, "ice_a"], [3.8, -1.8, "ice_a~"], [-3.0, 2.6, "icespike"], [3.2, 2.8, "iceblock"]]},
	"d_tomb5": {"r": 9.0, "door": [0, 3.0], "g": [[0, 2.6, 7.0, 5], [0, 7.6, 2.4, 4]], "p": [[0, -1.6, "g_tomb5"], [-5.6, .6, "runepillar"], [5.6, .6, "runepillar~"], [-4.2, 4.8, "runepillar"], [4.2, 4.8, "runepillar~"], [-6.4, 3.4, "snowrock_a"], [6.6, 3.6, "giant_hand"], [-1.8, 7.2, "sleepman_a"]]},
	"d_post5": {"r": 6.6, "door": [0, 2.6], "g": [[0, 1.4, 4.8, 5], [0, 5.2, 1.8, 4]], "p": [[0, -.6, "g_post5"], [-3.8, 1.0, "deadlantern"], [3.8, 1.2, "woodsnow"], [-2.6, 3.6, "snowsled"], [2.8, 3.8, "snowrock_b"]]},
	"d_sky": {"r": 11.0, "door": [0, 3.4], "g": [[0, 3.0, 8.8, 5], [0, 9.6, 2.8, 4]], "p": [[0, -1.8, "g_sky"], [-6.8, -2.4, "hearthpiece"], [6.8, -2.6, "hearthpiece~"], [-5.4, 3.0, "keeperlamp"], [5.4, 3.0, "keeperlamp~"], [-3.8, 6.2, "keeperlamp"], [3.8, 6.2, "keeperlamp~"], [-6.4, 6.0, "emberjar"], [6.6, 6.2, "emberjar~"], [-7.6, 4.0, "goldcrack"], [8.0, 4.4, "toypile"]]},
}

## 등불 고개: 큰 등불 F(정수 칸)를 가운데로 ±22칸. 네 변 = 눈 얹힌 돌담, 오른쪽 아래 = 산문
const R := 22
const ITEMS := [[0, 0, "greatlantern"],
	[-11.0, -16.4, "peakhouse_a"], [-1.4, -16.8, "peakhouse_b"], [7.6, -16.4, "peakhouse_a~"], [16.2, -16.6, "peakhouse_c"], [3.2, -18.8, "woodsnow"], [-5.8, -18.6, "barrel"], [12.2, -18.4, "sledges"],
	[-16.8, -9.0, "peakhouse_b~"], [-17.0, .4, "peakhouse_a~"], [-16.8, 9.6, "peakhouse_c~"], [-18.4, -4.4, "woodsnow~"], [-18.6, 5.2, "crate"], [-18.2, 14.6, "snowpine_a"], [-18.0, -15.6, "snowpine_b"],
	[10.4, -9.4, "herbhut"], [14.6, -7.0, "woodsnow"], [6.2, -11.0, "snowbench"], [15.8, -10.6, "snowwell"],
	[-9.6, 3.2, "teakettle"], [-12.4, 6.2, "lanternstall~"], [-9.8, -3.2, "snowbench~"], [-7.2, 5.2, "snowbench"],
	[11.4, 9.4, "icesmith"], [15.2, 7.6, "woodsnow"], [14.8, 11.6, "crate"], [16.6, 15.6, "sledges"], [8.0, 13.0, "barrel"],
	[18.4, -4.6, "lanternpole"], [18.4, 5.0, "lanternpole"], [17.6, -13.0, "snowpine_b"],
	[-12.6, 15.4, "ropehouse"], [-16.6, 18.4, "crate"], [-8.0, 17.8, "ropepile"], [-2.0, 16.6, "peakhouse_c"], [5.2, 17.4, "hotspring"], [10.6, 18.0, "snowbench"], [1.6, 18.8, "woodsnow"],
	[-10.8, -10.8, "frostcircle"], [-14.0, -12.6, "lanternpole"],
	[6.4, -6.2, "lanternpole"], [-6.4, -6.4, "lanternpole"], [-6.4, 7.4, "lanternpole"], [7.6, 5.2, "lanternpole"], [-1.6, 12.0, "lanternpole"], [9.4, 14.8, "lanternpole"], [-10.8, 11.6, "lanternpole"], [3.0, -12.2, "lanternpole"], [14.0, 2.8, "lanternpole"], [-14.2, 3.0, "lanternpole"],
	[4.4, 9.2, "snowman"], [-4.8, -12.0, "snowsled"], [13.2, -13.4, "snowbush"], [-14.0, 12.2, "snowbush"], [-6.2, -14.2, "snowbench"], [16.6, 1.0, "flagrope~"], [18.0, 10.0, "snowrock_b"], [-4.4, 9.6, "sledges"], [-18.4, -12.4, "snowrock_a"], [13.8, 18.6, "snowpine_b"], [18.2, 18.6, "snowpine_a"]]
const NPC := {"potion": Vector2(9.6, -6.4), "gambler": Vector2(-7.8, 2.0), "smith": Vector2(10.4, 12.2), "captain": Vector2(16.0, -1.8), "magic": Vector2(-8.6, -9.0), "chief": Vector2(4.6, -3.8), "rope": Vector2(-9.8, 14.6),
	"stash": Vector2(5.0, 3.6), "wp": Vector2(-5.5, -3.5), "fire": Vector2(0, 0), "portal": Vector2(1.5, 7.9), "start": Vector2(3.4, 5.8)}
const FACE := {"potion": Vector2(-.3, 1), "gambler": Vector2(1, .2), "smith": Vector2(-.2, 1), "captain": Vector2(-1, .3), "magic": Vector2(1, .4), "chief": Vector2(.4, 1), "rope": Vector2(1, .2)}

static func pass_town(m, o, F: Vector2, zid: int) -> Dictionary:
	var g = o.g; var fx := int(F.x); var fy := int(F.y)
	for y in range(-R - 1, R + 2):
		for x in range(-R - 1, R + 2):
			var k := Vector2i(fx + x, fy + y); m.clr[k] = true; o.zone[k.y * o.W + k.x] = zid
			if x <= -R or y <= -R or x >= R or y >= R: g.s(k.x, k.y, 0); m.pxb[k] = true
			else: g.s(k.x, k.y, 1)
	var st := 42.0 / 25.6; var n := int(R * 2 / st)
	for i in n + 1:
		var c := -R + (i + .5) * (R * 2.0 / (n + 1)); var nm := "pw%d" % (i % 3)
		m.put(F.x + c, F.y - R, nm, false); m.put(F.x - R, F.y + c, nm + "~", false); m.put(F.x + c, F.y + R, nm, false)
	for sd in [-1.0, 1.0]:
		var a0: float = .5 + sd * (140.0 / 51.2 + st / 2 - .1); var ln := absf(sd * R - a0); var cn := int(ceilf(ln / (st - .02)))
		for i in cn: m.put(F.x + R, F.y + a0 + sd * i * ln / cn, "pw%d~" % (i % 3), false)
	var at := .5 - 140.0 / 51.2
	for i in 5: var w: float = [22, 22, 52, 22, 22][i] / 25.6; m.put(F.x + R, F.y + at + w / 2, "pg%d~" % i, false); at += w
	for y in range(-1, 2):
		for x in range(R - 1, R + 7): var k := Vector2i(fx + x, fy + y); g.s(k.x, k.y, 1); m.pxb.erase(k); m.clr[k] = true
	for q in ITEMS: m.put(F.x + q[0], F.y + q[1], q[2])
	for q in [[24.8, -2.8, "lanternpole"], [24.8, 3.8, "lanternpole"], [26.4, -5.8, "snowpine_a"], [27.0, 6.8, "snowpine_b"], [28.8, -3.8, "snowsign"], [29.0, 5.4, "snowsled"]]: m.put(F.x + q[0], F.y + q[1], q[2])
	for q in [[4, .5, 26, .5, 1.5], [-4, .5, -14, .5, 1.3], [.5, 4, .5, 15, 1.3], [.5, -4, .5, -14, 1.3], [-14, -13.4, 17, -13.4, 1.4], [-13.8, -13, -13.8, 14, 1.3], [-12, 12.8, 14, 13.0, 1.3], [9, 0, 9.6, -6.6, 1.2], [10, .5, 10.6, 9, 1.2], [-8, 1, -8.0, 5, 1.1], [-3, -3, -8.6, -8.8, 1.1]]:
		var a := Vector2(q[0], q[1]); var b := Vector2(q[2], q[3]); var cnt := int(a.distance_to(b))
		for i in cnt + 1: var p := a.lerp(b, float(i) / maxi(1, cnt)); m.yards.append([F.x + p.x, F.y + p.y, q[4], 4])
	m.yards.append_array([[F.x, F.y, 7.0, 5], [F.x + 11.2, F.y + 10.4, 3.6, 5], [F.x + 10.8, F.y - 8.4, 3.4, 5], [F.x - 12.4, F.y + 15.0, 3.6, 5], [F.x - 10.4, F.y - 10.2, 3.0, 5], [F.x + 5.2, F.y + 17.0, 3.0, 2]])
	m.used.append([F.x, F.y, R * 1.45])
	var out := {}
	for k in NPC: out[k] = F + NPC[k]
	out.town_wp = out.wp; return out
