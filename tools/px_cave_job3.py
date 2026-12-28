"""썩은 굴 3차: 바위 벽 변형, 자연스러운 돌, 주술사 빠진 방향"""
import json, os
B = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); I = json.load(open(f'{B}/pixellab/out/m1_shaman_anim/info.json'))
R = "flat front view texture of a rugged natural rock cliff face filling the whole image edge to edge, dark brown grey stone, deep irregular vertical cracks, broken ledges and bulging boulders, no sky, no ground, no objects, no bricks, dark fantasy, muted, gritty"
P = lambda n, d, w, h, s, bg=True, v="side": {"name": "c1_" + n, "path": "/create-image-pixen", "body": {"description": d, "image_size": {"width": w, "height": h}, "outline": "single color black outline" if bg else "lineless", "detail": "highly detailed", "no_background": bg, "view": v, "seed": s}}
ST = ", natural irregular organic shape, not bricks, not carved, dark fantasy game item sprite, isolated single object on empty background, no base, no platform, no frame, muted dark brown grey, gritty shading"
T = [P(f"face{3+i}", R, 256, 128, 2300 + i, False) for i in range(6)]
T += [P("spk_a", "group of smooth conical limestone spikes like melted wax, three heights" + ST, 64, 96, 2401), P("spk_b", "group of smooth conical limestone spikes like melted wax, two tall and small ones around" + ST, 72, 88, 2402), P("spk_c", "one thick smooth conical limestone spike like melted wax" + ST, 44, 72, 2403),
      P("low_a", "wide pile of rough boulders and broken rocks" + ST, 92, 48, 2404), P("low_b", "wide pile of rough round boulders, one big and several small" + ST, 80, 52, 2405), P("low_c", "row of three rough rocks with moss" + ST, 76, 44, 2406),
      P("fur", "flat brown animal fur rug spread on the floor, bear skin without head, dirty and torn" + ST, 88, 48, 2407, True, "low top-down")]
D = ["south", "south-east", "east", "north-east", "north", "north-west", "west", "south-west"]; K = " Keep the character's look, size and colors unchanged. Never turns around, always keeps facing the same direction."
X = {"walk": "walks forward in place hunched, leaning on the staff, robe swaying. Looping walk cycle.", "attack": "raises the skull staff high with one hand, thrusts it forward to cast a spell, then returns to the starting pose. No projectile, no magic effects drawn.", "die": "is hit, drops the staff, collapses and ends lying flat motionless on the ground."}
for a in I["animations"]:
    m = [d for d in D if d not in {q["direction"] for q in a["directions"]}]
    if m: T.append({"name": "tmp_shaman_" + a["display_name"], "path": "/animate-character", "body": {"character_id": I["id"], "mode": "pixminimax", "animation_name": a["display_name"], "animation_group_id": a["animation_group_id"], "frame_count": 8, "directions": m, "action_description": X[a["display_name"]] + K}})
T.append({"name": "m1_shaman_anim", "fetch": I["id"], "stage": 2})
json.dump({"par": 2, "tasks": T}, open(f"{B}/pixellab/job.json", "w"), ensure_ascii=False, indent=0); print(len(T))
