"""2막 사막 재료 묶기: px_sand.png/json (소품), px_gnd_port/dry/rock.png (바닥 8종씩: 0 바탕 1 얼룩 2 바위 밑 3 젖은 흙 4 길 5 돌바닥 6 나루 판자·재 7 물)"""
import os
_B = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); _w = open(f"{_B}/tools/px_wild_build.py").read()
exec(_w[:_w.index("\nitems = []")].replace("os.path.abspath(__file__)", "'%s/tools/x'" % _B))
from collections import deque
# 이름: (발자리, 아래에서 깎을 도트, 판 색 허용폭, 기울임)
D1 = {"house_a": ((4.4, 4.4), 11, 46), "house_b": ((4.4, 4.2), 13, 46), "house_c": ((3.4, 3.2), 13, 90), "teahouse": ((4.4, 4.4), 9, 50), "stall_a": ((2.6, 2.2), 0, 0), "stall_b": ((2.4, 2.0), 9, 50), "glasskiln": ((2.4, 2.0), 11, 50), "dyevats": ((2.6, 1.6), 10, 50), "clothline": ((2.8, .4), 0, 0, 1),
      "fountain": ((3.6, 3.6), 14, 95), "jars": ((1.5, 1.3), 8, 1), "rugs": ((1.4, 1.0), 7, 60), "amphora": ((.6, .6), 0, 0), "ship": ((8, 2.4), 0, 0, 1), "crane": ((2, 1.6), 0, 0), "nets": ((1.4, 1.0), 6, 50), "wallseg": ((5, .8), 6, 0, 1), "walltower": ((2.6, 2.6), 0, 0), "citygate": ((7.4, 1.4), 0, 0, 1), "palace": ((5.6, 5.6), 0, 0),
      "palm_a": ((.6, .6), 5, 60), "palm_b": ((.6, .6), 5, 60), "palmdead": ((.5, .5), 4, 60), "cactus_a": ((.6, .6), 9, 60), "cactus_b": ((.7, .7), 0, 0), "dryshrub": ((.4, .4), 0, 0), "sandrock_a": ((2.2, 2.0), 8, 40), "sandrock_b": ((1.1, .9), 7, 50), "mesa": ((2.0, 2.0), 5, 34), "rockarch": ((4.2, 1.2), 0, 0), "camelbones": ((2.6, 1.2), 9, 60),
      "nomadtent": ((3.0, 2.4), 10, 60), "buriedhead": ((3.0, 2.8), 0, 0), "needle": ((1.2, 1.2), 0, 0), "ruinwall": ((3.8, .6), 0, 0, 1), "ruindome": ((3.0, 2.8), 14, 90), "caravan": ((2.4, 1.6), 9, 60), "wrapped": ((.5, .5), 5, 60), "wormhole": ((2.0, 2.0), 0, 0), "vulttree": ((1.4, 1.4), 14, 60), "snakepole": ((.9, .9), 0, 0), "snakestat": ((1.4, 1.4), 0, 0),
      "minaret": ((2.2, 2.2), 5, 40), "scarabnest": ((1.4, 1.2), 7, 60), "g_tomb": ((3.6, 3.4), 11, 46), "g_hall": ((4.4, 4.0), 0, 0), "g_worm": ((3.2, 3.0), 12, 60), "g_snake": ((3.6, 3.0), 0, 0), "g_cellar": ((2.2, 1.8), 9, 60), "g_sewer": ((2.4, 2.2), 8, 40)}
