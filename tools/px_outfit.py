"""가죽(1) 무기 동작에서 옷만 다른 갑옷으로 갈아입힘 (/transfer-outfit-v2, 64칸 15장씩). 동작·무기가 가죽과 똑같음.
사용: job <갑옷들> <무기|동작,…|all> [방향 번호들]  → pixellab/job.json  /  build <갑옷>  → 게임 시트"""
import base64, io, json, os, sys
import numpy as np
from PIL import Image
B = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); A = f"{B}/godot/art/"; S = json.load(open(A + "slots.json"))
VIEW = ["seen from the front", "seen from the front, turned to the lower right", "seen from the side, facing right", "seen from behind, turned to the upper right", "seen exactly from behind"]
WEAR = {0: "bare chest, bare back, bare arms, bare legs and bare feet, only short blue-grey cloth shorts with a thin brown belt. No vest, no bracers, no trousers, no boots", 2: "dark brown leather tunic with steel chainmail sleeves on the shoulders, one round steel shoulder plate, chainmail hem at the waist, brown bracers, dark trousers, brown boots", 3: "full dark blue-grey steel plate armor, big round steel shoulder plates, steel gauntlets and steel boots, steel helmet with two bone-colored horns"}
def cells(key, d):
    s = S[key]; im = Image.open(A + key + ".png").convert("RGBA"); c = s["cell"]; return [im.crop((x * c, d * c, x * c + c, d * c + c)) for x in range(s["frames"])]
def box(f):                                        # 몸이 한가운데 오는 64칸: 살빛·옷·머리 덩이의 가운데(무기 쇠·궤적 빼고)
    a = np.array(f).astype(int); c = f.width; m = (a[..., 3] > 0) & ~((a[..., :3].max(-1) - a[..., :3].min(-1) < 42) & (a[..., :3].max(-1) > 88)) & ~((a[..., 0] > 225) & (a[..., 2] < 150) & (a[..., 1] > 150))
    from scipy import ndimage
    core = ndimage.binary_opening(m, np.ones((7, 7))); yy, xx = np.nonzero(core if core.any() else m); cx = (xx.min() + xx.max() + 1) // 2; cy = (yy.min() + yy.max() + 1) // 2
    return int(np.clip(cx - 32, 0, c - 64)), int(np.clip(cy - 32, 0, c - 64))
FIX = {("px_bar_g1_sword2_attack", 1, 3): 4}           # 몸 찾기가 빗나간 장면: 옆 장면의 자리를 씀
def bx_(k, d, x): return box(cells(k, d)[FIX.get((k, d, x), x)])
def b64(im): z = io.BytesIO(); im.save(z, "PNG"); return {"base64": base64.b64encode(z.getvalue()).decode()}
def lst(names):                                    # (키, 장면) 차례. fx는 나중에 코드로 다시 만듦
    ks = [k for k in sorted(S) if k.startswith("px_bar_g1_") and not k.endswith("_fx") and (names == ["all"] or k[10:] in names)]
    return [(k, x) for k in ks for x in range(S[k]["frames"]) if x == use(k, x)]
def use(k, x):                                     # 숨쉬기·함성은 두 장에 한 장만 뽑음 (크레딧 아끼기). 빠진 장면은 앞 장면을 씀
    return x // 2 * 2 if k.endswith(("_breathe", "_cast")) else x
def uniq(d, L):                                    # 똑같은 장면은 한 번만
    seen = {}; out = []
    for k, x in L:
        f = cells(k, d)[x]; b = bx_(k, d, x); h = f.crop((*b, b[0] + 64, b[1] + 64)).tobytes()
        if h not in seen: seen[h] = 1; out.append((k, x))
    return out
if __name__ == "__main__" and sys.argv[1] == "job":
    T = []; idx = {}; DONE = []
    for n in os.listdir(f"{B}/pixellab/out"):       # 이미 뽑아 둔 것은 빼기
        if n.startswith("o") and n[1:2] in "0123" and n[2:3] == "_" and os.path.exists(f"{B}/pixellab/outfit_index.json"): DONE += [[int(n[1]), int(n[3]), k, x] for k, x in json.load(open(f"{B}/pixellab/outfit_index.json")).get(n.replace(".png", ""), [])]
    for t in map(int, sys.argv[2].split(",")):
        for d in (range(5) if len(sys.argv) < 5 else map(int, sys.argv[4].split(","))):
            L = [q for q in uniq(d, lst(sys.argv[3].split(","))) if [t, d, q[0], q[1]] not in DONE]; ref = cells(f"px_bar_t{t}_idle", d)[0]
            for i in range(0, len(L), 15):
                g = L[i:i + 15]; g += g[:1] if len(g) == 1 else []; fr = []
                for k, x in g: f = cells(k, d)[x]; bx = bx_(k, d, x); fr.append(f.crop((*bx, bx[0] + 64, bx[1] + 64)))
                n = f"o{t}_{d}_" + g[0][0][10:] + f"_{g[0][1]}"; idx[n] = g
                T.append({"name": n, "path": "/transfer-outfit-v2", "body": {"reference_image": {"image": b64(ref), "size": {"width": 64, "height": 64}}, "frames": [{"image": b64(f), "size": {"width": 64, "height": 64}} for f in fr], "image_size": {"width": 64, "height": 64}, "no_background": True, "seed": 5100 + t * 10 + d,
                    "additional_instructions": f"Every frame shows the man {VIEW[d]}. Change only his clothes to: {WEAR[t]}. Keep every pose, the position in the frame, the body size, the face, the hair and the weapon exactly as they are. Pixel art with dark outline."}})
    p = f"{B}/pixellab/outfit_index.json"; old = json.load(open(p)) if os.path.exists(p) else {}; old.update(idx); json.dump(old, open(p, "w"))
    json.dump({"par": 5, "tasks": T}, open(f"{B}/pixellab/job.json", "w")); print(len(T), "번 요청", sum(len(v) for v in idx.values()), "장")
