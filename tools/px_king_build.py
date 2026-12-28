"""2막 후반 재료 묶기: px_king.png/json (왕궁·왕궁 밑·왕의 무덤·뜬 서고), 바닥 px_hg_palace/vault/king/void. 사막 야외에 쓸 것은 pixellab/pick/king_*.png 로 내보냄(px_sand_build.py 가 실음)"""
import os
_B = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); _p = open(f"{_B}/tools/px_deep_build.py").read()
exec(_p[:_p.index("H2 = {")].replace("os.path.abspath(__file__)", "'%s/tools/x'" % _B))
H3 = {"stairup": (2.8, 1.8, 0), "pillar": (.95, .95, 0), "pillarb": (.95, .95, 9), "silkbed": (3.0, 2.8, 0), "cushions": (2.0, 1.7, 0), "lattice": (2.2, .5, 0), "gbrazier": (.8, .8, 0), "vase": (.6, .6, 0), "harp": (1.0, .8, 0), "feast": (2.4, 1.3, 0), "barricade": (2.6, 1.6, 0), "armorstand": (.8, .8, 0), "winerack": (2.8, .7, 5),
      "goldcof": (2.4, 1.5, 0), "basin": (2.6, 2.6, 0), "mouthstat": (1.7, 1.5, 0), "jarpile": (2.6, 2.4, 14), "goldpile": (1.4, 1.2, 9), "keystone": (1.6, 1.6, 0), "stele": (1.0, .5, 0), "kingthrone": (3.4, 3.2, 0), "voidlamp": (.5, .5, 0), "bookstack": (1.0, 1.0, 5), "bigbook": (2.0, 1.7, 0), "chainbook": (1.4, 1.2, 0), "scrollheap": (1.4, 1.2, 9), "bookshelf": (2.4, .7, 0), "g_king": (5.0, 4.6, 12), "shaftbox": (1.4, 1.0, 0), "eyealtar": (1.4, 1.4, 9)}
SHEAR = {"lattice", "winerack", "bookshelf"}; NOSH = {"stairup", "winerack", "bookshelf"}; S2 = {}
for n, (a, b, c) in H3.items():
    s = n + "2" if os.path.exists(f"{B}/pixellab/out/h3_{n}2") else n; i = fr(png("h3_" + s)); FT[n] = (a, b)
    if min(a, b) > 1 and n not in ("mouthstat", "eyealtar", "bookstack"): BOX.add(n)
    if c:
        if n not in ("winerack", "bookstack", "g_king"): i = unslab(i, c, 60)
        q = np.array(i); r_, g_, b_ = [q[..., k].astype(int) for k in range(3)]; yy = np.arange(q.shape[0])[:, None]; q[(g_ > r_ + 10) & (g_ > b_ + 18) & (yy > q.shape[0] * .62)] = 0
        lb, k_ = ndimage.label(q[..., 3] > 0, np.ones((3, 3))); z = np.bincount(lb.ravel()); z[0] = 0; q[np.isin(lb, np.where(z < 24)[0])] = 0; i = fr(Image.fromarray(q))
    i = tone(i, {"stairup": .74, "pillar": .74, "pillarb": .72, "bigbook": .9, "voidlamp": .95, "mouthstat": .95, "g_king": .82, "stele": .74, "silkbed": .9}.get(n, .84), .8, (1.12, 1, .82) if n in ("mouthstat", "basin", "kingthrone", "keystone") else ((.98, .92, 1.12) if n in ("bookshelf", "bookstack") else (1, 1, 1))); S2[n] = shear(i) if n in SHEAR else i
