"""5막 재료 묶기: px_snow.png/json (소품), 바닥 px_gnd_pass/slope/birch/lake/hang/glacier/ridge/giant/summit (0 바탕 1 다져진 눈 2 언 땅 3 솔잎 눈 4 길 5 돌 6 얼음 7 찬물), 굴 바닥, 임무 물건, 연이"""
import os
from PIL import ImageDraw
_B = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); _d = open(f"{_B}/tools/px_sand_build.py").read(); _w = open(f"{_B}/tools/px_wild_build.py").read(); _v = open(f"{_B}/tools/px_wet_build.py").read()
exec(_d[:_d.index("# 이름: (발자리")].replace("os.path.abspath(__file__)", "'%s/tools/x'" % _B)); exec(_d[_d.index("def unslab("):_d.index("R = {}")])
# 이름: 발자리 가로·세로 칸
A1 = {'snowpine_a': (1.2, 1.2), 'snowpine_b': (0.9, 0.9), 'whitebirch': (0.9, 0.9), 'frosttree': (1.2, 1.2), 'snowstump': (0.8, 0.8), 'snowbush': (0.8, 0.8), 'snowgrass': (0.3, 0.3), 'snowrock_a': (1.6, 1.5), 'snowrock_b': (1.1, 1.0), 'cliffrock': (1.6, 1.5), 'drift': (1.8, 0.8), 'fallenpine': (1.9, 0.9), 'ice_a': (1.3, 1.3), 'icespike': (1.1, 1.0), 'iceblock': (1.6, 1.5), 'icearch': (4.6, 0.7), 'frozenfall': (2.4, 1.2), 'cairnflag': (0.9, 0.9), 'flagrope': (4.2, 0.4), 'snowsign': (0.5, 0.5), 'lanternpole': (0.4, 0.4), 'deadlantern': (0.5, 0.5), 'snowsled': (1.6, 1.5), 'snowshoes': (0.6, 0.5), 'climbtent': (2.0, 1.9), 'deadcamp': (1.1, 1.1), 'huntrack': (2.8, 0.4), 'trapjaw': (1.0, 0.9), 'sleepman_a': (0.9, 0.7), 'sleepman_b': (0.9, 0.8), 'sleepbed': (1.6, 1.5), 'snowcradle': (0.9, 0.9), 'boat_ice': (1.9, 1.7), 'fishhole': (1.3, 1.2), 'icefish': (1.9, 1.7), 'icehand': (1.5, 1.3), 'hanghouse_a': (2.6, 2.4), 'hanghouse_b': (2.4, 2.2), 'hanghouse_c': (2.0, 1.9), 'ropebridge': (1.6, 1.0), 'pulley': (1.7, 1.5), 'ropepile': (1.2, 1.1), 'minecart': (1.4, 1.3), 'snowfence': (3.6, 0.5), 'snowwell': (1.4, 1.3), 'giant_sit': (3.0, 2.6), 'giant_hand': (1.8, 1.6), 'giant_head': (2.6, 2.4), 'giant_foot': (1.9, 1.7), 'runepillar': (0.9, 0.9), 'keeperlamp': (0.8, 0.8), 'goldcrack': (1.6, 1.5), 'hearthpiece': (1.7, 1.3), 'emberjar': (1.4, 1.3), 'toypile': (1.1, 1.0), 'smallgrave': (1.2, 1.1), 'greatlantern': (2.2, 2.2), 'peakhouse_a': (3.2, 3.0), 'peakhouse_b': (2.8, 2.6), 'peakhouse_c': (2.3, 2.1), 'lanternstall': (2.2, 2.1), 'icesmith': (2.6, 2.5), 'teakettle': (1.5, 1.4), 'herbhut': (2.4, 2.2), 'frostcircle': (1.6, 1.5), 'ropehouse': (2.5, 2.3), 'woodsnow': (1.4, 1.3), 'snowbench': (1.2, 1.1), 'hotspring': (2.2, 2.1), 'snowman': (0.7, 0.7), 'sledges': (0.9, 0.8), 'g_burrow': (2.6, 2.5), 'g_shrine5': (3.3, 3.1), 'g_hunter': (2.7, 2.6), 'g_lake': (2.7, 2.6), 'g_mine5': (2.9, 2.7), 'g_store5': (2.5, 2.3), 'g_crevasse': (3.0, 2.8), 'g_tomb5': (3.6, 3.3), 'g_post5': (2.5, 2.3), 'g_sky': (3.8, 3.5)}
SHEAR = {"flagrope", "huntrack", "snowfence", "icearch"}; R = {}
def frosty(i):                                            # 같이 나온 풀빛 밑동 → 눈 그늘 빛 (나무 잎은 빼고 씀)
    a = np.array(i).astype(float); r, g, b = a[..., 0], a[..., 1], a[..., 2]; m = (a[..., 3] > 0) & (g > r * 1.06) & (g > b * 1.15); v = (r * .3 + g * .5 + b * .2)[m]
    a[m, 0] = v * 1.02 + 26; a[m, 1] = v * 1.1 + 30; a[m, 2] = v * 1.2 + 42; return Image.fromarray(a.clip(0, 255).astype("uint8"))
