"""고른 그림으로 조립한 화면 미리보기(인트로·모닥불·마을). 도트 1칸 = 화면 5px 기준으로 크게."""
import os, random, sys, math
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
B = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); P = f"{B}/pixellab/pick/"; OUT = sys.argv[1]
L = lambda n: Image.open(P + n + ".png").convert("RGBA")
def fr(n, k, c=8): i = L(n + "_anim"); w = i.width // c; return i.crop((k * w, 0, k * w + w, i.height))
def hero(t, d, a="idle", f=0):
    i = Image.open(f"{B}/godot/art/px_bar_t{t}_{a}.png").convert("RGBA"); c = i.height // 8; h = i.crop((f * c, d * c, f * c + c, d * c + c)); return h.crop(h.getbbox())
F = lambda s, e=True: ImageFont.truetype(f"{B}/godot/fonts/NanumMyeongjo-{'ExtraBold' if e else 'Bold'}.ttf", s)
def nine(i, w, h, m):
    o = Image.new("RGBA", (w, h)); X = [(0, m, 0, m), (m, i.width - m, m, w - m), (i.width - m, i.width, w - m, w)]; Y = [(0, m, 0, m), (m, i.height - m, m, h - m), (i.height - m, i.height, h - m, h)]
    for a, b, c, d in X:
        for e, f, g, k in Y: 
            s = i.crop((a, e, b, f))
            for x in range(c, d, s.width):
                for y in range(g, k, s.height): o.paste(s.crop((0, 0, min(s.width, d - x), min(s.height, k - y))), (x, y))
    return o
