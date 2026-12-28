"""시작 이야기 '엠버폴의 밤' 네 장면. 결과 pixellab/out/s1_*"""
import json, os
B = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); S = ", detailed pixel art illustration, dark fantasy, wide cinematic scene, muted cold night colors with warm orange ember light, no text, no letters, no frame, no border"
L = [("hearth", "a colossal ancient stone hearth bowl with a gentle golden fire on top of a snowy mountain, tiny medieval villages with warm windows in the valley below, night sky"),
     ("fall", "the colossal stone hearth bowl on the mountain cracked in half, hundreds of burning embers falling like meteors from the dark night sky over a small medieval village"),
     ("wish", "a kneeling hooded peasant holding a glowing ember in both hands in the dark, orange burning cracks spreading up the arms, huge monstrous shadow rising on the wall behind"),
     ("hero", "back view of a lone broad shouldered bearded warrior with fur and a leather armor walking on a snowy road toward a small camp with a campfire and wooden palisade, faint orange glow in his chest, falling embers in the night sky")]
T = [{"name": "s1_" + n, "path": "/create-image-pixen", "body": {"description": d + S, "image_size": {"width": 384, "height": 216}, "detail": "highly detailed", "no_background": False, "view": "side", "seed": 8100 + i}} for i, (n, d) in enumerate(L)]
json.dump({"par": 4, "tasks": T}, open(f"{B}/pixellab/job.json", "w"), ensure_ascii=False, indent=0); print(len(T))
