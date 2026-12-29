"""픽셀랩 주인공 무기 동작 → 게임 시트 px_bar_g<갑옷>_<무기>_<동작>.png + slots.json. 사용: python3 tools/px_gear_build.py <갑옷 단계>
기준 칸은 늘 64(주인공 키 60칸). 칸이 큰 그림은 가운데가 같으므로 발끝만 옮겨 적음. 남는 빈칸은 모든 방향·장면에서 같은 만큼 잘라 파일을 줄임"""
import json, os, sys, glob
import numpy as np
from PIL import Image
from px_anim import clean
B = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); A = f"{B}/godot/art/"; O = f"{B}/pixellab/out/"
D = ["south", "south-east", "east", "north-east", "north", "north-west", "west", "south-west"]
# 몸이 거꾸로 돌거나 무기가 달라진 방향은 반대쪽을 뒤집어 씀: 무기 → {동작("*"=전부): {고칠 방향: 가져올 방향}}. 갑옷 단계마다 눈으로 보고 적음
E, W_, NE, NW, SE, SW = "east", "west", "north-east", "north-west", "south-east", "south-west"
FLIP = {"1": {"bow": {"*": {W_: E, SW: SE, NW: NE}}, "spear": {"attack": {W_: E, SW: SE, NW: NE}}, "axe2": {"attack": {NW: NE}}, "sword2": {"attack": {NE: NW, SE: SW}},
              "axe": {"attack": {NW: NE}}, "mace": {"attack": {NW: NE}}, "jav": {"attack": {W_: E, SW: SE, NE: NW}}}}
def flip(w, n, rows):
    m = FLIP.get(t, {}).get(w, {}); m = {**m.get("*", {}), **m.get(n, {})}
    for a, b in m.items(): rows[D.index(a)] = [f.transpose(Image.FLIP_LEFT_RIGHT) for f in rows[D.index(b)]]
    return rows
t = sys.argv[1]; S = json.load(open(A + "slots.json"))
def put(key, rows, foot0=63):
    m = max(map(len, rows)); w = max(f.width for r in rows for f in r); w += w % 2
    P = [[Image.new("RGBA", (w, w)) for _ in range(m)] for _ in rows]
    for y, r in enumerate(rows):
        for x in range(m): f = r[min(x, len(r) - 1)]; P[y][x].paste(f, ((w - f.width) // 2, (w - f.height) // 2))
    a = np.array([[np.array(f)[..., 3] > 0 for f in r] for r in P]).any((0, 1)); yy, xx = np.nonzero(a)
    cut = max(0, min(xx.min(), yy.min(), w - 1 - xx.max(), w - 1 - yy.max())) // 2 * 2; c = w - cut * 2      # 가운데를 지키며 자름
    c, cut = int(c), int(cut); o = Image.new("RGBA", (c * m, c * 8))
    for y, r in enumerate(P):
        for x, f in enumerate(r): o.paste(f.crop((cut, cut, w - cut, w - cut)), (x * c, y * c))
    o.save(A + key + ".png"); S[key] = {"kind": "px", "size": list(o.size), "frames": m, "cell": c, "base": 64, "foot": foot0 + (c - 64) // 2}
    return m, c, bool(a[0].any() or a[-1].any() or a[:, 0].any() or a[:, -1].any())
for p in sorted(glob.glob(f"{O}g{t}_*_anim/info.json")):
    w = os.path.basename(os.path.dirname(p))[3:-5]; J = json.load(open(p)); q = os.path.dirname(p)
    if w != "fist": print(f"px_bar_g{t}_{w}_idle", put(f"px_bar_g{t}_{w}_idle", flip(w, "idle", [[Image.open(f"{q}/c_rotation_urls_{d}.png").convert("RGBA")] for d in D])))
    for ai, a in enumerate(J["animations"]):
        n = a["display_name"]
        if w == "fist" and n != "punch": continue
        if n.startswith("attackc"): continue                 # attackc? = 한 방향만 다시 만든 것
        g = {d["direction"]: (ai, i, d["frame_count"]) for i, d in enumerate(a["directions"])}
        if n == "attack": g |= {d["direction"]: (bi, i, d["frame_count"]) for bi, b in enumerate(J["animations"]) if b["display_name"].startswith("attackc") for i, d in enumerate(b["directions"])}
        if [d for d in D if d not in g]: print("!! 방향 빠짐", w, n, [d for d in D if d not in g]); continue
        rows = [[clean(Image.open(f"{q}/c_animations_{g[d][0]}_directions_{g[d][1]}_frames_{k}.png").convert("RGBA")) for k in range(g[d][2])] for d in D]
        if n in ("walk", "breathe") and len(rows[0]) == 9: rows = [r[1:] for r in rows]
        rows = flip(w, n, rows); k = f"px_bar_g{t}_{w}_{'attack' if n == 'punch' else n}"; print(k, put(k, rows))
json.dump(S, open(A + "slots.json", "w"), ensure_ascii=False, indent=1)
