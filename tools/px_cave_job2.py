"""썩은 굴 2차: '동굴'이라는 말이 테두리를 만들어서 뺀 소품, 이어 붙일 바위 벽 무늬, 몬스터 동작"""
import json, os
B = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); cid = lambda f: json.load(open(f'{B}/pixellab/out/{f}/info.json'))['id']
ST = ", dark fantasy game item sprite, isolated single object floating on empty background, no frame, no border, no scenery, weathered, muted dark colors, gritty shading"
L = [("stal_a", "three tall pointed stone spikes of different heights growing from the ground, grey brown stone", 64, 100, "side"),
("mush_a", "three giant mushrooms with softly glowing pale teal caps, different sizes, thick stems", 72, 72, "side"), ("mush_b", "tiny cluster of five small glowing pale teal mushrooms", 36, 32, "side"),
("rim_b", "single dark jagged boulder", 48, 36, "low top-down"), ("rim_c", "wide low row of dark broken stones and boulders", 84, 40, "low top-down"), ("rim_d", "two rough dark grey brown boulders leaning on each other", 64, 48, "low top-down"),
("minecart", "rusty overturned mine cart with iron wheels spilling dark ore rocks", 84, 60, "low top-down"), ("candles", "three melted burning white candles standing on a human skull", 32, 36, "side"),
("ritual", "blood red magic circle with a star and runes painted flat on the floor, wide flattened ellipse, small burning candles around its edge", 148, 84, "low top-down"),
("hides", "messy heap of filthy brown animal furs and straw used as a bed, gnawed bones", 84, 52, "low top-down"), ("bonepile", "big mound of gnawed bones and skulls", 88, 60, "side"),
("roots", "bundle of long thin dead tree roots hanging straight down", 48, 72, "side"), ("drip", "tall pointed stone spike pair, wet dark stone", 44, 72, "side"), ("bigrock", "huge rough dark brown grey rock outcrop, cracked, irregular top", 104, 100, "side"), ("bigrock2", "tall rough dark brown grey rock outcrop with ledges, irregular pointed top", 84, 120, "side")]
T = [{"name": "c1_" + n, "path": "/create-image-pixen", "body": {"description": d + ST, "image_size": {"width": w, "height": h}, "outline": "single color black outline", "detail": "highly detailed", "no_background": True, "view": v, "seed": 2100 + i}} for i, (n, d, w, h, v) in enumerate(L)]
R = "flat front view texture of a rugged natural rock cliff face filling the whole image edge to edge, dark brown grey stone, deep irregular vertical cracks, broken ledges and bulging boulders, no sky, no ground, no objects, no bricks, dark fantasy, muted, gritty"
for i, x in enumerate(["", ", patches of moss and thin roots", ", wet dark streaks"]): T.append({"name": f"c1_face{i}", "path": "/create-image-pixen", "body": {"description": R + x, "image_size": {"width": 256, "height": 128}, "outline": "lineless", "detail": "highly detailed", "no_background": False, "view": "side", "seed": 2200 + i}})
D = ["south", "south-east", "east", "north-east", "north", "north-west", "west", "south-west"]; K = " Keep the character's look, size and colors unchanged. Never turns around, always keeps facing the same direction."
def an(m, a, d): T.append({"name": f"tmp_{m}_{a}", "path": "/animate-character", "body": {"character_id": cid("m1_" + m), "mode": "pixminimax", "animation_name": a, "frame_count": 8, "directions": D, "action_description": d + K}})
an("brute", "walk", "walks forward in place with heavy lumbering ape steps, shoulders rolling, long arms swinging. Looping walk cycle.")
an("brute", "attack", "raises both huge fists above the head and smashes them down hard on the ground in front, then returns to the starting pose.")
an("brute", "die", "is hit, staggers, falls heavily and ends lying flat motionless on the ground.")
an("shaman", "walk", "walks forward in place hunched, leaning on the staff, robe swaying. Looping walk cycle.")
an("shaman", "attack", "raises the skull staff high with one hand, thrusts it forward to cast a spell, then returns to the starting pose. No projectile, no magic effects drawn.")
an("shaman", "die", "is hit, drops the staff, collapses and ends lying flat motionless on the ground.")
T += [{"name": f"m1_{m}_anim", "fetch": cid("m1_" + m), "stage": 2} for m in ("brute", "shaman")]
json.dump({"par": 6, "tasks": T}, open(f"{B}/pixellab/job.json", "w"), ensure_ascii=False, indent=0); print(len(T))
