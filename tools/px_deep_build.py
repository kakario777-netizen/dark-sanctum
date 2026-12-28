"""2막 벽돌 던전 재료 묶기: px_deep.png/json (소품 + 다섯 가지 벽), px_hg_sewer/tomb/lost/road/scale.png (바닥 8종: 0 바탕 1 갈라짐 2 얼룩 3 흙 4 양탄자·모래 5 핏자국 6 벽 위 7 물) + 애벌레 굴 바닥 px_wground"""
import os
_B = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); _h = open(f"{_B}/tools/px_hall_build.py").read(); _d = open(f"{_B}/tools/px_sand_build.py").read()
exec(_h[:_h.index("for n in list(H1) +")].replace("os.path.abspath(__file__)", "'%s/tools/x'" % _B))
from collections import deque
exec(_d[_d.index("def unslab("):_d.index("R = {}")])
H2 = {"stairup": (2.8, 1.8, 0), "stairdown": (2.7, 2.7, 0), "pillar": (.95, .95, 0), "pillarb": (.95, .95, 8), "sandpile": (1.4, 1.1, 0), "oillamp": (.5, .5, 0), "drain": (1.9, 1.6, 0), "wraprack": (3.0, .5, 0), "wraptable": (1.8, 1.0, 0), "saltvat": (1.4, 1.3, 9), "jarshelf": (2.4, .7, 0), "bandages": (.6, .5, 4), "sluice": (1.5, 1.2, 9),
      "stonecof": (2.0, 1.2, 0), "stonecofb": (1.8, 1.1, 0), "guardian": (1.1, 1.1, 0), "offering": (1.3, .9, 0), "urns": (1.1, 1.0, 9), "ringtable": (2.6, 2.4, 0), "stonebench": (1.6, .7, 0), "tablet": (1.2, .7, 0), "meltpot": (2.2, 2.0, 0), "colfall": (1.2, .8, 0), "milestone": (.6, .6, 9), "beams": (2.8, 1.2, 0), "sandfall": (1.4, 1.3, 0), "oldcart": (1.8, 1.2, 9),
      "snakealtar": (2.0, 1.8, 0), "shedskin": (2.6, 2.2, 11), "skinrack": (2.8, .5, 0), "snakeeggs": (1.8, 1.3, 0), "incense": (.8, .8, 0), "snakethrone": (2.2, 2.0, 0), "snakejar": (.9, .9, 9), "slimepod": (1.3, 1.2, 10), "eggwall": (2.6, 2.4, 14), "husk": (1.8, 1.5, 0), "slimecol": (1.2, 1.2, 0), "slimecorpse": (1.5, 1.2, 9), "birthnest": (3.0, 2.8, 0)}
SHEAR = {"wraprack", "jarshelf", "skinrack"}; NOSH = {"stairup", "stairdown", "jarshelf", "bandages"}
WORM = {"slimepod", "eggwall", "husk", "slimecol", "slimecorpse", "birthnest"}                        # 굴 묶음(px_cave)으로 감
S2 = {}
for n, (a, b, c) in H2.items():
    s = n + "2" if os.path.exists(f"{B}/pixellab/out/h2_{n}2") else n; i = fr(png("h2_" + s)); FT[n] = (a, b); BOX.add(n) if min(a, b) > 1 and n not in ("guardian", "sandpile", "sandfall", "husk", "tablet") else BOX.discard(n)
    if c:
        i = unslab(i, c, 60 if n != "bandages" else 14); q = np.array(i); r_, g_, b_ = [q[..., k].astype(int) for k in range(3)]; yy = np.arange(q.shape[0])[:, None]
        q[(g_ > r_ + 12) & (g_ > b_ + 20) & (yy > q.shape[0] * (.6 if n != "bandages" else 0))] = 0; i = fr(Image.fromarray(q))          # 같이 나온 풀
    i = tone(i, .6 if n == "tablet" else .84 if n not in ("wraprack", "skinrack", "slimepod", "saltvat") else .74, .78); S2[n] = shear(i) if n in SHEAR else i
if os.environ.get("LOOK"):
    x = y = hh = 0; o = Image.new("RGB", (1500, 620), (110, 92, 72))
    for n, i in S2.items():
        if x + i.width > 1490: x = 0; y += hh + 4; hh = 0
        o.paste(i, (x, y), i); x += i.width + 8; hh = max(hh, i.height)
    o.save(os.environ["LOOK"]); raise SystemExit
for n in H2:
    if n in WORM: S2[n].save(f"{B}/pixellab/pick/worm_{n}.png")
    else: add(n, S2[n])
SJ = json.load(open(OUTD + "px_sand.json")); SA = Image.open(OUTD + "px_sand.png").convert("RGBA")
for n in "snakepole snakestat jars amphora rugs wrapped camelbones caravan statue pillar_a eggs bonepile ribs boat reedbed crate barrel sacks lantern altar".split():      # 사막 묶음에서 그대로
    e = SJ[n]; r = e["r"]; FT[n] = tuple(e["f"]); add(n, tone(SA.crop((r[0], r[1], r[0] + r[2], r[1] + r[3])), .92, .9))
