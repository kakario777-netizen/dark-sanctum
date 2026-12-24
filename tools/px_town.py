"""첫 마을 배치 미리보기. 배치는 모닥불을 (0,0)으로 한 게임 칸 좌표(town1.json)로 저장해 게임에 그대로 쓴다.
화면: sx=(x-y)*26, sy=(x+y)*13 (도트). 폰 한 화면 = 666x307 도트. python3 tools/px_town.py <출력폴더>"""
import os, sys, json, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageChops
B = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); P = f"{B}/pixellab/pick/"; OUT = sys.argv[1]; TIGHT = "성글게" not in sys.argv   # 담은 통나무를 틈 없이 붙인 것이 기본
R = 18; W, H = 2140, 1130; CX, CY = 1070, 600           # 목책 반지름(칸), 전체 그림 크기, 모닥불 자리
S = lambda x, y: (CX + (x - y) * 26, CY + (x + y) * 13)
T = lambda sx, sy: ((sx / 26 + sy / 13) / 2, (sy / 13 - sx / 26) / 2)   # 모닥불에서의 도트 거리 → 칸
_i = {}
def L(n):
    if n in _i: return _i[n]
    fl = n.endswith("~"); m = n.rstrip("~")
    if m.startswith("post"): i = None
    elif m.startswith("npc:"):
        _, k, d = m.split(":"); v = json.load(open(f"{B}/pixellab/npc1_pick.json"))[k]; i = Image.open(f"{B}/pixellab/out/npc1_{k}_{v}/c_rotation_urls_{d}.png").convert("RGBA"); i = i.crop(i.getbbox())
    elif m.startswith("hero"):
        i = Image.open(f"{B}/godot/art/px_bar_t1_idle.png").convert("RGBA").crop((0, 64 * int(m[4:]), 64, 64 * int(m[4:]) + 64)); i = i.crop(i.getbbox())
    elif m in ("campfire", "torch"):
        a = Image.open(P + m + "_anim.png").convert("RGBA"); w = a.width // 8; i = a.crop((2 * w, 0, 3 * w, a.height)); i = i.crop(i.getbbox())
    else: i = Image.open(P + m + ".png").convert("RGBA")
    if m == "wagon":                                       # 그림에 같이 그려진 회색 그림자 빼기(새 그림자와 겹침)
        a = np.array(i); a[(a[..., :3] == (78, 79, 78)).all(-1)] = 0; i = Image.fromarray(a)
    if m.startswith("post"):                               # 목책 말뚝 하나 + 다음 말뚝까지의 가로대. 13도트(반 칸)마다 6.5도트씩 올라가 이음매 없이 이어짐
        k = int(m[4:]); a = np.array(Image.open(P + "palisade.png").convert("RGBA")); x0 = 1 + 13 * k; bt = 93 - round(5.9 * k)
        o = np.zeros((66, 28, 4), np.uint8); c = a[max(0, bt - 53):bt + 1, x0:x0 + 14]; o[54 - len(c):54, 9:23] = c; i = Image.fromarray(o[:54])
        if TIGHT: o = np.array(i); o[:, 19:] = 0; i = Image.fromarray(o)
    if fl: i = i.transpose(Image.FLIP_LEFT_RIGHT)
    _i[n] = i; return i
