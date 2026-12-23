"""픽셀랩 결과 → 게임 시트. 사용: python3 tools/px_import.py <게임id 앞부분> <픽셀랩 결과 폴더(info.json 있는 곳)>
예: python3 tools/px_import.py px_bar_t0 pixellab/out/bar_t0_cast
만드는 것: godot/art/<id>_idle.png(회전 1프레임), <id>_<애니>.png(가로 프레임 × 세로 8방향), slots.json 등록.
빠진 방향은 반대쪽을 좌우 뒤집어 채움(동↔서, 남동↔남서, 북동↔북서)."""
import json, os, sys
from PIL import Image
D = ["south", "south-east", "east", "north-east", "north", "north-west", "west", "south-west"]
MIR = {"east": "west", "west": "east", "south-east": "south-west", "south-west": "south-east", "north-east": "north-west", "north-west": "north-east"}
ROOT = os.path.join(os.path.dirname(__file__), "..", "godot", "art")

def run(gid, src):
    info = json.load(open(f"{src}/info.json")); slots = json.load(open(f"{ROOT}/slots.json")); C = 64
    rot = {d: Image.open(f"{src}/c_rotation_urls_{d}.png").convert("RGBA") for d in D if os.path.exists(f"{src}/c_rotation_urls_{d}.png")}
    for d in D:
        if d not in rot and MIR.get(d) in rot: rot[d] = rot[MIR[d]].transpose(Image.FLIP_LEFT_RIGHT)
    C = rot["south"].width
    foot = max(((im.getchannel("A").getbbox() or (0, 0, 0, C))[3] for im in rot.values()))
    sheets = {"idle": [[rot[d]] for d in D]}
    for ai, a in enumerate(info.get("animations", [])):
        name = a.get("display_name"); got = {}
        if not name:   # 방향을 나중에 더한 애니는 이름이 비어 옴 → 동작 설명으로 판단
            ty = str(a.get("animation_type", "")).lower()
            name = "walk" if "walk" in ty else "cast" if "spell" in ty or "cast" in ty else "attack" if any(w in ty for w in ("axe", "chop", "attack", "swing")) else "anim%d" % ai
        for di, dd in enumerate(a["directions"]):
            fr = [Image.open(f"{src}/c_animations_{ai}_directions_{di}_frames_{k}.png").convert("RGBA") for k in range(dd["frame_count"]) if os.path.exists(f"{src}/c_animations_{ai}_directions_{di}_frames_{k}.png")]
            if fr: got[dd["direction"]] = fr
        for d in D:
            if d not in got and MIR.get(d) in got: got[d] = [f.transpose(Image.FLIP_LEFT_RIGHT) for f in got[MIR[d]]]
        miss = [d for d in D if d not in got]
        if miss: print(f"  ! {name}: 방향 없음 {miss} → 서 있기 그림으로 채움")
        for d in miss: got[d] = [rot[d]]
        sheets[name] = [got[d] for d in D]
    R0 = C                                          # 기준 칸(64): 게임 크기 계산용
    for name, rows in sheets.items():
        # 움직이는 그림은 픽셀랩이 더 큰 칸(84·88)으로 줌 → 자르지 말고 큰 칸 가운데에 맞춤
        C = max(max(f.width, f.height) for r in rows for f in r); C += (C - R0) % 2
        n = max(len(r) for r in rows); sh = Image.new("RGBA", (C * n, C * 8))
        for y, r in enumerate(rows):
            for x in range(n): f = r[min(x, len(r) - 1)]; sh.paste(f, (x * C + (C - f.width) // 2, y * C + (C - f.height) // 2))
        k = f"{gid}_{name}"; sh.save(f"{ROOT}/{k}.png")
        slots[k] = {"kind": "px", "size": [C * n, C * 8], "frames": n, "cell": C, "base": R0, "foot": foot + (C - R0) // 2, "name": f"{gid} {name}"}
        print(k, n, "프레임")
    json.dump(slots, open(f"{ROOT}/slots.json", "w"), ensure_ascii=False, indent=1)

if __name__ == "__main__": run(sys.argv[1], sys.argv[2])
