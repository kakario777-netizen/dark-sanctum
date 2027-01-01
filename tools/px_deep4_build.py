"""4막 던전 재료 묶기: px_deep4.png/json (소품 + 다섯 가지 벽), 바닥 px_hg_trench/well/bone/court/ember/forge. 굴에 쓸 것은 pixellab/pick/ash_*.png 로 내보냄(px_cave_build.py 가 실음)"""
import os
_B = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); _p = open(f"{_B}/tools/px_deep_build.py").read()
exec(_p[:_p.index("H2 = {")].replace("os.path.abspath(__file__)", "'%s/tools/x'" % _B)); _k = open(f"{_B}/tools/px_king_build.py").read(); _ab = open(f"{_B}/tools/px_ash_build.py").read()
exec(_ab[_ab.index("def ashen("):_ab.index("for n, (ft, c) in A1.items()")])
H5 = {"stairup": (2.8, 1.8), "stairdown": (1.6, 1.5), "pillar": (.95, .95), "pillarb": (.95, .95), "bunks": (1.5, 1.1), "maptable": (1.4, 1.1), "supplyshelf": (2.5, .5), "trenchprop": (3.6, .5), "barrow": (1.1, .9), "winch": (1.5, 1.2), "sighface": (2.0, .5), "bucketpile": (1.3, 1.2), "chainbound": (.9, .9), "coldpool": (1.1, 1.0), "medals": (1.3, 1.1),
      "boneshelf": (2.9, .5), "bonecol": (1.1, 1.1), "bonethrone": (1.3, 1.2), "marrowvat": (1.1, 1.1), "tuskrack": (2.6, .5), "judgebench": (1.8, 1.6), "dock": (1.0, 1.0), "jurybench": (1.5, .8), "paperhill": (1.8, 1.6), "fileshelf": (1.9, .5), "bigscale": (2.0, .8), "brandfire": (.9, .9), "foundry": (2.3, 2.2), "crucible": (2.2, .8), "helmpile": (1.2, 1.1), "ironingots": (.9, .8),
      "glasspillar": (1.0, 1.0), "glassbloom": (1.0, 1.0), "glasstears": (1.2, 1.1), "lavapool": (1.4, 1.3), "lavacol": (1.1, 1.1), "firecyst": (.9, .9), "charskel": (1.2, .8), "blanketpile": (1.7, 1.6), "blanketman": (.8, .8), "blanketrow": (1.9, 1.3), "emberlamp": (.5, .5), "bronzewall": (3.6, .5), "hearthseat": (2.2, 2.0), "campbed": (1.3, 1.1), "cinderheap": (1.6, 1.4)}
CAVE = {"glasspillar", "glassbloom", "glasstears", "lavapool", "lavacol", "firecyst", "charskel"}
SHEAR = {"supplyshelf", "trenchprop", "sighface", "boneshelf", "tuskrack", "fileshelf", "bronzewall"}; NOSH = {"stairup", "stairdown", "lavapool", "charskel", "sighface"}; S2 = {}
def red(i, ang=None): return i
for n, (a, b) in H5.items():
    s = n + "2" if os.path.exists(f"{B}/pixellab/out/l2_{n}2/image.png") else n; i = fr(png("l2_" + s)); FT[n] = (a, b)
    if min(a, b) > 1 and n not in ("bonecol", "chainbound", "glasspillar", "lavacol", "pillar"): BOX.add(n)
    if not n.startswith("glass") and n not in ("bronzewall", "hearthseat"): i = ashen(i)
    i = tone(i, {"blanketpile": .78, "boneshelf": .84, "paperhill": .8, "stairup": .95, "blanketrow": 1.1, "blanketman": 1.05}.get(n, .9), {"blanketpile": .6, "bigscale": .8}.get(n, .85)); S2[n] = shear(i) if n in SHEAR else i
if os.environ.get("LOOK"):
    x = y = hh = 0; o = Image.new("RGB", (1500, 700), (84, 80, 74))
    for n, i in S2.items():
        if x + i.width > 1490: x = 0; y += hh + 4; hh = 0
        o.paste(i, (x, y), i); x += i.width + 8; hh = max(hh, i.height)
    o.save(os.environ["LOOK"]); raise SystemExit
json.dump({n: list(H5[n]) for n in CAVE}, open(f"{B}/pixellab/pick/ash.json", "w"))
for n in H5:
    if n in CAVE: S2[n].save(f"{B}/pixellab/pick/ash_{n}.png")
    if n not in ("glasspillar", "glassbloom", "glasstears", "firecyst"): add(n, S2[n])