def light(o, pts, amb):
    m = Image.new("RGB", (o.width // 4, o.height // 4), amb)
    for x, y, r, c in pts:
        g = Image.new("RGB", m.size); d = ImageDraw.Draw(g)
        for k in range(24): q = (1 - k / 24) * r / 4; a = (k / 24) ** 1.3; d.ellipse((x / 4 - q, y / 4 - q * .62, x / 4 + q, y / 4 + q * .62), fill=tuple(int(v * a) for v in c))
        m = ImageChops.add(m, g)
    m = m.filter(ImageFilter.GaussianBlur(3)).resize(o.size, Image.BILINEAR); return ImageChops.multiply(o.convert("RGB"), m).convert("RGBA")
import json
def npc(k, d):
    v = json.load(open(f"{B}/pixellab/npc1_pick.json"))[k]; i = Image.open(f"{B}/pixellab/out/npc1_{k}_{v}/c_rotation_urls_{d}.png").convert("RGBA"); return i.crop(i.getbbox())
def title():
    W, H = 600, 277; o = L("title_bg"); lg = L("title_logo"); x = (W - lg.width) // 2; y = 24
    f = fr("title_fire", 3); f = f.resize((f.width, f.height)); o.alpha_composite(f, ((W - f.width) // 2, y + lg.height - f.height + 2)); o.alpha_composite(lg, (x, y))
    o = o.resize((W * 4, H * 4), 0); b = nine(L("btn_menu"), 170, 32, 12).resize((680, 128), 0); d = ImageDraw.Draw(o)
    for k, t in enumerate(["시작", "설정", "나가기"]):
        yy = 590 + k * 152; o.alpha_composite(b, (1200 - 340, yy)); d.text((1200, yy + 62), t, font=F(50), fill=(238, 212, 160), anchor="mm", stroke_width=4, stroke_fill=(10, 6, 5))
    return o
def ground(W, H, pick, oy=0):
    o = Image.new("RGBA", (W, H), (12, 11, 10, 255))
    for s in range(-2, (W + 2 * H) // 26 + 4):
        for t in range(-W // 26 - 4, (2 * H) // 26 + 6):
            x = (s - t) * 26; y = (s + t) * 13 + oy
            if -60 < x < W + 10 and -30 < y < H + 10: o.alpha_composite(L2(pick(s, t, x + 26, y + 13)), (x, y)) if x >= 0 and y >= 0 else o.paste(L2(pick(s, t, x + 26, y + 13)), (x, y), L2(pick(s, t, x + 26, y + 13)))
    return o
_c = {}
def L2(n):
    if n not in _c: _c[n] = L("tile_" + n)
    return _c[n]
def rnd(s, t, l): return l[(s * 73 ^ t * 191 ^ (s * t * 7)) % len(l)]
def shade(o, x, y, w): 
    s = Image.new("RGBA", o.size); ImageDraw.Draw(s).ellipse((x - w * .46, y - w * .15, x + w * .46, y + w * .13), fill=(0, 0, 0, 120)); o.alpha_composite(s)
def place(o, items):
    for x, y, i, sh in sorted(items, key=lambda q: q[1]):
        i = L(i) if isinstance(i, str) else i
        if sh: shade(o, x, y - 3, i.width)
        q = Image.new("RGBA", o.size); q.paste(i, (int(x - i.width / 2), int(y - i.height)), i); o.alpha_composite(q)
def camp():
    W, H = 600, 277; random.seed(3); cx, cy = 300, 172
    o = ground(W, H, lambda s, t, x, y: rnd(s, t, ["mud_a", "mud_b", "mud_c", "dirt_a", "mud_d"]) if ((x - cx) / 230) ** 2 + ((y - cy) / 105) ** 2 < 1 else rnd(s, t, ["grass_a", "grass_b", "gstone_a"]))
    it = [(cx, cy + 16, fr("campfire", 2), 0)]
    for a in (200, 236, 304, 340): 
        b = L("bench"); b = b if a > 270 else b.transpose(Image.FLIP_LEFT_RIGHT); it.append((cx + math.cos(math.radians(a)) * 138, cy + math.sin(math.radians(a)) * 62 + 18, b, 1))
    it.append((cx - 62, cy + 38, hero(1, 2), 1))
    for x, y, n in [(20, 120, "pine_a"), (70, 92, "dead_a"), (128, 78, "pine_b"), (196, 60, "pine_a"), (262, 52, "willow"), (338, 54, "pine_b"), (404, 62, "pine_a"), (470, 80, "dead_a"), (532, 96, "pine_b"), (584, 128, "pine_a"), (12, 236, "pine_b"), (590, 240, "pine_a"), (60, 268, "bush_a"), (540, 270, "rock_a"), (66, 190, "stump"), (520, 206, "log"), (150, 262, "grass_b"), (440, 264, "fern"), (180, 120, "grass_a"), (420, 118, "shroom")]: it.append((x, y, n, 1))
    place(o, it); return light(o, [(cx, cy + 6, 210, (255, 176, 104))], (66, 63, 80)).resize((W * 4, H * 4), 0)
def town():
    W, H = 780, 360; cx, cy = 390, 190; road = lambda x, y: abs((y - cy) - (x - cx) * .5) < 24 and x > cx
    o = ground(W, H, lambda s, t, x, y: rnd(s, t, ["cobble_a", "cobble_b"]) if road(x, y) or ((x - cx) / 100) ** 2 + ((y - cy) / 50) ** 2 < 1 else rnd(s, t, ["mud_a", "mud_b", "straw_a", "mud_c", "dirt_b", "mud_d", "mud_a", "mud_b"]) if ((x - cx) / 370) ** 2 + ((y - cy) / 165) ** 2 < 1 else rnd(s, t, ["grass_a", "grass_b", "gstone_b"]), -9)
    it = [(cx, cy + 16, fr("campfire", 5), 0), (cx - 64, cy + 34, hero(1, 1), 1)]
    for x, y, n in [(138, 158, "tent_a"), (300, 118, "tent_heal"), (476, 112, "stall"), (624, 150, "forge"), (574, 166, "anvil"), (694, 178, "rack"), (112, 250, "wagon"), (150, 292, "sacks"), (500, 176, "stash"), (300, 192, "bench"), (338, 232, "stump_seat"), (236, 178, "camp_pot"), (392, 104, "banner"), (548, 116, "torch"), (226, 128, "torch"), (56, 176, "firewood"), (398, 312, "wp"), (32, 128, "pine_a"), (12, 232, "pine_b"), (752, 118, "pine_a"), (706, 92, "dead_a"), (40, 330, "bush_a"), (166, 326, "barrel"), (190, 334, "barrel"), (222, 332, "crate"), (690, 316, "gate_b"), (600, 344, "palisade_b"), (762, 226, "totem"), (208, 74, "pine_b"), (566, 62, "pine_b"), (88, 86, "dead_b"), (640, 66, "pine_a"), (72, 290, "grass_b"), (300, 330, "grass_a"), (332, 62, "pine_a"), (428, 56, "oak_a"), (626, 226, "sign"), (74, 344, "rock_a"), (268, 280, "dummy"), (520, 300, "well"), (740, 344, "bush_b")]: it.append((x, y, n, n not in ("wp", "grass_a", "grass_b")))
    for x, y, k, d in [(352, 146, "healer", "south"), (596, 184, "smith", "south-west"), (452, 138, "gambler", "south"), (560, 232, "captain", "south-west"), (212, 234, "caravan", "south-east"), (452, 206, "elder", "south-west")]: it.append((x, y, npc(k, d), 1))
    place(o, it); return light(o, [(cx, cy + 6, 300, (232, 160, 98)), (548, 52, 110, (190, 110, 50)), (616, 122, 110, (200, 116, 52)), (226, 66, 100, (170, 100, 46)), (398, 294, 70, (40, 90, 110))], (112, 108, 122)).resize((W * 3, H * 3), 0)
for n, f in (("인트로", title), ("모닥불", camp), ("마을", town)): f().convert("RGB").save(f"{OUT}/{n}.png")
