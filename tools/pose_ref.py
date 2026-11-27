"""2등신 마네킹 자세 기준 그림을 3D 뼈대로 계산해 그림(남·서·북 3칸). GPT에 '이 자세 그대로' 첨부용.
사용: python3 tools/pose_ref.py 출력폴더"""
import math, sys, os
from PIL import Image, ImageDraw
OUT = sys.argv[1] if len(sys.argv) > 1 else "."
W, H, CX = 1536, 1024, (256, 768, 1280)
LINE, GRAY, DARK, RED, BLUE = (30, 22, 32), (138, 138, 144), (112, 112, 120), (192, 57, 43), (58, 106, 208)
S = 2  # 2배로 그려서 줄임(매끈하게)

def norm(v):
    l = math.sqrt(sum(a * a for a in v)) or 1; return [a / l for a in v]
def add(a, b, k=1): return [a[i] + b[i] * k for i in range(3)]
def rotx(p, piv, ang):  # 몸 앞으로 숙이기(+) : 높이 y, 앞 z
    y, z = p[1] - piv[1], p[2] - piv[2]; c, s = math.cos(ang), math.sin(ang)
    return [p[0], piv[1] + y * c - z * s, piv[2] + y * s + z * c]

POSES = {  # lean(도, 앞+), crouch(px), 팔 방향 d1(어깨→팔꿈치) d2(팔꿈치→손목), 발목 위치 / x=캐릭터 오른쪽(빨간 팔), y=위, z=앞
 "idle":   dict(lean=0, crouch=0, R=((.25, -1, .05), (.05, -1, .12)), L=((-.25, -1, .05), (-.05, -1, .12)), fR=(55, 0), fL=(-55, 0)),
 "windup": dict(lean=-8, crouch=12, R=((.85, .5, -.2), (.15, 1, -.35)), L=((-.2, -.45, .85), (.1, -.25, 1)), fR=(65, -45), fL=(-60, 55)),
 "attack": dict(lean=16, crouch=28, R=((-.12, -.35, 1), (-.35, -.85, .45)), L=((-.35, -.3, -1), (-.1, -.6, -.8)), fR=(75, -70), fL=(-70, 85)),
 "cast":   dict(lean=4, crouch=0, R=((0, -.02, 1), (0, .08, 1)), L=((-.15, -.85, .5), (.85, .25, .55)), fR=(55, -10), fL=(-55, 30), open=True),
}
def build(p):
    piv = [0, 185 - p["crouch"], 0]; up = lambda q: rotx([q[0], q[1] - p["crouch"], q[2]], piv, math.radians(p["lean"]))
    parts = []  # (종류, 3D점들, 반지름, 색, 깊이 보정)
    torso, head = up([0, 290, 0]), up([0, 555, 0])
    parts.append(("torso", [torso], 0, GRAY, 0, None)); parts.append(("head", [head], 165, GRAY, .5, None))
    for side, sx, col in (("R", 1, RED), ("L", -1, BLUE)):
        sh = up([110 * sx, 350, 0]); d1, d2 = p[side]
        # 팔 방향도 몸 기울기를 따라감
        d1 = norm(rotx(list(d1), [0, 0, 0], math.radians(p["lean"]))); d2 = norm(rotx(list(d2), [0, 0, 0], math.radians(p["lean"])))
        el = add(sh, d1, 58); wr = add(el, d2, 55); band0, band1 = add(wr, d2, -42), add(wr, d2, -20)
        hand = add(wr, d2, 28)
        parts.append(("limb", [sh, el, wr, hand], 23, col, 0, ("open" if (side == "R" and p.get("open")) else "fist", band0, band1)))
        ax, az = p["f" + side]; hip = [55 * sx, piv[1], 0]; ank = [ax, 28, az]
        knee = [(hip[0] + ank[0]) / 2 + sx * p["crouch"] * .6, (hip[1] + ank[1]) / 2, (hip[2] + ank[2]) / 2 + p["crouch"] * .8]
        parts.append(("leg", [hip, knee, ank, add(ank, [0, -6, 22])], 36, GRAY, 0, None))
    return parts

