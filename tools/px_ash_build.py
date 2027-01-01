"""4막 재료 묶기: px_ash.png/json (소품), 바닥 px_gnd_fort/ash/sigh/black/canyon/city/river/hearth (0 바탕 1 얼룩 2 숯가루 3 탄 땅 4 길 5 돌 6 유리·불씨 7 용암), 임무 물건 obj_*"""
import os
_B = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); _d = open(f"{_B}/tools/px_sand_build.py").read(); _w = open(f"{_B}/tools/px_wild_build.py").read(); _v = open(f"{_B}/tools/px_wet_build.py").read()
exec(_d[:_d.index("# 이름: (발자리")].replace("os.path.abspath(__file__)", "'%s/tools/x'" % _B)); exec(_d[_d.index("def unslab("):_d.index("R = {}")])
# 이름: (발자리 가로·세로 칸, 밑판 깎을 높이)
A1 = {"ashtree_a": ((1.2, 1.2), 0), "ashtree_b": ((1.3, 1.3), 5), "charpine": ((.8, .8), 6), "ashstump": ((.8, .8), 0), "ashbush": ((.8, .8), 0), "ashgrass": ((.3, .3), 0), "emberbush": ((.5, .5), 0), "ashrock_a": ((1.5, 1.3), 6), "ashrock_b": ((.9, .9), 0), "slagrock": ((1.1, 1.1), 0), "basalt_a": ((1.6, 1.6), 5), "basalt_b": ((1.1, 1.1), 0), "fumarole": ((1.0, 1.0), 0), "emberpit": ((1.1, 1.1), 0),
      "ashman_a": ((.6, .6), 0), "ashman_b": ((.8, .8), 0), "ashman_c": ((.8, .8), 0), "ashring": ((2.2, 1.8), 0), "ashline": ((4.6, .5), 0), "ashcart": ((1.5, 1.2), 0), "ashtent_a": ((2.1, 2.0), 0), "ashtent_b": ((1.7, 1.4), 0), "genbanner": ((.5, .5), 4), "sledge": ((.8, .6), 0), "bundles": ((1.2, .9), 0), "helmgrave": ((.6, .6), 0), "shieldwall": ((3.8, .5), 0),
      "glass_a": ((1.2, 1.2), 0), "glass_b": ((.7, .7), 0), "glasstree": ((1.2, 1.2), 0), "glasswave": ((1.8, 1.4), 0), "glassorb": ((.9, .7), 0), "glassman": ((1.0, 1.0), 0), "bonearch": ((4.8, .7), 0), "giantskull": ((1.5, 1.3), 0), "spine": ((2.6, .9), 0), "bonespike": ((.8, .8), 0),
      "burnhouse_a": ((2.4, 2.3), 0), "burnhouse_b": ((2.5, 2.4), 5), "burnhouse_c": ((1.9, 1.9), 0), "scalestatue": ((1.2, 1.2), 0), "pillory": ((1.1, 1.1), 0), "cagewagon": ((1.5, 1.3), 0), "dryfount": ((1.7, 1.7), 0), "ironlamp": ((.4, .4), 0), "accuseboard": ((2.0, .4), 8), "citywall": ((3.4, .8), 0), "warcata": ((1.6, 1.5), 0), "warrack": ((1.5, .4), 0), "wartent": ((2.9, 2.8), 6), "lavarock": ((1.1, 1.0), 0),
      "shard_a": ((1.6, 1.4), 0), "shard_b": ((1.5, 1.3), 0), "shard_c": ((1.1, 1.0), 0), "beacon_lit": ((1.1, 1.1), 0), "beacon_out": ((1.1, 1.1), 0),
      "townfire": ((2.4, 2.4), 0), "fortower": ((2.4, 2.4), 6), "barrack_a": ((3.2, 3.0), 10), "barrack_b": ((2.5, 2.4), 5), "fortstall": ((1.9, 1.8), 0), "helmforge": ((2.6, 2.5), 0), "ashwash": ((2.3, 2.2), 0), "glasskiln": ((2.1, 2.0), 0), "dicetable": ((1.2, 1.1), 0), "fortwell": ((1.4, 1.4), 0), "sandbags": ((1.5, 1.2), 0), "clothline": ((4.0, .4), 0), "sproutbox": ((1.0, 1.0), 0), "sickbed": ((1.8, 1.7), 0), "woodstack": ((1.0, .9), 0),
      "g_trench": ((2.9, 2.7), 0), "g_sighwell": ((2.1, 2.1), 0), "g_glasscave": ((2.4, 2.2), 0), "g_bonevault": ((2.1, 2.0), 0), "g_court": ((5.6, 2.0), 0), "g_bigforge": ((3.1, 3.0), 0), "g_lavacave": ((2.6, 2.4), 0), "g_barrack": ((3.0, 2.8), 12), "g_hearth": ((3.6, 3.4), 0)}