BOX = {"tent_a", "tent_b", "tent_heal", "wagon", "forge", "stall", "stash", "crate", "sacks", "firewood", "bench", "rock_a", "rock_d", "rock_b", "well", "rack", "cliff_a", "log", "campfire", "anvil", "chest"}
LINE = {"gate"} | {f"post{k}" for k in range(7)}; NO = {"wp"}
def shadow(M, n, x, y):
    """물건 모양 그림자: 땅에 닿은 윤곽에서 시작해 오른쪽 뒤로 눕는다. M = 전체 그림자 판(겹쳐도 더 진해지지 않음)"""
    m = n.rstrip("~"); a = np.array(L(n))[..., 3] > 60; h, w = a.shape; x0, y0 = round(x - w / 2), round(y - h)
    def put(px, py):
        px = np.asarray(px).round().astype(int); py = np.asarray(py).round().astype(int); k = (px >= 0) & (py >= 0) & (px < M.shape[1]) & (py < M.shape[0]); M[py[k], px[k]] = 1
    if m in NO: return
    if m in BOX or m in LINE:
        c = np.where(a.any(0))[0]; yb = h - 1 - np.argmax(a[::-1][:, c], 0)
        if m in LINE: base = (h - 1) - (c * .37 if m == "gate" else 0); ok = yb >= base - (26 if m == "gate" else 12); up = 62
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
A = [(0, 14, "campfire"), (-64, 2, "bench~"), (60, -10, "bench"), (-40, 48, "stump_seat"), (46, 48, "stump_seat"), (-78, 40, "hero1"), (6, 140, "wp"),
 (-150, -36, "stash"), (-186, -40, "lantern"), (-116, -46, "crate"), (-178, -20, "urn"), (-60, -112, "banner"), (66, -112, "banner"), (-66, 122, "sign"),
 (196, -8, "well"), (160, -8, "urn"), (172, 6, "urn"), (236, 2, "bench"),                                   # 우물가
 # 치유소: 천막 왼쪽에 약단지, 앞에 약 달이는 솥, 오른쪽에 짐
 (-430, -150, "tent_heal"), (-512, -146, "urn"), (-530, -134, "urn"), (-508, -128, "urn"), (-496, -84, "camp_pot"), (-530, -78, "stump_seat"), (-462, -76, "stump_seat"), (-526, -100, "firewood"),
 (-346, -146, "lantern"), (-334, -174, "crate"), (-304, -164, "crate"), (-322, -148, "sacks"), (-390, -98, "npc:healer:south-east"),
 # 살림 천막(치유소와 현자 사이)
 (-222, -232, "tent_b~"), (-280, -224, "barrel"), (-262, -214, "barrel"), (-168, -232, "firewood"), (-184, -186, "camp_pot"), (-216, -178, "stump_seat"), (-152, -180, "stump_seat"),
 # 현자: 룬 나무 아래
 (22, -338, "tree_rune"), (-84, -308, "tent_b"), (-146, -298, "crate"), (-160, -282, "urn"), (-136, -280, "chest"), (-28, -296, "lantern"), (106, -308, "totem"), (80, -296, "cairn"), (134, -298, "cairn"), (22, -262, "npc:elder:south"), (-34, -256, "bench"), (76, -258, "stump_seat"),
 # 대장간: 화로 옆 장작, 앞에 모루, 왼쪽에 무기 걸이
 (392, -198, "forge"), (452, -196, "firewood"), (474, -184, "firewood"), (446, -176, "firewood"), (346, -176, "anvil"), (366, -138, "npc:smith:south-west"), (432, -152, "barrel_open"), (300, -226, "rack"), (262, -244, "rack"), (290, -186, "crate"), (268, -196, "barrel"), (312, -170, "chest"), (236, -222, "torch"),
 (500, -160, "crate"), (524, -148, "crate"), (506, -136, "barrel"),
 # 상점: 가판대 양옆으로 상품 더미, 뒤에 상인 천막
 (660, -14, "stall"), (566, -92, "tent_b"), (622, -78, "barrel"), (606, -34, "crate"), (580, -24, "crate"), (598, -8, "sacks"), (566, -8, "barrel"), (546, -2, "torch"), (722, -26, "crate"), (746, -14, "barrel"), (728, -4, "barrel"), (758, 4, "crate"), (734, 14, "sacks"), (698, 12, "chest"), (628, 36, "npc:gambler:south-west"),
 # 정문 옆 초소 짐
 (560, 96, "crate"), (586, 88, "crate"), (572, 112, "barrel"), (546, 118, "barrel"), (598, 104, "sacks"), (524, 122, "torch"),
 # 훈련장: 허수아비 한 줄, 뒤로 무기 걸이, 옆에 부대 천막
 (-76, 262, "dummy"), (-30, 285, "dummy"), (16, 308, "dummy"), (82, 288, "npc:captain:west"), (100, 206, "rack"), (138, 225, "rack"), (78, 200, "banner"), (212, 276, "tent_b~"), (166, 252, "crate"), (152, 276, "chest"), (268, 268, "barrel"), (250, 282, "barrel"), (180, 304, "torch"),
 (-128, 246, "crate"), (-154, 258, "sacks"), (-126, 266, "barrel"), (-104, 230, "torch"),
 # 마차 쉼터: 마차 뒤 짐 더미, 가운데 솥을 두고 천막 두 채
 (-636, 26, "tent_a"), (-552, 14, "lantern"), (-722, 14, "crate"), (-548, 30, "crate"), (-566, 84, "camp_pot"), (-602, 86, "stump_seat"), (-534, 98, "stump_seat"), (-590, 62, "firewood"),
 (-440, 122, "wagon"), (-380, 104, "crate"), (-354, 116, "crate"), (-372, 130, "sacks"), (-396, 132, "barrel"), (-340, 132, "barrel"), (-418, 170, "npc:caravan:south-east"), (-296, 206, "tent_b"), (-240, 206, "barrel"), (-238, 222, "crate"), (-344, 184, "torch")]
