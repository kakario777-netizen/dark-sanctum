"""3막 던전 재료 묶기: px_dim.png/json (소품 + 네 가지 벽), 바닥 px_hg_doll/drain/temple/faith, 굴 바닥 px_webground/px_bogground, 임무 물건 obj_*. 굴에 쓸 것은 pixellab/pick/dim_*.png 로 내보냄(px_cave_build.py 가 실음)"""
import os
_B = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); _p = open(f"{_B}/tools/px_deep_build.py").read()
exec(_p[:_p.index("H2 = {")].replace("os.path.abspath(__file__)", "'%s/tools/x'" % _B)); _k = open(f"{_B}/tools/px_king_build.py").read()
H4 = {"stairup": (2.8, 1.8, 0), "pillar": (.95, .95, 0), "pillarb": (.95, .95, 0), "puddrip": (.8, .8, 5), "webwall": (2.8, .5, 0), "hangcoc": (2.2, .8, 14), "eggpile": (1.7, 1.4, 10), "webpillar": (1.2, 1.2, 0), "webchest": (1.0, 1.0, 9), "motherweb": (3.0, 2.8, 0),
      "mudpit": (2.2, 2.0, 0), "rootcol": (1.2, 1.2, 0), "sunkbody": (1.1, 1.0, 10), "glowshroom": (.9, .9, 10), "mudjars": (1.2, 1.0, 9), "bogidol": (1.7, 1.5, 0), "dollbed": (1.8, 1.2, 0), "maskrack": (2.8, .5, 7), "spit": (1.0, .9, 9), "skullpole": (.5, .5, 6), "minicage": (1.3, 1.2, 0), "drums": (1.6, 1.0, 0), "dollthrone": (1.7, 1.7, 0),
      "cgate": (2.2, 1.6, 0), "boatwreck": (1.8, 1.0, 0), "lever": (1.0, 1.0, 0), "anchorpile": (1.4, 1.1, 0), "fishbones": (1.4, 1.1, 8), "bell": (1.6, 1.5, 0), "incensetbl": (2.0, 1.1, 0), "eyestatue": (1.4, 1.2, 0), "prayermats": (1.8, 1.4, 0), "clothheap": (.8, .7, 7), "offerrack": (1.6, .6, 0), "relicbox": (1.1, 1.1, 0),
      "kneelers": (2.6, 1.0, 0), "bloodbasin": (1.6, 1.5, 0), "mouthwall": (2.4, .5, 0), "goldlamp": (.6, .6, 0), "eyeurn": (.8, .8, 0), "pulpit": (2.0, 1.8, 0), "priestseat": (2.6, 2.5, 0), "hangcloth": (3.6, .5, 0), "relicstand": (.8, .8, 0), "sotdae": (.9, .9, 0), "flutebox": (.8, .8, 9), "bellframe": (2.4, .9, 0)}
CAVE = {"webwall", "hangcoc", "eggpile", "webpillar", "webchest", "motherweb", "mudpit", "rootcol", "sunkbody", "glowshroom", "mudjars", "bogidol", "puddrip"}; OBJ = {"relicstand": "bellbit", "sotdae": "sotdae", "flutebox": "flutebox", "bellframe": "bellframe"}
SHEAR = {"webwall", "maskrack", "mouthwall", "hangcloth"}; NOSH = {"stairup", "webwall", "mouthwall", "hangcloth", "prayermats", "clothheap", "mudpit"}; S2 = {}
for n, (a, b, c) in H4.items():
    s = n + "2" if n != "bellframe" and os.path.exists(f"{B}/pixellab/out/k1_{n}2") else n; i = fr(png("k1_" + s)); FT[n] = (a, b)
    if min(a, b) > 1 and n not in ("rootcol", "webpillar", "eyestatue"): BOX.add(n)
    if c:
        i = unslab(i, c, 60); q = np.array(i); r_, g_, b_ = [q[..., k].astype(int) for k in range(3)]; yy = np.arange(q.shape[0])[:, None]
        if n not in ("glowshroom",): q[(g_ > r_ + 12) & (g_ > b_ + 20) & (yy > q.shape[0] * .6)] = 0
        lb, k_ = ndimage.label(q[..., 3] > 0, np.ones((3, 3))); z = np.bincount(lb.ravel()); z[0] = 0; q[np.isin(lb, np.where(z < 24)[0])] = 0; i = fr(Image.fromarray(q))
    if n == "stairup": q = np.array(i); r_, g_, b_ = [q[..., k].astype(int) for k in range(3)]; m_ = (b_ > 150) & (g_ > 150); q[m_, :3] = (q[m_, :3] * .8).astype("uint8"); i = Image.fromarray(q)
    i = tone(i, {"stairup": 1.0, "eggpile": .72, "webpillar": .8, "webchest": .8, "maskrack": .8, "hangcloth": 1.0, "motherweb": .78, "cgate": .7}.get(n, .86), {"cgate": .4, "stairup": .35, "bogidol": .7}.get(n, .82)); S2[n] = shear(i) if n in SHEAR else i
if os.environ.get("LOOK"):
    x = y = hh = 0; o = Image.new("RGB", (1500, 700), (84, 80, 74))
    for n, i in S2.items():
        if x + i.width > 1490: x = 0; y += hh + 4; hh = 0
        o.paste(i, (x, y), i); x += i.width + 8; hh = max(hh, i.height)
    o.save(os.environ["LOOK"]); raise SystemExit
