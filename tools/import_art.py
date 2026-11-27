"""GPT 그림 → 게임 그림 자리(godot/art/<id>.png). 사용: python3 tools/import_art.py <id> <그림파일>
art_spec 의 캔버스·칸·바닥선 수치대로 잘라서, 발끝·바닥 접점이 그림 아래끝에 오게 맞춘다."""
import json, os, sys
from PIL import Image
sys.path.insert(0, os.path.dirname(__file__))
from art_spec import kind, fx_grid, UI, UI_EDGE, WALL_BAND, FLY, fam_of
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

def figures(im, fly=False):
    """4방향 인물을 칸 경계가 아니라 실제 모양(투명 틈)으로 나눠, 각자 384×960 칸에 발끝 y=960·발 가운데 x=192로 다시 놓음.
    GPT가 칸을 조금 넘기거나 발이 바닥선에서 떠 있어도 자동으로 맞춰짐(칸보다 넓으면 비율 유지로 줄임)."""
    a = im.getchannel("A").point(lambda v: 255 if v > 24 else 0)
    W, H = im.size; col = [a.crop((x, 0, x + 1, H)).getbbox() is not None for x in range(W)]
    segs, x = [], 0
    while x < W:
        if col[x]:
            s0 = x
            while x < W and col[x]: x += 1
            segs.append([s0, x])
        x += 1
    segs = [g for g in segs if g[1] - g[0] > 20]
    while len(segs) > 4:                                           # 손가락·무기 끝처럼 떨어진 조각은 가까운 몸에 붙임
        gaps = [segs[i + 1][0] - segs[i][1] for i in range(len(segs) - 1)]; j = gaps.index(min(gaps))
        segs[j] = [segs[j][0], segs[j + 1][1]]; del segs[j + 1]
    if len(segs) != 4: segs = [[i * 384, (i + 1) * 384] for i in range(4)]; print("  ! 4명 분리 실패 → 칸 경계로 자름")
    res = []
    for x0, x1 in segs:
        f = im.crop((x0, 0, x1, H)); b = f.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox(); f = f.crop(b)
        sc = min(1.0, 384 / f.width, 950 / f.height)
        if sc < 1: f = f.resize((max(1, int(f.width * sc)), max(1, int(f.height * sc))), Image.LANCZOS); print(f"  ! 칸보다 커서 {sc:.2f}배로 줄임")
        foot = f.getchannel("A").crop((0, int(f.height * .88), f.width, f.height)).getbbox()
        fx = (foot[0] + foot[2]) / 2 if foot else f.width / 2
        cell = Image.new("RGBA", (384, 960)); px = int(round(192 - fx)); px = max(0, min(384 - f.width, px))
        py = 960 - f.height if not fly else min(960 - f.height, b[1])
        cell.paste(f, (px, py)); res.append(cell)
        print(f"  키 {f.height}px · 폭 {f.width}px")
    return res

def find_hand(cell, d, pose):
    """정렬된 384×960 칸에서 무기 쥘 손(주먹) 위치를 찾음 → [칸 가운데 기준 x, y].
    치켜듦은 가장 높은 점, 나머지는 바라보는 쪽 끝(남·서=왼쪽 끝, 북·동=오른쪽 끝, 캐릭터 오른손)."""
    a = cell.getchannel("A").load(); W, H = cell.size
    pts = [(x, y) for y in range(0, H, 2) for x in range(0, W, 2) if a[x, y] > 40]
    if not pts: return None
    if pose == "swing1":
        top = min(p[1] for p in pts); near = [p for p in pts if p[1] <= top + 50]
        x = sum(p[0] for p in near) / len(near); y = top + 35
    else:
        lo, hi = (620, 780) if pose == "idle" and d in (1, 3) else (420, 900)   # 옆모습 서 있기는 주먹이 허벅지 앞에 있음
        band = [p for p in pts if lo <= p[1] <= hi] or pts
        if d in (0, 1): ex = min(p[0] for p in band); near = [p for p in band if p[0] <= ex + 30]; x = ex + 28
        else: ex = max(p[0] for p in band); near = [p for p in band if p[0] >= ex - 30]; x = ex - 28
        y = sum(p[1] for p in near) / len(near) + (25 if pose == "idle" and d in (0, 2) else 0)   # 정면·뒷모습 서 있기는 손목이 잡혀 주먹 쪽으로 내림
    return [int(round(x - 192)), int(round(y))]

def run(k, path):
    v = S[k]; t = kind(k); im = Image.open(path).convert("RGBA")
    out = None
    if t in ("char4", "boss4"):
        im = fit(im, 1536, 1024)
        out = Image.new("RGBA", (384 * 4, 960))
        figs = figures(im, fam_of(k) in FLY)
        for i, c in enumerate(figs): out.paste(c, (i * 384, 0), c)
        if k.startswith(("base_", "cls_")) and "_t" in k or k.startswith("base_"):
            pose = k.rsplit("_", 1)[1]
            hs = [find_hand(c, i, pose) for i, c in enumerate(figs)]
            if all(hs): v["hand"] = hs; json.dump(S, open(os.path.join(root, "slots.json"), "w"), ensure_ascii=False, indent=1); print("  손 위치", hs)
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
