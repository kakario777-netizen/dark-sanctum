extends RefCounted
## 3막: 장면표(SC)와 젖은 나루(harbor). 형식은 pxsand.gd 와 같음. 층: 1 얼룩 3 진흙 4 길 5 돌 6 널판 7 물
const SC := {
	"sotden": {"r": 6.2, "g": [[0, 0, 5.2, 4]], "p": [[-3.2, -2.6, "dollhut"], [3.2, -2.6, "dollhut~"], [-4.2, .6, "tikipole"], [4.2, .6, "tikipole~"], [-2.2, 1.8, "dollspikes"], [2.4, 1.8, "dollspikes"], [-2.6, 3.4, "dollpot"], [1.6, 3.8, "bones"], [3.4, 3.2, "skulls"], [0, -4.0, "ribs"]]},
	"grove_a": {"r": 3.6, "g": [[0, 0, 3.4, 2]], "p": [[-1.4, -1.6, "banyan"], [1.8, -.6, "jtree_a"], [-1.0, 1.4, "jroots"], [.8, 1.8, "bigleaf"], [2.6, 1.4, "jfern"], [-2.8, .6, "orchid"]]},
	"grove_b": {"r": 3.6, "g": [[0, 0, 3.4, 2]], "p": [[0, -1.6, "jtree_b"], [-2.0, .2, "bamboo"], [1.8, .4, "bamboo~"], [-.2, 1.2, "jbush"], [2.4, 2.2, "jfern"], [-1.6, 2.4, "shroom"]]},
	"grove_c": {"r": 4.2, "g": [[0, 0, 3.8, 2]], "p": [[-1.6, -1.8, "jtree_a~"], [1.6, -2.0, "banyan~"], [0, .8, "jlog"], [-2.8, 1.2, "mossrock_b"], [2.6, 1.0, "bigleaf~"], [.2, 2.6, "jfern"]]},
	"grove_d": {"r": 3.8, "g": [[0, 0, 3.4, 2]], "p": [[-1.2, -1.4, "mangrove_b"], [1.6, -.8, "mangrove_b~"], [-1.6, 1.4, "reedbed"], [.6, 1.6, "jroots"], [2.4, 1.6, "reeds"]]},
	"webs3": {"r": 5.8, "g": [[0, 0, 4.4, 1]], "p": [[-1.6, -2.6, "webtree2"], [2.6, -2.2, "webtree2~"], [-3.4, .4, "webegg"], [1.4, .8, "cocoon"], [-1.0, 2.2, "webegg~"], [3.2, 1.8, "cocoon~"], [.6, 3.2, "bones"], [-2.6, 3.4, "skeleton"]]},
	"glade3": {"r": 6.0, "g": [[0, 0, 4.8, 1]], "p": [[0, -2.8, "banyan"], [-3.4, -.6, "bigleaf"], [3.2, -1.2, "pitcher"], [-1.8, 1.4, "orchid"], [2.2, 1.4, "jfern"], [.4, 2.8, "shroom"], [-3.4, 2.8, "mossrock_b"], [3.6, 2.8, "orchid~"], [-.4, .6, "jroots"]]},
	"pitchers": {"r": 5.0, "g": [[0, 0, 3.8, 3]], "p": [[-1.8, -1.8, "pitcher"], [1.4, -2.2, "pitcher~"], [2.8, .4, "pitcher"], [-2.8, .8, "bigleaf"], [0, .4, "corpse"], [-.8, 2.4, "bones"], [1.8, 2.6, "orchid"]]},
	"wreck3": {"r": 5.8, "g": [[0, 0, 4.6, 3]], "p": [[-1.6, -2.0, "sunkenboat"], [2.4, -1.6, "plankheap"], [-3.2, .8, "crate"], [.4, .8, "corpse"], [2.8, 1.4, "barrel"], [-1.2, 2.6, "sacks"], [1.4, 3.0, "skeleton"], [-3.6, -2.4, "blindbanner"]]},
	"bogpool": {"r": 6.6, "g": [[0, 0, 5.8, 3], [0, 0, 3.8, 7]], "p": [[-3.8, -3.0, "mangrove_b"], [3.6, -3.4, "mangrove_b~"], [-.8, -.6, "lily"], [1.4, .8, "lily~"], [4.6, .4, "reedbed"], [-4.6, 1.0, "reedbed~"], [-2.4, 4.2, "reeds"], [2.6, 4.2, "jroots"], [.2, -4.6, "reedbed"], [4.0, 3.0, "jfern"]]},
	"frogbog": {"r": 6.0, "g": [[0, 0, 5.0, 3], [1.6, 1.4, 2.2, 7]], "p": [[-1.4, -2.0, "bogbones"], [2.6, -2.6, "mossrock"], [-3.6, .6, "eggs"], [-2.2, 2.4, "corpse"], [1.6, 1.4, "lily"], [4.0, 1.4, "reedbed"], [.2, 4.2, "reeds~"], [-.2, .4, "skulls"]]},
	"rotten": {"r": 6.4, "g": [[0, 0, 5.2, 3], [0, 0, 2.8, 6]], "p": [[-1.4, -2.0, "rottenhut"], [2.8, -1.6, "plankheap"], [-3.8, 1.2, "fishrack~"], [1.4, 1.2, "barrel"], [2.4, 1.8, "crate"], [-1.0, 2.0, "corpse"], [.4, 3.4, "skeleton"], [3.8, 1.0, "blindbanner"]]},
	"dollcamp": {"r": 6.4, "g": [[0, 0, 5.2, 4]], "p": [[0, .2, "dollpot"], [-3.0, -2.6, "dollhut"], [.2, -3.8, "dollhut~"], [3.2, -2.4, "dollhut"], [-4.0, .8, "tikipole"], [3.8, .8, "tikipole~"], [-2.2, 2.8, "dollspikes"], [1.8, 3.0, "dollspikes"], [-.4, 2.0, "skulls"], [1.8, .8, "bones"], [0, 4.0, "ribs"]]},
	"totems": {"r": 5.0, "g": [[0, 0, 4.0, 4]], "p": [[-2.6, -2.0, "tikipole"], [0, -3.0, "tikipole~"], [2.6, -2.0, "tikipole"], [0, .2, "altar"], [-1.6, 1.4, "dollspikes"], [1.8, 1.4, "dollspikes"], [.2, 2.2, "bonepile"], [-3.2, 1.0, "skulls"]]},
	"head3": {"r": 6.0, "g": [[0, 0, 4.8, 5]], "p": [[-.2, -1.6, "stonehead"], [3.4, -2.4, "wetpillar"], [-3.6, -1.6, "wetpillar~"], [3.8, 1.4, "wetpillar"], [1.6, 1.4, "pray~"], [-1.8, 1.6, "pray"], [0, 3.4, "bones"], [-3.6, 2.6, "jfern"], [2.8, 3.4, "orchid"]]},
	"prayers": {"r": 5.8, "g": [[0, 0, 4.6, 5]], "p": [[0, -2.8, "offerbowl"], [-2.6, -.8, "pray"], [2.6, -.8, "pray~"], [-1.4, 1.4, "pray"], [1.6, 1.4, "pray~"], [-3.8, -2.8, "blindbanner"], [3.8, -2.8, "blindbanner~"], [0, 3.0, "corpse"], [-3.4, 2.4, "candles"], [3.4, 2.6, "skulls"]]},
	"drowned": {"r": 7.0, "g": [[0, 0, 5.8, 5], [2.4, 2.0, 2.4, 7]], "p": [[-3.0, -3.2, "rottenhut"], [3.0, -3.6, "stilthut_c"], [-5.0, 1.8, "wetruin~"], [2.4, 2.0, "boat"], [-1.0, .6, "plankheap"], [-2.0, 3.6, "corpse"], [.2, -1.4, "crate"], [5.0, -.6, "lampost"], [-.6, 4.8, "skeleton"]]},
	"bazaar": {"r": 6.8, "g": [[0, 0, 5.8, 6]], "p": [[-2.8, -3.0, "raincanopy"], [2.8, -3.2, "stilthut_c"], [-4.2, 1.4, "fishrack~"], [3.6, .6, "birdcages"], [0, .6, "barrel"], [1.0, 1.2, "crate"], [-1.6, 2.8, "corpse"], [2.2, 3.4, "sacks"], [-.4, 4.4, "skeleton"], [4.8, 2.8, "blindbanner"]]},
	"stupas": {"r": 6.0, "g": [[0, 0, 4.8, 5]], "p": [[-1.8, -1.8, "stupa"], [2.8, -2.2, "wetpillar"], [2.6, 1.4, "pray~"], [-3.6, 1.6, "wetpillar~"], [.2, 1.8, "offerbowl"], [-1.4, 3.2, "bones"], [3.2, 3.4, "jfern"]]},
	"gallows3": {"r": 5.2, "g": [[0, 0, 4.0, 3]], "p": [[-1.2, -1.6, "gibbet"], [2.2, -1.4, "cage"], [-2.8, 1.2, "blindbanner"], [.6, 1.0, "corpse"], [2.4, 1.6, "skulls"], [-.8, 2.6, "crow"], [1.4, 3.0, "bones"]]},
	"d_web": {"r": 6.6, "door": [0, 2.4], "g": [[0, 2.0, 4.6, 1], [0, 5.0, 1.8, 4]], "p": [[0, -.4, "g_webcave"], [-3.6, -2.4, "webtree2"], [3.8, -2.4, "webtree2~"], [-3.0, 2.4, "webegg"], [3.0, 2.4, "webegg~"], [-2.0, 4.6, "cocoon"], [2.4, 4.8, "skeleton"], [4.6, .8, "mossrock"]]},
	"d_queen3": {"r": 7.4, "door": [0, 2.4], "g": [[0, 1.6, 5.6, 1], [0, 5.4, 1.8, 4]], "p": [[0, -.4, "g_webcave"], [-4.0, -1.6, "webtree2"], [4.0, -1.8, "webtree2~"], [-.4, -4.6, "webtree2"], [-3.6, 2.6, "webegg"], [3.4, 2.2, "webegg~"], [-4.8, 1.0, "cocoon"], [4.8, 1.0, "cocoon~"], [-2.0, 4.8, "corpse"], [2.2, 5.0, "ribs"], [.4, 6.4, "skulls"]]},
	"d_bog": {"r": 6.0, "door": [0, 1.8], "g": [[0, 0, 5.0, 3]], "p": [[0, -.4, "g_boghole"], [-3.4, -2.4, "mangrove_b"], [3.4, -2.6, "mangrove_b~"], [-2.6, 1.2, "torch"], [2.6, 1.4, "torch"], [-1.8, 3.6, "skeleton"], [2.2, 3.8, "reeds"], [4.4, .6, "jroots"]]},
	"d_doll": {"r": 6.6, "door": [0, 2.4], "g": [[0, 1.8, 4.6, 4]], "p": [[0, -.6, "g_dollden"], [-3.0, 1.8, "dollspikes"], [3.0, 1.8, "dollspikes"], [-4.2, -1.0, "tikipole"], [4.2, -1.0, "tikipole~"], [-2.4, 4.2, "skulls"], [2.2, 4.4, "bones"], [4.0, 3.2, "dollhut"]]},
	"d_drain": {"r": 6.0, "door": [0, 2.2], "g": [[0, 1.0, 4.8, 5]], "p": [[0, -.6, "g_drain"], [-3.4, -1.6, "wetruin"], [3.6, -2.0, "wetruin"], [-2.8, 1.8, "torch"], [2.8, 2.0, "torch"], [-1.6, 4.0, "corpse"], [2.0, 4.0, "barrel"]]},
	"d_temple": {"r": 6.8, "door": [0, 3.0], "g": [[0, 1.6, 5.2, 5], [0, 5.2, 2.0, 4]], "p": [[0, -.8, "g_temple"], [-4.0, 1.4, "wetpillar"], [4.0, 1.4, "wetpillar~"], [-2.6, 4.0, "pray"], [2.8, 4.0, "pray~"], [-4.4, -2.0, "blindbanner"], [4.6, -2.0, "blindbanner~"], [1.0, 6.0, "bones"]]},
	"d_shrine": {"r": 10.0, "door": [0, -1.0], "g": [[0, 3.0, 8.0, 5], [0, 9.0, 2.6, 4]], "p": [[0, -2.2, "g_shrine"], [-3.4, -5.0, "stupa"], [0, -5.4, "stupa"], [3.4, -5.0, "stupa"], [-6.4, -3.6, "banyan"], [6.6, -3.8, "jtree_a"], [-1.8, -7.8, "banyan"], [2.4, -8.0, "jtree_b"], [-4.6, 3.6, "offerbowl"], [4.6, 3.6, "offerbowl"], [-3.4, 6.4, "pray"], [3.6, 6.4, "pray~"], [-5.8, 6.0, "pray"], [6.0, 6.0, "pray~"], [-6.6, 1.0, "blindbanner"], [6.8, 1.0, "blindbanner~"], [-1.8, 8.4, "corpse"], [2.0, 8.8, "skulls"]]}}

