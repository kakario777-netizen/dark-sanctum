"""위쪽(등 보임) 공격: 머리 너머를 오른쪽→왼쪽으로 크게 쓸어 벰. 사용: python3 tools/px_gear_north_job.py <갑옷> <글자> [무기…]"""
import json, sys
from px_gear_atk_job import O, B, BODY
t = int(sys.argv[1]); tags = sys.argv[2]; ws = sys.argv[3:] or ["axe", "sword", "mace", "axe2", "sword2", "fist"]; T = []; ids = {}
N = {"axe": ("the hand axe", "his right hand"), "sword": ("the sword", "his right hand"), "mace": ("the mace", "his right hand"), "axe2": ("the big battle axe", "both hands"), "sword2": ("the greatsword", "both hands")}
S = " Seen exactly from behind in every frame: his back and the back of his head face the viewer, he never turns around and his face is never visible. Same clothes, hair, colors and size."
for w in ws:
    ids[w] = c = BODY[t] if w == "fist" else json.load(open(f"{O}/g{t}_{w}_anim/info.json"))["id"]
    if w == "fist": x = "The enemy stands beyond him at the top of the picture. He pulls his right fist back low beside his right hip, then punches hard upward, away from the viewer: his right arm stretches straight up along the right side of his head, the fist ends clearly visible above his right shoulder, higher than the top of his head. He leans into the punch, then lowers the arm and stands as at the start. Empty hands." + S
    else:
        a, h = N[w]
        x = f"The enemy stands beyond him at the top of the picture. He twists his shoulders and pulls {a} far back to the right side with {h}, elbow out. Then he swings it in one wide powerful sweep over the top, from the right side across to the left side, away from the viewer: a big white crescent slash arc curves above his head from right to left, high over the enemy. The swing ends with {a} stretched out to the upper left, above his left shoulder, fully visible beside his head, body leaning into it, one foot forward. He holds that end pose for a moment, then returns to the starting pose. {a.capitalize()} stays in {h}." + S
    assert len(x) <= 1000, len(x)
    for i, g in enumerate(tags): T.append({"name": f"tmp11_{w}_{g}", "path": "/animate-character", "body": {"character_id": c, "mode": "pixminimax", "animation_name": f"attack_{g}", "frame_count": 8, "directions": ["north"], "action_description": x, "seed": 95000 + ord(g) * 13}})
for w, c in ids.items(): T.append({"name": f"g{t}_{w}_anim", "fetch": c, "stage": 2})
json.dump({"par": 4, "tasks": T}, open(f"{B}/pixellab/job.json", "w"), ensure_ascii=False, indent=0); print(len(T))
