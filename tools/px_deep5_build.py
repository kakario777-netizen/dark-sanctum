"""5막 던전 재료 묶기: px_deep5.png/json (소품 + 다섯 가지 벽), 바닥 px_hg_shrine/mine/giant/post/sky. 굴에 쓸 것은 pixellab/pick/snow_*.png 로 내보냄(px_cave_build.py 가 실음)"""
import os
_B = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); _p = open(f"{_B}/tools/px_deep_build.py").read()
exec(_p[:_p.index("H2 = {")].replace("os.path.abspath(__file__)", "'%s/tools/x'" % _B)); _k = open(f"{_B}/tools/px_king_build.py").read(); _ab = open(f"{_B}/tools/px_ash_build.py").read()
exec(_ab[_ab.index("def ashen("):_ab.index("for n, (ft, c) in A1.items()")])
H5 = {'stairup': (2.8, 1.8), 'stairdown': (1.6, 1.5), 'pillar': (0.95, 0.95), 'gpillar': (1.05, 1.05), 'spillar': (0.95, 0.95), 'post': (0.7, 0.7), 'sleeprow': (1.9, 1.3), 'sleepmat': (1.4, 1.3), 'censer5': (0.7, 0.7), 'lullabydrum': (2.7, 0.5), 'quiltpile': (1.3, 1.2), 'shrinealtar': (1.9, 1.7), 'papertree': (1.1, 1.1), 'nightlamp': (0.6, 0.6), 'babybasket': (0.7, 0.6), 'icecart': (1.4, 1.3), 'icecrane': (1.4, 1.3), 'icestack': (1.6, 1.4), 'pickrack': (2.5, 0.5), 'frozenminer': (1.1, 1.0), 'ropecoil': (1.2, 1.1), 'hookpile': (1.2, 1.1), 'grainsacks': (1.4, 1.3), 'meatice': (2.7, 0.5), 'gianthand2': (1.8, 1.6), 'giantface': (3.3, 0.5), 'gianttool': (1.2, 1.0), 'eyestone': (1.6, 1.4), 'giantbowl': (1.5, 1.4), 'giantguard': (1.4, 1.3), 'fieldbed': (1.4, 1.2), 'coldstove': (0.9, 0.8), 'furrack': (2.7, 0.5), 'snowtable': (1.5, 1.4), 'gearshelf': (2.6, 0.5), 'icepillar': (1.0, 1.0), 'icebloom': (1.4, 1.3), 'icepool': (1.8, 1.6), 'frozenman': (1.0, 0.9), 'bonesnow': (1.3, 1.2), 'nest5': (1.4, 1.3), 'firstseat': (2.5, 2.3), 'emberwall': (3.1, 0.5), 'childbed': (1.6, 1.4), 'toyshelf': (2.5, 0.5), 'keepertool': (2.5, 0.5), 'birthmarks': (0.8, 0.8)}
CAVE = {"icepillar", "icebloom", "icepool", "frozenman", "bonesnow", "nest5"}
SHEAR = ['emberwall', 'furrack', 'gearshelf', 'giantface', 'keepertool', 'lullabydrum', 'meatice', 'pickrack', 'toyshelf']; NOSH = {"stairup", "stairdown", "icepool"}; S2 = {}
def red(i, ang=None): return i
for n, (a, b) in H5.items():
    s = n + "2" if os.path.exists(f"{B}/pixellab/out/x2_{n}2/image.png") else n; i = fr(png("x2_" + s)); FT[n] = (a, b)
    if min(a, b) > 1 and n not in ("gpillar", "giantguard", "papertree", "icepillar"): BOX.add(n)
    if n != "papertree":                                  # 밑동에 같이 나온 풀빛 → 돌 부스러기 빛 (이불 더미는 맨 아래만)
        a_ = np.array(i); h_ = a_.shape[0]; cut = int(h_ * .74) if n == "quiltpile" else 0; lo = np.array(ashen(Image.fromarray(a_[cut:]))); a_[cut:] = lo; i = Image.fromarray(a_)
    i = tone(i, {"stairup": .95, "firstseat": 1.0, "emberwall": 1.0}.get(n, .9), .86); S2[n] = shear(i) if n in SHEAR else i
