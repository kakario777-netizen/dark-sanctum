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
# "모음|이름" = 다른 모음(g<갑옷>_<모음>)에서 가져옴. 투창 던지기·활 쏘기는 겨눈 자세(_r3/_r4)에서 시작한 것
J0 = ["breathe", [0]]
def _t(t_, f): return ["jav4_set|throw_" + t_, f] + J0
def _s(t_, f): return ["bow3_set|shoot_" + t_, f] + J0
C6 = [1, 2, 3, 4, 6, 0]; L6 = [2, 3, 4, 5, 7, 0]
PICK = {"1": {
 "fist":  {"attack": {"south": _a("b", [1, 2, 3, 4, 4, 0]), SE: _a("c", [1, 2, 4, 4, 5, 0]), E: _a("b", [1, 3, 4, 5, 6, 0]), NE: _a("a", [1, 3, 5, 5, 6, 0]), "north": _a("C", [1, 2, 4, 5, 6, 0])}},
 "axe":   {"attack": {"south": _a("u", [1, 2, 3, 4, 6, 0]), SE: _a("a", C6), E: _a("a", C6), NE: ["chop_a", [1, 3, 4, 5, 7, 0]], "north": ["chop_d", [1, 3], "chop_a", [4, 5, 7, 0]]}},
 "sword": {"attack": {"south": _a("w", [1, 2, 6, 6, 7, 0]), SE: _a("b", [1, 2, 6, 6, 7, 0]), E: _a("c", [1, 2, 7, 7, 8, 0]), NE: ["chop_e", [1, 3, 7, 7, 8, 0]], "north": ["chop_c", [1, 3], "chop_b", [7, 7, 8, 0]]}},      # 궤적·불꽃 없는 장면만. 궤적은 px_slash.py
 "mace":  {"attack": {"south": _a("v", [1, 2, 3, 4, 6, 0]), SE: _a("c", L6), E: _a("a", L6), NE: ["chop_b", [1, 3, 4, 5, 7, 0]], "north": ["chop_a", [1, 2, 3, 4, 6, 0]]}},
 "axe2":  {"attack": {"south": ["attack_m", [1, 2], "attack_n", [3], "attack_m", [6, 7, 0]], SE: _a("c", C6), E: _a("c", C6), NE: ["chop_a", [1, 3, 4, 5, 7, 0]], "north": ["chop_a", [1, 2, 5, 6, 8, 0]]}},
 "sword2":{"attack": {"south": _a("a", [2, 4, 5, 7, 8, 0]), SE: _a("b", [2, 5, 6, 7, 8, 0]), E: _a("a", [2, 4, 5, 6, 7, 0]), NE: ["chop_e", [1, 3, 4, 5, 7, 0]], "north": ["chop_b", [1, 3, 4], "chop_d", [5, 8, 0]]}},
 "spear": {"attack": {"south": _a("a", [0, 1, 8, 8, 8, 0]), SE: _a("c", [1, 1, 6, 6, 7, 0]), E: _a("c", [1, 4, 6, 6, 7, 0]), NE: ["attack_b", [1, 2], "attack_a", [6, 6, 7, 0]], "north": ["attack_c", [1, 2, 8, 8], "attack_b", [1, 0]]}},
 "jav":   {"attack": {"south": _a("d", [1, 2, 3, 4, 6]) + J0, SE: _a("a", [1, 2, 3, 4, 7]) + J0, E: _a("b", [1, 2, 3, 4, 6]) + J0, NE: _a("c", [1, 2, 3, 4, 6]) + J0, "north": _a("d", [1, 2, 3, 3, 4]) + J0},
           "throw": {"south": _t("a", [0, 1, 6, 7, 8]), SE: _t("d", [2, 3, 5, 6, 8]), E: _t("d", [2, 3, 5, 6, 8]), NE: _t("d", [2, 3, 5, 6, 8]), "north": _t("c", [1, 3, 6, 7, 8])}},
 "bow":   {"attack": {"south": _s("c", [0, 2, 6, 7, 8]), SE: _s("a", [0, 1, 4, 5, 7]), E: _s("d", [0, 2, 5, 6, 7]), NE: _s("c", [0, 2, 6, 7, 8]), "north": _s("c", [0, 2, 5, 6, 8])}}}}
# 이상한 효과가 낀 장면은 옆 장면으로 바꿈: (무기, 동작, 방향) → {나쁜 번호: 쓸 번호}
BAD = {"1": {("spear", "cast", "north"): {1: 2}, ("sword2", "cast", E): {1: 2}, ("sword2", "cast", NE): {1: 2}, ("sword2", "cast", "north"): {3: 4}}}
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
        if n.startswith(("attack", "throw", "s3_", "punch")) and w in PICK.get(t, {}) or n.startswith(("attackc", "attack_", "throw_", "s3_", "chop_")): continue                 # attackc? = 한 방향만 다시 만든 것
        g = {d["direction"]: (ai, i, d["frame_count"]) for i, d in enumerate(a["directions"])}
        if n == "attack": g |= {d["direction"]: (bi, i, d["frame_count"]) for bi, b in enumerate(J["animations"]) if b["display_name"].startswith("attackc") for i, d in enumerate(b["directions"])}
        if [d for d in D[:5] if d not in g]: print("!! 방향 빠짐", w, n, [d for d in D if d not in g]); continue
        rows = [[clean(Image.open(f"{q}/c_animations_{g[d][0]}_directions_{g[d][1]}_frames_{BAD.get(t, {}).get((w, n, d), {}).get(k, k)}.png").convert("RGBA")) for k in range(g[d][2])] if d in g else [] for d in D]
        if n in ("walk", "breathe") and len(rows[0]) == 9: rows = [r[1:] for r in rows]
        rows = flip(w, n, rows); k = f"px_bar_g{t}_{w}_{'attack' if n == 'punch' else n}"; print(k, put(k, rows))