SGN = {"sun": lambda x, y: abs(np.hypot(x, y)) < 3.4 or (4.6 < np.hypot(x, y) < 7.4 and abs((np.arctan2(y, x) / (np.pi / 4)) % 1 - .5) > .3), "drop": lambda x, y: np.hypot(x, y - 2) < 4.4 or (y < 2 and y > -7 and abs(x) < (y + 7) * .48), "eye": lambda x, y: (abs(np.hypot(x, y * 1.9) - 7) < 1.1) or np.hypot(x, y) < 2.3, "mouth": lambda x, y: (abs(np.hypot(x * .8, y * 1.25) - 5.4) < 1.0) or (np.hypot(x * .8, y * 1.25) < 5.4 and 1.2 < abs(y) and int((x + 20) * 1.0) % 4 < 2),
       "hand": lambda x, y: (abs(x) < 4.2 and 0 <= y < 6) or (-7 < y < 0 and abs(x) < 4.6 and int(round(x + 4)) % 3 != 2) or (4 <= x < 6.6 and 0 < y < 3), "star": lambda x, y: abs(x) * abs(y) < 2.6 and np.hypot(x, y) < 7.4, "horn": lambda x, y: (np.hypot(x, y + 2) < 7.4 and np.hypot(x, y + 4.6) > 6.2 and y > -7) or (np.hypot(x, y - 5) < 2.2)}
def carve(i, f):                                            # 비석 앞면에 표시를 새김(어두운 홈 + 밝은 아랫단)
    a = np.array(i); h, w = a.shape[:2]; cx, cy = w * .5, h * .44
    for y in range(h):
        for x in range(w):
            if a[y, x, 3] and f((x - cx) / 1.75, (y - cy) / 1.75): a[y, x, :3] = (58, 32, 22)
            elif a[y, x, 3] and f((x - cx) / 1.75, (y - 1 - cy) / 1.75): a[y, x, :3] = np.clip(a[y, x, :3] * 1.35, 0, 255)
    return Image.fromarray(a)
if os.environ.get("LOOK"):
    x = y = hh = 0; o = Image.new("RGB", (1500, 640), (110, 92, 72))
    for n, i in list(S2.items()) + [(k, carve(S2["stele"], f).resize((S2["stele"].width * 2, S2["stele"].height * 2), 0)) for k, f in SGN.items()]:
        if x + i.width > 1490: x = 0; y += hh + 4; hh = 0
        o.paste(i, (x, y), i); x += i.width + 8; hh = max(hh, i.height)
    o.save(os.environ["LOOK"]); raise SystemExit
for k, f in enumerate(SGN.values()): carve(S2["stele"], f).save(f"{B}/pixellab/pick/king_stele{k}.png")
for n in ("g_king", "mouthstat", "jarpile", "basin"): S2[n].save(f"{B}/pixellab/pick/king_{n}.png")
SL = json.load(open(OUTD + "slots.json"))
for k, n in (("shaftbox", "shaftbox"), ("eyealtar", "eyealtar"), ("keystone", "keystone"), ("qbook", "bigbook")): S2[n].save(OUTD + f"obj_{k}.png"); SL["obj_" + k] = {"kind": "prop", "size": list(S2[n].size), "frames": 1, "native": 1}
json.dump(SL, open(OUTD + "slots.json", "w"), ensure_ascii=False, indent=1)
for n in H3:
    if n not in ("g_king", "stele", "keystone", "shaftbox", "eyealtar"): add(n, S2[n])