if __name__ == "__main__" and sys.argv[1] == "pack":       # 낱장 → 한 줄 그림 하나로 (저장소가 불어나지 않게)
    import glob, shutil
    for q in glob.glob(f"{B}/pixellab/out/o[0-3]_[0-4]_*/"):
        L = sorted(glob.glob(q + "job_images_*.png"), key=lambda p: int(p[:-4].split("_")[-1]))
        if L:
            o = Image.new("RGBA", (64 * len(L), 64))
            for i, p in enumerate(L): o.paste(Image.open(p).convert("RGBA"), (i * 64, 0))
            o.save(q.rstrip("/") + ".png")
        shutil.rmtree(q)
def speck(z):                                      # 떨어져 나온 점 지우기
    from scipy import ndimage
    L, n = ndimage.label(z[..., 3] > 0, np.ones((3, 3))); sz = np.bincount(L.ravel()); z[(sz[L] < 8) & (L > 0)] = 0; return z
def weapon(f):                                     # 가죽 원본의 쇠·흰 궤적·불꽃 (+검은 테두리): 늘 원본 그대로 위에 얹음
    from scipy import ndimage
    a = np.array(f); c = a[..., :3].astype(int); al = a[..., 3] > 0; hi, lo = c.max(-1), c.min(-1)
    k = al & (((hi - lo < 42) & (hi > 88)) | ((c[..., 0] > 225) & (c[..., 1] > 95) & (c[..., 2] < 150) & (c[..., 0] - c[..., 2] > 105)))
    L, n = ndimage.label(k, np.ones((3, 3))); sz = np.bincount(L.ravel()); k &= sz[L] >= 12
    return k
if __name__ == "__main__" and sys.argv[1] == "build":
    t = int(sys.argv[2]); I = json.load(open(f"{B}/pixellab/outfit_index.json")); got = {}
    for n, g in I.items():
        p = f"{B}/pixellab/out/{n}.png"
        if int(n[1]) != t or not os.path.exists(p): continue
        im = Image.open(p).convert("RGBA")
        for i, (k, x) in enumerate(g):
            if i * 64 >= im.width or x < 0: continue
            f = cells(k, int(n[3]))[x]; b = bx_(k, int(n[3]), x); got[(int(n[3]), f.crop((*b, b[0] + 64, b[1] + 64)).tobytes())] = im.crop((i * 64, 0, i * 64 + 64, 64))
    miss = []; made = {}
    for k in sorted(k for k in S if k.startswith("px_bar_g1_") and not k.endswith("_fx")):
        s = S[k]; c = s["cell"]; nk = k.replace("_g1_", f"_g{t}_"); o = Image.new("RGBA", (c * s["frames"], c * 8)); rows = []
        for d in range(5):
            src = cells(k, d); r = []
            for x in range(s["frames"]):
                f = src[use(k, x)]; b = bx_(k, d, use(k, x)); q = got.get((d, f.crop((*b, b[0] + 64, b[1] + 64)).tobytes()))
                if q is None: miss.append((k, d, x)); r.append(f); continue
                g = np.array(f); w = weapon(f); z = np.array(q); z[z[..., 3] < 128] = 0; z[z[..., 3] > 0, 3] = 255; z = speck(z); y0, x0 = b[1], b[0]; part = g[y0:y0 + 64, x0:x0 + 64].copy(); wm = w[y0:y0 + 64, x0:x0 + 64]
                z[wm] = part[wm]; g[y0:y0 + 64, x0:x0 + 64] = z; r.append(Image.fromarray(g))
            rows.append(r)
        rows += [[f.transpose(Image.FLIP_LEFT_RIGHT) for f in rows[j]] for j in (3, 2, 1)]
        for y, r in enumerate(rows):
            for x, f in enumerate(r): o.paste(f, (x * c, y * c))
        o.save(A + nk + ".png"); S[nk] = dict(s); made[k] = o
    for k in sorted(k for k in S if k.startswith("px_bar_g1_") and k.endswith("_fx")):      # 적 위에 덧그리는 무기: 가죽 것과 같은 자리의 점을 새 그림에서 떠 옴
        s = S[k]; c = s["cell"]; m = made[k[:-3]]; C = S[k[:-3]]["cell"]; F = Image.open(A + k + ".png").convert("RGBA"); o = Image.new("RGBA", F.size); h = (C - c) // 2
        for y in range(8):
            for x in range(s["frames"]):
                a = np.array(F.crop((x * c, y * c, x * c + c, y * c + c))); n = np.array(m.crop((x * C + h, y * C + h, x * C + h + c, y * C + h + c))); n[a[..., 3] == 0] = 0; o.paste(Image.fromarray(n), (x * c, y * c))
        nk = k.replace("_g1_", f"_g{t}_"); o.save(A + nk + ".png"); S[nk] = dict(s)
    json.dump(S, open(A + "slots.json", "w"), ensure_ascii=False, indent=1); print("갑옷", t, "빠진 장면", len(miss), miss[:6])