SRC = {k: k + "2" for k in ("walltower", "mesa", "minaret", "palmdead", "sandrock_b", "g_snake", "scarabnest")}
def unslab(i, k, tol):
    a = np.array(i); h, w = a.shape[:2]; al = a[..., 3] > 0; low = np.full(w, -1)
    for x in range(w):
        q = np.where(al[:, x])[0]
        if len(q): low[x] = q[-1]
    lx = np.where(low >= 0)[0][0]; rx = np.where(low >= 0)[0][-1]; ly = low[lx:lx + 4].mean(); ry = low[rx - 3:rx + 1].mean(); side = (ly + ry) / 2 - 6          # 판의 왼·오른 모서리 높이
    smp = [a[y, x, :3].astype(int) for x in list(range(lx + 5, lx + 14)) + list(range(rx - 13, rx - 4)) for y in range(int(low[x]) - 10, int(low[x]) - 4) if al[y, x] and a[y, x, :3].sum() > 180]
    med = np.median(smp, 0) if smp else np.array([200, 150, 90]); rm = np.zeros((h, w), bool)
    for x in range(w):
        if low[x] >= 0: rm[max(0, low[x] - k + 1):, x] = True
    Q = deque((y, x) for y, x in zip(*np.where(rm & al)))
    while Q:
        y, x = Q.popleft()
        for v, u in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
            if 0 <= v < h and 0 <= u < w and al[v, u] and not rm[v, u] and v > side - w * .27 and np.abs(a[v, u, :3].astype(int) - med).max() < tol: rm[v, u] = True; Q.append((v, u))
    a[rm] = 0; al = a[..., 3] > 0                          # 남은 판 테두리: 얇은 줄 지우기
    t = ndimage.binary_opening(al, np.ones((3, 3))); keep = ndimage.binary_dilation(t, np.ones((3, 3)), iterations=1) & al; low_ = np.arange(h)[:, None] > side - w * .27; a[al & ~keep & low_] = 0
    lb, n = ndimage.label(a[..., 3] > 0, np.ones((3, 3)))
    if n > 1:
        sz = ndimage.sum(np.ones_like(lb), lb, range(1, n + 1))
        for q in range(n):
            if sz[q] < max(sz) * .05: a[lb == q + 1] = 0
    o = Image.fromarray(a); return o.crop(o.getbbox())
R = {}
for n, q in D1.items():
    s = SRC.get(n, n); s = s if os.path.exists(f"{B}/pixellab/out/d1_{s}") else n; i = png("d1_" + s); a = np.array(i); a[..., 3] = np.where(a[..., 3] > 110, 255, 0); i = Image.fromarray(a); i = i.crop(i.getbbox())
    if n == "wallseg": i = i.crop((0, 0, i.width, i.height - 6))
    elif q[1]: i = unslab(i, q[1], q[2])
    R[n] = i; FT[n] = q[0]
if __name__ == "__main__" and os.environ.get("LOOK"):
    x = y = 0; o = Image.new("RGB", (1400, 1000), (196, 150, 96)); hh = 0
    for n, i in R.items():
        if x + i.width > 1390: x = 0; y += hh + 4; hh = 0
        o.paste(i, (x, y), i); x += i.width + 8; hh = max(hh, i.height)
    o.save(os.environ["LOOK"]); raise SystemExit
items = []; LOWS = []
def add(n, i, sh=True, bx=True):
    if bx: BOX.add(n)
    _i[n] = i; _i[n + "~"] = i.transpose(Image.FLIP_LEFT_RIGHT)
    for v in (n, n + "~"): items.append((v, _i[v], bake(v) if sh else None, 1))
def slices(n, i, parts, dep):                               # 긴 벽은 두 칸 안팎으로 잘라야 앞뒤가 안 꼬임
    w = i.width; x = 0
    for k, q in enumerate(parts):
        FT[f"{n}{k}"] = (q / 25.6, dep); add(f"{n}{k}", shear(i.crop((x, 0, x + q, i.height))), False); x += q
WARM = (1.0, .97, .9)
for n, i in R.items():
    m, s = (.80, .78) if n not in ("palm_a", "palm_b", "cactus_a", "cactus_b") else (.80, .66)
    if n in ("mesa", "sandrock_a", "sandrock_b", "walltower", "rockarch"): m, s = (.74 if n != "walltower" else .84), .56
    if n in ("walltower", "palace") and SRC.get(n, n) == n: i = tone(i, 1.12, .8, (1.16, .98, .74))
    i = tone(i, m, s, WARM)
    if n == "g_snake":                                       # 뚫린 입 안은 까맣게
        a = np.array(i); f = ndimage.binary_fill_holes(a[..., 3] > 0) & (a[..., 3] == 0); a[f] = (9, 8, 12, 255); i = Image.fromarray(a)
    if n == "wallseg": i = i.crop((0, 0, 126, i.height)); slices("cw", i, (42, 42, 42), .8); continue
    if n == "citygate": w = i.width; k = w * 72 // 186; slices("cg", i, (k // 2, k - k // 2, w - 2 * k, k - k // 2, k // 2), 1.2); continue
    if len(D1[n]) > 3: i = shear(i)
    add(n, i, n != "ship", n not in ("palm_a", "palm_b", "palmdead", "cactus_a", "cactus_b", "dryshrub", "sandrock_a", "sandrock_b", "mesa", "vulttree", "needle", "wrapped", "amphora"))
