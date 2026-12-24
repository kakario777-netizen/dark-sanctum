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
    if n.rstrip("~") in ("wall", "arch", "rail"):         # 기울인 담: 밑선에서 오른쪽 뒤로 눕힘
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
 [adj(crop26(F_(k)), 1.0, .6, (.95, 1, .92)) for k in (6, 7, 8)] + [adj(T_("mud_c"), .85)],
 [T_("mud_a"), T_("mud_b"), T_("mud_c"), T_("mud_d"), T_("mud_a"), T_("straw_a")],
 [adj(T_("dirt_a"), 1.24), adj(T_("dirt_b"), 1.24), adj(T_("mud_a"), 1.3)],
 [adj(T_("cobble_a"), 1.12), adj(T_("cobble_b"), 1.12)],
 [adj(crop26(F_(k)), 1.1, .5) for k in (9, 10, 11)],
 [adj(crop26(F_(k)), .8, .8) for k in (12, 13)]]
N = 16; LW, LH = 52 * N, 26 * N; o = Image.new("RGB", (LW * 2, LH * 4)); rs = random.Random(4)
for g, ts in enumerate(G):
    q = Image.new("RGBA", (LW, LH), (0, 0, 0, 255)); pat = {}
    for r in range(-1, 2 * N + 1):
        for c in range(-1, N + 1):
            key = (r % (2 * N), c % N) if r % 2 == 0 else (r % (2 * N), c % N); t = pat.setdefault(key, rs.choice(ts)); q.paste(t, (c * 52 + (26 if r % 2 else 0), r * 13), t)
    a = np.array(q.convert("RGB")); 
    hole = a.max(-1) < 6                                  # 칸 사이 빈 점은 옆 점으로
    for _ in range(3): a[hole] = np.roll(a, 1, 1)[hole]; hole = a.max(-1) < 6
    o.paste(Image.fromarray(a), (g % 2 * LW, g // 2 * LH))
o.save(OUTD + "px_ground.png"); print("바닥", o.size, [int(np.array(o.crop((g % 2 * LW, g // 2 * LH, g % 2 * LW + LW, g // 2 * LH + LH))).mean()) for g in range(8)])
r = np.random.RandomState(5)
def per(c): m = r.rand(256 // c, 256 // c); m = np.tile(m, (3, 3)); return np.array(Image.fromarray((m * 255).astype(np.uint8)).resize((768, 768), Image.BICUBIC))[256:512, 256:512]
Image.fromarray(np.stack([per(32), per(8), (r.rand(256, 256) * 255).astype(np.uint8)], -1)).save(OUTD + "px_noise.png")
