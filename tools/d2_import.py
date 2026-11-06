#!/usr/bin/env python3
"""D2R txt 테이블(JSON, tools/d2raw) -> 고도 게임 데이터(godot/data/d2).

- 각 테이블을 lineNumber 순서의 배열로 저장 (빈 값, '*' 주석 컬럼, lineNumber 제거)
- 문자열 테이블(eng/kor)은 그대로 복사 (능력치 설명 문구 + 디아2 스킨 모드 이름)
사용: python3 tools/d2_import.py
"""
import json, os, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "tools", "d2raw")
DST = os.path.join(ROOT, "godot", "data", "d2")

TABLES = [
    "levels", "lvlmaze", "lvlprest", "monstats", "monstats2", "monlvl", "monumod", "monprop", "superuniques",
    "charstats", "experience", "skills", "skilldesc", "missiles",
    "weapons", "armor", "misc", "itemtypes", "itemratio", "itemstatcost", "properties",
    "magicprefix", "magicsuffix", "rareprefix", "raresuffix", "automagic", "qualityitems", "lowqualityitems",
    "uniqueitems", "setitems", "sets", "runes", "gems", "cubemain", "treasureclassex",
    "difficultylevels", "hireling", "npc", "shrines", "objects", "belts", "inventory",
    "uniqueprefix", "uniquesuffix", "uniqueappellation",
]


def clean(row):
    out = {}
    for k in ("*Id", "*ID", "*id"):           # 숫자 ID는 남긴다 (스킬 번호 등)
        if k in row and "Id" not in row and row[k] is not None:
            out["Id"] = row[k]
    for k, v in row.items():
        if k.startswith("*") or k == "lineNumber" or v is None or v == "":
            continue
        out[k] = v
    return out


def main():
    os.makedirs(DST, exist_ok=True)
    total = 0
    for t in TABLES:
        p = os.path.join(SRC, t + ".json")
        if not os.path.exists(p):
            print("없음:", t); continue
        d = json.load(open(p, encoding="utf-8"))
        rows = list(d.values()) if isinstance(d, dict) else d
        if rows and not isinstance(rows[0], dict):   # 단순 이름 목록
            rows = [{"name": v} for v in rows]
        rows.sort(key=lambda r: r.get("lineNumber", 0))
        rows = [clean(r) for r in rows]
        rows = [r for r in rows if r]
        s = json.dumps(rows, ensure_ascii=False, separators=(",", ":"))
        open(os.path.join(DST, t + ".json"), "w", encoding="utf-8").write(s)
        total += len(s)
    for lang in ("eng", "kor"):
        d = json.load(open(os.path.join(SRC, "localestrings-%s.json" % lang), encoding="utf-8"))
        s = json.dumps(d, ensure_ascii=False, separators=(",", ":"))
        open(os.path.join(DST, "str_%s.json" % lang), "w", encoding="utf-8").write(s)
        total += len(s)
    print("완료: %d개 테이블, %.1f MB" % (len(TABLES), total / 1e6))


if __name__ == "__main__":
    sys.exit(main())
