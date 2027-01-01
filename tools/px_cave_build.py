"""썩은 굴 재료 묶기: px_cave.png/json (소품 + 칸마다 이어지는 바위 벽), px_cground.png (바닥 8종)"""
import os
from scipy import ndimage
_B = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); _s = open(f"{_B}/tools/px_field_build.py").read()
exec(_s[:_s.index("items = []")].replace("os.path.abspath(__file__)", "'%s/tools/x'" % _B))      # 필드 도구의 불러오기·그림자 굽기를 그대로 씀
C1 = "stal_b stal_c column exit mush_a mush_b mush_c ribs bonepile throne idol ritual brazier candles meatrack shackled support minecart rubble tools cocoon web eggs moss rim_a rim_d wall_c wall_d wall_e spk_a spk_b spk_c low_a low_b low_c fur hides".split()
FROM_FIELD = "hut spikes cage coffin statue pillar_b grave_b skeleton skulls bones corpse swords shields campfire torch crate barrel banner fern crow wheel rock_c".split()
FT.update({"exit": (3.2, 1.0), "column": (1.6, 1.6), "stal_b": (.7, .7), "stal_c": (.9, .9), "mush_a": (1.2, 1.2), "mush_b": (.4, .4), "mush_c": (.7, .7), "ribs": (2.6, 1.6), "bonepile": (1.7, 1.4), "throne": (1.5, 1.5), "idol": (1, 1), "ritual": (3.4, 3.4),
           "brazier": (.7, .7), "candles": (.4, .4), "meatrack": (2.2, .5), "shackled": (.5, .5), "support": (2.8, .5), "minecart": (1.7, 1.2), "rubble": (2.2, 1.8), "tools": (.8, .8), "cocoon": (1.3, .8), "web": (1.9, .6), "eggs": (1.2, 1.2), "moss": (.3, .3),
           "rim_a": (1.6, 1.2), "rim_d": (1.3, 1.0), "wall_c": (1.7, 1.7), "wall_d": (2.0, 2.0), "wall_e": (1.6, 1.2), "spk_a": (1.1, 1.1), "spk_b": (1.4, 1.4), "spk_c": (.8, .8), "low_a": (1.7, 1.2), "low_b": (1.5, 1.2), "low_c": (1.5, .8), "fur": (1.6, 1.6), "hides": (1.4, 1.2)})
BOX |= {"exit", "ribs", "bonepile", "throne", "minecart", "rubble", "eggs", "rim_a", "wall_c", "wall_d", "low_a", "low_b", "hides"}
NOSH = {"ritual", "moss", "fur", "exit", "web"}
def solid(i):                                             # 가장자리에 붙은 액자 조각·부스러기 지우기
    a = np.array(i.convert("RGBA")); a[..., 3] = np.where(a[..., 3] > 110, 255, 0); Lb, n = ndimage.label(a[..., 3] > 0, np.ones((3, 3)))
    if n > 1:
        z = np.bincount(Lb.ravel()); z[0] = 0; big = z.argmax(); H, W = Lb.shape
        for k in range(1, n + 1):
            ys, xs = np.where(Lb == k)
            if k != big and (z[k] < 14 or ys.min() == 0 or xs.min() == 0 or ys.max() == H - 1 or xs.max() == W - 1): a[Lb == k] = 0
    i = Image.fromarray(a); return i.crop(i.getbbox())
def mulc(i, m, t=(1, 1, 1)): a = np.array(i).astype(float); a[..., :3] = (a[..., :3] * m * np.array(t)).clip(0, 255); return Image.fromarray(a.astype("uint8"))
def topdark(i, frac):                                     # 천장 쪽으로 어두워짐
    a = np.array(i).astype(float); h = a.shape[0]; g = np.clip(np.arange(h) / (h * frac), .06, 1)[:, None, None]; a[..., :3] *= np.floor(g * 8) / 8; return Image.fromarray(a.astype("uint8"))