## 젖은 나루: 등불나무 F(정수 칸)를 가운데로 ±22칸. 위 두 변 = 대나무 울타리와 집, 오른쪽 아래 = 정문(밀림), 왼쪽 아래 = 나루와 바다
const R := 22
const ITEMS := [[0, 0, "lanterntree"],
	[-9.6, -16.8, "stilthut_b"], [-2.0, -17.0, "stilthut_a"], [6.0, -16.8, "stilthut_b"], [14.0, -17.2, "stilthut_a"], [-5.8, -18.0, "jpalm"], [2.0, -18.4, "bigleaf"], [10.2, -18.2, "bamboo"], [18.6, -18.2, "banyan"], [-15.4, -17.6, "jtree_a"], [-15.6, -14.0, "jfern"],
	[-16.8, -9.0, "stilthut_a~"], [-17.0, -1.0, "stilthut_b~"], [-17.0, 7.0, "stilthut_a~"], [-18.4, -5.0, "bamboo~"], [-18.2, 3.2, "jpalm~"], [-18.0, 11.6, "bigleaf"], [-18.6, -13.4, "jtree_b"],
	[9.4, -9.0, "herbtable"], [12.6, -10.4, "raincanopy"], [15.4, -7.4, "bigleaf"], [6.6, -10.6, "barrel"], [7.4, -11.4, "sacks"],
	[-9.8, 2.7, "birdcages"], [-10.0, 5.6, "stilthut_c~"], [-9.6, -2.0, "cratejungle"], [-11.8, 2.4, "barrel"],
	[10.6, 8.0, "anchorforge"], [13.6, 6.8, "firewood"], [13.6, 9.6, "crate"], [8.0, 6.6, "barrel"], [14.0, 13.0, "stilthut_c"], [10.2, 14.4, "cratejungle"], [17.8, 12.2, "jbush"], [18.4, 7.4, "jpalm"], [18.2, 16.8, "bigleaf"],
	[18.6, -6.8, "crate"], [18.8, -8.0, "barrel"], [18.4, -11.6, "jtree_b~"], [19.4, 4.4, "lampost"], [19.4, -3.4, "lampost"],
	[-15.6, 15.6, "lighthouse"], [-6.0, 12.6, "raincanopy"], [-3.0, 14.0, "sacks"], [-9.0, 15.0, "fishrack"], [3.4, 16.4, "fishrack"], [6.6, 15.4, "fishrack~"], [4.6, 18.4, "barrel"], [-5.6, 18.8, "cratejungle"], [12.4, 18.6, "crate"], [13.4, 18.6, "crate"], [-1.4, 11.0, "lampost"], [9.4, 18.8, "lampost"], [-10.4, 18.6, "lampost"],
	[5.8, -5.8, "lampost"], [-6.0, -6.0, "lampost"], [-6.0, 6.0, "lampost"], [7.6, 3.0, "bench"], [-4.2, -11.4, "jbush"], [2.6, -11.2, "orchid"], [11.6, -14.8, "jbush"], [-11.4, -4.8, "orchid"], [-15.0, 3.2, "jbush"], [-11.4, 9.8, "jfern"], [16.4, 1.8, "jfern"], [17.6, -13.4, "jfern"]]
