# 플레이 테스트 사진을 테스트마다 한 장으로 묶기: python3 tools/pt_sheet.py <결과폴더>
import sys, os
from PIL import Image, ImageDraw, ImageFont
root = sys.argv[1]
try: font = ImageFont.truetype("/usr/share/fonts/truetype/nanum/NanumGothicBold.ttf", 26)
except Exception: font = ImageFont.load_default()
for t in sorted(os.listdir(root)):
    d = os.path.join(root, t)
    if not os.path.isdir(d): continue
    fs = sorted(f for f in os.listdir(d) if f.endswith(".png") and not f.startswith("sheet"))
    if not fs: continue
    W, H = 800, 360; cols = 2 if len(fs) <= 4 else 3
    rows = (len(fs) + cols - 1) // cols
    out = Image.new("RGB", (W * cols, H * rows), (20, 20, 20))
    for i, f in enumerate(fs):
        im = Image.open(os.path.join(d, f)).convert("RGB").resize((W, H))
        ImageDraw.Draw(im).text((10, 8), f[:-4], fill=(255, 230, 120), font=font, stroke_width=3, stroke_fill=(0, 0, 0))
        out.paste(im, ((i % cols) * W, (i // cols) * H))
    out.save(os.path.join(root, t + ".jpg"), quality=82)
