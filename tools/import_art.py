"""GPT 그림 → 게임 그림 자리(godot/art/<id>.png). 사용: python3 tools/import_art.py <id> <그림파일>
art_spec 의 캔버스·칸·바닥선 수치대로 잘라서, 발끝·바닥 접점이 그림 아래끝에 오게 맞춘다."""
import json, os, sys
from PIL import Image
sys.path.insert(0, os.path.dirname(__file__))
from art_spec import kind, fx_grid, UI, UI_EDGE, WALL_BAND
root = os.path.join(os.path.dirname(__file__), "..", "godot", "art")
S = json.load(open(os.path.join(root, "slots.json")))

def fit(im, w, h):
    return im if im.size == (w, h) else im.convert("RGBA").resize((w, h), Image.LANCZOS)

def trim_x(im):
    """가로로만 투명 여백 잘라내기(세로는 바닥선 유지)"""
    b = im.getchannel("A").point(lambda a: 255 if a > 16 else 0).getbbox()
    return im if not b else im.crop((b[0], 0, b[2], im.height))

def cells(im, cols, rows, cw, ch):
    return [im.crop((c * cw, r * ch, (c + 1) * cw, (r + 1) * ch)) for r in range(rows) for c in range(cols)]

def run(k, path):
    v = S[k]; t = kind(k); im = Image.open(path).convert("RGBA")
    out = None
    if t in ("char4", "boss4"):
        im = fit(im, 1536, 1024)
        cs = [c.crop((0, 0, 384, 960)) for c in cells(im, 4, 1, 384, 1024)]       # 발끝 y=960 → 아래끝
        out = Image.new("RGBA", (384 * 4, 960))
        for i, c in enumerate(cs): out.paste(c, (i * 384, 0))
        out = out.resize((160 * 4, 400), Image.LANCZOS)
    elif t == "weapon":
        im = fit(im, 1024, 1536); b = im.getchannel("A").point(lambda a: 255 if a > 16 else 0).getbbox()   # 위끝~아래끝 = 무기 길이(손잡이 비율 기준)
        im = im.crop(b) if b else im; out = im.resize((max(8, im.width // 3), max(8, im.height // 3)), Image.LANCZOS)
    elif t == "icon":
        im = fit(im, 1024, 1024); w, h = v["size"][0] // 128, v["size"][1] // 128; cell = 960 // max(w, h)
        bw, bh = w * cell, h * cell
        out = im.crop(((1024 - bw) // 2, (1024 - bh) // 2, (1024 + bw) // 2, (1024 + bh) // 2)).resize((w * 128, h * 128), Image.LANCZOS)
    elif t == "floor":
        out = fit(im, 1024, 1024).convert("RGB")
    elif t == "wall":
        out = fit(im, 1024, 1024).crop((0, WALL_BAND[0], 1024, WALL_BAND[1])).convert("RGB")
    elif t == "object":
        im = fit(im, 1024, 1024).crop((0, 0, 1024, 980)); im = trim_x(im)
        b = im.getchannel("A").getbbox(); out = im.crop((0, b[1] if b else 0, im.width, im.height))
        out = out.resize((max(8, out.width // 2), max(8, out.height // 2)), Image.LANCZOS)
    elif t == "struct":
        im = fit(im, 1536, 1024).crop((0, 0, 1536, 990)); im = trim_x(im)
        b = im.getchannel("A").getbbox(); out = im.crop((0, b[1] if b else 0, im.width, im.height))
        out = out.resize((max(8, out.width // 2), max(8, out.height // 2)), Image.LANCZOS)
    elif t == "chunks6":
        im = fit(im, 1536, 1024); cs = [c.crop((0, 0, 512, 488)) for c in cells(im, 3, 2, 512, 512)]
        out = Image.new("RGBA", (512 * 6, 488))
        for i, c in enumerate(cs): out.paste(c, (i * 512, 0))
        out = out.resize((256 * 6, 244), Image.LANCZOS)
    elif t == "fx":
        n = v["frames"]; c, r, cw, ch = fx_grid(n)
        im = fit(im, c * cw, r * ch); cs = cells(im, c, r, cw, ch)[:n]
        out = Image.new("RGBA", (cw * n, ch))
        for i, x in enumerate(cs): out.paste(x, (i * cw, 0))
        out = out.resize((cw * n // 2, ch // 2), Image.LANCZOS)
    elif t == "logo":
        out = fit(im, 1536, 1024).crop((68, 282, 1468, 742))
    elif t == "bg":
        out = fit(im, 1536, 1024).crop((0, 167, 1536, 857)).convert("RGB").resize((2400, 1078), Image.LANCZOS)
    elif t == "ui":
        cv, box, sl, _ = UI[k]
        im = fit(im, *cv); x0 = (cv[0] - box[0]) // 2; y0 = (cv[1] - box[1]) // 2
        out = im.crop((x0, y0, x0 + box[0], y0 + box[1])); sc = .5
        out = out.resize((int(box[0] * sc), int(box[1] * sc)), Image.LANCZOS)
        if sl: v["slice"] = int(sl * sc); v["edge"] = UI_EDGE[k]; json.dump(S, open(os.path.join(root, "slots.json"), "w"), ensure_ascii=False, indent=1)
    out.save(os.path.join(root, k + ".png"))
    print(k, t, out.size)

if __name__ == "__main__":
    run(sys.argv[1], sys.argv[2])
