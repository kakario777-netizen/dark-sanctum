"""투창: 든 모습(_r3)으로 서기·걷기·함성·찌르기, 겨눈 모습(_r4)에서 시작해 던지기. 활: 겨눈 모습 주문. 사용: python3 tools/px_jav_job.py <갑옷> <글자>"""
import json, os, sys
from PIL import Image
import px_gear_atk_job as J
O, B, D5, ALL, TO, SEE, K, BODY = J.O, J.B, J.D5, J.ALL, J.TO, J.SEE, J.K, J.BODY
t = int(sys.argv[1]); tags = sys.argv[2]; T = []
r3 = json.load(open(f"{O}/g{t}_jav_r3/info.json"))["id"]; r4 = json.load(open(f"{O}/g{t}_jav_r4/info.json"))["id"]
KK = " Keep the look, weapon, size and colors unchanged. Never turns around, always keeps facing the same direction. No trails, no effects."
CALM = " He keeps facing the same way in every frame. Calm simple body movement, only the man and his javelin are drawn. Same face, clothes, colors and size."
AN = {"breathe": "stands in place holding the javelin still at the hip and breathes calmly, chest and shoulders moving slightly. Looping idle cycle.", "walk": "walks forward in place at a brisk pace, the javelin held level at the hip in the same grip. Looping walk cycle.",
      "cast": "keeps holding the javelin at the hip, throws the head back and lets out a mighty war cry with the chest pushed out, then returns to the starting pose."}
def left(x): return x.replace("right of the screen", "left of the screen").replace("upper right", "upper left").replace("lower right", "lower left").replace("facing right", "facing left")
def anim(c, name, dirs, base, f, seed, **kw):
    P = {d: (f(d) if "west" not in d else left(f(d.replace("west", "east")))) for d in ALL}; assert max(map(len, P.values())) <= 1000, max(map(len, P.values()))
    T.append({"name": f"tmp8_g{t}_jav_{name}_{dirs[0]}", "stage": 2, "path": "/animate-character", "body": {"character_id": c, "mode": "pixminimax", "animation_name": name, "frame_count": 8, "directions": dirs, "action_description": base, "direction_prompts": P, "seed": seed, **kw}})
for c, n in ((r3, "a"), (r4, "b")): T.append({"name": f"tmp8_canvas_{n}", "path": f"/characters/{c}/canvas", "body": {"image_size": {"width": 160, "height": 160}}})
for a, d in AN.items(): T.append({"name": f"tmp8_jav_{a}", "stage": 2, "path": "/animate-character", "body": {"character_id": r3, "mode": "pixminimax", "animation_name": a, "frame_count": 8, "directions": D5, "action_description": d + KK}})
stab = lambda d: SEE[d] + f" The javelin already points {TO[d]}. He pulls his right elbow back, then lunges one step and stabs the javelin {TO[d]} with his right arm fully stretched, the steel tip reaching far out ahead of him, holds it there a moment, then stands as at the start. The javelin stays on the same line the whole time, always pointing {TO[d]}, and never leaves his hand." + CALM
hurl = lambda d: SEE[d] + f" He is ready to throw, the javelin beside his head pointing {TO[d]}. He leans back a little, then steps forward and throws the javelin {TO[d]}: his right arm swings over and ends stretched {TO[d]} with an open empty hand. The javelin flies off {TO[d]}, tip first, and is gone from the picture right away. He stays with empty hands, arm stretched, leaning forward." + CALM
k = Image.open(f"{O}/g{t}_jav_r4/c_rotation_urls_north.png").convert("RGBA"); z = Image.new("RGBA", (160, 160)); z.paste(k, ((160 - k.width) // 2, (160 - k.height) // 2)); z.save(f"{B}/pixellab/key/g{t}_jav_stab_north.png")
for i, g in enumerate(tags):
    anim(r3, f"attack_{g}", D5[:4], "stabs with the javelin", stab, 71000 + i * 17); anim(r3, f"attack_{g}", ["north"], "stabs with the javelin", stab, 71000 + i * 17, end_frame=f"pixellab/key/g{t}_jav_stab_north.png")
    anim(r4, f"throw_{g}", D5, "throws the javelin", hurl, 72000 + i * 17)
T += [{"name": f"g{t}_jav3_set", "fetch": r3, "stage": 3}, {"name": f"g{t}_jav4_set", "fetch": r4, "stage": 3}]
S = " Exactly one bow and one arrow, the same in every direction. Same man, same bearded face, same hair tied back, same quilted brown leather vest, same bracers, trousers and boots, same colors and body size. Full color pixel art. Nothing else added."
if t == 1: T.append({"name": f"g{t}_bow_r3", "path": "/create-character-state", "body": {"character_id": BODY[t], "state_name": f"g{t}_bow_aim", "override_frame_size": {"width": 144, "height": 144}, "seed": 22500, "edit_description": "Aiming a simple brown wooden longbow at full draw: his left arm is stretched the way he faces and grips the bow, his right hand is pulled back to his cheek holding the bowstring. One thin brown arrow lies on the bow, its small grey pointed tip pointing exactly the way he faces, straight at the enemy in front of him. The arrow has no feathers." + S}})
json.dump({"par": 4, "tasks": T}, open(f"{B}/pixellab/job.json", "w"), ensure_ascii=False, indent=0); print(len(T))
