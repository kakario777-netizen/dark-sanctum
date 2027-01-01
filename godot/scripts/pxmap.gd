extends RefCounted
## 도트 야외 배치: 첫 마을(town1.json)과 필드의 장면·담장·길가 볼거리.
## 결과: px {칸: [[그림, x, y], …]} · pxb {칸: true} 물건이 막은 칸 · clr {칸: true} 나무를 심지 않는 칸 · yards [[x, y, 반지름, 바닥]] (3 진흙 4 흙길 5 돌 6 재 7 물)

## 장면: [[x, y, 그림] …] 가운데가 (0,0). r = 비워 둘 반지름, g = 바닥. 그림은 왼쪽 아래(+y)를 보고, ~ 는 오른쪽 아래(+x)를 봄
const SC := {
	"ambush": {"r": 4.6, "g": [[0, 0, 4.2, 3]], "p": [[0, 0, "wreck"], [2.9, 1.9, "wheel"], [-2.8, 1.6, "crate"], [-1.9, 2.3, "barrel"], [.6, 2.4, "corpse"], [-3.4, -1.0, "sacks"], [2.0, -2.0, "swords"], [3.4, 0.4, "crow"], [1.8, 3.4, "bones"]]},
	"gibbet": {"r": 3.6, "g": [[0, .5, 2.6, 3]], "p": [[0, 0, "gibbet"], [1.3, .9, "skulls"], [-1.4, 1.5, "bones"], [1.7, -1.1, "crow~"], [-1.0, -1.6, "crow"], [.4, 2.3, "crow"], [-2.6, -2.4, "tree_hang"]]},
	"imps": {"r": 5.6, "g": [[0, 0, 4.8, 3], [0, 0, 1.6, 6]], "p": [[0, 0, "campfire"], [-4.0, .2, "hut~"], [.2, -4.0, "hut"], [-3.2, -3.2, "spikes"], [3.4, -2.2, "spikes"], [-2.0, 3.6, "spikes~"], [1.9, 1.3, "skulls"], [-1.2, 1.9, "bones"], [3.6, .9, "cage"], [-3.6, 2.6, "sacks"], [1.9, -1.6, "corpse"]]},
	"farm": {"r": 9.0, "g": [[-1, -3.4, 4.6, 6], [0, 4, 5.0, 3]], "p": [[-1, -4, "ruin"], [3.4, -3.6, "haystack"], [-5.2, -2.6, "well"], [-5.6, -.6, "barrel"], [2.4, -1.4, "wheel"], [-3.2, -.6, "crate"], [0, 4.0, "scarecrow"], [-1.6, 3.4, "crow"], [1.4, 5.2, "crow~"],
		[-3, 2, "wheat"], [-2, 2, "wheat~"], [-1, 2, "wheat"], [1, 2, "wheat~"], [2, 2, "wheat"], [3, 2, "wheat"], [-3, 3, "wheat~"], [-2, 3, "wheat"], [2, 3, "wheat~"], [3, 3, "wheat"], [-3, 4, "wheat"], [-2, 4, "wheat"], [2, 4, "wheat"], [3, 4, "wheat~"], [-3, 5, "wheat"], [-1, 5, "wheat~"], [0, 5.4, "wheat"], [3, 5, "wheat"], [-2, 6, "wheat~"], [-1, 6, "wheat"], [1, 6, "wheat"], [2, 6, "wheat"],
		[-3, 7.4, "rail"], [0, 7.4, "rail"], [3, 7.4, "rail"], [-4.7, 3.4, "rail~"], [-4.7, 6.2, "rail~"], [4.8, 3.4, "rail~"]]},
	"graves": {"r": 5.2, "g": [[0, 0, 4.4, 2]], "p": [[-2.4, -2.4, "grave_a"], [0, -2.4, "grave_b"], [2.4, -2.4, "grave_a"], [-2.4, 0, "grave_c"], [2.4, 0, "grave_b"], [-2.4, 2.4, "grave_a"], [0, 2.4, "grave_c"], [0, -.9, "coffin"], [3.0, 2.8, "dead_b"], [-4.3, -4.2, "dead_a"], [1.2, 1.2, "bones"], [-1.2, -1.2, "crow"], [-3.9, 3.9, "wall"], [.4, 3.9, "wall"], [4.2, -2, "wall~"]]},
	"ruins": {"r": 6.2, "g": [[0, 0, 4.2, 5]], "p": [[0, 3.0, "arch"], [-3.8, .8, "pillar_a"], [-3.8, -2.2, "pillar_b"], [3.8, .8, "pillar_b"], [3.8, -2.2, "pillar_a"], [0, -4.0, "statue"], [0, -1.6, "altar"], [-2.6, -4.2, "bush_b"], [2.4, 4.6, "rock_c"], [-1.3, .8, "skulls"], [5.0, 3.4, "rocks"]]},
	"battle": {"r": 5.2, "g": [[0, 0, 4.4, 3]], "p": [[0, 0, "banner"], [-2.2, -1.2, "swords"], [2.4, 1.4, "swords~"], [1.6, -1.8, "shields"], [-1.8, 1.8, "shields~"], [-3.4, .4, "skeleton"], [.8, 2.6, "skeleton~"], [3.2, -.8, "skeleton"], [0, -3.2, "corpse"], [1.2, .6, "crow"], [-1.0, -2.4, "crow~"], [-3.0, 3.2, "wheel"], [3.4, 3.0, "skulls"], [-.8, .9, "bones"]]},
	"lumber": {"r": 5.0, "g": [[0, 0, 3.8, 3]], "p": [[-2.6, -1.8, "stump"], [1.4, -2.8, "stump"], [3.0, .4, "stump~"], [-3.2, 1.8, "stump~"], [.2, 0, "log"], [.2, 1.3, "log"], [-1.0, -3.0, "firewood"], [-1.0, -3.9, "firewood"], [-.1, -3.4, "firewood"], [2.6, 2.6, "corpse"], [1.6, 3.4, "sacks"], [-2.0, 3.6, "camp_pot"]]},
	"swamp": {"r": 6.4, "g": [[0, 0, 5.4, 3], [0, 0, 3.8, 7], [2.2, -1.8, 2.4, 7]], "p": [[-4.2, -1.2, "willow"], [-3.0, 3.2, "reeds"], [-1.6, 3.9, "reeds~"], [.4, 4.0, "reeds"], [3.6, 2.2, "reeds"], [4.4, .8, "reeds~"], [-3.8, 1.6, "reeds"], [-1.2, -3.8, "reeds"], [4.6, -3.2, "log"], [2.6, 3.4, "fern"], [-4.8, 3.0, "shroom"], [1.4, 4.9, "skulls"], [4.9, 3.0, "rock_c"]]},
	"nest": {"r": 4.6, "g": [[0, 0, 3.8, 2]], "p": [[0, 0, "nest"], [-2.4, 1.0, "nest~"], [2.2, -1.6, "nest"], [-2.6, -2.2, "bramble"], [1.8, 2.4, "bramble~"], [3.4, .6, "bramble"], [.6, 1.6, "bones"], [-1.0, -1.6, "skeleton"], [-.4, 3.0, "skulls"]]},
	"redtree": {"r": 4.8, "g": [[0, 0, 4.0, 1]], "p": [[0, 0, "tree_red"], [-2.6, 0, "cairn"], [2.6, 0, "cairn"], [0, 2.6, "cairn"], [1.6, 1.6, "shroom"], [-1.5, 1.4, "heath_a"], [1.2, -1.8, "heath_a~"], [2.2, 2.4, "heath_a"], [-2.2, 2.4, "heath_a~"], [-.9, 2.0, "skulls"], [3.4, -2.6, "rock_c"]]},
	"camp": {"r": 5.0, "g": [[0, 0, 4.0, 3]], "p": [[0, .4, "camp_pot"], [-1.8, .4, "bench"], [0, 2.2, "bench~"], [.4, -3.2, "tent_b"], [-3.4, -1.8, "tent_b~"], [2.8, -1.6, "crate"], [2.8, -.6, "crate"], [2.4, 1.6, "corpse"], [-2.8, 2.8, "sacks"], [1.0, 1.2, "bones"], [3.0, 3.0, "stump_seat"]]},
	"cross": {"r": 3.2, "g": [[0, .4, 2.0, 3]], "p": [[0, 0, "signold"], [-2.6, .6, "rocks"], [1.5, .9, "stump_seat"], [-.9, 1.3, "grass_a"], [1.1, -.9, "bush_b"]]},
	"grove": {"r": 4.2, "g": [[0, 0, 3.4, 5]], "p": [[0, 0, "statue"], [-2.4, 0, "pillar_b"], [2.4, 0, "pillar_b"], [0, -2.6, "altar"], [1.2, 1.6, "shroom"], [-1.6, 1.9, "fern"], [2.8, 2.6, "bush_a"]]},
}
## 서리 평원·잊힌 묘역 장면 (바닥: 1 눈 3 언 흙 5 돌 8 언 못 — 못은 밟을 수 있음)
const SC3 := {
	"bandits": {"r": 6.0, "g": [[0, 0, 5.0, 3], [0, 0, 1.6, 6]], "p": [[0, 0, "campfire"], [-.4, -4.2, "wtent"], [-4.4, -.4, "wtent~"], [-3.6, -3.8, "rbanner"], [3.8, -3.0, "target"], [4.4, -.6, "target"], [-1.0, 4.2, "bowrack"], [2.4, 1.4, "bench"], [1.0, 2.6, "bench~"], [-4.2, 2.6, "crate"], [-4.2, 3.6, "barrel"], [3.0, 3.4, "corpse"], [2.6, -4.6, "cage"], [-1.8, 1.4, "sacks"]]},
	"tower": {"r": 6.4, "g": [[0, -.6, 4.6, 5], [0, 4.0, 2.2, 3]], "p": [[0, -2.0, "tower"], [-3.4, 1.0, "rbanner"], [3.0, .8, "bowrack~"], [-2.4, 2.4, "skeleton"], [1.6, 2.8, "crate"], [2.6, 2.8, "crate"], [-4.6, -1.6, "rock_b"], [4.4, -2.6, "rocks"], [-1.0, 3.8, "swords"], [3.8, 4.0, "gibbet"], [-4.0, 3.8, "skulls"]]},
	"icepond": {"r": 6.2, "g": [[0, 0, 5.4, 1], [-.4, 0, 3.6, 8], [1.8, 1.4, 2.6, 8]], "p": [[-1.2, -1.0, "frozen"], [1.6, .4, "frozen~"], [-4.4, -1.0, "ice_a"], [-3.4, -3.2, "ice_a~"], [4.6, -.6, "ice_a"], [3.0, -2.8, "ice_b"], [.6, 1.8, "ice_b"], [-3.2, 3.2, "ice_b~"], [-.4, -4.6, "rock_a"], [4.0, 4.2, "rock_b"], [-1.0, 1.4, "skeleton"], [-4.8, 1.6, "grass_b"]]},
	"frozenarmy": {"r": 5.4, "g": [[0, 0, 4.6, 1]], "p": [[-2.4, -2.0, "frozen"], [0, -2.6, "frozen"], [2.4, -1.8, "frozen~"], [-2.8, .8, "frozen"], [2.8, 1.0, "frozen~"], [0, 0, "banner"], [-1.2, 1.4, "swords"], [1.4, 2.4, "shields"], [-.4, 3.4, "skeleton"], [3.8, -3.4, "ice_a"], [-4.0, 2.8, "ice_b"], [1.2, -.8, "corpse"], [-1.4, -.8, "ice_b"]]},
	"bigbeast": {"r": 5.0, "g": [[0, 0, 4.2, 1]], "p": [[0, -.8, "bigskull"], [-2.8, 1.0, "bones"], [2.6, 1.0, "bones"], [1.0, 2.2, "skulls"], [-3.4, -2.2, "ice_a"], [3.4, -2.6, "rock_a"], [-1.4, 2.8, "skeleton"], [3.4, 2.6, "ice_b"], [-1.0, 1.0, "crow"], [1.8, -2.8, "swords"]]},
	"wolves": {"r": 4.8, "g": [[0, 0, 3.8, 3]], "p": [[-1.0, -1.8, "wolfden"], [2.2, -1.6, "wolfden~"], [.2, .8, "corpse"], [-1.8, 1.8, "bones"], [1.8, 1.8, "bones"], [-3.4, -.4, "rock_b"], [.4, 2.8, "skeleton"], [3.4, 1.0, "skulls"], [-3.0, 3.0, "bush_a"]]},
	"sledwreck": {"r": 4.8, "g": [[0, 0, 4.0, 1]], "p": [[0, 0, "sled"], [-2.8, -1.8, "sled~"], [1.8, -1.6, "crate"], [2.6, .4, "sacks"], [-1.8, 1.4, "corpse"], [1.0, 2.2, "corpse"], [-.4, 3.0, "crow"], [2.4, 2.4, "barrel"], [-3.2, .8, "crow~"], [.4, -3.0, "rbanner"], [-.8, -2.6, "swords"]]},
	"tomb": {"r": 6.0, "g": [[0, .6, 4.2, 5]], "p": [[0, -1.6, "tomb"], [-2.8, 1.2, "glamp"], [2.8, 1.2, "glamp"], [-3.8, -1.6, "angel"], [3.6, -1.8, "angel~"], [-3.4, 3.6, "fence"], [3.4, 3.6, "fence"], [-1.6, 2.6, "wreath"], [2.2, 2.8, "bones"], [4.4, .6, "grave_d"]]},
	"crypt": {"r": 5.6, "g": [[0, .8, 3.8, 5]], "p": [[0, -1.2, "crypt"], [-2.6, 1.4, "glamp"], [2.8, 1.4, "sarco"], [-3.2, -1.6, "grave_d"], [3.2, -1.8, "grave_d"], [-4.2, .6, "grave_e"], [-1.6, 2.8, "skulls"], [1.2, 3.2, "skeleton"], [-3.2, 3.6, "fence"], [4.2, 3.4, "dead_b"]]},
	"rows": {"r": 6.4, "g": [[0, 0, 5.4, 1], [0, 0, 1.0, 4]], "p": [[-3.4, -3.2, "grave_d"], [-1.2, -3.2, "grave_a"], [1.2, -3.2, "grave_b"], [3.4, -3.2, "grave_d"], [-3.4, -.4, "grave_e"], [-1.4, -.6, "open"], [3.4, -.4, "grave_a"], [1.4, -.4, "angel"], [-3.4, 2.2, "grave_b"], [-1.2, 2.2, "grave_d"], [1.2, 2.2, "grave_c"], [3.4, 2.2, "grave_a"],
		[-1.2, 3.1, "wreath"], [-2.4, -5.2, "fence"], [2.0, -5.2, "fence"], [-5.2, -2.6, "fence~"], [-5.2, 1.8, "fence~"], [5.0, 4.4, "glamp"], [-2.6, 4.9, "fence"]]},
	"open": {"r": 5.0, "g": [[0, 0, 4.2, 1]], "p": [[-1.8, -1.6, "open"], [1.8, -1.4, "open"], [-1.6, 1.6, "open"], [1.8, 1.8, "coffin"], [0, -3.4, "tree_crow"], [-3.4, .2, "glamp"], [3.4, .4, "skeleton"], [.2, 3.2, "corpse"], [-3.0, 3.0, "grave_e"], [.2, .2, "crow"], [3.0, -3.0, "firewood"]]},
	"ravenlair": {"r": 7.0, "g": [[0, 0, 5.8, 1], [0, -.6, 3.4, 5]], "p": [[0, -4.0, "ravenaltar"], [-3.4, -4.4, "tree_crow"], [4.0, -4.4, "tree_crow~"], [-2.4, -2.4, "sarco"], [2.4, -2.4, "sarco"], [-3.8, .4, "angel"], [3.8, .4, "angel~"], [-2.4, 2.4, "sarco"], [2.4, 2.4, "sarco"], [-4.6, 3.6, "glamp"], [4.6, 3.6, "glamp"], [-1.2, -1.4, "crow"], [1.0, 1.2, "crow~"], [-.6, 3.6, "skulls"], [1.6, 4.4, "skeleton"], [0, 5.0, "bones"]]},
}
## 언덕·숲·늪·고개·불타는 마을 장면 (바닥: 1 얼룩 2 숲 밑 3 진흙 4 흙길 5 돌 6 재 7 물)
const SC4 := {
	"carts": {"r": 5.6, "g": [[0, 0, 4.6, 3]], "p": [[-1.6, -1.8, "corpsecart"], [2.4, -1.4, "corpsecart~"], [-3.0, 1.4, "stretcher"], [-.4, 1.6, "stretcher"], [2.4, 1.8, "corpse"], [-3.8, -1.2, "crow"], [3.8, .4, "lantern"], [.6, 3.4, "skeleton"], [-2.0, 3.4, "bones"], [4.2, -2.6, "cypress"], [-4.2, -3.0, "cypress"]]},
	"queue": {"r": 6.0, "g": [[0, 0, 5.0, 4]], "p": [[-3.2, -2.6, "stretcher"], [-.4, -2.6, "stretcher"], [2.4, -2.6, "bedb"], [-3.2, 0, "stretcher"], [-.4, 0, "bedb"], [2.4, 0, "stretcher"], [-3.2, 2.6, "bedb"], [2.4, 2.6, "stretcher"], [-.4, 2.6, "corpse"], [4.6, -1.2, "lantern"], [-5.0, 1.2, "lantern"], [.8, 4.2, "crow"], [-1.8, 1.4, "bones"]]},
	"fount": {"r": 6.4, "g": [[0, 0, 5.2, 5]], "p": [[0, 0, "fountain"], [-4.0, -4.0, "hedge"], [4.0, -4.0, "hedge~"], [-4.0, 4.0, "hedge~"], [4.0, 4.0, "hedge"], [-4.8, 0, "saint~"], [0, -4.8, "saint"], [4.4, 0, "bench~"], [0, 4.4, "bench"], [-2.2, 2.4, "skeleton"], [2.4, 1.6, "crow"], [1.8, -2.4, "bones"]]},
	"herbyard": {"r": 5.8, "g": [[0, 0, 4.8, 3]], "p": [[-2.8, -2.8, "herbs"], [0, -2.8, "herbs~"], [2.8, -2.8, "herbs"], [-2.8, 0, "herbs"], [2.8, 0, "herbs"], [-2.8, 2.8, "herbs"], [2.8, 2.8, "herbs~"], [0, .2, "scarecrow"], [0, 3.0, "barrel"], [-4.6, -1.4, "hedge"], [4.8, 1.2, "hedge"], [1.4, 1.4, "crow"], [-1.4, 1.6, "fern"]]},
	"saints": {"r": 5.2, "g": [[0, 0, 4.2, 5]], "p": [[-2.6, -2.2, "saint"], [0, -2.8, "altar"], [2.6, -2.2, "saint"], [-3.4, 1.0, "glamp"], [3.4, 1.0, "glamp"], [0, 1.4, "corpse"], [-1.6, 2.4, "skulls"], [1.8, 2.6, "bones"], [-3.8, -3.4, "cypress"], [3.8, -3.4, "cypress"]]},
	"d_abbey": {"r": 9.0, "g": [[0, 2.0, 5.6, 5], [0, 5.0, 2.4, 4]], "p": [[0, -1.6, "abbey~"], [-4.8, -1.8, "abbeywall"], [4.8, -1.8, "abbeywall"], [-9.2, -1.8, "abbeywall"], [9.2, -1.8, "abbeywall"], [-3.4, 1.2, "saint"], [3.4, 1.2, "saint"], [-5.6, 3.0, "stretcher"], [5.4, 2.6, "bedb"], [-2.6, 4.4, "corpse"], [3.0, 4.8, "crow"], [5.8, 4.8, "cypress"], [-6.2, 5.2, "cypress"]], "door": [0, .3]},
	"raiders": {"r": 6.0, "g": [[0, 0, 5.0, 3], [0, 0, 1.6, 6]], "p": [[0, 0, "campfire"], [-.4, -4.2, "tent_b"], [-4.4, -.4, "tent_b~"], [-3.6, -3.8, "rbanner"], [3.8, -3.0, "target"], [4.4, -.6, "target"], [-1.0, 4.2, "bowrack"], [2.4, 1.4, "bench"], [1.0, 2.6, "bench~"], [-4.2, 2.6, "crate"], [-4.2, 3.6, "barrel"], [3.0, 3.4, "corpse"], [2.6, -4.6, "cage"], [-1.8, 1.4, "sacks"]]},
	"gring": {"r": 8.0, "g": [[0, 0, 5.4, 5], [0, 0, 7.0, 4]], "p": [[0, -6.4, "dolmen"], [-5.8, -3.6, "menhir"], [5.6, -3.8, "menhir~"], [-6.2, 2.4, "menhir~"], [6.2, 2.0, "menhir"], [-2.6, 6.0, "boulder_b"], [2.8, 6.0, "boulder_b~"], [-1.8, -5.0, "skulls"], [2.0, -5.2, "bones"], [.6, 1.6, "ember"], [-1.2, .4, "ember"]]},
	"goats": {"r": 6.2, "g": [[0, 0, 5.2, 3], [0, 0, 1.5, 6]], "p": [[0, 0, "campfire"], [.2, -4.4, "goattent"], [-4.6, .2, "goattent~"], [-3.8, -3.8, "horntotem"], [3.6, -3.0, "horntotem~"], [2.4, 1.6, "drum"], [-2.0, 2.4, "bones"], [3.8, 1.2, "meatrack"], [1.6, 3.8, "skulls"], [-3.6, 3.6, "spikes~"], [4.6, -.6, "spikes"], [1.0, 2.6, "corpse"]]},
	"dolmen": {"r": 5.0, "g": [[0, .4, 3.8, 5]], "p": [[0, -1.2, "dolmen"], [-2.8, -2.2, "menhir"], [2.8, -2.4, "menhir~"], [.2, 1.4, "skeleton"], [-3.2, 1.2, "boulder_b"], [3.4, .8, "thorn"], [-.6, 2.8, "bones"]]},
	"stones": {"r": 6.0, "g": [[0, 0, 4.6, 5]], "p": [[-3.6, 0, "menhir"], [-2.5, -2.6, "menhir~"], [0, -3.7, "menhir"], [2.6, -2.5, "menhir~"], [3.7, .2, "menhir"], [-2.4, 2.7, "boulder_b"], [2.6, 2.6, "boulder_b~"], [0, 0, "altar"], [.2, 1.3, "bones"], [-1.4, .8, "skulls"], [4.9, -3.0, "crow"], [1.6, 3.8, "skeleton"]]},
	"crows": {"r": 5.2, "g": [[0, 0, 4.2, 3]], "p": [[0, -2.4, "windtree"], [-1.8, .4, "crownest"], [1.8, -.2, "crownest~"], [.2, 2.4, "crownest"], [-3.4, -1.8, "boulder_b"], [3.4, 1.8, "bones"], [-2.4, 2.8, "corpse"], [3.2, -2.2, "crow"], [-3.8, 1.2, "crow~"], [-.2, .8, "skulls"], [2.2, 3.4, "bones"]]},
	"rockfall": {"r": 5.0, "g": [[0, 0, 4.0, 1]], "p": [[-2.4, -2.2, "crag"], [1.4, -2.8, "boulder_c"], [2.8, .4, "boulder_b"], [-3.0, 1.2, "boulder_b~"], [0, .4, "wreck"], [1.8, 2.4, "corpse"], [-1.2, 2.2, "crate"], [-2.0, 2.8, "wheel"], [3.4, 2.6, "thorn"], [.4, 3.4, "bones"]]},
	"kilns": {"r": 5.8, "g": [[0, 0, 4.9, 6]], "p": [[-2.6, -3.0, "kiln"], [1.6, -3.4, "kiln"], [-4.0, .4, "kiln~"], [3.6, -1.0, "coalpile"], [.2, -.6, "log"], [.2, .5, "log~"], [2.8, 1.8, "firewood"], [-1.8, 2.0, "coalpile~"], [-3.2, 2.8, "barrel"], [1.0, 3.2, "corpse"], [4.4, .6, "sacks"], [3.8, 3.2, "wagon"], [-.4, 3.8, "bones"]]},
	"glade": {"r": 5.0, "g": [[0, 0, 4.2, 6]], "p": [[-2.4, -2.2, "burnt_a"], [1.8, -2.6, "burnt_s"], [.6, .4, "burnt_l"], [-2.8, 1.4, "burnt_s"], [2.8, 1.0, "burnt_c"], [-.4, 2.4, "ember"], [1.6, 2.6, "skeleton"], [-1.2, -.4, "ember"], [3.4, -1.4, "ashbush"], [-1.6, 3.2, "bones"]]},
	"webs": {"r": 5.2, "g": [[0, 0, 4.2, 2]], "p": [[-1.6, -2.8, "webtree"], [2.8, -1.8, "webtree~"], [-3.4, .6, "webtree"], [0, 0, "eggs"], [1.6, 1.6, "cocoon"], [-1.4, 1.8, "cocoon~"], [.4, 3.2, "cocoon"], [3.2, 1.0, "skeleton"], [-.4, -1.4, "bones"], [2.4, 3.2, "bones"]]},
	"tablet": {"r": 7.0, "g": [[0, 0, 5.6, 6], [0, 3.4, 2.0, 4]], "p": [[-4.2, -2.8, "burnt_a"], [3.8, -3.4, "burnt_a~"], [-4.8, 1.2, "burnt_b"], [4.8, .8, "burnt_b"], [-2.6, 1.4, "ember"], [2.4, .8, "ember"], [.8, 2.0, "ember"], [-3.2, 3.6, "cairn"], [3.2, 3.8, "cairn"], [-1.8, 3.2, "skeleton"], [-3.8, -.6, "ashbush"], [4.2, -1.4, "crow"], [1.4, 4.6, "bones"]]},
	"bog": {"r": 6.4, "g": [[0, 0, 5.4, 3], [0, 0, 3.6, 7], [2.2, -1.8, 2.4, 7]], "p": [[-4.4, -1.4, "mangrove_b"], [-3.0, 3.4, "reedbed"], [-1.8, 3.9, "reedbed~"], [.6, 4.1, "reedbed"], [3.8, 1.4, "reedbed~"], [4.4, .4, "reedbed"], [-.6, -4.6, "mangrove_b~"], [4.6, -3.4, "swamptotem"], [2.6, 3.8, "skeleton"], [-4.2, 1.6, "reed_b"], [-3.6, 2.4, "shroom"], [1.8, 4.6, "bones"]]},
	"stilts": {"r": 7.2, "g": [[0, 0, 6.0, 3], [2.0, 2.2, 3.2, 7], [4.0, .4, 2.0, 7]], "p": [[-1.6, -3.8, "stilthut"], [-4.8, .6, "stilthut~"], [1.6, -3.2, "swamptotem"], [-2.0, 1.0, "campfire"], [-1.6, 4.8, "boat"], [5.4, 3.2, "reedbed"], [4.8, 4.0, "reedbed~"], [3.0, 5.4, "reedbed"], [4.6, -2.6, "mangrove_b"], [-3.4, 3.4, "barrel"], [-3.4, 4.4, "crate"], [-.4, -1.0, "corpse"], [.6, 5.6, "reed_b"], [-1.0, 2.4, "bones"]]},
	"boats": {"r": 5.6, "g": [[0, 0, 4.8, 3], [.8, -.8, 3.0, 7]], "p": [[-3.0, 1.4, "boat~"], [0, 3.4, "boat"], [3.4, 2.4, "swamptotem"], [-2.4, -3.0, "reedbed"], [-3.4, -1.6, "reedbed~"], [.6, -4.4, "reedbed"], [4.4, -1.0, "reedbed"], [-1.8, 3.6, "skeleton"], [3.0, 3.6, "corpse"], [4.2, -3.0, "mangrove_b"], [-3.4, 3.2, "reed_b"]]},
	"roots": {"r": 5.0, "g": [[0, 0, 4.0, 1]], "p": [[-1.6, -2.0, "mangrove_b"], [2.4, -1.4, "mangrove_b~"], [0, .8, "ribs"], [-3.0, 1.4, "swamptotem"], [2.6, 1.8, "bones"], [-1.4, 2.8, "skulls"], [1.4, 3.2, "reed_b"], [-3.4, -.4, "reedbed"], [3.6, .4, "reedbed~"]]},
	"d_tunnel": {"r": 5.2, "g": [[0, 1.4, 3.2, 4]], "p": [[0, -1.35, "tunnel_b"], [2.4, .6, "coalpile"], [-2.4, .4, "crate"], [-2.4, 1.4, "barrel"], [2.6, 2.2, "sacks"], [-1.6, 2.6, "bones"], [3.4, -1.4, "boulder_b"], [-3.4, -1.6, "boulder_b~"]], "door": [0, .7]},
	"d_tunnel~": {"r": 5.2, "g": [[1.4, 0, 3.2, 4]], "p": [[-1.35, 0, "tunnel_b~"], [.6, 2.4, "coalpile"], [.4, -2.4, "crate"], [1.4, -2.4, "barrel"], [2.2, 2.6, "sacks"], [2.6, -1.6, "bones"], [-1.4, 3.4, "boulder_b"], [-1.6, -3.4, "boulder_b~"]], "door": [.7, 0]},
	"d_mine": {"r": 5.6, "g": [[0, 1.4, 3.6, 4]], "p": [[0, -1.3, "minegate_b~"], [-2.8, .6, "wreck"], [2.8, .4, "crate"], [2.8, 1.5, "barrel"], [-1.8, 2.8, "skeleton"], [1.8, 3.0, "bones"], [3.6, -1.8, "crag"], [-3.8, -1.8, "boulder_c"], [3.2, 2.8, "swords"], [-3.4, 2.6, "torch"]], "door": [0, .7]},
	"d_well": {"r": 6.0, "g": [[0, .4, 4.6, 5], [0, 3.8, 1.6, 4]], "p": [[0, -.8, "wellhole"], [-3.0, -2.6, "pillar_b"], [3.0, -2.8, "pillar_a"], [-3.4, .6, "swamptotem"], [2.8, 1.2, "crate"], [-1.6, 2.6, "bones"], [2.0, 2.8, "skeleton"], [-3.6, 2.6, "reedbed"], [4.0, -.4, "reedbed~"], [0, -4.4, "mangrove_b"], [3.8, 2.4, "sacks"]], "door": [0, .9]},
	"d_tower": {"r": 7.6, "g": [[0, 0, 5.8, 5], [0, 4.4, 2.0, 4]], "p": [[0, -1.6, "invtower"], [-2.4, .2, "boulder_b"], [2.2, -.2, "boulder_b~"], [-1.6, -3.2, "boulder_c"], [2.6, -2.8, "boulder_c~"], [-4.2, -2.6, "pillar_b"], [4.4, -2.0, "pillar_a"], [-3.8, 2.0, "statue"], [5.2, .2, "statue~"], [0, .6, "down"], [-1.6, 3.2, "skeleton"], [1.6, 2.6, "bones"], [-5.4, .4, "swamptotem"], [2.4, 4.8, "corpse"]], "door": [0, 1.5]},
	"vsq": {"r": 7.4, "g": [[0, 0, 6.2, 5]], "p": [[0, -5.0, "belltower"], [-4.8, -3.2, "fire_cart~"], [4.4, -3.6, "fire_s"], [-5.4, 1.6, "fire_s"], [5.2, 1.8, "well"], [-2.2, 2.6, "corpse"], [2.4, 3.0, "corpse"], [3.4, .4, "skeleton"], [-3.2, -.6, "ember"], [1.6, -2.0, "ember"], [-1.4, -2.0, "skulls"], [4.0, 5.0, "bench"], [-4.0, 5.0, "bench"]]},
	"vend": {"r": 7.4, "g": [[0, 0, 6.0, 6]], "p": [[0, -4.8, "fire_a"], [-5.0, -1.2, "ruin_a~"], [4.4, -3.8, "fire_s"], [4.6, 1.2, "fire_cart"], [-2.2, 1.4, "corpse"], [2.0, .8, "corpse"], [-.4, 2.6, "skeleton"], [.8, -1.6, "ember"], [-1.4, -.6, "ember"], [3.0, 3.4, "skulls"], [-4.2, 3.6, "gibbet"]]},
}
## 동굴 장면 (바닥: 0 축축한 바닥 1 갈라진 바위 2 이끼 3 진흙 4 다져진 길 5 썩은 살 7 물)
const CSC := {
	"silkhall": {"r": 5.4, "g": [[0, 0, 4.6, 5]], "p": [[-1.6, -3.4, "webwall"], [2.4, -3.0, "webpillar"], [-3.8, .2, "webpillar~"], [1.6, -.4, "cocoon"], [-1.0, 1.4, "webchest"], [3.4, 1.6, "eggpile"], [-2.2, 3.4, "cocoon~"], [.8, 3.4, "bones"]]},
	"eggyard": {"r": 5.2, "g": [[0, 0, 4.4, 5]], "p": [[-2.0, -2.2, "eggpile"], [1.6, -2.6, "eggpile~"], [3.4, .4, "eggs"], [-3.4, .8, "eggs~"], [0, .4, "eggpile"], [-1.4, 2.8, "skulls"], [2.0, 2.6, "cocoon"], [.2, 4.0, "skeleton"]]},
	"preyrow": {"r": 5.4, "g": [[0, 0, 4.6, 1]], "p": [[-2.4, -3.2, "hangcoc"], [1.2, -3.4, "hangcoc"], [-3.8, -.4, "webwall~"], [3.8, -.8, "webpillar"], [-.6, .4, "webchest"], [1.8, 1.4, "corpse"], [-2.0, 2.4, "cocoon"], [.6, 3.4, "bones"], [3.2, 3.0, "eggs"]]},
	"mothernest": {"r": 7.0, "g": [[0, 0, 6.0, 5]], "p": [[0, -4.4, "motherweb"], [-4.4, -3.4, "hangcoc"], [4.4, -3.6, "webpillar"], [-5.8, .4, "webpillar~"], [5.8, 1.0, "eggpile"], [-4.0, 3.2, "eggpile~"], [4.0, 4.0, "cocoon"], [-1.6, 4.6, "webchest"], [1.4, 5.4, "skulls"], [-2.8, 5.6, "bones"]]},
	"wb1": {"r": 3.2, "g": [[0, 0, 2.4, 5]], "p": [[-.8, -1.4, "webwall"], [1.2, .2, "eggs"], [-1.0, 1.2, "cocoon"], [.8, 1.8, "bones"]]}, "wb2": {"r": 3.2, "g": [[0, 0, 2.4, 5]], "p": [[0, -.8, "webpillar"], [-1.4, .8, "webchest"], [1.2, 1.2, "skulls"]]}, "wb3": {"r": 3.0, "g": [[0, 0, 2.2, 1]], "p": [[-.4, -.8, "eggpile"], [1.2, 1.0, "corpse"], [-1.2, 1.4, "bones"]]},
	"mudhall": {"r": 5.8, "g": [[0, 0, 5.0, 3], [0, 0, 3.0, 7]], "p": [[-3.6, -2.8, "rootcol"], [3.4, -3.0, "rootcol~"], [0, -4.2, "bogidol"], [-4.2, 1.4, "glowshroom"], [4.0, 1.4, "glowshroom~"], [-1.6, 4.0, "sunkbody"], [2.0, 3.8, "mudjars"]]},
	"rootgrove": {"r": 5.4, "g": [[0, 0, 4.6, 2]], "p": [[-2.4, -2.6, "rootcol"], [1.8, -3.0, "rootcol~"], [3.4, .2, "rootcol"], [-3.6, 1.0, "rootcol~"], [-.4, -.4, "glowshroom"], [1.4, 1.6, "sunkbody"], [-1.4, 2.6, "bones"], [.6, 3.8, "mush_b"]]},
	"sunken": {"r": 5.4, "g": [[0, 0, 4.6, 3]], "p": [[-1.8, -2.2, "mudpit"], [2.2, -1.4, "mudpit"], [-3.4, .8, "sunkbody"], [.2, 1.0, "sunkbody~"], [3.2, 2.0, "mudjars"], [-1.6, 3.2, "skeleton"], [1.4, 3.6, "glowshroom"]]},
	"idolpit": {"r": 5.6, "g": [[0, 0, 4.8, 3]], "p": [[0, -2.8, "bogidol"], [-3.2, -1.8, "torch"], [3.2, -1.8, "torch"], [-2.6, 1.2, "mudjars"], [2.6, 1.2, "mudjars~"], [0, .4, "bones"], [-1.0, 2.8, "skulls"], [1.6, 3.4, "corpse"]]},
	"bogheart": {"r": 6.6, "g": [[0, 0, 5.6, 3]], "p": [[0, -4.4, "bogidol"], [-3.8, -3.4, "rootcol"], [3.8, -3.4, "rootcol~"], [-5.4, .4, "mudpit"], [5.2, .8, "mudpit"], [-3.4, 3.2, "sunkbody"], [3.2, 3.6, "glowshroom"], [-1.0, 4.8, "bonepile"], [1.6, 5.2, "skulls"]]},
	"bn1": {"r": 3.0, "g": [[0, 0, 2.2, 3]], "p": [[0, -.6, "mudpit"], [1.4, 1.2, "sunkbody"], [-1.4, 1.2, "bones"]]}, "bn2": {"r": 3.0, "g": [[0, 0, 2.2, 2]], "p": [[-.6, -.8, "rootcol"], [1.0, .2, "glowshroom"], [-.6, 1.4, "skulls"]]}, "bn3": {"r": 3.0, "g": [[0, 0, 2.2, 3]], "p": [[-.4, -.6, "mudjars"], [1.0, .8, "corpse"], [-1.2, 1.2, "puddrip"]]},
	"brood": {"r": 5.4, "g": [[0, 0, 4.6, 5]], "p": [[-1.8, -2.4, "eggwall"], [2.4, -2.6, "eggwall~"], [-3.6, .8, "slimepod"], [3.4, .8, "slimecorpse"], [-1.2, 2.4, "eggs"], [1.4, 1.6, "bones"], [.2, 3.6, "slimepod~"]]},
	"burrows": {"r": 5.4, "g": [[0, 0, 4.6, 1]], "p": [[-2.4, -2.2, "wormhole"], [2.0, -2.6, "wormhole"], [-.2, 1.2, "wormhole"], [-3.6, 1.4, "husk"], [3.4, .8, "ribs"], [1.8, 3.4, "bones"], [-2.0, 3.6, "skulls"]]},
	"slimehall": {"r": 5.4, "g": [[0, 0, 4.6, 0], [0, .4, 2.8, 7]], "p": [[-3.4, -2.4, "slimecol"], [0, -3.8, "slimecol~"], [3.4, -2.2, "slimecol"], [-3.8, 1.4, "slimepod"], [3.8, 1.6, "slimepod~"], [-1.6, 3.8, "slimecorpse"], [1.6, 3.8, "bones"]]},
	"huskyard": {"r": 5.2, "g": [[0, 0, 4.4, 4]], "p": [[-2.2, -2.2, "husk"], [1.8, -2.6, "husk~"], [-3.2, 1.2, "husk~"], [2.6, 1.0, "bonepile"], [0, .6, "skeleton"], [.4, 3.0, "husk"], [-1.4, 3.2, "bones"]]},
	"pantry": {"r": 5.2, "g": [[0, 0, 4.4, 5]], "p": [[-2.6, -2.6, "slimecorpse"], [0, -3.0, "slimecorpse~"], [2.6, -2.4, "slimecorpse"], [-3.4, .4, "cocoon"], [3.4, .6, "cocoon~"], [0, .4, "bonepile"], [-1.6, 2.8, "swords"], [1.6, 2.6, "shields"], [.2, 3.6, "skulls"]]},
	"wn1": {"r": 3.2, "g": [[0, 0, 2.4, 5]], "p": [[-.9, -.9, "slimepod"], [1.3, -.4, "eggs"], [-.8, 1.4, "bones"], [1.0, 1.4, "slimecorpse"]]},
	"wn2": {"r": 3.2, "g": [[0, 0, 2.4, 1]], "p": [[-.4, -.8, "wormhole"], [1.6, .8, "slimepod"], [-1.4, 1.4, "skulls"]]},
	"wn3": {"r": 3.2, "g": [[0, 0, 2.4, 4]], "p": [[-.6, -.9, "husk"], [1.4, .6, "bonepile"], [-1.2, 1.4, "skeleton"]]},
	"queennest": {"r": 6.8, "g": [[0, 0, 5.8, 5], [0, .6, 3.4, 0]], "p": [[0, -4.2, "birthnest"], [-4.7, -3.4, "eggwall"], [4.7, -3.4, "eggwall~"], [-5.8, .6, "slimecol"], [5.8, .6, "slimecol~"], [-4.2, 3.0, "slimepod"], [4.2, 3.0, "slimepod~"], [-2.0, 5.4, "husk"], [2.6, 5.6, "slimecorpse"], [.2, 4.4, "bones"]]},
	"mine": {"r": 5.0, "g": [[0, 0, 4.0, 3]], "p": [[-.4, -3.4, "support"], [-3.6, -.6, "support~"], [1.6, 1.4, "minecart"], [-2.6, -2.8, "rubble"], [2.6, -2.4, "tools"], [-1.4, 2.4, "skeleton"], [3.4, .2, "crate"], [3.4, -.8, "crate"], [.4, 3.2, "rock_c"], [-2.4, 1.0, "rock_c"]]},
	"impcamp": {"r": 5.6, "g": [[0, 0, 4.6, 3], [0, 0, 1.5, 1]], "p": [[0, 0, "campfire"], [-4.0, .4, "hut~"], [.4, -4.0, "hut"], [-3.4, -3.4, "meatrack"], [3.2, -2.4, "spikes"], [-2.2, 3.6, "spikes~"], [1.9, 1.5, "fur"], [-1.6, 1.8, "bones"], [3.8, 1.0, "cage"], [1.4, 3.6, "skulls"], [2.2, -.9, "bones"]]},
	"ritual": {"r": 5.4, "g": [[0, 0, 4.4, 1], [0, 0, 1.2, 5]], "p": [[0, 0, "ritual"], [-.1, .1, "corpse"], [0, -3.8, "idol"], [-3.6, -2.0, "brazier"], [2.4, -3.4, "brazier"], [-3.6, 1.6, "candles"], [2.2, 3.0, "candles"], [3.4, .6, "candles"], [-3.9, -.2, "shackled~"], [3.0, 2.0, "skulls"], [-1.6, 3.4, "bones"]]},
	"larder": {"r": 5.2, "g": [[0, 0, 4.2, 5]], "p": [[.4, -3.4, "meatrack"], [-3.6, .2, "meatrack~"], [-2.8, -2.8, "bonepile"], [1.8, 1.4, "ribs"], [-1.2, 1.8, "corpse"], [3.2, -1.8, "hides"], [-.4, -.8, "bones"], [.2, 3.4, "skulls"], [3.6, 3.0, "bones"], [-2.6, 3.0, "bones"]]},
	"grotto": {"r": 5.4, "g": [[0, 0, 4.8, 2], [1.2, 1.0, 2.2, 7]], "p": [[-2.4, -2.4, "mush_a"], [1.8, -3.0, "mush_a~"], [-3.4, 1.4, "mush_c"], [-1.6, 2.6, "mush_a"], [3.8, -1.2, "mush_c~"], [-.6, -1.6, "mush_b"], [-1.6, 0, "mush_b~"], [.2, 3.7, "mush_b"], [3.8, 2.8, "mush_b"], [-3.8, -1.0, "moss"], [0, -3.8, "fern"], [-2.6, .4, "moss"], [2.4, -1.8, "moss"], [-.6, 1.4, "skeleton"]]},
	"pool": {"r": 6.0, "g": [[0, 0, 5.0, 1], [0, 0, 3.4, 7], [-1.8, 1.4, 2.4, 7]], "p": [[-3.2, -3.0, "spk_b"], [3.2, -2.8, "spk_a"], [.2, -4.4, "spk_a~"], [-4.8, -.4, "stal_b"], [4.2, 1.2, "stal_b"], [2.6, 3.4, "stal_c"], [-4.4, 2.8, "mush_b"], [3.8, -1.0, "mush_b"], [1.0, 4.4, "rock_c"], [-.8, -3.9, "mush_c"], [4.4, 2.6, "rock_c"]]},
	"prison": {"r": 4.8, "g": [[0, 0, 3.8, 1]], "p": [[-2.8, -2.6, "cage"], [0, -3.2, "cage"], [2.6, -2.8, "shackled"], [-3.4, .2, "shackled~"], [-3.0, 2.2, "cage~"], [0, 0, "brazier"], [1.8, 1.8, "skeleton"], [-.8, 2.2, "skulls"], [2.8, -.2, "bones"], [.8, -1.6, "corpse"]]},
	"spider": {"r": 4.8, "g": [[0, 0, 3.8, 1]], "p": [[-.6, -3.4, "web"], [-3.4, -.6, "web~"], [-2.4, -2.4, "eggs"], [1.6, -1.6, "cocoon"], [-1.4, 1.4, "cocoon~"], [2.6, 1.6, "eggs~"], [.6, .4, "skeleton"], [.4, 3.0, "cocoon"], [3.0, -3.0, "spk_a"], [-3.0, 2.8, "stal_c"], [2.2, 3.2, "bones"]]},
	"crypt": {"r": 5.0, "g": [[0, 0, 4.0, 1]], "p": [[-1.8, -3.0, "coffin"], [1.4, -3.0, "coffin"], [-3.2, 0, "coffin~"], [3.4, -1.4, "pillar_b"], [-3.4, -3.2, "statue"], [-.2, -1.4, "candles"], [1.0, .8, "skeleton"], [-1.2, 1.8, "skeleton~"], [2.8, 2.0, "grave_b"], [-2.8, 2.8, "candles"], [.6, 3.2, "bones"]]},
	"nook1": {"r": 3.2, "g": [[0, 0, 2.2, 1]], "p": [[-.9, -.9, "spk_b"], [1.0, -.4, "spk_c"], [-1.2, 1.2, "low_b"], [1.4, 1.4, "mush_b"], [.3, 1.0, "bones"]]},
	"nook2": {"r": 3.2, "g": [[0, 0, 2.6, 4]], "p": [[-1.2, -1.2, "torch"], [.4, -1.5, "crate"], [1.2, -.8, "barrel"], [-.2, .6, "fur"], [1.5, .9, "skeleton"], [-1.7, .9, "swords"]]},
	"nook3": {"r": 3.2, "g": [[0, 0, 2.4, 5]], "p": [[-.8, -.8, "eggs"], [1.2, .2, "cocoon"], [-.8, 1.4, "bones"], [1.0, -1.6, "candles"], [.8, 1.7, "skulls"]]},
	"nook4": {"r": 3.2, "g": [[0, 0, 2.6, 2], [.4, .4, 1.3, 7]], "p": [[-1.4, -1.2, "mush_a"], [1.5, -1.3, "mush_b"], [-1.6, 1.2, "mush_c"], [1.9, 1.4, "fern"]]},
	"nook5": {"r": 3.2, "g": [[0, 0, 2.4, 1]], "p": [[-1.0, -1.0, "bonepile"], [1.0, -.8, "brazier"], [.2, 1.0, "corpse"], [-1.6, .9, "shackled~"], [1.6, 1.3, "bones"]]},
	"lair": {"r": 6.8, "g": [[0, 0, 5.8, 1], [0, -1.2, 3.2, 5]], "p": [[0, -4.2, "throne"], [-2.4, -4.2, "brazier"], [2.4, -4.2, "brazier"], [-4.6, -2.0, "idol~"], [4.4, -3.2, "banner"], [-4.4, 1.4, "bonepile~"], [4.4, .8, "bonepile"], [-2.2, 3.4, "ribs"], [3.0, 3.2, "spikes"], [-4.2, 3.8, "spikes~"], [-1.6, -.6, "corpse"], [1.8, -1.0, "skulls"], [.4, 1.4, "bones"], [0, -2.6, "fur"], [5.0, -1.2, "cage"], [1.2, 4.6, "skeleton"]]},
	"scrapyard": {"r": 5.4, "g": [[0, 0, 4.6, 1]], "p": [[-1.8, -2.6, "heap_a"], [2.6, -2.0, "heap_c"], [-3.4, .8, "heap_b"], [1.4, 1.4, "swordstuck"], [3.4, 1.8, "heap_b~"], [-1.6, 2.6, "shields"], [.4, 3.4, "skeleton"], [-.4, .2, "swords"], [3.8, -.2, "torch"]]},
	"swordfield": {"r": 5.2, "g": [[0, 0, 4.4, 3]], "p": [[-2.6, -2.4, "swordstuck"], [0, -3.0, "swordstuck~"], [2.6, -2.2, "swordstuck"], [-3.2, .6, "swordstuck~"], [3.2, .8, "swordstuck"], [-1.4, 2.8, "swordstuck"], [1.6, 2.8, "swordstuck~"], [0, 0, "corpse"], [-1.0, .8, "swords"], [1.2, -.6, "shields"], [.2, 1.8, "banner"]]},
	"ironnest": {"r": 5.2, "g": [[0, 0, 4.4, 3]], "p": [[-1.8, -2.2, "nestiron"], [1.8, -2.4, "nestiron~"], [0, .4, "nestiron"], [-3.4, .8, "heap_b"], [3.4, .6, "trough"], [-1.8, 2.8, "bones"], [1.6, 2.6, "bonepile"], [3.0, 2.6, "heap_b~"], [-3.4, -1.6, "torch"]]},
	"scraptower": {"r": 5.2, "g": [[0, 0, 4.4, 4]], "p": [[-2.6, -2.6, "heap_c"], [2.6, -2.8, "heap_c~"], [0, -3.4, "heap_a"], [-3.4, 1.0, "forge"], [-1.6, 1.6, "anvil"], [3.2, 1.0, "crate"], [3.2, 2.1, "barrel"], [1.0, 2.6, "corpse"], [-.2, 3.4, "swords"]]},
	"bigbones": {"r": 5.4, "g": [[0, 0, 4.4, 1]], "p": [[0, -1.2, "boarbones"], [-3.0, -2.8, "swordstuck"], [3.2, -2.6, "heap_b"], [-3.2, 1.2, "bonepile"], [2.8, 1.8, "heap_b~"], [-.8, 1.8, "swords"], [1.0, 2.6, "skeleton"], [-1.6, 3.4, "bones"], [3.8, -.2, "torch"]]},
	"sn1": {"r": 3.2, "g": [[0, 0, 2.4, 1]], "p": [[-.8, -1.0, "heap_b"], [1.3, -.8, "swordstuck"], [-1.3, 1.1, "bones"], [1.2, 1.2, "shields"], [-1.8, .1, "torch"]]},
	"sn2": {"r": 3.2, "g": [[0, 0, 2.4, 3]], "p": [[-.6, -1.0, "nestiron"], [1.4, .2, "heap_b"], [-1.4, 1.2, "bones"], [.4, 1.5, "swords"]]},
	"sn3": {"r": 3.2, "g": [[0, 0, 2.4, 4]], "p": [[0, -1.2, "trough"], [-1.4, .4, "crate"], [1.4, .6, "barrel"], [.2, 1.2, "corpse"], [1.6, -.8, "torch"]]},
	"boarlair": {"r": 6.8, "g": [[0, 0, 5.8, 1], [0, 0, 3.4, 3]], "p": [[0, -4.4, "boarbones"], [-4.0, -3.0, "heap_a"], [4.2, -2.8, "heap_a~"], [-5.0, .8, "heap_c"], [5.0, .8, "heap_c~"], [-3.6, 3.8, "nestiron"], [3.8, 3.8, "nestiron~"], [-2.6, -.6, "swords"], [2.8, -.8, "corpse"], [.6, 3.4, "skeleton"], [-2.2, -2.9, "brazier"], [2.4, -2.9, "brazier"], [-1.4, 2.0, "shields"], [1.8, 1.4, "bones"]]},
	"icehall": {"r": 5.2, "g": [[0, 0, 4.4, 2], [0, 0, 1.6, 1]], "p": [[-2.6, -2.8, "icecol"], [2.2, -3.0, "icecol~"], [-3.6, .8, "icecol"], [3.6, -.4, "icicles"], [-.2, -2.4, "frozen"], [-1.8, 1.6, "frozen~"], [1.8, 1.4, "icicles~"], [.4, 3.2, "ice_b"], [-.6, .4, "corpse"], [2.8, 2.8, "ice_b~"], [3.0, .8, "bones"]]},
	"icearmy": {"r": 5.2, "g": [[0, 0, 4.4, 2]], "p": [[-2.2, -2.4, "frozen"], [.2, -2.8, "frozen~"], [2.6, -2.2, "frozen"], [-3.2, .2, "frozen"], [3.2, .4, "frozen~"], [0, 0, "banner"], [-1.2, 1.2, "swords"], [1.4, 1.6, "shields"], [-2.4, 2.6, "icicles"], [.6, 3.0, "skeleton"], [2.8, 3.0, "ice_b"]]},
	"icebeast": {"r": 5.4, "g": [[0, 0, 4.4, 1]], "p": [[0, -1.0, "ribs"], [-2.8, -2.8, "icecol"], [3.0, -2.6, "icecol~"], [-3.2, .8, "icicles"], [3.2, 1.0, "bonepile"], [-1.0, 1.4, "bones"], [1.0, 2.0, "skulls"], [-2.0, 3.0, "ice_b"], [.2, 3.6, "bones"], [2.6, 3.0, "skeleton"]]},
	"inook1": {"r": 3.2, "g": [[0, 0, 2.4, 2]], "p": [[-.9, -1.0, "icecol"], [1.1, -.7, "icicles"], [-1.3, 1.2, "ice_b"], [1.4, 1.4, "ice_b~"], [.3, 1.0, "bones"]]},
	"inook2": {"r": 3.2, "g": [[0, 0, 2.4, 2]], "p": [[-1.0, -.8, "frozen"], [1.1, -1.0, "frozen~"], [.2, .8, "skeleton"], [-1.5, 1.3, "icicles"], [1.6, 1.0, "swords"]]},
	"icelair": {"r": 6.6, "g": [[0, 0, 5.6, 2], [0, -1.2, 3.0, 1]], "p": [[0, -4.2, "throne"], [-2.6, -4.0, "frozen"], [2.6, -4.0, "frozen~"], [-4.8, -2.2, "icecol"], [4.8, -2.4, "icecol~"], [-4.4, 1.2, "frozen"], [4.6, 1.0, "frozen~"], [-3.4, 3.8, "icicles"], [3.6, 3.6, "icicles~"], [-1.6, -.6, "corpse"], [1.8, -.8, "swords"], [.4, 1.6, "bones"], [-1.8, 3.0, "skeleton"], [2.0, -2.8, "brazier"], [-2.0, -2.8, "brazier"]]},
	"charkiln": {"r": 5.4, "g": [[0, 0, 4.6, 3]], "p": [[-2.4, -2.8, "kiln"], [1.6, -3.2, "kiln"], [3.4, -.6, "coalpile"], [-3.6, .4, "coalpile~"], [.8, .8, "coalcart"], [-1.6, 2.2, "crate"], [-2.6, 2.6, "barrel"], [2.8, 2.4, "corpse"], [-.6, -1.0, "ember"], [1.4, 2.8, "tools"], [-.8, 3.6, "bones"]]},
	"charyard": {"r": 5.2, "g": [[0, 0, 4.4, 4]], "p": [[-.4, -3.4, "support"], [-3.4, -1.4, "coalpile"], [-3.0, -.2, "coalpile~"], [2.4, -2.4, "coalcart"], [3.4, .6, "crate"], [3.4, 1.7, "crate"], [-2.2, 2.4, "tools"], [0, .4, "skeleton"], [1.2, 2.8, "ember"], [-.8, 3.4, "corpse"], [2.6, 3.2, "bones"]]},
	"cnook": {"r": 3.2, "g": [[0, 0, 2.4, 3]], "p": [[-.9, -1.0, "coalpile"], [1.2, -.9, "barrel"], [1.4, .9, "ember"], [-1.4, 1.1, "lantern"], [.2, 1.1, "bones"]]},
	"wellroom": {"r": 5.6, "g": [[0, 0, 4.8, 2], [1.2, .6, 2.6, 7]], "p": [[-3.0, -2.6, "pump"], [-1.4, -3.6, "barrel"], [-.4, -3.6, "barrel"], [2.6, -3.0, "mush_a"], [-3.8, .6, "mush_c"], [-1.8, 2.8, "crate"], [3.4, 3.4, "skeleton"], [-.2, 3.8, "mush_b"], [4.4, 1.6, "mush_c~"], [-2.4, -.6, "bones"], [-1.8, .6, "corpse"], [1.4, 4.0, "moss"]]},
	"wellpool": {"r": 5.8, "g": [[0, 0, 5.0, 3], [0, -.4, 3.2, 7]], "p": [[-3.8, -2.0, "spk_b"], [3.4, -2.8, "spk_a"], [.2, -4.2, "mush_a"], [-3.6, 1.6, "mush_c"], [3.8, 1.6, "stal_c"], [-1.6, 3.6, "corpse"], [1.2, 3.6, "cocoon"], [2.8, 3.4, "bones"], [-2.8, 3.0, "lantern"]]},
	"railyard": {"r": 5.6, "g": [[0, 0, 4.8, 4]], "p": [[-4.0, 0, "rails~"], [-2.0, 0, "rails~"], [0, 0, "rails~"], [2.0, 0, "rails~"], [4.0, 0, "rails~"], [-1.4, 0, "minecart"], [2.8, .1, "minecart"], [-.4, -3.4, "support"], [2.6, -2.8, "tools"], [-3.2, -2.6, "rubble"], [-2.6, 2.8, "crate"], [-1.5, 2.8, "crate"], [1.8, 2.6, "skeleton"], [3.4, 2.8, "rock_c"], [.2, 3.6, "corpse"]]},
	"fallen": {"r": 5.4, "g": [[0, 0, 4.6, 1]], "p": [[-2.4, -2.8, "rubble"], [1.2, -3.2, "rubble~"], [-3.6, .4, "rubble"], [3.4, -.6, "support~"], [.2, .2, "minecart"], [-1.4, 1.4, "corpse"], [1.8, 1.4, "skeleton"], [-2.6, 2.8, "rock_c"], [2.6, 2.8, "low_b"], [.4, 3.2, "tools"], [-.8, -1.2, "rock_c"]]},
	"pnook": {"r": 3.2, "g": [[0, 0, 2.4, 4]], "p": [[-.8, -1.2, "rubble"], [1.4, -.5, "tools"], [-1.2, 1.0, "skeleton"], [1.0, 1.3, "rock_c"], [-1.7, -.1, "torch"]]},
	"snowhall": {"r": 5.6, "g": [[0, 0, 4.8, 1]], "p": [[-2.6, -2.6, "nest5"], [2.4, -2.8, "bonesnow"], [-.2, -.6, "bonesnow~"], [-3.4, 1.0, "skeleton"], [3.2, .8, "nest5~"], [-1.0, 2.6, "bones"], [1.6, 3.0, "corpse"]]},
	"wolfden": {"r": 5.2, "g": [[0, 0, 4.4, 1]], "p": [[-1.8, -2.0, "nest5"], [1.6, -2.2, "nest5~"], [3.0, .2, "bonesnow"], [-3.0, .6, "bonesnow~"], [0, .8, "corpse"], [1.4, 2.6, "bones"]]},
	"frozencamp": {"r": 5.4, "g": [[0, 0, 4.4, 2]], "p": [[-2.0, -2.2, "frozenman"], [1.8, -2.4, "frozenman~"], [3.0, .4, "icebloom"], [-.4, .2, "campfire"], [-3.0, 1.0, "swords"], [1.2, 2.4, "skeleton"]]},
	"sw1": {"r": 3.2, "g": [[0, 0, 2.4, 1]], "p": [[-.8, -.9, "bonesnow"], [1.2, .6, "nest5"], [-1.0, 1.4, "bones"]]},
	"sw2": {"r": 3.2, "g": [[0, 0, 2.4, 2]], "p": [[.2, -1.0, "frozenman"], [-1.3, .8, "icebloom"], [1.2, 1.2, "skulls"]]},
	"echoheart": {"r": 6.6, "g": [[0, 0, 5.6, 1], [0, -1, 3.2, 2]], "p": [[-2.6, -4.0, "frozenman"], [2.6, -4.0, "frozenman~"], [-4.6, -.6, "icepillar"], [4.6, -.6, "icepillar~"], [-3.6, 3.0, "nest5"], [3.6, 3.0, "bonesnow"], [0, -4.6, "bonesnow~"], [1.4, 3.4, "corpse"]]},
	"icepoolhall": {"r": 5.8, "g": [[0, 0, 4.8, 2]], "p": [[-.2, -.4, "icepool"], [-3.4, -2.2, "icepillar"], [3.2, -2.6, "icepillar~"], [3.4, 1.4, "icebloom"], [-3.0, 2.0, "frozenman"], [.6, 3.2, "bones"]]},
	"icegarden": {"r": 5.2, "g": [[0, 0, 4.4, 2]], "p": [[-1.8, -2.0, "icebloom"], [1.4, -2.4, "icebloom~"], [3.0, 0, "icepillar"], [-3.0, .6, "icebloom"], [0, 1.0, "corpse"], [1.8, 2.4, "icebloom~"]]},
	"ic1": {"r": 3.2, "g": [[0, 0, 2.4, 2]], "p": [[-.8, -.9, "icebloom"], [1.4, .2, "icepillar"], [-1.0, 1.4, "bones"]]},
	"ic2": {"r": 3.2, "g": [[0, 0, 2.4, 2]], "p": [[0, -.6, "icepool"], [-1.5, 1.4, "icebloom"]]},
	"iceheart": {"r": 6.6, "g": [[0, 0, 5.6, 2], [0, -1, 3.2, 1]], "p": [[0, -4.2, "icepillar"], [-3.4, -3.0, "frozenman"], [3.4, -3.0, "frozenman~"], [-4.6, .4, "icepillar"], [4.6, .4, "icepillar~"], [-3.2, 3.2, "icebloom"], [3.2, 3.2, "icepool"], [-1.4, 2.8, "skeleton"]]},
	"glasshall": {"r": 5.6, "g": [[0, 0, 4.8, 1]], "p": [[-2.6, -2.6, "glasspillar"], [2.4, -3.0, "glasspillar~"], [-.2, -1.0, "glassbloom"], [-3.4, 1.0, "glassbloom~"], [3.2, .8, "glassbloom"], [-1.2, 2.6, "skeleton"], [1.6, 3.0, "bones"]]},
	"glassgarden": {"r": 5.2, "g": [[0, 0, 4.4, 1]], "p": [[-1.8, -2.0, "glassbloom"], [1.4, -2.4, "glassbloom~"], [3.0, 0, "glasspillar"], [-3.0, .6, "glassbloom"], [0, 1.0, "corpse"], [1.8, 2.4, "glassbloom~"], [-1.4, 3.0, "swords"]]},
	"tearpool": {"r": 5.2, "g": [[0, 0, 4.2, 2]], "p": [[0, -.6, "glasstears"], [-2.8, -2.2, "glasspillar"], [2.8, -2.2, "glasspillar~"], [-2.8, 1.8, "glassbloom"], [2.6, 2.0, "skeleton"]]},
	"gl1": {"r": 3.2, "g": [[0, 0, 2.4, 1]], "p": [[-.8, -.9, "glassbloom"], [1.4, .2, "glasspillar"], [-1.0, 1.4, "bones"]]},
	"gl2": {"r": 3.2, "g": [[0, 0, 2.4, 2]], "p": [[.2, -1.0, "glasspillar"], [-1.3, .6, "glassbloom"], [1.2, 1.2, "skulls"]]},
	"tearheart": {"r": 6.6, "g": [[0, 0, 5.6, 1], [0, -1, 3.2, 2]], "p": [[0, -4.0, "glasspillar"], [-3.4, -3.0, "glassbloom"], [3.4, -3.0, "glassbloom~"], [-4.6, 0, "glasspillar"], [4.6, 0, "glasspillar~"], [-3.2, 3.2, "glassbloom"], [3.2, 3.2, "glassbloom~"], [-1.4, 2.6, "skeleton"], [1.6, 2.2, "corpse"]]},
	"lavahall": {"r": 5.8, "g": [[0, 0, 4.8, 3]], "p": [[-.4, -.4, "lavapool"], [-3.4, -2.2, "lavacol"], [3.2, -2.6, "lavacol~"], [3.4, 1.4, "firecyst"], [-3.0, 2.0, "charskel"], [.6, 3.2, "bones"]]},
	"cysts": {"r": 5.2, "g": [[0, 0, 4.2, 3]], "p": [[-1.8, -1.8, "firecyst"], [1.6, -2.2, "firecyst~"], [3.0, .6, "firecyst"], [-2.8, 1.0, "lavacol"], [0, .8, "charskel"], [1.2, 2.8, "skulls"]]},
	"charredrow": {"r": 5.2, "g": [[0, 0, 4.2, 4]], "p": [[-2.0, -1.8, "charskel"], [1.2, -1.6, "charskel~"], [-.6, .6, "charskel"], [2.6, 1.0, "swords"], [-2.8, 1.8, "shields"], [3.0, -2.8, "lavacol"]]},
	"lv1": {"r": 3.2, "g": [[0, 0, 2.4, 3]], "p": [[-.6, -.8, "firecyst"], [1.4, .8, "charskel"], [-1.4, 1.2, "rock_c"]]},
	"lv2": {"r": 3.2, "g": [[0, 0, 2.4, 3]], "p": [[0, -.6, "lavapool"], [-1.5, 1.4, "bones"]]},
	"beaconcave": {"r": 6.6, "g": [[0, 0, 5.6, 4]], "p": [[-4.0, -3.0, "lavacol"], [4.0, -3.0, "lavacol~"], [-4.6, .8, "firecyst"], [4.6, .8, "firecyst~"], [-3.0, 3.4, "lavapool"], [3.2, 3.4, "charskel"], [-1.4, -3.8, "shields"], [1.6, 2.6, "swords"]]},
	"descent": {"r": 4.4, "g": [[0, .4, 3.2, 4]], "p": [[0, -.9, "down"], [-2.4, -1.4, "torch"], [2.4, -1.6, "crate"], [2.6, .2, "barrel"], [-2.6, 1.6, "bones"], [1.8, 2.2, "skulls"]], "door": [0, .7]},
	"ascent": {"r": 4.4, "g": [[0, .4, 3.2, 4]], "p": [[0, -1.0, "ladder"], [-2.4, -.8, "crate"], [-2.4, .4, "sacks"], [2.4, -1.0, "torch"], [2.0, 1.8, "bones"]], "door": [0, .5]},
}
const CSOFT := ["ember", "ice_b", "rails", "moss", "ritual", "fur", "rock_c", "candles", "mush_b"]
## 지역별: 길가에 번갈아 나올 장면 / 길에서 떨어진 볼거리
const ROADSIDE := {165: ["lostcamp", "lanternrow", "flagcairn", "hunters", "slide", "lanternrow"], 166: ["sleepers", "birchring", "lanternrow", "cradles", "frostgrove", "sleepers"], 167: ["boats", "icefishers", "deepfish", "lanternrow", "boats"], 168: ["hangstreet", "hoist", "brokenbridge", "emptyyard", "hangstreet", "hoist"], 169: ["icegate", "iceteeth"],
	170: ["flagpass", "fallsite", "keepersway", "flagcairn", "fallsite"], 171: ["giantsit", "gianthandsc", "giantfall", "keepersway", "giantsit"], 172: ["goldshards", "graves5", "keepersway"],
	104: ["frozenmarch", "coldfire", "warline", "lastcart", "vents", "ashgraves"], 105: ["sighcamp", "ashgraves", "emberpits", "lastcart", "coldfire", "vents"], 140: ["glasspeople", "glassgrove", "glasswaves", "lastcart", "glassgrove"], 141: ["bonegate", "skullrest", "spinefield", "warline", "bonegate"],
	106: ["burnstreet", "judgesquare", "prisonroad", "burnstreet", "drysquare", "prisonroad"], 107: ["siege", "lavapits", "basaltrow", "ashgraves", "siege"], 142: ["warline", "basaltrow"], 108: ["shards", "gencamp", "frozenmarch"],
	76: ["wreck3", "webs3", "glade3", "pitchers", "gallows3", "webs3"], 77: ["bogpool", "rotten", "frogbog", "wreck3", "bogpool", "pitchers"], 78: ["totems", "glade3", "dollcamp", "head3", "pitchers", "gallows3"],
	79: ["drowned", "prayers", "rotten", "wreck3", "gallows3", "drowned"], 80: ["bazaar", "prayers", "drowned", "bazaar", "gallows3", "stupas"], 81: ["prayers", "stupas", "bazaar", "head3", "drowned"], 82: ["prayers", "wreck3", "gallows3"], 83: ["prayers", "stupas"], 46: ["thirst", "diggers", "needles", "bound", "head", "thirst"], 41: ["wagon", "camel", "bound", "nomads", "vultures", "head", "dead", "cactus"], 42: ["bound", "archway", "needles", "dead", "hunters", "camel", "sunken", "vultures"],
	43: ["camel", "palms", "wagon", "wormpit", "vultures", "nomads"], 44: ["street", "court", "head", "tower2", "sunken", "bound", "street"], 45: ["serpents", "bound"],
	26: ["carts", "queue", "gibbet", "graves", "carts", "cross"], 27: ["fount", "herbyard"],
	4: ["rockfall", "goats", "dolmen", "gibbet", "crows", "battle", "stones", "cross"], 5: ["glade", "kilns", "gibbet", "webs", "ambush", "graves", "glade", "battle"], 6: ["boats", "bog", "gibbet", "roots", "stilts", "crows", "ambush", "bog"], 7: ["rockfall", "crows", "battle", "gibbet", "stones", "raiders", "cross", "goats"],
	2: ["ambush", "gibbet", "graves", "lumber", "battle", "camp", "cross", "redtree"], 3: ["sledwreck", "bandits", "frozenarmy", "cross", "icepond", "tower", "gibbet", "wolves"]}
