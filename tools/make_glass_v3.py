"""D163: the glass wall for a fast game. At speed the eye loses all small detail, so: clear light blue, two strong bright
edges, a few BIG slanted bands of light. No tiles, bubbles or dust. (Version 2: make_glass_v2.py. Old one: art_source/before_d163/)
Use: python3 tools/make_glass_v3.py"""
import os
import numpy as np
from PIL import Image
H, W = 2000, 160                      # 5 m x 0.4 m
y, x = np.mgrid[0:H, 0:W].astype(float)
u = x / (W - 1)
e = np.clip(np.abs(u - .5) * 2, 0, 1)[..., None] ** 2.2
rgb = np.array([120, 182, 226.]) * (1 - e) + np.array([222, 246, 255.]) * e
g = (0.5 + 0.5 * np.cos(y / H * 2 * np.pi * 2))[..., None]         # a slow change of light along the height
rgb = rgb * (0.90 + 0.13 * g)
al = 0.40 + 0.34 * e[..., 0]
def add(m, c, k):
    global rgb, al
    m = np.clip(m * k, 0, 1)
    rgb = rgb * (1 - m[..., None]) + np.array(c, float) * m[..., None]
    al = al * (1 - m) + m
s = y + x * 1.0
soft = lambda c, w: np.clip((w - np.abs(s - c)) / 3.0, 0, 1)
for c, w, k in ((330, 74, .36), (470, 26, .46), (1060, 88, .34), (1215, 28, .44), (1690, 70, .32), (1810, 22, .42)):
    add(soft(c, w), (246, 253, 255), k)
add((x < 11) * 1., (255, 255, 255), .96)
add((x > W - 11) * 1., (196, 232, 250), .92)
add(np.exp(-((x - 17) / 4.) ** 2) + np.exp(-((x - W + 17) / 4.) ** 2), (74, 130, 185), .42)
out = np.dstack([np.clip(rgb, 0, 255), np.clip(al, 0, 1) * 255]).astype(np.uint8)
Image.fromarray(out, "RGBA").save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "art", "world", "wall_glass.png"))
