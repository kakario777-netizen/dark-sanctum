extends RefCounted
## 2막 사막: 장면표(SC)와 모래항구 사하르(port). 장면 형식은 pxmap 과 같음 — r 반경, g 바닥 [x, y, 반경, 층], p 물건 [x, y, 이름]
## 층: 1 얼룩 3 젖은 흙 4 길 5 돌 6 재(마을은 무늬돌) 7 물
const SC := {
	"nomads": {"r": 6.2, "g": [[0, 0, 5.2, 3], [0, 0, 1.6, 6]], "p": [[0, 0, "campfire"], [.4, -4.4, "nomadtent"], [-4.6, .2, "nomadtent~"], [-3.6, -3.6, "amphora"], [-2.6, -2.8, "rugs"], [3.8, -2.6, "jars"], [2.0, 1.8, "rugs~"], [-1.8, 2.8, "bones"], [4.4, .8, "meatrack~"], [1.4, 4.0, "firewood"], [-4.0, 3.6, "crate"]]},
	"hunters": {"r": 6.2, "g": [[0, 0, 5.0, 3], [0, 0, 1.6, 6]], "p": [[0, 0, "campfire"], [-.2, -4.4, "nomadtent"], [-4.4, -.6, "bowrack~"], [3.8, -3.2, "target"], [4.4, -.8, "target"], [3.8, 2.4, "wrapped"], [-3.4, 3.4, "spikes"], [1.8, 1.8, "skulls"], [-2.0, 2.2, "ribs"], [-3.6, -3.6, "spikes~"], [.6, 4.4, "swords"]]},
	"camel": {"r": 4.4, "g": [[0, 0, 3.0, 1]], "p": [[0, -.6, "camelbones"], [1.8, 1.4, "bones"], [-2.0, 1.2, "crow"], [2.4, -1.6, "dryshrub"], [-1.0, 2.6, "amphora"], [-2.8, -1.8, "sandrock_b"], [.8, 1.9, "crow~"]]},
	"head": {"r": 6.4, "g": [[0, 0, 5.0, 5]], "p": [[-.4, -1.0, "buriedhead"], [3.8, -3.0, "pillar_b"], [-4.0, 2.4, "pillar_b~"], [4.4, .6, "sandrock_b"], [2.2, 2.8, "sandrock_b~"], [-1.4, 3.6, "skeleton"], [1.0, 2.4, "skulls"], [-4.4, -2.0, "pillar_a"], [1.4, -4.6, "pillar_a"], [4.0, 3.4, "dryshrub"]]},
	"wagon": {"r": 5.4, "g": [[0, 0, 4.0, 3]], "p": [[-1.4, -1.8, "caravan"], [2.4, -1.0, "wreck~"], [-3.2, 1.2, "jars"], [.2, 1.4, "corpse"], [1.6, 2.8, "sacks"], [-1.4, 2.8, "swords"], [3.6, 1.8, "skeleton"], [-3.6, -2.6, "crate"], [-2.2, 1.0, "wheel"], [.6, -3.4, "crow"]]},
	"bound": {"r": 5.6, "g": [[0, 0, 4.2, 3]], "p": [[-3.4, -2.2, "wrapped"], [-1.1, -2.2, "wrapped~"], [1.2, -2.2, "wrapped"], [3.5, -2.2, "wrapped~"], [-3.4, 1.0, "wrapped~"], [3.5, 1.0, "wrapped"], [0, .8, "altar"], [.2, 2.2, "bones"], [-1.4, 1.8, "skulls"], [1.8, 3.0, "corpse"], [-2.2, -.6, "crow"]]},
	"sunken": {"r": 6.8, "g": [[0, 0, 5.4, 5]], "p": [[-2.6, -2.8, "ruindome"], [2.6, -3.4, "ruinwall"], [-4.8, 1.0, "ruinwall~"], [2.2, 1.0, "minaret"], [-1.4, 1.6, "jars"], [4.4, 3.0, "pillar_b"], [-.4, 3.8, "skeleton"], [-3.0, 3.6, "sandrock_b"], [4.6, -1.0, "amphora"]]},
	"beetles": {"r": 5.2, "g": [[0, 0, 4.0, 1]], "p": [[-1.8, -1.4, "scarabnest"], [1.6, -1.8, "scarabnest~"], [.2, 1.6, "scarabnest"], [-3.2, 1.0, "bonepile"], [2.8, 1.0, "bones"], [-.2, -3.4, "ribs"], [3.2, -3.0, "dryshrub"], [-2.2, 3.0, "skulls"]]},
	"vultures": {"r": 5.0, "g": [[0, 0, 3.8, 3]], "p": [[0, -1.8, "vulttree"], [-2.4, .8, "corpse"], [1.8, .6, "bonepile"], [3.0, -1.8, "crow"], [-3.0, -1.6, "crow~"], [.2, 2.4, "ribs"], [-1.6, 2.8, "bones"], [2.8, 2.4, "skulls"]]},
	"archway": {"r": 5.4, "g": [[0, 0, 3.6, 1]], "p": [[0, -1.0, "rockarch"], [-3.6, .8, "sandrock_a"], [3.8, -1.6, "sandrock_b"], [.4, 1.6, "skeleton"], [2.4, 2.4, "cactus_b"], [-1.8, 2.8, "dryshrub"], [3.6, 1.2, "bones"]]},
	"cactus": {"r": 5.0, "g": [[0, 0, 4.0, 1]], "p": [[-1.8, -1.8, "cactus_a"], [1.6, -2.4, "cactus_a~"], [0, .4, "cactus_b"], [2.8, .4, "cactus_a"], [-3.0, 1.0, "cactus_b~"], [-.8, 2.6, "cactus_a~"], [1.6, 2.6, "cactus_b"], [3.0, 3.0, "bones"], [-3.0, -3.0, "sandrock_b"]]},
	"needles": {"r": 6.0, "g": [[0, 0, 4.8, 5]], "p": [[0, -3.2, "needle"], [-3.4, -.4, "needle~"], [3.4, -.4, "needle"], [-2.0, 3.0, "pillar_b"], [2.2, 3.0, "pillar_b~"], [0, 0, "altar"], [.2, 1.4, "skulls"], [-1.6, .8, "bones"], [1.8, -1.4, "sandrock_b"]]},
	"dead": {"r": 5.4, "g": [[0, 0, 4.2, 3]], "p": [[-1.0, -1.0, "skeleton"], [1.6, -1.6, "swords"], [-2.6, 1.0, "shields"], [.6, 1.2, "corpse"], [2.8, .8, "skeleton"], [-.8, 2.8, "swords"], [-3.2, -2.0, "wheel"], [3.0, -3.0, "spikes"], [1.8, 3.0, "crow"], [-1.8, -3.2, "bonepile"]]},
	"palms": {"r": 7.4, "g": [[0, 0, 6.6, 1], [0, 0, 4.2, 7]], "p": [[-4.6, -3.0, "palm_a"], [-2.4, -5.0, "palm_b"], [4.4, -3.4, "palm_a~"], [5.4, .6, "palm_b~"], [-5.4, 1.6, "palm_b"], [2.6, 5.0, "palm_a"], [-3.0, 4.6, "sandrock_b"], [1.0, -5.0, "reedbed"], [-4.8, -.4, "reedbed"], [4.4, 2.8, "reedbed"], [-.6, 5.2, "amphora"], [5.6, -1.6, "dryshrub"]]},
	"wormpit": {"r": 5.8, "g": [[0, 0, 4.6, 3]], "p": [[-2.0, -2.0, "wormhole"], [2.4, -1.2, "wormhole~"], [-.4, 2.0, "wormhole"], [3.2, 2.0, "eggs"], [-3.6, .8, "eggs~"], [.4, -3.8, "ribs"], [2.2, 3.6, "bones"], [-3.0, 3.4, "bonepile"]]},
	"street": {"r": 7.4, "g": [[0, 0, 6.2, 5]], "p": [[-3.4, -3.6, "house_b"], [3.4, -4.0, "ruinwall"], [-5.2, 2.4, "ruinwall~"], [4.6, .8, "house_c"], [-1.0, .8, "jars"], [.8, 2.4, "corpse"], [-2.0, 4.2, "caravan"], [2.4, 4.8, "pillar_b"], [1.4, -1.4, "skeleton"], [-.6, -4.8, "amphora"]]},
	"court": {"r": 7.0, "g": [[0, 0, 6.0, 5], [0, 0, 2.6, 6]], "p": [[0, 0, "altar"], [-4.4, -4.4, "pillar_a"], [0, -5.0, "arch"], [4.4, -4.4, "pillar_a"], [-4.4, 4.4, "pillar_b"], [4.4, 4.4, "pillar_a"], [-4.8, 0, "statue~"], [4.8, 0, "pillar_b"], [1.6, 1.4, "skeleton"], [-1.8, 1.8, "bones"], [2.2, -1.8, "skulls"]]},
	"tower2": {"r": 5.6, "g": [[0, 0, 4.4, 5]], "p": [[-.6, -1.4, "minaret~"], [3.2, -2.2, "ruinwall"], [-3.4, 1.8, "sandrock_b"], [1.8, 1.4, "bonepile"], [-.6, 2.6, "skeleton"], [3.4, 1.8, "crate"], [3.8, 2.8, "barrel"]]},
	"serpents": {"r": 6.0, "g": [[0, 0, 5.0, 5]], "p": [[-3.6, -3.6, "snakepole"], [0, -4.2, "snakestat"], [3.6, -3.6, "snakepole~"], [-4.2, 0, "snakestat~"], [4.0, .4, "snakepole"], [0, 0, "altar"], [1.2, 1.6, "skulls"], [-1.6, 1.8, "wrapped"], [-3.0, 3.6, "snakepole"], [2.8, 3.4, "bones"]]},
	"d_king": {"r": 8.6, "door": [0, 3.2], "g": [[0, 1.6, 6.6, 5], [0, 6.0, 2.2, 4]], "p": [[0, -.6, "g_king~"], [-4.6, 3.4, "torch"], [4.6, 3.8, "torch"], [-5.6, -2.4, "sandrock_a"], [5.8, -2.6, "sandrock_a~"], [5.4, 1.2, "jarpile"], [-4.4, 5.4, "bones"], [3.6, 6.2, "amphora"], [-6.2, .8, "pillar_b"]]},
	"thirst": {"r": 6.2, "g": [[0, 0, 5.0, 5]], "p": [[0, -2.8, "mouthstat"], [0, .8, "basin"], [-3.4, .4, "jarpile"], [3.4, .2, "amphora"], [-2.0, 3.2, "skeleton"], [1.8, 3.4, "corpse"], [3.8, -2.6, "pillar_b"], [-3.8, -2.6, "pillar_b~"], [.2, 4.6, "bones"]]},
	"diggers": {"r": 5.8, "g": [[0, 0, 4.6, 3]], "p": [[-1.6, -2.4, "nomadtent"], [2.4, -1.8, "caravan"], [-3.4, .8, "jars"], [.4, .6, "campfire"], [2.6, 1.6, "corpse"], [-1.4, 2.8, "skeleton"], [1.4, 3.4, "sacks"], [-3.8, -1.6, "crate"]]},
	"d_tomb": {"r": 6.4, "door": [0, 2.6], "g": [[0, 2.4, 3.6, 5], [0, 5.0, 1.8, 4]], "p": [[0, -.2, "g_tomb"], [-3.4, 1.4, "torch"], [3.4, 2.0, "torch"], [-3.6, -2.4, "sandrock_a"], [3.6, -2.4, "sandrock_a~"], [2.4, 4.2, "skeleton"], [-2.4, 4.0, "jars"], [-4.4, 3.0, "wrapped"], [4.6, 3.6, "bones"]]},
	"d_hall": {"r": 7.6, "door": [0, 3.0], "g": [[0, 2.6, 4.6, 5], [0, 5.8, 2.0, 4]], "p": [[0, -.4, "g_hall"], [-4.0, 2.2, "torch"], [4.2, 2.6, "torch"], [-4.6, -3.0, "pillar_b"], [4.8, -3.0, "pillar_b"], [-3.4, 5.0, "needle"], [5.4, 4.8, "needle~"], [1.6, 4.6, "corpse"], [-1.8, 5.4, "skulls"], [5.6, .2, "wrapped"]]},
	"d_worm": {"r": 6.6, "door": [0, 2.4], "g": [[0, 1.4, 4.8, 3]], "p": [[0, -.4, "g_worm"], [-3.2, 1.6, "eggs"], [3.0, 2.0, "eggs~"], [-3.4, -2.2, "sandrock_a"], [3.4, -2.6, "sandrock_a~"], [2.2, 4.0, "bonepile"], [-2.2, 4.4, "ribs"], [4.8, .4, "wormhole"], [-.6, 5.4, "corpse"]]},
	"d_cellar": {"r": 6.0, "door": [0, 1.8], "g": [[0, .6, 4.8, 5]], "p": [[0, -.2, "g_cellar"], [-3.0, -3.0, "ruinwall"], [2.4, -3.4, "ruinwall"], [-4.2, .4, "ruinwall~"], [3.6, .4, "pillar_b"], [-2.6, 2.6, "jars"], [2.4, 1.4, "torch"], [-2.2, .4, "torch"], [1.8, 3.6, "skeleton"], [4.0, 3.4, "sandrock_b"]]},
	"d_snake": {"r": 8.0, "door": [2.6, 2.6], "g": [[2.0, 2.0, 5.4, 5], [5.0, 5.0, 2.0, 4]], "p": [[0, 0, "g_snake"], [4.6, -.6, "snakestat~"], [-.6, 4.6, "snakestat"], [5.8, 1.6, "torch"], [1.6, 5.8, "torch"], [-3.6, 2.4, "snakepole"], [2.4, -3.6, "snakepole~"], [4.6, 5.8, "skulls"], [6.6, 3.8, "wrapped"], [3.4, 6.8, "bones"]]}}