const WILD := {165: ["lostcamp", "hunters", "slide", "flagcairn", "lanternrow", "slide", "hunters", "lostcamp", "flagcairn"], 166: ["birchring", "sleepers", "frostgrove", "cradles", "birchring", "sleepers", "frostgrove", "hunters", "birchring"], 167: ["boats", "sunken", "icefishers", "deepfish", "iceteeth", "sunken", "boats", "deepfish", "icefishers", "sunken"],
	168: ["hangstreet", "emptyyard", "hoist", "brokenbridge", "hangstreet", "emptyyard", "sleepers", "hoist", "hangstreet"], 169: ["iceteeth", "icegate"], 170: ["fallsite", "flagpass", "slide", "keepersway", "fallsite", "lostcamp", "flagpass", "iceteeth"], 171: ["giantsit", "giantfall", "gianthandsc", "flagcairn", "giantfall", "giantsit", "gianthandsc", "keepersway"], 172: ["goldshards", "graves5", "goldshards", "keepersway"],
	104: ["coldfire", "vents", "frozenmarch", "ashgraves", "warline", "vents", "lastcart", "coldfire", "emberpits", "frozenmarch", "ashgraves", "vents"], 105: ["sighcamp", "vents", "emberpits", "ashgraves", "sighcamp", "coldfire", "emberpits", "warline", "sighcamp", "vents", "lastcart"],
	140: ["glassgrove", "glasswaves", "glasspeople", "glassgrove", "vents", "glasswaves", "glassgrove", "glasspeople", "glasswaves"], 141: ["skullrest", "spinefield", "bonegate", "emberpits", "skullrest", "spinefield", "bonegate", "ashgraves", "spinefield"], 106: ["burnstreet", "drysquare", "judgesquare", "burnstreet", "prisonroad", "burnstreet", "judgesquare", "burnstreet", "drysquare", "prisonroad", "burnstreet"],
	107: ["lavapits", "siege", "basaltrow", "lavapits", "warline", "basaltrow", "lavapits", "siege", "vents", "lavapits"], 142: ["basaltrow", "warline"], 108: ["shards", "gencamp", "shards", "frozenmarch", "basaltrow", "shards"],
	76: ["webs3", "glade3", "pitchers", "webs3", "wreck3", "glade3", "head3", "webs3", "pitchers", "glade3", "gallows3", "webs3", "wreck3", "pitchers"], 77: ["bogpool", "frogbog", "bogpool", "rotten", "frogbog", "bogpool", "pitchers", "wreck3", "bogpool", "frogbog", "rotten", "head3", "bogpool", "frogbog"],
	78: ["dollcamp", "totems", "glade3", "dollcamp", "pitchers", "head3", "dollcamp", "totems", "glade3", "dollcamp", "gallows3", "pitchers", "dollcamp", "webs3"], 79: ["drowned", "rotten", "prayers", "drowned", "wreck3", "stupas", "gallows3", "drowned", "rotten", "prayers"],
	80: ["bazaar", "prayers", "bazaar", "stupas", "drowned", "bazaar", "gallows3", "prayers", "bazaar", "drowned", "head3"], 81: ["stupas", "prayers", "bazaar", "drowned", "stupas", "prayers", "head3", "gallows3", "bazaar"], 82: ["prayers", "wreck3", "stupas"], 83: ["stupas", "prayers", "head3", "prayers"], 46: ["thirst", "needles", "beetles", "diggers", "hunters", "archway", "bound", "wormpit", "thirst", "dead", "vultures", "head", "needles", "court"], 41: ["hunters", "beetles", "vultures", "nomads", "camel", "archway", "cactus", "head", "hunters", "wagon", "beetles", "dead", "cactus", "bound", "nomads", "camel"],
	42: ["archway", "needles", "hunters", "vultures", "sunken", "bound", "beetles", "head", "archway", "wagon", "hunters", "dead", "needles", "camel"],
	43: ["palms", "wormpit", "beetles", "palms", "camel", "wormpit", "cactus", "vultures", "wormpit", "nomads", "beetles", "palms", "archway", "camel"],
	44: ["street", "sunken", "court", "tower2", "street", "hunters", "head", "sunken", "bound", "court", "street", "tower2", "needles", "dead", "sunken"], 45: ["serpents", "bound", "serpents", "needles", "court", "dead"],
	26: ["camp", "graves", "crows"], 27: ["saints", "herbyard", "queue", "fount", "graves", "saints", "carts", "herbyard"],
	4: ["goats", "stones", "crows", "rockfall", "goats", "dolmen", "crows", "ruins", "goats", "stones", "rockfall", "graves", "crows", "dolmen"], 5: ["webs", "kilns", "glade", "imps", "webs", "lumber", "glade", "raiders", "graves", "webs", "imps", "kilns", "glade", "ruins"], 6: ["bog", "stilts", "goats", "roots", "boats", "crows", "bog", "stilts", "graves", "roots", "boats", "bog", "imps", "crows"], 7: ["raiders", "rockfall", "stones", "goats", "crows", "battle", "ruins", "raiders", "dolmen", "rockfall", "crows", "imps"],
	2: ["farm", "swamp", "imps", "ruins", "redtree", "nest", "imps", "battle", "graves", "farm", "swamp", "lumber", "nest", "gibbet"], 3: ["bandits", "icepond", "imps", "bigbeast", "tower", "frozenarmy", "wolves", "bandits", "ruins", "icepond", "sledwreck", "imps", "bigbeast", "grove"], 17: ["rows", "open", "rows", "graves", "rows"]}
