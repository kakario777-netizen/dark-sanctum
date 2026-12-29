"""한 손 무기 아래쪽 공격: 궤적이 오른쪽으로 새지 않고 한가운데 적에게 떨어지게. 사용: python3 tools/px_gear_south_job.py <갑옷> <글자>"""
import json, sys
from px_gear_atk_job import O, B, ALL, K
t = int(sys.argv[1]); tags = sys.argv[2]; T = []; ids = {}
N = {"axe": ("the hand axe", "axe head"), "sword": ("the sword", "sword point"), "mace": ("the mace", "spiked iron ball")}
for w, (a, e) in N.items():
    q = f"{O}/g{t}_{w}_anim"; ids[w] = json.load(open(q + "/info.json"))["id"]
    x = f"He faces the viewer. The enemy stands right in front of him, in the middle of the picture just below his feet. He raises {a} high above the middle of his head in his right hand, then brings it straight down the center line of his body toward the viewer, like splitting a log. At the hit he bends forward, his right arm crosses to the middle, and {a} points straight down at the bottom center of the picture: the {e} ends exactly below his belt, lower than his feet. The swing stays on the center line, never to the left or right side. Then he stands as at the start." + K
    for i, g in enumerate(tags): T.append({"name": f"tmp10_{w}_{g}", "path": "/animate-character", "body": {"character_id": ids[w], "mode": "pixminimax", "animation_name": f"attack_{g}", "frame_count": 8, "directions": ["south"], "action_description": x, "seed": 91000 + i * 17}})
for w, c in ids.items(): T.append({"name": f"g{t}_{w}_anim", "fetch": c, "stage": 2})
json.dump({"par": 4, "tasks": T}, open(f"{B}/pixellab/job.json", "w"), ensure_ascii=False, indent=0); print(len(T))
