"""위쪽(등 보임) 공격: 끝나는 자세 그림을 지정해 뽑음. 사용: python3 tools/px_gear_key.py <갑옷> <글자> [무기…] ; --state 면 창·양손칼 든 모습 다시"""
import json, os, sys, glob
from PIL import Image
from px_gear_atk_job import O, B, BODY
t = int(sys.argv[1]); tags = sys.argv[2]; T = []; ids = {}; ws = [a for a in sys.argv[3:] if a[0] != "-"]
# 끝 자세를 가져올 곳: 무기 → [애니, 장면]
END = {"axe": ("attack_a", 3), "sword": ("attack_g", 1), "mace": ("attack_b", 3), "axe2": ("attack_c", 2)}
HEAD = {"axe": "axe head", "sword": "blade", "mace": "iron ball", "axe2": "axe blade", "sword2": "blade"}
for w in ws:
    n = f"g{t}_{w}"; q = f"{O}/{n}_anim"; J = json.load(open(q + "/info.json")); ids[w] = J["id"]; W = Image.open(f"{q}/c_rotation_urls_north.png").width; a, f = END[w]
    im = next(Image.open(f"{q}/c_animations_{bi}_directions_{i}_frames_{f}.png").convert("RGBA") for bi, b in enumerate(J["animations"]) for i, x in enumerate(b["directions"]) if b["display_name"] == a and x["direction"] == "north")
    k = Image.new("RGBA", (W, W)); k.paste(im, ((W - im.width) // 2, (W - im.height) // 2)); p = f"pixellab/key/{n}_north_end.png"; k.save(f"{B}/{p}")
    hand = "with both hands" if w.endswith("2") else "in his right hand"
    d = f"Seen exactly from behind, his back to the viewer the whole time. First he pulls the weapon back {hand}, over his right shoulder, so the {HEAD[w]} hangs down behind his back, close to the viewer. Then he swings it over the top, forward and away from the viewer at an enemy standing beyond him at the top of the picture. It ends with the arm stretched away from the viewer and the weapon upright beyond his shoulder, the {HEAD[w]} above the level of his head. The weapon never goes down to his feet and never leaves his hand. He never turns around. Same clothes, hair, colors and size."
    for g in tags: T.append({"name": f"tmp6_{n}_{g}", "stage": 2, "path": "/animate-character", "body": {"character_id": J["id"], "mode": "pixminimax", "animation_name": f"attack_{g}", "frame_count": 8, "directions": ["north"], "action_description": d, "end_frame": p, "seed": 51000 + ord(g) * 13}})
SAME = " Exactly one weapon, the same weapon in every direction. Same man, same bearded face, same hair tied back, same quilted brown leather vest, same bracers, trousers and boots, same colors and body size. Full color pixel art. Nothing else added."
if "--state" in sys.argv:
    T += [{"name": f"g{t}_spear_r3", "path": "/create-character-state", "body": {"character_id": BODY[t], "state_name": f"g{t}_spear", "override_frame_size": {"width": 144, "height": 144}, "seed": 22200, "edit_description": "He holds one spear with both hands at waist height: a brown wooden shaft about as long as he is tall, ending in a silver-grey steel leaf-shaped blade with a sharp pointed tip. The tip points the way he faces. The whole spear is drawn from the sharp tip to the end of the shaft, with empty space around it." + SAME}},
          {"name": f"g{t}_sword2_r", "path": "/create-character-state", "body": {"character_id": BODY[t], "state_name": f"g{t}_sword2", "override_frame_size": {"width": 144, "height": 144}, "seed": 22300, "edit_description": "He holds one long two-handed silver steel greatsword with a brown grip, both hands together on the grip in front of his belt, the long blade slanting down and forward the way he faces, the point near the ground. The blade never covers his face or chest. The whole sword is drawn from pommel to sharp point." + SAME}}]
for w, c in ids.items(): T.append({"name": f"g{t}_{w}_anim", "fetch": c, "stage": 3})
json.dump({"par": 4, "tasks": T}, open(f"{B}/pixellab/job.json", "w"), ensure_ascii=False, indent=0); print(len(T))