exec(_k[_k.index("def take("):_k.index('take("px_deep"')])
take("px_ash", "warrack genbanner sandbags helmgrave ironlamp pillory ashman_a ashman_c bundles shieldwall", 1.0)
take("px_deep", "brazier candles shackled chains bodies crate barrel sacks coffin skeleton skulls bones corpse swords shields cage bricks ritual bonepile ribs")
take("px_hall", "sconce books", .95)
for n in ("torch",): items.append((n, Image.open(P + n + "_anim.png").convert("RGBA"), bake(n), 8))
_f = _h[_h.index("WH = 104"):_h.index("exec(_s[_s.index(\"W0 = 2048\")")].replace("h1_face_", "l2_face_"); _o = png
def png(n): i = _o(n + ("2" if os.path.exists(f"{B}/pixellab/out/{n}2/image.png") else "")); return tone(i, 1.0, {"trench": .8, "well": .7, "bone": .6, "court": .7, "ember": .95}[n[8:]]) if n.startswith("l2_face_") else i
_f = _f.replace(_f[_f.index("for th, (y0, m) in {") + 19:_f.index("}.items():") + 1], '{"trench": (12, 1.1), "well": (14, .9), "bone": (12, .62), "court": (4, 1.05), "ember": (12, 1.25)}'); exec(_f)
exec(_s[_s.index("W0 = 2048"):_s.index("# ---- 바닥")].replace("px_props", "px_deep4"))
_g = _s[_s.index("# ---- 바닥"):_s.index("ground(G, \"px_ground.png\")")]; exec(_g[:_g.index("G = [")]); exec(_g[_g.index("N = 16;"):])
srt = lambda q: sorted(glob.glob(f"{B}/pixellab/out/{q}/*.png"), key=lambda s: int(s.split("tile_")[-1][:-4])); TC, TA, TB, HA, HB = srt("l2_tiles_a"), srt("l1_tiles_a"), srt("l1_tiles_b"), srt("h2_tiles_a"), srt("h2_tiles_b")
exec(_h[_h.index("def E(T, k"):_h.index("sl = lambda")])
_w = open(f"{B}/tools/px_wet_build.py").read(); exec(_w[_w.index("def lum("):_w.index("for k, G_ in SET.items()")])
Q = lambda F, ks, s=.6, c=.7, t=(1, 1, 1): [E(F, k, 1, s, t, c) for k in ks]
drt = Q(TC, (0, 1, 2), .5, .7); cob = Q(TC, (3, 4, 5), .45, .7); bon = Q(TC, (6, 7, 8), .6, .5); wod = Q(TC, (9, 10, 11), .6, .7); emb = Q(TC, (12, 13), 1.0, .9); red_ = Q(TC, (14, 15), .7, .5); ash = Q(TA, (0, 1, 2), .4, .4); coal = Q(TA, (3, 4, 5), .5, .6); brn = Q(TA, (6, 7, 8), .6, .7); slb = Q(TB, (3, 4, 5), .45, .6); bas = Q(TB, (6, 7, 8), .6, .7); wat = Q(HA, (9, 9), .5, .4, (.85, 1, 1.25)); bld = Q(HB, (12, 14, 15), .85, .7); lav = Q(TA, (13, 14, 15), 1.1, 1.0)
SET = {"trench": ([drt, brn, coal, drt, ash, bld, drt, wat], (62, 46, 48, 54, 78, 46, 92, 44)), "well": ([cob, slb, coal, brn, slb, bld, cob, wat], (56, 46, 44, 44, 64, 44, 92, 48)), "bone": ([bon, brn, drt, drt, ash, bld, bon, wat], (62, 48, 50, 54, 76, 48, 96, 44)),
       "court": ([wod, slb, coal, brn, red_, bld, slb, wat], (54, 52, 42, 44, 42, 42, 84, 40)), "ember": ([emb, coal, bas, brn, red_, lav, bas, lav], (50, 48, 38, 46, 44, 84, 74, 104)), "forge": ([slb, coal, bas, brn, slb, lav, bas, lav], (56, 44, 40, 46, 66, 80, 74, 104))}
for k, (G_, L_) in SET.items(): unseam(ground([lum(level(t) if t is not lav else t, v) for t, v in zip(G_, L_)], f"px_hg_{k}.png"), (1, 2, 3, 5)).save(OUTD + f"px_hg_{k}.png")
