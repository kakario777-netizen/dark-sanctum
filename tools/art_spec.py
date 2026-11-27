"""그림 자리별 GPT 캔버스·배치 수치(spec)와 게임 넣기 규칙. gpt_list.py · import_art.py 가 함께 씀."""
# GPT 이미지는 1024×1024 / 1536×1024 / 1024×1536 세 크기만 나옴 → 그 안의 배치를 수치로 정하고, 넣을 때 잘라 맞춤
# ── 공통 축척: 캐릭터 칸 384×960(발끝 y=960) = 게임 96px → 그림 10px = 게임 1px. 주인공 키 720px = 게임 72px(타일 폭 64px 기준)
FLY = {"bird", "ghost", "vulture", "bat", "swarm", "wisp"}
MON_H = {"zombie": 700, "fallen": 430, "shaman": 420, "quillrat": 360, "skeleton": 720, "skeleton_mage": 720, "bird": 380, "beast": 860,
         "goatman": 790, "ghost": 680, "rogue_melee": 700, "rogue_spear": 700, "rogue_archer": 700, "cow": 900, "sandraider": 880,
         "huntress": 720, "scarab": 560, "vulture": 560, "mummy": 740, "guardian": 820, "viper": 760, "maggot": 360, "sandleaper": 470,
         "swarm": 440, "bat": 320, "fetish": 400,
         "zealot": 720, "thornhulk": 880, "frogdemon": 700, "wisp": 500, "knight": 780, "venomlord": 880, "minion": 880, "mauler": 800,
         "horror": 860, "succubus": 740, "golem": 820, "wolf": 520, "bear": 760, "demon": 700}
BOSS_H = {"council": 740, "mephisto": 900, "izual": 900, "diablo": 900, "shenk": 760, "nihlathak": 740, "ancient": 900, "baal": 900, "bloodraven": 760, "smith": 900, "countess": 760, "griswold": 880, "andariel": 900, "radament": 860, "summoner": 740, "duriel": 900}
# 무기 쥐는 손(주먹 가운데) 위치: 캔버스 1536×1024 절대 좌표, 순서 남·서·북·동 (heroview.gd HAND 와 같은 값: x-칸가운데)
HAND = {"idle": [(312, 700), (466, 690), (840, 700), (1454, 690)], "swing1": [(282, 470), (636, 450), (870, 470), (1284, 450)],
        "swing2": [(232, 740), (406, 700), (920, 640), (1514, 700)], "cast": [(322, 560), (416, 560), (830, 560), (1504, 560)]}
# 무기 겹치기: [게임 길이(그림 px, 주인공 720 기준), 손잡이 위치(무기 위끝에서 비율)] (heroview.gd WPN 과 같은 값)
WPN = {"sword": (520, .85), "axe": (480, .82), "mace": (460, .82), "pole": (900, .62), "spear": (900, .62), "throw": (260, .78), "bow": (640, .5), "staff": (760, .6)}
# 물건: (그림 폭, 그림 높이, 게임 높이px) — 게임은 그림을 잘라 높이만 맞추므로 폭:높이 비율이 그대로 게임 비율
OBJ = {"chest": (640, 540, 54), "chest_used": (640, 540, 54), "gchest": (700, 580, 58), "crate": (560, 520, 52), "barrel": (440, 500, 50),
       "urn": (400, 560, 56), "sarco": (880, 460, 50), "shrine": (640, 900, 90), "well": (800, 700, 70), "wp": (900, 380, 40),
       "cairn": (300, 700, 70), "bones": (500, 260, 26), "cage": (560, 880, 110), "corpse": (600, 240, 24), "tree": (740, 920, 160),
       "bportal": (680, 930, 96), "rportal": (680, 930, 96), "fountain": (700, 700, 70), "grimward": (500, 700, 70),
       "stairs_up": (760, 900, 130), "stairs_down": (900, 360, 51), "trap": (500, 260, 24)}
DECO = (600, 600, 90)
STRUCT = {"obj_entr_cave": (1060, 900, 170), "obj_entr_crypt": (1060, 900, 170), "obj_entr_tower": (720, 960, 240), "obj_gate_monastery": (1100, 960, 260)}
WALL_BAND = (182, 842)   # 벽 질감은 이 세로 띠(660px)만 씀: 게임 벽 한 칸 면 35.8×92px → 4칸 1024 : 660
FX_GRID = {8: (4, 2, 384, 512), 6: (3, 2, 512, 512), 4: (2, 2, 768, 512), 1: (1, 1, 1024, 1024)}
UI = {  # id: (캔버스, 그림 상자 w,h, 9조각 테두리 px(캔버스 기준), 가운데 처리) · 게임 테두리 두께(화면 px)는 UI_EDGE
    "btn_menu": ((1536, 1024), (1500, 280), 110, "어둡고 평평하게"),
    "select_slot": ((1536, 1024), (1500, 266), 90, "어둡고 평평하게"),
    "panel_box": ((1024, 1024), (1000, 1000), 120, "어둡고 평평하게(#120d09 근처 단색에 아주 약한 질감)"),
    "win_frame": ((1536, 1024), (1536, 1024), 120, "완전히 투명하게 비움"),
    "win_pane": ((1024, 1024), (1024, 1024), 60, "어둡고 평평하게, 무늬는 아주 약하게"),
    "win_cell": ((1024, 1024), (1000, 1000), 90, "움푹 들어간 어두운 단색"),
    "win_tab": ((1536, 1024), (1200, 400), 90, "어둡고 평평하게, 아래쪽 테두리 없음"),
    "win_doll": ((1024, 1024), (1000, 778), 0, "실루엣 자체(9조각 아님, 게임 칸 9:7과 같은 비율)"),
}
UI_EDGE = {"btn_menu": 18, "select_slot": 16, "panel_box": 22, "win_frame": 24, "win_pane": 10, "win_cell": 5, "win_tab": 8,
}