SHEAR = {"ashline", "shieldwall", "bonearch", "accuseboard", "citywall", "warrack", "clothline", "g_court"}; R = {}
def ashen(i, hard=True):                                  # 같이 나온 풀빛 → 잿빛 (유리·새싹은 빼고 씀)
    a = np.array(i).astype(float); r, g, b = a[..., 0], a[..., 1], a[..., 2]; m = (a[..., 3] > 0) & (g > r * 1.03) & (g > b * 1.12) | (a[..., 3] > 0) & (abs(r - g) < 22) & (g > b * 1.5) & (g < 130); v = (r * .3 + g * .5 + b * .2)[m]
    a[m, 0] = v * 1.12 + 14; a[m, 1] = v * 1.08 + 12; a[m, 2] = v * 1.06 + 12; return Image.fromarray(a.clip(0, 255).astype("uint8"))
for n, (ft, c) in A1.items():
    s = n + "2" if os.path.exists(f"{B}/pixellab/out/l1_{n}2/image.png") else n; i = png("l1_" + s); a = np.array(i); a[..., 3] = np.where(a[..., 3] > 110, 255, 0); i = Image.fromarray(a); i = i.crop(i.getbbox()); FT[n] = ft
    if n == "beacon_out" and s == n: i = Image.new("RGBA", (60, 90), (90, 90, 90, 255))
    if c: i = unslab(i, c, 46)
    if not n.startswith(("glass", "g_glass", "sprout", "shard", "g_hearth")): i = ashen(i)
    if n == "glasswave":                                  # 밑동의 풀빛 테두리 → 잿빛 유리 가루
        a = np.array(i).astype(float); r, g, b = a[..., 0], a[..., 1], a[..., 2]; m = (a[..., 3] > 0) & (g > b * 1.5) & (r > b * 1.15); v = (r * .3 + g * .5 + b * .2)[m]; a[m, 0] = v * .62; a[m, 1] = v * .72; a[m, 2] = v * .68; i = Image.fromarray(a.clip(0, 255).astype("uint8"))
    if n == "shard_a":                                    # 나무 수레바퀴처럼 보임 → 그을린 청동, 빛나는 금만 남김
        a = np.array(i).astype(float); r, g, b = a[..., 0], a[..., 1], a[..., 2]; m = (a[..., 3] > 0) & ~((r > 205) & (g < r * .72)); v = (r * .4 + g * .45 + b * .15)[m]; a[m, 0] = v * .86; a[m, 1] = v * .80; a[m, 2] = v * .62; i = Image.fromarray(a.clip(0, 255).astype("uint8"))
    R[n] = i
if os.environ.get("LOOK"):
    x = y = hh = 0; o = Image.new("RGB", (1900, 1100), (128, 122, 118))
    for n, i in R.items():
        if x + i.width > 1890: x = 0; y += hh + 4; hh = 0
        o.paste(i, (x, y), i); x += i.width + 8; hh = max(hh, i.height)
    o.save(os.environ["LOOK"]); raise SystemExit
