"""언덕·숲·늪·불타는 마을 재료 묶기: px_wild.png/json (소품), px_gnd_hill/burn/marsh/fire.png (바닥 8종씩: 0 바탕 1 얼룩 2 숲 밑 3 진흙 4 길 5 돌 6 재 7 물)"""
import os
from scipy import ndimage
_B = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); _s = open(f"{_B}/tools/px_field_build.py").read()
exec(_s[:_s.index("items = []")].replace("os.path.abspath(__file__)", "'%s/tools/x'" % _B))
exec(_s[_s.index("def tone("):_s.index("def snowcap(")])
_c = open(f"{_B}/tools/px_cave_build.py").read(); exec(_c[_c.index("def solid(i)"):_c.index("for n in C1:")])
E1 = {"chimney": (.9, .9), "menhir": (.9, .9), "dolmen": (2.0, 2.0), "boulder_b": (1.1, 1.1), "boulder_c": (1.5, 1.5), "crag": (1.8, 1.8), "thorn": (.3, .3), "windtree": (.9, .9), "goattent": (2.1, 2.1), "horntotem": (.8, .8), "drum": (.8, .8), "crownest": (1.3, 1.3),
      "burnt_a": (1.4, 1.4), "burnt_b": (.8, .8), "burnt_c": (.5, .5), "burnt_s": (.9, .9), "burnt_l": (1.7, .6), "oldtree": (2.2, 2.2), "webtree": (1.3, 1.3), "kiln": (1.4, 1.4), "coalpile": (1, .9), "ashbush": (.3, .3), "mangrove_b": (1.3, 1.3), "reedbed": (.5, .5), "reed_b": (.3, .3), "boat": (2.0, 1.1), "stilthut": (2.6, 2.4), "swamptotem": (.5, .5),
      "invtower": (2.0, 2.0), "wellhole": (2.1, 2.1), "tunnel_b": (2.7, 2.7), "minegate_b": (2.8, 2.6), "fire_a": (3.0, 2.6), "fire_b": (2.3, 2.1), "fire_c": (2.4, 2.2), "ruin_a": (2.6, 2.4), "fire_cart": (1.5, 1.1), "fire_s": (.9, .9), "belltower": (2.0, 2.0), "ember": (.3, .3), "pump": (.9, .8), "down": (1.6, 1.6)}
FIRE = {"fire_a", "fire_b", "fire_c", "fire_cart", "fire_s", "burnt_s", "kiln"}
FT.update(E1); BOX |= {"dolmen", "goattent", "stilthut", "wellhole", "tunnel_b", "minegate_b", "fire_a", "fire_b", "fire_c", "ruin_a", "fire_cart", "belltower", "invtower", "boat", "kiln"}
W1 = {"dead_a": "dead_a", "dead_b": "dead_b", "tree_crow": "tree_crow", "bowrack": "bowrack", "wtent": "tent", "rbanner": "rbanner", "glamp": "glamp", "grave_d": "grave_d", "target": "target"}
FT.update({"tree_crow": (1.3, 1.3), "bowrack": (1.4, .6), "wtent": (2, 2), "rbanner": (.4, .4), "bigskull": (2.0, 1.7), "glamp": (.45, .45), "grave_d": (.7, .7), "wolfden": (1.7, 1.4), "target": (.7, .7)}); BOX |= {"bowrack", "wtent", "bigskull", "wolfden"}
OLDN = "wreck wheel gibbet hut spikes ruin scarecrow wheat grave_a grave_b grave_c coffin pillar_a pillar_b arch statue swords shields skeleton skulls crow reeds rocks spire deadbush heath_a bramble tree_hang wall rail haystack altar nest signold pine_a pine_b pine_c willow bush_a bush_b rock_a rock_b rock_c rock_d cliff_a log stump fern shroom grass_a grass_b bones corpse cage cairn tent_b wagon well crate barrel sacks camp_pot bench stump_seat firewood lantern".split()
ALT = {"e1_boulder_c": "e1_boulder_a", "e1_mangrove_b": "e1_mangrove", "e1_tunnel_b": "e1_tunnel", "e1_minegate_b": "e1_minegate", "e1_fire_c": "e1_fire_a", "e1_reed_b": "e1_thorn", "e1_ember": "e1_ashbush"}
def png(n): return Image.open((sorted(glob.glob(f"{B}/pixellab/out/{n}/*.png")) or sorted(glob.glob(f"{B}/pixellab/out/{ALT.get(n, n)}/*.png")))[0]).convert("RGBA")
def wob(i, F=4):                                          # 불꽃 도트만 줄마다 흔들어 4장
    a = np.array(i); h, w = a.shape[:2]; r, g, b = [a[..., k].astype(int) for k in range(3)]; hot = (a[..., 3] > 0) & (r > 196) & (g > 70) & (b < 120) & (r - b > 110); o = Image.new("RGBA", (w * F, h))
    for f in range(F):
        z = a.copy()
        for y in range(h):
            xs = np.where(hot[y])[0]; d = int(round(np.sin(y * .5 - f * np.pi / 2) * 1.3))
            for x in xs[::-1] if d > 0 else xs:
                if 0 <= x + d < w and (a[y, x + d, 3] or y < h * .5): z[y, x + d] = a[y, x]
        z[hot, :3] = np.clip(z[hot, :3] * (1 + .07 * np.sin(f * 1.6 + 1)), 0, 255); o.paste(Image.fromarray(z), (f * w, 0))
    return o