## 밟고 지나갈 수 있는 것
const SOFT := ["clothheap", "lily", "orchid", "jfern", "mossrock_b", "candles", "dryshrub", "cactus_b", "sandrock_b", "amphora", "thorn", "ashbush", "ember", "reed_b", "reedbed", "ice_b", "wreath", "bones", "corpse", "skulls", "skeleton", "shields", "swords", "crow", "wheel", "wheat", "reeds", "grass_a", "grass_b", "heath_a", "fern", "shroom", "stump_seat", "bush_b", "deadbush"]

const S5 := preload("res://scripts/pxsand.gd").SC
const S6 := preload("res://scripts/pxwet.gd").SC
const S7 := preload("res://scripts/pxash.gd").SC
const S8 := preload("res://scripts/pxsnow.gd").SC
static func of(k: String) -> Dictionary: return S8[k] if S8.has(k) else S7[k] if S7.has(k) else S6[k] if S6.has(k) else S5[k] if S5.has(k) else SC4[k] if SC4.has(k) else (SC3[k] if SC3.has(k) else SC[k])

class M:
	var g
	var ft := {}
	var cv := false       # 동굴 장면표를 씀
	func _init(a := "px_props") -> void: ft = JSON.parse_string(FileAccess.get_file_as_string("res://art/%s.json" % a))
	var px := {}
	var pxb := {}
	var clr := {}
	var yards := []
	var signs := []       # [x, y, 가리키는 곳 x, y] 갈림목 팻말
	var used := []        # [x, y, r] 장면끼리 겹치지 않게
	func put(x: float, y: float, n: String, block := true) -> void:
		var k := Vector2i(int(floorf(x)), int(floorf(y)))
		if not px.has(k): px[k] = []
		px[k].append([n, x, y]); clr[k] = true
		if not block or n.trim_suffix("~") in SOFT or n.trim_suffix("~") in CSOFT: return
		var f: Array = ft[n].f if ft.has(n) else [0, 0]; var a := maxf(.25, f[0] / 2.0); var b := maxf(.25, f[1] / 2.0)
		for yy in range(int(floorf(y - b)), int(floorf(y + b)) + 1):
			for xx in range(int(floorf(x - a)), int(floorf(x + a)) + 1):
				var ov := maxf(0, minf(x + a, xx + 1) - maxf(x - a, xx)) * maxf(0, minf(y + b, yy + 1) - maxf(y - b, yy))
				if ov >= .38 or (xx == k.x and yy == k.y): g.s(xx, yy, 0); pxb[Vector2i(xx, yy)] = true; clr[Vector2i(xx, yy)] = true
	func vacant(x: float, y: float, r: float) -> bool: return used.all(func(u): return Vector2(u[0] - x, u[1] - y).length() > u[2] + r + 1.5)
	func scene(k: String, x: float, y: float) -> void:
		var S: Dictionary = (S8[k] if S8.has(k) else S7[k] if S7.has(k) else S6[k] if S6.has(k) else S5[k] if S5.has(k) else SC4[k] if SC4.has(k) else (SC3[k] if SC3.has(k) else SC[k])) if not cv else CSC[k]; used.append([x, y, S.r])
		for yy in range(int(y - S.r) - 1, int(y + S.r) + 2):
			for xx in range(int(x - S.r) - 1, int(x + S.r) + 2):
				if Vector2(xx + .5 - x, yy + .5 - y).length() <= S.r + .4 and not pxb.has(Vector2i(xx, yy)): g.s(xx, yy, 1); clr[Vector2i(xx, yy)] = true
		for q in S.g:
			yards.append([x + q[0], y + q[1], q[2], q[3]])
			if q[3] == 7:                         # 물은 못 들어감
				for yy in range(int(y + q[1] - q[2]), int(y + q[1] + q[2]) + 1):
					for xx in range(int(x + q[0] - q[2]), int(x + q[0] + q[2]) + 1):
						if Vector2(xx + .5 - x - q[0], yy + .5 - y - q[1]).length() < q[2] - .5: g.s(xx, yy, 0); pxb[Vector2i(xx, yy)] = true
		for q in S.p: put(x + q[0], y + q[1], q[2])