exec(_d[_d.index("items = []; LOWS"):_d.index("WARM = ")])
DUST = (1.02, 1, .98); NOBOX = {"ashtree_a", "ashtree_b", "charpine", "ashstump", "ashbush", "ashgrass", "emberbush", "ashrock_a", "ashrock_b", "slagrock", "basalt_a", "basalt_b", "fumarole", "ashman_a", "ashman_b", "ashman_c", "genbanner", "helmgrave", "glass_a", "glass_b", "glasstree", "glassorb", "bonespike", "scalestatue", "ironlamp", "lavarock", "shard_a", "shard_c", "giantskull"}
M_ = {"charpine": (.5, .18), "ashrock_a": (.84, .5), "ashman_a": (1.12, .3), "ashman_b": (1.12, .3), "ashman_c": (1.12, .3), "ashring": (.84, .4), "ashline": (1.1, .3), "glasstree": (.8, .8), "glass_a": (.86, .9), "g_court": (.84, .5), "fortower": (.8, .7), "barrack_a": (.82, .75), "barrack_b": (.84, .7), "citywall": (.95, .8), "bonearch": (.9, .6), "giantskull": (.86, .7), "sproutbox": (1, 1), "townfire": (1, 1), "g_hearth": (1, 1), "shard_a": (1, 1), "emberpit": (1, 1), "wartent": (.86, .8), "ashtent_a": (.84, .6)}
for n, i in R.items():
    if n in ("beacon_lit", "beacon_out"): continue
    m, s = M_.get(n, (.9, .84)); i = tone(i, m, s, DUST); i = shear(i) if n in SHEAR else i
    add(n, i, n not in ("emberpit", "sandbags"), n not in NOBOX)
def alpha(n): a = np.array(png(n)); a[..., 3] = np.where(a[..., 3] > 110, 255, 0); i = Image.fromarray(a); return i.crop(i.getbbox())
i = tone(alpha("l1_fortwall"), .98, .8, DUST); w_ = i.width; mid = i.crop((int(w_ * .22), 0, int(w_ * .78), i.height)); st_ = Image.new("RGBA", (126, i.height))      # 양끝 기둥을 빼고 이어 붙여 틈이 없게
for k in range(3): st_.paste(mid.crop((0, 0, 42, i.height)) if mid.width >= 42 else mid.resize((42, i.height), 0), (k * 42, 0))
slices("pw", st_, (42, 42, 42), .6)
g = np.array(alpha("l1_fortgate")); GH, GW = g.shape[:2]; cx = GW // 2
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
exec(_s[_s.index("W0 = 2048"):_s.index("# ---- 바닥")].replace("px_props", "px_ash"))
# 임무 물건
SL = json.load(open(OUTD + "slots.json"))
def obj(k, i): i.save(OUTD + f"obj_{k}.png"); SL["obj_" + k] = {"kind": "prop", "size": list(i.size), "frames": 1, "native": 1}
def douse(i):                                            # 꺼진 봉화: 켜진 그림에서 불꽃만 걷고 식은 재를 담음 (따로 뽑으면 자꾸 불이 붙어 나옴)
    a = np.array(i).astype(float); h, w = a.shape[:2]; warm = (a[..., 3] > 0) & (a[..., 0] > a[..., 2] + 45); T = 35; a[:T, :, 3] = 0
    l = a[..., :3].max(-1); v = np.clip(l * .42, 30, 92); a[warm & (np.arange(h)[:, None] >= T), :3] = np.stack([v, v * .97, v * .98], -1)[warm & (np.arange(h)[:, None] >= T)]
    for x in range(19, 49):                               # 수북한 재
        t = int(37 - 4.5 * (1 - ((x - 33.5) / 15) ** 2) ** .5)
        a[t - 1, x] = (0, 0, 0, 255)
        for y in range(t, 42 if 25 < x < 42 else 40): g = 118 - (y - t) * 7 + (x * 7 + y * 13) % 3 * 8; a[y, x] = (g, g * .97, g * .95, 255)
    return Image.fromarray(a.clip(0, 255).astype("uint8"))
