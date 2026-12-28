"""3막 재료 묶기: px_wet.png/json (소품), 바닥 px_gnd_harbor/jungle/bog/ruin/holy (0 바탕 1 얼룩 2 숲 밑 3 진흙 4 길 5 돌 6 널판 7 물)"""
import os
_B = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); _d = open(f"{_B}/tools/px_sand_build.py").read(); _w = open(f"{_B}/tools/px_wild_build.py").read()
exec(_d[:_d.index("# 이름: (발자리")].replace("os.path.abspath(__file__)", "'%s/tools/x'" % _B)); exec(_d[_d.index("def unslab("):_d.index("R = {}")])
J1 = {"banyan": ((2.0, 2.0), 0), "jtree_a": ((1.3, 1.3), 6), "jtree_b": ((1.5, 1.5), 5), "jpalm": ((.7, .7), 9), "bamboo": ((1.1, 1.1), 4), "bigleaf": ((.9, .9), 8), "jfern": ((.5, .5), 5), "jbush": ((.8, .8), 8), "orchid": ((.3, .3), 0), "jroots": ((1.4, 1.1), 6), "mossrock": ((1.8, 1.4), 0), "mossrock_b": ((.7, .6), 5), "pitcher": ((.9, .8), 0), "jlog": ((1.6, 1.0), 0), "lily": ((.8, .6), 0),
      "stilthut_a": ((3.4, 3.2), 0), "stilthut_b": ((4.2, 3.6), 0), "stilthut_c": ((3.4, 3.0), 6), "lanterntree": ((2.4, 2.4), 30), "lighthouse": ((2.6, 2.6), 0), "fishrack": ((2.8, .4), 0), "cratejungle": ((1.6, 1.4), 8), "anchorforge": ((2.6, 2.0), 0), "herbtable": ((2.4, 2.0), 8), "birdcages": ((1.4, 1.2), 9), "raincanopy": ((2.8, 2.6), 7), "junk": ((8, 2.4), 0), "lampost": ((.4, .4), 0), "tikipole": ((.6, .6), 6),
      "dollhut": ((1.4, 1.4), 0), "dollpot": ((1.1, 1.0), 7), "dollspikes": ((.4, .4), 0), "webtree2": ((1.6, 1.6), 13), "webegg": ((1.4, 1.2), 9), "sunkenboat": ((1.9, 1.1), 7), "bogbones": ((2.2, 1.2), 0), "stonehead": ((1.8, 1.6), 10), "wetruin": ((3.0, .6), 7), "wetpillar": ((.9, .9), 7), "pray": ((1.2, 1.1), 0), "offerbowl": ((1.0, .9), 0), "rottenhut": ((2.8, 2.4), 7), "plankheap": ((1.4, 1.1), 7), "blindbanner": ((.4, .4), 5), "stupa": ((2.4, 2.4), 10),
      "g_webcave": ((3.4, 3.2), 14), "g_boghole": ((2.4, 2.2), 0), "g_dollden": ((3.4, 3.4), 14), "g_drain": ((2.8, 2.4), 9), "g_temple": ((3.6, 3.6), 13), "g_shrine": ((8.6, 1.6), 0)}
SHEAR = {"g_shrine", "fishrack", "wetruin", "junk"}; R = {}
for n, (ft, c) in J1.items():
    s = n + "2" if os.path.exists(f"{B}/pixellab/out/j1_{n}2") else n; i = png("j1_" + s); a = np.array(i); a[..., 3] = np.where(a[..., 3] > 110, 255, 0); i = Image.fromarray(a); i = i.crop(i.getbbox()); FT[n] = ft
    if c: i = unslab(i, c, 46)
    R[n] = i
if os.environ.get("LOOK"):
    x = y = hh = 0; o = Image.new("RGB", (1500, 1000), (74, 78, 62))
    for n, i in R.items():
        if x + i.width > 1490: x = 0; y += hh + 4; hh = 0
        o.paste(i, (x, y), i); x += i.width + 8; hh = max(hh, i.height)
    o.save(os.environ["LOOK"]); raise SystemExit