## 모래항구 사하르: 분수 F(정수 칸)를 가운데로 ±24칸. 위쪽 꼭지 = 궁, 위 두 변 = 성벽과 집, 오른쪽 아래 = 성문(사막), 왼쪽 아래 = 부두와 바다
const R := 24
const ITEMS := [[0, 0, "fountain"], [-16.6, -16.6, "palace"], [-13.6, -18.6, "torch"], [-18.6, -13.6, "torch"], [-10.4, -15.0, "palm_a"], [-15.0, -10.4, "palm_a~"],
	# 북쪽 집 줄(왼쪽 아래를 봄)
	[-5.6, -19.2, "house_b"], [1.4, -19.2, "house_a"], [8.2, -19.4, "house_c"], [15.6, -19.2, "house_a"], [-1.8, -19.8, "palm_b"], [5.0, -20.6, "palm_a"], [11.6, -19.6, "amphora"], [11.7, -18.5, "jars"], [18.8, -17.4, "crate"], [18.9, -18.5, "crate"], [19.0, -16.3, "barrel"], [-8.7, -17.6, "amphora"], [6.0, -17.6, "rugs"], [20.4, -20.4, "palm_b~"],
	# 서쪽 집 줄(오른쪽 아래를 봄)
	[-19.2, -5.6, "house_b~"], [-19.4, 1.2, "house_c~"], [-19.2, 8.0, "house_a~"], [-19.2, 15.4, "house_b~"], [-19.8, -1.8, "palm_b~"], [-18.0, 4.0, "jars"], [-20.6, 11.8, "palm_a"], [-17.6, 11.8, "amphora"], [-20.0, 19.4, "palm_b"],
	# 찻집과 장터
	[10.6, -9.6, "teahouse"], [13.8, -11.4, "palm_a"], [7.4, -11.6, "rugs~"], [13.8, -7.4, "amphora"], [14.0, -8.5, "amphora"], [-10.4, 1.6, "stall_a~"], [-10.4, 6.0, "stall_b~"], [-10.6, 3.9, "sacks"], [-10.6, 8.2, "crate"], [-11.6, -1.2, "palm_b"], [-9.0, 8.6, "amphora"],
	# 유리 가마와 염색집
	[11.0, 8.4, "glasskiln"], [13.4, 7.2, "firewood"], [13.6, 9.6, "crate"], [8.8, 6.8, "amphora"], [-13.0, 14.0, "dyevats~"], [-15.4, 17.4, "clothline~"], [-12.6, 17.6, "clothline~"], [-15.6, 12.4, "amphora"],
	# 성문 안쪽 짐마당
	[18.0, 6.6, "caravan"], [20.6, 8.8, "crate"], [20.6, 9.9, "sacks"], [16.6, 11.4, "caravan~"], [19.4, 12.4, "barrel"], [20.4, 12.0, "barrel"], [20.6, -7.4, "jars"], [19.4, -8.6, "bowrack~"], [20.4, -13.2, "palm_a~"], [21.4, 4.4, "torch"], [21.4, -3.4, "torch"], [20.8, 17.0, "palm_a"],
	# 부두 앞 집 둘과 성문 길가 가판
	[-5.6, 14.6, "house_b~"], [-7.6, 11.4, "palm_b~"], [-3.0, 17.6, "jars"], [5.8, 14.8, "house_a"], [9.2, 16.4, "amphora"], [3.0, 17.9, "crate"], [9.0, 13.0, "palm_b"], [15.4, -3.8, "stall_a"], [18.0, -3.6, "sacks"], [13.0, -3.4, "rugs"], [2.6, -9.6, "stall_b"], [-.4, -9.4, "jars"], [5.2, -9.8, "amphora"], [-7.0, -10.4, "crate"], [15.4, 16.2, "house_c"], [18.6, 15.4, "amphora"], [12.8, 17.2, "barrel"],
	# 광장 야자와 부두 짐
	[6.4, -5.6, "palm_b"], [-6.2, 6.4, "palm_a"], [8.6, 4.2, "palm_a~"], [-6.4, -4.8, "palm_b~"], [13.6, 21.2, "crane"], [16.4, 21.6, "crate"], [17.5, 21.6, "crate"], [16.9, 20.4, "crate"], [18.8, 21.4, "barrel"], [4.4, 21.6, "nets"], [2.8, 21.4, "barrel"], [-4.6, 21.4, "nets~"], [-5.8, 20.8, "sacks"], [1.6, 20.6, "torch"], [11.2, 21.8, "torch"], [-10.4, 19.2, "g_sewer"]]
