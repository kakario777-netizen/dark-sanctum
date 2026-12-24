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
# 차지하는 자리(칸): (x쪽 길이, y쪽 길이). 그림은 모두 왼쪽 아래(+y)를 보고, ~ 로 뒤집으면 오른쪽 아래(+x)를 본다(길이도 바뀜)
FOOT = {"tent_a": (2.5, 3.5), "tent_b": (1.7, 2.1), "tent_heal": (2.5, 2.6), "wagon": (1.4, 2.9), "stall": (1.95, 1.85), "forge": (1.6, 1.5), "well": (1.2, 1.2), "stash": (1.15, .75), "chest": (.75, .5), "rack": (1.3, .5), "bench": (.4, 1.3), "firewood": (.7, .7), "crate": (.7, .7),
 "barrel": (.46, .46), "sacks": (.8, .75), "urn": (.46, .46), "camp_pot": (.8, .8), "anvil": (.5, .5), "stump_seat": (.42, .42), "stump": (.6, .6), "torch": (.46, .46), "lantern": (.6, .6), "sign": (.3, .3), "banner": (.3, .3), "dummy": (.4, .4), "campfire": (1.08, 1.08), "wp": (1.75, 1.75), "totem": (.7, .7), "cairn": (.6, .6), "tree_rune": (1.6, 1.6), "pine_c": (.5, .5), "hero1": (.5, .5), "npc": (.5, .5), "log": (1.7, .7)}
def foot(n):
    f = FOOT.get(n.rstrip("~").split(":")[0], (0, 0)); return f[::-1] if n.endswith("~") else f
# 배치: (칸 x, 칸 y, 그림). x=-18 왼쪽 위 담, y=-18 오른쪽 위 담, x=18 오른쪽 아래 담(정문), y=18 왼쪽 아래 담
PLAN = [
 # 광장: 모닥불을 통나무 넷이 둘러쌈. 보관 상자는 불을 보고, 표지판은 정문 길 어귀에
 (0, 0, "campfire"), (-2.3, 0, "bench"), (2.3, 0, "bench"), (0, -2.3, "bench~"), (0, 2.3, "bench~"), (-3.4, 2.6, "hero1"),
 (0, -5.6, "stash"), (1.7, -5.8, "lantern"), (6.3, 5.6, "wp"), (6.2, -.6, "sign"), (-6.4, -3.6, "banner"), (-3.6, -6.4, "banner"),
 (-6.2, 3.2, "well"), (-6.6, 4.9, "urn"), (-6.6, 5.6, "urn"),
 # 위쪽 구석: 룬 나무. 토템과 돌탑이 나무 좌우로 마주 섬
 (-14.6, -14.6, "tree_rune"), (-14.9, -11.6, "cairn"), (-11.6, -14.9, "cairn"), (-11.4, -11.4, "npc:elder:south"), (-13.0, -9.8, "bench~"), (-9.8, -13.0, "bench"),
 # 왼쪽 위 담(오른쪽 아래를 봄): 현자 천막 → 치유소 → 큰 천막
 (-15.0, -7.4, "tent_b~"), (-16.2, -5.5, "chest~"),
 (-14.8, -1.4, "tent_heal~"), (-11.6, -1.4, "npc:healer:south-east"), (-16.4, 1.0, "urn"), (-16.4, 1.8, "urn"), (-16.4, 2.6, "urn"), (-13.6, 2.6, "camp_pot"), (-13.6, 1.3, "stump_seat"), (-12.3, 2.6, "stump_seat"), (-16.3, 3.8, "firewood~"),
 (-14.2, 8.2, "tent_a~"), (-11.4, 6.4, "lantern"), (-16.3, 10.6, "barrel"), (-16.3, 11.3, "barrel"), (-10.0, 9.4, "camp_pot"), (-10.0, 11.0, "bench~"), (-8.4, 9.4, "bench"),
 # 왼쪽 구석: 장작 패는 자리
 (-16.0, 13.4, "firewood~"), (-16.0, 14.3, "firewood~"), (-16.0, 15.2, "firewood~"), (-14.2, 14.4, "stump_seat"), (-13.6, 15.9, "log"),
 # 오른쪽 위 담(왼쪽 아래를 봄): 살림 천막 → 대장간 → 창고 짐 → 상점
 (-7.4, -15.0, "tent_b"), (-5.7, -15.9, "barrel"), (-7.4, -11.9, "camp_pot"), (-6.1, -11.9, "stump_seat"),
 (-2.6, -16.1, "rack"), (-.9, -16.1, "rack"), (1.6, -15.0, "forge"), (1.6, -12.4, "anvil"), (3.0, -12.2, "npc:smith:south-west"), (3.5, -14.2, "barrel"), (3.4, -16.2, "firewood"), (4.3, -16.2, "firewood"), (-.6, -13.2, "torch"),
 (6.4, -16.2, "crate"), (7.35, -16.2, "crate"), (8.3, -16.2, "crate"), (6.9, -15.1, "sacks"),
 (11.4, -14.8, "stall"), (10.6, -11.7, "npc:gambler:south-west"), (8.7, -12.4, "torch"), (13.4, -14.4, "barrel"), (14.1, -14.4, "barrel"), (13.7, -16.1, "crate"), (14.65, -16.1, "crate"), (15.6, -16.1, "crate"),
 # 오른쪽 아래 담(담과 나란히): 상인 천막, 짐마차, 정문
 (14.8, -10.4, "tent_b"), (15.0, -5.6, "wagon"), (13.0, -6.2, "crate"), (13.0, -5.2, "sacks"),
 # 훈련장: 허수아비가 담을 등지고 한 줄, 무기 걸이가 훈련장을 봄, 대장은 허수아비 앞
 (15.2, 9.0, "dummy"), (15.2, 11.2, "dummy"), (15.2, 13.4, "dummy"), (11.6, 11.2, "npc:captain:south-east"), (10.4, 7.6, "rack"), (12.1, 7.6, "rack"), (15.6, 6.8, "banner"), (9.0, 14.9, "torch"), (15.2, 15.8, "sacks"), (8.4, 12.8, "bench"),
 # 마차 쉼터: 짐마차 두 대가 담과 나란히, 사이에 내려놓은 짐 한 줄, 끝에 상단 천막
 (-8.6, 14.8, "wagon~"), (-5.4, 15.1, "crate~"), (-4.4, 15.1, "crate~"), (-3.4, 15.1, "crate~"), (-4.9, 13.9, "sacks"), (-3.8, 13.9, "barrel"), (-.4, 14.8, "wagon~"), (-3.6, 11.6, "npc:caravan:south-east"), (-6.8, 12.2, "torch"),
 (4.6, 14.7, "tent_b~"), (6.4, 13.2, "lantern")]