YARD = [(-430, -110, 150), (-200, -200, 90), (0, -270, 150), (370, -170, 150), (640, 0, 150), (560, 110, 70), (50, 270, 190), (-560, 60, 140), (-370, 150, 140), (196, 0, 60), (-150, -30, 60)]   # 사람이 밟아 다져진 마당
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
    f = layer(["mud_a", "mud_b", "mud_c", "mud_d", "mud_a", "mud_b", "mud_c"]); q = np.maximum(abs(u), abs(v)); rr = np.hypot(u, v)
    dr = np.full((H, W), 99, np.float32)
    for (ax, ay), (bx, by) in ROADS:
        t = np.clip(((u - ax) * (bx - ax) + (v - ay) * (by - ay)) / ((bx - ax) ** 2 + (by - ay) ** 2), 0, 1); dr = np.minimum(dr, np.hypot(u - ax - t * (bx - ax), v - ay - t * (by - ay)))
    def mix(l, m): f[m] = l[m]
    mix(layer(["grass_a", "grass_b", "grass_a", "gstone_a", "gstone_b"]), q + n1 * .9 > R - 1.1)
    yd = np.full((H, W), 9, np.float32)
    for x, y, r in YARD: yd = np.minimum(yd, np.hypot(xx - CX - x, (yy - CY - y) * 1.9) / r)
    mix(layer(["mud_a", "mud_c", "straw_a", "mud_b"]) * 1.2, yd + n1 * .13 < .95)
    di = layer(["dirt_a", "dirt_b", "mud_a"]); mix(di * 1.22, dr + n1 * .6 < 1.7); mix(di * 1.42, dr + n1 * .6 < 1.15)
    mix(layer(["cobble_a", "cobble_b"]) * 1.12, rr + n1 * .7 < 5.0)
    o = Image.fromarray(np.clip(f, 0, 255).astype(np.uint8)).convert("RGBA")
    it = [(CX + a, CY + b, n) for a, b, n in A]
    yl = 3.5; gy = yl - 1.7; fence = []; st = .25 if TIGHT else .5         # 목책: 말뚝을 반 칸마다. 정문은 오른쪽 아래 변(x=R)
    for e in range(int(2 * R / st) + 1):
        c = -R + st * e; k = f"post{e * 5 % 7}"
        for x, y, n in ((-R, c, k), (R, c, k), (c, -R, k + "~"), (c, R, k + "~")):
            if x == R and n == k and yl - 3.45 < y < yl + .1: continue
            sx, sy = S(x, y); fence.append((sx, sy + 2, n))
    sx, sy = S(R, yl); it.append((sx + 51, sy + 3, "gate")); sx, sy = S(R, gy); it += [(sx - 112, sy + 24, "torch"), (sx + 60, sy - 66, "torch")]
    random.seed(12); used = [(a, b, 46) for a, b, n in it]
    def free(x, y, d): return all(((x - a) / 1.0) ** 2 + ((y - b) * 1.7) ** 2 > (d + q * .4) ** 2 for a, b, q in used)
    for _ in range(9000):                                     # 목책 밖 숲: 아래쪽 담 앞은 낮은 것만(마을을 가리지 않게)
        x, y = random.uniform(-46, 46), random.uniform(-46, 46); q = max(abs(x), abs(y)); sx, sy = S(x, y)
        if q < R + 1.6 or not (-60 < sx < W + 60 and 20 < sy < H + 190) or droad(x, y) < 5.5 or (x > R and abs(y - 2) < 8.5 and x - y > 0 and y < 9 and y > -4) or math.sin(x * .42 + 1) + math.sin(y * .47 + x * .13) < -.35: continue
        front = x > 0 and abs(x) >= abs(y) or y > 0 and abs(y) > abs(x)
        if front and q < R + 7.5: n, d = random.choice([("bush_a", 60), ("rock_a", 74), ("grass_a", 30), ("grass_b", 30), ("bush_b", 50), ("rock_c", 44), ("stump", 60), ("fern", 32)])
        else: n, d = random.choice([("pine_a", 84), ("pine_b", 80), ("pine_a", 84), ("pine_b", 80), ("dead_a", 100), ("oak_a", 116), ("pine_c", 62), ("willow", 110), ("bush_a", 50), ("log", 90)])
        if free(sx, sy, d): used.append((sx, sy, d)); it.append((sx, sy, n))
    gr = []                                                   # 담 안 풀: 담 밑과 큰 물건 뒤에만 무더기로
    def tuft(sx, sy, m):
        for _ in range(m):
            x, y = sx + random.gauss(0, 15), sy + random.gauss(0, 6); u, v = T(x - CX, y - CY)
            if max(abs(u), abs(v)) < R - .7 and droad(u, v) > 1.8 and all(abs(x - a) > 9 or abs(y - b) > 5 for a, b, n in gr): gr.append((x, y, random.choice(["grass_a", "grass_b", "grass_b", "fern"])))
    for c in range(-R + 1, R):
        for u, v in ((-R + 1.1, c), (c, -R + 1.1), (R - 1.4, c), (c, R - 1.4)):
            if math.sin(c * 1.3 + u) > -.1 and math.hypot(u - R, v - yl + 1.7) > 5: tuft(*S(u, v), 3)
    for a, b, n in A:
        if n.rstrip("~") in ("tent_a", "tent_b", "tent_heal", "tree_rune", "wagon", "well", "stall"): w = L(n).width * .46; tuft(CX + a - w, CY + b - w * .5, 3); tuft(CX + a + w, CY + b - w * .5, 3)
    it += gr
    for u, v, n in ((-16.2, 11.5, "pine_c"), (-15.6, 13.2, "stump"), (-16.3, -8.2, "pine_c"), (15.6, -15.9, "pine_c"), (-14.8, 14.6, "bush_a")): sx, sy = S(u, v); it.append((sx, sy, n))
    for x, y, n in it[:len(A)]:
        u, v = T(x - CX, y - CY)
        if max(abs(u), abs(v)) > R - 1.2: print("담에 너무 붙음", n, round(u, 1), round(v, 1))
    town = list(it); it += fence
    M = np.zeros((H, W), np.uint8)
    for x, y, n in it: shadow(M, n, x, y)
    sh = Image.new("RGBA", (W, H), (6, 7, 14, 0)); sh.putalpha(Image.fromarray(M * 118)); o.alpha_composite(sh)
    for x, y, n in sorted(it, key=lambda q: (q[2] != "wp", q[1])):
        i = L(n); o.paste(i, (round(x - i.width / 2), round(y - i.height)), i)
    json.dump({"R": R, "gate": [R, yl], "fence_step": .5, "items": [{"n": n, "x": round(T(x - CX, y - CY)[0], 2), "y": round(T(x - CX, y - CY)[1], 2)} for x, y, n in town if max(map(abs, T(x - CX, y - CY))) < R + 2]}, open(f"{B}/pixellab/town1.json", "w"), ensure_ascii=False)
    pts = [(CX, CY, 330, (120, 70, 26))] + [(x, y - 62, 130, (110, 60, 24)) for x, y, n in it if n == "torch"] + [(x + 10, y - 40, 110, (120, 92, 44)) for x, y, n in it if n == "lantern"] + [(x - 8, y - 30, 130, (110, 54, 20)) for x, y, n in it if n == "forge"] + [(x, y - 20, 90, (24, 66, 80)) for x, y, n in it if n == "wp"]
    m = Image.new("RGB", (W // 4, H // 4), (172, 165, 176))
    for x, y, r, c in pts:
        q = Image.new("RGB", m.size); d = ImageDraw.Draw(q)
        for k in range(20): s = (1 - k / 20) * r / 4; f = (k / 20) ** 1.25; d.ellipse((x / 4 - s, y / 4 - s * .6, x / 4 + s, y / 4 + s * .6), fill=tuple(int(v * f) for v in c))
        m = ImageChops.add(m, q)
    return ImageChops.multiply(o.convert("RGB"), m.filter(ImageFilter.GaussianBlur(4)).resize((W, H), Image.BILINEAR))
o = build(); o.save(f"{OUT}/마을_전체.png")
VW, VH = 666, 307
for n, a, b in (("광장", 0, 10), ("치유소", -440, -90), ("현자", 0, -300), ("대장간", 410, -150), ("상점", 620, 20), ("훈련장", 60, 300), ("마차쉼터", -520, 150), ("정문", 430, 270)):
    x, y = CX + a - VW // 2, CY + b - VH // 2 - 14; o.crop((x, y, x + VW, y + VH)).resize((2331, 1075), 0).save(f"{OUT}/마을_{n}.png")
