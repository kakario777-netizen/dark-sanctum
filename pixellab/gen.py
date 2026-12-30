# PixelLab 생성기: job.json의 작업을 순서대로 요청 → 완료까지 대기 → 그림을 out/<이름>/ 에 저장
from concurrent.futures import ThreadPoolExecutor
import json, os, sys, time, urllib.request, urllib.error, base64
API = "https://api.pixellab.ai/v2"
T = os.environ.get("PIXELLAB_TOKEN", "")
if not T: sys.exit("토큰 없음")

def req(method, path, body=None, auth=True):
    url = path if path.startswith("http") else API + path
    h = {"Content-Type": "application/json", "User-Agent": "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 Chrome/131.0 Safari/537.36", "Accept": "*/*"}
    if auth and url.startswith(API): h["Authorization"] = "Bearer " + T
    r = urllib.request.Request(url, data=json.dumps(body).encode() if body is not None else None, headers=h, method=method)
    try:
        with urllib.request.urlopen(r, timeout=120) as f:
            d = f.read()
            return json.loads(d) if f.headers.get_content_type() == "application/json" else d
    except urllib.error.HTTPError as e:
        print("HTTP", e.code, method, path, e.read()[:800].decode(errors="replace"))
        global LAST_CODE; LAST_CODE = e.code; return None
LAST_CODE = 0

def wait(job):
    for _ in range(90):          # 멈춘 작업 하나가 전체를 잡아 두지 않게 8분쯤에서 넘어감
        j = req("GET", f"/background-jobs/{job}")
        st = (j or {}).get("status")
        if st not in ("processing", "pending", "queued", None): return j
        time.sleep(5)
    return None

DL = []
def pull():
    """모아 둔 그림 주소를 24장씩 동시에 받음. 안 된 것은 두 번 더"""
    todo, DL[:] = list(DL), []
    def g(x):
        try: d = req("GET", x[0], auth=False)
        except Exception as e: return x
        if isinstance(d, bytes) and d[:4] == b"\x89PNG": open(x[1], "wb").write(d); return None
        return x
    n = len(todo)
    for _ in range(3):
        with ThreadPoolExecutor(24) as ex: todo = [x for x in ex.map(g, todo) if x]
        if not todo: break
    print("그림", n - len(todo), "장 받음, 못 받음", len(todo))

def save(obj, out, pre=""):
    # 응답 안의 이미지(URL·base64)를 모두 찾아 저장
    n = 0
    if isinstance(obj, dict):
        if obj.get("type") == "base64" and obj.get("base64"):
            open(f"{out}/{pre or 'img'}.png", "wb").write(base64.b64decode(obj["base64"])); return 1
        for k, v in obj.items(): n += 0 if k == "quantized_images" else save(v, out, f"{pre}_{k}" if pre else k)
    elif isinstance(obj, list):
        for i, v in enumerate(obj): n += save(v, out, f"{pre}_{i}")
    elif isinstance(obj, str) and obj.startswith("http") and any(x in obj.lower() for x in (".png", ".gif", "image", "storage", "blob")):
        DL.append((obj, f"{out}/{pre}.png")); return 1      # 주소는 모아 두었다가 한꺼번에 받음
    return n

job = json.load(open(sys.argv[1])); root = sys.argv[2]; ids = {}
if job.get("openapi"):   # API 명세 저장(엔드포인트 확인용)
    os.makedirs(root, exist_ok=True); d = req("GET", "https://api.pixellab.ai/v2/openapi.json", auth=False)
    open(f"{root}/openapi.json", "wb").write(d if isinstance(d, bytes) else json.dumps(d).encode())
print("잔액:", json.dumps(req("GET", "/balance")))
def one(t):
    t = json.loads(json.dumps(t))
    out = f"{root}/{t['name']}"; os.makedirs(out, exist_ok=True)
    print("==", t["name"], t.get("path", "fetch"))
    if "get" in t:                                   # 이미 만든 결과 받아만 오기(크레딧 없음)
        r = req("GET", t["get"]); print("받음", t["name"], save(r, out) if r else 0, [k for k in (r or {})]); return
    b = t.get("body", {})
    for k, v in list(b.items()):   # 저장소 안 그림 경로 → base64 그림으로
        if isinstance(v, str) and v.endswith(".png") and os.path.exists(v):
            b[k] = {"type": "base64", "base64": base64.b64encode(open(v, "rb").read()).decode(), "format": "png"}
    if str(b.get("character_id", "")).startswith("@"): b["character_id"] = ids.get(b["character_id"][1:], "")
    r = None
    for _ in range(1 if t.get("fetch") else 40):   # 동시 작업 칸이 꽉 차면(429) 기다렸다 다시
        r = {"character_id": t["fetch"]} if t.get("fetch") else req("POST", t["path"], t["body"])
        if r is not None or t.get("fetch") or LAST_CODE != 429: break     # 동시작업 초과(429)만 다시 시도
        time.sleep(30)
    if not r: print("실패", t["name"]); return
    if not t.get("fetch"): print("응답:", {k: (v if len(str(v)) < 200 else "…") for k, v in r.items() if k != "usage"}, "사용:", r.get("usage"))
    jobs = r.get("background_job_ids") or ([r["background_job_id"]] if r.get("background_job_id") else [])
    for jb in jobs:
        j = wait(jb); print("작업", jb, (j or {}).get("status"))
        if j: save(j.get("last_response"), out, "job")
    if r.get("tile_id"): print("타일", t["name"], save(req("GET", "/tiles-pro/" + r["tile_id"]), out))
    if not jobs and not r.get("character_id"): print("저장", t["name"], save(r, out))
    cid = r.get("character_id") or t.get("body", {}).get("character_id")
    if cid: ids[t["name"]] = cid
    if cid and not t["name"].startswith("tmp"):      # tmp… 는 뽑기만 하고, 그림은 맨 뒤 fetch 때 한 번만 받음
        c = req("GET", f"/characters/{cid}")
        if c:
            json.dump({k: v for k, v in c.items()}, open(f"{out}/info.json", "w"), ensure_ascii=False, indent=1)
            print("캐릭터:", c.get("id"), c.get("width"), c.get("height"), c.get("status"), "저장", save(c, out, "c"))

# stage 순서대로, 같은 stage 안에서는 par개씩 동시에 (애니메이션은 stage 2: 앞에서 만든 그림을 씀)
for st in sorted({t.get("stage", 1) for t in job["tasks"]}):
    with ThreadPoolExecutor(job.get("par", 1)) as ex: list(ex.map(one, [t for t in job["tasks"] if t.get("stage", 1) == st]))
    pull()
print("잔액:", json.dumps(req("GET", "/balance")))