CUT = {}                                                  # 네모 받침이 같이 나온 것: 깎을 높이
for n, ft in A1.items():
    s = n + "2" if os.path.exists(f"{B}/pixellab/out/x1_{n}2/image.png") else n; i = png("x1_" + s); a = np.array(i); a[..., 3] = np.where(a[..., 3] > 110, 255, 0); i = Image.fromarray(a); i = i.crop(i.getbbox()); FT[n] = ft
    if n in CUT: i = unslab(i, CUT[n], 46)
    if not n.startswith(("snowpine", "fallenpine", "flagrope", "cairnflag", "snowwell", "giant", "peak", "snowbush", "herb")): i = frosty(i)
    R[n] = i
if os.environ.get("LOOK"):
    x = y = hh = 0; o = Image.new("RGB", (1900, 1500), (150, 160, 178))
    for n, i in R.items():
        if x + i.width > 1890: x = 0; y += hh + 4; hh = 0
        o.paste(i, (x, y), i); ImageDraw.Draw(o).text((x, y), n, fill=(200, 0, 0)); x += i.width + 8; hh = max(hh, i.height)
    o.save(os.environ["LOOK"]); raise SystemExit
exec(_d[_d.index("items = []; LOWS"):_d.index("WARM = ")])
DUST = (.98, 1, 1.04); NOBOX = {"snowpine_a", "snowpine_b", "whitebirch", "frosttree", "snowstump", "snowbush", "snowgrass", "snowrock_a", "snowrock_b", "cliffrock", "drift", "ice_a", "icespike", "cairnflag", "snowsign", "lanternpole", "deadlantern", "snowshoes", "sleepman_a", "sleepman_b", "runepillar", "giant_hand", "giant_head", "giant_sit", "keeperlamp", "snowman", "trapjaw"}
M_ = {"greatlantern": (1, 1), "g_sky": (1, 1), "hearthpiece": (1, 1), "goldcrack": (1, 1), "emberjar": (1, 1), "lanternpole": (1, 1), "keeperlamp": (1, 1)}
for n, i in R.items():
    m, s = M_.get(n, (.9, .88)); i = tone(i, m, s, DUST); i = shear(i) if n in SHEAR else i
    add(n, i, n not in ("trapjaw", "goldcrack", "fishhole", "drift"), n not in NOBOX)
def alpha(n): a = np.array(png(n)); a[..., 3] = np.where(a[..., 3] > 110, 255, 0); i = Image.fromarray(a); return i.crop(i.getbbox())
i = tone(alpha("x1_peakwall"), .98, .8, DUST); w_ = i.width; mid = i.crop((int(w_ * .22), 0, int(w_ * .78), i.height)); st_ = Image.new("RGBA", (126, i.height))      # 양끝 기둥을 빼고 이어 붙여 틈이 없게
for k in range(3): st_.paste(mid.crop((0, 0, 42, i.height)) if mid.width >= 42 else mid.resize((42, i.height), 0), (k * 42, 0))
slices("pw", st_, (42, 42, 42), .6)
g = np.array(alpha("x1_peakgate")); GH, GW = g.shape[:2]; cx = GW // 2
for y in range(GH):                                        # 문 사이는 뚫음
    if y > GH * .58: g[y, cx - 24:cx + 24] = 0
