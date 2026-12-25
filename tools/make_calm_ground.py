"""D163: calm ground for high speed: the same land pictures, smeared sideways by about one screen frame at speed and with
softer contrast. The game fades them in over the sharp ones as you get faster (eyes rest; walls and Gappi stay sharp).
Use: python3 tools/make_calm_ground.py"""
import os
import numpy as np
from PIL import Image
from scipy.ndimage import uniform_filter1d
W = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "art", "world")
GROUND_H_M = float(__import__("re").search(r"GROUND_H_M := ([\d.]+)", open(os.path.join(W, "..", "..", "scripts", "main.gd")).read()).group(1))
for n in ("frost", "purple", "tile"):
    a = np.asarray(Image.open(os.path.join(W, f"ground_mid_{n}.png")).convert("RGBA")).astype(float)
    al = a[..., 3:] / 255
    k = int(a.shape[0] / GROUND_H_M * 0.24)                 # metres of smear -> pixels
    p = np.concatenate([a[..., :3] * al, al], -1)
    for _ in range(2):
        p = uniform_filter1d(p, k, axis=1, mode="wrap")      # wrap: the strip still repeats with no join
    rgb = p[..., :3] / np.maximum(p[..., 3:], 1e-3)
    row = rgb.mean(1, keepdims=True)                        # softer: 45% toward the row's own mean colour
    rgb = rgb * 0.55 + row * 0.45
    light = np.clip((rgb.mean(-1, keepdims=True) - 120) / 100, 0, 1)
    rgb = rgb * (1 - 0.13 * light)                          # the very bright top 13% softer
    out = np.dstack([np.clip(rgb, 0, 255), p[..., 3] * 255]).astype(np.uint8)
    im = Image.fromarray(out, "RGBA")
    im.resize((im.width // 4, im.height), Image.LANCZOS).save(os.path.join(W, f"ground_calm_{n}.png"))
    print(n, im.size, "smear", k, "px")
