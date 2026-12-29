"""휘두른 궤적·불꽃을 계산으로 그림(모든 방향이 같은 모양). 사용: python3 tools/px_slash.py [무기…]
칼끝 자리는 px_bar_g1_<무기>_attack 의 셋째 칸에서 재고, 어깨를 가운데로 '뒤 → 머리 위 → 칼끝'으로 도는 호를 그림 → px_slash_<무기>.png (8방향 × 4칸)"""
import json, os, sys
import numpy as np
from PIL import Image
B = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); A = f"{B}/godot/art/"
UP = [2, 0, 0, 5, 6, 5, 0, 0]                                     # art.gd FOOT_UP 과 같음
C = 176; FX, FY = C // 2, 120                                      # 칸 크기, 발 자리
# 무기: [위로 도는 높이, 띠 두께(0~1), 칼끝보다 더 나가는 만큼, 불꽃 크기]
W = {"sword": [48, .42, 1.15, 10]}
WHITE, MID, LOW = (255, 255, 255, 255), (214, 224, 236, 255), (150, 168, 192, 235)
Y1, Y2, Y3 = (255, 250, 214, 255), (255, 208, 64, 255), (240, 138, 28, 255)
P = np.array([0.0, -31.0])                                        # 어깨(발에서 위로)
def tip(im, c, foot, d):
    a = np.array(im.crop((2 * c, d * c, 3 * c, d * c + c))).astype(int); rgb = a[..., :3]; hi, lo = rgb.max(-1), rgb.min(-1)
    yy, xx = np.nonzero((a[..., 3] > 0) & (hi - lo < 45) & (hi > 125)); x = xx - c / 2; y = yy - foot + UP[d]
    i = int(np.argmax((x - P[0]) ** 2 + (y - P[1]) ** 2)); return np.array([x[i], y[i]], float)
def put(o, x, y, c):
    x, y = int(round(FX + x)), int(round(FY + y))
    if 0 <= x < C and 0 <= y < C: o[y, x] = c
def disc(o, p, r, c):
    k = int(np.ceil(r)); p = np.round(p)
    for dy in range(-k, k + 1):
        for dx in range(-k, k + 1):
            if dx * dx + dy * dy <= r * r: put(o, p[0] + dx, p[1] + dy, c)
def arc(o, d, a, h, th, lo, hi, thin=False):
    """초승달. 0 = 칼끝, 1 = 꼬리(등 뒤 위). 앞·뒤를 볼 때는 같은 초승달을 옆으로 눌러 세움(칼이 몸 앞뒤로 지나가므로)"""
    L = float(np.hypot(*a)); g1 = np.degrees(np.arctan2(a[1], a[0])); g0, sx = {0: (268.0, .2), 4: (42.0, .26)}.get(d, (-168.0, 1.0))
    if d == 4: g1 = -90.0
    def at(t, s=1.0):
        g = np.radians(g1 + (g0 - g1) * t); R = (L + (h - L) * min(1, t * 1.6)) * s; return P + np.array([np.cos(g) * R * sx, np.sin(g) * R])
    f = lambda t: np.clip((hi - t) / (hi - lo + 1e-6), 0, 1) ** .8
    if not thin:
        for t in np.arange(lo, hi, .0016):
            w = th * f(t)
            for q in np.arange(0, 1, .03): put(o, *at(t, 1 - w * q), WHITE if q < .36 else MID if q < .74 else LOW)
    for t in np.arange(lo, hi, .002): disc(o, at(t), .5 + (.5 if thin else .9) * f(t), WHITE)
    return at(max(lo, 0))
def star(o, p, r):
    for i in range(8):
        g = i * np.pi / 4; L = r * (1.0 if i % 2 == 0 else .66)
        for k in np.arange(0, L, .4): disc(o, p + k * np.array([np.cos(g), np.sin(g)]), 1.0 if k < L * .5 else .5, Y3 if k > L * .75 else Y2)
    disc(o, p, r * .34, Y1)
def rays(o, p, a, b, c):
    for i in range(10):
        g = i * np.pi / 5 + .3
        for k in np.arange(a, b, .4): put(o, *(p + k * np.array([np.cos(g), np.sin(g)])), c)
S = json.load(open(A + "slots.json"))
for w in sys.argv[1:] or W:
    h, th, ext, r = W[w]; k = f"px_bar_g1_{w}_attack"; im = Image.open(A + k + ".png").convert("RGBA"); s = S[k]; O = Image.new("RGBA", (C * 4, C * 8))
    for d in range(5):
        a = (tip(im, s["cell"], s["foot"], d) - P) * ext; a = a * (1.8 / ext) if d == 4 else a; print(w, d, np.round(a, 1))
        for f in range(4):
            o = np.zeros((C, C, 4), np.uint8)
            if f == 0: arc(o, d, a, h, th * .8, .38, 1)
            elif f == 1: e = arc(o, d, a, h, th, 0, .96); star(o, e, r)
            elif f == 2: e = arc(o, d, a, h, th, .02, .55, True); rays(o, e, r * .55, r * 1.25, Y2)
            else: rays(o, e, r * 1.05, r * 1.45, Y3)
            z = Image.fromarray(o); O.paste(z, (f * C, d * C))
            if d in (1, 2, 3): O.paste(z.transpose(Image.FLIP_LEFT_RIGHT), (f * C, {1: 7, 2: 6, 3: 5}[d] * C))
    n = f"px_slash_{w}"; O.save(A + n + ".png"); S[n] = {"kind": "px", "size": [C * 4, C * 8], "frames": 4, "cell": C, "base": 64, "foot": FY}
json.dump(S, open(A + "slots.json", "w"), ensure_ascii=False, indent=1)
