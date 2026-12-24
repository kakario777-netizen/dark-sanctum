"""첫 마을 배치 미리보기. 배치는 모닥불을 (0,0)으로 한 게임 칸 좌표(town1.json)로 저장해 게임에 그대로 쓴다.
화면: sx=(x-y)*26, sy=(x+y)*13 (도트). 폰 한 화면 = 666x307 도트. python3 tools/px_town.py <출력폴더>"""
import os, sys, json, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageChops
B = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); P = f"{B}/pixellab/pick/"; OUT = sys.argv[1]
R = 18; W, H = 2140, 1130; CX, CY = 1070, 600           # 목책 반지름(칸), 전체 그림 크기, 모닥불 자리
S = lambda x, y: (CX + (x - y) * 26, CY + (x + y) * 13)
T = lambda sx, sy: ((sx / 26 + sy / 13) / 2, (sy / 13 - sx / 26) / 2)   # 모닥불에서의 도트 거리 → 칸
_i = {}
def L(n):
    if n in _i: return _i[n]
    fl = n.endswith("~"); m = n.rstrip("~")
    if m.startswith("npc:"):
        _, k, d = m.split(":"); v = json.load(open(f"{B}/pixellab/npc1_pick.json"))[k]; i = Image.open(f"{B}/pixellab/out/npc1_{k}_{v}/c_rotation_urls_{d}.png").convert("RGBA"); i = i.crop(i.getbbox())
    elif m.startswith("hero"):
        i = Image.open(f"{B}/godot/art/px_bar_t1_idle.png").convert("RGBA").crop((0, 64 * int(m[4:]), 64, 64 * int(m[4:]) + 64)); i = i.crop(i.getbbox())
    elif m in ("campfire", "torch"):
        a = Image.open(P + m + "_anim.png").convert("RGBA"); w = a.width // 8; i = a.crop((2 * w, 0, 3 * w, a.height)); i = i.crop(i.getbbox())
    else: i = Image.open(P + m + ".png").convert("RGBA")
    if m == "wagon":                                       # 그림에 같이 그려진 회색 그림자 빼기(새 그림자와 겹침)
        a = np.array(i); a[(a[..., :3] == (78, 79, 78)).all(-1)] = 0; i = Image.fromarray(a)
    if m == "palisade":                                    # 바닥 칸 기울기(1:2)에 맞춰 한 줄씩 밀기 → 이어 붙여도 어긋나지 않음
        a = np.array(i); ex = round(i.width * .16); o = np.zeros((i.height + ex, i.width, 4), np.uint8)
        for x in range(i.width): s = ex - round(x * .16); o[s:s + i.height, x] = a[:, x]
        i = Image.fromarray(o); i = i.crop(i.getbbox())
    if fl: i = i.transpose(Image.FLIP_LEFT_RIGHT)
    _i[n] = i; return i
BOX = {"tent_a", "tent_b", "tent_heal", "wagon", "forge", "stall", "stash", "crate", "sacks", "firewood", "bench", "rock_a", "rock_d", "rock_b", "well", "rack", "cliff_a", "log", "campfire", "anvil", "chest"}
LINE = {"palisade", "gate"}; NO = {"wp"}
def shadow(M, n, x, y):
    """물건 모양 그림자: 땅에 닿은 윤곽에서 시작해 오른쪽 뒤로 눕는다. M = 전체 그림자 판(겹쳐도 더 진해지지 않음)"""
    m = n.rstrip("~"); a = np.array(L(n))[..., 3] > 60; h, w = a.shape; x0, y0 = round(x - w / 2), round(y - h)
    def put(px, py):
        px = np.asarray(px).round().astype(int); py = np.asarray(py).round().astype(int); k = (px >= 0) & (py >= 0) & (px < M.shape[1]) & (py < M.shape[0]); M[py[k], px[k]] = 1
    if m in NO: return
    if m in BOX or m in LINE:
        c = np.where(a.any(0))[0]; yb = h - 1 - np.argmax(a[::-1][:, c], 0)
        if m in LINE: base = (h - 1) - (w - 1 - c if n.endswith("~") else c) * (.5 if m == "palisade" else .37); ok = yb >= base - (8 if m == "palisade" else 26); up = 62
        else: ok = yb > h - 1 - min(w * .5, h * .62); up = h - w * .3
        c, yb = c[ok], yb[ok]; ln = max(5, up * (.34 if m in BOX else .3))
        for k in np.arange(-1, ln, .5):
            for t in range(4): put(x0 + c + k * .92 + 1, y0 + yb - k * .30 - t + 2)
    else:
        ys, xs = np.where(a); z = h - 1 - ys
        put(x0 + xs + z * .52, y0 + h - 1 - z * .20); put(x0 + xs + z * .52, y0 + h - z * .20)
        f = np.where(a[int(h * .93):].any(0))[0]                # 발밑
        if len(f):
            mx, rw = x0 + f.mean(), max(5, (f.max() - f.min()) * .52)
            yy, xx = np.mgrid[-4:5, -int(rw) - 1:int(rw) + 2]; e = (xx / rw) ** 2 + (yy / max(2.2, min(4.5, rw * .22))) ** 2 <= 1; put(mx + xx[e], y0 + h - 2 + yy[e])
