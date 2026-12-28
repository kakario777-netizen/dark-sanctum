"""벌레 구름: 벌레 여든 마리가 도는 모습을 코드로 그림(방향 8줄 모두 같음). px_m_swarm[_walk|_attack|_die]"""
import json, os
import numpy as np
from PIL import Image
A = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "godot/art/"); C = 60; N = 84; S = json.load(open(A + "slots.json")); R = np.random.RandomState(4)
ph = R.uniform(0, 2 * np.pi, N); rad = R.uniform(.15, 1, N) ** .6; tilt = R.uniform(-.9, .9, N); sp = R.choice([1, 1, 2, -1], N); hy = R.uniform(-1, 1, N); drop = R.uniform(0, .5, N); lx = R.uniform(-22, 22, N); big = R.rand(N) < .4
BODY = [(26, 22, 20), (46, 36, 26), (72, 54, 30), (18, 18, 24)]
def frame(kind, f, F=8):
    a = np.zeros((C, C, 4), np.uint8); t = f / F; q = np.argsort(np.sin(ph + sp * 2 * np.pi * t))
    for i in q:
        an = ph[i] + sp[i] * 2 * np.pi * t; r = rad[i]
        x = 30 + np.cos(an) * r * 23; y = 32 + hy[i] * 17 * (1 - r * .3) + np.sin(an) * r * 7 + tilt[i] * np.cos(an) * 8
        if kind == "attack": k = np.sin(np.pi * t); x = 30 + (x - 30) * (1 - .45 * k); y = 32 + (y - 32) * (1 - .35 * k) + 12 * k
        if kind == "die":
            u = np.clip((t - drop[i]) / .45, 0, 1); x = x + (30 + lx[i] * 1.1 - x) * u; y = y + (50 + (i % 7) - y) * u * u
            if u >= 1 and i % 3: continue
        x, y = int(round(x)), int(round(y)); c = BODY[i % 4]; w = (f + i) % 2 == 0 and not (kind == "die" and t > .8)
        def px(u, v, col):
            if 0 <= u < C and 0 <= v < C: a[v, u] = (*col, 255)
        px(x, y, c); px(x + 1, y, c); px(x, y + 1, tuple(int(z * .6) for z in c))
        if big[i]: px(x + 2, y, c); px(x + 1, y + 1, c); px(x - 1, y, (150, 60, 30) if i % 5 == 0 else c)
        if w: px(x, y - 1, (150, 146, 132)); px(x + 1, y - 2, (112, 108, 98))
        else: px(x + 1, y - 1, (112, 108, 98))
    return Image.fromarray(a)
for n, F in (("", 1), ("_walk", 8), ("_attack", 8), ("_die", 8)):
    o = Image.new("RGBA", (C * F, C * 8))
    for f in range(F):
        z = frame(n[1:], f if n != "_die" else f + 1, 8)
        for d in range(8): o.paste(z, (f * C, d * C))
    k = "px_m_swarm" + n; o.save(A + k + ".png"); S[k] = {"kind": "sheet" if n == "" else "px", "size": list(o.size), "frames": F, "cell": C, "base": 64, "foot": 58}
# 도깨비불: 푸른 불덩이 (어른거림 8장, 때릴 때 부풀고, 죽을 때 꺼짐)
def wisp(kind, f, F=8):
    a = np.zeros((C, C, 4), np.uint8); t = f / F; yy, xx = np.mgrid[0:C, 0:C]; r = 11.0 + 1.2 * np.sin(2 * np.pi * t); cy = 34 + 1.6 * np.sin(2 * np.pi * t)
    if kind == "attack": r *= 1 + .45 * np.sin(np.pi * t)
    if kind == "die": r *= max(0, 1 - t * 1.05); cy += 14 * t
    if r < 1.5: return Image.fromarray(a)
    d = np.hypot(xx - 30, (yy - cy)); up = np.clip((cy - yy) / 22, 0, 1); w = r * (1 - up) * (.9 + .16 * np.sin(yy * .7 + 2 * np.pi * t)); fl = (np.abs(xx - 30 - 2.4 * up * np.sin(yy * .35 - 2 * np.pi * t)) < w * .8) & (yy < cy) & (yy > cy - 26 * r / 11)
    for lim, c in ((1.0, (28, 60, 120)), (.82, (52, 120, 200)), (.58, (120, 200, 240)), (.32, (232, 250, 255))):
        a[(d < r * lim) | (fl & (np.abs(xx - 30) < w * lim * .8) & (yy > cy - 26 * r / 11 * lim))] = (*c, 255)
    if kind != "die":
        for e in (-4, 4): a[int(cy) - 1:int(cy) + 2, 30 + e:32 + e] = (18, 30, 70, 255)
    return Image.fromarray(a)
for n, F in (("", 1), ("_walk", 8), ("_attack", 8), ("_die", 8)):
    o = Image.new("RGBA", (C * F, C * 8))
    for f in range(F):
        z = wisp(n[1:], f if n != "_die" else f + 1)
        for d in range(8): o.paste(z, (f * C, d * C))
    k = "px_m_wisp" + n; o.save(A + k + ".png"); S[k] = {"kind": "sheet" if n == "" else "px", "size": list(o.size), "frames": F, "cell": C, "base": 64, "foot": 58}
json.dump(S, open(A + "slots.json", "w"), ensure_ascii=False, indent=1)
