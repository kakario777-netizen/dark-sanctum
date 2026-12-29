"""무기 공격 고치기: 칸 넓히기(무료) + 위·오른쪽 위로 제대로 때리기 + 잘린 방향 다시. 사용: python3 tools/px_gear_fix_job.py <갑옷> <글자>"""
import json, os, sys
from px_gear_atk_job import O, B, ALL, BODY, TO, SEE, K, M
t = int(sys.argv[1]); tags = sys.argv[2]; T = []; ids = {}
SIZE = {"axe": 128, "sword": 128, "mace": 128, "bow": 128, "jav": 128, "axe2": 192, "sword2": 192}
def cid(w):
    n = f"g{t}_{w}"; s = next(s for s in (n + "_r2", n + "_r", n) if os.path.exists(f"{O}/{s}/info.json")); return json.load(open(f"{O}/{s}/info.json"))["id"]
NAME = {"axe": ("the hand axe", "in the right hand", "axe head"), "sword": ("the sword", "in the right hand", "sword point"), "mace": ("the mace", "in the right hand", "spiked iron ball"),
        "axe2": ("the big axe", "with both hands", "axe blade"), "sword2": ("the greatsword", "with both hands", "sword point"), "jav": ("the javelin", "in the right hand", "steel tip")}
def up(w, d):                                             # 등을 보이고 화면 위쪽의 적을 침
    a, h, e = NAME[w]; p = "TOP" if d == "north" else "UPPER RIGHT corner"; s = "straight up" if d == "north" else "up and to the right"
    if d == "north": who = "Seen exactly from behind: his back stays flat to the viewer in every frame, the back of his head and both shoulders visible, never a side view."
    else: who = "Seen from behind, he faces the upper right, his face hidden."
    act = f"jabs {a} {h} forward" if w == "jav" else f"raises {a} high {h}, then strikes forward"
    return f"{who} The enemy stands in front of him, at the {p} of the picture. He {act} away from the viewer at that enemy. At the hit his arms reach away from the viewer and {a} points {s}: the {e} ends beyond him, level with the top of his head or higher, on the far side of his body, never down by his feet, never in front of his legs. He holds that pose for a moment, then stands as at the start. {a.capitalize()} always stays in his hand." + K
def add(w, a, dirs, over, tg):
    ids[w] = c = cid(w); P = {}
    for d in ALL:
        e = d.replace("west", "east"); x = over.get(e) or (SEE[e] + " " + M[f"{w}:{a}"].format(to=TO[e]) + K)
        P[d] = x if d == e else x.replace("right of the screen", "left of the screen").replace("upper right", "upper left").replace("UPPER RIGHT", "UPPER LEFT").replace("lower right", "lower left").replace("to the right", "to the left").replace("facing right", "facing left")
        assert len(P[d]) <= 1000, len(P[d])
    for g in tg: T.append({"name": f"tmp5_g{t}_{w}_{a}_{g}", "stage": 2, "path": "/animate-character", "body": {"character_id": c, "mode": "pixminimax", "animation_name": f"{a}_{g}", "frame_count": 8, "directions": dirs, "action_description": M[f"{w}:{a}"].format(to="forward"), "direction_prompts": P, "seed": 41000 + ord(g) * 11}})
for w, z in SIZE.items(): T.append({"name": f"tmp5_canvas_{w}", "path": f"/characters/{cid(w)}/canvas", "body": {"image_size": {"width": z, "height": z}}})
if t == 1 and not os.path.exists(f"{O}/g1_spear_r2/info.json"):
    T.append({"name": "g1_spear_r2", "path": "/create-character-state", "body": {"character_id": BODY[t], "state_name": f"g{t}_spear", "override_frame_size": {"width": 208, "height": 208}, "seed": 22100,
      "edit_description": "He holds one wooden spear with both hands at waist height. The spear is about as long as he is tall and ends in a pointed steel leaf-shaped blade with a sharp tip. The tip points the way he faces. The whole spear is drawn, from the sharp point to the end of the shaft, with empty space around it. Exactly one spear, the same spear in every direction. Same man, same face, hair, clothes, colors, body size and standing pose."}})
for w in ("axe", "sword", "mace", "axe2", "sword2"): add(w, "attack", ["north", "north-east"], {d: up(w, d) for d in ("north", "north-east")}, tags)
add("jav", "attack", ["north"], {"north": up("jav", "north")}, tags[:3])
add("axe2", "attack", ["south"], {}, [chr(ord(g) + 6) for g in tags[:3]]); add("sword2", "attack", ["south-east"], {}, [chr(ord(g) + 6) for g in tags[:3]])
M["bow:attack"] = M["bow:attack"].replace(" The arrow is not drawn after release.", " He uses one thin plain wooden arrow with small grey feathers and a small grey tip. After the release the arrow is gone.")
add("bow", "attack", ["south", "south-east", "east", "north-east", "north"], {}, tags[:3])
for w, c in ids.items(): T.append({"name": f"g{t}_{w}_anim", "fetch": c, "stage": 3})
json.dump({"par": 3, "tasks": T}, open(f"{B}/pixellab/job.json", "w"), ensure_ascii=False, indent=0); print(len(T))
