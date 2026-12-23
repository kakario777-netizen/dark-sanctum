"""생성한 그림 검수용 모음판. python3 tools/px_sheet.py <출력.png> <폭> <배율> id=한글이름 ...  (pixellab/out/v1_<id>)"""
import sys, glob, os
from PIL import Image, ImageDraw, ImageFont
B = os.path.join(os.path.dirname(__file__), "..")
F = ImageFont.truetype(os.path.join(B, "godot/fonts/NanumMyeongjo-Bold.ttf"), 20)
def load(i):
    if i == "hero": return Image.open(f"{B}/godot/art/px_bar_t1_idle.png").convert("RGBA").crop((0, 0, 64, 64))
    if os.path.exists(f"{B}/pixellab/pick/{i}.png"): return Image.open(f"{B}/pixellab/pick/{i}.png").convert("RGBA")
    p = f"{B}/pixellab/out/{i if i.startswith('v') and i[1].isdigit() else 'v1_' + i}"
    f = [p + "/image.png"] if os.path.exists(p + "/image.png") else sorted(glob.glob(p + "/*.png"))
    return Image.open(f[0]).convert("RGBA") if f else None
def sheet(out, W, k, items):
    x = y = 16; rh = 0; pos = []
    for it in items:
        i, n = it.split("="); im = load(i)
        if im is None: print("없음", i); continue
        im = im.resize((im.width * k, im.height * k), 0); w = max(im.width, int(F.getlength(n))) + 16
        if x + w > W: x = 16; y += rh + 44; rh = 0
        pos.append((im, n, x, y, w)); x += w + 12; rh = max(rh, im.height)
        row = y
        for a in range(len(pos)): pass
    rows = {}
    for p in pos: rows[p[3]] = max(rows.get(p[3], 0), p[0].height)
    o = Image.new("RGBA", (W, y + rh + 50), (66, 60, 50, 255)); d = ImageDraw.Draw(o)
    for im, n, x, y, w in pos:
        o.alpha_composite(im, (x + (w - im.width) // 2, y + rows[y] - im.height))
        d.text((x + (w - F.getlength(n)) / 2, y + rows[y] + 6), n, font=F, fill=(240, 205, 140))
    o.convert("RGB").save(out); print(out, o.size)
if __name__ == "__main__": sheet(sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4:])