obj("beacon", R["beacon_lit"]); obj("beacon_used", douse(R["beacon_lit"])); obj("ovennote", tone(R["bundles"], .9, .8))
for k, s in (("seedjar", "seedjar"), ("teardrop", "glasstears"), ("coldanvil", "coldanvil")):
    a = alpha("l2_" + s); obj(k, a if k == "teardrop" else a if k == "seedjar" else ashen(a))
json.dump(SL, open(OUTD + "slots.json", "w"), ensure_ascii=False, indent=1)
# 바닥
_g = _s[_s.index("# ---- 바닥"):_s.index("ground(G, \"px_ground.png\")")]; exec(_g[:_g.index("G = [")]); exec(_g[_g.index("N = 16;"):])
exec(_w[_w.index("def level(ts)"):_w.index('for q in ("burn", "fire")')])
TA, TB, TC = [sorted(glob.glob(f"{B}/pixellab/out/{q}/*.png"), key=lambda s: int(s.split("tile_")[-1][:-4])) for q in ("l1_tiles_a", "l1_tiles_b", "l2_tiles_a")]
def E(F, k, m=1., s=1., t=(1, 1, 1), c=1.): return soft(adj(even(crop26(Image.open(F[k]).convert("RGBA"))), m, s, t), c)
T = lambda F, ks, s=.6, c=.6, t=(1, 1, 1): [E(F, k, 1, s, t, c) for k in ks]
exec(_v[_v.index("def lum("):_v.index("for k, G_ in SET.items()")])
ash = T(TA, (0, 1, 2), .5, .45, (1.02, 1, .98)); coal = T(TA, (3, 4, 5), .5, .6); brn = T(TA, (6, 7, 8), .6, .7); pth = T(TA, (0, 1, 2), .6, .3, (1.05, 1, .92)); bon = T(TA, (11, 12), .6, .6); lav = T(TA, (14, 14, 14), 1.1, .62); gls = T(TB, (2, 2, 1), .6, .4); slb = T(TB, (3, 4, 5), .45, .6); bas = T(TB, (6, 7, 8), .6, .7); crs = T(TB, (9, 10, 11), .6, .7); cob = T(TB, (12, 13), .5, .7)
SET = {"fort": ([ash, coal, coal, brn, pth, cob, coal, lav], (86, 72, 54, 56, 108, 88, 60, 96)), "ash": ([ash, coal, coal, brn, pth, slb, lav, lav], (90, 76, 50, 58, 122, 78, 74, 110)), "sigh": ([coal, ash, brn, brn, pth, slb, lav, lav], (72, 92, 44, 50, 100, 74, 70, 110)),
       "black": ([coal, ash, gls, brn, pth, slb, gls, lav], (66, 88, 36, 48, 104, 74, 54, 110)), "canyon": ([bon, ash, brn, brn, pth, slb, lav, lav], (78, 100, 46, 56, 112, 76, 70, 110)), "city": ([slb, coal, coal, brn, cob, slb, lav, lav], (70, 62, 42, 48, 92, 88, 72, 110)),
       "river": ([crs, coal, bas, brn, pth, slb, lav, lav], (50, 62, 34, 44, 92, 74, 84, 116)), "hearth": ([bas, ash, crs, brn, slb, slb, lav, lav], (56, 86, 36, 46, 92, 86, 86, 116))}
for k, (G_, L_) in SET.items():
    G_ = [lum(level(t) if n != 7 else t, L_[n]) for n, t in enumerate(G_)]; unseam(ground(G_, f"px_gnd_{k}.png"), (0, 1, 2, 3)).save(OUTD + f"px_gnd_{k}.png")
LG = {"glassground": ([gls, coal, gls, brn, pth, bon, gls, gls], (46, 52, 64, 46, 70, 56, 26, 70)), "lavaground": ([crs, brn, bas, brn, coal, bon, crs, lav], (48, 44, 40, 52, 66, 54, 26, 104))}
for k, (G_, L_) in LG.items(): unseam(ground([lum(level(t) if n != 7 or k[0] == "g" else t, L_[n]) for n, t in enumerate(G_)], f"px_{k}.png"), (0, 1, 2, 3, 5)).save(OUTD + f"px_{k}.png")
