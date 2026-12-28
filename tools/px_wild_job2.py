"""2차: 몬스터 7종 걷기·공격·쓰러짐(빠진 방향이 있으면 다시 돌리면 그 방향만) + 다시 뽑는 소품 + 우두머리 둘"""
import json, os, re
B = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
S1 = open(f"{B}/tools/px_wild_job.py").read(); ST = re.search(r'ST = "(.*)"', S1)[1]
D = ["south", "south-east", "east", "north-east", "north", "north-west", "west", "south-west"]; K = " Keep the character's look, size and colors unchanged. Never turns around, always keeps facing the same direction."
DIE = "is hit, staggers, falls and ends lying flat motionless on the ground."
BOW = "raises the bow, draws the string, shoots, then returns to the starting pose. No arrow in flight, no magic effects drawn."
X = {"archer": ["walks forward in place with a careful step, bow in hand. Looping walk cycle.", BOW, DIE],
     "goat": ["walks forward in place with heavy hoof steps, holding the polearm. Looping walk cycle.", "swings the polearm in one wide heavy slash in front, then returns to the starting pose. No magic effects drawn.", DIE],
     "crow": ["hops forward in place flapping its ragged wings. Looping cycle.", "lunges its beak forward to peck, wings spread, then returns to the starting pose.", "is hit, feathers fly, falls and ends lying flat dead on the ground with wings spread."],
     "skarcher": ["walks forward in place with stiff rattling skeleton steps, bow in hand. Looping walk cycle.", BOW, "is hit, falls apart and collapses into a flat pile of bones on the ground."],
     "skmage": ["glides forward in place, robe swaying. Looping walk cycle.", "raises the bony hand with the ember high, thrusts it forward, then returns to the starting pose. No projectile drawn.", "is hit, falls apart and collapses into a flat pile of bones and cloth on the ground."],
     "afflicted": ["shuffles forward in place, hunched, long arms swinging. Looping walk cycle.", "clutches its head, throws its head back and screams, then returns to the starting pose. No effects drawn.", DIE],
     "mayor": ["walks forward in place with heavy slow steps, torch club in hand. Looping walk cycle.", "raises the burning torch club high and smashes it down in front, then returns to the starting pose.", DIE],
     "stargazer": ["walks forward in place, robe swaying, staff in hand. Looping walk cycle.", "raises the star staff and thrusts it forward, then returns to the starting pose. No projectile drawn.", DIE],
     "wraith": ["floats forward in place, shroud waving. Looping cycle.", "reaches out with both claw hands, then returns to the starting pose.", "shrinks and dissolves into thin wisps of fading mist on the ground."]}
T = []
for m, q in X.items():
    if not os.path.exists(f"{B}/pixellab/out/m3_{m}/info.json"): continue
    cid = json.load(open(f"{B}/pixellab/out/m3_{m}/info.json"))["id"]; f = f"{B}/pixellab/out/m3_{m}_anim/info.json"; have = {}
    if os.path.exists(f): have = {a["display_name"]: (a["animation_group_id"], {z["direction"] for z in a["directions"]}) for a in json.load(open(f))["animations"]}
    n0 = len(T)
    for a, d in zip(("walk", "attack", "die"), q):
        g, got = have.get(a, (None, set())); miss = [z for z in D if z not in got]
        if not miss: continue
        b = {"character_id": cid, "mode": "pixminimax", "animation_name": a, "frame_count": 8, "directions": miss, "action_description": d + K}
        if g: b["animation_group_id"] = g
        T.append({"name": f"tmp_{m}_{a}", "path": "/animate-character", "body": b})
    if len(T) > n0: T.append({"name": f"m3_{m}_anim", "fetch": cid, "stage": 2})
NB = ", object only, no ground tile, no base plate, no grass"
for i, (n, d, w, h, v) in enumerate([("boulder_c", "big round cracked pale grey boulder", 88, 68, "side"), ("mangrove_b", "twisted dark swamp tree with exposed tangled roots and hanging dark moss", 136, 160, "side"), ("tunnel_b", "dark rocky earth mound with a timber framed black tunnel opening in front, small hanging lantern", 148, 124, "side"), ("minegate_b", "pile of big dark rocks with a broken wooden mine door frame and black opening in front", 152, 124, "side"),
      ("fire_c", "wooden cottage completely on fire, black charred walls, huge orange flames covering the roof", 132, 148, "low top-down"), ("icecol", "thick ice pillar formation, pale blue icicle stalagmites grown together", 72, 116, "side"), ("icicles", "cluster of sharp pale blue ice stalagmites", 60, 60, "side"), ("reed_b", "tall thin dry pale reeds, sparse", 44, 60, "side"), ("ember", "small pile of grey ash with glowing embers", 40, 40, "low top-down"), ("ladder", "tall wooden ladder standing upright leaning on a heap of rocks, rope tied on top", 64, 116, "side")]):
    if not os.path.exists(f"{B}/pixellab/out/e1_{n}"): T.append({"name": "e1_" + n, "path": "/create-image-pixen", "body": {"description": d + NB + ST, "image_size": {"width": w, "height": h}, "outline": "single color black outline", "detail": "highly detailed", "no_background": True, "view": v, "seed": 5200 + i}})
for n, d, s in (("mayor", "huge fat undead village headman, charred skin with glowing ember cracks, burnt rich brown coat, golden chain of office, holding a big burning torch club", 84), ("stargazer", "pale adult noblewoman astrologer ghoul, long dark blue high collared star embroidered robe covering the whole body, tall pointed headdress, glowing amber eyes, holding a star shaped staff", 76)):
    if not os.path.exists(f"{B}/pixellab/out/m3_{n}"): T.append({"name": "m3_" + n, "path": "/create-character-v3", "body": {"description": "chibi pixel art, super deformed about 2 heads tall, big head, short stubby body. " + d + ", dark fantasy, gritty, muted dark colors, clean dark outline", "n_directions": 8, "image_size": {"width": s, "height": s}, "view": "low top-down"}})
json.dump({"par": 1, "tasks": T}, open(f"{B}/pixellab/job.json", "w"), ensure_ascii=False, indent=0); print(len(T))
