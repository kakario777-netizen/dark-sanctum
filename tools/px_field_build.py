"""필드·마을 재료 묶기: 소품을 한 장(px_props.png + 자리표 px_props.json)으로, 바닥 8종을 이어지는 큰 무늬 한 장(px_ground.png)으로, 경계 흩뜨리기용 잡음(px_noise.png)"""
import os, sys, json, glob, random
import numpy as np
from PIL import Image
B = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); src = open(f"{B}/tools/px_town.py").read(); sys.argv = ["x", "/tmp"]
exec(src[:src.index("# ---------------- 배치")].replace("os.path.abspath(__file__)", "'%s/tools/x'" % B)); FT = eval(src[src.index("FOOT = ") + 7:src.index("def foot")])
OUTD = f"{B}/godot/art/"
F1 = "wreck wheel gibbet hut spikes ruin scarecrow wheat grave_a grave_b grave_c coffin pillar_a pillar_b arch statue swords shields skeleton skulls crow reeds cave rocks spire deadbush heath_a bramble tree_hang tree_red wall rail haystack altar nest signold".split()
OLD = "pine_a pine_b pine_c dead_a dead_b oak_a willow bush_a bush_b rock_a rock_b rock_c rock_d cliff_a log stump fern shroom grass_a grass_b bones corpse cage cairn totem tree_rune tent_a tent_b tent_heal wagon stall forge anvil well stash crate barrel sacks urn camp_pot bench stump_seat firewood rack lantern sign banner dummy wp gate chest".split()
FT.update({"wreck": (3.2, 1.6), "hut": (1.9, 1.9), "ruin": (3.5, 2.9), "wall": (4.2, .5), "rail": (2.9, .3), "arch": (4.2, .8), "statue": (1, 1), "pillar_a": (.7, .7), "pillar_b": (.8, .8), "coffin": (1.6, .8), "haystack": (1.3, 1.3), "altar": (1, .8), "nest": (1.1, 1.1), "rocks": (1.7, 1.7), "gibbet": (.5, .5), "cave": (3.2, 3.2),
           "grave_a": (.6, .6), "grave_b": (.45, .45), "grave_c": (.45, .45), "spikes": (.4, .4), "scarecrow": (.4, .4), "signold": (.4, .4), "bramble": (1.2, 1.2), "spire": (1.1, 1.1), "rock_a": (1.2, 1.2), "rock_b": (1, 1), "rock_d": (1.3, 1.3), "cliff_a": (2, 2), "tree_hang": (1.2, 1.2), "tree_red": (1.2, 1.2), "cage": (.9, .9), "gate": (.6, 3.4)})
