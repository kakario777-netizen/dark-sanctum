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
# 왼쪽 세 방향은 늘 오른쪽을 뒤집음(좌우가 똑같은 동작이 되도록)
LEFT = {W_: E, SW: SE, NW: NE}
# 공격은 방향마다 여러 장 뽑아 고른 것: 무기 → {동작: {방향: [애니 이름, 장면 번호들]}}. 장면은 [준비, 치켜듦, 맞는 순간, 직후, 거둠, 처음 자세] 여섯 칸으로 모든 방향이 같음
def _a(t_, f): return ["attack_" + t_, f]
C6 = [1, 2, 3, 4, 6, 0]; L6 = [2, 3, 4, 5, 7, 0]
PICK = {"1": {
 "fist":  {"attack": {"south": _a("b", [1, 2, 3, 4, 4, 0]), SE: _a("c", [1, 2, 4, 4, 5, 0]), E: _a("b", [1, 3, 4, 5, 6, 0]), NE: _a("a", [1, 3, 5, 5, 6, 0]), "north": _a("c", [1, 2, 4, 5, 6, 0])}},
 "axe":   {"attack": {"south": _a("a", L6), SE: _a("a", C6), E: _a("a", C6), NE: _a("a", L6), "north": _a("a", L6)}},
 "sword": {"attack": {"south": _a("a", C6), SE: _a("b", C6), E: _a("c", C6), NE: _a("c", C6), "north": _a("c", L6)}},
 "mace":  {"attack": {"south": _a("c", L6), SE: _a("c", L6), E: _a("a", L6), NE: _a("b", L6), "north": _a("b", L6)}},
 "axe2":  {"attack": {"south": _a("c", C6), SE: _a("c", C6), E: _a("c", C6), NE: _a("c", C6), "north": _a("b", C6)}},
 "sword2":{"attack": {"south": _a("b", C6), SE: _a("b", C6), E: _a("c", C6), NE: _a("b", C6), "north": _a("a", C6)}},
 "spear": {"attack": {"south": _a("a", [3, 4, 5, 7, 8, 0]), SE: _a("a", [1, 3, 6, 7, 8, 0]), E: _a("a", [1, 3, 6, 7, 8, 0]), NE: _a("c", [2, 4, 6, 7, 8, 0]), "north": _a("a", [3, 4, 7, 5, 8, 0])}},
 "jav":   {"attack": {"south": _a("d", [1, 2, 3, 4, 7, 0]), SE: _a("d", [1, 2, 4, 5, 7, 0]), E: _a("d", [2, 3, 5, 6, 1, 0]), NE: _a("d", [1, 3, 5, 6, 7, 0]), "north": _a("d", [1, 2, 3, 4, 7, 0])},
           "throw": {"south": ["throw_c", [2, 3, 5, 6, 7, 0]], SE: ["throw_d", [1, 3, 6, 7, 8, 0]], E: ["attackce", [2, 3, 5, 5, 6, 0]], NE: ["~attack", [3, 4], "throw_b", [6, 7, 8, 0]], "north": ["throw_c", [2, 3, 5, 6, 7, 0]]}},
 "bow":   {"attack": {"south": _a("a", [2, 4, 7, 7, 8, 0]), SE: _a("b", [1, 3, 4, 5, 5, 0]), E: _a("a", [1, 3, 5, 5, 6, 0]), NE: _a("b", [1, 3, 4, 6, 7, 0]), "north": _a("c", [2, 4, 7, 7, 8, 0])}}}}
def flip(w, n, rows):
    m = {**FLIP.get(t, {}).get(w, {}).get(n, {}), **LEFT}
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
        if n.startswith(("attack", "throw", "s3_", "punch")) and w in PICK.get(t, {}) or n.startswith(("attackc", "attack_", "throw_", "s3_")): continue                 # attackc? = 한 방향만 다시 만든 것
        g = {d["direction"]: (ai, i, d["frame_count"]) for i, d in enumerate(a["directions"])}
        if n == "attack": g |= {d["direction"]: (bi, i, d["frame_count"]) for bi, b in enumerate(J["animations"]) if b["display_name"].startswith("attackc") for i, d in enumerate(b["directions"])}
        if [d for d in D if d not in g]: print("!! 방향 빠짐", w, n, [d for d in D if d not in g]); continue
        rows = [[clean(Image.open(f"{q}/c_animations_{g[d][0]}_directions_{g[d][1]}_frames_{k}.png").convert("RGBA")) for k in range(g[d][2])] for d in D]
        if n in ("walk", "breathe") and len(rows[0]) == 9: rows = [r[1:] for r in rows]
        rows = flip(w, n, rows); k = f"px_bar_g{t}_{w}_{'attack' if n == 'punch' else n}"; print(k, put(k, rows))
def grab(q, J, name, d):                                        # 애니 이름·방향 → 장면들
    for bi, b in enumerate(J["animations"]):
        for i, x in enumerate(b["directions"]):
            if b["display_name"] == name and x["direction"] == d: return [clean(Image.open(f"{q}/c_animations_{bi}_directions_{i}_frames_{k}.png").convert("RGBA")) for k in range(x["frame_count"])]
    raise KeyError((name, d))
for w, M in PICK.get(t, {}).items():
    q = f"{O}g{t}_{w}_anim"; J = json.load(open(q + "/info.json"))
    for n, P in M.items():
        rows = [[] for _ in D]
        for d, v in P.items():
            for name, fr in zip(v[0::2], v[1::2]):              # [이름, 번호들, 이름2, 번호들2] 처럼 이어 붙일 수도 있음. "~이름" = 반대쪽 방향을 뒤집어 옴
                m = name[0] == "~"; z = grab(q, J, name[1:], d.replace("east", "west")) if m else grab(q, J, name, d)
                rows[D.index(d)] += [z[k].transpose(Image.FLIP_LEFT_RIGHT) if m else z[k] for k in fr]
        rows = flip(w, "", rows); k = f"px_bar_g{t}_{w}_{n}"; print(k, put(k, rows))
json.dump(S, open(A + "slots.json", "w"), ensure_ascii=False, indent=1)
