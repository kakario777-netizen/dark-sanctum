"""픽셀랩 동작(걷기·공격·쓰러짐) → 게임 시트 px_<이름>_<동작>.png. 사용: python3 tools/px_anim.py [이름…]"""
import json, os, sys
import numpy as np
from scipy import ndimage
from PIL import Image
B = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); A = f"{B}/godot/art/"
D = ["south", "south-east", "east", "north-east", "north", "north-west", "west", "south-west"]
SRC = {f"m_{k}": f"m1_{k}_anim" for k in ("zombie", "imp", "quill", "merc", "brute", "shaman")} | {f"m_{k}": f"m2_{k}_anim" for k in ("rogue", "lancer", "skel", "raven")} | {f"m_{k}": f"m3_{k}_anim" for k in ("archer", "goat", "crow", "skarcher", "skmage", "afflicted", "wraith", "mayor", "stargazer")} | {f"m_{k}": f"m4_{k}_anim" for k in ("smith", "matron", "vampire", "doll", "arach")} | {f"m_{d}": f"m5_{k}_anim" for k, d in (("piglet", "pigs"), ("hog", "pigh"), ("ironboar", "pigi"), ("hollow", "hollow"))} | {f"npc_{k}": f"npc1_{k}_{v}_anim" for k, v in json.load(open(f"{B}/pixellab/npc1_pick.json")).items()}
SRC |= {f"m_{k}": f"m6_{k}_anim" for k in ("leaper", "panther", "slinger", "scarab", "vulture", "raider", "maggot", "viper", "mummy", "unraveler")} | {f"npc2_{k}": f"n2_{k}_anim" for k in ("smith", "magic", "potion", "gambler", "captain", "dye", "water", "ferry")}
SRC |= {f"m_{k}": f"m7_{k}_anim" for k in ("bat", "embalmer", "darkelder", "queen", "baboon", "brute2")}
SRC |= {f"m_{k}": f"m8_{k}_anim" for k in ("reader", "king")}
SRC |= {f"m_{k}": f"m9_{k}_anim" for k in ("mosquito", "hulk", "blow", "dshaman", "frog", "zealot", "cantor", "bonedoll")} | {f"npc3_{k}": f"n3_{k}_anim" for k in ("smith", "potion", "gambler", "captain", "magic", "chief", "netgran")}
SRC |= {f"m_{k}": f"m10_{k}_anim" for k in ("council", "gaon")}
SRC |= {f"m_{k}": f"m11_{k}_anim" for k in ("hound", "houndma", "weeper", "spitter", "knight", "shoulder", "glass", "convict", "seohan", "judge", "forgeman", "mujin")} | {f"npc4_{k}": f"n4_{k}_anim" for k in ("smith", "potion", "gambler", "captain", "magic", "chief", "watch")}
SRC |= {f"m_{d}": f"m12_{k}_anim" for k, d in (("sleeper", "sleeper"), ("yeti", "yeti"), ("icewolf", "icewolf"), ("iceworm", "iceworm"), ("owl", "owl"), ("icicle", "icicle"), ("stag", "stag"), ("golem", "golem"), ("wisp2", "wisp5"), ("doran", "haesol"), ("nuri", "nuri"), ("garam", "garam"), ("oven", "oven"))} | {f"npc5_{k}": f"n5_{k}_anim" for k in ("smith", "potion", "gambler", "captain", "magic", "chief", "rope")}
def cape(i):                                              # 재기사 뒷모습 하나만 주황 망토로 나온 것 → 다른 방향과 같은 검붉은색
    import numpy as np
    a = np.array(i).astype(float); r, g, b = a[..., 0], a[..., 1], a[..., 2]; m = (a[..., 3] > 0) & (r > 60) & (r < 205) & (g > r * .38) & (g < r * .72) & (b < g * .75); a[m, 1] = r[m] * .16; a[m, 2] = r[m] * .26; a[m, 0] *= .9; return Image.fromarray(a.clip(0, 255).astype("uint8"))
def ember(o):                                             # 붉은 악마: 잿빛 살 → 검붉은 재 빛 (px_actors.py 와 같은 값)
    a = np.array(o).astype(float); r = a[..., :3]; g = (r.max(-1) - r.min(-1) < 26) & (r.max(-1) > 40) & (r.max(-1) < 185); a[g, :3] = r[g] * (.98, .66, .60)
    return Image.fromarray(a.clip(0, 255).astype("uint8"))
def fire(o):                                              # 주술사: 방향마다 제각각인 마법 빛(하늘·초록·보라)을 불빛 하나로
    a = np.array(o).astype(float); r = a[..., :3]; mx = r.max(-1); mn = r.min(-1); red = (r[..., 0] >= r[..., 1]) & (r[..., 0] >= r[..., 2])
    g = (a[..., 3] > 0) & (mx > 150) & ((mx - mn > 70) & ~red | (r[..., 2] > r[..., 0] + 25) & (mx > 185) | (r[..., 0] > 150) & (r[..., 2] > r[..., 1] + 60) & (r[..., 2] > 120))
    v = r[g].mean(-1) / 255; a[g, 0] = 255; a[g, 1] = np.clip(60 + v * 210, 0, 245); a[g, 2] = np.clip(v * v * 190 - 10, 10, 190); return Image.fromarray(a.clip(0, 255).astype("uint8"))