items = []
def deslab(i, n):                                         # 같이 나온 바닥판 지우기
    a = np.array(i); h, w = a.shape[:2]; r, g, b = [a[..., k].astype(int) for k in range(3)]; yy = np.arange(h)[:, None]
    if n == "boulder_c": a[(yy > h * .45) & (np.minimum(r, g) > b + 14)] = 0; a[(yy > h * .8) & (r + g + b < 60) & (np.roll(a[..., 3], 1, 0) == 0)] = 0
    if n == "mangrove_b":
        for x in range(w):
            q = np.where(a[:, x, 3])[0]
            if len(q) and q[-1] > h * .7: a[q[-1] - 9:, x] = 0
    if n == "ember": a[(g > r + 4) & (g > b + 4)] = 0
    if n == "reed_b": a[h - 9:] = 0
    return solid(Image.fromarray(a))
ALT["e1_boulder_c"] = "e1_boulder_a"; ORG = png
def png(n): return ORG("e1_boulder_a" if n == "e1_boulder_c" else n)
for n in E1:
    i = deslab(solid(png("e1_" + n)), n)
    if n == "invtower":                                    # 뒤집어 박힌 탑: 지붕 끝이 땅에 박히고 넓은 밑동이 하늘로
        i = i.transpose(Image.FLIP_TOP_BOTTOM); i = tone(i.crop((0, 0, i.width, i.height - 52)), 1.45, .8, (1, 1, 1.06)); i = i.crop(i.getbbox())
    elif n in ("burnt_a", "burnt_b", "burnt_c", "burnt_l", "ruin_a", "webtree", "crownest", "coalpile", "ashbush"): i = tone(i, 1.12, .9)
    elif n in ("dolmen", "menhir", "crag", "boulder_b", "boulder_c", "windtree", "thorn"): i = tone(i, .74, .75, (1.02, 1, .94))
    elif n == "icefall": continue
    else: i = tone(i, .86, .82)
    _i[n] = i; _i[n + "~"] = i.transpose(Image.FLIP_LEFT_RIGHT)
    for v in (n, n + "~"): items.append((v, wob(_i[v]), bake(v), 4) if n in FIRE else (v, _i[v], bake(v), 1))