## 마을: 모닥불 F(정수 칸)를 가운데로 ±18칸
static func town(m: M, F: Vector2, npcs: Array) -> void:
	var J: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/town1.json")); var R := int(J.R)
	for y in range(-R - 1, R + 1):
		for x in range(-R - 1, R + 1):
			var k := Vector2i(int(F.x) + x, int(F.y) + y); m.clr[k] = true
			if x == -R - 1 or y == -R - 1 or x == R or y == R: m.g.s(k.x, k.y, 0); m.pxb[k] = true
			else: m.g.s(k.x, k.y, 1)
	for y in range(-R - 1, R + 2): m.clr[Vector2i(int(F.x) + R, int(F.y) + y)] = true
	var yl: float = J.gate[1]
	for y in 3:                                    # 정문 세 칸
		for x in range(R - 1, R + 8): var k := Vector2i(int(F.x) + x, int(F.y) + y); m.g.s(k.x, k.y, 1); m.pxb.erase(k); m.clr[k] = true
	for e in range(R * 8 + 1):                     # 목책 말뚝: 1/4칸마다
		var c := -R + e * .25; var n := "post%d" % (e * 5 % 7)
		m.put(F.x - R, F.y + c, n, false); m.put(F.x + c, F.y - R, n + "~", false); m.put(F.x + c, F.y + R, n + "~", false)
		if c < yl - 3.45 or c > yl + .1: m.put(F.x + R, F.y + c, n, false)
	m.put(F.x + R, F.y + yl - 1.69, "gate", false)
	for p in [[16.4, yl + 1.3], [16.4, yl - 4.7]]: m.put(F.x + p[0], F.y + p[1], "torch")
	for it in J.items:
		var n: String = it.n
		if n.begins_with("npc:"): var a := n.split(":"); npcs.append([a[1], F.x + it.x, F.y + it.y, a[2]]); continue
		if n in ["hero1", "campfire", "stash", "wp"]: continue
		m.put(F.x + it.x, F.y + it.y, n)
	for p in [[-16.6, -11, "pine_c"], [-11, -16.6, "pine_c"], [16.2, -13.6, "bush_a"], [12.4, 16.4, "bush_a"]]: m.put(F.x + p[0], F.y + p[1], p[2])
	for q in [[0, 0, -9.5, -9.5], [3, 1, R, 1.8], [-10.4, -9, -10.4, 6], [-9, -10.2, 11, -10.2], [-3, 0, -11, -1.2], [.8, -7, 2, -11], [3, -3, 10.6, -10.4], [3, 3, 11, 11], [-1, 3, -3.6, 12.2], [-3.6, 12.2, 5, 12.6]]:
		var a := Vector2(q[0], q[1]); var b := Vector2(q[2], q[3]); var n := int(a.distance_to(b))
		for i in n + 1: var p := a.lerp(b, float(i) / n); m.yards.append([F.x + p.x, F.y + p.y, .95, 4])      # 사람이 다녀 난 흙길
	m.yards.append_array([[F.x, F.y, 5.0, 5]])

