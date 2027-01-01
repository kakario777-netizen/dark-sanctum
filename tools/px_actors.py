"""8방향 기본 모습(픽셀랩 캐릭터) → 게임 시트(세로 8방향, 칸 64) / 필드 물건 그림 자리"""
import json, os
from PIL import Image
B = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); A = f"{B}/godot/art/"; P = f"{B}/pixellab/pick/"; S = json.load(open(A + "slots.json"))
DIR = ["south", "south-east", "east", "north-east", "north", "north-west", "west", "south-west"]
def cape(i):                                              # 재기사 뒷모습 하나만 주황 망토로 나온 것 → 다른 방향과 같은 검붉은색
    import numpy as np
    a = np.array(i).astype(float); r, g, b = a[..., 0], a[..., 1], a[..., 2]; m = (a[..., 3] > 0) & (r > 60) & (r < 205) & (g > r * .38) & (g < r * .72) & (b < g * .75); a[m, 1] = r[m] * .16; a[m, 2] = r[m] * .26; a[m, 0] *= .9; return Image.fromarray(a.clip(0, 255).astype("uint8"))
def sheet(src, dst):
    im = [Image.open(f"{B}/pixellab/out/{src}/c_rotation_urls_{d}.png").convert("RGBA") for d in DIR]; im[3] = cape(im[3]) if dst == "px_m_knight" else im[3]; im = [__import__("px_anim").faceless(i) if q_ not in (3, 4, 5) else i for q_, i in enumerate(im)] if dst == "px_m_wisp5" else im; c = max(i.width for i in im); o = Image.new("RGBA", (c, c * 8))
    for k, i in enumerate(im): o.paste(i, ((c - i.width) // 2, k * c + c - i.height))
    if dst == "px_m_imp":                                 # 잿빛 살을 검붉은 재 빛으로
        import numpy as np
        a = np.array(o).astype(float); rgb = a[..., :3]; g = (rgb.max(-1) - rgb.min(-1) < 26) & (rgb.max(-1) > 40) & (rgb.max(-1) < 185); a[g, :3] = rgb[g] * (.98, .66, .60); o = Image.fromarray(a.clip(0, 255).astype("uint8"))
    foot = max(i.getbbox()[3] + c - i.height for i in im); o.save(A + dst + ".png"); S[dst] = {"kind": "sheet", "size": list(o.size), "frames": 1, "cell": c, "base": 64, "foot": foot}; print(dst, c, foot, [i.getbbox() for i in im][:3])
for k, v in json.load(open(f"{B}/pixellab/npc1_pick.json")).items(): sheet(f"npc1_{k}_{v}", "px_npc_" + k)
for k in ("zombie", "imp", "quill", "merc", "brute", "shaman"): sheet("m1_" + k, "px_m_" + k)
for k in ("rogue", "lancer", "skel", "raven"): sheet("m2_" + k, "px_m_" + k)
for k in ("archer", "goat", "crow", "skarcher", "skmage", "afflicted", "wraith", "mayor", "stargazer"): sheet("m3_" + k, "px_m_" + k)
for k in ("smith", "matron", "vampire", "doll", "arach"): sheet("m4_" + k, "px_m_" + k)
for k, d in (("piglet", "pigs"), ("hog", "pigh"), ("ironboar", "pigi"), ("hollow", "hollow")): sheet("m5_" + k, "px_m_" + d)
for k in ("smith", "magic", "potion", "gambler", "captain", "dye", "water", "ferry"): sheet("n2_" + k, "px_npc2_" + k)
for k in ("leaper", "panther", "slinger", "scarab", "vulture", "raider", "maggot", "viper", "mummy", "unraveler"): sheet("m6_" + k, "px_m_" + k)
for k in ("bat", "embalmer", "darkelder", "queen", "baboon", "brute2"): sheet("m7_" + k, "px_m_" + k)
for k in ("reader", "king"): sheet("m8_" + k, "px_m_" + k)
for k in ("smith", "potion", "gambler", "captain", "magic", "chief", "netgran"): sheet("n3_" + k, "px_npc3_" + k)
for k in ("mosquito", "hulk", "blow", "dshaman", "frog", "zealot", "cantor", "bonedoll"): sheet("m9_" + k, "px_m_" + k)
for k in ("council", "gaon"): sheet("m10_" + k, "px_m_" + k)
for k in ("smith", "potion", "gambler", "captain", "magic", "chief", "watch"): sheet("n4_" + k, "px_npc4_" + k)
for k in ("hound", "houndma", "weeper", "spitter", "knight", "shoulder", "glass", "convict", "seohan", "judge", "forgeman", "mujin"): sheet("m11_" + k, "px_m_" + k)
if os.path.exists(f"{B}/pixellab/out/m12_oven"):
    for k in ("smith", "potion", "gambler", "captain", "magic", "chief", "rope"): sheet("n5_" + k, "px_npc5_" + k)
    for k, d in (("sleeper", "sleeper"), ("yeti", "yeti"), ("icewolf", "icewolf"), ("iceworm", "iceworm"), ("owl", "owl"), ("icicle", "icicle"), ("stag", "stag"), ("golem", "golem"), ("wisp2", "wisp5"), ("doran", "haesol"), ("nuri", "nuri"), ("garam", "garam"), ("oven", "oven")): sheet("m12_" + k, "px_m_" + d)
def put(n, src, fr=1): i = Image.open(P + src + ".png"); i.save(A + n + ".png"); S[n] = {"kind": "prop", "size": list(i.size), "frames": fr, "native": 1}
for n, s in {"obj_chest": "chest", "obj_chest_used": "chest_open", "obj_lchest": "chest", "obj_lchest_used": "chest_open", "obj_gchest": "gchest", "obj_gchest_used": "gchest_open", "obj_hchest": "chest", "obj_hchest_used": "chest_open", "obj_crate": "crate", "obj_barrel": "barrel", "obj_barrel_used": "barrel_open", "obj_urn": "urn",
             "obj_shrine": "shrine", "obj_well": "well", "obj_bones": "bones", "obj_cage": "cage", "obj_corpse": "corpse", "obj_stash": "stash", "obj_wp": "wp"}.items(): put(n, s)
put("obj_bportal", "bportal_anim", 8); put("obj_rportal", "rportal_anim", 8); put("obj_fire", "campfire_anim", 8)
_b = Image.open(f"{B}/pixellab/out/p1_burrow/image.png").convert("RGBA"); _b = _b.crop(_b.getbbox()); _b.save(A + "obj_burrow.png"); S["obj_burrow"] = {"kind": "prop", "size": list(_b.size), "frames": 1, "native": 1}
json.dump(S, open(A + "slots.json", "w"), ensure_ascii=False, indent=1)