# ---------------- 배치: (모닥불에서 도트 거리 x, y, 그림)
A = [(0, 14, "campfire"), (-92, 6, "bench~"), (86, -36, "bench"), (-52, 62, "stump_seat"), (74, 56, "stump_seat"), (-70, 34, "hero1"),
 (12, 150, "wp"), (-196, -34, "stash"), (158, -92, "banner"), (-158, -100, "banner"), (212, 40, "well"), (-250, 70, "sign"),
 # 치유소(왼쪽 위)
 (-452, -128, "tent_heal"), (-372, -86, "npc:healer:south-east"), (-548, -82, "camp_pot"), (-340, -152, "lantern"), (-566, -122, "urn"), (-590, -100, "urn"), (-506, -46, "stump_seat"), (-420, -40, "bench"), (-376, -186, "sacks"), (-312, -120, "crate"),
 # 현자(위)
 (-54, -272, "tent_b"), (24, -226, "npc:elder:south"), (-128, -236, "crate"), (-150, -214, "urn"), (88, -262, "lantern"), (-22, -196, "bench"), (62, -300, "totem"), (120, -226, "chest"),
 # 대장간(오른쪽 위)
 (412, -188, "forge"), (336, -150, "anvil"), (372, -118, "npc:smith:south-west"), (500, -136, "rack"), (330, -222, "firewood"), (296, -206, "firewood"), (520, -92, "barrel"), (490, -80, "barrel"), (270, -160, "torch"), (446, -92, "crate"),
 # 상점(오른쪽)
 (640, 16, "stall"), (566, 56, "npc:gambler:south-west"), (728, 30, "crate"), (700, 58, "sacks"), (536, -12, "torch"), (752, 6, "barrel"), (766, 26, "barrel"), (634, 74, "chest"), (590, -46, "crate"),
 # 훈련장(아래)
 (96, 318, "npc:captain:west"), (-18, 286, "dummy"), (30, 352, "dummy"), (-66, 344, "dummy"), (176, 268, "rack"), (-118, 288, "banner"), (204, 316, "torch"), (128, 252, "rack"), (-150, 330, "torch"), (-160, 262, "sacks"),
 # 마차 쉼터(왼쪽 아래)
 (-470, 148, "wagon"), (-372, 178, "npc:caravan:south-east"), (-628, 60, "tent_a"), (-402, 112, "sacks"), (-262, 208, "crate"), (-228, 218, "barrel"), (-330, 128, "torch"), (-574, 22, "firewood"), (-534, 92, "camp_pot"), (-300, 256, "bench~"), (-196, 232, "barrel")]
ROADS = [((0, 0), T(-400, -60)), ((0, 0), T(20, -200)), ((0, 0), T(330, -90)), (T(200, 10), T(560, 80)), (T(0, 40), T(40, 330)), (T(-60, 10), T(-330, 190)), ((3, 1), (R + 9, 2))]
def droad(x, y):
    b = 99
    for (ax, ay), (bx, by) in ROADS:
        t = max(0, min(1, ((x - ax) * (bx - ax) + (y - ay) * (by - ay)) / ((bx - ax) ** 2 + (by - ay) ** 2))); wob = .5 * math.sin((x + y) * .9 + ax)
        b = min(b, math.hypot(x - ax - t * (bx - ax), y - ay - t * (by - ay)) + wob)
    return b
rnd = lambda s, t, l: l[(s * 73856093 ^ t * 19349663) % 9973 % len(l)]
def floor(x, y):
    r = math.hypot(x, y); q = max(abs(x), abs(y)); n = .7 * math.sin(x * 1.7 + y * .6) + .5 * math.sin(y * 2.1 - x * .8)
    if r + n * .5 < 5.2: return ["cobble_a", "cobble_b"]
    if droad(x, y) < 1.3: return ["*dirt_a", "*dirt_b", "*mud_a"]
    if droad(x, y) < 1.9: return ["+dirt_a", "+mud_c"]
    if q > R + .3 or q > R - 1.6 + n: return ["grass_a", "grass_b", "grass_a", "gstone_a", "gstone_b"]
    return ["mud_a", "mud_b", "mud_c", "mud_d", "mud_a", "mud_b", "straw_a", "mud_c"]
