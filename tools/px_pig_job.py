"""쇠 먹는 돼지와 쇠 무덤. 1차 = 기본 모습·소품(m5_*, p1_*), 다시 돌리면 2차 = 동작(빠진 방향만)"""
import json, os, re
B = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); O = f"{B}/pixellab/out"
ST = re.search(r'ST = "(.*)"', open(f"{B}/tools/px_wild_job.py").read())[1]; NB = ", object only, no ground tile, no base plate"
CR = "pixel art creature on four legs, stubby chunky proportions, big head. "; HU = "chibi pixel art, super deformed about 2 heads tall, big head, short stubby body. "; E = ", dark fantasy, gritty, muted dark colors, clean dark outline"
C = {"piglet": (CR + "cute small dusty pink piglet with a few rusty nails stuck in its bristles, iron grey snout, round belly", 48), "hog": (CR + "fat dark pink hog, patches of rusty iron plates grown on its back, iron grey snout and hooves, small iron tusks", 68),
     "ironboar": (CR + "huge heavy boar whose whole hide is dark iron plates and sword blade bristles along the spine, big iron tusks, small glowing orange eyes", 100),
     "hollow": (HU + "empty walking suit of rusty broken plate armor, no body inside, darkness inside the helmet with two dim orange lights, holding a rusty notched sword", 68)}
L = [("heap_a", "big heap of rusty swords, shields, helmets and broken armor", 128, 92), ("heap_b", "small pile of rusty blades and helmets", 72, 52), ("heap_c", "tall pile of rusty scrap iron, chains, wheels and spears sticking out", 100, 124), ("burrow", "large burrow hole dug in dirt under a mound, dark opening, scattered soil and bent nails around", 92, 64), ("boarbones", "skeleton of a gigantic boar made of rusty iron ribs and a big tusked skull", 148, 92), ("trough", "wooden feeding trough full of rusty nails and broken blades", 72, 48), ("swordstuck", "three rusty greatswords stuck upright in the ground", 56, 84), ("nestiron", "round nest made of bent swords and chains with iron grey eggs", 88, 60)]
D = ["south", "south-east", "east", "north-east", "north", "north-west", "west", "south-west"]; K = " Keep the look, size and colors unchanged. Never turns around, always keeps facing the same direction."
X = {"piglet": {"walk": "trots forward in place with quick little steps. Looping walk cycle.", "attack": "lowers its head, bites and chews something on the ground, then returns to the starting pose.", "die": "is hit, tumbles over and ends lying on its side on the ground."},
     "hog": {"walk": "waddles forward in place. Looping walk cycle.", "attack": "lowers its head and bites forward with a strong jerk, then returns to the starting pose.", "die": "is hit, tumbles over and ends lying on its side on the ground."},
     "ironboar": {"walk": "stomps forward in place heavily. Looping walk cycle.", "attack": "swings its big tusks up in a violent gore, then returns to the starting pose.", "die": "is hit, collapses heavily and ends lying on its side on the ground."},
     "hollow": {"walk": "walks forward in place with clanking stiff steps, sword in hand. Looping walk cycle.", "attack": "slashes the rusty sword down in front, then returns to the starting pose. No effects drawn.", "die": "falls apart and collapses into a flat pile of empty armor pieces on the ground."}}
T = []
if not os.path.exists(f"{O}/m5_piglet/info.json"):
    T = [{"name": "m5_" + n, "path": "/create-character-v3", "body": {"description": d + E, "n_directions": 8, "image_size": {"width": s, "height": s}, "view": "low top-down"}} for n, (d, s) in C.items()]
    T += [{"name": "p1_" + n, "path": "/create-image-pixen", "body": {"description": d + NB + ST, "image_size": {"width": w, "height": h}, "outline": "single color black outline", "detail": "highly detailed", "no_background": True, "view": "low top-down", "seed": 9100 + i}} for i, (n, d, w, h) in enumerate(L)]
else:
    for m, q in X.items():
        cid = json.load(open(f"{O}/m5_{m}/info.json"))["id"]; f = f"{O}/m5_{m}_anim/info.json"; have = {}
        if os.path.exists(f): have = {a["display_name"]: (a["animation_group_id"], {z["direction"] for z in a["directions"]}) for a in json.load(open(f))["animations"]}
        n0 = len(T)
        for a, d in q.items():
            g, got = have.get(a, (None, set())); miss = [z for z in D if z not in got]
            if not miss: continue
            b = {"character_id": cid, "mode": "pixminimax", "animation_name": a, "frame_count": 8, "directions": miss, "action_description": d + K}
            if g: b["animation_group_id"] = g
            T.append({"name": f"tmp_{m}_{a}", "path": "/animate-character", "body": b})
        if len(T) > n0: T.append({"name": f"m5_{m}_anim", "fetch": cid, "stage": 2})
json.dump({"par": 6 if T and T[0]["name"][:3] == "m5_" else 1, "tasks": T}, open(f"{B}/pixellab/job.json", "w"), ensure_ascii=False, indent=0); print(len(T))