for n in C1:
    i = solid(Image.open(sorted(glob.glob(f"{B}/pixellab/out/c1_{n}/*.png"))[-1]))
    if n in ("wall_c", "wall_d", "wall_e"): i = i.crop((0, 0, i.width, i.height - {"wall_c": 12, "wall_d": 12, "wall_e": 5}[n])); i = topdark(mulc(i, 1.12, (1.06, 1, .92)), .45)
    if n == "column": i = topdark(i, .5)
    if n in ("spk_a", "spk_b", "spk_c", "stal_b", "stal_c"): i = mulc(i, .66 if n == "stal_b" else .8, (1, .98, .92))
    if n in ("low_a", "low_b", "low_c", "rim_d"): i = mulc(i, .72, (1.02, 1, .95))
    if n == "fur": i = mulc(i, .62)
    if n in ("support", "web", "meatrack"): i = shear(i); FT[n] = FT[n]
    _i[n] = i; _i[n + "~"] = i.transpose(Image.FLIP_LEFT_RIGHT)
items = []
for v in ("rock_c", "rock_c~"): _i[v] = mulc(L(v), .5, (1.12, 1, .9))
for n in C1 + FROM_FIELD:
    if n in ("campfire", "torch"): continue
    for v in (n, n + "~"): items.append((v, L(v), None if n in NOSH else bake(v), 1))
for n in ("campfire", "torch"):
    a = Image.open(P + n + "_anim.png").convert("RGBA"); items.append((n, a, bake(n), 8))
E2 = {"icecol": (1.3, 1.3), "icicles": (.9, .9), "rails": (2.6, .9), "pump": (.9, .8), "coalcart": (1.6, 1.2), "coalpile": (1, .9), "kiln": (1.4, 1.4), "down": (1.6, 1.6), "ember": (.3, .3), "ladder": (1.2, 1.0), "lantern": (.5, .5), "sacks": (.9, .9)}
W2 = {"ice_a": (1.1, 1.1), "ice_b": (.4, .4), "frozen": (1, 1)}
FT.update(E2); FT.update(W2); BOX |= {"kiln", "coalcart", "frozen"}; NOSH |= {"rails", "ember", "down"}
exec(_s[_s.index("def tone("):_s.index("def snowcap(")])
for n in list(E2) + list(W2):
    f = sorted(glob.glob(f"{B}/pixellab/out/{'e1_' if n in E2 else 'w1_'}{n}/*.png"))
    if n in ("lantern", "sacks"): pass
    elif not f: print("없음", n); continue
    else: i = tone(solid(Image.open(f[0])), .84, .7 if n in W2 or n in ("icecol", "icicles") else .85); 
    if n == "ember": a = np.array(i); r_, g_, b_ = [a[..., k].astype(int) for k in range(3)]; a[(g_ > r_ + 4) & (g_ > b_ + 4)] = 0; i = solid(Image.fromarray(a))
    if n == "icicles": a = np.array(i); r_, g_, b_ = [a[..., k].astype(int) for k in range(3)]; a[(g_ > b_ + 8)] = 0; i = solid(Image.fromarray(a))
    if n not in ("lantern", "sacks"): _i[n] = i; _i[n + "~"] = i.transpose(Image.FLIP_LEFT_RIGHT)
    for v in (n, n + "~"): items.append((v, L(v), None if n in NOSH else bake(v), 1))