VIEWS = {  # 화면 x, 깊이(화면 쪽 +)
 "S": (lambda q: -q[0], lambda q: q[2]), "W": (lambda q: -q[2], lambda q: q[0]), "N": (lambda q: q[0], lambda q: -q[2])}
def render(pose, path):
    im = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    for vi, v in enumerate("SWN"):
        fx, fd = VIEWS[v]; cx = CX[vi]
        P = lambda q: ((cx + fx(q)) * S, (960 - q[1]) * S)
        items = []
        for kind, pts, r, col, db, extra in build(POSES[pose]):
            dep = sum(fd(q) for q in pts) / len(pts) if kind in ("limb", "leg") else fd(pts[0])
            items.append((dep + db, kind, pts, r, col, extra))
        items.sort(key=lambda t: t[0])
        def cap(a, b, r, f):
            a, b = P(a), P(b); d.line([a, b], fill=f, width=int(r * 2 * S))
            for q in (a, b): d.ellipse([q[0] - r * S, q[1] - r * S, q[0] + r * S, q[1] + r * S], fill=f)
        def circ(c, rad, f):
            x, y = P(c); d.ellipse([x - rad * S, y - rad * S, x + rad * S, y + rad * S], fill=f)
        for dep, kind, pts, r, col, extra in items:
            far = dep < -20 and kind in ("limb", "leg")
            fill = DARK if far else GRAY
            if kind == "limb":
                sh, el, wr, hand = pts; endk, b0, b1 = extra
                for o, f in ((8, LINE), (0, fill)):
                    cap(sh, el, r + o, f); cap(el, wr, r + o, f)
                cap(b0, b1, r + 2, LINE); cap(b0, b1, r - 2, col)
                x, y = P(hand); rx, ry = (35, 35) if endk == "fist" else ((40, 40) if v != "W" else (18, 42))
                for o, f in ((8, LINE), (0, fill)): d.ellipse([x - (rx + o) * S, y - (ry + o) * S, x + (rx + o) * S, y + (ry + o) * S], fill=f)
                continue
            if kind == "leg":
                hip, knee, ank, foot = pts
                for o, f in ((8, LINE), (0, fill)):
                    cap(hip, knee, r + o, f); cap(knee, ank, r + o, f)
                    x, y = P(foot); rx = 50 if v != "W" else 62
                    d.ellipse([x - (rx + o) * S, y - (25 + o) * S, x + (rx + o) * S, y + (25 + o) * S], fill=f)
                continue
            if kind == "torso":
                c = pts[0]; rx = 115 if v != "W" else 92; pts2 = []
                for i in range(48):
                    t = 2 * math.pi * i / 48; lx = rx * math.cos(t); ly = 105 * math.sin(t) * (1 + .12 * (math.sin(t) < 0))
                    q = rotx([0, ly, 0], [0, 0, 0], math.radians(POSES[pose]["lean"]))
                    pts2.append(((cx + lx + fx([0, 0, q[2]]) * (v == "W") + fx(c)) * S, (960 - c[1] - q[1]) * S))
                d.polygon(pts2, fill=LINE); d.polygon([(x + (0 if True else 0), y) for x, y in pts2], fill=LINE)
                # 외곽선 두께: 살짝 작은 다각형으로 채움
                mx = sum(p[0] for p in pts2) / 48; my = sum(p[1] for p in pts2) / 48
                d.polygon([(mx + (x - mx) * .93, my + (y - my) * .93) for x, y in pts2], fill=GRAY)
            elif kind == "head":
                circ(pts[0], 173, LINE); circ(pts[0], 165, GRAY); x, y = P(pts[0])
                eyes = {"S": [-70, 70], "W": [-125], "N": []}[v]
                for ex in eyes: d.ellipse([x + (ex - 16) * S, y - 22 * S, x + (ex + 16) * S, y + 22 * S], fill=LINE)
    im.resize((W, H), Image.LANCZOS).save(path)
for k in POSES: render(k, os.path.join(OUT, f"pose_{k}.png"))
print("ok")
