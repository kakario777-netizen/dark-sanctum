"""픽셀랩 UI 부품·아이콘을 게임 그림 자리(godot/art)에 넣고 slots.json에 9조각 정보를 적는다."""
import json, os, glob, shutil, re
import numpy as np
from PIL import Image
B = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); P = f"{B}/pixellab/pick/"; O = f"{B}/pixellab/out/"; A = f"{B}/godot/art/"
S = json.load(open(A + "slots.json"))
def put(src, dst, **kw):
    if not os.path.exists(src): print("없음", dst); return
    i = Image.open(src); i.save(A + dst + ".png"); d = S.setdefault(dst, {"kind": "ui"}); d.update(size=list(i.size), frames=kw.pop("frames", 1)); d.pop("edge", None); d.update(kw)
# 9조각(left, top, right, bottom 도트), px = 1도트가 화면 몇 px(1080 기준)
for n, sl, px in (("win_frame", [62, 62, 62, 62], 2), ("win_cell", [10, 10, 10, 10], 2), ("win_tab", [8, 8, 8, 8], 2), ("win_header", [46, 14, 46, 14], 2), ("panel_box", [30, 30, 30, 30], 2),
                  ("minimap", [30, 26, 30, 26], 2), ("select_slot", [12, 12, 12, 12], 2), ("btn_menu", [14, 11, 14, 11], 2), ("btn_menu_b", [22, 14, 22, 14], 2), ("btn_small", [13, 12, 13, 12], 2)):
    put(P + n + ".png", n, kind="ui", slice=sl, px=px)
put(P + "win_pane.png", "win_pane", kind="tile", px=2)
for n in ("ring_orb", "ring_attack", "ring_skill", "title_emblem", "title_logo"): put(P + n + ".png", n, kind="icon")
for f in glob.glob(P + "ico_*.png"): n = os.path.basename(f)[:-4]; put(f, n, kind="icon")
put(P + "title_bg.png", "title_bg", kind="bg"); put(P + "select_bg_a1.png", "select_bg_a1", kind="bg")
put(P + "title_fire_anim.png", "title_fire", kind="fx", frames=8); put(P + "campfire_anim.png", "create_fire", kind="fx", frames=8)
for k, v in json.load(open(f"{B}/pixellab/npc1_pick.json")).items(): put(f"{O}npc1_{k}_{v}/c_rotation_urls_south.png", "npc_" + k, kind="icon")
def hole(n):
    """고리·지도 틀의 검은 속을 뚫어 뒤에 그린 것이 보이게"""
    from scipy import ndimage as nd
    a = np.array(Image.open(A + n + ".png").convert("RGBA")); h, w = a.shape[:2]
    lb, _ = nd.label((a[..., :3].max(-1) < 34) & (a[..., 3] > 0)); k = lb[h // 2, w // 2]
    if k: m = nd.binary_fill_holes(lb == k); a[nd.binary_erosion(m, iterations=1), 3] = 0; Image.fromarray(a).save(A + n + ".png")
    else: print("속 못 찾음", n)
for n in ("ring_orb", "ring_skill", "ring_attack", "minimap"): hole(n)
def flat(n, sl, c0, c1):
    """넓은 버튼: 테두리만 원본, 속은 고르게 물든 가죽(이어 붙여도 무늬가 반복돼 보이지 않게)"""
    a = np.array(Image.open(A + n + ".png").convert("RGBA")).astype(float); h, w = a.shape[:2]; l, t, r, b = sl; rs = np.random.RandomState(3)
    for y in range(t - 3, h - b + 3):
        k = (y - t + 3) / (h - t - b + 6); c = np.array(c0) * (1 - k) + np.array(c1) * k
        a[y, l - 3:w - r + 3, :3] = c * (1 + (rs.randint(-1, 2, (w - l - r + 6, 1)) * .045)); a[y, l - 3:w - r + 3, 3] = 255
    Image.fromarray(a.clip(0, 255).astype(np.uint8)).save(A + n + ".png")
flat("btn_menu", (14, 11, 14, 11), (86, 30, 20), (44, 14, 11)); flat("btn_small", (13, 12, 13, 12), (52, 48, 46), (28, 25, 24))
def clean(i):
    """투명 배경 아이콘: 반투명 가장자리 정리, 빈 가장자리 자르기, 떨어진 점 지우기"""
    a = np.array(i.convert("RGBA")); a[..., 3] = np.where(a[..., 3] > 110, 255, 0); 
    from scipy import ndimage as nd
    lb, m = nd.label(a[..., 3] > 0, np.ones((3, 3)))
    if m > 1:                                   # 떨어져 나온 점·글자 지우기(가장 큰 덩어리의 8%보다 작은 것)
        c = nd.sum(a[..., 3] > 0, lb, range(1, m + 1)); a[np.isin(lb, 1 + np.where(c < c.max() * .08)[0]), 3] = 0
    i = Image.fromarray(a); bb = i.getbbox(); return i.crop(bb) if bb else i
n = 0
for d in sorted(glob.glob(O + "it_*")):
    f = glob.glob(d + "/*.png")
    if not f: print("빈 결과", d); continue
    k = os.path.basename(d)[3:]; i = clean(Image.open(f[0])); i.save(A + f"item_{k}.png"); S.setdefault("item_" + k, {}).update(kind="icon", size=list(i.size), frames=1); n += 1
for d in sorted(glob.glob(O + "sk_b_*")):
    f = glob.glob(d + "/*.png")
    if f: k = os.path.basename(d); Image.open(f[0]).convert("RGB").crop((5, 5, 59, 59)).save(A + k + ".png"); S.setdefault(k, {}).update(kind="icon", size=[54, 54], frames=1); n += 1
json.dump(S, open(A + "slots.json", "w"), ensure_ascii=False, indent=1); print("아이콘", n)