E3 = {"heap_a": (2.6, 1.9), "heap_b": (1.3, 1.1), "heap_c": (1.7, 1.7), "boarbones": (2.8, 1.6), "trough": (1.4, .9), "swordstuck": (1.0, .8), "nestiron": (1.5, 1.4)}      # 쇠 무덤
FT.update(E3); BOX |= {"heap_a", "heap_c", "boarbones", "trough"}
for n in E3:
    a = np.array(solid(Image.open(glob.glob(f"{B}/pixellab/out/p1_{n}/*.png")[0]))); r_, g_, b_ = [a[..., k].astype(int) for k in range(3)]
    if n == "swordstuck": yy = np.arange(a.shape[0])[:, None]; a[(yy > a.shape[0] * .72) & ((g_ > r_ + 6) | ((r_ > g_) & (g_ > b_ + 24) & (r_ < 190) & (yy > a.shape[0] * .78)))] = 0      # 같이 나온 풀밭 지움
    i = tone(solid(Image.fromarray(a)), .86, .82); _i[n] = i; _i[n + "~"] = i.transpose(Image.FLIP_LEFT_RIGHT); items += [(v, L(v), bake(v), 1) for v in (n, n + "~")]
for n in ("anvil", "forge"): items += [(v, L(v), bake(v), 1) for v in (n, n + "~") if v not in {q[0] for q in items}]
E4 = {"slimepod": (1.3, 1.2), "eggwall": (2.6, 2.4), "husk": (1.8, 1.5), "slimecol": (1.2, 1.2), "slimecorpse": (1.5, 1.2), "birthnest": (3.0, 2.8)}      # 애벌레 굴 (px_deep_build.py 가 다듬은 그림)
FT.update(E4); BOX |= {"eggwall", "birthnest"}
for n in E4: i = Image.open(f"{B}/pixellab/pick/worm_{n}.png").convert("RGBA"); _i[n] = i; _i[n + "~"] = i.transpose(Image.FLIP_LEFT_RIGHT); items += [(v, L(v), bake(v), 1) for v in (n, n + "~")]
E5 = json.load(open(f"{B}/pixellab/pick/dim.json"))         # 거미굴·늪 구멍 (px_dim_build.py 가 다듬은 그림)
FT.update({n: tuple(v) for n, v in E5.items()}); BOX |= {"eggpile", "motherweb", "bogidol"}; NOSH |= {"webwall", "mudpit"}
for n in E5: i = Image.open(f"{B}/pixellab/pick/dim_{n}.png").convert("RGBA"); _i[n] = i; _i[n + "~"] = i.transpose(Image.FLIP_LEFT_RIGHT); items += [(v, L(v), None if n in NOSH else bake(v), 1) for v in (n, n + "~")]
E6 = json.load(open(f"{B}/pixellab/pick/ash.json"))         # 유리 굴·불목 굴 (px_deep4_build.py 가 다듬은 그림)
FT.update({n: tuple(v) for n, v in E6.items()}); NOSH |= {"lavapool", "charskel"}
for n in E6: i = Image.open(f"{B}/pixellab/pick/ash_{n}.png").convert("RGBA"); _i[n] = i; _i[n + "~"] = i.transpose(Image.FLIP_LEFT_RIGHT); items += [(v, L(v), None if n in NOSH else bake(v), 1) for v in (n, n + "~")]
E7 = json.load(open(f"{B}/pixellab/pick/snow.json"))        # 눈 밑 땅굴·얼음 굴 (px_deep5_build.py 가 다듬은 그림)
FT.update({n: tuple(v) for n, v in E7.items()}); NOSH |= {"icepool"}
for n in E7: i = Image.open(f"{B}/pixellab/pick/snow_{n}.png").convert("RGBA"); _i[n] = i; _i[n + "~"] = i.transpose(Image.FLIP_LEFT_RIGHT); items += [(v, L(v), None if n in NOSH else bake(v), 1) for v in (n, n + "~")]
SJ = json.load(open(OUTD + "px_sand.json")); r = SJ["wormhole"]["r"]; FT["wormhole"] = (2.0, 2.0); BOX.add("wormhole"); i = tone(Image.open(OUTD + "px_sand.png").convert("RGBA").crop((r[0], r[1], r[0] + r[2], r[1] + r[3])), .85, .8, (1, 1, .85)); _i["wormhole"] = i; _i["wormhole~"] = i; items += [(v, i, bake(v), 1) for v in ("wormhole", "wormhole~")]
# ---- 바위 벽: 긴 무늬를 칸 너비(25.6도트)로 잘라 칸 방향으로 기울임. ws = 왼쪽 아래를 보는 면, we = 오른쪽 아래를 보는 면, l 이 붙으면 낮은 벽
WH = 104
def face(k, y0, m, t): return mulc(Image.open(glob.glob(f"{B}/pixellab/out/c1_face{k}/*.png")[0]).convert("RGB").crop((0, y0, 256, y0 + WH)), m, t)
strip = Image.new("RGB", (256 * 4, WH))
for q, (k, y0, m, t) in enumerate(((8, 14, 1.12, (1, 1, 1)), (0, 13, .92, (.98, 1, 1.02)), (8, 14, 1.12, (1, 1, 1)), (3, 10, 1.0, (1.06, 1, .96)))):
    f = face(k, y0, m, t); strip.paste(f if q != 2 else f.transpose(Image.FLIP_LEFT_RIGHT), (q * 256, 0))
