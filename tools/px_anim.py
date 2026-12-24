"""픽셀랩 동작(걷기·공격·쓰러짐) → 게임 시트 px_<이름>_<동작>.png. 사용: python3 tools/px_anim.py [이름…]"""
import json, os, sys
import numpy as np
from scipy import ndimage
from PIL import Image
B = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); A = f"{B}/godot/art/"
D = ["south", "south-east", "east", "north-east", "north", "north-west", "west", "south-west"]
SRC = {f"m_{k}": f"m1_{k}_anim" for k in ("zombie", "imp", "quill", "merc")} | {f"npc_{k}": f"npc1_{k}_{v}_anim" for k, v in json.load(open(f"{B}/pixellab/npc1_pick.json")).items()}
def ember(o):                                             # 붉은 악마: 잿빛 살 → 검붉은 재 빛 (px_actors.py 와 같은 값)
    a = np.array(o).astype(float); r = a[..., :3]; g = (r.max(-1) - r.min(-1) < 26) & (r.max(-1) > 40) & (r.max(-1) < 185); a[g, :3] = r[g] * (.98, .66, .60)
    return Image.fromarray(a.clip(0, 255).astype("uint8"))
def clean(f):                                             # 몸에서 떨어진 작은 점(피·먼지 부스러기) 지우기
    a = np.array(f); m = a[..., 3] > 0; L, n = ndimage.label(m, np.ones((3, 3)))
    if n > 1:
        z = np.bincount(L.ravel()); z[0] = 0
        for i in range(1, n + 1):
            if z[i] < 14 and i != z.argmax(): a[L == i] = 0
    return Image.fromarray(a)
def run():
    S = json.load(open(A + "slots.json"))
    for k, src in SRC.items():
        if len(sys.argv) > 1 and k not in sys.argv[1:]: continue
        p = f"{B}/pixellab/out/{src}"
        if not os.path.exists(p + "/info.json"): print("없음", src); continue
        AN = json.load(open(p + "/info.json"))["animations"]
        for ai, a in enumerate(AN):
            if a["display_name"].endswith("b") and any(o["display_name"] == a["display_name"][:-1] for o in AN): continue      # attackb = attack 의 일부 방향을 다시 만든 것
            fix = {d["direction"]: (bi, i, d["frame_count"]) for bi, b in enumerate(AN) if b["display_name"] == a["display_name"] + "b" for i, d in enumerate(b["directions"])}
            n = a["display_name"]; dirs = {d["direction"]: (i, d["frame_count"]) for i, d in enumerate(a["directions"])}; rows = []
            miss = [d for d in D if d not in dirs]
            if miss: print("!! 방향 빠짐", k, n, miss)
            if len(miss) == 8: continue
            for d in D:
                i, c = dirs.get(d, (0, 0)); src_a = ai
                if d in fix: src_a, i, c = fix[d]
                fr = [clean(Image.open(f"{p}/c_animations_{src_a}_directions_{i}_frames_{q}.png").convert("RGBA")) for q in range(c)]
                if n == "walk" and len(fr) == 9: fr = fr[1:]        # 첫 장은 서 있는 기본 그림 → 걷기 반복에서는 뺌
                rows.append(fr)
            w = max(f.width for r in rows for f in r); m = max(map(len, rows)); o = Image.new("RGBA", (w * m, w * 8))
            for y, r in enumerate(rows):
                for x in range(m):
                    if r: f = r[min(x, len(r) - 1)]; o.paste(f, (x * w + (w - f.width) // 2, y * w + (w - f.height) // 2))
            if k == "m_imp": o = ember(o)
            b = S["px_" + k]; key = f"px_{k}_{n}"; o.save(A + key + ".png")
            S[key] = {"kind": "px", "size": list(o.size), "frames": m, "cell": w, "base": 64, "foot": b["foot"] + (w - b["cell"]) // 2}; print(key, m, w)
    json.dump(S, open(A + "slots.json", "w"), ensure_ascii=False, indent=1)
if __name__ == "__main__": run()