## 길을 따라 장면을 좌우 번갈아 놓고, 사이에 돌담·나무 울타리 토막과 작은 볼거리
static func roadside(m: M, path: Array, zone: PackedByteArray, W: int, town_r: Rect2i) -> void:
	var side := 1.0; var next := 13.0; var walk := 0.0; var bag := {}; var wnext := 6.0
	for i in range(1, path.size() - 6):
		var p: Vector2 = path[i]; walk += p.distance_to(path[i - 1])
		var z := int(zone[int(p.y) * W + int(p.x)])
		if not ROADSIDE.has(z) or town_r.grow(5).has_point(Vector2i(p)): continue
		var d: Vector2 = (path[mini(path.size() - 1, i + 5)] - path[maxi(0, i - 5)]).normalized(); var nn := Vector2(-d.y, d.x) * side
		if walk >= next:
			if not bag.has(z) or bag[z].is_empty(): bag[z] = ROADSIDE[z].duplicate(); if walk > 200: bag[z].shuffle()
			var k: String = bag[z][0]; var r: float = of(k).r; var c := p + nn * (r + 2.4)
			if m.vacant(c.x, c.y, r) and _off_road(path, c, r + 1.0) and not town_r.grow(int(r) + 3).has_point(Vector2i(c)):
				bag[z].pop_front(); m.scene(k, c.x, c.y); side = -side; next = walk + randf_range(15, 21); wnext = walk + 7
			elif walk > next + 6: side = -side; next = walk + 2
		elif walk >= wnext:                        # 길과 거의 나란한 축으로 담장 두세 토막
			var along_x := absf(d.x) > absf(d.y); var kind := "wall" if randf() < .55 else "rail"; var st := 4.2 if kind == "wall" else 2.9
			for q in randi_range(2, 3):
				var o: Vector2 = p + (Vector2(d.x, 0).normalized() if along_x else Vector2(0, d.y).normalized()) * q * st + Vector2(-d.y, d.x) * side * -3.6
				if along_x: o.y = p.y + signf((Vector2(-d.y, d.x) * -side).y) * 3.6
				else: o.x = p.x + signf((Vector2(-d.y, d.x) * -side).x) * 3.6
				if m.vacant(o.x, o.y, 2.0) and _off_road(path, o, 2.7) and not town_r.grow(4).has_point(Vector2i(o)): m.put(o.x, o.y, kind + ("" if along_x else "~"))
			wnext = walk + randf_range(22, 34)

static func _off_road(path: Array, c: Vector2, r: float) -> bool: return path.all(func(q): return q.distance_to(c) > r)

## 길에서 떨어진 들판: 무리 자리마다 하나씩, 지역에 정한 순서대로
static func wild(m: M, rooms: Array, path: Array) -> void:
	var idx := {}
	for r in rooms:
		if not WILD.has(r.z): continue
		var L: Array = WILD[r.z]; var i: int = idx.get(r.z, 0)
		if i >= L.size() * (2 if r.z == 17 else 1): continue
		var k: String = L[i % L.size()]; var c := Vector2(r.cx + .5, r.cy + .5); var rr: float = of(k).r
		if not m.vacant(c.x, c.y, rr + 3) or not _off_road(path, c, rr + 2.5): continue
		m.scene(k, c.x, c.y); idx[r.z] = i + 1
		if m.g.g(r.cx, r.cy) == 0:              # 무리 자리 가운데를 물건이 막으면 옆 빈 칸으로
			for o in [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(2, 2), Vector2i(-2, 2), Vector2i(2, -2), Vector2i(4, 4), Vector2i(5, -5)]:
				if m.g.g(r.cx + o.x, r.cy + o.y) != 0: r.cx += o.x; r.cy += o.y; break

## 잊힌 묘역: 북쪽 끝에 피까마귀 자리, 떨어진 두 자리에 납골당·지하 묘실(내려가는 곳)
static func graveyard(m: M, rooms: Array) -> Array:
	var L := rooms.filter(func(r): return r.z == 17); var o := Vector2(440, 50); var out := []
	L.sort_custom(func(a, b): return Vector2(a.cx, a.cy).distance_to(o) < Vector2(b.cx, b.cy).distance_to(o))
	if L.is_empty(): return out
	m.scene("ravenlair", L[0].cx + .5, L[0].cy + .5)
	for k in ["tomb", "crypt"]:
		for i in range(L.size() - 1, 0, -1):
			var r: Dictionary = L[i]
			if not m.vacant(r.cx + .5, r.cy + .5, of(k).r): continue
			m.scene(k, r.cx + .5, r.cy + .5); r.cy += 3; out.append(Vector2i(r.cx, r.cy - 2)); break
	return out

## 굴 입구: 바위 언덕 그림이 뒤 칸을 막고, 앞마당에 뼈와 횃불
static func cave(m: M, c: Vector2) -> void:
	for y in range(-3, 7):
		for x in range(-3, 7):
			var k := Vector2i(int(c.x) + x, int(c.y) + y); m.clr[k] = true
			if x >= 0 and y >= 0 and x + y < 9 or (x >= 0 and y >= -1 and x < 4) : if not m.pxb.has(k): m.g.s(k.x, k.y, 1)
			elif x < 0 and y < 0 or (x + y < -1 and x > -4 and y > -4): m.g.s(k.x, k.y, 0); m.pxb[k] = true
	m.g.s(int(c.x), int(c.y), 4)
	var kk := Vector2i(int(c.x) - 1, int(c.y) - 1)
	if not m.px.has(kk): m.px[kk] = []
	m.px[kk].append(["cave", c.x - .9, c.y - .9])
	m.yards.append([c.x + 1.6, c.y + 1.6, 3.6, 3]); m.used.append([c.x + 1, c.y + 1, 5.0])
	for p in [[3.0, -.6, "torch"], [-.6, 3.0, "torch"], [1.6, 2.6, "skulls"], [3.0, 1.0, "bones"], [2.4, 3.6, "corpse"], [4.4, -1.6, "spikes"], [-1.6, 4.4, "spikes~"], [4.6, 2.6, "bones"]]: m.put(c.x + p[0], c.y + p[1], p[2])

## 동굴 꾸미기: 입구(낮빛) → 방마다 장면 하나 → 가장 먼 방은 우두머리 자리
## 들어가는 곳(문 앞 칸을 돌려줌): 문 칸은 물건에 막히지 않게 비움
static func door(m: M, k: String, x: float, y: float) -> Vector2:
	m.scene(k, x, y); var S: Dictionary = of(k) if not m.cv else CSC[k]; var d := Vector2(floorf(x + S.door[0]), floorf(y + S.door[1]))
	for q in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(0, 2)] if not k.ends_with("~") else [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, -1), Vector2i(2, 0)]:
		var c: Vector2 = Vector2i(d) + q; m.pxb.erase(c); m.g.s(c.x, c.y, 1); m.clr[c] = true
	return d + Vector2(.5, .5)

## 굴마다 다른 차림새: [큰 장면, 작은 장면, 맨 끝 방]
const THEME := {
	"snow": [["snowhall", "wolfden", "frozencamp", "snowhall", "wolfden", "larder", "snowhall"], ["sw1", "sw2", "sw1", "sw2"], "echoheart"],
	"ice5": [["icepoolhall", "icegarden", "frozencamp", "icepoolhall", "icegarden", "icehall", "icepoolhall"], ["ic1", "ic2", "sw2", "ic1"], "iceheart"],
	"glass": [["glasshall", "glassgarden", "tearpool", "glasshall", "glassgarden", "grotto", "glasshall"], ["gl1", "gl2", "gl1", "gl2"], "tearheart"],
	"lava": [["lavahall", "cysts", "charredrow", "lavahall", "cysts", "larder", "lavahall"], ["lv1", "lv2", "lv1", "lv2"], "beaconcave"],
	"web": [["silkhall", "eggyard", "preyrow", "silkhall", "eggyard", "preyrow", "silkhall"], ["wb1", "wb2", "wb3", "wb1"], "mothernest"],
	"bog": [["mudhall", "rootgrove", "sunken", "idolpit", "mudhall", "rootgrove", "sunken"], ["bn1", "bn2", "bn3", "bn2"], "bogheart"],
	"worm": [["brood", "burrows", "slimehall", "huskyard", "pantry", "brood", "burrows", "slimehall"], ["wn1", "wn2", "wn3", "wn1"], "queennest"],
	"den": [["mine", "impcamp", "grotto", "larder", "ritual", "pool", "prison", "spider", "crypt"], ["nook2", "nook1", "nook4", "nook5", "nook3"], "lair"],
	"ice": [["icehall", "icearmy", "icebeast", "crypt", "icehall", "prison", "larder", "icearmy"], ["inook1", "inook2", "nook2", "inook1", "nook5"], "icelair"],
	"char": [["charkiln", "charyard", "mine", "impcamp", "ritual", "charkiln", "prison", "larder"], ["cnook", "nook2", "pnook", "nook5"], "lair"],
	"well": [["wellroom", "wellpool", "grotto", "spider", "impcamp", "wellroom", "crypt", "pool"], ["nook4", "nook1", "nook3", "nook4"], "lair"],
	"iron": [["scrapyard", "swordfield", "ironnest", "scraptower", "bigbones", "swordfield", "ironnest", "scrapyard"], ["sn1", "sn2", "sn3", "sn1"], "boarlair"],
	"pit": [["railyard", "fallen", "mine", "impcamp", "spider", "fallen", "railyard", "crypt"], ["pnook", "nook1", "nook5", "cnook"], "lair"]}
static func den(g, res: Dictionary, th := "den", down := false, out := false) -> void:
	var m := M.new("px_cave"); m.cv = true; g.t = res.t; m.g = g
	var W: int = res.W; var s: Vector2 = res.entr; var sx := int(s.x); var sy := int(s.y)
	var up: bool = g.t[(sy - 1) * W + sx] == 0            # 북쪽 벽에 붙었나(왼쪽 아래를 봄), 서쪽 벽이면 뒤집음
	var e := s + (Vector2(0, -.75) if up else Vector2(-.75, 0))
	m.used.append([s.x, s.y, 4.0])
	for k in range(-2, 4):                                 # 입구 앞은 트인 바닥: 앞벽이 주인공을 가리지 않게
		for q in 4:
			var c := Vector2i(sx + k, sy + q) if up else Vector2i(sx + q, sy + k)
			if c.x < 3 or c.y < 3 or c.x > W - 4 or c.y > res.H - 4: continue
			if g.t[c.y * W + c.x] == 0: g.t[c.y * W + c.x] = 1
			if q < 2: m.clr[c] = true
	for k in range(-2, 3):
		for q in 3:
			var c := Vector2i(sx + k, sy - 1 - q) if up else Vector2i(sx - 1 - q, sy + k)
			if g.t[clampi(c.y, 0, res.H - 1) * W + clampi(c.x, 0, W - 1)] == 0 and (absi(k) < 2 or (k == 2)): m.clr[c] = true
	m.px[Vector2i(int(e.x), int(e.y))] = [["exit" if up else "exit~", e.x, e.y]]; m.clr[Vector2i(int(e.x), int(e.y))] = true
	m.yards.append([s.x, s.y, 2.6, 4])
	res.cth = th; var T: Array = THEME[th]; var far: Dictionary = res.far
	if down:
		var os: Vector2 = res.stairs; g.t[int(os.y) * W + int(os.x)] = 1
		res.stairs = door(m, "descent", far.cx + .5, far.cy + .5); g.t[int(res.stairs.y) * W + int(res.stairs.x)] = 2
	else: m.scene(T[2] if int(res.W) > 80 or th == "ice" else ("ritual" if th != "well" else "wellroom"), far.cx + .5, far.cy + .5)
	if out:                                                # 다른 땅으로 나가는 사다리: 입구와 맨 끝에서 모두 떨어진 방
		var best := {}; var bd := -1.0
		for r in res.rooms:
			if r == far or not m.vacant(r.cx + .5, r.cy + .5, 4.4): continue
			var dd := minf(Vector2(r.cx, r.cy).distance_to(s), Vector2(r.cx, r.cy).distance_to(Vector2(far.cx, far.cy)))
			if dd > bd: bd = dd; best = r
		if best.is_empty(): best = res.rooms[res.rooms.size() / 2]
		res.out_at = door(m, "ascent", best.cx + .5, best.cy + .5)
	var L: Array = T[0].duplicate(); var l0 = L.pop_front(); L.shuffle(); L.push_front(l0)
	for r in res.rooms:
		if r == far or L.is_empty(): continue
		var S: Dictionary = CSC[L[0]]
		if Vector2(r.cx - s.x, r.cy - s.y).length() < S.r + 4.0 or not m.vacant(r.cx + .5, r.cy + .5, S.r - 1.5): continue
		if r.cx < S.r + 3 or r.cy < S.r + 3 or r.cx > W - S.r - 4 or r.cy > res.H - S.r - 4: continue
		m.scene(L.pop_front(), r.cx + .5, r.cy + .5)
	# 빈 자리: 작은 장면으로
	var N: Array = T[1]; var ni := 0
	for tr in 900:
		if ni >= (9 if W > 100 else 4): break
		var x := randi_range(6, W - 7); var y := randi_range(6, res.H - 7); var ok: bool = m.vacant(x + .5, y + .5, 4.4)
		if not ok: continue
		for a in 12: if g.t[int(y + sin(a * TAU / 12) * 4.6) * W + int(x + cos(a * TAU / 12) * 4.6)] == 0: ok = false; break
		if ok and g.t[y * W + x] == 1: m.scene(N[ni % N.size()], x + .5, y + .5); ni += 1
	g.t[sy * W + sx] = 3
	res.t = g.t; res.px = m.px; res.pxb = m.pxb; res.clr = m.clr; res.yards = m.yards; res.lair = Vector2(far.cx + .5, far.cy + .5)


## 야외 한 판에 도트 장면 입히기. 문·특별한 자리를 먼저 놓고, 길가 → 들판 순서. 끝나면 길이 이어졌는지 다시 막음
## 우거진 땅: 빈터마다 나무 무더기 (구역 → [무더기 이름들, 몇 번 시도, 길에서 띄울 칸])
const GROVE := {165: [["grove_l", "grove_o", "grove_l3", "grove_o3", "grove_l2", "grove_o2"], 120, 8.0], 166: [["grove_m", "grove_l", "grove_m2", "grove_l4", "grove_m", "grove_l2"], 300, 8.0], 167: [["grove_n", "grove_o3", "grove_n3", "grove_l3"], 70, 8.5], 168: [["grove_l3", "grove_o3", "grove_l2"], 40, 9.0], 169: [["grove_n", "grove_n2", "grove_n3"], 60, 8.0], 170: [["grove_o", "grove_o2", "grove_n2", "grove_o3", "grove_l3"], 150, 8.0], 171: [["grove_o", "grove_o3", "grove_o2", "grove_l3"], 90, 8.5], 172: [["grove_o3", "grove_n2", "grove_o"], 40, 9.0], 104: [["grove_h", "grove_h2", "grove_i3", "grove_h3", "grove_i2", "grove_h4"], 90, 8.0], 105: [["grove_i", "grove_h3", "grove_i2", "grove_i3", "grove_h2"], 60, 8.5], 140: [["grove_j", "grove_j2", "grove_j4", "grove_i2", "grove_j3"], 170, 8.0], 141: [["grove_i", "grove_k", "grove_i2", "grove_k2"], 80, 8.5], 106: [["grove_h3", "grove_h4"], 30, 9.0], 107: [["grove_k", "grove_k4", "grove_k2", "grove_i2", "grove_k3"], 140, 8.0], 108: [["grove_k2", "grove_h4", "grove_k3"], 40, 9.0], 76: [["grove_a", "grove_b", "grove_c"], 420, 8.0], 77: [["grove_d", "grove_d", "grove_b"], 200, 8.5], 78: [["grove_a", "grove_b", "grove_c"], 420, 8.0], 79: [["grove_b", "grove_c"], 60, 9.0], 81: [["grove_a", "grove_c"], 50, 9.0]}
static func groves(o, m: M, path: Array) -> void:
	var box := {}
	for y in range(0, o.H, 4): for x in range(0, o.W, 4): var zz := int(o.zone[y * o.W + x]); if GROVE.has(zz): box[zz] = (box[zz] as Rect2).expand(Vector2(x, y)) if box.has(zz) else Rect2(x, y, 0, 0)
	for z in box:
		var R: Rect2 = box[z]; var i := randi() % 3
		for q in int(GROVE[z][1]):
			var x := randf_range(R.position.x + 6, R.end.x - 6); var y := randf_range(R.position.y + 6, R.end.y - 6)
			if int(o.zone[int(y) * o.W + int(x)]) != z or o.g.g(int(x), int(y)) == 0 or not m.vacant(x, y, 4.6): continue
			var near := false
			for p in path: if absf(p.x - x) + absf(p.y - y) < GROVE[z][2]: near = true; break
			if near: continue
			m.scene(GROVE[z][0][i % GROVE[z][0].size()], x, y); i += 1

static func land(o, m: M, path: Array, start: Vector2, res: Dictionary, set_: String) -> void:
	roadside(m, path, o.zone, o.W, Rect2i(-99, -99, 1, 1)); wild(m, o.rooms, path); groves(o, m, path)
	var G_ = load("res://scripts/mapgen.gd"); var d: PackedInt32Array = G_.bfs(o.g.t, o.W, o.H, int(start.x), int(start.y))
	for i in o.g.t.size(): if o.g.t[i] != 0 and d[i] < 0: o.g.t[i] = 0
	o.rooms = o.rooms.filter(func(r): return d[r.cy * o.W + r.cx] >= 0)
	res.road = o.g.road; res.signs = m.signs; res.t = o.g.t; res.rooms = o.rooms; res.dist = d; res.px = m.px; res.pxb = m.pxb; res.clr = m.clr; res.yards = m.yards; res.scenes = m.used; res.path = path; res.pxset = set_

