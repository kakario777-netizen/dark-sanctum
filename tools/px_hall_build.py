"""벽돌로 지은 던전 재료 묶기: px_hall.png/json (소품 + 다섯 가지 벽), px_hg_crypt/tower/ward/cell/chapel.png (바닥 8종: 0 바탕 1 갈라짐 2 얼룩·이끼 3 진흙 4 양탄자 5 핏자국 6 벽 위 7 물)"""
import os
from scipy import ndimage
_B = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); _s = open(f"{_B}/tools/px_field_build.py").read()
exec(_s[:_s.index("items = []")].replace("os.path.abspath(__file__)", "'%s/tools/x'" % _B)); exec(_s[_s.index("def tone("):_s.index("def snowcap(")])
_c = open(f"{_B}/tools/px_cave_build.py").read(); exec(_c[_c.index("def solid(i)"):_c.index("for n in C1:")])
H1 = {"stairup": (2.6, 1.6), "stairdown": (2.7, 2.7), "pillar": (.95, .95), "pillarb": (.95, .95), "sconce": (.4, .4), "bricks": (1.2, 1.1), "shelf": (2.8, .7), "shelfb": (1.4, 1.2), "telescope": (1.2, 1.0), "orrery": (1.2, 1.2), "stardesk": (1.7, .9), "books": (.4, .4), "starcircle": (3.4, 3.4), "globe": (.7, .7),
      "bed": (2.0, 1.1), "bedb": (2.0, 1.2), "medshelf": (2.2, .7), "screen": (1.6, .4), "optable": (1.5, .9), "tub": (1.6, .9), "medtray": (.8, .8), "wchair": (.8, .8), "bars": (3.2, .5), "stocks": (1.2, 1.0), "chains": (.4, .4), "bodies": (1.6, 1.5), "vat": (1.5, 1.5), "webbig": (1.6, 1.6), "pew": (.8, 2.2), "altarc": (1.6, 1.4), "saint": (.9, .9), "glass": (2.2, .6), "lectern": (.6, .6), "matthrone": (2.6, 2.6)}
SHEAR = {"shelf", "medshelf", "screen", "bars", "glass"}; NOSH = {"stairup", "stairdown", "starcircle", "shelf", "medshelf", "bars", "glass", "ritual", "chains", "books", "candles"}
FT.update(H1); BOX |= {"stardesk", "bed", "bedb", "optable", "tub", "bodies", "vat", "pew", "altarc", "matthrone", "shelfb", "orrery"}
FT.update({"sarco": (1.5, .9), "angel": (1, 1), "tomb": (2.3, 2.8), "open": (1.6, 1.0), "grave_d": (.7, .7), "brazier": (.7, .7), "candles": (.4, .4), "bonepile": (1.7, 1.4), "meatrack": (2.2, .5), "shackled": (.5, .5), "ritual": (3.4, 3.4), "cocoon": (1.3, .8), "eggs": (1.2, 1.2), "fountain": (2.4, 2.4), "cypress": (.8, .8), "hedge": (1.6, 1.2), "herbs": (1.7, .9), "stretcher": (1.8, .7)})
def png(n): return Image.open(sorted(glob.glob(f"{B}/pixellab/out/{n}/*.png"))[-1 if n[:3] == "c1_" else 0]).convert("RGBA")
def fr(i): a = np.array(i); a[..., 3] = np.where(a[..., 3] > 110, 255, 0); i = Image.fromarray(a); return i.crop(i.getbbox())
items = []
def add(n, i):
    _i[n] = i; _i[n + "~"] = i.transpose(Image.FLIP_LEFT_RIGHT)
    for v in (n, n + "~"): items.append((v, L(v), None if n in NOSH else bake(v), 1))
for n in list(H1) + ["fountain", "cypress", "hedge", "herbs", "stretcher"]:
    i = fr(png("h1_" + n)); i = tone(i, {"matthrone": .8, "saint": .92, "glass": 1.0, "bed": .78, "screen": .74, "starcircle": .9}.get(n, .88), .85)
    if n == "starcircle": a = np.array(i); h = a.shape[0]; i = fr(Image.fromarray(a[:h - 5]))
    add(n, shear(i) if n in SHEAR else i)
