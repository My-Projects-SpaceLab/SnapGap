"""D173: a video with each sound: what players hear NOW, then the NEW one (key 2), at the game's own loudness. python3 tools/mix_sound_preview_d173.py OUT.mp4"""
import os
import subprocess
import sys
import tempfile
import numpy as np
from scipy.io import wavfile
from PIL import Image, ImageDraw, ImageFont
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SR = 44100
O, N = R + "/game/sound/sfx/", R + "/game/sound/test/"
L = [("Hits a wall (hit + dizzy)", [("bonk", 0, 0)], [("bonk", 0, 0), ("gappi_hit", .07, -8), ("gappi_dizzy", .40, -9)]),
     ("Falls down", [("fall", 0, 0)], [("fall", 0, 0), ("gappi_fall", .02, -9)]),
     ("Opens a gap, goes through, it snaps shut", [("throw", 0, 0), ("pass", .3, -3), ("snap", .62, 1)], [("throw", 0, 0), ("pass", .3, -3), ("snap", .62, 1)]),
     ("5 Perfects in a row", [(f"perfect_{i+1}", i * .38, 0) for i in range(5)], [(f"perfect_{i+1}", i * .38, 0) for i in range(5)]),
     ("Jump, land, high jump", [("jump", 0, -4), ("land", .4, -8), ("jump_high", .75, 0)], [("jump", 0, -4), ("land", .4, -8), ("jump_high", .75, 0)]),
     ("Coins", [("coin", i * .14, -6) for i in range(5)], [("coin", i * .14, -6) for i in range(5)]),
     ("Power-up, then crystal", [("power_up", 0, 0), ("crystal", .8, 0)], [("power_up", 0, 0), ("crystal", .8, 0)]),
     ("Glass wall breaks", [("glass_break", 0, 0)], [("glass_break", 0, 0)]),
     ("Surprise badge", [("badge_epic", 0, -3)], [("badge_pop", 0, -2), ("badge_epic", .44, -7)]),
     ("Legendary badge", [("badge_legend", 0, -3)], [("badge_pop", 0, -2), ("badge_legend", .44, -7)]),
     ("Celebration: new best", [("new_best", 0, 0)], [("new_best", 0, 0), ("gappi_happy", .5, -9)]),
     ("Celebration: unlock", [("unlock", 0, 0)], [("unlock", 0, 0)]),
     ("Game over", [("game_over", 0, -5)], [("game_over", 0, -5)])]


def mix(items, d, cap=2.6):
    o = np.zeros((int(7 * SR), 2))
    last = 0
    for n, t, db in items:
        x = wavfile.read(d + n + ".wav")[1].astype(float) / 32768
        x = np.stack([x, x], 1) if x.ndim == 1 else x
        i = int(t * SR)
        o[i:i + len(x)] += x * 10 ** (db / 20)
        last = max(last, i + len(x))
    n = min(last, int(cap * SR))
    if n < last: o[n - 8000:n] *= np.linspace(1, 0, 8000)[:, None]
    return o[:n + int(.45 * SR)]


F = lambda s: ImageFont.truetype(R + "/game/fonts/fredoka-600.woff", s)
T = tempfile.mkdtemp()
aud, lst = [], ""
for i, (name, old, new) in enumerate(L):
    for j, (it, d) in enumerate(((old, O), (new, N))):
        a = mix(it, d)
        a = a[:int(round(len(a) / SR * 30)) * SR // 30]
        im = Image.new("RGB", (1280, 720), (22, 14, 44))
        dr = ImageDraw.Draw(im)
        dr.text((640, 190), name, font=F(58), fill=(255, 255, 255), anchor="mm")
        for k, (w, c) in enumerate((("NOW", (150, 170, 220)), ("NEW", (255, 214, 107)))):
            x = 400 + 480 * k
            dr.rounded_rectangle((x - 170, 330, x + 170, 470), 40, fill=c if k == j else (40, 30, 70))
            dr.text((x, 400), w, font=F(66), fill=(22, 14, 44) if k == j else (100, 90, 130), anchor="mm")
        dr.text((640, 610), f"{i + 1} / {len(L)}", font=F(34), fill=(140, 130, 180), anchor="mm")
        im.save(f"{T}/{i}_{j}.png")
        aud.append(a)
        lst += f"file '{T}/{i}_{j}.png'\nduration {len(a) / SR:.5f}\n"
a = np.concatenate(aud)
print("length %.1f s, peak %.2f" % (len(a) / SR, np.abs(a).max()))
wavfile.write(T + "/a.wav", SR, (np.clip(a * min(1, .95 / np.abs(a).max()), -1, 1) * 32767).astype(np.int16))
open(T + "/l.txt", "w").write(lst + f"file '{T}/{len(L) - 1}_1.png'\n")
subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "concat", "-safe", "0", "-i", T + "/l.txt", "-i", T + "/a.wav", "-r", "30", "-pix_fmt", "yuv420p", "-c:v", "libx264", "-c:a", "aac", "-b:a", "192k", "-shortest", "-movflags", "+faststart", sys.argv[1]], check=True)