const NPC := {"palace": Vector2(-12, -12), "magic": Vector2(8.2, -15.6), "dye": Vector2(-10.9, 13.6), "smith": Vector2(10.6, 10.9), "potion": Vector2(-8.2, 2.0), "gambler": Vector2(9.6, -6.2), "captain": Vector2(20.4, -5.4), "water": Vector2(3.6, -2.4),
	"ferry": Vector2(6.0, 21.2), "caravan": Vector2(17.6, 9.2), "elder": Vector2(-3.2, 3.6), "stash": Vector2(5.4, 1.4), "wp": Vector2(-5.5, -.5), "fire": Vector2(0, 0), "portal": Vector2(1.5, 6.5), "start": Vector2(3.6, 4.6), "sewer": Vector2(-9.5, 21.4)}
const FACE := {"smith": Vector2(-.2, 1), "magic": Vector2(-.3, 1), "potion": Vector2(1, .1), "gambler": Vector2(-.3, 1), "captain": Vector2(-1, .3), "caravan": Vector2(-.4, 1), "dye": Vector2(1, .2), "water": Vector2(1, .6), "ferry": Vector2(-.2, -1), "elder": Vector2(.4, 1)}

static func port(m, o, F: Vector2) -> Dictionary:
	var g = o.g; var fx := int(F.x); var fy := int(F.y)
	for y in range(-R - 1, R + 1):
		for x in range(-R - 1, R + 1):
			var k := Vector2i(fx + x, fy + y); m.clr[k] = true; o.zone[k.y * o.W + k.x] = 40
			if x <= -R or y <= -R or x >= R or y >= R: g.s(k.x, k.y, 0); m.pxb[k] = true
			else: g.s(k.x, k.y, 1)
	# 바다: 부두 아래로 화면 끝까지. 마을 양옆은 굽은 바닷가
	var sea := []
	for x in range(0, o.W):
		var dx := maxf(0, absf(x - fx) - R); var c := fy + R + 1 + int(dx * (.55 if x > fx else .12) + sin(x * .23) * minf(2.0, dx * .3))
		if c >= o.H: continue
		sea.append([x, c]); for y in range(c, o.H): var k := Vector2i(x, y); g.s(x, y, 0); m.pxb[k] = true; m.clr[k] = true
	# 성벽: 위 두 변은 안쪽 면이, 오른쪽 아래 변은 바깥 면이 보임
	var st := 42.0 / 25.6; var n := int(R * 2 / st)
	for i in n + 1:
		var c := -R + (i + .5) * (R * 2.0 / (n + 1)); var nm := "cw%d" % (i % 3)
		m.put(F.x + c, F.y - R, nm, false); m.put(F.x - R, F.y + c, nm + "~", false)
	for sd in [-1.0, 1.0]:                         # 성문 양옆에서 모서리까지 빈틈 없이
		var a0: float = .5 + sd * (186.0 / 51.2 + st / 2 - .1); var ln := absf(sd * R - a0); var cn := int(ceilf(ln / (st - .02)))
		for i in cn: m.put(F.x + R, F.y + a0 + sd * i * ln / cn, "cw%d~" % (i % 3), false)
	var at := .5 - 186.0 / 51.2
	for i in 5: var w: float = [36, 36, 42, 36, 36][i] / 25.6; m.put(F.x + R, F.y + at + w / 2, "cg%d~" % i, false); at += w
	for q in [[-R, -R], [R, -R], [-R, R], [R, R]]: m.put(F.x + q[0], F.y + q[1], "walltower", false)
	for y in range(-1, 2):                         # 성문 세 칸
		for x in range(R - 1, R + 7): var k := Vector2i(fx + x, fy + y); g.s(k.x, k.y, 1); m.pxb.erase(k); m.clr[k] = true
	for x in range(-22, 23, 4): m.put(F.x + x, F.y + R + .2, "quay", false)
	# 나루 둘: 걸어 들어갈 수 있음
	m.put(F.x + 8, F.y + 29.5, "pier", false); m.put(F.x - 1.5, F.y + 27.5, "pier_s", false)
	for q in [[7, 8, 33], [-2, -1, 29]]:
		for y in range(R, q[2] + 1): for x in range(q[0], q[1] + 1): var k := Vector2i(fx + x, fy + y); g.s(k.x, k.y, 1); m.pxb.erase(k)
	for q in [[3.4, 32.0, "ship~"], [15.4, 33.0, "ship~"], [-4.6, 28.0, "boat~"], [-13.0, 29.0, "boat"], [-17.0, 27.6, "raft"]]: m.put(F.x + q[0], F.y + q[1], q[2], false)
	for q in ITEMS: m.put(F.x + q[0], F.y + q[1], q[2])
	for q in [[26.6, -2.4, "torch"], [26.6, 3.4, "torch"], [27.4, -5.0, "palm_a"], [28.0, 6.0, "palm_b"], [29.6, -7.0, "nomadtent"], [31.0, 6.6, "rugs"]]: m.put(F.x + q[0], F.y + q[1], q[2])
	# 바닥: 분수 둘레 무늬돌, 궁·성문·부두·장터로 가는 돌길, 나머지는 다져진 모래
	for q in [[0, 0, -12, -12, 2.0], [4, .5, 27, .5, 1.6], [-4, 0, -14, 0, 1.4], [0, 4, 0, 22, 1.4], [-14, -14, 20, -14.4, 1.3], [-14.4, -14, -14.6, 18, 1.3], [-20, 22, 21, 22, 1.7], [8, -14, 9.6, -4, 1.0], [9.6, -4, 9.6, 1, 1.0], [10.6, 1, 10.6, 11.5, 1.0], [-8, 0, -7.6, 9, 1.3], [17.4, 1, 17.6, 10, 1.4]]:
		var a := Vector2(q[0], q[1]); var b := Vector2(q[2], q[3]); var cnt := int(a.distance_to(b))
		for i in cnt + 1: var p := a.lerp(b, float(i) / maxi(1, cnt)); m.yards.append([F.x + p.x, F.y + p.y, q[4], 5])
	m.yards.append_array([[F.x, F.y, 7.4, 5], [F.x, F.y, 5.2, 6], [F.x + 11, F.y + 10, 3.2, 4], [F.x - 13, F.y + 14, 3.4, 3], [F.x + 18, F.y + 8.6, 3.6, 4]])
	m.used.append([F.x, F.y, R * 1.45])
	var out := {"sea": sea}
	for k in NPC: out[k] = F + NPC[k]
	out.town_wp = out.wp; g.s(int(out.sewer.x), int(out.sewer.y), 1)
	return out