const NPC := {"potion": Vector2(9.0, -6.6), "gambler": Vector2(-7.6, 1.4), "smith": Vector2(10.4, 10.8), "captain": Vector2(16.6, -3.0), "magic": Vector2(-12.4, 13.4), "chief": Vector2(3.8, -3.4), "netgran": Vector2(2.4, 18.0), "ferry": Vector2(7.2, 20.2), "elder": Vector2(-3.8, 3.2),
	"stash": Vector2(4.8, 3.2), "wp": Vector2(-5.5, -2.5), "fire": Vector2(0, 0), "portal": Vector2(1.5, 7.5), "start": Vector2(3.4, 5.4)}
const FACE := {"potion": Vector2(-.3, 1), "gambler": Vector2(1, .2), "smith": Vector2(-.2, 1), "captain": Vector2(-1, .3), "magic": Vector2(1, .2), "chief": Vector2(1, .8), "netgran": Vector2(-.2, -1), "ferry": Vector2(-.2, -1), "elder": Vector2(.4, 1)}

static func harbor(m, o, F: Vector2) -> Dictionary:
	var g = o.g; var fx := int(F.x); var fy := int(F.y)
	for y in range(-R - 1, R + 1):
		for x in range(-R - 1, R + 1):
			var k := Vector2i(fx + x, fy + y); m.clr[k] = true; o.zone[k.y * o.W + k.x] = 75
			if x <= -R or y <= -R or x >= R or y >= R: g.s(k.x, k.y, 0); m.pxb[k] = true
			else: g.s(k.x, k.y, 1)
	var sea := []
	for x in range(0, o.W):
		var dx := maxf(0, absf(x - fx) - R); var c := fy + R + 1 + int(dx * (.6 if x > fx else .1) + sin(x * .21) * minf(2.4, dx * .3))
		if c >= o.H: continue
		sea.append([x, c]); for y in range(c, o.H): var k := Vector2i(x, y); g.s(x, y, 0); m.pxb[k] = true; m.clr[k] = true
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
	m.put(F.x + 8, F.y + R + 5.5, "pier", false); m.put(F.x - 2.5, F.y + R + 3.5, "pier_s", false); m.put(F.x - 11.5, F.y + R + 3.5, "pier_s", false)
	for q in [[7, 8, R + 9], [-3, -2, R + 5], [-12, -11, R + 5]]:
		for y in range(R, q[2] + 1): for x in range(q[0], q[1] + 1): var k := Vector2i(fx + x, fy + y); g.s(k.x, k.y, 1); m.pxb.erase(k)
	for q in [[3.2, R + 8.0, "junk~"], [15.6, R + 9.0, "junk~"], [-5.4, R + 4.6, "boat~"], [-8.6, R + 6.4, "boat"], [-14.6, R + 5.0, "sunkenboat~"], [-18.0, R + 3.4, "lily"], [12.0, R + 3.0, "lily~"]]: m.put(F.x + q[0], F.y + q[1], q[2], false)
	for q in ITEMS: m.put(F.x + q[0], F.y + q[1], q[2])
	for q in [[24.6, -2.6, "torch"], [24.6, 3.6, "torch"], [25.6, -5.4, "banyan"], [26.6, 6.4, "jtree_a"], [28.0, -4.4, "bigleaf"], [28.6, 5.0, "tikipole"]]: m.put(F.x + q[0], F.y + q[1], q[2])
	# 바닥: 널판 길(등불나무 둘레·나루·정문·집 앞), 나머지는 이끼와 젖은 흙
	for q in [[9.0, -3.0, 1, 0], [10.0, 3.4, 1, 0], [.5, -11, 2, 0], [.5, 7, 4, 0], [-13.4, -10.5, 6, 0], [7, .5, 5, 1], [-11, .5, 2, 1], [-10.5, -13.4, 7, 1], [-16, 20.4, 9, 1]]:      # 널판 길: [첫 판 가운데, 몇 장, 가로인지]
		for i in q[2]: m.put(F.x + q[0] + (i * 4 if q[3] else 0), F.y + q[1] + (0 if q[3] else i * 4), ("deckw" if q[1] == 20.4 else "deck") + ("~" if q[3] else ""), false)
	for q in [[4, .5, 26, .5, 1.3], [-4, .5, -13, .5, 1.3], [.5, 4, .5, 20, 1.3], [.5, -4, .5, -13, 1.3], [-13, -13.4, 17, -13.4, 1.3], [-13.4, -13, -13.4, 14, 1.3], [-20, 20.4, 19, 20.4, 1.9], [9, 0, 9.4, -7.0, 1.2], [10, .5, 10.4, 8, 1.2], [-8, 1, -7.8, 5, 1.1], [-12, 14, -10, 20, 1.2], [10, 12, 9, 20, 1.0]]:
		var a := Vector2(q[0], q[1]); var b := Vector2(q[2], q[3]); var cnt := int(a.distance_to(b))
		for i in cnt + 1: var p := a.lerp(b, float(i) / maxi(1, cnt)); m.yards.append([F.x + p.x, F.y + p.y, q[4], 4])
	m.yards.append_array([[F.x, F.y, 6.0, 5], [F.x + 10.6, F.y + 9.6, 3.4, 5], [F.x + 10, F.y - 8, 3.2, 4], [F.x - 15.6, F.y + 15.6, 4.2, 5]])
	m.used.append([F.x, F.y, R * 1.45])
	var out := {"sea": sea}
	for k in NPC: out[k] = F + NPC[k]
	out.town_wp = out.wp; return out
