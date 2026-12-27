"""디아2 시간표: AnimData(동작 프레임) + monstats(AI) + missiles(속도) → godot/data/d2/timing.json
사용: python3 tools/d2_timing.py <AnimData 를 푼 json>   (원본 파일은 저장소에 넣지 않고 초 단위로 바꾼 값만 담음)
단위: 1초 = 25프레임. 동작 길이 = 프레임수×256/속도. 발사체 = Vel×25/32 야드/초, 게임 1칸 = 2야드."""
import json, os, sys
B = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../godot/data/d2/")
A = json.load(open(sys.argv[1])); L = lambda n: json.load(open(B + n + ".json"))
MS = {m.get("Missile"): m for m in L("missiles")}; BW = {m["Id"]: str(m.get("BaseW", "hth")).upper() for m in L("monstats2")}
vel = lambda n: round(MS[n]["Vel"] * 25 / 32 * .5, 2)
def an(tok, mode, wc):
    for w in (wc, "HTH", "1HS", "BOW", "2HS", "2HT"):
        r = A.get(tok + mode + w)
        if r: t = r[0] * 256 / max(1, r[1]); return [round(t / 25, 3), round((r[2] if r[2] > 0 else r[0] * .5) * 256 / max(1, r[1]) / 25, 3)]
out = {}
SHAM = {"1": "shafire1", "2": "shafire2", "3": "shafire3", "4": "shafire4", "5": "shafire5"}
for m in L("monstats"):
    i, ai, c = m["Id"], str(m.get("AI", "")), str(m.get("Code", "")); w = BW.get(i, "HTH")
    if not c or not m.get("killable"): continue
    p = lambda k, s="": m.get(f"aip{k}{s}", 0) or 0
    a1 = an(c, "A1", w); a2 = an(c, "A2", w); o = {}
    if a1: o["a1"] = a1
    if a2 and (m.get("A2MaxD") or m.get("MissA2")): o["a2"] = a2
    gh = an(c, "GH", w); o["gh"] = round(min(.5, max(.16, gh[0])), 3) if gh else .28
    dl = m.get("aidel", 15) or 15; ap, pa, w1 = 100, 100, 100
    if ai == "Zombie": ap, w1 = p(1), p(4); o["runin"] = round(p(2) * .5, 1)            # 알아채는 거리 안에서는 Run 값으로
    elif ai == "Fallen": pa, w1 = p(3), p(4)
    elif ai == "Brute": pa, w1 = p(3), p(4)
    elif ai == "Skeleton": ap, dl, pa, w1 = p(1), p(2) or dl, p(3), p(4)
    elif ai in ("Goatman", "Wraith"): ap, dl, pa = p(1), p(2) or dl, p(3)
    elif ai == "CorruptRogue": ap, dl, pa, o["runp"] = p(1), p(2) or dl, p(3), p(5)
    elif ai == "CorruptLancer": ap, dl, o["runp"] = p(1), p(3) or dl, p(4); o["runin"] = round(p(5) * .5, 1)
    elif ai == "Fetish": pa, dl = p(1), p(2) or dl
    r = None
    if ai == "QuillRat" and m.get("MissA2"): r = dict(m=m["MissA2"], a="a2", p=p(2), far=max(3.5, p(1) * .5), near=max(1, p(4) * .5))
    elif ai == "CorruptArcher" and m.get("MissA1"): dl = p(3) or dl; ap = p(1); r = dict(m=m["MissA1"], a="a1", p=100, far=6, near=2.8, away=p(4))
    elif ai == "SkeletonBow" and m.get("MissA1"): dl = p(2) or dl; ap = p(3); r = dict(m=m["MissA1"], a="a1", p=p(1), far=6, near=max(1.5, p(5) * .5), away=50)
    elif ai == "SkeletonMage" and m.get("MissA1"): dl = p(8) or dl; ap = p(3); r = dict(m=m["MissA1"], a="a1", p=p(1), far=6, near=max(1.5, p(4) * .5), away=p(5) or 30)
    elif ai == "FallenShaman":
        q = A.get(c + "A2" + w) or A.get(c + "A2HTH"); o["cast"] = [round(q[0] / 25, 3), round(max(q[2], 6) / 25, 3)] if q else [.68, .48]
        s = SHAM.get(i[-1], "shafire5"); s = s if s in MS else "shafire3"
        r = dict(m=s, a="cast", p=p(2), far=max(5, min(7.5, p(5) * .5)), near=2.8, away=50, d=[MS[s].get("EMin", 1), MS[s].get("EMax", 4)]); o["res"] = [p(1), round(p(4) * .5, 1)]
    elif ai == "BloodRaven" and m.get("MissA1"): r = dict(m=m["MissA1"], a="a1", p=60, far=6.5, near=3, away=60)
    elif ai == "Bighead" and m.get("MissA2"): r = dict(m=m["MissA2"], a="a2", p=p(4), far=6, near=0, hurt=p(1))
    if r and r["m"] in MS and r["a"] in o: x = r.pop("m"); r["v"] = vel(x); r["life"] = round(MS[x].get("Range", 40) / 25, 2); o["r"] = r
    if r and m.get("El1Mode") == {"a1": "A1", "a2": "A2"}.get(r["a"]) and m.get("El1MaxD"): r["el"] = [m.get("El1MinD", 0), m["El1MaxD"]]      # 마법 화살: 몬스터 레벨 피해의 %
    o.update(dl=round(dl / 25, 3), ap=max(50, ap or 100), pa=max(30, pa or 100), w1=w1 if "a2" in o else 100)
    out[i] = o
CL = {"ama": "AM", "sor": "SO", "nec": "NE", "pal": "PA", "bar": "BA", "dru": "DZ", "ass": "AI"}
hero = {k: {"atk": {n[4:]: v[:2] for n, v in A.items() if n[:4] == t + "A1"}, "gh": (A.get(t + "GHHTH") or [5, 256])[:2], "cast": (A.get(t + "SCHTH") or [14, 256])[:2]} for k, t in CL.items()}
rg = an("RG", "A1", "BOW") or [.6, .24]
json.dump({"mon": out, "hero": hero, "merc_bow": rg, "arrow": vel("arrow"), "arrow_life": 1.6}, open(B + "timing.json", "w"), separators=(",", ":"))
print(len(out), rg, vel("arrow"), hero["bar"])
for i in "zombie1 fallen1 quillrat1 brute1 fallenshaman1 skeleton1 cr_archer1 sk_archer1 skmage_fire1 bighead3 corruptrogue1 cr_lancer1 bloodraven andariel".split(): print(i, out.get(i))
