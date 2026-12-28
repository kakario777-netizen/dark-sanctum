"""그림 자리 계산 검증: 캔버스 안에 들어가는지, 게임 코드 수치와 GPT 지침 수치가 같은지, 빠진 그림 자리가 없는지.
사용: python3 tools/check_art.py  (문제 없으면 '문제 0건')"""
import json, os, re, sys
sys.path.insert(0, os.path.dirname(__file__))
import art_spec as A
R = os.path.join(os.path.dirname(__file__), "..", "godot")
S = json.load(open(f"{R}/art/slots.json")); bad = []
def need(c, m): bad.append(m) if not c else None
CANV = {(1024, 1024), (1536, 1024), (1024, 1536)}
for k, v in S.items():
    t = A.kind(k)
    if t in ("char4", "boss4"):
        h = A.char_h(k); need(960 - h >= 50, f"{k}: 키 {h} → 머리 위 여백 부족")
        if k.startswith(("mon", "boss", "sum")): need(A.fam_of(k) in (A.BOSS_H if k.startswith("boss") else A.MON_H), f"{k}: 키 표에 없음")
        need(v.get("frames") == 4, f"{k}: 4방향 프레임 아님")
    if t == "object":
        w, h, gh = A.obj_wh(k); need(w <= 960 and h <= 940, f"{k}: 1024 캔버스 넘침 {w}×{h}")
    if t == "struct":
        w, h, gh = A.STRUCT[k]; need(w <= 1500 and h <= 980, f"{k}: 캔버스 넘침")
    if t == "fx":
        c, r, cw, ch = A.fx_grid(v["frames"]); need((c * cw, r * ch) in CANV, f"{k}: 효과 칸 배치 {c*cw}×{r*ch} 가 GPT 캔버스 아님"); need(c * r >= v["frames"], f"{k}: 칸 수 부족")
    if t == "ui":
        cv, box, sl, _ = A.UI[k]; need(cv in CANV and box[0] <= cv[0] and box[1] <= cv[1], f"{k}: UI 상자 넘침")
        if sl: need(2 * sl < min(box), f"{k}: 테두리가 상자보다 큼"); need(k in A.UI_EDGE, f"{k}: 게임 테두리 두께 없음")
    if t == "weapon": need(k.split("_", 1)[1] in A.WPN, f"{k}: 무기 길이 표에 없음")
# 게임 코드 ↔ 지침 수치
hv = open(f"{R}/scripts/heroview.gd").read()
for pose, pts in A.HAND.items():
    m = re.search(r'"%s": (\[\[.*?\]\])' % pose, hv); code = json.loads(m.group(1)) if m else None
    exp = [[x - c, y] for (x, y), c in zip(pts, (192, 576, 960, 1344))]
    need(code == exp, f"손 위치 {pose}: 코드 {code} ≠ 지침 {exp}")
for f, (L, g) in A.WPN.items():
    need(re.search(r'"%s": \[%d, %s\]' % (f, L, str(g).lstrip("0")), hv), f"무기 {f}: 코드와 길이·손잡이 다름")
ov = open(f"{R}/scripts/objview.gd").read(); oh = dict((a, int(b)) for a, b in re.findall(r'"(\w+)": (\d+)', ov.split("const OBJ_H := {")[1].split("}")[0]))
for n, (w, h, gh) in A.OBJ.items():
    if n in oh: need(oh[n] == gh, f"obj_{n}: 게임 높이 {oh[n]} ≠ 지침 {gh}")
# 코드가 찾는 그림 자리가 다 있는지
mv = open(f"{R}/scripts/monview.gd").read()
for fam in set(re.findall(r'": "(\w+)"', mv.split("const FAM := {")[1].split("}")[0])): need("mon_" + fam in S, f"mon_{fam}: 그림 자리 없음")
for b in re.findall(r'"(\w+)"', mv.split("const BOSS := [")[1].split("]")[0]): need("boss_" + b in S, f"boss_{b}: 그림 자리 없음")
art = open(f"{R}/scripts/art.gd").read()
for fam in set(re.findall(r'": "(\w+)"', art.split("const ITEM_FAM := {")[1].split("}")[0])): need("item_" + fam in S, f"item_{fam}: 그림 자리 없음")
for c in re.findall(r'"(\w+)"', open(f"{R}/scripts/db.gd").read().split("const CLASSES := [")[1].split("]")[0]):
    for t in range(4):
        for p in ("idle", "swing1", "swing2", "cast"): need(f"cls_{c}_t{t}_{p}" in S, f"cls_{c}_t{t}_{p}: 그림 자리 없음")
# 아이템 아이콘 칸 크기 = 기준 인벤 칸
inv = {}
for fn in ("weapons", "armor", "misc"):
    p = f"{R}/data/ember/{fn}.json"
    if os.path.exists(p):
        for row in json.load(open(p)):
            if isinstance(row, dict) and row.get("code"): inv[row["code"]] = (int(row.get("invwidth") or 1), int(row.get("invheight") or 1))
fam_sz = {}
for code, fam in re.findall(r'"(\w+)": "(\w+)"', art.split("const ITEM_FAM := {")[1].split("}")[0]):
    if code in inv: fam_sz.setdefault(fam, set()).add(inv[code])
for fam, ss in fam_sz.items():
    v = S.get("item_" + fam)
    if v:
        w, h = v["size"][0] // 128, v["size"][1] // 128      # 섞인 계열은 가장 작은 칸 비율로 그림 → 큰 칸에는 비율 유지로 가운데 놓임
        need((w, h) == (min(a for a, b in ss), min(b for a, b in ss)), f"item_{fam}: 그림 칸 {w}×{h} ≠ 기준 최소 칸 {sorted(ss)}")
print("\n".join(bad)); print(f"문제 {len(bad)}건 · 그림 자리 {len(S)}개")