def crumbs(im):                                                 # 칸 끝에 걸려 잘린 작은 부스러기(먼지·불꽃 조각)만 지움
    from scipy import ndimage
    a = np.array(im); L, n = ndimage.label(a[..., 3] > 0, np.ones((3, 3))); e = set(L[0]) | set(L[-1]) | set(L[:, 0]) | set(L[:, -1])
    for i in e - {0}:
        if (L == i).sum() < 60: a[L == i] = 0
    return Image.fromarray(a)
def over(rows):                                             # 맞는 순간·직후에 몸 바깥으로 나간 무기·궤적만 따로 → 앞에 선 적보다 위에 그림
    q = f"{O}g{t}_fist_anim"; o = []
    from scipy import ndimage
    for y, r in enumerate(rows):
        b = Image.open(f"{q}/c_rotation_urls_{D[y]}.png").convert("RGBA"); z = []
        for x, f in enumerate(r):
            if x not in (2, 3) or y in (3, 4, 5): z.append(Image.new("RGBA", f.size)); continue
            m = Image.new("L", f.size); m.paste(b.getchannel("A"), ((f.width - b.width) // 2, (f.height - b.height) // 2)); m = np.array(m) > 0
            a = np.array(f); c = a[..., :3].astype(int); al = a[..., 3] > 0; hi, lo = c.max(-1), c.min(-1); far = al & ~ndimage.binary_dilation(m, iterations=9)
            steel = al & (hi - lo < 42) & (hi > 88)                                   # 쇠·흰 궤적
            fire = al & (c[..., 0] > 225) & (c[..., 1] > 95) & (c[..., 2] < 150) & (c[..., 0] - c[..., 2] > 105)      # 불꽃(살빛 빼고)
            keep = steel | fire | far
            L, n = ndimage.label(keep, np.ones((3, 3))); sz = np.bincount(L.ravel()); keep &= sz[L] >= 14
            dark = al & (hi < 70); keep |= dark & ndimage.binary_dilation(keep, iterations=1)          # 테두리
            a[~keep] = 0
            z.append(Image.fromarray(a))
        o.append(z)
    return o
def spark(im, d):                                               # 창끝에 불꽃: 다섯 방향이 똑같은 모양
    a = np.array(im); yy, xx = np.nonzero(a[..., 3]); v = {"south": yy, "south-east": xx + yy, "east": xx, "north-east": xx - yy, "north": -yy}[d]; i = int(v.argmax()); cx, cy = int(xx[i]), int(yy[i])
    for n in range(12):
        g = n * np.pi / 6 + .26; lo, hi = (4, 10) if n % 2 else (5, 14)
        for r in np.arange(lo, hi, .5):
            x, y = int(round(cx + np.cos(g) * r)), int(round(cy + np.sin(g) * r))
            if 0 <= x < im.width and 0 <= y < im.height: a[y, x] = (255, 236, 130, 255) if r < lo + 3 else (255, 176, 32, 255)
    return Image.fromarray(a)
def grab(q, J, name, d):                                        # 애니 이름·방향 → 장면들
    for bi, b in enumerate(J["animations"]):
        for i, x in enumerate(b["directions"]):
            if b["display_name"] == name and x["direction"] == d: return [crumbs(clean(Image.open(f"{q}/c_animations_{bi}_directions_{i}_frames_{k}.png").convert("RGBA"))) for k in range(x["frame_count"])]
    raise KeyError((name, d))
for w, M in PICK.get(t, {}).items():
    q = f"{O}g{t}_{w}_anim"; J = json.load(open(q + "/info.json"))
    for n, P in M.items():
        rows = [[] for _ in D]
        for d, v in P.items():
            for name, fr in zip(v[0::2], v[1::2]):              # [이름, 번호들, 이름2, 번호들2] 처럼 이어 붙일 수도 있음. "~이름" = 반대쪽 방향을 뒤집어 옴
                m = name[0] == "~"
                if "|" in name: qq = f"{O}g{t}_{name.split('|')[0]}"; z = grab(qq, json.load(open(qq + "/info.json")), name.split("|")[1], d); rows[D.index(d)] += [z[k] for k in fr]; continue
                z = grab(q, J, name[1:], d.replace("east", "west")) if m else grab(q, J, name, d)
                rows[D.index(d)] += [z[k].transpose(Image.FLIP_LEFT_RIGHT) if m else z[k] for k in fr]
        if w in ("spear", "jav") and n == "attack":
            for d in D[:5]: rows[D.index(d)][2] = spark(rows[D.index(d)][2], d)
        rows = flip(w, "", rows); k = f"px_bar_g{t}_{w}_{n}"; print(k, put(k, rows))
        if n == "attack" and w != "bow": print(k + "_fx", put(k + "_fx", over(rows)))
json.dump(S, open(A + "slots.json", "w"), ensure_ascii=False, indent=1)