if os.environ.get("LOOK"):
    x = y = hh = 0; o = Image.new("RGB", (1500, 700), (84, 80, 74))
    for n, i in S2.items():
        if x + i.width > 1490: x = 0; y += hh + 4; hh = 0
        o.paste(i, (x, y), i); x += i.width + 8; hh = max(hh, i.height)
    o.save(os.environ["LOOK"]); raise SystemExit
json.dump({n: list(H5[n]) for n in CAVE}, open(f"{B}/pixellab/pick/snow.json", "w"))
for n in H5:
    if n in CAVE: S2[n].save(f"{B}/pixellab/pick/snow_{n}.png")
    if n not in CAVE: add(n, S2[n])
exec(_k[_k.index("def take("):_k.index('take("px_deep"')])
take("px_deep", "brazier candles chains bodies crate barrel sacks skeleton skulls bones corpse swords shields")
for n in ("torch",): items.append((n, Image.open(P + n + "_anim.png").convert("RGBA"), bake(n), 8))
_f = _h[_h.index("WH = 104"):_h.index("exec(_s[_s.index(\"W0 = 2048\")")].replace("h1_face_", "x2_face_"); _o = png
def png(n): i = _o(n + ("2" if os.path.exists(f"{B}/pixellab/out/{n}2/image.png") else "")); return tone(i, 1.0, {"shrine": .8, "mine": .8, "giant": .7, "post": .75, "sky": .95}[n[8:]]) if n.startswith("x2_face_") else i
_f = _f.replace(_f[_f.index("for th, (y0, m) in {") + 19:_f.index("}.items():") + 1], '{"shrine": (8, 1.1), "mine": (12, 1.0), "giant": (12, .9), "post": (12, .95), "sky": (12, 1.1)}'); exec(_f)
exec(_s[_s.index("W0 = 2048"):_s.index("# ---- 바닥")].replace("px_props", "px_deep5"))
_g = _s[_s.index("# ---- 바닥"):_s.index("ground(G, \"px_ground.png\")")]; exec(_g[:_g.index("G = [")]); exec(_g[_g.index("N = 16;"):])
srt = lambda q: sorted(glob.glob(f"{B}/pixellab/out/{q}/*.png"), key=lambda s: int(s.split("tile_")[-1][:-4])); TC, TA, TB, HA, HB = srt("x2_tiles_a"), srt("x1_tiles_a"), srt("x1_tiles_b"), srt("h2_tiles_a"), srt("h2_tiles_b")
exec(_h[_h.index("def E(T, k"):_h.index("sl = lambda")])
_w = open(f"{B}/tools/px_wet_build.py").read(); exec(_w[_w.index("def lum("):_w.index("for k, G_ in SET.items()")])
Q = lambda F, ks, s=.6, c=.7, t=(1, 1, 1): [E(F, k, 1, s, t, c) for k in ks]
wod = Q(TC, (0, 1, 2), .6, .7); ice = Q(TC, (3, 4, 5), .7, .6); cob = Q(TC, (6, 7, 8), .5, .7); mat = Q(TC, (9, 10), .55, .5); gld = Q(TC, (11, 12), .8, .7); snw = Q(TC, (13, 14, 15), .5, .5); slb = Q(TB, (0, 1, 2), .5, .6); rok = Q(TB, (6, 7, 8), .55, .6); plk = Q(TB, (9, 10, 11), .55, .6); gla = Q(TB, (3, 4, 5), .7, .6); wat = Q(HA, (9, 9), .5, .4, (.85, 1, 1.25)); bld = Q(HB, (12, 14, 15), .85, .7)
SET = {"shrine": ([wod, snw, slb, mat, mat, bld, slb, wat], (54, 78, 48, 62, 66, 42, 90, 42)), "mine": ([ice, rok, snw, plk, rok, bld, slb, wat], (48, 44, 74, 52, 58, 40, 90, 42)), "giant": ([cob, snw, rok, slb, slb, bld, slb, wat], (56, 80, 46, 50, 70, 44, 92, 44)),
       "post": ([plk, snw, rok, slb, slb, bld, slb, wat], (56, 80, 46, 50, 64, 42, 90, 42)), "sky": ([cob, slb, rok, mat, gld, bld, slb, wat], (56, 64, 46, 66, 72, 46, 96, 46))}
for k, (G_, L_) in SET.items(): unseam(ground([lum(level(t), v) for t, v in zip(G_, L_)], f"px_hg_{k}.png"), (1, 2, 3, 5)).save(OUTD + f"px_hg_{k}.png")
