"""투창 든 모습: 촉이 늘 바라보는 쪽을 향하게. 사용: python3 tools/px_jav_state.py <갑옷>"""
import json, sys
from px_gear_atk_job import B, BODY
t = int(sys.argv[1])
S = " Exactly one weapon, the same weapon in every direction. Same man, same bearded face, same hair tied back, same quilted brown leather vest, same bracers, trousers and boots, same colors and body size. Full color pixel art. Nothing else added."
P = {"r3": "He holds one short throwing javelin in his right hand at hip height: a thin brown wooden shaft, a small silver steel leaf-shaped tip with a sharp point. The tip points the way he faces, the wooden end behind him. His left arm hangs free. The whole javelin is drawn from tip to end, shorter than he is tall, with empty space around it.",
     "r4": "Ready to throw: his right hand holds one short throwing javelin raised beside his right ear, the shaft level, the small silver steel leaf-shaped tip in front pointing the way he faces, the brown wooden end behind his head. His left arm is stretched a little forward for balance. The whole javelin is drawn from tip to end, with empty space around it."}
json.dump({"par": 2, "tasks": [{"name": f"g{t}_jav_{k}", "path": "/create-character-state", "body": {"character_id": BODY[t], "state_name": f"g{t}_jav", "override_frame_size": {"width": 144, "height": 144}, "seed": 22400 + i, "edit_description": d + S}} for i, (k, d) in enumerate(P.items())]}, open(f"{B}/pixellab/job.json", "w"), ensure_ascii=False, indent=0)
