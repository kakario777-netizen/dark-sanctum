"""썩은 굴(첫 던전) 그림 요청서. 크기는 주인공 60도트 기준. 결과는 pixellab/out/c1_*"""
import json, os
B = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
ST = ", grim dark gothic fantasy cave, damp and grimy, desaturated dark brown and cold grey, gritty shading, single prop on plain empty background, fully inside the frame"
W = "natural cave wall rock formation, tall rugged vertical cliff face of dark brown grey stone with deep cracks and ledges, flat wide base, jagged top"
L = [  # 이름, 설명, 폭, 높이, 시점
("wall_a", W, 100, 124, "side"), ("wall_b", W + ", hanging roots and moss", 100, 128, "side"),
("wall_c", W + ", water trickling down, wet shine", 92, 120, "side"), ("wall_d", W + ", small dark hollow with a human skull inside", 104, 124, "side"),
("wall_e", W + ", narrow, split by a big vertical fissure", 72, 128, "side"), ("wall_f", W + ", broad layered slabs of rock", 128, 120, "side"),
("rim_a", "low wide heap of dark jagged cave rocks", 88, 40, "side"), ("rim_b", "single dark jagged low cave boulder", 52, 36, "side"), ("rim_c", "low row of dark broken cave stones", 72, 32, "side"),
("stal_a", "group of three tall pointed cave stalagmites of different heights, grey brown stone", 64, 100, "side"), ("stal_b", "single medium cave stalagmite, wet stone", 36, 64, "side"), ("stal_c", "cluster of small broken stalagmites", 60, 44, "side"),
("column", "massive natural cave column, stalactite and stalagmite grown together, thick at the top and bottom, narrow in the middle", 72, 156, "side"),
("exit", "cave exit, rough stone steps leading up into a bright rocky opening with pale daylight shining through, surrounded by jagged rocks", 128, 128, "low top-down"),
("mush_a", "giant cave mushrooms with softly glowing pale teal caps, three of different sizes", 72, 76, "side"), ("mush_b", "small cluster of glowing pale teal cave mushrooms", 40, 32, "side"), ("mush_c", "tall sickly glowing green cave mushroom with drooping cap", 48, 72, "side"),
("ribs", "giant beast ribcage skeleton lying on the ground, huge curved rib bones", 128, 84, "low top-down"), ("bonepile", "big mound of gnawed bones and skulls", 96, 64, "low top-down"),
("throne", "crude demon throne made of giant bones and skulls with horns, torn red fur on the seat", 92, 112, "low top-down"), ("idol", "crude stone demon idol with horned skull head and glowing red eyes, blood stains, small bowls at the base", 60, 100, "side"),
("ritual", "flat ritual circle drawn with blood on the ground, runes, small burning candles around the edge, seen from above at an angle", 144, 76, "low top-down"),
("brazier", "iron brazier on three legs with burning orange coals and fire", 40, 60, "side"), ("candles", "cluster of melted burning candles on a skull", 32, 32, "side"),
("meatrack", "wooden rack with hanging bloody animal carcasses and meat hooks", 100, 92, "side"), ("shackled", "skeleton shackled with chains to a wooden post", 44, 84, "side"),
("support", "old wooden mine support frame, two thick posts and a crossbeam, cracked, front view", 104, 108, "side"), ("minecart", "rusty overturned mine cart spilling dark ore rocks", 88, 64, "low top-down"), ("rubble", "pile of collapsed cave rubble with broken wooden beams sticking out", 112, 76, "low top-down"), ("tools", "rusty pickaxe and shovel leaning on a small rock with an old lantern", 48, 48, "side"),
("cocoon", "human sized corpse wrapped in thick grey spider silk cocoon lying on the ground", 68, 44, "low top-down"), ("web", "thick torn grey spider web stretched between two rocks", 88, 72, "side"),
("eggs", "clump of slimy pale rotten egg sacs with dark veins", 64, 48, "low top-down"), ("moss", "small patch of damp dark green moss and tiny ferns", 40, 28, "side"), ("pebbles", "a few small scattered dark cave stones", 40, 24, "low top-down"),
("hides", "bed made of filthy animal hides and straw with gnawed bones", 88, 56, "low top-down"),
]
T = [{"name": "c1_" + n, "path": "/create-image-pixen", "body": {"description": d + ST, "image_size": {"width": w, "height": h}, "outline": "single color black outline", "detail": "highly detailed", "no_background": True, "view": v, "seed": 1300 + i}} for i, (n, d, w, h, v) in enumerate(L)]
T.append({"name": "c1_tiles", "path": "/create-tiles-pro", "body": {"description": "1). damp dark brown cave stone floor 2). cracked dark grey cave rock floor with small pebbles 3). dark cave floor with patches of green moss 4). very dark rough rock surface seen from above, almost black 5). dark red rotten flesh-like slimy corrupted ground 6). still black green cave water, muted grim dark fantasy, low contrast", "tile_type": "isometric", "tile_size": 52, "tile_view_angle": 30, "tile_depth_ratio": 0.0, "outline_mode": "segmentation"}})
C = lambda n, d, s: {"name": "m1_" + n, "path": "/create-character-v3", "body": {"description": "chibi pixel art monster, super deformed about 2 heads tall, big head, short stubby body. " + d + ", dark fantasy, gritty, muted dark colors, clean dark outline", "n_directions": 8, "image_size": {"width": s, "height": s}, "view": "low top-down"}}
T += [C("brute", "hulking hairy cave beast like a filthy yeti ape, matted dark brown fur, huge arms and claws, small angry red eyes, tusks, broad shoulders, bigger and heavier than a human", 80),
      C("shaman", "small hunched ash demon goblin shaman, dark crimson skin, big horned beast skull worn as a headdress, tattered dark robe with bone charms, glowing yellow eyes, holding a gnarled wooden staff topped with a skull", 64)]
assert all(w % 4 == 0 and h % 4 == 0 for _, _, w, h, _ in L if not (w < 32 or h < 32)), [n for n, _, w, h, _ in L if w % 4 or h % 4]
T = [t for t in T]
for t in T:
    z = t["body"].get("image_size")
    if z and min(z["width"], z["height"]) < 32: z["height"] = 32
json.dump({"par": 6, "tasks": T}, open(f"{B}/pixellab/job.json", "w"), ensure_ascii=False, indent=0); print(len(T))