for n, s in W1.items():
    i = png("w1_" + s); a = np.array(i); a[..., 3] = np.where(a[..., 3] > 110, 255, 0)
    if n == "tree_crow": z = a.astype(int); m_ = (z[..., :3].min(-1) > 62) & (np.arange(a.shape[0])[:, None] > a.shape[0] * .7); a[m_] = 0
    i = Image.fromarray(a); i = tone(i.crop(i.getbbox()), .86, .75); _i[n] = i; _i[n + "~"] = i.transpose(Image.FLIP_LEFT_RIGHT); items += [(v, L(v), bake(v), 1) for v in (n, n + "~")]
for n in ("cocoon", "eggs", "bonepile", "meatrack", "ribs"):
    i = solid(png("c1_" + n)); FT.setdefault(n, {"cocoon": (1.3, .8), "eggs": (1.2, 1.2), "bonepile": (1.7, 1.4), "meatrack": (2.2, .5), "ribs": (2.6, 1.6)}[n]); i = shear(i) if n == "meatrack" else i; _i[n] = i; _i[n + "~"] = i.transpose(Image.FLIP_LEFT_RIGHT); items += [(v, L(v), bake(v), 1) for v in (n, n + "~")]
HX = {"abbey": ("gate", (2.2, 4.6)), "abbeywall": ("abbeywall", (4.3, .6)), "fountain": ("fountain", (2.4, 2.4)), "cypress": ("cypress", (.8, .8)), "hedge": ("hedge", (1.6, 1.2)), "corpsecart": ("cart", (2.0, 1.3)), "stretcher": ("stretcher", (1.8, .7)), "herbs": ("herbs", (1.7, .9)), "saint": ("saint", (.9, .9)), "bedb": ("bedb", (2.0, 1.2))}
for n, (src, ft) in HX.items():
    FT[n] = ft; BOX.add(n); i = png("h1_" + src); a = np.array(i); a[..., 3] = np.where(a[..., 3] > 110, 255, 0); i = Image.fromarray(a); i = tone(i.crop(i.getbbox()), .9 if n != "abbeywall" else 1.0, .8); i = shear(i) if n == "abbeywall" else i
    _i[n] = i; _i[n + "~"] = i.transpose(Image.FLIP_LEFT_RIGHT); items += [(v, L(v), bake(v) if n != "abbeywall" else None, 1) for v in (n, n + "~")]
