"""새로 든 모습(_r)으로 서기·걷기·함성·공격 오른쪽 다섯 방향을 다시. 양손칼은 처음 자세 = 내려친 자세라 끝 장면도 처음 그림으로 지정. 사용: python3 tools/px_gear_redo_job.py <갑옷> <글자>"""
import json, os, sys
from px_gear_atk_job import O, B, D5, ALL, TO, SEE, K, M
t = int(sys.argv[1]); tags = sys.argv[2]; T = []; ids = {}
KK = " Keep the look, weapon, size and colors unchanged. Never turns around, always keeps facing the same direction. No trails, no effects."
AN = {"breathe": "stands in place holding the weapon still and breathes calmly, chest and shoulders moving slightly. Looping idle cycle.", "walk": "walks forward in place at a brisk pace holding the weapon in the same grip. Looping walk cycle.",
      "cast": "keeps holding the weapon, throws the head back and lets out a mighty war cry with the chest pushed out, then returns to the starting pose."}
def left(x): return x.replace("right of the screen", "left of the screen").replace("upper right", "upper left").replace("lower right", "lower left").replace("facing right", "facing left")
def anim(w, name, dirs, base, f, seed, **kw):
    P = {d: (f(d) if "west" not in d else left(f(d.replace("west", "east")))) for d in ALL}
    assert max(map(len, P.values())) <= 1000, max(map(len, P.values()))
    T.append({"name": f"tmp7_g{t}_{w}_{name}_{dirs[0]}", "stage": 2, "path": "/animate-character", "body": {"character_id": ids[w], "mode": "pixminimax", "animation_name": name, "frame_count": 8, "directions": dirs, "action_description": base, "direction_prompts": P, "seed": seed, **kw}})
for w in ("spear", "sword2"):
    ids[w] = json.load(open(f"{O}/g{t}_{w}_r/info.json"))["id"]
    T.append({"name": f"tmp7_canvas_{w}", "path": f"/characters/{ids[w]}/canvas", "body": {"image_size": {"width": 192, "height": 192}}})
    for a, d in AN.items(): T.append({"name": f"tmp7_g{t}_{w}_{a}", "stage": 2, "path": "/animate-character", "body": {"character_id": ids[w], "mode": "pixminimax", "animation_name": a, "frame_count": 8, "directions": D5, "action_description": d + KK}})
sp = lambda d: SEE[d] + f" The spear already points {TO[d]}. He draws the spear back with both hands, then lunges one step and thrusts it {TO[d]} with both arms stretched, the steel tip reaching far out ahead of him, holds it there a moment, then stands as at the start. The spear stays level on the same line the whole time and never swings around." + K
s2 = lambda d: SEE[d] + f" With both hands he lifts the greatsword up over his head, the blade hanging back behind him, then cuts it down over the top in one heavy cleave {TO[d]} at the enemy in front of him and stops with the blade pointing {TO[d]}, just as at the start. Only one cut. The sword never leaves his hands." + K
from PIL import Image
for i, g in enumerate(tags):
    anim("spear", f"attack_{g}", D5[:4], "thrusts the spear forward", sp, 61000 + i * 17)
    anim("spear", f"attack_{g}", ["north"], "thrusts the spear forward", sp, 61500 + i * 17, end_frame="pixellab/key/g1_spear_north_end.png")
    for d in D5:
        p = f"pixellab/key/g{t}_sword2_{d}.png"; im = Image.open(f"{O}/g{t}_sword2_r/c_rotation_urls_{d}.png").convert("RGBA"); k = Image.new("RGBA", (192, 192)); k.paste(im, ((192 - im.width) // 2,) * 2); k.save(f"{B}/{p}")
        anim("sword2", f"attack_{g}", [d], "cleaves with the greatsword", s2, 62000 + i * 17, end_frame=p)
if t == 1:
    ids["jav"] = json.load(open(f"{O}/g1_jav_anim/info.json"))["id"]; ids["bow"] = json.load(open(f"{O}/g1_bow_anim/info.json"))["id"]
    jv = lambda d: "Seen from behind, only the back of his head and back are visible. He pulls the javelin down and back beside him in his right hand, then jabs it straight up the screen, away from the viewer, the steel tip going far up beyond his head beside his right shoulder. The javelin stays upright at his right side in his hand the whole time." + K
    bw = lambda d: SEE[d] + " " + M["bow:attack"].format(to=TO[d]).replace(" The arrow is not drawn after release.", " The arrow is one thin brown wooden stick with a tiny pointed grey tip at the front end. It has no feathers. After the release the arrow is gone.") + K
    for i, g in enumerate("pqrs"):
        anim("jav", f"attack_{g}", ["north"], "jabs the javelin forward", jv, 63000 + i * 17, end_frame="pixellab/key/g1_jav_north_end.png")
        anim("bow", f"attack_{g}", ["south", "north-east"], "shoots the bow", bw, 64000 + i * 17)
for w, c in ids.items(): T.append({"name": f"g{t}_{w}_anim", "fetch": c, "stage": 3})
json.dump({"par": 4, "tasks": T}, open(f"{B}/pixellab/job.json", "w"), ensure_ascii=False, indent=0); print(len(T))