exec(_d[_d.index("items = []; LOWS"):_d.index("WARM = ")])
COOL = (.96, 1, 1.0)
for n, i in R.items():
    m, s = (.72, .72) if n in ("banyan", "jtree_a", "jtree_b", "jpalm", "bamboo", "bigleaf", "jfern", "jbush", "webtree2", "g_dollden") else (.84, .8)
    if n in ("g_shrine", "blindbanner", "pray", "stonehead"): m = 1.0
    i = tone(i, m, s, COOL); i = shear(i) if n in SHEAR else i
    add(n, i, n not in ("junk", "lily"), n not in ("banyan", "jtree_a", "jtree_b", "jpalm", "bamboo", "bigleaf", "jfern", "jbush", "orchid", "mossrock", "mossrock_b", "pitcher", "webtree2", "tikipole", "dollspikes", "lampost", "wetpillar", "pray", "blindbanner", "stonehead", "bogbones"))
i = tone(png("j1_palisade"), .8, .75, COOL); a = np.array(i); a[..., 3] = np.where(a[..., 3] > 110, 255, 0); i = Image.fromarray(a); i = i.crop(i.getbbox()); slices("pw", i.crop((0, 0, 126, i.height)), (42, 42, 42), .6)
g = np.array(png("j1_jgate")); g[..., 3] = np.where(g[..., 3] > 110, 255, 0)
for y in range(g.shape[0]):                                 # 문 사이로 비치던 배경과 양옆 야자수·풀 지우기
    f = np.clip((y - 52) / 80, 0, 1); lx, rx = 62 + 9 * f, 131 - 9 * f
    if y > 86: g[y, int(lx):int(rx)] = 0
    if y > 133: g[y] = 0
    g[y, :int(37 - 7 * f) if y > 52 else 26] = 0; g[y, int(156 + 7 * f) if y > 52 else 167:] = 0
slices("pg", tone(Image.fromarray(g[8:134, 26:166]), .92, .85, COOL), (22, 22, 52, 22, 22), 1.0)
exec(_d[_d.index("def slab3("):_d.index("WL = \"wreck")].split("for n, ft in {")[0])
for n, (a, b) in {"deck": (1.8, 4), "deckw": (2.6, 4)}.items():      # 땅에 깐 널판 길 (~ = +x 방향)
    FT[n] = (a, b); FT[n + "~"] = (b, a); _i[n] = slab3(a, b, 4, (104, 80, 58), (58, 44, 34), .34); _i[n + "~"] = _i[n].transpose(Image.FLIP_LEFT_RIGHT); items += [(v, _i[v], None, 1) for v in (n, n + "~")]
WL = "wreck wheel gibbet spikes scarecrow grave_a coffin swords shields skeleton skulls crow bones corpse cage barrel crate sacks lantern bench firewood log fern bush_b reeds grass_a grass_b shroom deadbush".split()
for n in WL:
    try: items += [(v, L(v), bake(v), 1) for v in (n, n + "~")]
    except Exception as e: print("없음", n)
for n, s, ft in (("eggs", "c1_eggs", (1.2, 1.2)), ("cocoon", "c1_cocoon", (1.3, .8)), ("bonepile", "c1_bonepile", (1.7, 1.4)), ("ribs", "c1_ribs", (2.6, 1.6)), ("boat", "e1_boat", (2.0, 1.1)), ("reedbed", "e1_reedbed", (.5, .5)), ("mangrove_b", "e1_mangrove", (1.3, 1.3)), ("brazier", "c1_brazier", (.7, .7))):
    a = np.array(png(s)); a[..., 3] = np.where(a[..., 3] > 110, 255, 0); i = Image.fromarray(a); i = i.crop(i.getbbox()); i = unslab(i, 9, 60) if n == "mangrove_b" else i; i = tone(i, .9, .8, COOL); FT[n] = ft; add(n, i, n != "boat", False)