def slab3(a, b, z, top, side, joint):                       # 납작한 상자(부두·선착장): a = +x 칸, b = +y 칸, z = 높이 도트
    A_, B_ = a * 25.6, b * 25.6; w, h = int((A_ + B_) / 1), int((A_ + B_) / 2) + z; o = np.zeros((h, w, 4), np.uint8); rs = np.random.RandomState(7); jit = rs.uniform(.86, 1.1, 400)
    for y in range(h):
        for x in range(w):
            for zz in range(0, z + 1):                      # 위에서부터 보이는 면 찾기
                X, Y = x - B_, (y - zz) * 2; u, v = (X + Y) / 2 / 25.6, (Y - X) / 2 / 25.6
                if 0 <= u < a and 0 <= v < b:
                    c = np.array(top) * jit[int(v / joint) * 7 % 400 + (int(u + (int(v / joint) % 2) * .5) if joint > .5 else 0)] * (1 + .06 * rs.randn()); g = (v / joint) % 1 < (.14 if joint < .5 else .05) or (joint > .5 and (u + (int(v / joint) % 2) * .5) % 1 < .04)
                    if zz: c = np.array(side) * (.62 if zz > 1 else .8) * (1 + .05 * rs.randn()); g = zz in (z // 2, z) if joint > .5 else (min((u * 1.0) % 1, (v * 1.0) % 1) > .2 and zz > 4)
                    if joint < .5 and zz > 4 and g: break
                    o[y, x] = (*np.clip(c * (.55 if g else 1), 0, 255), 255); break
    return Image.fromarray(o)
for n, (a, b, z, t, s, j) in {"pier": (3, 11, 12, (112, 84, 58), (74, 55, 40), .34), "pier_s": (2, 7, 12, (112, 84, 58), (74, 55, 40), .34), "quay": (4, .9, 12, (150, 122, 86), (118, 94, 68), .9)}.items():
    FT[n] = (a, b); _i[n] = slab3(a, b, z, t, s, j); items.append((n, _i[n], None, 1))
for n, ft in {"g_king": (5.0, 4.6), "mouthstat": (1.7, 1.5), "jarpile": (2.6, 2.4), "basin": (2.6, 2.6), **{f"stele{k}": (1.0, .5) for k in range(7)}}.items():      # 일곱 문 골짜기 (px_king_build.py 가 다듬은 그림)
    if os.path.exists(f"{B}/pixellab/pick/king_{n}.png"): FT[n] = ft; add(n, Image.open(f"{B}/pixellab/pick/king_{n}.png").convert("RGBA"), True, n[:5] != "stele" and n != "mouthstat")
WL = "wreck wheel gibbet spikes scarecrow grave_a coffin swords shields skeleton skulls crow bones corpse cage barrel crate sacks lantern bench cart firewood".split()
for n in WL:
    try: items += [(v, L(v), bake(v), 1) for v in (n, n + "~")]
    except Exception as e: print("없음", n, repr(e)[:60])
for n, m, t in (("grass_a", 1.25, (1.3, 1.04, .62)), ("grass_b", 1.2, (1.3, 1.02, .62)), ("deadbush", 1.1, (1.15, 1, .8)), ("bramble", 1.0, (1.12, 1, .8)), ("rock_c", 1.0, (1.2, 1, .74))):      # 말라붙은 풀
    i = tone(L(n), m, .45, t); _i[n] = i; _i[n + "~"] = i.transpose(Image.FLIP_LEFT_RIGHT); items += [(v, _i[v], bake(v), 1) for v in (n, n + "~")]
for n, m in (("pillar_a", 1.05), ("pillar_b", 1.05), ("statue", 1.0), ("altar", 1.0), ("arch", 1.0)):
    i = tone(L(n), m, .8, (1.2, 1.0, .74)); _i[n] = i; _i[n + "~"] = i.transpose(Image.FLIP_LEFT_RIGHT); items += [(v, _i[v], bake(v), 1) for v in (n, n + "~")]
for n, s, ft in (("bowrack", "w1_bowrack", (1.4, .6)), ("target", "w1_target", (.7, .7)), ("eggs", "c1_eggs", (1.2, 1.2)), ("bonepile", "c1_bonepile", (1.7, 1.4)), ("ribs", "c1_ribs", (2.6, 1.6)), ("meatrack", "c1_meatrack", (2.2, .5)), ("boat", "e1_boat", (2.0, 1.1)), ("reedbed", "e1_reedbed", (.5, .5)), ("raft", "e1_boat", (2.0, 1.1))):
    a = np.array(png(s)); a[..., 3] = np.where(a[..., 3] > 110, 255, 0); i = Image.fromarray(a); i = tone(i.crop(i.getbbox()), .95, .8, (1.05, 1, .92)); FT[n] = ft; i = shear(i) if n == "meatrack" else i; add(n, i, n not in ("boat", "raft"), False)
for n in ("campfire", "torch"):
    a = Image.open(P + n + "_anim.png").convert("RGBA"); items.append((n, a, bake(n), 8))
seen = set(); items = [q for q in items if not (q[0] in seen or seen.add(q[0]))]
exec(_s[_s.index("W0 = 2048"):_s.index("# ---- 바닥")].replace("px_props", "px_sand"))
_g = _s[_s.index("# ---- 바닥"):_s.index("ground(G, \"px_ground.png\")")]; exec(_g[:_g.index("G = [")]); exec(_g[_g.index("N = 16;"):])
exec(_w[_w.index("def level(ts)"):_w.index('for q in ("burn", "fire")')])
TA, TB = [sorted(glob.glob(f"{B}/pixellab/out/d1_tiles_{q}/*.png"), key=lambda s: int(s.split("tile_")[-1][:-4])) for q in "ab"]
def E(F, k, m=1., s=1., t=(1, 1, 1), c=1.): return soft(adj(even(crop26(Image.open(F[k]).convert("RGBA"))), m, s, t), c)
sand = lambda m, s=.62, c=.6: [E(TA, k, m, s, WARM, c) for k in (0, 1, 2, 1)]
rip = lambda m, s=.62, c=.7: [E(TA, k, m, s, WARM, c) for k in (3, 4, 5)]
crk = lambda m, s=.6, c=.7: [E(TA, k, m, s, WARM, c) for k in (6, 7, 8)]
grv = lambda m, s=.6, c=.7: [E(TA, k, m, s, WARM, c) for k in (9, 10, 9)]
pav = lambda m, s=.5, c=.75: [E(TA, k, m, s, WARM, c) for k in (11, 12, 13)]
pth = lambda m, s=.55, c=.7: [E(TA, k, m, s, WARM, c) for k in (14, 15)]
plz = lambda m, s=.5, c=.8: [E(TB, k, m, s, WARM, c) for k in (0, 1, 2)]
grs = lambda m, s=.55, c=.6: [E(TB, k, m, s, (.98, 1, .86), c) for k in (3, 4, 5)]
mud = lambda m, s=.6, c=.6: [E(TB, k, m, s, (1.05, 1, .9), c) for k in (6, 7, 8)]
oas = lambda m, s=.6, c=.5: [E(TB, k, m, s, (1, 1, 1), c) for k in (9, 10)]
sea = lambda m, s=.7, c=.5: [E(TB, k, m, s, (.95, 1, 1), c) for k in (12, 13)]
ash = lambda m: [adj(crop26(F_(k)), m, .4) for k in (9, 10, 11)]
SET = {"port": [sand(.72), grv(.70), sand(.52), mud(.9), pth(1.0), pav(.72), plz(.66), sea(1.15)],
       "dry": [grv(.68), grs(.62), sand(.5), mud(.9), pth(1.0), pav(.66), ash(.8), oas(.6)],
       "rock": [crk(.64), sand(.66), crk(.44), mud(.85), pth(.95), pav(.62), ash(.8), oas(.55)],
       "dune": [rip(.70), sand(.72), sand(.52), mud(.9), pth(.95), pav(.66), ash(.8), oas(.62)],
       "buried": [sand(.62, .5), pav(.56, .42), sand(.46, .5), mud(.8), pav(.68, .42), plz(.58), ash(.8), oas(.5)],
       "scale": [crk(.52, .42), grv(.50, .4), crk(.36, .4), mud(.75), pth(.8, .4), pav(.56, .35), ash(.8), oas(.45)]}
for k, G_ in SET.items(): G_ = [level(t) for t in G_]; unseam(ground(G_, f"px_gnd_{k}.png"), (0, 1, 2, 3, 6)).save(OUTD + f"px_gnd_{k}.png")