def clean(f):                                             # 몸에서 떨어진 작은 점(피·먼지 부스러기) 지우기
    a = np.array(f); m = a[..., 3] > 0; L, n = ndimage.label(m, np.ones((3, 3)))
    if n > 1:
        z = np.bincount(L.ravel()); z[0] = 0
        for i in range(1, n + 1):
            if z[i] < 14 and i != z.argmax(): a[L == i] = 0
    return Image.fromarray(a)
# 방향 하나가 잘못 나온 것(등에 입이 생김, 주먹이 화면만 해짐, 시체가 칸 밖으로 잘림) → 비슷한 방향 그림을 빌려 씀. (이름, 동작): {방향: (빌릴 방향, 좌우 뒤집기)}
LEND = {("m_wisp5", "attack"): {3: (5, 1)}, ("m_icicle", "die"): {0: (1, 0)}, ("m_iceworm", "attack"): {4: (3, 0)}, ("m_golem", "die"): {3: (5, 0)}, ("m_haesol", "attack"): {5: (4, 0)}, ("m_spitter", "attack"): {4: (5, 0)}, ("m_shoulder", "attack"): {4: (5, 0)}, ("m_judge", "die"): {6: (2, 1), 7: (1, 1), 3: (4, 0), 5: (4, 0)}, ("m_shoulder", "die"): {6: (2, 1)}}
def faceless(f):                                          # 길 잃은 등불: 두건 속에 앳된 얼굴이 보임 → 까만 빈 두건과 파란 눈빛
    a = np.array(f.convert("RGBA")); r, g, b = [a[..., k].astype(int) for k in range(3)]; h = a.shape[0]; ys0 = np.where(a[..., 3].any(1))[0]
    if not len(ys0): return f
    top = ys0[0]; hh = ys0[-1] - top; m = (a[..., 3] > 0) & (r > 165) & (g > 110) & (r > b + 18) & (np.arange(h)[:, None] < top + hh * .55); L, n = ndimage.label(ndimage.binary_dilation(m, np.ones((3, 3)), 2))
    if n == 0 or m.sum() < 10: return f
    z = ndimage.sum(m, L, range(1, n + 1)); k = int(np.argmax(z)) + 1; ys, xs = np.where((L == k) & m); y0, y1, x0, x1 = ys.min() - 3, ys.max() + 1, xs.min() - 1, xs.max() + 1; cy, cx = (y0 + y1) / 2, (x0 + x1) / 2; yy, xx = np.mgrid[:h, :a.shape[1]]
    e = (((yy - cy) / max(1, (y1 - y0) / 2 + .6)) ** 2 + ((xx - cx) / max(1, (x1 - x0) / 2 + .6)) ** 2 <= 1.08) & (a[..., 3] > 0); a[e, :3] = (12, 13, 24)
    if x1 - x0 >= 5:
        for ex in (cx - (x1 - x0) * .2, cx + (x1 - x0) * .2): a[int(cy), int(round(ex)), :3] = (150, 220, 255); a[int(cy) + 1, int(round(ex)), :3] = (70, 130, 210)
    return Image.fromarray(a)
def cinder(f):                                            # 장군의 마지막: 새까만 덩어리 → 결이 보이는 잿더미
    a = np.array(f).astype(float); m = a[..., 3] > 0; L = a[..., :3].max(-1); k = m & (L < 62)
    if not k.any(): return f
    up = ndimage.distance_transform_edt(np.pad(m, 1))[1:-1, 1:-1]; h, w = m.shape; top = np.where(m.any(0), m.argmax(0), h); y = np.arange(h)[:, None] - top[None, :]
    n = np.random.RandomState(7).rand(h // 2 + 1, w // 2 + 1).repeat(2, 0).repeat(2, 1)[:h, :w]; v = np.clip(132 - y * 3.2, 62, 132) + np.floor(n * 4) * 9 - 14 + L * .5
    v = np.where(up <= 1, 34, v); c = np.stack([v, v * .95, v * .92], -1); a[k, :3] = c[k]; e = k & (up > 2) & (n > .93); a[e, :3] = (214, 96, 34); return Image.fromarray(a.clip(0, 255).astype("uint8"))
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
                if k == "m_knight" and d == "north-east": fr = [cape(f) for f in fr]
                if k == "m_wisp5" and d not in D[3:6]: fr = [faceless(f) for f in fr]
                rows.append(fr)
            for d, (e, fl) in LEND.get((k, n), {}).items(): rows[d] = [f.transpose(Image.FLIP_LEFT_RIGHT) if fl else f for f in rows[e]]
            if (k, n) == ("m_mujin", "die"): rows = [r[:6] + [cinder(f) for f in r[6:]] for r in rows]
            w = max(f.width for r in rows for f in r); m = max(map(len, rows)); o = Image.new("RGBA", (w * m, w * 8))
            for y, r in enumerate(rows):
                for x in range(m):
                    if r: f = r[min(x, len(r) - 1)]; o.paste(f, (x * w + (w - f.width) // 2, y * w + (w - f.height) // 2))
            if k == "m_imp": o = ember(o)
            if k == "m_shaman": o = fire(o)
            b = S["px_" + k]; key = f"px_{k}_{n}"; o.save(A + key + ".png")
            S[key] = {"kind": "px", "size": list(o.size), "frames": m, "cell": w, "base": 64, "foot": b["foot"] + (w - b["cell"]) // 2}; print(key, m, w)
    json.dump(S, open(A + "slots.json", "w"), ensure_ascii=False, indent=1)
if __name__ == "__main__": run()
