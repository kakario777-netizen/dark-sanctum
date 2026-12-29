"""주인공 무기 든 모습 주문: 갑옷 단계 × 무기 계열. 사용: python3 tools/px_gear_job.py state|anim <갑옷 단계 0~3> [무기…]
1) state = 무기 든 8방향 서 있는 그림(원래 주인공의 '상태'라 얼굴·몸 같음) → 눈으로 확인 → 2) anim = 숨쉬기·걷기·공격·기술"""
import json, os, sys
B = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); O = f"{B}/pixellab/out"
D = ["south", "south-east", "east", "north-east", "north", "north-west", "west", "south-west"]
BODY = {0: "4ef9620a-8ab1-45ee-bbfd-7028853cfdc9", 1: "951f114d-2dc3-4698-bbe6-cf804ab059fa", 2: "8284f06e-1020-4c33-96d4-7ea2b4996e56", 3: "0ab3a9ae-c495-491a-bcdb-fd1ac681e9c9"}
SAME = " Exactly one weapon, the same weapon in every direction. Same man, same face, hair, clothes, colors, body size and standing pose. Nothing else added."
# 계열: [상태 설명, 칸 크기, 공격 동작]
W = {
 "axe":   ["He holds a one-handed iron hand axe with a short brown wooden handle in his right fist, arm lowered at his side, blade pointing down and forward.", 80, "raises the hand axe above the head with the right arm and chops it straight down hard in front, then returns to the starting pose."],
 "sword": ["He holds a one-handed straight steel sword with a brown grip and small crossguard in his right fist, arm lowered at his side, blade pointing down and forward.", 80, "slashes the sword in a wide horizontal cut from the right side across to the left side in front, then returns to the starting pose."],
 "mace":  ["He holds a one-handed iron mace, a short dark handle with a round spiked iron ball head, in his right fist, arm lowered at his side.", 80, "swings the mace up over the right shoulder and smashes it diagonally down in front, body leaning in, then returns to the starting pose."],
 "axe2":  ["He holds one big two-handed battle axe with a long wooden handle and a large iron blade, gripped with both hands diagonally across the front of his body, blade up beside his shoulder.", 96, "with both hands lifts the big battle axe high behind the head and slams it down heavily to the ground in front, then lifts it back to the starting pose."],
 "sword2":["He holds one long two-handed steel greatsword gripped with both hands, blade resting up diagonally beside his shoulder.", 96, "with both hands sweeps the greatsword in a big wide arc from the right shoulder down across to the left, body twisting, then returns to the starting pose."],
 "spear": ["He holds one wooden spear about as long as he is tall with a big steel leaf-shaped tip, gripped with both hands at waist height, the steel tip pointing forward, the whole spear with its tip visible.", 112, "pulls the spear back and thrusts it straight forward with both arms, a long stabbing lunge, then pulls back to the starting pose."],
 "bow":   ["He holds one simple wooden longbow upright in his left hand at his side, right hand empty.", 80, "raises the bow in the left hand, pulls the bowstring back to the cheek with the right hand and releases it, then lowers the bow to the starting pose. No arrow flying."],
 "jav":   ["He holds one short throwing javelin with a steel tip in his right fist, held upright beside his body.", 88, "lifts the javelin beside the head with the right arm, leans back, then makes a strong overhead throwing motion forward still holding it, and returns to the starting pose."],
}
K = " Keep the look, weapon, size and colors unchanged. Never turns around, always keeps facing the same direction. No trails, no effects."
AN = {"breathe": "stands in place holding the weapon still and breathes calmly, chest and shoulders moving slightly. Looping idle cycle.", "walk": "walks forward in place at a brisk pace holding the weapon in the same grip. Looping walk cycle.",
 "cast": "keeps holding the weapon, throws the head back and lets out a mighty war cry with the chest pushed out and the free arm spread, then returns to the starting pose."}
kind, tier = sys.argv[1], int(sys.argv[2]); ws = sys.argv[3:] or list(W); T = []
for i, w in enumerate(ws):
    n = f"g{tier}_{w}"; s, size, atk = W[w]
    if kind == "state":
        if os.path.exists(f"{O}/{n}/info.json"): n2 = n + "_r"        # 다시 뽑기
        else: n2 = n
        T.append({"name": n2, "path": "/create-character-state", "body": {"character_id": BODY[tier], "edit_description": s + SAME, "state_name": n, "override_frame_size": {"width": size, "height": size}, "seed": 21000 + i + (500 if n2 != n else 0)}})
    else:
        src = n + "_r" if os.path.exists(f"{O}/{n}_r/info.json") else n
        cid = json.load(open(f"{O}/{src}/info.json"))["id"]; f = f"{O}/{n}_anim/info.json"; have = {}; n0 = len(T)
        if os.path.exists(f): have = {a["display_name"]: (a["animation_group_id"], {z["direction"] for z in a["directions"]}) for a in json.load(open(f))["animations"]}
        for a, d in {**AN, "attack": atk}.items():
            g, got = have.get(a, (None, set())); miss = [z for z in D if z not in got]
            if not miss: continue
            b = {"character_id": cid, "mode": "pixminimax", "animation_name": a, "frame_count": 8, "directions": miss, "action_description": d + K}
            if g: b["animation_group_id"] = g
            T.append({"name": f"tmp_{n}_{a}", "path": "/animate-character", "body": b})
        if len(T) > n0: T.append({"name": n + "_anim", "fetch": cid, "stage": 2})
if kind == "anim" and tier == 1 and not sys.argv[3:]:                # 맨손: 있던 주인공에 주먹질만 더함
    f = f"{O}/g{tier}_fist_anim/info.json"
    if not os.path.exists(f):
        T += [{"name": f"tmp_g{tier}_fist", "path": "/animate-character", "body": {"character_id": BODY[tier], "mode": "pixminimax", "animation_name": "punch", "frame_count": 8, "directions": D, "action_description": "empty-handed: punches straight forward hard with the right fist, body leaning in, then returns to the starting pose. No weapon at any time." + K}}, {"name": f"g{tier}_fist_anim", "fetch": BODY[tier], "stage": 2}]
json.dump({"par": 4 if kind == "state" else 1, "tasks": T}, open(f"{B}/pixellab/job.json", "w"), ensure_ascii=False, indent=0); print(len(T), "작업")