def tile(n):
    i = Image.open(f"{P}tile_{n.strip('*+')}.png").convert("RGBA"); k = {"*": 1.55, "+": 1.25}.get(n[0])
    if k: al = i.getchannel("A"); i = i.point(lambda v: min(255, int(v * k))); i.putalpha(al)
    return i
def build():
    # 바닥: 흙·풀·길·돌바닥을 통째로 깐 뒤, 경계를 도트 단위로 들쭉날쭉하게 섞는다(마름모 계단이 안 보이게)
    def layer(ns):
        o = Image.new("RGBA", (W, H)); g = {n: tile(n) for n in ns}
        for x in range(-48, 49):
            for y in range(-48, 49):
                sx, sy = S(x, y)
                if -60 < sx < W + 60 and -30 < sy < H + 30: n = ns[(x * 73856093 ^ y * 19349663) % 9973 % len(ns)]; o.paste(g[n], (sx - 26, sy - 13), g[n])
        return np.array(o.convert("RGB"), np.float32)
    rs = np.random.RandomState(5)
    def noise(c): return np.array(Image.fromarray((rs.rand(H // c + 2, W // c + 2) * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC), np.float32) / 255 - .5
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); u = ((xx - CX) / 26 + (yy - CY) / 13) / 2; v = ((yy - CY) / 13 - (xx - CX) / 26) / 2
    n1 = noise(28) * 2.4 + noise(9) * 1.1 + (rs.rand(H, W).astype(np.float32) - .5) * .55
    f = layer(["mud_a", "mud_b", "mud_c", "mud_d", "mud_a", "mud_b", "straw_a", "mud_c"]); q = np.maximum(abs(u), abs(v)); rr = np.hypot(u, v)
    dr = np.full((H, W), 99, np.float32)
    for (ax, ay), (bx, by) in ROADS:
        t = np.clip(((u - ax) * (bx - ax) + (v - ay) * (by - ay)) / ((bx - ax) ** 2 + (by - ay) ** 2), 0, 1); dr = np.minimum(dr, np.hypot(u - ax - t * (bx - ax), v - ay - t * (by - ay)))
    def mix(l, m): f[m] = l[m]
    mix(layer(["grass_a", "grass_b", "grass_a", "gstone_a", "gstone_b"]), q + n1 * .9 > R - 1.1)
    di = layer(["dirt_a", "dirt_b", "mud_a"]); mix(di * 1.22, dr + n1 * .6 < 1.7); mix(di * 1.42, dr + n1 * .6 < 1.15)
    mix(layer(["cobble_a", "cobble_b"]) * 1.12, rr + n1 * .7 < 5.0)
    o = Image.fromarray(np.clip(f, 0, 255).astype(np.uint8)).convert("RGBA")
    it = [(CX + a, CY + b, n) for a, b, n in A]
    step = 96 / 26; gy = -R + step * 5.5                                  # 목책: 네 변. 정문은 오른쪽 아래 변(x=R)
    for e in range(int(2 * R / step) + 1):
        c = -R + step * (e + .5)
        if c > R + .4: break
        for x, y, n in ((-R, c, "palisade"), (R, c, "palisade"), (c, -R, "palisade~"), (c, R, "palisade~")):
            if n == "palisade" and x == R and abs(c - gy) < 1.5: continue
            sx, sy = S(x, y); it.append((sx, sy + 24, n))
    sx, sy = S(R, gy); it.append((sx, sy + 26, "gate")); it += [(sx - 112, sy + 24, "torch"), (sx + 60, sy - 66, "torch")]
    random.seed(12); used = [(a, b, 46) for a, b, n in it]
    def free(x, y, d): return all(((x - a) / 1.0) ** 2 + ((y - b) * 1.7) ** 2 > (d + q * .4) ** 2 for a, b, q in used)
    for _ in range(9000):                                     # 목책 밖 숲: 아래쪽 담 앞은 낮은 것만(마을을 가리지 않게)
        x, y = random.uniform(-46, 46), random.uniform(-46, 46); q = max(abs(x), abs(y)); sx, sy = S(x, y)
        if q < R + 1.6 or not (-60 < sx < W + 60 and 20 < sy < H + 190) or droad(x, y) < 5.5: continue
        front = x > 0 and abs(x) >= abs(y) or y > 0 and abs(y) > abs(x)
        if front and q < R + 7.5: n, d = random.choice([("bush_a", 60), ("rock_a", 74), ("grass_a", 30), ("grass_b", 30), ("bush_b", 50), ("rock_c", 44), ("stump", 60), ("fern", 32)])
        else: n, d = random.choice([("pine_a", 84), ("pine_b", 80), ("pine_a", 84), ("pine_b", 80), ("dead_a", 100), ("oak_a", 116), ("pine_c", 62), ("willow", 110), ("rock_b", 70), ("bush_a", 50), ("log", 90)])
        if free(sx, sy, d): used.append((sx, sy, d)); it.append((sx, sy, n))
    k = 0
    for _ in range(4000):                                     # 담 안쪽: 구석에만 나무, 풀은 드문드문
        x, y = random.uniform(-R + 1, R - 1), random.uniform(-R + 1, R - 1); sx, sy = S(x, y)
        q = max(abs(x), abs(y))
        if math.hypot(x, y) < 8 or droad(x, y) < 2.4 or (q < R - 4.5 and math.sin(x * .8 + 1) * math.sin(y * .75) < .72): continue
        n, d = random.choice([("grass_a", 20), ("grass_b", 18), ("grass_b", 18), ("rock_c", 60), ("fern", 40), ("bush_a", 60)])
        if (abs(x) > R - 5 and abs(y) > R - 5) and x + y < 6: n, d = random.choice([("pine_a", 92), ("dead_b", 80), ("pine_c", 70), ("stump", 70)])
        if free(sx, sy, d) and k < 60: used.append((sx, sy, d)); it.append((sx, sy, n)); k += 1
    for x, y, n in it[:len(A)]:
        u, v = T(x - CX, y - CY)
        if max(abs(u), abs(v)) > R - 1.2: print("담에 너무 붙음", n, round(u, 1), round(v, 1))
    M = np.zeros((H, W), np.uint8)
    for x, y, n in it: shadow(M, n, x, y)
    sh = Image.new("RGBA", (W, H), (6, 7, 14, 0)); sh.putalpha(Image.fromarray(M * 118)); o.alpha_composite(sh)
    for x, y, n in sorted(it, key=lambda q: (q[2] != "wp", q[1])):
        i = L(n); o.paste(i, (round(x - i.width / 2), round(y - i.height)), i)
    json.dump({"R": R, "gate": [R, gy], "items": [{"n": n, "x": round(T(x - CX, y - CY)[0], 2), "y": round(T(x - CX, y - CY)[1], 2)} for x, y, n in it if max(map(abs, T(x - CX, y - CY))) < R + 2]}, open(f"{B}/pixellab/town1.json", "w"), ensure_ascii=False)
    pts = [(CX, CY, 330, (120, 70, 26))] + [(x, y - 62, 130, (110, 60, 24)) for x, y, n in it if n == "torch"] + [(x + 10, y - 40, 110, (120, 92, 44)) for x, y, n in it if n == "lantern"] + [(x - 8, y - 30, 130, (110, 54, 20)) for x, y, n in it if n == "forge"] + [(x, y - 20, 90, (24, 66, 80)) for x, y, n in it if n == "wp"]
    m = Image.new("RGB", (W // 4, H // 4), (172, 165, 176))
    for x, y, r, c in pts:
        q = Image.new("RGB", m.size); d = ImageDraw.Draw(q)
        for k in range(20): s = (1 - k / 20) * r / 4; f = (k / 20) ** 1.25; d.ellipse((x / 4 - s, y / 4 - s * .6, x / 4 + s, y / 4 + s * .6), fill=tuple(int(v * f) for v in c))
        m = ImageChops.add(m, q)
    return ImageChops.multiply(o.convert("RGB"), m.filter(ImageFilter.GaussianBlur(4)).resize((W, H), Image.BILINEAR))
o = build(); o.save(f"{OUT}/마을_전체.png")
VW, VH = 666, 307
for n, a, b in (("광장", 0, 10), ("치유소", -440, -90), ("현자", 0, -210), ("대장간", 410, -150), ("상점", 620, 20), ("훈련장", 60, 300), ("마차쉼터", -520, 150), ("정문", 430, 270)):
    x, y = CX + a - VW // 2, CY + b - VH // 2 - 14; o.crop((x, y, x + VW, y + VH)).resize((2331, 1075), 0).save(f"{OUT}/마을_{n}.png")
