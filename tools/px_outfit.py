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
def b64(im): z = io.BytesIO(); im.save(z, "PNG"); return {"base64": base64.b64encode(z.getvalue()).decode()}
def lst(names):                                    # (키, 장면) 차례. fx는 나중에 코드로 다시 만듦
    ks = [k for k in sorted(S) if k.startswith("px_bar_g1_") and not k.endswith("_fx") and (names == ["all"] or k[10:] in names)]
    return [(k, x) for k in ks for x in range(S[k]["frames"]) if x == use(k, x)]
def use(k, x):                                     # 숨쉬기·함성은 두 장에 한 장만 뽑음 (크레딧 아끼기). 빠진 장면은 앞 장면을 씀
    return x // 2 * 2 if k.endswith(("_breathe", "_cast")) else x
def uniq(d, L):                                    # 똑같은 장면은 한 번만
    seen = {}; out = []
    for k, x in L:
        f = cells(k, d)[x]; h = f.crop((*box(f), box(f)[0] + 64, box(f)[1] + 64)).tobytes()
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
                for k, x in g: f = cells(k, d)[x]; bx = box(f); fr.append(f.crop((*bx, bx[0] + 64, bx[1] + 64)))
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
