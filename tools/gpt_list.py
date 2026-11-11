"""godot/art/slots.json → GPT 그림 목록 (id – 이름 / 태그 디테일). 그림이 이미 있는 것은 뺌. 사용: python3 tools/gpt_list.py [접두어]"""
import json, os, sys
root = os.path.join(os.path.dirname(__file__), "..", "godot", "art")
S = json.load(open(os.path.join(root, "slots.json")))
pre = sys.argv[1] if len(sys.argv) > 1 else ""
for k, v in S.items():
    if not k.startswith(pre) or any(os.path.exists(os.path.join(root, k + e)) for e in (".png", ".webp", ".jpg")): continue
    w, h = v["size"]
    print(f"{k} – {v['name']} ({w}×{h}{', ' + str(v['frames']) + '칸' if v['frames'] > 1 else ''})")
    print(f"{v['tag']} {v['desc']}")