A = [((u - v) * 26, (u + v) * 13 + sum(foot(n)) * 6.5, n) for u, v, n in PLAN]
def lint():
    """사람 눈에 이상한 것 찾기: 자리가 겹침, 불이 천막에 가까움, 서로 너무 가림, 담에 붙음, 문 앞이 막힘"""
    R4 = [(u - foot(n)[0] / 2, v - foot(n)[1] / 2, u + foot(n)[0] / 2, v + foot(n)[1] / 2) for u, v, n in PLAN]; big = ("tent", "stall", "forge", "wagon")
    ms = []
    for (x, y, n) in A:
        i = L(n); m = np.zeros((H, W), bool); x0, y0 = round(CX + x - i.width / 2), round(CY + y - i.height); m[y0:y0 + i.height, x0:x0 + i.width] = np.array(i)[..., 3] > 60; ms.append((m, x0, y0, i.width, i.height))
    for i, (u, v, n) in enumerate(PLAN):
        a = R4[i]
        if max(abs(a[0]), abs(a[1]), abs(a[2]), abs(a[3])) > R - .8: print("담에 붙음", n, u, v)
        door = (a[2], a[1] + .3, a[2] + 1.6, a[3] - .3) if n.endswith("~") else (a[0] + .3, a[3], a[2] - .3, a[3] + 1.6)
        for j, (p, q, k) in enumerate(PLAN):
            if i == j: continue
            b = R4[j]; gx, gy = max(a[0] - b[2], b[0] - a[2]), max(a[1] - b[3], b[1] - a[3]); gap = math.hypot(max(gx, 0), max(gy, 0))
            if n.startswith(("tent", "stall", "forge")) and k != "anvil" and min(door[2], b[2]) > max(door[0], b[0]) and min(door[3], b[3]) > max(door[1], b[1]): print("문 앞 막힘", n, "<-", k)
            if n.startswith(big) and gap < .35: print("큰 것에 붙음", n, k, round(gap, 2))
            if n in ("torch", "campfire") and k.startswith("tent") and gap < 1.8: print("불이 천막에 가까움", k, round(gap, 2))
            if j > i and gx < .08 and gy < .08: print("자리 겹침", n, k)
            if p + q > u + v:
                m, x0, y0, w, h = ms[i]; s_ = np.s_[y0:y0 + h, x0:x0 + w]; c = (m[s_] & ms[j][0][s_]).sum() / m[s_].sum()
                if c > (.12 if n.startswith(("npc", "hero")) else .27): print("가림 %d%%" % (c * 100), n, "<-", k, (u, v))
ROADS = [((0, 0), (-9.5, -9.5)), ((3, 1), (R + 9, 1.8)), ((-10.4, -9), (-10.4, 6)), ((-9, -10.2), (11, -10.2)), ((-3, 0), (-11, -1.2)), ((.8, -7), (2, -11)), ((3, -3), (10.6, -10.4)), ((3, 3), (11, 11)), ((-1, 3), (-3.6, 12.2)), ((-3.6, 12.2), (5, 12.6))]
def droad(x, y):
    b = 99
    for (ax, ay), (bx, by) in ROADS:
        t = max(0, min(1, ((x - ax) * (bx - ax) + (y - ay) * (by - ay)) / ((bx - ax) ** 2 + (by - ay) ** 2))); wob = .5 * math.sin((x + y) * .9 + ax)
        b = min(b, math.hypot(x - ax - t * (bx - ax), y - ay - t * (by - ay)) + wob)
    return b
