"""무기 공격: 방향마다 화면 기준으로 따로 적어 여러 장 뽑고(한 방향 1크레딧) 좋은 것을 고름. 왼쪽 세 방향은 오른쪽을 뒤집음.
사용: python3 tools/px_gear_atk_job.py <갑옷 단계> <차례 이름 a b c…를 붙인 글자> [무기:동작 …] [--dirs=north,…]  → 고른 결과는 px_gear_build.py 의 PICK 에 적음"""
import json, os, sys
B = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); O = f"{B}/pixellab/out"
D5 = ["south", "south-east", "east", "north-east", "north"]; ALL = ["south", "south-west", "west", "north-west", "north", "north-east", "east", "south-east"]
BODY = {0: "4ef9620a-8ab1-45ee-bbfd-7028853cfdc9", 1: "951f114d-2dc3-4698-bbe6-cf804ab059fa", 2: "8284f06e-1020-4c33-96d4-7ea2b4996e56", 3: "0ab3a9ae-c495-491a-bcdb-fd1ac681e9c9"}
TO = {"south": "straight down the screen toward the viewer", "south-east": "toward the lower right of the screen", "east": "straight to the right of the screen", "north-east": "toward the upper right of the screen, away from the viewer", "north": "straight up the screen, away from the viewer"}
SEE = {"south": "He faces the viewer.", "south-east": "He faces the lower right.", "east": "He is in profile facing right.", "north-east": "Seen from behind, he faces the upper right, face hidden.", "north": "Seen from behind, only the back of his head and back are visible."}
K = " He keeps facing the same way in every frame, never turns around. Crisp solid weapon in every frame, plain motion only: no slash arc, no white streak, no motion blur, no sparks, no dust, no impact flash. Same face, clothes, colors and size."
M = {
 "fist:attack":  "Punches: pulls the right fist back to the hip, then drives it {to} with the arm fully stretched, then lowers the arm and stands as at the start. Empty hands, no weapon.",
 "axe:attack":   "Chops: raises the hand axe above his head in the right hand, then brings it down hard in one chop {to}, axe head ending low in front of him, then stands as at the start.",
 "sword:attack": "Slashes once: draws the sword back over the right shoulder, then cuts down in one single diagonal slash {to}, blade ending low in front of him, then stands as at the start. Only one cut.",
 "mace:attack":  "Smashes: raises the mace above his right shoulder, then smashes it down once {to}, mace head ending low in front of him, then stands as at the start.",
 "axe2:attack":  "Slams: with both hands lifts the big axe above his head, then slams it down once {to}, axe head hitting the ground in front of him, knees bent, then stands as at the start.",
 "sword2:attack":"Cleaves once: with both hands raises the greatsword over his head, then cuts down in one heavy cleave {to}, blade ending low in front of him, then stands as at the start. Only one cut.",
 "spear:attack": "Thrusts: with both hands levels the spear so its steel tip points {to}, pulls it back, then lunges and thrusts it {to} with both arms stretched, then stands as at the start.",
 "bow:attack":   "Shoots the bow: lifts the bow with the left arm stretched {to}, the bow held upright in front of him and aimed {to}, pulls the right hand back to his cheek, then lets go, right hand opening, then lowers the bow. The arrow is not drawn after release.",
 "jav:throw":    "Throws the javelin like a spear thrower: lifts it level beside his head in the right hand, the steel tip in front pointing {to} at the target, the wooden end behind him, draws the arm back, then hurls it {to}. After the throw the javelin is gone, his right arm is stretched {to} with an empty open hand.",
 "jav:attack":   "Pokes with the javelin: holds it level at waist height like a short spear with the steel tip pointing {to}, pulls the elbow back, then pushes it straight {to} at arm's length and keeps it stuck out level in front of him for a moment, then stands as at the start."}
K2 = " He keeps facing the same way in every frame. Calm simple body movement, only the man and his javelin are drawn. Same face, clothes, colors and size."      # 효과를 '그리지 마라'고 적으면 오히려 그려짐
if __name__ == "__main__":
    t = int(sys.argv[1]); tags = sys.argv[2]; dirs = next((a[7:].split(",") for a in sys.argv if a.startswith("--dirs=")), D5); T = []; cids = {}
    for m in [a for a in sys.argv[3:] if not a.startswith("--")] or list(M):
        w, a = m.split(":"); n = f"g{t}_{w}"; src = next((s for s in (n + "_r", n) if os.path.exists(f"{O}/{s}/info.json")), None)
        cid = BODY[t] if w == "fist" else json.load(open(f"{O}/{src}/info.json"))["id"]; cids[n] = cid; P = {}
        for d in ALL:
            e = d.replace("west", "east"); x = (SEE[e] + " " + M[m].format(to=TO[e]) + (K2 if w == "jav" else K))
            P[d] = x if d == e else x.replace("right of the screen", "left of the screen").replace("upper right", "upper left").replace("lower right", "lower left").replace("facing right", "facing left")
        for i, g in enumerate(tags): T.append({"name": f"tmp4_{n}_{a}_{g}", "path": "/animate-character", "body": {"character_id": cid, "mode": "pixminimax", "animation_name": f"{a}_{g}", "frame_count": 8, "directions": dirs, "action_description": M[m].format(to="forward") + (K2 if w == "jav" else K), "direction_prompts": P, "seed": 31000 + ord(g) * 7}})
    for n, c in cids.items(): T.append({"name": n + "_anim", "fetch": c, "stage": 2})
    json.dump({"par": 3, "tasks": T}, open(f"{B}/pixellab/job.json", "w"), ensure_ascii=False, indent=0); print(len(T))