for n in OLDN: items += [(v, L(v), bake(v), 1) for v in (n, n + "~")]
for n in ("campfire", "torch"):
    a = Image.open(P + n + "_anim.png").convert("RGBA"); bb = a.crop((2 * (a.width // 8), 0, 3 * (a.width // 8), a.height)).getbbox(); items.append((n, a, bake(n), 8))
# 퀘스트 물건 그림: 굴뚝돌, 그을린 큰 고목
SL = json.load(open(OUTD + "slots.json"))
for k, n in (("obj_cairn", "chimney"), ("obj_tree", "oldtree")): _i[n].save(OUTD + k + ".png"); SL[k] = {"kind": "prop", "size": list(_i[n].size), "frames": 1, "native": 1}
json.dump(SL, open(OUTD + "slots.json", "w"), ensure_ascii=False, indent=1)
exec(_s[_s.index("W0 = 2048"):_s.index("# ---- 바닥")].replace("px_props", "px_wild"))
_g = _s[_s.index("# ---- 바닥"):_s.index("ground(G, \"px_ground.png\")")]; exec(_g[:_g.index("G = [")]); exec(_g[_g.index("N = 16;"):])
TL = sorted(glob.glob(f"{B}/pixellab/out/e1_tiles/*.png"), key=lambda s: int(s.split("tile_")[-1][:-4]))
def E(k, m=1., s=1., t=(1, 1, 1), c=1.): return soft(adj(even(crop26(Image.open(TL[k]).convert("RGBA"))), m, s, t), c)
dirt = lambda m, s, t: [adj(T_("dirt_a"), m, s, t), adj(T_("dirt_b"), m, s, t)]
mud = lambda m, s, t: [adj(T_(f"mud_{q}"), m, s, t) for q in "abd"]
cob = lambda m, s, t: [adj(T_("cobble_a"), m, s, t), adj(T_("cobble_b"), m, s, t)]
wat = lambda m, s, t: [adj(crop26(F_(k)), m, s, t) for k in (12, 13)]
ash = lambda m: [adj(crop26(F_(k)), m, .4) for k in (9, 10, 11)]
SET = {
 "hill": [[E(0, .50, .8, (.96, 1, .92)), E(12, .50, .8, (.96, 1, .92)), E(1, .46, .8, (.96, 1, .92), .7), E(0, .54, .8, (.98, 1, .9))], [E(k, .56, .8, (1.04, 1, .94), .7) for k in (2, 3, 13)], [E(k, .40, .7, (.95, 1, .95), .7) for k in (0, 12, 1)], mud(1.0, .6, (1, 1, .95)), dirt(1.16, .7, (1.02, 1, .96)), cob(1.0, .6, (1, 1, .98)), ash(1.), wat(.8, .7, (1, 1, 1))],
 "burn": [[E(k, 1.25, .9, (1.04, 1, .98), .7) for k in (4, 4, 5)], [E(k, 1.1, .8, (1, 1, 1), .75) for k in (5, 4, 5)], [E(4, .85, .8), E(4, .75, .8), E(5, .75, .8, (1, 1, 1), .5)], mud(.72, .5, (1.05, 1, .96)), dirt(.86, .5, (1.05, 1, .96)), cob(.8, .4, (1, 1, 1)), [E(k, 1.25, 1.1) for k in (10, 11, 15)], wat(.6, .5, (1, 1, 1))],
 "marsh": [[E(k, .92, .8, (.96, 1, .98), .8) for k in (8, 9, 8)], [E(k, .86, .8, (.92, 1, .96), .75) for k in (6, 7, 14)], [E(k, .62, .7, (.92, 1, 1), .8) for k in (6, 8, 14)], mud(.78, .7, (.94, 1, .92)), dirt(.92, .6, (.96, 1, .92)), cob(.8, .5, (.95, 1, .97)), ash(.8), wat(.72, .8, (.86, 1, .86))],
 "fire": [[E(4, 1.2, .9, (1.1, 1, .92)), E(5, 1.0, .8, (1.1, 1, .92), .6), E(4, 1.1, .9, (1.1, 1, .92))], [E(k, 1.3, 1.25) for k in (10, 11, 15)], [E(4, .7, .8), E(4, .62, .8)], mud(.72, .5, (1.12, 1, .9)), dirt(.92, .55, (1.12, 1, .9)), cob(.84, .45, (1.1, 1, .92)), [E(k, 1.5, 1.4) for k in (10, 11, 15)], wat(.5, .5, (1, 1, 1))]}
def level(ts):                                            # 한 층 타일들의 평균 밝기·빛깔을 맞춤(네모 얼룩 방지)
    A_ = [np.array(t).astype(float) for t in ts]; M_ = [a[a[..., 3] > 0][:, :3].mean(0) for a in A_]; m0 = np.mean(M_, 0)
    for a, m in zip(A_, M_): a[..., :3] *= .15 + .85 * m0 / np.maximum(m, 4)
    return [Image.fromarray(a.clip(0, 255).astype("uint8")) for a in A_]
for q in ("burn", "fire"): SET[q][0] = [soft(t, .3 if k == (2 if q == "burn" else 1) else .8) for k, t in enumerate(SET[q][0])]
SET["burn"][1] = [soft(t, .6) for t in SET["burn"][1]]; SET["fire"][4] = dirt(1.12, .55, (1.12, 1, .9))
for k, G_ in SET.items(): G_ = [level(t) for t in G_]; unseam(ground(G_, f"px_gnd_{k}.png"), (0, 1, 2, 3, 6)).save(OUTD + f"px_gnd_{k}.png")
