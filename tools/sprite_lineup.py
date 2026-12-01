"""Draw every sprite at its stored scale next to each other, belly / feet anchors on one line (check sizes)."""
import json, os
from PIL import Image, ImageDraw
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "art", "gappi")
meta = json.load(open(os.path.join(D, "sprites.json")))
ppm = meta["art_ppm"]; by = meta["belly_y_m"] * ppm
names = [n for n in meta["sprites"] if n != "shield"]
W = sum(meta["sprites"][n]["w"] for n in names) + 20 * len(names) + 40
H = 520; ground = 400
img = Image.new("RGBA", (W, H), (34, 30, 60, 255)); d = ImageDraw.Draw(img)
d.line([(0, ground), (W, ground)], fill=(200, 120, 90), width=3)
d.line([(10, ground), (10, ground - ppm)], fill=(255, 255, 255), width=3)          # 1 m
x = 30
for n in names:
    s = meta["sprites"][n]; im = Image.open(os.path.join(D, n + ".png"))
    a = s["anchor"]
    y = ground - by - a["y"] if a["on"] == "belly" else ground - a["y"]
    img.alpha_composite(im, (int(x), int(y)))
    d.text((x, ground + 10), n, fill=(255, 255, 255))
    x += s["w"] + 20
img.save(os.path.join(D, "..", "..", "..", "docs", "sprite_lineup.png"))
print(img.size)
