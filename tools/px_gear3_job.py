"""무기 공격을 입체 동작 하나에서 8방향 모두 그림(skeleton-v3). 사용: python3 tools/px_gear3_job.py <갑옷 단계> [무기…]"""
import json, os, sys
B = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); O = f"{B}/pixellab/out"
D = ["south", "south-east", "east", "north-east", "north", "north-west", "west", "south-west"]
BODY = {0: "4ef9620a-8ab1-45ee-bbfd-7028853cfdc9", 1: "951f114d-2dc3-4698-bbe6-cf804ab059fa", 2: "8284f06e-1020-4c33-96d4-7ea2b4996e56", 3: "0ab3a9ae-c495-491a-bcdb-fd1ac681e9c9"}
R = " Feet stay planted, body keeps facing straight ahead."
M = {
 "fist":  {"stab": "right straight punch: pulls the right fist back to the hip, punches the right fist straight forward at chest height with the arm fully extended, then returns to standing." + R},
 "axe":   {"chop": "one-handed axe chop: raises the right arm with the axe above the head, chops straight down in front to knee height, then returns to standing." + R},
 "sword": {"slash": "one-handed sword slash: draws the right arm back to the right side at shoulder height, slashes once horizontally across the front to the left side, then returns to standing." + R},
 "mace":  {"chop": "one-handed mace smash: raises the right arm with the mace above the right shoulder, smashes straight down in front to waist height, then returns to standing." + R},
 "axe2":  {"chop": "two-handed axe slam: both hands lift the big axe high above the head, slam it straight down in front to the ground bending the knees, then return to standing." + R},
 "sword2":{"slash": "two-handed greatsword swing: both hands draw the sword back over the right shoulder, swing it once in a wide diagonal cut down across the front to the left side, then return to standing." + R},
 "spear": {"stab": "two-handed spear thrust: both hands hold the spear level at waist height pointing straight ahead, pull it back, thrust it far straight forward with a forward lunge of the front leg, then return to standing."},
 "bow":   {"shoot": "archery: extends the left arm with the bow straight forward at shoulder height aiming straight ahead, pulls the right hand back to the cheek, holds, releases with the right hand moving back, then lowers the bow." + R},
 "jav":   {"throw": "javelin throw: raises the right hand with the javelin beside the head, the arm drawn back, then hurls it straight forward overhead with the right arm fully extended ahead, then returns to standing." + R,
           "stab": "one-handed spear stab: holds the javelin level at waist height in the right hand pointing straight ahead, pulls it back, stabs it straight forward with the arm fully extended, then returns to standing." + R}}
t = int(sys.argv[1]); T = []
for w in sys.argv[2:] or list(M):
    n = f"g{t}_{w}"; src = next((s for s in (n + "_r", n) if os.path.exists(f"{O}/{s}/info.json")), None); cid = BODY[t] if w == "fist" else json.load(open(f"{O}/{src}/info.json"))["id"]
    for a, d in M[w].items(): T.append({"name": f"tmp3_{n}_{a}", "path": "/animate-character", "body": {"character_id": cid, "mode": "skeleton-v3", "animation_name": "s3_" + a, "frame_count": 9, "directions": D, "action_description": d}})
    T.append({"name": n + "_anim", "fetch": cid, "stage": 2})
json.dump({"par": 2, "tasks": T}, open(f"{B}/pixellab/job.json", "w"), ensure_ascii=False, indent=0); print(len(T))