SL = json.load(open(OUTD + "slots.json"))
for n, k in OBJ.items(): S2[n].save(OUTD + f"obj_{k}.png"); SL["obj_" + k] = {"kind": "prop", "size": list(S2[n].size), "frames": 1, "native": 1}
if os.path.exists(f"{B}/pixellab/out/k1_bellframe2"): i = tone(fr(png("k1_bellframe2")), .9, .85); i.save(OUTD + "obj_bellframe_used.png"); SL["obj_bellframe_used"] = {"kind": "prop", "size": list(i.size), "frames": 1, "native": 1}
json.dump(SL, open(OUTD + "slots.json", "w"), ensure_ascii=False, indent=1)
json.dump({n: list(H4[n][:2]) for n in CAVE}, open(f"{B}/pixellab/pick/dim.json", "w"))
for n in H4:
    if n in CAVE: S2[n].save(f"{B}/pixellab/pick/dim_{n}.png")
    if n not in OBJ and n not in ("webwall", "hangcoc", "eggpile", "webpillar", "motherweb", "mudpit", "webchest"): add(n, S2[n])
add("fpillar", tone(S2["pillar"], .8, .15, (1.12, 1, 1))); add("fpillarb", tone(S2["pillarb"], .8, .15, (1.12, 1, 1)))
exec(_k[_k.index("def take("):_k.index('take("px_deep"')])
take("px_deep", "stairdown oillamp urns stonecof stonecofb offering brazier candles shackled chains bodies crate barrel sacks coffin skeleton skulls bones corpse swords shields cage bricks jars ritual colfall drain sluice boat")
take("px_wet", "tikipole dollhut dollpot dollspikes pray offerbowl blindbanner stonehead lampost jfern jroots mossrock_b bonepile ribs", 1.0)
take("px_hall", "sconce", .9)
for n in ("torch",): items.append((n, Image.open(P + n + "_anim.png").convert("RGBA"), bake(n), 8))
_f = _h[_h.index("WH = 104"):_h.index("exec(_s[_s.index(\"W0 = 2048\")")].replace("h1_face_", "k1_face_"); _o = png
def png(n): i = _o(n); return tone(i, 1.0, {"doll": .8, "drain": .7, "temple": .6, "faith": .85}[n[8:]]) if n.startswith("k1_face_") else i
_f = _f.replace(_f[_f.index("for th, (y0, m) in {") + 19:_f.index("}.items():") + 1], '{"doll": (12, 1.3), "drain": (14, .85), "temple": (20, .92), "faith": (2, 1.5)}'); exec(_f)
exec(_s[_s.index("W0 = 2048"):_s.index("# ---- 바닥")].replace("px_props", "px_dim"))
_g = _s[_s.index("# ---- 바닥"):_s.index("ground(G, \"px_ground.png\")")]; exec(_g[:_g.index("G = [")]); exec(_g[_g.index("N = 16;"):])
srt = lambda q: sorted(glob.glob(f"{B}/pixellab/out/{q}/*.png"), key=lambda s: int(s.split("tile_")[-1][:-4])); TK, TA, TB, TJ = srt("k1_tiles_a"), srt("h2_tiles_a"), srt("h2_tiles_b"), srt("j1_tiles_a")
exec(_h[_h.index("def E(T, k"):_h.index("sl = lambda")])
_w = open(f"{B}/tools/px_wet_build.py").read(); exec(_w[_w.index("def lum("):_w.index("for k, G_ in SET.items()")])
KK = lambda ks, s=.6, c=.7, t=(1, 1, 1): [E(TK, k, 1, s, t, c) for k in ks]; AA = lambda ks, s=.5, c=.6, t=(1, 1, 1): [E(TA, k, 1, s, t, c) for k in ks]; BB = lambda ks, s=.7, c=.7: [E(TB, k, 1, s, (1, 1, 1), c) for k in ks]; JJ = lambda ks, s=.6, c=.6: [E(TJ, k, 1, s, (.98, 1, .96), c) for k in ks]
blk = KK((0, 1, 12), .5, .55); red = KK((2, 3, 13), .8, .45); tmp = KK((4, 5, 14), .6, .6); ear = KK((6, 7, 15), .6, .7); blu = KK((8, 9), .5, .8); web = KK((10, 11), .5, .8); crk = AA((2, 3, 4, 5), .35, .6, (.94, 1, .98)); bld = BB((12, 14, 15), .85, .7); wat = AA((9, 9), .8, .4); wet_ = AA((6, 7, 8)); mud = JJ((10, 11)); mos = JJ((3, 4, 5)); swp = JJ((14, 14), .7, .4)
SET = {"hg_doll": ([ear, crk, mos, mud, JJ((9, 10)), bld, KK((6, 7), .6, .4), wat], (58, 48, 40, 50, 70, 46, 82, 42)), "hg_drain": ([blu, crk, wet_, mud, JJ((9, 10)), bld, blu, wat], (56, 48, 44, 48, 62, 46, 90, 56)),
       "hg_temple": ([tmp, crk, mos, ear, KK((2, 3, 13), .5, .45), bld, tmp, wat], (60, 50, 40, 48, 42, 42, 92, 50)), "hg_faith": ([blk, crk, red, ear, red, bld, blk, bld], (46, 40, 30, 40, 46, 42, 84, 30)),
       "webground": ([ear, web, mos, mud, JJ((9, 10)), web, ear, wat], (52, 46, 38, 44, 62, 58, 34, 40)), "bogground": ([mud, JJ((6, 7, 8)), mos, mud, JJ((9, 10)), swp, mud, swp], (50, 44, 42, 38, 62, 40, 32, 46))}
for k, (G_, L_) in SET.items(): unseam(ground([lum(level(t), v) for t, v in zip(G_, L_)], f"px_{k}.png"), (0, 1, 2, 3, 5) if "ground" in k else (1, 2, 3, 5)).save(OUTD + f"px_{k}.png")