for n in ("sarco", "open", "grave_d"): add(n, tone(fr(png("w1_" + n)), .9, .7, (1.14, 1, .78)))
for n in ("brazier", "candles", "shackled"): add(n, solid(png("c1_" + n)))
for n in ("ritual",): add(n, solid(png("c1_" + n)))
for n in ("bricks",): FT[n] = (1.2, 1.1); add(n, tone(fr(png("h1_" + n)), .9, .7, (1.18, 1, .76)))
for n in ("sconce", "chains", "bodies", "stretcher"): add(n, tone(fr(png("h1_" + n)), .88, .8))
for n in "coffin skeleton skulls bones corpse swords shields banner urn cage crow deadbush".split(): add(n, L(n))
for n in ("campfire", "torch"): items.append((n, Image.open(P + n + "_anim.png").convert("RGBA"), bake(n), 8))
FACE_T = {"sewer": .5, "tomb": .8, "lost": .8, "road": .75, "scale": .8}
def png(n, _o=png):                                         # 벽 무늬 색 가라앉히기
    i = _o(n); return tone(i, 1.0, FACE_T[n[8:]], (1.08, 1, .92) if n == "h2_face_sewer" else (1, 1, 1)) if n.startswith("h2_face_") else i
_f = _h[_h.index("WH = 104"):_h.index("exec(_s[_s.index(\"W0 = 2048\")")].replace("h1_face_", "h2_face_")
_f = _f.replace(_f[_f.index("for th, (y0, m) in {") + 19:_f.index("}.items():") + 1], '{"sewer": (20, 1.45), "tomb": (20, .84), "lost": (8, .86), "road": (20, .86), "scale": (14, 1.2)}'); exec(_f)
exec(_s[_s.index("W0 = 2048"):_s.index("# ---- 바닥")].replace("px_props", "px_deep"))
_g = _s[_s.index("# ---- 바닥"):_s.index("ground(G, \"px_ground.png\")")]; exec(_g[:_g.index("G = [")]); exec(_g[_g.index("N = 16;"):])
TA, TB = [sorted(glob.glob(f"{B}/pixellab/out/h2_tiles_{q}/*.png"), key=lambda s: int(s.split("tile_")[-1][:-4])) for q in "ab"]
exec(_h[_h.index("def E(T, k"):_h.index("sl = lambda")])
W_ = (1, .97, .9); slab = lambda m, s=.5, t=W_: [E(TA, k, m, s, t, .8) for k in (0, 1)]; crk = lambda m, s=.5, t=W_: [E(TA, k, m, s, t, .7) for k in (2, 3, 4, 5)]; wet = lambda m, s=.6, t=(.95, 1, .95): [E(TA, k, m, s, t, .8) for k in (6, 7, 8)]
scl = lambda m, s=.6: [E(TA, k, m, s, (.98, 1, .95), .9) for k in (10, 11)]; snd = lambda m, s=.5: [E(TA, 12, m, s, W_, .5), E(TA, 13, m, s, W_, .5)]; mos = lambda m, s=.6: [E(TB, k, m, s, W_, .7) for k in (0, 1, 2, 3)]
drt = lambda m, s=.5: [E(TB, k, m, s, (1.1, 1, .85), .8) for k in (4, 5)]; org = lambda m, s=.7: [E(TB, k, m, s, (1, 1, .95), .8) for k in (6, 7)]; slm = lambda m, s=.7: [E(TB, k, m, s, (1, 1, 1), .5) for k in (8, 9)]; grn = lambda m: [E(TB, 10, m, .7, (1, 1, .95), .5)]; bld = lambda m: [E(TB, k, m, .8, W_, .8) for k in (12, 14, 15)]
wat = lambda m: [E(TA, 9, m, .8, (.95, 1, .9), .4)]
SET = {"sewer": [slab(.44, .34, (.94, 1, .92)), wet(.74), wet(.52), drt(.8), crk(.42, .35, (.95, 1, .92)), bld(.62), slab(.8, .4, (.9, 1, .92)), wat(1.1)],
       "tomb": [slab(.52), crk(.50), snd(.52), drt(.95), snd(.62), bld(.68), slab(.85), wat(.8)],
       "lost": [mos(.58), crk(.50), slab(.46), drt(.95), slab(.62), bld(.68), slab(.85), wat(.8)],
       "road": [drt(1.05), snd(.52), crk(.42), drt(.72), snd(.62), bld(.6), slab(.7), wat(.8)],
       "scale": [scl(.72), wet(.5, .4), scl(.5), drt(.8), grn(.7), bld(.62), scl(1.05), wat(1.0)]}
for k, G_ in SET.items(): unseam(ground([level(t) for t in G_], f"px_hg_{k}.png"), (1, 2, 3, 5)).save(OUTD + f"px_hg_{k}.png")
WG = [org(.74), drt(.95), org(.5), org(.42), snd(.44), slm(.62), org(.3), slm(.8)]
unseam(ground([level(t) for t in WG], "px_wground.png"), (0, 1, 2, 3, 5)).save(OUTD + "px_wground.png")