gi = Image.fromarray(g).crop((max(0, cx - 70), 0, max(0, cx - 70) + 140, GH)) if GW > 140 else Image.fromarray(g)
if gi.width < 140: q = Image.new("RGBA", (140, GH)); q.paste(gi, ((140 - gi.width) // 2, 0)); gi = q
slices("pg", tone(gi, .92, .85, DUST), (22, 22, 52, 22, 22), 1.0)
exec(_d[_d.index("def slab3("):_d.index("WL = \"wreck")].split("for n, ft in {")[0])
WL = "wreck wheel gibbet spikes grave_a coffin swords shields skeleton skulls crow bones corpse cage barrel crate sacks lantern bench firewood log signold".split()
for n in WL:
    try: items += [(v, L(v), bake(v), 1) for v in (n, n + "~")]
    except Exception as e: print("없음", n)
for n, s, ft in (("bonepile", "c1_bonepile", (1.7, 1.4)), ("ribs", "c1_ribs", (2.6, 1.6)), ("brazier", "c1_brazier", (.7, .7)), ("candles", "c1_candles", (.4, .4))):
    a = np.array(png(s)); a[..., 3] = np.where(a[..., 3] > 110, 255, 0); i = Image.fromarray(a); i = tone(i.crop(i.getbbox()), .9, .7); FT[n] = ft; add(n, i, True, False)
for n in ("campfire", "torch"): items.append((n, Image.open(P + n + "_anim.png").convert("RGBA"), bake(n), 8))
seen = set(); items = [q for q in items if not (q[0] in seen or seen.add(q[0]))]
exec(_s[_s.index("W0 = 2048"):_s.index("# ---- 바닥")].replace("px_props", "px_snow"))
# 임무 물건과 연이
SL = json.load(open(OUTD + "slots.json"))
def obj(k, i): i.save(OUTD + f"obj_{k}.png"); SL["obj_" + k] = {"kind": "prop", "size": list(i.size), "frames": 1, "native": 1}
for k, s in (("hooks5", "hookpile"), ("ropes5", "ropecoil"), ("doll", "doll"), ("mitten", "mitten"), ("namecup", "namecup"), ("yeoni", "yeoni")):
    a = alpha("x2_" + s); obj(k, a)
    if k == "yeoni":                                      # 대화창 얼굴: 8방향 시트 모양으로 같은 그림을 넣음
        c = max(a.size) + 2; o = Image.new("RGBA", (c, c * 8))
        for q in range(8): o.paste(a, ((c - a.width) // 2, q * c + c - a.height))
        o.save(OUTD + "px_npc5_yeoni.png"); SL["px_npc5_yeoni"] = {"kind": "sheet", "size": list(o.size), "frames": 1, "cell": c, "base": 64, "foot": c}
json.dump(SL, open(OUTD + "slots.json", "w"), ensure_ascii=False, indent=1)
# 바닥
_g = _s[_s.index("# ---- 바닥"):_s.index("ground(G, \"px_ground.png\")")]; exec(_g[:_g.index("G = [")]); exec(_g[_g.index("N = 16;"):])
exec(_w[_w.index("def level(ts)"):_w.index('for q in ("burn", "fire")')])
TA, TB, TC = [sorted(glob.glob(f"{B}/pixellab/out/{q}/*.png"), key=lambda s: int(s.split("tile_")[-1][:-4])) for q in ("x1_tiles_a", "x1_tiles_b", "x2_tiles_a")]
def E(F, k, m=1., s=1., t=(1, 1, 1), c=1.): return soft(adj(even(crop26(Image.open(F[k]).convert("RGBA"))), m, s, t), c)
T = lambda F, ks, s=.6, c=.6, t=(1, 1, 1): [E(F, k, 1, s, t, c) for k in ks]
exec(_v[_v.index("def lum("):_v.index("for k, G_ in SET.items()")])
snw = T(TA, (0, 1, 2), .6, .55, (.94, 1, 1.06)); pak = T(TA, (3, 4, 5), .55, .5); ear = T(TA, (6, 7, 8), .6, .5); pth = T(TA, (9, 10, 11), .7, .45, (1.03, 1, .96)); ndl = T(TA, (12, 13), .7, .5); lak = T(TA, (14, 15), .8, .6)
slb = T(TB, (0, 1, 2), .55, .5); gla = T(TB, (3, 4, 5), .75, .5); rok = T(TB, (6, 7, 8), .55, .5); plk = T(TB, (9, 10, 11), .6, .55); gld = T(TB, (12, 13), .45, .3, (.96, 1, 1.1)); slu = T(TB, (14, 15), .55, .5); cob = T(TC, (6, 7, 8), .5, .6)
SET = {"pass": ([snw, pak, ear, ndl, pth, slb, gla, lak], (156, 138, 82, 134, 112, 104, 78, 36)), "slope": ([snw, pak, rok, ndl, pth, slb, gla, lak], (160, 142, 76, 136, 114, 102, 80, 36)), "birch": ([snw, pak, ear, ndl, pth, slb, gla, lak], (162, 144, 84, 132, 116, 102, 82, 36)),
       "lake": ([pak, snw, rok, ndl, pth, slb, lak, lak], (138, 160, 76, 128, 112, 102, 50, 32)), "hang": ([snw, pak, rok, plk, pth, slb, gla, lak], (154, 138, 74, 88, 110, 98, 78, 36)), "glacier": ([pak, gla, rok, snw, pth, slb, gla, lak], (134, 102, 72, 156, 114, 98, 70, 30)),
       "ridge": ([snw, pak, rok, rok, pth, slb, gla, lak], (152, 136, 66, 76, 110, 96, 78, 32)), "giant": ([snw, slu, rok, ndl, pth, cob, gla, lak], (152, 118, 66, 128, 110, 92, 76, 32)), "summit": ([snw, pak, rok, gld, pth, gld, gla, lak], (158, 142, 72, 84, 116, 82, 78, 32))}
for k, (G_, L_) in SET.items():
    G_ = [lum(level(t), L_[n]) for n, t in enumerate(G_)]; unseam(ground(G_, f"px_gnd_{k}.png"), (0, 1, 2, 3)).save(OUTD + f"px_gnd_{k}.png")
LG = {"snowground": ([pak, snw, ear, rok, pth, slb, gla, lak], (84, 100, 54, 50, 74, 62, 54, 34)), "ice5ground": ([gla, pak, lak, rok, slu, slb, gla, lak], (58, 86, 40, 48, 70, 58, 74, 30))}
for k, (G_, L_) in LG.items(): unseam(ground([lum(level(t), L_[n]) for n, t in enumerate(G_)], f"px_{k}.png"), (0, 1, 2, 3, 5)).save(OUTD + f"px_{k}.png")
