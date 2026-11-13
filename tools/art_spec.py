"""그림 자리별 GPT 캔버스·배치 수치(spec)와 게임 넣기 규칙. gpt_list.py · import_art.py 가 함께 씀."""
# GPT 이미지는 1024×1024 / 1536×1024 / 1024×1536 세 크기만 나옴 → 그 안의 배치를 수치로 정하고, 넣을 때 잘라 맞춤
SMALL = {"fallen", "shaman", "quillrat", "bird", "imp", "sandleaper", "swarm", "bat", "vulture", "scarab"}
LARGE = {"beast", "cow", "sandraider"}
FLY = {"bird", "ghost", "vulture", "bat", "swarm"}
OBJ_H = {"chest": 420, "chest_used": 420, "gchest": 440, "crate": 460, "barrel": 440, "urn": 520, "sarco": 380, "shrine": 760, "well": 600,
         "wp": 260, "cairn": 700, "bones": 220, "cage": 860, "corpse": 200, "tree": 960, "bportal": 900, "rportal": 900, "fountain": 640,
         "grimward": 900, "stairs_up": 900, "stairs_down": 420}
STRUCT = {"obj_entr_cave": 900, "obj_entr_crypt": 760, "obj_entr_tower": 980, "obj_gate_monastery": 980}
FX_GRID = {8: (4, 2, 384, 512), 6: (3, 2, 512, 512), 4: (2, 2, 768, 512), 1: (1, 1, 1024, 1024)}
UI = {  # id: (캔버스, 그림 상자 w,h, 9조각 테두리 px(캔버스 기준), 가운데 처리)
    "btn_menu": ((1536, 1024), (1500, 280), 110, "어둡고 평평하게"),
    "select_slot": ((1536, 1024), (1500, 266), 90, "어둡고 평평하게"),
    "panel_box": ((1024, 1024), (1000, 1000), 120, "어둡고 평평하게(#120d09 근처 단색에 아주 약한 질감)"),
    "win_frame": ((1536, 1024), (1536, 1024), 120, "완전히 투명하게 비움"),
    "win_pane": ((1024, 1024), (1024, 1024), 60, "어둡고 평평하게, 무늬는 아주 약하게"),
    "win_cell": ((1024, 1024), (1000, 1000), 90, "움푹 들어간 어두운 단색"),
    "win_tab": ((1536, 1024), (1200, 400), 90, "어둡고 평평하게, 아래쪽 테두리 없음"),
    "win_doll": ((1024, 1024), (1000, 840), 0, "실루엣 자체(9조각 아님)"),
}

def kind(k: str) -> str:
    p = k.split("_")[0]
    if p in ("base", "cls", "mon", "npc", "npc2", "merc"): return "char4"
    if p == "boss": return "boss4"
    if p == "wpn": return "weapon"
    if p == "item": return "icon"
    if p == "floor": return "floor"
    if p == "wall": return "wall"
    if k in STRUCT: return "struct"
    if p in ("obj", "deco"): return "object"
    if k in ("cave_rock", "out_edge"): return "chunks6"
    if p == "fx" or k in ("title_fire", "create_fire"): return "fx"
    if k == "title_logo": return "logo"
    if k.endswith("_bg") or k.startswith("select_bg"): return "bg"
    if k in UI: return "ui"
    return "object"

def char_h(k: str) -> int:
    if k.startswith("boss"): return 900
    fam = k.split("_", 1)[1].replace("_atk1", "").replace("_atk2", "") if "_" in k else k
    if fam in SMALL: return 460
    if fam in LARGE: return 860
    return 720

def obj_h(k: str) -> int:
    n = k.split("_", 1)[1] if "_" in k else k
    if k.startswith("deco"): return 560
    return OBJ_H.get(n, 600)

def fx_grid(frames: int):
    return FX_GRID.get(frames, FX_GRID[8] if frames > 6 else FX_GRID[6])

