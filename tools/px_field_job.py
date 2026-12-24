"""핏빛 황야 그림 요청서. 크기는 주인공 60도트 기준"""
import json, os
B = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
ST = ", grim dark gothic fantasy, weathered and grimy, desaturated earthy browns and cold iron grey, gritty shading, single prop on plain empty background, fully inside the frame"
L = [  # 이름, 설명, 폭, 높이, 시점
("wreck", "smashed overturned merchant wagon lying on its side, broken wooden wheel, torn canvas, splintered planks", 140, 104, "low top-down"),
("wheel", "broken wooden wagon wheel lying flat with missing spokes", 44, 32, "low top-down"),
("gibbet", "tall wooden gallows post with an iron cage hanging from it, a skeleton inside the cage", 76, 116, "side"),
("hut", "primitive demon hut made of animal hides, bones and tusks, dark round doorway in front, horned skull above the door", 112, 100, "low top-down"),
("spikes", "crude totem of three severed skulls impaled on one tall wooden spike with red rags", 40, 88, "side"),
("ruin", "burned down stone cottage ruin, collapsed roof beams, half standing charred walls, empty doorway", 188, 148, "low top-down"),
("scarecrow", "creepy scarecrow with sackcloth head, straw hat, ragged coat on a wooden cross", 60, 88, "side"),
("wheat", "clump of tall dead dry wheat stalks", 48, 44, "side"),
("grave_a", "old cracked rounded tombstone with moss and a small dirt mound in front", 40, 48, "low top-down"),
("grave_b", "leaning stone cross grave marker, cracked", 36, 52, "low top-down"),
("grave_c", "crude wooden cross grave tied with rope, helmet hanging on it", 36, 52, "low top-down"),
("coffin", "broken open wooden coffin half buried in dirt, bones inside", 72, 48, "low top-down"),
("pillar_a", "tall ancient stone pillar, cracked and mossy, broken top", 44, 104, "side"),
("pillar_b", "short broken ancient stone pillar stump with rubble at its base", 52, 52, "low top-down"),
("arch", "ruined ancient stone archway, two pillars with broken arch, moss and dead vines", 144, 136, "side"),
("statue", "broken stone statue of a hooded knight with missing head, on a square pedestal, moss", 60, 104, "side"),
("swords", "three rusty swords stuck in the ground, one with a torn red cloth", 48, 52, "side"),
("shields", "small pile of broken shields, a dented helmet and a snapped spear on the ground", 60, 44, "low top-down"),
("skeleton", "human skeleton lying on the ground in rusty armor remains", 64, 40, "low top-down"),
("skulls", "small heap of human skulls and bones", 48, 36, "low top-down"),
("warbanner", "torn dark red war banner on a tilted broken pole stuck in the ground", 56, 100, "side"),
("crow", "single black crow standing on the ground, side view", 32, 32, "side"),
("reeds", "clump of tall swamp reeds and cattails", 44, 52, "side"),
("cave", "rocky hill mound with a big dark cave entrance in the front, jagged rocks like teeth around the opening, roots hanging", 212, 168, "side"),
("rocks", "cluster of three mossy grey boulders of different sizes", 104, 76, "side"),
("spire", "tall jagged dark rock spire", 64, 116, "side"),
("deadbush", "leafless thorny dead bush, dark brown twigs", 52, 44, "side"),
("heath_a", "small tuft of dark crimson red heather grass", 36, 32, "side"),
("heath_b", "low clump of rusty red dry grass blades", 40, 28, "side"),
("bramble", "wide tangled bramble bush with dark red berries and thorns", 76, 52, "side"),
("tree_hang", "huge twisted leafless dead tree with bare black branches, two ropes hanging from a branch", 184, 192, "side"),
("tree_red", "old crooked tree with sparse blood red autumn leaves, dark trunk, visible roots", 168, 184, "side"),
("wall", "low broken fieldstone wall segment, mossy stacked stones, long horizontal, front view", 112, 48, "side"),
("rail", "old broken wooden rail fence segment with two posts and two crossbars, front view", 84, 48, "side"),
("haystack", "old rotten haystack with a pitchfork stuck in it", 84, 72, "low top-down"),
("altar", "small bloody stone altar with candles and dark red stains", 80, 64, "low top-down"),
("nest", "cracked pile of giant eggs and bones covered in sticky dark goo", 72, 52, "low top-down"),
("signold", "old crooked wooden road signpost with two blank arrow boards and a hanging skull", 48, 80, "side"),
]
T = [{"name": "f1_" + n, "path": "/create-image-pixen", "body": {"description": d + ST, "image_size": {"width": w, "height": h}, "outline": "single color black outline", "detail": "highly detailed", "no_background": True, "view": v, "seed": 700 + i}} for i, (n, d, w, h, v) in enumerate(L)]
T.append({"name": "f1_tiles", "path": "/create-tiles-pro", "body": {"description": "1). dark crimson red heath moss ground 2). dark rusty red dry grass ground 3). dark forest floor with rotting brown leaves 4). black burnt ash ground with grey cinders 5). still dark murky swamp water 6). dark brown wet mud with small puddles, muted grim dark fantasy, low contrast", "tile_type": "isometric", "tile_size": 52, "tile_view_angle": 30, "tile_depth_ratio": 0.0, "outline_mode": "segmentation"}})
json.dump({"par": 6, "tasks": T}, open(f"{B}/pixellab/job.json", "w"), ensure_ascii=False, indent=0); print(len(T), [ (t["name"]) for t in T if t["body"].get("image_size") and (t["body"]["image_size"]["width"]%4 or t["body"]["image_size"]["height"]%4)])
