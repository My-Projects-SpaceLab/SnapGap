"""D176: a video of the 4 surprise badges: old, better (D175), new (D176), at the game's own loudness. python3 tools/mix_badge_preview_d176.py OUT.mp4"""
import os
import subprocess
import sys
import tempfile
import numpy as np
from scipy.io import wavfile
from PIL import Image, ImageDraw, ImageFont
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SR = 44100
O, N = R + "/art_source/sound_old/", R + "/game/sound/test/"
L = [(n + " badge", [(k, 0, -3)]) for n, k in (("Rare", "badge_rare"), ("Epic", "badge_epic"), ("Legendary", "badge_legend"), ("Funny", "badge_funny"))]
W = (("1 OLD", (150, 170, 220), O), ("2 BETTER", (150, 225, 190), R + "/docs/sound_previews/v5/"), ("3 NEW", (255, 214, 107), R + "/docs/sound_previews/v6/"))


def mix(items, d, cap=3.4):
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
for i, (name, it) in enumerate(L):
    for j, (_, _, d) in enumerate(W):
        a = mix(it, d)
        a = a[:int(round(len(a) / SR * 30)) * SR // 30]
        im = Image.new("RGB", (1280, 720), (22, 14, 44))
        dr = ImageDraw.Draw(im)
        dr.text((640, 190), name, font=F(58), fill=(255, 255, 255), anchor="mm")
        for k, (w, c, _) in enumerate(W):
            x = 240 + 400 * k
            dr.rounded_rectangle((x - 170, 330, x + 170, 470), 40, fill=c if k == j else (40, 30, 70))
            dr.text((x, 400), w, font=F(54), fill=(22, 14, 44) if k == j else (100, 90, 130), anchor="mm")
        dr.text((640, 610), f"{i + 1} / {len(L)}", font=F(34), fill=(140, 130, 180), anchor="mm")
        im.save(f"{T}/{i}_{j}.png")
        aud.append(a)
        lst += f"file '{T}/{i}_{j}.png'\nduration {len(a) / SR:.5f}\n"
a = np.concatenate(aud)
print("length %.1f s, peak %.2f" % (len(a) / SR, np.abs(a).max()))
wavfile.write(T + "/a.wav", SR, (np.clip(a * min(1, .95 / np.abs(a).max()), -1, 1) * 32767).astype(np.int16))
open(T + "/l.txt", "w").write(lst + f"file '{T}/{len(L) - 1}_2.png'\n")
subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "concat", "-safe", "0", "-i", T + "/l.txt", "-i", T + "/a.wav", "-r", "30", "-pix_fmt", "yuv420p", "-c:v", "libx264", "-c:a", "aac", "-b:a", "192k", "-shortest", "-movflags", "+faststart", sys.argv[1]], check=True)