S_ = np.array(strip).astype(float)
for q in range(4):                                        # 무늬가 바뀌는 곳은 깊은 틈으로
    for d in range(-5, 6): S_[:, (q * 256 + d) % 1024] *= (.25 + .13 * abs(d))
rn = np.random.RandomState(8); jag = np.cumsum(rn.randint(-2, 3, 1024)); jag = (jag - np.linspace(0, jag[-1], 1024)); jag = np.clip(jag - jag.min(), 0, 14).astype(int)
g = np.clip((np.arange(WH) - 2) / 52, .0, 1); S_ *= (np.floor((.05 + .95 * g) * 9) / 9)[:, None, None]
NW = 40
def slices(low):
    h = 40 if low else WH; src_ = S_[WH - h:].copy() if low else S_
    for u in range(NW):
        for kind in ("s", "e"):
            o = np.zeros((h + 14, 27, 4), np.uint8)
            for c in range(27):
                px_ = int(u * 25.6 + c) % 1024; cx = px_ if kind == "s" else (1023 - int((NW - 1 - u) * 25.6 + (26 - c))) % 1024
                col = src_[:, cx] * (1.0 if kind == "s" else .74); dy = c // 2 if kind == "s" else (26 - c) // 2
                top = jag[cx] if low else jag[cx] // 2
                o[dy + top:dy + h, c, :3] = col[top:].clip(0, 255); o[dy + top:dy + h, c, 3] = 255
                if low: o[dy + top:dy + top + 2, c, :3] = (col[top:top + 2] * 1.35 + 10).clip(0, 255); o[dy + top, c, :3] = (14, 11, 10)
            items.append((f"w{kind}{'l' if low else ''}{u}", Image.fromarray(o), None, 1))
slices(False); slices(True)
_t = _s[_s.index("W0 = 2048"):_s.index("# ---- 바닥")].replace("px_props", "px_cave"); exec(_t)
_g = _s[_s.index("# ---- 바닥"):_s.index("r = np.random.RandomState(5)")].replace("px_ground", "px_cground")
a_, b_ = _g.index("G = ["), _g.index("N = 16;")
exec(_g[:a_]); K = lambda k, m, s=1., t=(1, 1, 1): adj(crop26(Image.open(sorted(glob.glob(f"{B}/pixellab/out/c1_tiles/*.png"), key=lambda s: int("".join(c for c in s.split("tile_")[-1] if c.isdigit()) or 0))[k]).convert("RGBA")), m, s, t)
def even(i):                                              # 타일 가장자리의 어두운 테두리를 안쪽 밝기에 맞춤 → 격자 무늬가 안 보임
    a = np.array(i).astype(float); yy, xx = np.mgrid[0:26, 0:52]; d = 1 - (abs(xx - 25.5) / 26 + abs(yy - 12.5) / 13); on = a[..., 3] > 0; inn = a[on & (d > .3)][:, :3].mean(0)
    for lo in np.arange(-.1, .3, .04):
        r = on & (d >= lo) & (d < lo + .04)
        if r.any(): a[r, :3] *= .15 + .85 * inn / np.maximum(4, a[r][:, :3].mean(0))
    return Image.fromarray(a.clip(0, 255).astype("uint8"))
