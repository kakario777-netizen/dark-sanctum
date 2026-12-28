"""구휼원 몬스터 5종 동작(빠진 방향만 다시)"""
import json, os
B = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
D = ["south", "south-east", "east", "north-east", "north", "north-west", "west", "south-west"]; K = " Keep the character's look, size and colors unchanged. Never turns around, always keeps facing the same direction."
DIE = "is hit, staggers, falls and ends lying flat motionless on the ground."
X = {"smith": ["walks forward in place with very heavy slow iron steps, hammer in hand. Looping walk cycle.", "raises the massive hammer high with both hands and smashes it down in front, then returns to the starting pose.", "is hit, the glowing heart goes dark, the iron body collapses into a flat heap of iron plates on the ground."],
     "matron": ["glides forward in place, the bandaged hands on the back swaying. Looping cycle.", "all the bandaged hands reach forward and claw, then returns to the starting pose. No magic effects drawn.", "is hit, the hands go limp, collapses and ends lying flat on the ground covered by the habit."],
     "vampire": ["walks forward in place, coat swaying. Looping walk cycle.", "slashes with the long claws, then returns to the starting pose.", DIE],
     "doll": ["scurries forward in place with quick small steps, knife in hand. Looping walk cycle.", "stabs quickly with the small knife, then returns to the starting pose.", DIE],
     "arach": ["crawls forward in place moving all eight legs. Looping walk cycle.", "rears up and bites forward with its fangs, then returns to the starting pose.", "is hit, curls its legs and ends lying dead on its back on the ground."]}
T = []
for m, q in X.items():
    cid = json.load(open(f"{B}/pixellab/out/m4_{m}/info.json"))["id"]; f = f"{B}/pixellab/out/m4_{m}_anim/info.json"; have = {}
    if os.path.exists(f): have = {a["display_name"]: (a["animation_group_id"], {z["direction"] for z in a["directions"]}) for a in json.load(open(f))["animations"]}
    n0 = len(T)
    for a, d in zip(("walk", "attack", "die"), q):
        g, got = have.get(a, (None, set())); miss = [z for z in D if z not in got]
        if not miss: continue
        b = {"character_id": cid, "mode": "pixminimax", "animation_name": a, "frame_count": 8, "directions": miss, "action_description": d + K}
        if g: b["animation_group_id"] = g
        T.append({"name": f"tmp_{m}_{a}", "path": "/animate-character", "body": b})
    if len(T) > n0: T.append({"name": f"m4_{m}_anim", "fetch": cid, "stage": 2})
json.dump({"par": 1, "tasks": T}, open(f"{B}/pixellab/job.json", "w"), ensure_ascii=False, indent=0); print(len(T))