def take(at, names, m=.95, t=(1, 1, 1)):                    # 다른 묶음에서 그대로
    J_ = json.load(open(OUTD + at + ".json")); A_ = Image.open(OUTD + at + ".png").convert("RGBA")
    for n in names.split(): e = J_[n]; r = e["r"]; FT[n] = tuple(e["f"]); add(n, tone(A_.crop((r[0], r[1], r[0] + r[2] // int(e["n"]), r[1] + r[3])), m, .95, t))
take("px_deep", "stairdown oillamp urns stonecof stonecofb guardian offering sandpile brazier candles shackled chains bodies crate barrel sacks coffin skeleton skulls bones corpse swords shields cage bricks jars amphora rugs bandages ritual colfall")
take("px_hall", "shelfb books stardesk globe orrery telescope lectern starcircle sconce", .9, (.96, .94, 1.08))
for n in ("torch",): items.append((n, Image.open(P + n + "_anim.png").convert("RGBA"), bake(n), 8))
_f = _h[_h.index("WH = 104"):_h.index("exec(_s[_s.index(\"W0 = 2048\")")].replace("h1_face_", "h3_face_")
_o = png
def png(n): i = _o(n); return tone(i, 1.0, {"palace": .75, "king": 1.0, "vault": .8, "void": .9}[n[8:]], (1.16, 1, .82) if n == "h3_face_king" else (1, 1, 1)) if n.startswith("h3_face_") else i
_f = _f.replace(_f[_f.index("for th, (y0, m) in {") + 19:_f.index("}.items():") + 1], '{"palace": (22, .86), "vault": (20, 1.0), "king": (22, 1.55)}'); exec(_f)
VH = 46; f_ = np.array(png("h3_face_void").convert("RGB")).astype(float) * 1.05; rs = np.random.RandomState(5); jag = np.clip(np.cumsum(rs.randint(-3, 4, 256)) % 22, 0, 21)      # 허공에 뜬 바닥의 옆면: 아래로 갈수록 어두워지며 들쭉날쭉 끊김
for u in range(NW):
    for kind in "se":
        o = np.zeros((VH + 14, 27, 4), np.uint8)
        for c in range(27):
            cx = int(u * 25.6 + c) % 256; dy = c // 2 if kind == "s" else (26 - c) // 2; L_ = VH - jag[cx] - (8 if cx % 11 < 4 else 0)
            for y in range(L_): o[dy + y, c] = (*np.clip(f_[30 + y, cx] * (1 if kind == "s" else .72) * (1.25 if y < 2 else max(.12, 1 - y / VH * 1.0)), 0, 255), 255)
        items.append((f"void{kind}{u}", Image.fromarray(o), None, 1))
exec(_s[_s.index("W0 = 2048"):_s.index("# ---- 바닥")].replace("px_props", "px_king"))
_g = _s[_s.index("# ---- 바닥"):_s.index("ground(G, \"px_ground.png\")")]; exec(_g[:_g.index("G = [")]); exec(_g[_g.index("N = 16;"):])
srt = lambda q: sorted(glob.glob(f"{B}/pixellab/out/{q}/*.png"), key=lambda s: int(s.split("tile_")[-1][:-4]))
TC, TD, TB, TA = srt("h3_tiles_a"), srt("h2_tiles_a"), srt("h2_tiles_b"), srt("h2_tiles_a")
exec(_h[_h.index("def E(T, k"):_h.index("sl = lambda")])
exec(_p[_p.index("W_ = (1, .97"):_p.index("SET = {")])
mar = lambda m, s=.5: [E(TC, k, m, s, (1, .96, .88), .55) for k in (0, 1, 2, 3)]; msc = lambda m: [E(TC, k, m, .55, (1, .97, .9), .7) for k in (4, 5)]; chk = lambda m: [E(TC, k, m, .5, (1, .97, .9), .7) for k in (6, 7)]; cel = lambda m, s=.6: [E(TC, k, m, s, (1, 1, .98), .85) for k in (8, 9)]
nig = lambda m, s=.7: [E(TC, k, m, s, (1, 1, 1), .9) for k in (10, 11)]; roy = lambda m, s=.6: [E(TC, k, m, s, (1, .97, .9), .8) for k in (12, 13)]; red = lambda m: [E(TC, k, m, .75, (1, 1, 1), .5) for k in (14, 15)]
SET = {"palace": [mar(.38), chk(.52), msc(.48), drt(.8), red(.66), bld(.68), mar(.62), wat(.8)],
       "vault": [cel(.95), slab(.40, .3), cel(.7), drt(.8), crk(.48, .4), bld(.62), cel(1.4), wat(.9)],
       "king": [roy(.44), crk(.46), snd(.46), drt(.8), roy(.60), bld(.6), roy(.85), [adj(t, .9, .9, (.45, .95, 1.5)) for t in wat(1.0)]],
       "void": [nig(1.0), nig(.78), cel(.8, .3), drt(.6), [adj(t, 1, 1, (.8, .7, 1.25)) for t in red(.6)], bld(.5), nig(1.7), wat(.6)]}
for k, G_ in SET.items(): unseam(ground([level(t) for t in G_], f"px_hg_{k}.png"), (1, 2, 3, 5)).save(OUTD + f"px_hg_{k}.png")
