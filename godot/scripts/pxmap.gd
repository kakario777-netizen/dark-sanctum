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
## 동굴 장면 (바닥: 0 축축한 바닥 1 갈라진 바위 2 이끼 3 진흙 4 다져진 길 5 썩은 살 7 물)
const CSC := {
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
}
const CSOFT := ["moss", "ritual", "fur", "rock_c", "candles", "mush_b"]
## 지역별: 길가에 번갈아 나올 장면 / 길에서 떨어진 볼거리
const ROADSIDE := {2: ["ambush", "gibbet", "graves", "lumber", "battle", "camp", "cross", "redtree"], 3: ["sledwreck", "bandits", "frozenarmy", "cross", "icepond", "tower", "gibbet", "wolves"]}
const WILD := {2: ["farm", "swamp", "imps", "ruins", "redtree", "nest", "imps", "battle", "graves", "farm", "swamp", "lumber", "nest", "gibbet"], 3: ["bandits", "icepond", "imps", "bigbeast", "tower", "frozenarmy", "wolves", "bandits", "ruins", "icepond", "sledwreck", "imps", "bigbeast", "grove"], 17: ["rows", "open", "rows", "graves", "rows"]}
## 밟고 지나갈 수 있는 것
const SOFT := ["ice_b", "wreath", "bones", "corpse", "skulls", "skeleton", "shields", "swords", "crow", "wheel", "wheat", "reeds", "grass_a", "grass_b", "heath_a", "fern", "shroom", "stump_seat", "bush_b", "deadbush"]

static func of(k: String) -> Dictionary: return SC3[k] if SC3.has(k) else SC[k]

class M:
	var g
	var ft := {}
	var cv := false       # 동굴 장면표를 씀
	func _init(a := "px_props") -> void: ft = JSON.parse_string(FileAccess.get_file_as_string("res://art/%s.json" % a))
	var px := {}
	var pxb := {}
	var clr := {}
	var yards := []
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
		var S: Dictionary = (SC3[k] if SC3.has(k) else SC[k]) if not cv else CSC[k]; used.append([x, y, S.r])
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
static func den(g, res: Dictionary) -> void:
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
	var far: Dictionary = res.far; m.scene("lair", far.cx + .5, far.cy + .5)
	var L := ["impcamp", "grotto", "larder", "ritual", "pool", "prison", "spider", "crypt"]; L.shuffle(); L.push_front("mine")
	for r in res.rooms:
		if r == far or L.is_empty(): continue
		var S: Dictionary = CSC[L[0]]
		if Vector2(r.cx - s.x, r.cy - s.y).length() < S.r + 4.0 or not m.vacant(r.cx + .5, r.cy + .5, S.r - 1.5): continue
		if r.cx < S.r + 3 or r.cy < S.r + 3 or r.cx > W - S.r - 4 or r.cy > res.H - S.r - 4: continue
		m.scene(L.pop_front(), r.cx + .5, r.cy + .5)
	# 빈 자리: 작은 장면으로
	var N := ["nook2", "nook1", "nook4", "nook5", "nook3"]; var ni := 0
	for tr in 900:
		if ni >= 9: break
		var x := randi_range(6, W - 7); var y := randi_range(6, res.H - 7); var ok: bool = m.vacant(x + .5, y + .5, 4.4)
		if not ok: continue
		for a in 12: if g.t[int(y + sin(a * TAU / 12) * 4.6) * W + int(x + cos(a * TAU / 12) * 4.6)] == 0: ok = false; break
		if ok and g.t[y * W + x] == 1: m.scene(N[ni % N.size()], x + .5, y + .5); ni += 1
	g.t[sy * W + sx] = 3
	res.t = g.t; res.px = m.px; res.pxb = m.pxb; res.clr = m.clr; res.yards = m.yards; res.lair = Vector2(far.cx + .5, far.cy + .5)