YARD = [((u - v) * 26, (u + v) * 13, r) for u, v, r in ((-12.6, -12.6, 150), (-12.6, -1, 120), (-11.5, 9, 140), (-14, 14.6, 80), (-7, -12.6, 90), (1.6, -13, 130), (7.4, -15, 70), (11.4, -12.5, 120), (14.4, -7, 100), (12.6, 11.4, 170), (-4.4, 14.4, 170), (5, 14, 80), (-6.3, 4, 60))]   # 사람이 밟아 다져진 마당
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
    di = layer(["dirt_a", "dirt_b", "mud_a"]); mix(di * 1.1, dr + n1 * .6 < 1.7); mix(di * 1.24, dr + n1 * .6 < 1.15)
    mix(layer(["cobble_a", "cobble_b"]) * 1.12, rr + n1 * .7 < 5.0)
    o = Image.fromarray(np.clip(f, 0, 255).astype(np.uint8)).convert("RGBA")
    it = [(CX + a, CY + b, n) for a, b, n in A]
    yl = 3.5; gy = yl - 1.7; fence = []; st = .25 if TIGHT else .5         # 목책: 말뚝을 반 칸마다. 정문은 오른쪽 아래 변(x=R)
    for e in range(int(2 * R / st) + 1):
        c = -R + st * e; k = f"post{e * 5 % 7}"
        for x, y, n in ((-R, c, k), (R, c, k), (c, -R, k + "~"), (c, R, k + "~")):
            if x == R and n == k and yl - 3.45 < y < yl + .1: continue
            sx, sy = S(x, y); fence.append((sx, sy + 2, n))
    sx, sy = S(R, yl); it.append((sx + 51, sy + 3, "gate")); sx, sy = S(R, gy); it += [(S(16.4, yl + 1.3)[0], S(16.4, yl + 1.3)[1] + 3, "torch"), (S(16.4, yl - 4.7)[0], S(16.4, yl - 4.7)[1] + 3, "torch")]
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
        if n.rstrip("~") in ("tent_a", "tent_b", "tent_heal", "tree_rune", "stall"): w = L(n).width * .46; tuft(CX + a - w, CY + b - w * .5, 3)
    it += gr
    for u, v, n in ((-16.6, -11, "pine_c"), (-11, -16.6, "pine_c"), (16.2, -13.6, "bush_a"), (12.4, 16.4, "bush_a"), (16.4, 6.6, "bush_a")): sx, sy = S(u, v); it.append((sx, sy, n))
    it += fence
    M = np.zeros((H, W), np.uint8)
    for x, y, n in it: shadow(M, n, x, y)
    sh = Image.new("RGBA", (W, H), (6, 7, 14, 0)); sh.putalpha(Image.fromarray(M * 118)); o.alpha_composite(sh)
    for x, y, n in sorted(it, key=lambda q: (q[2] != "wp", q[1] - sum(foot(q[2])) * 6.5)):
        i = L(n); o.paste(i, (round(x - i.width / 2), round(y - i.height)), i)
    json.dump({"R": R, "gate": [R, yl], "fence_step": .25, "items": [{"n": n, "x": u, "y": v, "foot": foot(n)} for u, v, n in PLAN]}, open(f"{B}/pixellab/town1.json", "w"), ensure_ascii=False)
    pts = [(CX, CY, 330, (120, 70, 26))] + [(x, y - 62, 130, (110, 60, 24)) for x, y, n in it if n == "torch"] + [(x + 10, y - 40, 110, (120, 92, 44)) for x, y, n in it if n == "lantern"] + [(x - 8, y - 30, 130, (110, 54, 20)) for x, y, n in it if n == "forge"] + [(x, y - 20, 90, (24, 66, 80)) for x, y, n in it if n == "wp"]
    m = Image.new("RGB", (W // 4, H // 4), (172, 165, 176))
    for x, y, r, c in pts:
        q = Image.new("RGB", m.size); d = ImageDraw.Draw(q)
        for k in range(20): s = (1 - k / 20) * r / 4; f = (k / 20) ** 1.25; d.ellipse((x / 4 - s, y / 4 - s * .6, x / 4 + s, y / 4 + s * .6), fill=tuple(int(v * f) for v in c))
        m = ImageChops.add(m, q)
    return ImageChops.multiply(o.convert("RGB"), m.filter(ImageFilter.GaussianBlur(4)).resize((W, H), Image.BILINEAR))
lint(); o = build(); o.save(f"{OUT}/마을_전체.png")
VW, VH = 666, 307
for n, a, b in (("광장", 0, 10), ("치유소", -350, -170), ("현자", 0, -300), ("대장간", 390, -160), ("상점", 660, -30), ("훈련장", 60, 300), ("마차쉼터", -480, 160), ("정문", 410, 230)):
    x, y = CX + a - VW // 2, CY + b - VH // 2 - 14; o.crop((x, y, x + VW, y + VH)).resize((2331, 1075), 0).save(f"{OUT}/마을_{n}.png")