## 불탄 마을: 가로 골목 둘과 세로 큰길. 집은 길을 바라보고 줄지어 섬(가로 길 북쪽 = 왼쪽 아래를 봄, 세로 길 서쪽 = 뒤집어 오른쪽 아래를 봄)
static func village(m: M, X: float, rows: Array, x0: float, x1: float, y0: float, y1: float, keep: Array) -> void:
	var H := ["fire_a", "ruin_a", "fire_b", "fire_c", "ruin_a", "fire_a", "fire_c"]; var i := randi() % 7; var lot := func(x: float, y: float, r: float) -> bool: return m.vacant(x, y, r - 1.0) and keep.all(func(k): return Vector2(k[0] - x, k[1] - y).length() > k[2] + r)
	var yard := ["fire_cart", "barrel", "crate", "sacks", "firewood", "haystack", "bench", "wagon"]; var dead := ["corpse", "skeleton", "corpse", "bones", "skulls", "ember", "ember"]
	for y in rows:
		var x := x0
		while x <= x1:
			if absf(x - X) > 5.0 and lot.call(x, y - 4.6, 3.0):
				m.used.append([x, y - 4.6, 2.6]); m.yards.append([x, y - 4.0, 3.4, 6]); m.put(x, y - 4.6, H[i % 7]); i += 1
				for q in range(-3, 4): for v in range(-2, 4): if not m.pxb.has(Vector2i(int(x) + q, int(y) - 5 + v)): m.g.s(int(x) + q, int(y) - 5 + v, 1); m.clr[Vector2i(int(x) + q, int(y) - 5 + v)] = true
				m.put(x + 2.7, y - 3.6, yard[(i * 3) % 8]); m.put(x - 1.2, y - 2.2, dead[(i * 5) % 7])
				if i % 2: m.put(x + 1.4, y + 3.3, "rail"); m.put(x - 1.6, y + 3.3, "rail")
				else: m.put(x + .6, y + 3.4, ["fire_s", "cart_", "burnt_s"][0 if i % 4 else 2])
			x += randf_range(7.4, 9.0)
	var y := y0
	while y <= y1:
		if rows.all(func(r): return absf(r - y) > 6.5) and lot.call(X - 4.8, y, 3.0):
			m.used.append([X - 4.8, y, 2.6]); m.yards.append([X - 4.2, y, 3.4, 6]); m.put(X - 4.8, y, H[i % 7] + "~"); i += 1
			for q in range(-2, 4): for v in range(-3, 4): if not m.pxb.has(Vector2i(int(X) - 5 + q, int(y) + v)): m.g.s(int(X) - 5 + q, int(y) + v, 1); m.clr[Vector2i(int(X) - 5 + q, int(y) + v)] = true
			m.put(X - 3.8, y + 2.7, yard[(i * 3) % 8]); m.put(X - 2.2, y - 1.4, dead[(i * 5) % 7])
			m.put(X + 3.4, y + .4, ["rail~", "fire_s", "rail~", "burnt_s", "signold"][i % 5])
		y += randf_range(7.4, 9.0)