for n in ("sarco", "angel", "tomb", "open", "grave_d"): add(n, tone(fr(png("w1_" + n)), .86, .7))
for n in ("brazier", "candles", "bonepile", "meatrack", "shackled", "ritual", "cocoon", "eggs"): add(n, shear(solid(png("c1_" + n))) if n == "meatrack" else solid(png("c1_" + n)))
for n in "cage coffin statue skeleton skulls bones corpse swords shields crate barrel sacks banner forge anvil urn grave_b grave_c crow bush_a deadbush fern grass_a bench".split(): add(n, L(n))
for n in ("campfire", "torch"): items.append((n, Image.open(P + n + "_anim.png").convert("RGBA"), bake(n), 8))
# ---- 벽: 256도트 무늬를 칸(25.6도트)마다 잘라 기울임. 이름 = <종류><s|e><l?><0..9>
WH = 104; NW = 10
for th, (y0, m) in {"crypt": (14, 1.25), "tower": (12, 1.12), "ward": (24, .9), "cell": (12, 1.1), "chapel": (24, .92)}.items():
    f = np.array(png("h1_face_" + th).convert("RGB")).astype(float)[y0:y0 + WH] * m
    for low in (0, 1):
        h = 34 if low else WH; g = f[WH - h:].copy()
        if not low: g *= (np.floor((.12 + .88 * np.clip(np.arange(WH) / 46, 0, 1)) * 9) / 9)[:, None, None]
        for u in range(NW):
            for kind in "se":
                o = np.zeros((h + 14, 27, 4), np.uint8)
                for c in range(27):
                    px_ = int(u * 25.6 + c) % 256; cx = px_ if kind == "s" else (255 - int((NW - 1 - u) * 25.6 + (26 - c))) % 256; dy = c // 2 if kind == "s" else (26 - c) // 2
                    col = g[:, cx] * (1.0 if kind == "s" else .7); o[dy:dy + h, c, :3] = col.clip(0, 255); o[dy:dy + h, c, 3] = 255
                    if low: o[dy:dy + 3, c, :3] = (f[60:63, cx] * (1.5 if kind == "s" else 1.2) + 12).clip(0, 255); o[dy, c, :3] = (14, 13, 14); o[dy + 3, c, :3] = (16, 14, 14)
                items.append((f"{th}{kind}{'l' if low else ''}{u}", Image.fromarray(o), None, 1))
exec(_s[_s.index("W0 = 2048"):_s.index("# ---- 바닥")].replace("px_props", "px_hall"))
_g = _s[_s.index("# ---- 바닥"):_s.index("ground(G, \"px_ground.png\")")]; exec(_g[:_g.index("G = [")]); exec(_g[_g.index("N = 16;"):])
TA, TB = [sorted(glob.glob(f"{B}/pixellab/out/h1_tiles_{q}/*.png"), key=lambda s: int(s.split("tile_")[-1][:-4])) for q in "ab"]
def E(T, k, m=1., s=1., t=(1, 1, 1), c=1.): return soft(adj(even(crop26(Image.open(T[k]).convert("RGBA"))), m, s, t), c)
def level(ts):
    A_ = [np.array(t).astype(float) for t in ts]; M_ = [a[a[..., 3] > 0][:, :3].mean(0) for a in A_]; m0 = np.mean(M_, 0)
    for a, m in zip(A_, M_): a[..., :3] *= .15 + .85 * m0 / np.maximum(m, 4)
    return [Image.fromarray(a.clip(0, 255).astype("uint8")) for a in A_]
sl = lambda m, t: [E(TA, k, m, .5, t) for k in (0, 1, 2, 3)]; cr = lambda m, t: [E(TA, k, m, .4, t) for k in (5, 6, 7)]; bl = lambda m: [E(TB, k, m, .85) for k in (6, 7, 8)]; ms = lambda m: [E(TB, k, m, .7) for k in (12, 13)]; wt = [E(TB, k, .8, .8) for k in (15, 15)]; md = [T_("mud_a"), T_("mud_b")]
red = [E(TB, 1, .72, .75, (1, .95, .95), .45)]; blue = [E(TB, 3, .95, .9), E(TB, 4, .95, .9)]
top = lambda k, m, t: [E(TA, k, m, .4, t, .5)]
SET = {"crypt": [sl(.62, (1, 1, 1.04)), cr(.55, (1, 1, 1.04)), ms(.62), md, red, bl(.9), top(4, .8, (1, 1, 1.05)), wt],
       "tower": [[E(TA, k, .95, .7, (1, 1, 1.02), .7) for k in (8, 9)], sl(.46, (.85, .95, 1.2)), sl(.4, (.85, .95, 1.2)), md, blue, bl(.8), top(8, 1.5, (1, 1, 1.1)), wt],
       "yard": [sl(.56, (.98, 1, .98)), [E(TB, k, .62, .6) for k in (12, 13)], [E(TB, 12, .42, .6), E(TB, 13, .42, .6)], md, cr(.74, (1.03, 1, .94)), sl(.7, (1, 1, 1)), top(4, .8, (1, 1, 1)), wt],
       "ward": [[E(TA, k, .46, .5, (.98, 1, .92), .95) for k in (10, 11)], [E(TA, k, .72, .7) for k in (12, 13)], [E(TA, k, .38, .5, (.98, 1, .86), .5) for k in (10, 11)], md, red, bl(1.0), top(4, .75, (1, 1, .92)), wt],
       "cell": [[E(TA, k, .9, .7) for k in (14, 15)], cr(.42, (1.08, 1, .9)), ms(.5), md, [E(TA, k, .8, .7) for k in (12, 13)], bl(.95), top(14, 1.3, (1, 1, 1)), wt],
       "chapel": [[E(TB, k, .42, .5, (1, .99, .94), .5) for k in (9, 10)], cr(.62, (1.02, 1, .94)), sl(.6, (1.02, 1, .94)), md, red, bl(1.), top(4, .95, (1, 1, .96)), wt]}
for k, G_ in SET.items(): unseam(ground([level(t) for t in G_], f"px_hg_{k}.png"), (1, 2, 3, 5)).save(OUTD + f"px_hg_{k}.png")