def numbers(k: str, v: dict) -> str:
    """항목 한 줄에 붙일 수치 설명"""
    t = kind(k)
    if t in ("char4", "boss4"):
        h = char_h(k)
        fly = any(f in k for f in FLY)
        return (f"[캔버스 1536×1024 · 가로 4칸(각 384×1024, 칸 가운데 x=192·576·960·1344) · 순서 남·서·북·동 · "
                f"{'몸 아래끝' if fly else '발끝'} 바닥선 y=960 · 키 {h}px(머리 약 {h // 3}px) · 칸 하나 안의 가로 폭 340px 이하]")
    if t == "weapon":
        return "[캔버스 1024×1536 · 무기를 세로로 똑바로 · 손잡이 끝 y=1480 · 날·끝 y=60 이상 · 가운데 x=512 · 폭 400px 이하]"
    if t == "icon":
        w, h = (v["size"][0] // 128, v["size"][1] // 128)
        cell = 960 // max(w, h)
        return f"[캔버스 1024×1024 · 칸 비율 {w}×{h} · 가운데 {w * cell}×{h * cell}px 상자 안에 꽉 차게(긴 쪽 95%) · 상자 밖은 투명]"
    if t == "floor":
        return "[캔버스 1024×1024 · 상하좌우 이음새 없음 · 게임 바닥 1칸 = 340px(한 장이 3×3칸) · 자갈 30~60px, 판석 160~340px, 풀잎 20~40px]"
    if t == "wall":
        return "[캔버스 1024×1024 · 좌우 이음새 없음(필수) · 한 장 = 벽 4칸 폭 × 벽 높이 1칸 · 돌·벽돌 가로 160~260px × 세로 90~130px · 맨 위 40px 윗선 띠, 맨 아래 60px 어두운 바닥 띠]"
    if t == "struct":
        return f"[캔버스 1536×1024 · 가운데 x=768 · 바닥 접점 y=990 · 높이 {STRUCT[k]}px · 입구 구멍은 가운데 아래(폭 약 300px, 높이 약 360px)]"
    if t == "object":
        return f"[캔버스 1024×1024 · 가운데 x=512 · 바닥 접점 y=980 · 높이 {obj_h(k)}px · 폭 900px 이하 · 아랫면은 가로:세로 2:1 마름모 바닥에 놓인 각도]"
    if t == "chunks6":
        return "[캔버스 1536×1024 · 3열×2줄 6칸(각 512×512, 칸 가운데 x=256·768·1280) · 각 칸 아래에서 24px 위가 바닥 접점 · 덩어리 높이 260~440px 섞기 · 폭 480px 이하]"
    if t == "fx":
        c, r, cw, ch = fx_grid(v["frames"])
        return f"[캔버스 {c * cw}×{r * ch} · {c}열×{r}줄 {v['frames']}칸(각 {cw}×{ch}) · 왼쪽 위부터 오른쪽, 다음 줄 순서 · 효과 중심 = 칸 가운데 · 크기는 칸의 80% 이내]"
    if t == "logo":
        return "[캔버스 1536×1024 · 로고는 가운데 1400×460 상자 안(y 282~742) · 상자 밖 투명]"
    if t == "bg":
        return "[캔버스 1536×1024 · 게임은 가운데 가로띠 1536×690(y 167~857)만 씀 → 중요한 것은 그 띠 안에 · 위아래 167px은 잘려도 되는 하늘·땅]"
    if t == "ui":
        cv, box, sl, mid = UI[k]
        s = f"[캔버스 {cv[0]}×{cv[1]} · 가운데 {box[0]}×{box[1]}px 상자에 꽉 차게"
        if sl: s += f" · 테두리 두께 정확히 {sl}px(네 모서리 장식은 {sl}×{sl} 안에) · 테두리 변은 곧고 같은 무늬 반복(늘여도 안 깨지게)"
        return s + f" · 가운데: {mid}]"
    return ""