# ================================================================ 벽돌로 지은 던전
## 방 종류: n 북쪽 벽에 줄지어(왼쪽 아래를 봄), w 서쪽 벽에(뒤집어 오른쪽 아래를 봄), g 방 안에 줄 맞춰 [그림, 가로 간격, 세로 간격], c 가운데, k 구석, s 바닥에 조금, f 바닥 [종류, 반지름]
const HK := {
	# 5막 · 겨울잠 사당
	"sleepward": {"n": ["sleepmat", "nightlamp", "sleepmat"], "w": ["sleepmat", "quiltpile"], "g": ["sleeprow", 4.2, 3.0], "k": ["nightlamp", "censer5"], "s": ["candles"], "f": [3, 3.2]},
	"quiltroom": {"n": ["quiltpile", "babybasket", "quiltpile"], "w": ["quiltpile", "nightlamp"], "g": ["sleepmat", 3.4, 3.0], "k": ["nightlamp", "papertree"], "s": ["candles", "bones"], "f": [3, 3.0]},
	"prayroom": {"n": ["papertree", "shrinealtar", "papertree"], "w": ["papertree", "censer5"], "c": "censer5", "k": ["nightlamp", "papertree"], "s": ["candles", "candles"], "f": [4, 2.8]},
	"drumhall5": {"n": ["lullabydrum", "nightlamp", "lullabydrum"], "w": ["lullabydrum", "quiltpile"], "c": "sleeprow", "k": ["nightlamp", "censer5"], "s": ["candles"], "f": [4, 3.0]},
	"nuriend": {"n": ["quiltpile", "nightlamp", "lullabydrum", "shrinealtar", "lullabydrum", "nightlamp", "quiltpile"], "w": ["sleepmat", "papertree"], "g": ["babybasket", 3.0, 2.8], "k": ["censer5", "nightlamp"], "s": ["candles"], "f": [4, 4.0]},
	# 얼음 광산·곳간
	"icecut": {"n": ["icestack", "pickrack", "icestack"], "w": ["icestack", "post"], "g": ["icecart", 3.6, 3.2], "k": ["torch", "post"], "s": ["bones", "skeleton"], "f": [1, 3.0]},
	"minecamp": {"n": ["pickrack", "fieldbed", "pickrack"], "w": ["fieldbed", "crate"], "c": "snowtable", "k": ["torch", "post"], "s": ["corpse", "bones"], "f": [2, 2.8]},
	"frozenrow": {"n": ["frozenminer", "torch", "frozenminer"], "w": ["frozenminer", "post"], "g": ["frozenminer", 3.4, 3.2], "k": ["torch", "icestack"], "s": ["bones"], "f": [1, 3.2]},
	"craneroom": {"n": ["icecrane", "hookpile", "icecrane"], "w": ["icecrane", "ropecoil"], "c": "icecart", "k": ["torch", "post"], "s": ["chains", "skeleton"], "f": [2, 3.0]},
	"ropeend": {"n": ["hookpile", "torch", "icecrane", "torch", "hookpile"], "w": ["icestack", "pickrack"], "k": ["post", "icestack"], "s": ["chains", "corpse"], "f": [1, 3.4]},
	"storeroom5": {"n": ["grainsacks", "meatice", "grainsacks"], "w": ["grainsacks", "barrel"], "g": ["grainsacks", 3.4, 3.0], "k": ["torch", "crate"], "s": ["bones", "skulls"], "f": [1, 3.0]},
	"storeend": {"n": ["meatice", "torch", "grainsacks", "torch", "meatice"], "w": ["grainsacks", "crate"], "k": ["barrel", "crate"], "s": ["corpse", "bones"], "f": [1, 3.2]},
	# 거인의 무덤
	"facehall": {"n": ["giantface", "gpillar", "giantface"], "w": ["giantface", "gpillar"], "c": "eyestone", "k": ["brazier", "gpillar"], "s": ["bones", "skeleton"], "f": [1, 3.4]},
	"handhall": {"n": ["gianttool", "giantface", "gianttool"], "w": ["giantguard", "gpillar"], "c": "gianthand2", "k": ["brazier", "giantbowl"], "s": ["skulls", "bones"], "f": [2, 3.0]},
	"guardrow": {"n": ["giantguard", "brazier", "giantguard"], "w": ["giantguard", "giantbowl"], "g": ["giantguard", 4.0, 3.6], "k": ["brazier", "gpillar"], "s": ["bones", "swords"], "f": [1, 3.0]},
	"bowlroom": {"n": ["giantbowl", "giantface", "giantbowl"], "w": ["giantbowl", "gianttool"], "c": "giantbowl", "k": ["brazier", "giantbowl"], "s": ["skeleton", "bones"], "f": [2, 3.0]},
	"garamend": {"n": ["giantguard", "brazier", "giantface", "eyestone", "giantface", "brazier", "giantguard"], "w": ["giantguard", "brazier"], "k": ["gianthand2", "gianttool"], "s": ["swords", "skeleton", "bones"], "f": [1, 4.2]},
	# 꺼진 초소·사냥꾼 오두막
	"postroom": {"n": ["gearshelf", "coldstove", "gearshelf"], "w": ["fieldbed", "gearshelf"], "c": "snowtable", "k": ["torch", "crate"], "s": ["skeleton", "bones"], "f": [1, 2.8]},
	"bunk5": {"n": ["fieldbed", "gearshelf", "fieldbed"], "w": ["fieldbed", "barrel"], "g": ["fieldbed", 3.4, 3.0], "k": ["torch", "coldstove"], "s": ["corpse"], "f": [2, 3.0]},
	"hideroom": {"n": ["furrack", "gearshelf", "furrack"], "w": ["furrack", "crate"], "c": "coldstove", "k": ["torch", "barrel"], "s": ["bones", "skulls"], "f": [2, 2.8]},
	"keepsake": {"n": ["gearshelf", "torch", "childbed", "torch", "gearshelf"], "w": ["toyshelf", "fieldbed"], "k": ["coldstove", "crate"], "s": ["candles"], "f": [4, 3.0]},
	# 첫 화로
	"emberwalls": {"n": ["emberwall", "spillar", "emberwall"], "w": ["emberwall", "spillar"], "g": ["spillar", 4.0, 3.6], "k": ["keepertool", "spillar"], "s": ["candles"], "f": [4, 3.2]},
	"keeperroom": {"n": ["keepertool", "emberwall", "keepertool"], "w": ["keepertool", "fieldbed"], "c": "snowtable", "k": ["spillar", "emberwall"], "s": ["skeleton", "bones"], "f": [1, 3.0]},
	"growroom": {"n": ["toyshelf", "birthmarks", "toyshelf"], "w": ["toyshelf", "birthmarks"], "c": "childbed", "k": ["spillar", "birthmarks"], "s": ["candles"], "f": [3, 2.8]},
	"skyend": {"n": ["emberwall", "spillar", "toyshelf", "spillar", "emberwall"], "w": ["emberwall", "keepertool"], "k": ["spillar", "birthmarks"], "s": ["candles"], "f": [4, 3.4]},
	"ovenhall": {"n": ["emberwall", "spillar", "emberwall", "spillar", "emberwall"], "w": ["emberwall", "spillar"], "k": ["toyshelf", "keepertool"], "s": ["candles"], "f": [4, 4.0]},
	# 4막 · 참호
	"bunkroom": {"n": ["bunks", "supplyshelf", "bunks"], "w": ["bunks", "crate"], "g": ["bunks", 3.6, 3.2], "k": ["torch", "barrel"], "s": ["corpse", "swords"], "f": [3, 3.0]},
	"command": {"n": ["supplyshelf", "torch", "supplyshelf"], "w": ["warrack", "crate"], "c": "maptable", "k": ["torch", "genbanner"], "s": ["corpse", "skulls"], "f": [1, 2.8]},
	"dugfall": {"n": ["trenchprop", "barrow", "trenchprop"], "w": ["barrow", "sandbags"], "k": ["torch", "crate"], "s": ["charskel", "bones", "skeleton"], "f": [2, 3.2]},
	"rations": {"n": ["supplyshelf", "crate", "sacks", "barrel"], "w": ["supplyshelf", "sacks"], "c": "crate", "k": ["torch", "barrel"], "s": ["bones"]},
	"ashward": {"n": ["campbed", "supplyshelf", "campbed"], "w": ["campbed", "blanketman"], "g": ["campbed", 3.4, 3.0], "k": ["torch", "blanketpile"], "s": ["corpse", "candles"], "f": [1, 3.0]},
	"seedend": {"n": ["supplyshelf", "torch", "bunks", "torch", "supplyshelf"], "w": ["sandbags", "crate"], "k": ["barrow", "trenchprop"], "s": ["charskel", "corpse", "swords"], "f": [1, 3.4]},
	# 한숨의 우물
	"winchroom": {"n": ["bucketpile", "winch", "bucketpile"], "w": ["winch", "bucketpile"], "k": ["torch", "pillarb"], "s": ["bones", "skeleton"], "f": [7, 2.4]},
	"sighhall": {"n": ["sighface", "candles", "sighface"], "w": ["sighface", "chainbound"], "c": "coldpool", "k": ["chainbound", "candles"], "s": ["skulls", "bones"], "f": [1, 3.2]},
	"medalroom": {"n": ["medals", "torch", "medals"], "w": ["chainbound", "medals"], "g": ["helmgrave", 2.8, 2.8], "k": ["torch", "chainbound"], "s": ["swords", "shields"], "f": [2, 3.0]},
	"chainhall": {"n": ["chainbound", "sighface", "chainbound"], "w": ["chainbound", "bucketpile"], "g": ["chainbound", 3.4, 3.2], "k": ["torch", "winch"], "s": ["chains", "bones"], "f": [1, 2.8]},
	"seohanend": {"n": ["sighface", "chainbound", "medals", "chainbound", "sighface"], "w": ["chainbound", "sighface"], "k": ["coldpool", "candles"], "s": ["chains", "swords", "skulls"], "f": [7, 2.2]},
	# 뼈 창고
	"boneracks": {"n": ["boneshelf", "tuskrack", "boneshelf"], "w": ["boneshelf", "bonecol"], "g": ["bonecol", 3.4, 3.2], "k": ["torch", "bonepile"], "s": ["skulls", "bones"], "f": [2, 3.0]},
	"marrowroom": {"n": ["marrowvat", "tuskrack", "marrowvat"], "w": ["marrowvat", "barrel"], "c": "marrowvat", "k": ["torch", "bonepile"], "s": ["corpse", "bones"], "f": [5, 2.6]},
	"tuskhall": {"n": ["tuskrack", "bonecol", "tuskrack"], "w": ["tuskrack", "boneshelf"], "c": "ribs", "k": ["torch", "bonecol"], "s": ["bones", "skeleton", "skulls"], "f": [3, 3.0]},
	"boneend": {"n": ["boneshelf", "bonecol", "bonethrone", "bonecol", "boneshelf"], "w": ["tuskrack", "marrowvat"], "k": ["bonepile", "torch"], "s": ["skulls", "bones", "ribs"], "f": [1, 3.6]},
	# 큰 재판소
	"courtroom": {"n": ["fileshelf", "judgebench", "fileshelf"], "w": ["fileshelf", "ironlamp"], "g": ["jurybench", 3.8, 2.6], "k": ["dock", "ironlamp"], "s": ["corpse", "chains"], "f": [4, 3.0]},
	"records": {"n": ["fileshelf", "paperhill", "fileshelf"], "w": ["fileshelf", "paperhill"], "g": ["paperhill", 3.6, 3.2], "k": ["ironlamp", "fileshelf"], "s": ["books", "books~", "skeleton"], "f": [2, 3.0]},
	"waiting": {"n": ["jurybench", "ironlamp", "jurybench"], "w": ["jurybench", "dock"], "c": "bigscale", "k": ["ironlamp", "dock"], "s": ["corpse", "chains", "bones"], "f": [4, 2.8]},
	"branding": {"n": ["cage", "brandfire", "cage"], "w": ["cage", "pillory"], "c": "brandfire", "k": ["dock", "pillory"], "s": ["chains", "corpse", "skulls"], "f": [5, 2.6]},
	"judgeend": {"n": ["fileshelf", "ironlamp", "bigscale", "judgebench", "bigscale", "ironlamp", "fileshelf"], "w": ["paperhill", "dock"], "k": ["dock", "jurybench"], "s": ["books", "chains", "corpse", "skulls"], "f": [4, 4.0]},
	# 식지 않는 대장간
	"furnaces": {"n": ["foundry", "ironingots", "foundry"], "w": ["foundry", "helmpile"], "c": "crucible", "k": ["brandfire", "ironingots"], "s": ["shields", "chains"], "f": [2, 3.0]},
	"helmroom": {"n": ["helmpile", "warrack", "helmpile"], "w": ["helmpile", "ironingots"], "g": ["helmpile", 3.4, 3.0], "k": ["brandfire", "warrack"], "s": ["swords", "shields", "charskel"], "f": [1, 3.0]},
	"forgeend": {"n": ["foundry", "brandfire", "crucible", "brandfire", "foundry"], "w": ["foundry", "ironingots"], "k": ["helmpile", "warrack"], "s": ["charskel", "chains", "swords"], "f": [5, 3.0]},
	# 화로 속
	"emberhall": {"n": ["bronzewall", "emberlamp", "bronzewall"], "w": ["bronzewall", "emberlamp"], "g": ["blanketman", 3.0, 3.0], "k": ["emberlamp", "cinderheap"], "s": ["charskel", "bones"], "f": [4, 3.0]},
	"blankets": {"n": ["blanketpile", "emberlamp", "blanketpile"], "w": ["blanketpile", "campbed"], "g": ["blanketrow", 4.0, 3.0], "k": ["emberlamp", "blanketpile"], "s": ["charskel"], "f": [1, 3.2]},
	"gencamp2": {"n": ["campbed", "maptable", "warrack"], "w": ["campbed", "genbanner"], "c": "blanketrow", "k": ["emberlamp", "genbanner"], "s": ["swords", "shields", "charskel"], "f": [4, 3.0]},
	"cinders": {"n": ["cinderheap", "bronzewall", "cinderheap"], "w": ["cinderheap", "lavacol"], "c": "lavapool", "k": ["emberlamp", "cinderheap"], "s": ["charskel", "skulls"], "f": [5, 3.0]},
	"emberend": {"n": ["bronzewall", "emberlamp", "blanketrow", "emberlamp", "bronzewall"], "w": ["bronzewall", "blanketpile"], "k": ["emberlamp", "cinderheap"], "s": ["charskel", "swords"], "f": [4, 3.4]},
	"mujinhall": {"n": ["bronzewall", "emberlamp", "blanketrow", "hearthseat", "blanketrow", "emberlamp", "bronzewall"], "w": ["bronzewall", "emberlamp", "blanketpile"], "k": ["blanketpile", "emberlamp"], "s": ["charskel", "swords"], "f": [5, 4.0]},
	"dollbeds": {"n": ["maskrack", "dollbed", "skullpole"], "w": ["dollbed", "minicage"], "g": ["dollbed", 3.6, 3.0], "k": ["skullpole", "drums"], "s": ["bones", "skulls"], "f": [3, 3.0]},
	"maskroom": {"n": ["maskrack", "skullpole", "maskrack"], "w": ["maskrack", "tikipole"], "c": "dollpot", "k": ["tikipole", "skullpole"], "s": ["skulls", "bones"], "f": [4, 3.0]},
	"dollkitchen": {"n": ["dollpot", "spit", "jars"], "w": ["spit", "minicage"], "c": "dollpot", "k": ["drums", "skullpole"], "s": ["corpse", "bones", "skulls"], "f": [5, 2.6]},
	"dollpens": {"n": ["minicage", "cage", "minicage"], "w": ["minicage", "shackled"], "k": ["torch", "dollspikes"], "s": ["skeleton", "bones", "corpse"], "f": [3, 3.0]},
	"drumroom": {"n": ["drums", "torch", "drums"], "w": ["drums", "tikipole"], "c": "dollhut", "k": ["torch", "skullpole"], "s": ["skulls", "bones"], "f": [4, 3.2]},
	"dollking": {"n": ["maskrack", "torch", "dollthrone", "torch", "maskrack"], "w": ["drums", "tikipole", "minicage"], "k": ["skullpole", "tikipole"], "s": ["skulls", "bones", "corpse", "ribs"], "f": [4, 3.6]},
	"wharf": {"n": ["anchorpile", "crate", "cgate", "barrel"], "w": ["anchorpile", "crate"], "c": "boatwreck", "k": ["torch", "lever"], "s": ["fishbones", "bones"], "f": [7, 2.6]},
	"canal3": {"n": ["cgate", "torch", "cgate"], "w": ["cgate", "barrel"], "k": ["lever", "torch"], "s": ["skeleton", "fishbones", "bones"], "f": [7, 3.0]},
	"netroom": {"n": ["fishbones", "barrel", "crate", "barrel"], "w": ["anchorpile", "barrel"], "g": ["barrel", 3.2, 3.2], "k": ["torch", "crate"], "s": ["fishbones", "corpse"], "f": [2, 3.0]},
	"smugglers3": {"n": ["crate", "sacks", "crate", "barrel"], "w": ["crate", "lever"], "g": ["crate", 3.4, 3.4], "k": ["torch", "anchorpile"], "s": ["corpse", "swords", "bones"], "f": [3, 2.8]},
	"canalend": {"n": ["cgate", "torch", "cgate", "torch"], "w": ["anchorpile", "lever"], "k": ["boatwreck", "barrel"], "s": ["fishbones", "skeleton", "skulls"], "f": [1, 3.4]},
	"bellroom": {"n": ["offerrack", "sconce", "offerrack"], "w": ["incensetbl", "eyestatue"], "c": "bell", "k": ["eyestatue", "candles"], "s": ["clothheap", "bones", "jfern"], "f": [4, 2.8]},
	"eyehall": {"n": ["eyestatue", "candles", "eyestatue"], "w": ["eyestatue", "offerrack"], "g": ["pray", 3.0, 3.0], "k": ["sconce", "eyestatue"], "s": ["clothheap", "skulls", "candles"], "f": [2, 3.0]},
	"offerroom": {"n": ["incensetbl", "offerbowl", "incensetbl"], "w": ["incensetbl", "offerrack"], "c": "offerbowl", "k": ["sconce", "eyestatue"], "s": ["bones", "candles", "corpse"], "f": [1, 3.0]},
	"matroom": {"n": ["incensetbl", "sconce", "eyestatue"], "w": ["offerrack", "sconce"], "g": ["prayermats", 3.2, 2.6], "k": ["offerbowl", "eyestatue"], "s": ["clothheap", "corpse"], "f": [2, 2.6]},
	"relicend": {"n": ["eyestatue", "sconce", "relicbox", "incensetbl", "relicbox", "sconce", "eyestatue"], "w": ["eyestatue", "incensetbl"], "k": ["offerbowl", "eyestatue"], "s": ["clothheap", "bones", "skulls", "candles"], "f": [4, 3.2]},
	"kneelroom": {"n": ["mouthwall", "goldlamp", "hangcloth", "goldlamp"], "w": ["hangcloth", "eyeurn"], "g": ["kneelers", 3.8, 2.8], "k": ["goldlamp", "eyeurn"], "s": ["clothheap", "bones"], "f": [2, 3.4]},
	"bloodroom": {"n": ["hangcloth", "bloodbasin", "eyeurn"], "w": ["bloodbasin", "eyeurn"], "c": "bloodbasin", "k": ["goldlamp", "bodies"], "s": ["corpse", "chains", "skulls"], "f": [5, 3.0]},
	"clothroom": {"n": ["hangcloth", "eyeurn", "hangcloth"], "w": ["eyeurn", "shackled"], "g": ["eyeurn", 3.2, 3.2], "k": ["goldlamp", "eyeurn"], "s": ["clothheap", "clothheap~", "corpse"], "f": [1, 3.0]},
	"sermon": {"n": ["mouthwall", "goldlamp", "pulpit", "goldlamp", "mouthwall"], "w": ["hangcloth", "goldlamp"], "g": ["kneelers", 3.8, 3.0], "k": ["eyeurn", "goldlamp"], "s": ["clothheap", "candles", "skulls"], "f": [2, 3.6]},
	"kneelhall": {"n": ["hangcloth", "goldlamp", "mouthwall", "goldlamp"], "w": ["hangcloth", "eyeurn"], "k": ["goldlamp", "eyeurn"], "s": ["clothheap", "corpse"]},
	"gaonhall": {"n": ["mouthwall", "goldlamp", "hangcloth", "priestseat", "hangcloth", "goldlamp", "mouthwall"], "w": ["hangcloth", "bloodbasin", "eyeurn"], "k": ["pulpit", "bloodbasin"], "s": ["clothheap", "corpse", "skulls", "bones", "clothheap~"], "f": [2, 4.4]},
	"tombs": {"n": ["sarco", "candles", "sarco", "urn"], "w": ["coffin", "urn"], "g": ["sarco", 3.4, 3.2], "k": ["sconce", "angel"], "s": ["bones", "skulls"]},
	"ossuary": {"n": ["bonepile", "skulls", "coffin"], "w": ["bonepile", "urn", "coffin"], "c": "angel", "k": ["sconce", "grave_d"], "s": ["bones", "skeleton", "skulls"], "f": [1, 3.0]},
	"rites": {"n": ["brazier", "banner", "brazier"], "w": ["candles", "shackled"], "c": "ritual", "k": ["statue", "sconce"], "s": ["bones", "corpse"], "f": [5, 1.8]},
	"dug": {"n": ["bricks", "crate", "open"], "w": ["open", "crate"], "g": ["open", 3.6, 3.4], "k": ["torch", "pillarb"], "s": ["bones", "bricks~", "skeleton"], "f": [3, 3.4]},
	"grave_end": {"n": ["sarco", "brazier", "sarco", "brazier"], "w": ["statue", "coffin"], "c": "tomb", "k": ["angel", "sconce"], "s": ["skulls", "skeleton", "bones"], "f": [4, 3.0]},
	"library": {"n": ["shelf", "shelf", "sconce", "shelf"], "w": ["shelf", "globe", "shelf"], "g": ["shelf", 4.6, 3.4], "c": "stardesk", "k": ["sconce", "shelfb"], "s": ["books", "books~", "books"], "f": [4, 2.6]},
	"observatory": {"n": ["shelf", "banner", "globe"], "w": ["stardesk", "shelf"], "c": "starcircle", "k": ["telescope", "orrery"], "s": ["books"], "f": [1, 4.0]},
	"study": {"n": ["shelf", "stardesk", "globe"], "w": ["shelf", "sconce"], "c": "orrery", "k": ["telescope", "sconce"], "s": ["books", "books~"], "f": [4, 3.0]},
	"broken": {"n": ["shelfb", "bricks", "pillarb"], "w": ["bricks", "shelfb"], "g": ["pillarb", 3.6, 3.6], "k": ["torch", "bricks"], "s": ["books", "skeleton", "bones"], "f": [2, 3.4]},
	"starroom": {"n": ["shelf", "brazier", "banner", "brazier", "shelf"], "w": ["shelf", "globe"], "c": "starcircle", "k": ["telescope", "orrery"], "s": ["books", "skulls", "corpse", "books~"], "f": [4, 4.6]},
	"beds": {"n": ["bed", "medtray", "bedb", "screen"], "w": ["medshelf", "wchair"], "g": ["bed", 3.6, 3.0], "k": ["sconce", "medshelf"], "s": ["corpse", "bones"], "f": [2, 3.0]},
	"surgery": {"n": ["medshelf", "medtray", "medshelf"], "w": ["screen", "medtray", "tub"], "c": "optable", "k": ["sconce", "bodies"], "s": ["corpse", "chains"], "f": [5, 2.4]},
	"baths": {"n": ["tub", "screen", "tub"], "w": ["tub", "barrel"], "g": ["tub", 3.4, 3.2], "k": ["sconce", "barrel"], "s": ["bones"], "f": [1, 3.2]},
	"office": {"n": ["shelf", "medshelf"], "w": ["shelf", "globe"], "c": "stardesk", "k": ["sconce", "crate"], "s": ["books", "books~"], "f": [4, 2.4]},
	"smithy": {"n": ["forge", "crate", "swords", "crate"], "w": ["crate", "barrel"], "c": "anvil", "k": ["brazier", "bodies"], "s": ["shields", "swords", "chains", "corpse"], "f": [3, 3.4]},
	"cells": {"n": ["bars", "bars", "torch"], "w": ["bars", "shackled"], "k": ["cage", "torch"], "s": ["chains", "bones", "skeleton", "chains~"], "f": [1, 2.8]},
	"torture": {"n": ["shackled", "brazier", "shackled"], "w": ["shackled", "stocks"], "c": "optable", "k": ["stocks", "cage"], "s": ["chains", "skulls", "bones"], "f": [5, 2.2]},
	"morgue": {"n": ["bodies", "barrel", "bodies"], "w": ["bodies", "stretcher"], "g": ["stretcher", 3.2, 2.8], "k": ["torch", "bodies"], "s": ["skulls", "bones"], "f": [5, 1.8]},
	"stores": {"n": ["crate", "crate", "barrel", "sacks"], "w": ["barrel", "crate", "sacks"], "g": ["crate", 3.4, 3.4], "k": ["torch", "barrel"], "s": ["bones", "corpse"]},
	"court": {"n": ["hedge", "saint", "hedge"], "w": ["hedge", "herbs"], "c": "fountain", "k": ["cypress", "cypress"], "s": ["grass_a", "deadbush", "fern"], "f": [2, 4.4]},
	"herbs": {"n": ["herbs", "bush_a", "herbs"], "w": ["bench", "hedge"], "g": ["herbs", 3.4, 2.8], "k": ["cypress", "urn"], "s": ["grass_a", "deadbush", "crow"], "f": [2, 3.6]},
	"yardgrave": {"n": ["angel", "grave_d", "grave_b"], "w": ["grave_d", "bush_a"], "g": ["grave_b", 2.8, 2.8], "k": ["cypress", "saint"], "s": ["grass_a", "fern", "crow", "bones"], "f": [2, 4.0]},
	"nave": {"n": ["saint", "glass", "altarc", "glass", "saint"], "w": ["glass", "sconce"], "g": ["pew", 3.0, 3.2], "k": ["sconce", "sconce"], "s": ["skulls", "candles"], "f": [4, 2.2]},
	"vestry": {"n": ["shelf", "saint", "shelf"], "w": ["shelf", "lectern"], "c": "lectern", "k": ["sconce", "crate"], "s": ["books", "candles"], "f": [4, 2.4]},
	"shrine": {"n": ["glass", "sconce", "glass"], "w": ["saint", "sconce"], "c": "altarc", "k": ["saint", "sconce"], "s": ["candles", "bones"], "f": [4, 2.8]},
	"vats": {"n": ["vat", "meatrack", "vat"], "w": ["vat", "barrel"], "g": ["vat", 3.6, 3.4], "k": ["torch", "bodies"], "s": ["skulls", "chains"], "f": [5, 3.2]},
	"nest": {"n": ["webbig", "cocoon", "eggs"], "w": ["webbig", "cocoon"], "c": "eggs", "k": ["webbig", "bonepile"], "s": ["cocoon", "bones", "skeleton"], "f": [1, 3.0]},
	"pain": {"n": ["bedb", "candles", "bedb"], "w": ["bedb", "bodies"], "c": "ritual", "k": ["sconce", "bodies"], "s": ["corpse", "chains", "bones"], "f": [5, 2.8]},
	"matron": {"n": ["brazier", "bedb", "glass", "matthrone", "glass", "bedb", "brazier"], "w": ["bedb", "sconce", "bodies"], "k": ["saint", "bodies"], "s": ["corpse", "bones", "candles", "chains", "skulls"], "f": [4, 3.4]},
	"salon": {"n": ["cushions", "lattice", "gbrazier", "cushions"], "w": ["lattice", "vase", "cushions"], "c": "cushions", "k": ["gbrazier", "harp"], "s": ["corpse", "rugs"], "f": [4, 3.2]},
	"chamber": {"n": ["silkbed", "vase", "silkbed"], "w": ["lattice", "vase"], "k": ["gbrazier", "vase"], "s": ["corpse", "swords"], "f": [4, 2.8]},
	"banquet": {"n": ["feast", "gbrazier", "feast"], "w": ["feast", "vase"], "c": "feast", "k": ["harp", "gbrazier"], "s": ["corpse", "bones", "shields"], "f": [5, 2.6]},
	"holdout": {"n": ["barricade", "armorstand", "barricade"], "w": ["barricade", "crate"], "c": "barricade", "k": ["gbrazier", "armorstand"], "s": ["corpse", "swords", "shields", "skeleton"], "f": [5, 2.8]},
	"cellar": {"n": ["winerack", "torch", "winerack"], "w": ["winerack", "barrel"], "g": ["barrel", 3.0, 3.0], "k": ["torch", "crate"], "s": ["bones", "corpse"], "f": [1, 3.0]},
	"armory": {"n": ["armorstand", "crate", "armorstand", "torch"], "w": ["armorstand", "crate"], "g": ["armorstand", 3.4, 3.2], "k": ["torch", "barrel"], "s": ["swords", "shields", "swords~"], "f": [2, 3.0]},
	"lockup": {"n": ["cage", "shackled", "cage"], "w": ["cage", "shackled"], "k": ["torch", "cage"], "s": ["chains", "skeleton", "bones"], "f": [5, 2.2]},
	"larder2": {"n": ["sacks", "crate", "barrel", "jars"], "w": ["jars", "sacks"], "c": "crate", "k": ["torch", "barrel"], "s": ["bones", "skulls"]},
	"gateroom": {"n": ["bookstack", "voidlamp", "brazier", "voidlamp", "bookstack"], "w": ["armorstand", "barricade"], "k": ["voidlamp", "voidlamp"], "s": ["books", "corpse", "books~", "swords"], "f": [1, 4.0]},
	"jarroom": {"n": ["jarpile", "urns", "jarpile"], "w": ["jarpile", "amphora"], "g": ["amphora", 2.8, 2.8], "k": ["oillamp", "urns"], "s": ["bones", "skeleton"], "f": [1, 3.0]},
	"basins": {"n": ["mouthstat", "oillamp", "mouthstat"], "w": ["mouthstat", "urns"], "c": "basin", "k": ["oillamp", "jarpile"], "s": ["skeleton", "corpse"], "f": [4, 3.4]},
	"treasury": {"n": ["goldpile", "goldcof", "goldpile"], "w": ["goldpile", "vase"], "c": "goldpile", "k": ["gbrazier", "goldpile"], "s": ["skeleton", "swords"], "f": [4, 3.0]},
	"kingend": {"n": ["mouthstat", "gbrazier", "goldcof", "gbrazier", "mouthstat"], "w": ["goldcof", "jarpile"], "k": ["oillamp", "goldpile"], "s": ["bones", "skulls", "bandages"], "f": [4, 3.4]},
	"kinghall": {"n": ["mouthstat", "gbrazier", "jarpile", "kingthrone", "jarpile", "gbrazier", "mouthstat"], "w": ["mouthstat", "basin"], "k": ["goldpile", "oillamp"], "s": ["skeleton", "bones", "corpse", "skulls", "bones~"], "f": [7, 4.2]},
	"stacks": {"n": ["bookshelf", "bookshelf", "voidlamp"], "w": ["bookshelf", "bookstack"], "g": ["bookstack", 3.6, 3.4], "k": ["voidlamp", "scrollheap"], "s": ["books", "books~"], "f": [4, 2.4]},
	"readers": {"n": ["bookshelf", "voidlamp", "bookshelf"], "w": ["stardesk", "bookstack"], "c": "chainbook", "k": ["voidlamp", "globe"], "s": ["skeleton", "books", "books~"], "f": [4, 2.6]},
	"skyroom": {"n": ["globe", "voidlamp", "orrery"], "w": ["telescope", "bookstack"], "c": "starcircle", "k": ["orrery", "voidlamp"], "s": ["books"], "f": [1, 3.2]},
	"scrolls": {"n": ["scrollheap", "bookshelf", "scrollheap"], "w": ["scrollheap", "lectern"], "k": ["voidlamp", "bookstack"], "s": ["books", "skulls", "corpse"], "f": [2, 2.8]},
	"landing": {"n": ["voidlamp", "bookstack", "voidlamp"], "w": ["voidlamp", "bookstack"], "k": ["voidlamp", "bookstack"], "s": ["books", "books~"], "f": [1, 4.6]},
	"readerend": {"n": ["bookshelf", "voidlamp", "bookshelf", "bookstack"], "w": ["bookshelf", "chainbook"], "k": ["voidlamp", "scrollheap"], "s": ["books", "books~", "skulls", "books"], "f": [4, 3.0]},
	"wrapping": {"n": ["wraprack", "jarshelf", "wraprack"], "w": ["jarshelf", "saltvat"], "c": "wraptable", "k": ["oillamp", "bodies"], "s": ["bandages", "bandages~", "corpse"], "f": [5, 2.4]},
	"saltroom": {"n": ["jarshelf", "saltvat", "jarshelf"], "w": ["saltvat", "urns"], "g": ["saltvat", 3.4, 3.2], "k": ["oillamp", "jars"], "s": ["bandages", "bones"], "f": [1, 3.0]},
	"canal": {"n": ["drain", "torch", "drain"], "w": ["drain", "barrel"], "k": ["sluice", "torch"], "s": ["skeleton", "bones", "bandages"], "f": [7, 3.0]},
	"sluices": {"n": ["sluice", "crate", "drain", "barrel"], "w": ["sluice", "sacks"], "c": "boat", "k": ["torch", "crate"], "s": ["bones", "skulls"], "f": [7, 2.6]},
	"smugglers": {"n": ["crate", "crate", "barrel", "sacks"], "w": ["rugs", "crate", "jars"], "g": ["crate", 3.4, 3.4], "k": ["torch", "amphora"], "s": ["corpse", "swords"], "f": [3, 2.8]},
	"embalmlair": {"n": ["wraprack", "oillamp", "jarshelf", "wraprack", "oillamp", "jarshelf"], "w": ["saltvat", "wraptable", "jarshelf"], "k": ["bodies", "brazier"], "s": ["bandages", "corpse", "bandages~", "bones", "skulls"], "f": [5, 3.6]},
	"coffinhall": {"n": ["stonecof", "oillamp", "stonecof", "urns"], "w": ["stonecof", "urns"], "g": ["stonecof", 3.8, 3.2], "k": ["guardian", "oillamp"], "s": ["bones", "skulls"]},
	"looted": {"n": ["stonecofb", "urns", "stonecofb"], "w": ["stonecofb", "sandpile"], "c": "stonecofb", "k": ["torch", "pillarb"], "s": ["skeleton", "bones", "swords", "corpse"], "f": [4, 3.2]},
	"offerings": {"n": ["guardian", "offering", "guardian"], "w": ["urns", "offering"], "c": "offering", "k": ["oillamp", "urns"], "s": ["candles", "skulls"], "f": [1, 2.8]},
	"sanded": {"n": ["sandpile", "urns", "pillarb"], "w": ["sandpile", "stonecof"], "c": "sandfall", "k": ["sandpile", "torch"], "s": ["bones", "skeleton"], "f": [4, 4.2]},
	"tombend": {"n": ["guardian", "brazier", "stonecof", "brazier", "guardian"], "w": ["stonecof", "urns"], "c": "stonecof", "k": ["guardian", "oillamp"], "s": ["skulls", "bandages", "bones"], "f": [1, 3.6]},
	"council": {"n": ["tablet", "oillamp", "tablet", "tablet"], "w": ["tablet", "stonebench"], "c": "ringtable", "k": ["pillarb", "oillamp"], "s": ["skeleton", "bones"], "f": [1, 4.2]},
	"seats": {"n": ["tablet", "brazier", "tablet"], "w": ["stonebench", "statue"], "g": ["stonebench", 3.4, 2.8], "k": ["oillamp", "statue"], "s": ["corpse", "candles"], "f": [4, 3.2]},
	"smelter": {"n": ["brazier", "crate", "brazier"], "w": ["crate", "barrel"], "c": "meltpot", "k": ["oillamp", "bricks"], "s": ["shields", "swords", "chains"], "f": [2, 3.4]},
	"toppled": {"n": ["colfall", "bricks", "pillarb"], "w": ["colfall", "bricks"], "g": ["pillarb", 3.8, 3.6], "k": ["torch", "bricks"], "s": ["skeleton", "bones", "skulls"], "f": [2, 3.4]},
	"namesend": {"n": ["tablet", "brazier", "tablet", "meltpot", "tablet", "brazier", "tablet"], "w": ["tablet", "stonebench"], "k": ["statue", "oillamp"], "s": ["corpse", "skulls", "bones"], "f": [1, 4.6]},
	"waystop": {"n": ["milestone", "crate", "oldcart"], "w": ["jars", "crate"], "c": "oldcart", "k": ["torch", "amphora"], "s": ["skeleton", "bones"], "f": [4, 3.4]},
	"cavein": {"n": ["beams", "sandpile", "bricks"], "w": ["sandpile", "bricks"], "c": "sandfall", "k": ["torch", "sandpile"], "s": ["skeleton", "corpse", "bones"], "f": [1, 4.0]},
	"lostcaravan": {"n": ["rugs", "jars", "crate"], "w": ["sacks", "amphora"], "c": "camelbones", "g": ["caravan", 4.6, 4.0], "k": ["lantern", "crate"], "s": ["corpse", "swords", "bones"], "f": [4, 3.0]},
	"walledup": {"n": ["wrapped", "wrapped", "oillamp", "wrapped"], "w": ["wrapped", "stonecofb"], "c": "ritual", "k": ["torch", "bonepile"], "s": ["bandages", "skulls"], "f": [5, 2.0]},
	"elderend": {"n": ["sandpile", "oillamp", "guardian", "oillamp", "sandpile"], "w": ["sandpile", "milestone"], "c": "ritual", "k": ["sandfall", "sandfall"], "s": ["skeleton", "bones", "corpse", "skulls"], "f": [4, 4.6]},
	"serpentine": {"n": ["snakestat", "incense", "snakestat"], "w": ["snakepole", "snakejar"], "c": "snakealtar", "k": ["snakepole", "snakepole"], "s": ["skulls", "bones"], "f": [4, 3.0]},
	"shedding": {"n": ["skinrack", "incense", "skinrack"], "w": ["skinrack", "snakejar"], "c": "shedskin", "k": ["snakepole", "snakeeggs"], "s": ["bones", "corpse"], "f": [2, 3.2]},
	"hatchery": {"n": ["snakeeggs", "snakejar", "snakeeggs"], "w": ["snakeeggs", "snakejar"], "g": ["snakeeggs", 3.6, 3.2], "k": ["incense", "snakestat"], "s": ["bones", "skeleton"], "f": [1, 3.2]},
	"offered": {"n": ["wrapped", "brazier", "wrapped"], "w": ["shackled", "cage"], "c": "altar", "k": ["snakestat", "brazier"], "s": ["corpse", "chains", "bones"], "f": [5, 2.6]},
	"snakeend": {"n": ["snakestat", "brazier", "skinrack", "snakethrone", "skinrack", "brazier", "snakestat"], "w": ["snakepole", "snakejar"], "k": ["snakealtar", "snakeeggs"], "s": ["bones", "skulls", "corpse"], "f": [4, 3.8]},
}
## 층마다: [벽 종류, 바닥, 처음 나올 방, 섞을 방들, 맨 끝 방]
const HALL := {175: ["shrine", "shrine", ["sleepward", "quiltroom", "prayroom", "drumhall5", "sleepward"], "nuriend"], 178: ["post", "post", ["hideroom", "bunk5", "postroom"], "keepsake"], 189: ["post", "post", ["postroom", "bunk5", "postroom"], "keepsake"], 181: ["mine", "mine", ["icecut", "minecamp", "frozenrow", "craneroom", "icecut"], "ropeend"], 183: ["mine", "mine", ["storeroom5", "craneroom", "storeroom5"], "storeend"],
	186: ["giant", "giant", ["facehall", "handhall", "guardrow", "bowlroom", "facehall"], "garamend"], 190: ["sky", "sky", ["emberwalls", "keeperroom", "growroom", "emberwalls"], "skyend"], 192: ["sky", "sky", ["emberwalls"], "ovenhall"],
	143: ["trench", "trench", ["bunkroom", "command", "dugfall", "rations", "bunkroom"], "seedend"], 145: ["trench", "trench", ["ashward", "bunkroom", "rations"], "ashward"], 146: ["well", "well", ["winchroom", "sighhall", "medalroom", "chainhall", "sighhall"], "seohanend"],
	151: ["bone", "bone", ["boneracks", "marrowroom", "tuskhall", "boneracks"], "boneend"], 153: ["court", "court", ["waiting", "courtroom", "records", "branding", "records"], "judgeend"], 156: ["ember", "forge", ["furnaces", "helmroom", "furnaces"], "forgeend"], 159: ["trench", "trench", ["bunkroom", "command", "rations"], "command"],
	163: ["well", "well", ["medalroom", "chainhall", "winchroom"], "medalroom"], 160: ["ember", "ember", ["emberhall", "blankets", "gencamp2", "cinders", "emberhall"], "emberend"], 162: ["ember", "ember", ["emberhall"], "mujinhall"],
	88: ["doll", "doll", ["dollbeds", "maskroom", "dollkitchen", "dollpens", "drumroom"], "dollking"], 92: ["drain", "drain", ["wharf", "canal3", "netroom", "smugglers3", "canal3"], "canalend"],
	94: ["temple", "temple", ["bellroom", "eyehall", "offerroom", "matroom"], "relicend"], 100: ["faith", "faith", ["kneelroom", "bloodroom", "clothroom", "sermon", "kneelroom"], "sermon"], 102: ["faith", "faith", ["kneelhall"], "gaonhall"], 51: ["palace", "palace", ["salon", "chamber", "banquet", "holdout", "salon"], "banquet"], 52: ["vault", "vault", ["cellar", "armory", "lockup", "larder2", "cellar"], "gateroom"], 66: ["king", "king", ["jarroom", "basins", "treasury", "coffinhall", "jarroom"], "kingend"], 73: ["king", "king", ["jarroom"], "kinghall"], 74: ["void", "void", ["landing", "stacks", "skyroom", "readers", "scrolls", "stacks"], "readerend"],
	47: ["sewer", "sewer", ["canal", "smugglers", "saltroom", "sluices", "canal", "wrapping"], "embalmlair"], 55: ["tomb", "tomb", ["coffinhall", "looted", "offerings", "sanded", "coffinhall"], "tombend"], 56: ["lost", "lost", ["seats", "council", "toppled", "smelter", "seats"], "namesend"],
	65: ["road", "road", ["waystop", "cavein", "lostcaravan", "walledup", "waystop"], "elderend"], 58: ["scale", "scale", ["serpentine", "hatchery", "shedding", "offered", "serpentine"], "snakeend"],
	18: ["crypt", "crypt", ["tombs", "ossuary", "dug", "rites", "tombs"], "grave_end"], 21: ["tower", "tower", ["library", "study", "broken", "observatory", "library"], "library"], 25: ["tower", "tower", ["study", "library", "broken"], "starroom"],
	28: ["ward", "ward", ["beds", "office", "baths", "surgery", "beds", "stores"], "smithy"], 29: ["cell", "cell", ["cells", "torture", "morgue", "cells", "stores"], "torture"], 32: ["crypt", "crypt", ["court", "herbs", "yardgrave", "herbs"], "court"], 33: ["chapel", "chapel", ["nave", "vestry", "shrine", "nave"], "nave"],
	34: ["cell", "crypt", ["vats", "pain", "morgue", "nest", "torture"], "pain"], 37: ["chapel", "chapel", ["pain", "shrine", "morgue"], "matron"]}