BOX |= {"wreck", "hut", "ruin", "coffin", "altar", "haystack", "rocks", "nest", "pillar_b", "wall", "arch", "cave", "cage"}
def shear(i):                                             # 정면 그림을 칸 방향(오른쪽 아래로 1:2)으로 기울임
    a = np.array(i); h, w = a.shape[:2]; o = np.zeros((h + w // 2, w, 4), np.uint8)
    for x in range(w): o[x // 2:x // 2 + h, x] = a[:, x]
    return Image.fromarray(o)
for n in F1:
    i = Image.open(f"{B}/pixellab/out/f1_{n}/image.png" if os.path.exists(f"{B}/pixellab/out/f1_{n}/image.png") else sorted(glob.glob(f"{B}/pixellab/out/f1_{n}/*.png"))[0]).convert("RGBA")
    a = np.array(i); a[..., 3] = np.where(a[..., 3] > 110, 255, 0); i = Image.fromarray(a); i = i.crop(i.getbbox())
    if n in ("wall", "rail", "arch"): i = shear(i)
    _i[n] = i; _i[n + "~"] = i.transpose(Image.FLIP_LEFT_RIGHT)
spr = []                                                  # (이름, 그림, 기준 x, 기준 y)
def bake(n, m=None):
    """그림자만 따로 굽기 → (그림자 그림, 기준점에서의 왼쪽·위 거리)"""
    i = L(n); w, h = i.size; Wd, Hd = w * 2 + h + 80, h * 2 + 120; ax, ay = w // 2 + 40, h + 60; M = np.zeros((Hd, Wd), np.uint8)
    if n.rstrip("~") in ("wall", "arch", "rail", "fence"):         # 기울인 담: 밑선에서 오른쪽 뒤로 눕힘
        a = np.array(i)[..., 3] > 60; c = np.where(a.any(0))[0]; yb = h - 1 - np.argmax(a[::-1][:, c], 0)
        if n.startswith("arch"): lim = (h - w // 2) ; base = (c if not n.endswith("~") else w - 1 - c) // 2 + lim - 1; ok = yb >= base - 6; c, yb = c[ok], yb[ok]
        for k in np.arange(0, 16 if n[0] != "a" else 40, .5):
            for t in range(3): M[np.clip((ay - h + yb - k * .3 - t + 2).astype(int), 0, Hd - 1), np.clip((ax - w // 2 + c + k * .92).astype(int), 0, Wd - 1)] = 1
    else: shadow(M, n, ax, ay)
    ys, xs = np.where(M)
    if not len(ys): return None
    o = np.zeros((ys.max() - ys.min() + 1, xs.max() - xs.min() + 1, 4), np.uint8); o[..., :3] = (6, 7, 14); o[..., 3] = M[ys.min():ys.max() + 1, xs.min():xs.max() + 1] * 255
    return Image.fromarray(o), int(xs.min() - ax), int(ys.min() - ay)
items = []
# ---- 서리 평원·잊힌 묘역(w1_*). z_이름 = 서리 평원에서 그 이름 대신 쓰는 눈 덮인 그림
W1 = "pine_a pine_b pine_c dead_a dead_b bush_a grass_a grass_b rock_a rock_b spire ice_a ice_b frozen ribs tent target bowrack rbanner tower sled wolfden tomb crypt fence angel sarco open grave_d grave_e tree_crow glamp ravenaltar wreath".split()
ZN = "pine_a pine_b pine_c dead_a dead_b bush_a grass_a grass_b rock_a rock_b spire".split(); REN = {"ribs": "bigskull", "tent": "wtent"}
FT.update({"ice_a": (1.1, 1.1), "ice_b": (.4, .4), "frozen": (1, 1), "bigskull": (2.0, 1.7), "wtent": (2.0, 2.0), "target": (.7, .7), "bowrack": (1.4, .6), "rbanner": (.4, .4), "tower": (3.2, 3.2), "sled": (1.6, 1.0), "wolfden": (1.7, 1.4), "tomb": (2.3, 2.8), "crypt": (2.4, 2.4),
           "fence": (3.8, .4), "angel": (1, 1), "sarco": (1.5, .9), "open": (1.6, 1.0), "grave_d": (.7, .7), "grave_e": (.9, .6), "tree_crow": (1.3, 1.3), "glamp": (.45, .45), "ravenaltar": (1.3, 1.0), "wreath": (.4, .4), "spire": (1.1, 1.1)})
BOX |= {"wtent", "bowrack", "tower", "wolfden", "tomb", "crypt", "sarco", "ravenaltar", "bigskull", "frozen"}
def tone(i, m, s=1., t=(1, 1, 1)): a = np.array(i).astype(float); g = a[..., :3].mean(-1, keepdims=True); a[..., :3] = ((g + (a[..., :3] - g) * s) * m * np.array(t)).clip(0, 255); return Image.fromarray(a.astype("uint8"))
def snowcap(i, sd):                                       # 위를 보는 면마다 눈을 얹음(세로줄 위쪽 2~5도트), 나머지는 차갑게
    a = np.array(tone(i, .94, .62, (.94, 1, 1.1))); al = a[..., 3] > 0; h, w = al.shape; r = np.random.RandomState(sd); th = np.clip(np.convolve(r.randint(0, 7, w + 4), np.ones(5) / 5, "valid"), 1, 6)
    for x in range(w):
        y = 0
        while y < h:
            if al[y, x] and (y == 0 or not al[y - 1, x]):
                e = y
                while e < h and al[e, x]: e += 1
                k = int(min(th[x] + 1, (e - y) * .4))
                if e - y > 5:
                    for q in range(1, k + 1): a[y + q, x, :3] = (214, 224, 232) if q < k else (142, 160, 182)
                y = e
            else: y += 1
    return Image.fromarray(a)
same = {}
for n in W1:
    i = Image.open(sorted(glob.glob(f"{B}/pixellab/out/w1_{n}/*.png"))[0]).convert("RGBA"); a = np.array(i); a[..., 3] = np.where(a[..., 3] > 110, 255, 0)
    if n == "tree_crow": z = a.astype(int); m_ = (z[..., :3].min(-1) > 62) & (np.arange(a.shape[0])[:, None] > a.shape[0] * .7); a[m_] = 0       # 바닥에 붙어 온 옅은 원
    i = Image.fromarray(a); i = i.crop(i.getbbox())
    if n == "fence": i = shear(tone(i, .8, .7))
    elif n in ("bush_a", "grass_a", "grass_b"): i = tone(i, .8, .3)
    elif n in ("ice_a", "ice_b", "frozen"): i = tone(i, .84, .6)
    elif n in ZN: i = tone(i, .86, .7)
    else: i = tone(i, .86, .8)
    v = "z_" + n if n in ZN else REN.get(n, n)
    if v[:2] == "z_": FT[v] = FT.get(n, (0, 0))
    _i[v] = i; _i[v + "~"] = i.transpose(Image.FLIP_LEFT_RIGHT); items += [(q, L(q), bake(q), 1) for q in (v, v + "~")]
for k, n in enumerate("wreck wheel gibbet hut spikes ruin scarecrow wheat grave_a grave_b grave_c coffin pillar_a pillar_b arch statue swords shields skeleton skulls cave rocks deadbush bramble wall rail haystack altar nest signold rock_c rock_d cliff_a log stump bones corpse cage cairn tent_b crate barrel sacks bench stump_seat firewood tree_hang".split()):
    _i["z_" + n] = z = snowcap(L(n), 40 + k); _i["z_" + n + "~"] = z.transpose(Image.FLIP_LEFT_RIGHT); FT["z_" + n] = FT.get(n, (0, 0))
    for q in ("", "~"): items.append(("z_" + n + q, L("z_" + n + q), None, 1)); same["z_" + n + q] = n + q         # 그림자는 원래 것을 같이 씀
for n in F1 + OLD + [f"post{k}" for k in range(7)]:
    sym = n in ("wp",)
    for v in ([n] if sym else [n, n + "~"]):
        i = L(v); s = bake(v); items.append((v, i, s, 1))
for n in ("campfire", "torch"):
    a = Image.open(P + n + "_anim.png").convert("RGBA"); bb = a.crop((2 * (a.width // 8), 0, 3 * (a.width // 8), a.height)).getbbox(); items.append((n, a, bake(n), 8))
W0 = 2048; X = Y = RH = 0; pos = {}; rects = []
for v, i, s, f in items:
    rects.append((v, "i", i))
    if s: rects.append((v, "s", s[0]))
rects.sort(key=lambda r: -r[2].height)
A = Image.new("RGBA", (W0, 4096)); J = {}
for v, k, i in rects:
    if X + i.width + 2 > W0: X = 0; Y += RH + 2; RH = 0
    A.paste(i, (X, Y)); pos[v, k] = (X, Y, i.width, i.height); X += i.width + 2; RH = max(RH, i.height)
A = A.crop((0, 0, W0, Y + RH)); A.save(OUTD + "px_props.png")
for v, i, s, f in items:
    e = {"r": pos[v, "i"], "n": f}; ft = FT.get(v.rstrip("~"), (0, 0)); e["f"] = ft[::-1] if v.endswith("~") else ft
    if s: e["s"] = pos[v, "s"]; e["o"] = [s[1], s[2]]
    J[v] = e
for v, o in globals().get("same", {}).items():
    if "s" in J[o]: J[v]["s"] = J[o]["s"]; J[v]["o"] = J[o]["o"]
json.dump(J, open(OUTD + "px_props.json", "w")); print("소품", len(J), A.size)
# ---- 바닥
def T_(n): return Image.open(f"{P}tile_{n}.png").convert("RGBA")
def F_(k): return Image.open(f"{B}/pixellab/out/f1_tiles/storage_urls_tile_{k}.png").convert("RGBA")
def adj(i, mul=1., sat=1., tint=(1, 1, 1)):
    a = np.array(i, np.float32); g = a[..., :3].mean(-1, keepdims=True); a[..., :3] = np.clip((g + (a[..., :3] - g) * sat) * mul * np.array(tint), 0, 255); return Image.fromarray(a.astype(np.uint8))
def crop26(i): i = i.crop(i.getbbox()); o = Image.new("RGBA", (52, 26)); o.paste(i, (0, 0)); return i.resize((52, 26), 0)
G = [ # 0 풀 1 붉은 마른풀 2 숲 바닥 3 진흙 4 길 5 돌바닥 6 재 7 물
 [T_("grass_a"), T_("grass_b"), T_("grass_a"), T_("gstone_a"), T_("gstone_b"), T_("grass_b")],
 [adj(crop26(F_(k)), m, .55, (1, .93, .85)) for k, m in ((3, .8), (4, .8), (5, .8), (0, 1.05), (3, .74))],
 [adj(crop26(F_(k)), 1.0, .6, (.95, 1, .92)) for k in (6, 7, 8)],
 [T_("mud_a"), T_("mud_b"), T_("mud_c"), T_("mud_d"), T_("mud_a")],
 [adj(T_("dirt_a"), 1.24), adj(T_("dirt_b"), 1.24), adj(T_("mud_a"), 1.3)],
 [adj(T_("cobble_a"), 1.12), adj(T_("cobble_b"), 1.12)],
 [adj(crop26(F_(k)), 1.1, .5) for k in (9, 10, 11)],
 [adj(crop26(F_(k)), .8, .8) for k in (12, 13)]]
N = 16; LW, LH = 52 * N, 26 * N
def ground(G, name):
    o = Image.new("RGB", (LW * 2, LH * 4)); rs = random.Random(4)
    for g, ts in enumerate(G):
        q = Image.new("RGBA", (LW, LH), (0, 0, 0, 255)); pat = {}
        for r in range(-1, 2 * N + 1):
            for c in range(-1, N + 1):
                key = (r % (2 * N), c % N) if r % 2 == 0 else (r % (2 * N), c % N); t = pat.setdefault(key, rs.choice(ts)); q.paste(t, (c * 52 + (26 if r % 2 else 0), r * 13), t)
        a = np.array(q.convert("RGB")); 
        hole = a.max(-1) < 6                                  # 칸 사이 빈 점은 옆 점으로
        for _ in range(3): a[hole] = np.roll(a, 1, 1)[hole]; hole = a.max(-1) < 6
        o.paste(Image.fromarray(a), (g % 2 * LW, g // 2 * LH))
    o.save(OUTD + name); print("바닥", o.size, [int(np.array(o.crop((g % 2 * LW, g // 2 * LH, g % 2 * LW + LW, g // 2 * LH + LH))).mean()) for g in range(8)])
    return o
def W_(k): return (even if k not in (10, 11, 14, 15) else lambda z: z)(crop26(Image.open(f"{B}/pixellab/out/w1_tiles/storage_urls_tile_{k}.png").convert("RGBA")))
def even(i):                                              # 타일 가장자리 테두리를 안쪽 밝기에 맞춤 → 격자가 안 보임
    a = np.array(i).astype(float); yy, xx = np.mgrid[0:26, 0:52]; d = 1 - (abs(xx - 25.5) / 26 + abs(yy - 12.5) / 13); on = a[..., 3] > 0; inn = a[on & (d > .3)][:, :3].mean(0)
    for lo in np.arange(-.1, .3, .04):
        r = on & (d >= lo) & (d < lo + .04)
        if r.any(): a[r, :3] *= .1 + .9 * inn / np.maximum(4, a[r][:, :3].mean(0))
    return Image.fromarray(a.clip(0, 255).astype("uint8"))
def unseam(o, ks):                                        # 이음매 근처는 옮긴 무늬로 흩뜨려 갈아 끼움
    A_ = np.array(o); rs2 = np.random.RandomState(3); nz = np.kron(rs2.rand(LH // 2, LW // 2), np.ones((2, 2))); yy, xx = np.mgrid[0:LH, 0:LW]; u = (xx / 52 + yy / 26) % 1; v = (xx / 52 - yy / 26) % 1
    c = [np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v)), np.minimum(abs(u - .5), abs(v - .5))]
    for g in ks:
        q = A_[g // 2 * LH:g // 2 * LH + LH, g % 2 * LW:g % 2 * LW + LW]; k = q.copy(); f = k.mean(-1); e = np.abs(f - np.roll(f, 1, 1)); sm = max(c, key=lambda z: e[z < .05].mean())
        m_ = sm < .05 + nz * .2; q[m_] = np.roll(np.roll(k, 6, 0), 14, 1)[m_]
    return Image.fromarray(A_)
def soft(i, k): a = np.array(i).astype(float); m = a[a[..., 3] > 0][:, :3].mean(0); a[..., :3] = m + (a[..., :3] - m) * k; return Image.fromarray(a.clip(0, 255).astype("uint8"))      # 무늬 대비를 낮춤(반복이 덜 보이게)
def frost(): return [
 [adj(W_(k), m, .5, (1, 1, 1.02)) for k, m in ((1, .5), (2, .5), (1, .47), (2, .53), (3, .46))],
 [soft(adj(W_(k), m, .6, (.97, 1, 1.06)), .55) for k, m in ((4, .68), (6, .72), (7, .7))],
 [soft(adj(W_(k), m, .7, (.96, 1, 1.08)), .6) for k, m in ((5, .46), (6, .5), (4, .44))],
 [soft(adj(W_(k), 1.1, .5), .55) for k in (8, 9)],
 [adj(T_("dirt_a"), 1.2, .45, (.96, 1, 1.08)), adj(T_("dirt_b"), 1.2, .45, (.96, 1, 1.08)), adj(T_("mud_a"), 1.35, .4, (.96, 1, 1.08))],
 [adj(W_(k), 1.15, .7) for k in (14, 15)], [adj(crop26(F_(k)), 1.1, .4) for k in (9, 10, 11)], [soft(adj(W_(k), 1.1, .75), .5) for k in (10, 11)]]
def grave(): return [
 [adj(T_("grass_a"), .74, .45, (1, .98, 1.08)), adj(T_("grass_b"), .74, .45, (1, .98, 1.08)), adj(T_("grass_a"), .68, .45, (1, .98, 1.08))],
 [soft(adj(W_(k), 1.0, .7), .6) for k in (12, 13)], [soft(adj(W_(k), .8, .7), .6) for k in (12, 13)], [adj(T_("mud_a"), .85, .5, (1, .97, 1.08)), adj(T_("mud_b"), .85, .5, (1, .97, 1.08))],
 [adj(T_("dirt_a"), 1.0, .5, (1, .97, 1.06)), adj(T_("dirt_b"), 1.0, .5, (1, .97, 1.06))], [adj(W_(k), 1.05, .6, (1, 1, 1.03)) for k in (14, 15)], [adj(crop26(F_(k)), .9, .3) for k in (9, 10, 11)], [adj(crop26(F_(k)), .7, .5) for k in (12, 13)]]
ground(G, "px_ground.png")
if "px_cground" not in str(globals().get("_g", "")):
    a_, b_ = unseam(ground(frost(), "px_ground2.png"), (0, 1, 2, 3)), unseam(ground(grave(), "px_ground2.png"), (0, 1, 2)); o = Image.new("RGB", (LW * 4, LH * 4)); o.paste(a_, (0, 0)); o.paste(b_, (LW * 2, 0)); o.save(OUTD + "px_ground2.png")
r = np.random.RandomState(5)
def per(c): m = r.rand(256 // c, 256 // c); m = np.tile(m, (3, 3)); return np.array(Image.fromarray((m * 255).astype(np.uint8)).resize((768, 768), Image.BICUBIC))[256:512, 256:512]
Image.fromarray(np.stack([per(32), per(8), (r.rand(256, 256) * 255).astype(np.uint8)], -1)).save(OUTD + "px_noise.png")
