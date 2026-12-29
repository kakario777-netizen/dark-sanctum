"""활: 겨눈 모습(_r3)에서 시작해 쏘기. 사용: python3 tools/px_bow_job.py <갑옷> <글자>"""
import json, sys
from px_gear_atk_job import O, B, D5, ALL, TO, SEE
t = int(sys.argv[1]); tags = sys.argv[2]; c = json.load(open(f"{O}/g{t}_bow_r3/info.json"))["id"]; T = []
def left(x): return x.replace("right of the screen", "left of the screen").replace("upper right", "upper left").replace("lower right", "lower left").replace("facing right", "facing left")
f = lambda d: SEE[d] + f" He holds the bow at full draw, aiming {TO[d]}. He pulls the string a little further, then lets go: the arrow flies off {TO[d]} and is gone from the picture right away, the bowstring snaps straight, his right hand opens beside his ear. His left arm keeps holding the empty bow out {TO[d]} at the same place for a while. No second arrow. He keeps facing the same way in every frame. Calm simple body movement, only the man and his bow are drawn. Same face, clothes, colors and size."
P = {d: (f(d) if "west" not in d else left(f(d.replace("west", "east")))) for d in ALL}; assert max(map(len, P.values())) <= 1000
T.append({"name": "tmp9_canvas", "path": f"/characters/{c}/canvas", "body": {"image_size": {"width": 160, "height": 160}}})
for i, g in enumerate(tags): T.append({"name": f"tmp9_g{t}_bow_{g}", "stage": 2, "path": "/animate-character", "body": {"character_id": c, "mode": "pixminimax", "animation_name": f"shoot_{g}", "frame_count": 8, "directions": D5, "action_description": "shoots the bow", "direction_prompts": P, "seed": 81000 + i * 17}})
T.append({"name": f"g{t}_bow3_set", "fetch": c, "stage": 3})
json.dump({"par": 4, "tasks": T}, open(f"{B}/pixellab/job.json", "w"), ensure_ascii=False, indent=0); print(len(T))