static func hall_of(f: int) -> int:
	if f >= 67 and f <= 72: return 66
	if f >= 94 and f <= 99: return 94
	return {176: 175, 177: 175, 182: 181, 187: 186, 188: 186, 191: 190, 144: 143, 147: 146, 148: 146, 152: 151, 154: 153, 155: 153, 161: 160, 89: 88, 91: 88, 93: 92, 101: 100, 53: 52, 54: 52, 48: 47, 49: 47, 59: 55, 57: 56, 60: 56, 61: 58, 19: 18, 22: 21, 23: 21, 24: 21, 30: 29, 31: 29, 35: 34, 36: 34}.get(f, f)
const HSOFT := ["charskel", "clothheap", "prayermats", "jfern", "fishbones", "rugs", "bandages", "candles", "chains", "books", "starcircle", "ritual", "skulls", "bones", "corpse", "skeleton", "swords", "shields", "crow", "grass_a", "fern", "deadbush"]

## 막는 물건을 놓아도 길이 끊기지 않을 때만 놓음: 차지할 칸 둘레를 한 바퀴 돌아 트인 칸이 한 줄로 이어지면 안전
static func safe(m: M, x: float, y: float, n: String, hold := {}) -> bool:
	var b := n.trim_suffix("~"); var W: int = m.g.W; var k := Vector2i(int(floorf(x)), int(floorf(y)))
	if m.g.g(k.x, k.y) != 1 or hold.has(k) or m.px.has(k): return false
	if b in HSOFT: m.put(x, y, n, false); m.clr.erase(k) if b in ["ritual", "starcircle"] else null; return true
	var f: Array = m.ft[n].f if m.ft.has(n) else [.6, .6]; var a := maxf(.25, f[0] / 2.0); var d := maxf(.25, f[1] / 2.0); var c := {}
	for yy in range(int(floorf(y - d)), int(floorf(y + d)) + 1):
		for xx in range(int(floorf(x - a)), int(floorf(x + a)) + 1):
			var ov := maxf(0, minf(x + a, xx + 1) - maxf(x - a, xx)) * maxf(0, minf(y + d, yy + 1) - maxf(y - d, yy))
			if ov >= .38 or (xx == k.x and yy == k.y):
				if m.g.g(xx, yy) != 1 or hold.has(Vector2i(xx, yy)): return false
				c[Vector2i(xx, yy)] = true
	var x0 := 9999; var y0 := 9999; var x1 := -1; var y1 := -1
	for q in c: x0 = mini(x0, q.x); y0 = mini(y0, q.y); x1 = maxi(x1, q.x); y1 = maxi(y1, q.y)
	var ring := []
	for i in range(x0 - 1, x1 + 2): ring.append(m.g.g(i, y0 - 1) != 0)
	for i in range(y0, y1 + 1): ring.append(m.g.g(x1 + 1, i) != 0)
	for i in range(x1 + 1, x0 - 2, -1): ring.append(m.g.g(i, y1 + 1) != 0)
	for i in range(y1, y0 - 1, -1): ring.append(m.g.g(x0 - 1, i) != 0)
	var runs := 0
	for i in ring.size(): if ring[i] and not ring[i - 1]: runs += 1
	if runs > 1 or not ring.has(true): return false
	for q in c: m.g.s(q.x, q.y, 0); m.pxb[q] = true; m.clr[q] = true
	m.put(x, y, n, false); return true

## 방 하나 꾸미기
static func furnish(m: M, r: Dictionary, k: String, hold: Dictionary, lamps: int) -> void:
	var S: Dictionary = HK[k]; var big: bool = r.w * r.h > 90
	if S.has("f"): m.yards.append([r.cx + .5, r.cy + .5, minf(S.f[1], minf(r.w, r.h) * .5 - .6), S.f[0]])
	if S.has("c") and r.w >= 8 and r.h >= 8:
		for o in [Vector2(0, 0), Vector2(1, -1), Vector2(-1, 1), Vector2(-2, -1), Vector2(2, 1)]: if safe(m, r.cx + .5 + o.x, r.cy + .5 + o.y, S.c, hold): break
	var i := 0; var x: float = r.x + 1.2                    # 북쪽 벽
	while x < r.x + r.w - .8:
		var n: String = S.n[i % S.n.size()]; var f: Array = m.ft[n].f; var ok := false
		var xx: float = x + f[0] / 2.0
		for y in range(r.y - 1, r.y + r.h / 2):
			if m.g.g(int(xx), y) == 1 and m.g.g(int(xx), y - 1) == 0 and not m.pxb.has(Vector2i(int(xx), y - 1)): ok = safe(m, xx, y + f[1] / 2.0 + .12, n, hold); break
		if ok: i += 1; x += f[0] + (.5 if n in ["shelf", "bars", "glass", "jarshelf"] else .9)
		else: x += .7
	i = 0; var y2: float = r.y + 2.4                        # 서쪽 벽
	while y2 < r.y + r.h - .8:
		var n: String = S.w[i % S.w.size()] + "~"; var f: Array = m.ft[n].f; var ok := false; var yy: float = y2 + f[1] / 2.0
		for q in range(r.x - 1, r.x + r.w / 2):
			if m.g.g(q, int(yy)) == 1 and m.g.g(q - 1, int(yy)) == 0 and not m.pxb.has(Vector2i(q - 1, int(yy))): ok = safe(m, q + f[0] / 2.0 + .12, yy, n, hold); break
		if ok: i += 1; y2 += f[1] + .9
		else: y2 += .7
	if S.has("g") and big:                                   # 줄 맞춰
		var G: Array = S.g; var q := 0; var yy: float = r.y + 4.4
		while yy < r.y + r.h - 1.6 and q < 9:
			var xx: float = r.x + 3.0
			while xx < r.x + r.w - 1.8:
				if absf(xx - r.cx - .5) > 1.4 or k == "nave":
					var n: String = G[0]
					if n == "bed" and (q * 7 + int(r.cx)) % 3 == 0: n = "bedb"
					if n == "grave_b" and q % 2: n = "grave_d"
					if safe(m, xx, yy, n, hold): q += 1
				xx += G[1]
			yy += G[2]
	var kc := 0
	for c in [[r.x + r.w - 1.5, r.y + 1.5], [r.x + 1.5, r.y + r.h - 1.6], [r.x + r.w - 1.6, r.y + r.h - 1.6]]:      # 구석
		if S.has("k") and kc < 2 and safe(m, c[0], c[1], S.k[kc % 2], hold): kc += 1
	for q in S.get("s", []):
		for t in 6: if safe(m, randf_range(r.x + 1.5, r.x + r.w - 1.5), randf_range(r.y + 2.0, r.y + r.h - 1.2), q, hold): break

static func atlas_of(f: int) -> String: return "px_hall" if f < 40 else "px_deep5" if f >= 164 else "px_deep4" if f >= 103 else "px_dim" if f >= 88 else ("px_king" if f in [51, 52, 53, 54, 73, 74] or (f >= 66 and f <= 72) else "px_deep")
static func hall(g, res: Dictionary, f: int, down: bool) -> void:
	var m := M.new(atlas_of(f)); m.cv = true; g.t = res.t; m.g = g; var W: int = res.W; var T: Array = HALL[hall_of(f)]; var hold := {}
	var s: Vector2 = res.entr; var sx := int(s.x); var sy := int(s.y); var up: bool = g.t[(sy - 1) * W + sx] == 0
	for k in range(-1, 2): for q in 3: hold[Vector2i(sx + k, sy + q) if up else Vector2i(sx + q, sy + k)] = true
	var e := s + (Vector2(0, -.6) if up else Vector2(-.6, 0)); var ek := Vector2i(int(e.x), int(e.y))
	if not f in [73, 74]: m.px[ek] = [["stairup" if up else "stairup~", e.x, e.y]]      # 불문으로 들어오는 곳은 계단 없음
	for k in range(-1, 2): for q in 2: var c := Vector2i(sx + k, sy - 1 - q) if up else Vector2i(sx - 1 - q, sy + k); if g.t[clampi(c.y, 0, res.H - 1) * W + clampi(c.x, 0, W - 1)] == 0: m.clr[c] = true
	hold[Vector2i(int(res.start.x), int(res.start.y))] = true
	for q in range(-1, 2): for v in range(-1, 3): hold[Vector2i(int(res.wpPos.x) + q, int(res.wpPos.y) + v)] = true          # 화로 둘레
	m.yards.append([s.x, s.y, 1.8, 4])
	if f in [25, 28, 37, 49, 54, 60, 61, 65, 73, 91, 93, 144, 148, 152, 155, 156, 159, 163, 177, 178, 182, 183, 188, 189]:                                     # 우두머리 방: 입구에서 떨어진 가장 넓은 방, 네모반듯하게 넓힘
		var ba := -1
		for r in res.rooms:
			var ds := Vector2(r.cx, r.cy).distance_to(s)
			if ds > W * .35 and r.w * r.h > ba: ba = r.w * r.h; res.far = r
		var b: Dictionary = res.far
		for yy in range(b.y, b.y + b.h): for xx in range(b.x, b.x + b.w): if g.t[yy * W + xx] == 0: g.t[yy * W + xx] = 1
	var far: Dictionary = res.far; var fk: String = T[3]
	if f in [54, 74] or f >= 66: for q in range(-1, 2): for v in range(-1, 3): hold[Vector2i(int(far.cx) + q, int(far.cy) + v)] = true      # 불문·열쇠 자리·우두머리 자리는 비움
	if f in [47, 48, 51, 52, 53, 55, 56, 57, 58, 88, 89, 92, 100, 101, 143, 146, 147, 151, 153, 154, 160, 175, 176, 181, 186, 187, 190]: fk = T[2][1]          # 내려가는 층의 끝 방은 보통 방
	if f == 35 or f == 36: fk = ["nest", "vats"][f - 35]
	if down:                                                 # 내려가는 계단: 맨 끝 방 가운데쯤, 앞 칸이 들어가는 자리
		var os: Vector2 = res.stairs; g.t[int(os.y) * W + int(os.x)] = 1; var done := false
		for t in 400:
			var p := Vector2(int(randf_range(far.x + 2, far.x + far.w - 2)) + .5, int(randf_range(far.y + 2, far.y + far.h - 3)) + .5)
			if t < 60: p = Vector2(far.cx + .5, far.cy - .5) + Vector2(t % 8 - 4, t / 8 - 4)
			var d := Vector2i(int(p.x), int(p.y) + 2)
			if m.g.g(d.x, d.y) != 1 or m.g.g(d.x, d.y + 1) != 1: continue
			if safe(m, p.x, p.y, "stairdown", hold):
				if m.g.g(d.x, d.y) != 1: d.y += 1
				res.stairs = Vector2(d) + Vector2(.5, .5); done = true; for q in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, 2)]: hold[d + q] = true
				break
		if not done: m.px[Vector2i(int(os.x), int(os.y))] = [["stairdown", os.x, os.y]]
		g.t[int(res.stairs.y) * W + int(res.stairs.x)] = 2
	var L: Array = T[2].duplicate(); var i := randi() % L.size(); var n := 0
	for r in res.rooms:
		var k: String = fk if r == far else L[i % L.size()]
		if r.x <= sx and sx < r.x + r.w and r.y - 1 <= sy and sy < r.y + r.h: k = L[0]
		elif r != far: i += 1
		furnish(m, r, k, hold, n); n += 1
	if f == 192:                                             # 첫 불이 켜진 자리: 불씨 단지 벽 사이 길 끝에 낮은 화로, 그 옆에 아이 침대
		m.yards = m.yards.filter(func(q): return q[2] < 4.0)
		for x in range(6, 73): m.yards.append([x + .5, 23.5, 1.6, 4])
		m.yards.append([62.5, 22.5, 5.0, 4])
		for q in [[22, 19.4], [30, 19.4], [38, 19.4], [22, 27.6], [30, 27.6], [38, 27.6], [54.6, 17.0], [54.6, 29.6], [70.4, 17.0], [70.4, 29.6]]: safe(m, q[0], q[1], "spillar", hold)
		for q in [[62.5, 16.6, "firstseat"], [67.4, 16.0, "childbed"], [57.4, 16.0, "toyshelf"], [71.4, 22.0, "birthmarks"], [26, 30.6, "birthmarks"], [34, 30.6, "toyshelf"], [56.4, 32.0, "toyshelf"], [68.0, 32.0, "keepertool"]]: safe(m, q[0], q[1], q[2], hold)
	if f == 162:                                             # 장군의 자리: 담요를 두른 재 사람들이 불씨 길 양옆에 앉아 있고, 맨 끝 화로 조각에 장군
		m.yards = m.yards.filter(func(q): return q[2] < 4.0)
		for x in range(6, 73): m.yards.append([x + .5, 23.5, 1.5, 4])
		m.yards.append([62.5, 22.5, 4.6, 1])
		for q in [[22, 20.0], [27, 20.0], [32, 20.0], [37, 20.0], [22, 27.0], [27, 27.0], [32, 27.0], [37, 27.0], [54.6, 18.6], [54.6, 28.0], [69.8, 18.6], [69.8, 28.0]]: safe(m, q[0], q[1], "blanketrow", hold)
		for q in [[19.6, 21.4], [19.6, 25.8], [42, 21.4], [42, 25.8], [58.0, 17.4], [67.0, 17.4], [58.0, 29.4], [67.0, 29.4]]: safe(m, q[0], q[1], "emberlamp", hold)
		for q in [[52.6, 32], [72, 32], [52.6, 14.4], [72, 14.4]]: safe(m, q[0], q[1], "blanketpile", hold)
	if f == 102:                                             # 사제의 자리: 가운데 붉은 길, 양옆에 엎드린 사람들과 핏물, 맨 끝에 자리
		m.yards = m.yards.filter(func(q): return q[2] < 4.0)
		for x in range(6, 73): m.yards.append([x + .5, 23.5, 1.7, 4])
		m.yards.append([62.5, 22.5, 4.2, 4])
		for q in [[24, 20.6], [29, 20.6], [34, 20.6], [39, 20.6], [24, 26.4], [29, 26.4], [34, 26.4], [39, 26.4], [55, 19.4], [55, 27.4], [69.4, 19.4], [69.4, 27.4]]: safe(m, q[0], q[1], "kneelers", hold)
		for q in [[20.4, 21.6], [20.4, 25.6], [42, 21.4], [42, 25.8], [57.6, 17.6], [67.0, 17.6], [57.6, 28.6], [67.0, 28.6]]: safe(m, q[0], q[1], "goldlamp", hold)
		for q in [[53.5, 23.0, 1.5], [62.5, 32.4, 1.6], [71.5, 23.5, 1.5]]:
			m.yards.append([q[0], q[1], q[2], 5])
		for q in [[53, 32], [72, 32], [53, 14.4], [72, 14.4]]: safe(m, q[0], q[1], "bloodbasin", hold)
	g.t[sy * W + sx] = 3
	res.t = g.t; res.px = m.px; res.pxb = m.pxb; res.clr = m.clr; res.yards = m.yards; res.wall = T[0]; res.hgnd = T[1]; res.hf = f; res.scenes = res.rooms.map(func(r): return [r.cx + .5, r.cy + .5, 2.0])
