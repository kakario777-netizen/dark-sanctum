"""고른 그림만 모아 게임용으로 다듬기 → pixellab/pick/<id>.png (자르기·빈칸 칠하기·로고 만들기, 크레딧 없음)"""
import os, glob, random, re
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
B = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); O = f"{B}/pixellab/out"; P = f"{B}/pixellab/pick"
os.makedirs(P, exist_ok=True)
def ld(n):
    p = f"{O}/{n}"; f = [p + "/image.png"] if os.path.exists(p + "/image.png") else sorted(glob.glob(p + "/*.png"))
    return Image.open(f[0]).convert("RGBA")
def trim(i): return i.crop(i.getchannel("A").point(lambda v: 255 if v > 20 else 0).getbbox())
def sv(n, i): i.save(f"{P}/{n}.png"); return i
R2 = {"tent_heal", "palisade", "minimap", "stump_seat", "dummy", "log", "tree_rune", "pine_a", "grass_b", "rock_d"}
R3 = {"pine_b", "oak_a", "willow", "cliff_a", "rock_b"}
V1 = "tent_a tent_b wagon forge anvil stall stash campfire camp_pot bench torch lantern banner rack sign firewood sacks totem chest gchest crate barrel urn bones cage corpse shrine well wp cairn bportal rportal pine_c dead_a dead_b bush_a bush_b rock_a rock_c stump grass_a fern shroom chest_open gchest_open barrel_open ico_hp ico_mp ico_portal ico_inv ico_char ico_skill ico_quest ico_opt ico_axe ico_x ico_plus ico_gold title_emblem win_header btn_small win_tab btn_menu_b".split()
for n in V1: sv(n, trim(ld("v1_" + n)))
for n in R2: sv(n, trim(ld("v2_" + n)))
for n in R3: sv(n, trim(ld("v3_" + n)))
sv("gate", trim(ld("v5_gate")))
sv("palisade_b", trim(ld("v2_palisade")).transpose(Image.FLIP_LEFT_RIGHT)); sv("gate_b", trim(ld("v5_gate")).transpose(Image.FLIP_LEFT_RIGHT))
def halves(i):                       # 한 장에 두 개로 나온 것 → 오른쪽(넓은) 것만
    a = i.getchannel("A"); cols = [a.crop((x, 0, x + 1, i.height)).getbbox() is not None for x in range(i.width)]
    runs = []; s = None
    for x, c in enumerate(cols + [False]):
        if c and s is None: s = x
        if not c and s is not None: runs.append((x - s, s, x)); s = None
    _, x0, x1 = max(runs); return trim(i.crop((x0, 0, x1, i.height)))
sv("btn_menu", halves(ld("v1_btn_menu"))); sv("select_slot", halves(ld("v1_select_slot")))
def fill_in(i, col, m):              # 테두리 안쪽을 평평한 어두운 색으로
    d = ImageDraw.Draw(i); d.rectangle((m, m, i.width - m - 1, i.height - m - 1), fill=col); return i
sv("win_cell", fill_in(trim(ld("v2_win_cell")), (13, 12, 12, 255), 6))
def flood_under(i, col):             # 안쪽 투명 구멍 채우기(바깥 투명은 그대로)
    a = i.getchannel("A").point(lambda v: 255 if v > 20 else 0); q = Image.new("L", (i.width + 2, i.height + 2), 0); q.paste(a, (1, 1))
    ImageDraw.floodfill(q, (0, 0), 128); inn = q.crop((1, 1, i.width + 1, i.height + 1)).point(lambda v: 255 if v == 0 else 0)
    bg = Image.new("RGBA", i.size, (0, 0, 0, 0)); bg.paste(col, (0, 0), inn); bg.alpha_composite(i); return bg