_K = K; K = lambda *q: even(_K(*q))
G = [[K(0, 1.25), K(1, 1.25), K(0, 1.15), K(1, 1.32)],
     [K(k, .74, .5, (1.1, 1, .9)) for k in (4, 5, 6, 7)],
     [K(k, .82, .55, (1.02, 1, .9)) for k in (8, 9, 10)],
     [T_("mud_a"), T_("mud_b"), T_("mud_d")],
     [adj(T_("dirt_a"), 1.0), adj(T_("dirt_b"), 1.0), K(1, 1.6)],
     [K(13, .72, .8), K(13, .66, .8), K(13, .78, .75)],
     [K(12, 1.35, 1, (1.1, 1, .92)), K(12, 1.2, 1, (1.1, 1, .92)), K(12, 1.5, 1, (1.1, 1, .92))],
     [K(15, .75, .8, (.9, 1, 1.1)), K(15, .7, .8, (.9, 1, 1.1))]]
exec(_g[b_:])
# 이음매 지우기: 타일 경계 근처는 반 칸 옮긴 무늬로 갈아 끼움(흩뜨린 경계) → 격자가 끊어짐
o = Image.open(OUTD + "px_cground.png"); A_ = np.array(o); rs2 = np.random.RandomState(3); nz = rs2.rand(LH // 2, LW // 2); nz = np.kron(ndimage.uniform_filter(nz, 2, mode="wrap"), np.ones((2, 2)))
yy, xx = np.mgrid[0:LH, 0:LW]; u = (xx / 52 + yy / 26) % 1; v = (xx / 52 - yy / 26) % 1
seam = np.minimum(np.minimum(abs(u - .5), abs(v - .5)), 9); su = np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v))
lay = lambda g: A_[g // 2 * LH:g // 2 * LH + LH, g % 2 * LW:g % 2 * LW + LW]
def best():                                               # 어느 쪽이 타일 경계인지 밝기로 고름
    q = lay(1).mean(-1); return su if q[su < .05].mean() < q[seam < .05].mean() else seam
sm = best()
for g in (0, 1, 2, 5, 6, 7):
    q = lay(g).copy(); r2 = np.roll(np.roll(q, 6, 0), 14, 1); m_ = sm < .06 + nz * .16; q[m_] = r2[m_]; lay(g)[:] = q
Image.fromarray(A_).save(OUTD + "px_cground.png")

# ---- 얼음굴 바닥: 서리 벌판 타일로 같은 자리(0 언 바위 1 갈라진 얼음 바위 2 눈 3 언 흙 4 다져진 길 5 핏물 6 바위 7 얼음물)
_u = _s[_s.index("def W_(k)"):_s.index("def frost()")]; exec(_u)
W0_ = lambda k, m, s=.6, t=(.94, 1, 1.1), c=.6: soft(adj(W_(k), m, s, t), c)
G = [[W0_(k, m) for k, m in ((4, .5), (6, .54), (7, .52))], [W0_(k, .42) for k in (4, 5, 6)], [W0_(k, m, .5, (.96, 1, 1.05), .9) for k, m in ((1, .5), (2, .5), (3, .46))], [W0_(5, .5), W0_(6, .46)], [adj(T_("dirt_a"), .95, .3, (.92, 1, 1.14)), adj(T_("dirt_b"), .95, .3, (.92, 1, 1.14))], G[5], [W0_(k, .5, .5, (.9, 1, 1.15)) for k in (4, 6, 7)], [W0_(k, 1.0, .8, (.92, 1, 1.05), .6) for k in (10, 11)]]
unseam(ground(G, "px_iground.png"), (0, 1, 2, 3, 6)).save(OUTD + "px_iground.png")