def kind(k: str) -> str:
    p = k.split("_")[0]
    if p in ("base", "cls", "mon", "npc", "npc2", "npc3", "npc4", "npc5", "merc", "sum"): return "char4"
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

def fam_of(k: str) -> str:
    return k.split("_", 1)[1].replace("_atk1", "").replace("_atk2", "") if "_" in k else k

def char_h(k: str) -> int:
    f = fam_of(k)
    if k.startswith("boss"): return BOSS_H.get(f, 900)
    if k.startswith(("mon", "sum")): return MON_H.get(f, 720)
    if k.startswith(("base", "cls")): return 720
    return 700

def obj_wh(k: str):
    if k in STRUCT: return STRUCT[k]
    if k.startswith("deco"): return DECO
    return OBJ.get(k.split("_", 1)[1] if "_" in k else k, (600, 600, 70))

def fx_grid(frames: int):
    return FX_GRID.get(frames, FX_GRID[8] if frames > 6 else FX_GRID[6])

def numbers(k: str, v: dict) -> str:
    """항목 한 줄에 붙일 수치 설명"""
    t = kind(k)
    if t in ("char4", "boss4"):
        h = char_h(k)
        fly = any(f in k for f in FLY)
        s = (f"[캔버스 1536×1024 · 가로 4칸(각 384×1024, 칸 가운데 x=192·576·960·1344) · 순서 남·서·북·동 · "
             f"{'몸 아래끝' if fly else '발끝'} 바닥선 y=960 · 키 {h}px(머리 꼭대기 y={960 - h}{', 머리 약 %dpx' % (h * 2 // 5) if k.startswith(('base', 'cls', 'npc', 'merc')) else ''}) · 칸 하나 안의 가로 폭 {360 if t == 'boss4' else 340}px 이하")
        if k.startswith(("base", "cls")) and not k.startswith(("cls_dru_wolf", "cls_dru_bear")):
            pose = k.rsplit("_", 1)[1]
            hp = HAND.get(pose, HAND["idle"])
            s += " · 무기 쥘 손은 대략 이 근처(자연스러우면 어긋나도 됨) " + " / ".join(f"{d} x={x},y={y}" for d, (x, y) in zip("남서북동", hp))
        return s + "]"
    if t == "weapon":
        L, g = WPN[k.split("_", 1)[1]]
        return f"[캔버스 1024×1536 · 무기를 세로로 똑바로 · 위끝 y=60, 아래끝 y=1480(길이 1420px 꽉 채움) · 쥐는 곳 가운데 y={60 + round(g * 1420)} · 가운데 x=512 · 폭 400px 이하 · 게임 길이 {L // 10}px(주인공 키 72px 기준)]"
    if t == "icon":
        w, h = (v["size"][0] // 128, v["size"][1] // 128)
        cell = 960 // max(w, h)
        return f"[캔버스 1024×1024 · 칸 비율 {w}×{h} · 가운데 {w * cell}×{h * cell}px 상자 안에 꽉 차게(긴 쪽 95%) · 상자 밖은 투명]"
    if t == "floor":
        return "[캔버스 1024×1024 · 상하좌우 이음새 없음 · 게임 바닥 1칸 = 340px(한 장이 3×3칸) · 자갈 30~60px, 판석 160~340px, 풀잎 20~40px]"
    if t == "wall":
        return "[캔버스 1024×1024 · 쓰는 곳은 가운데 가로띠 1024×660(y 182~842)만 · 띠 위아래는 아무거나(잘림) · 좌우 이음새 없음(필수) · 띠 = 벽 4칸 폭(칸당 256px) × 벽 높이 1칸 · 돌·벽돌 가로 150~250px × 세로 70~110px · 띠 맨 위 30px 윗선(쇠·돌 띠), 맨 아래 40px 어두운 바닥 띠]"
    if t == "struct":
        w, h, gh = STRUCT[k]
        return f"[캔버스 1536×1024 · 가운데 x=768 · 바닥 접점 y=990 · 크기 폭 {w}×높이 {h}px(위끝 y={990 - h}) · 입구 구멍은 가운데 아래(폭 {w * 28 // 100}px, 높이 {h * 40 // 100}px) · 게임 높이 {int(gh)}px]"
    if t == "object":
        w, h, gh = obj_wh(k)
        return f"[캔버스 1024×1024 · 가운데 x=512 · 바닥 접점 y=980 · 크기 폭 {w}×높이 {h}px(위끝 y={980 - h}, 좌우 x {512 - w // 2}~{512 + w // 2}) · 아랫면은 가로:세로 2:1 마름모 바닥에 놓인 각도 · 게임 높이 {gh}px]"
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
        if sl: s += f" · 테두리 두께 정확히 {sl}px(네 모서리 장식은 {sl}×{sl} 안에) · 테두리 변은 곧고 같은 무늬 반복(늘여도 안 깨지게) · 게임 테두리 {UI_EDGE[k]}px"
        return s + f" · 가운데: {mid}]"
    return ""