sv("win_frame", trim(ld("v1_win_frame")))
sv("panel_box", flood_under(trim(ld("v1_panel_box")), (20, 18, 17, 255)))
for n, r in (("ring_orb", 0), ("ring_attack", 22), ("ring_skill", 15)):
    i = trim(ld("v1_" + n))
    if r: c = (i.width // 2, i.height // 2); ImageDraw.Draw(i).ellipse((c[0] - r, c[1] - r, c[0] + r, c[1] + r), fill=(16, 14, 14, 255), outline=(0, 0, 0, 255))
    sv(n, i)
# 창 바탕: 목록 칸 안쪽 가죽을 어둡게 이어 붙임
s = trim(halves(ld("v1_select_slot"))); t = s.crop((10, 10, s.width - 10, s.height - 10)); W = Image.new("RGBA", (256, 192))
for y in range(0, 192, t.height):
    for x in range(0, 256, t.width): W.paste(t if (x // t.width + y // t.height) % 2 == 0 else t.transpose(Image.ROTATE_180), (x, y))
sv("win_pane", W.convert("RGB").point(lambda v: int(v * .32)).convert("RGBA"))
# 불길: 벽돌 위 불만
def strip(dst, src, box=None):
    fs = sorted(glob.glob(f"{O}/{src}/*images_*.png"), key=lambda f: int(re.findall(r"\d+", f)[-1]))[1:]
    im = [Image.open(f).convert("RGBA") for f in fs]
    if box is None: a = im[0].getchannel("A")
    if box is None:
        for f in im[1:]: a = ImageChops.lighter(a, f.getchannel("A"))
        box = a.getbbox()
    w, h = box[2] - box[0], box[3] - box[1]; o = Image.new("RGBA", (w * len(im), h))
    for k, f in enumerate(im): o.paste(f.crop(box), (k * w, 0))
    sv(dst, o); print(dst, len(im), (w, h))
strip("title_fire_anim", "v1_title_fire_anim", (0, 0, 256, 67))
for n in ("campfire", "torch", "bportal", "rportal"): strip(n + "_anim", f"s1_{n}_anim")
# 주인공 키(60칸) 기준으로 도트를 다시 찍은 것(tools/px_scale.json)으로 바꿔 넣기
import json
for n in json.load(open(f"{B}/tools/px_scale.json")): sv(n, trim(ld("s1_" + n)))
for n in ("palisade", "gate"): sv(n + "_b", trim(ld("s1_" + n)).transpose(Image.FLIP_LEFT_RIGHT))
# 타이틀 배경: 화면 비율(2340x1080)로 아래쪽 위주 자르기
b = ld("v2_title_bg_b"); h = round(600 * 1080 / 2340); sv("title_bg", b.crop((0, 432 - h, 600, 432))); 
b = ld("v1_select_bg_a1"); sv("select_bg_a1", b)
# 바닥 타일
N = ["mud_a", "mud_b", "mud_c", "mud_d", "straw_a", "straw_b", "straw_c", "straw_d", "grass_a", "grass_b", "gstone_a", "gstone_b", "dirt_a", "dirt_b", "cobble_a", "cobble_b"]
def norim(i):                        # 가장자리 어두운 테를 안쪽 도트로 덮어 격자선 없애기
    o = i.copy(); q = i.load(); r = o.load(); w, h = i.size; cx, cy = (w - 1) / 2, (h - 1) / 2; rnd = random.Random(1)
    for y in range(h):
        for x in range(w):
            if not q[x, y][3]: continue
            e = abs(x - cx) / 26 + abs(y - cy) / 13
            if e > .80:
                k = rnd.uniform(.45, .74) / e; r[x, y] = q[int(round(cx + (x - cx) * k)), int(round(cy + (y - cy) * k))][:3] + (255,)
    return o
for k, n in enumerate(N): sv("tile_" + n, norim(Image.open(f"{O}/v5_tiles/storage_urls_tile_{k}.png").convert("RGBA").crop((0, 13, 52, 39))))
# 로고: 달군 쇠 글자
random.seed(4); f = ImageFont.truetype(f"{B}/godot/fonts/NanumMyeongjo-ExtraBold.ttf", 84); f1 = 0
m = Image.new("L", (330, 110), 0); d = ImageDraw.Draw(m); x = 14
for ch in "엠버폴": d.text((x, 4), ch, font=f, fill=255, stroke_width=2, stroke_fill=255); x += 102
m = m.point(lambda v: 255 if v > 120 else 0); bb = m.getbbox(); m = m.crop((bb[0] - 4, bb[1] - 4, bb[2] + 4, bb[3] + 6)); w, h = m.size; px = m.load()
L = Image.new("RGBA", (w, h)); q = L.load(); ramp = [(196, 190, 178), (150, 143, 134), (112, 104, 98), (84, 74, 70), (92, 50, 34), (150, 66, 26), (214, 104, 30)]
crack = Image.new("L", (w, h), 0); c = ImageDraw.Draw(crack)
for _ in range(34):
    X, Y = random.randrange(w), random.randrange(h // 4, h)
    for _ in range(random.randrange(3, 7)):
        nx, ny = X + random.randint(-5, 5), Y + random.randint(-2, 7); c.line((X, Y, nx, ny), fill=255); X, Y = nx, ny
ck = crack.load()
for y in range(h):
    for x in range(w):
        if not px[x, y]: continue
        t = y / h * (len(ramp) - 1) + random.uniform(-.35, .35); col = ramp[max(0, min(len(ramp) - 1, round(t)))]
        if y and not px[x, y - 1] or x and not px[x - 1, y]: col = tuple(min(255, v + 46) for v in col)
        elif y < h - 1 and not px[x, y + 1] or x < w - 1 and not px[x + 1, y]: col = tuple(int(v * .5) for v in col)
        elif ck[x, y]: col = (255, 170, 60) if y > h * .55 else (40, 26, 22)
        q[x, y] = col + (255,)
ol = m.filter(ImageFilter.MaxFilter(5)); base = Image.new("RGBA", (w, h)); base.paste((10, 6, 5, 255), (0, 0), ol); base.alpha_composite(L); sv("title_logo", base); print("logo", base.size)

# 치유사 천막 구멍: 지붕 천의 작은 구멍이 글자처럼 보여 옆 천 색으로 메움
i = Image.open(f"{P}/tent_heal.png").convert("RGBA"); q = i.load(); w, h = i.size; seen = set(); n = 0
for y in range(h):
    for x in range(w):
        if q[x, y][3] > 20 or (x, y) in seen: continue
        st = [(x, y)]; seen.add((x, y)); g = []; edge = False
        while st:
            a, b = st.pop(); g.append((a, b))
            for u, v in ((a+1, b), (a-1, b), (a, b+1), (a, b-1)):
                if not (0 <= u < w and 0 <= v < h): edge = True; continue
                if q[u, v][3] <= 20 and (u, v) not in seen: seen.add((u, v)); st.append((u, v))
        if not edge and len(g) < 60 and min(a for a, _ in g) > w * .4:
            n += 1
            for a, b in g: q[a, b] = (74, 26, 32, 255)
for y in range(57, 86):               # 찢어진 천 끝의 검은 선이 글자처럼 보임 → 어두운 천 색
    for x in range(78, 117):
        if q[x, y][3] > 20 and sum(q[x, y][:3]) < 90: q[x, y] = (66, 26, 31, 255)
i.save(f"{P}/tent_heal.png"); print("천막 구멍", n)