for n in ("campfire", "torch"): items.append((n, Image.open(P + n + "_anim.png").convert("RGBA"), bake(n), 8))
seen = set(); items = [q for q in items if not (q[0] in seen or seen.add(q[0]))]
exec(_s[_s.index("W0 = 2048"):_s.index("# ---- 바닥")].replace("px_props", "px_wet"))
_g = _s[_s.index("# ---- 바닥"):_s.index("ground(G, \"px_ground.png\")")]; exec(_g[:_g.index("G = [")]); exec(_g[_g.index("N = 16;"):])
exec(_w[_w.index("def level(ts)"):_w.index('for q in ("burn", "fire")')])
TA, TB = [sorted(glob.glob(f"{B}/pixellab/out/j1_tiles_{q}/*.png"), key=lambda s: int(s.split("tile_")[-1][:-4])) for q in "ab"]
def E(F, k, m=1., s=1., t=(1, 1, 1), c=1.): return soft(adj(even(crop26(Image.open(F[k]).convert("RGBA"))), m, s, t), c)
T = lambda F, ks, m, s=.6, t=COOL, c=.65: [E(F, k, m, s, t, c) for k in ks]
soil = lambda m, s=.6: T(TA, (0, 1, 2), m, s); moss = lambda m, s=.55: T(TA, (3, 4, 5), m, s, (.94, 1, .92)); root = lambda m, s=.6: T(TA, (6, 7, 8), m, s); mud = lambda m, s=.6: T(TA, (10, 11), m, s); pth = lambda m, s=.5: T(TA, (9, 10), m, s); swp = lambda m, s=.7: T(TA, (14, 14), m, s, (.95, 1, .95), .4)
plk = lambda m, s=.55: T(TB, (0, 1), m, s, COOL, .8)
def board(m, seed):                                          # 널판 바닥 한 칸: 판자 세 줄, 줄 사이 어두운 틈
    t = crop26(Image.open(TB[0]).convert("RGBA")); a = np.array(t); h, w = a.shape[:2]; rs = np.random.RandomState(seed); jit = rs.uniform(.84, 1.12, 3); q = rs.randint(0, 3)
    for y in range(h):
        for x in range(w):
            if a[y, x, 3] == 0: continue
            v = ((y + .5) * 2 - (x + .5 - w / 2)) / 2 / (w / 2); u = ((y + .5) * 2 + (x + .5 - w / 2)) / 2 / (w / 2); k = int(v * 3) % 3; c = np.array((104, 82, 60)) * jit[k] * (1 + .07 * rs.randn())
            if (v * 3) % 1 < .2 or (k == q and .45 < u % 1 < .5): c = c * .52
            a[y, x, :3] = np.clip(c * m, 0, 255)
    return Image.fromarray(a)
plk = rot = lambda m, s=0: [board(m, k) for k in range(6)]
slb = lambda m, s=.5: T(TB, (2, 3), m, s); crk = lambda m, s=.5: T(TB, (4, 5), m, s); sea = lambda m, s=.75: T(TB, (6, 7), m, s, COOL, .5); grv = lambda m, s=.5: T(TB, (8, 9), m, s); rot = lambda m, s=.5: T(TB, (10, 11), m, s, COOL, .8)
SET = {"harbor": [moss(.62), soil(1.1), root(.7), mud(.9), pth(.78), slb(.62), plk(.78), sea(.55)],
       "jungle": [moss(.52), root(.95), root(.62), mud(.8), pth(.66), crk(.6), rot(.8), swp(.6)],
       "bog": [mud(.72), soil(1.0), root(.6), mud(.55), pth(.62), crk(.52), rot(.8), swp(.52)],
       "ruin": [crk(.56), moss(.50), root(.62), mud(.75), slb(.66), slb(.74), rot(.85), sea(.42)],
       "holy": [slb(.60, .35), crk(.55, .4), root(.55), mud(.7), slb(.74, .3), slb(.84, .25), rot(.8), sea(.4)]}
TGT = {"harbor": (64, 58, 40, 60, 76, 74, 84, 58), "jungle": (56, 50, 34, 58, 70, 64, 72, 46), "bog": (54, 60, 34, 44, 66, 60, 70, 42), "ruin": (64, 54, 36, 58, 78, 84, 78, 50), "holy": (68, 60, 36, 58, 82, 92, 76, 48)}
def lum(ts, v):                                             # 층 밝기를 목표값으로, 너무 회색인 것은 색을 조금 살림
    o = []; m = np.mean([np.array(t)[np.array(t)[..., 3] > 0][:, :3].mean() for t in ts])
    for t in ts: a = np.array(t).astype(float); q = a[..., :3] * v / max(m, 4); l = q.mean(-1, keepdims=True); a[..., :3] = l + (q - l) * 1.25; o.append(Image.fromarray(a.clip(0, 255).astype("uint8")))
    return o
for k, G_ in SET.items(): G_ = [lum(level(t), TGT[k][n]) for n, t in enumerate(G_)]; unseam(ground(G_, f"px_gnd_{k}.png"), (0, 1, 2, 3, 6)).save(OUTD + f"px_gnd_{k}.png")
