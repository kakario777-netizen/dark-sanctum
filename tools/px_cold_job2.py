"""서리 평원 2차: 몬스터 넷의 걷기·공격·쓰러짐 (빠진 방향이 있으면 다시 돌리면 그 방향만)"""
import json, os
B = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
D = ["south", "south-east", "east", "north-east", "north", "north-west", "west", "south-west"]; K = " Keep the character's look, size and colors unchanged. Never turns around, always keeps facing the same direction."
DIE = "is hit, staggers, falls and ends lying flat motionless on the ground."
X = {"rogue": ["walks forward in place with a low prowling step, sword ready. Looping walk cycle.", "swings the short sword in one fast slash in front, then returns to the starting pose. No magic effects drawn.", DIE],
     "lancer": ["walks forward in place, holding the spear with both hands. Looping walk cycle.", "thrusts the long spear straight forward with both hands, then pulls it back to the starting pose. No magic effects drawn.", DIE],
     "skel": ["walks forward in place with stiff rattling skeleton steps, shield up. Looping walk cycle.", "chops down with the rusty sword in front, then returns to the starting pose.", "is hit, falls apart and collapses into a flat pile of bones on the ground."],
     "raven": ["walks forward in place, cloak swaying, bow in hand. Looping walk cycle.", "raises the black longbow, draws the string, shoots, then returns to the starting pose. No arrow in flight, no magic effects drawn.", DIE]}
T = []
for m, q in X.items():
    cid = json.load(open(f"{B}/pixellab/out/m2_{m}/info.json"))["id"]; f = f"{B}/pixellab/out/m2_{m}_anim/info.json"; have = {}
    if os.path.exists(f): have = {a["display_name"]: (a["animation_group_id"], {z["direction"] for z in a["directions"]}) for a in json.load(open(f))["animations"]}
    for a, d in zip(("walk", "attack", "die"), q):
        g, got = have.get(a, (None, set())); miss = [z for z in D if z not in got]
        if not miss: continue
        b = {"character_id": cid, "mode": "pixminimax", "animation_name": a, "frame_count": 8, "directions": miss, "action_description": d + K}
        if g: b["animation_group_id"] = g
        T.append({"name": f"tmp_{m}_{a}", "path": "/animate-character", "body": b})
    T.append({"name": f"m2_{m}_anim", "fetch": cid, "stage": 2})
json.dump({"par": 1, "tasks": T}, open(f"{B}/pixellab/job.json", "w"), ensure_ascii=False, indent=0); print(len(T), sum(len(t["body"]["directions"]) for t in T if "body" in t))
