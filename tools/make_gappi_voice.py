"""Gappi's little voice + reaction sounds, made from scratch in code (ours, no licences). PREVIEW ONLY: not in the game.
A tiny creature voice: a buzzing source (many harmonics) shaped by vowel "mouth" filters, pitch moving like a cry.
Writes docs/sound_previews/gappi_<name>.mp3 and gappi_all.mp3 (all in a row with gaps).
Use:  python3 tools/make_gappi_voice.py
"""
import os
import subprocess
import wave

import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "docs", "sound_previews")
rng = np.random.default_rng(3)
VOW = {"a": (850, 1650), "o": (520, 950), "u": (380, 800), "e": (500, 2100), "i": (330, 2600), "ee": (300, 2800)}


def curve(points, n):
    """points: [(time 0..1, value)] -> smooth line of n samples"""
    t = np.linspace(0, 1, n)
    xs, ys = zip(*points)
    return np.interp(t, xs, ys)


def voice(dur, f0_pts, vowels, amp_pts, vib=6.0, vib_d=0.02, bright=1.0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    f0 = curve(f0_pts, n) * (1 + vib_d * np.sin(2 * np.pi * vib * t))
    ph = 2 * np.pi * np.cumsum(f0) / SR
    f1 = curve([(p, VOW[v][0]) for p, v in vowels], n)
    f2 = curve([(p, VOW[v][1]) for p, v in vowels], n)
    out = np.zeros(n)
    for k in range(1, 24):
        fk = f0 * k
        g = 1.0 / k ** (1.2 / bright)
        g = g * (np.exp(-((fk - f1) / 260) ** 2) * 3 + np.exp(-((fk - f2) / 380) ** 2) * 1.6 + 0.08)
        g = np.where(fk < SR / 2 - 500, g, 0)
        out += g * np.sin(k * ph)
    out *= curve(amp_pts, n)
    return out / (np.abs(out).max() + 1e-9)


def tone(dur, f_pts, amp_pts, kind="sine"):
    n = int(dur * SR)
    f = curve(f_pts, n)
    ph = 2 * np.pi * np.cumsum(f) / SR
    s = np.sin(ph) if kind == "sine" else np.sign(np.sin(ph)) * 0.4 + np.sin(ph) * 0.6
    return s * curve(amp_pts, n)


def noise(dur, amp_pts, smooth=1):
    n = int(dur * SR)
    x = rng.standard_normal(n)
    if smooth > 1:
        x = np.convolve(x, np.ones(smooth) / smooth, "same")
    return x * curve(amp_pts, n)


def mix(*parts):
    n = max(len(p[1]) + int(p[0] * SR) for p in parts)
    o = np.zeros(n)
    for start, s, vol in parts:
        i = int(start * SR)
        o[i:i + len(s)] += s * vol
    return o


def twinkle(start, n_stars=3, base=1800):
    return [(start + i * 0.12, tone(0.18, [(0, base * (1 + 0.25 * i)), (1, base * (1.1 + 0.25 * i))],
                                       [(0, 0), (0.05, 1), (1, 0)]), 0.18) for i in range(n_stars)]


SOUNDS = {
    # bonk on a wall: a soft thud + a short "eep!"
    "hit": lambda: mix(
        (0.0, tone(0.18, [(0, 140), (1, 55)], [(0, 1), (0.15, 0.7), (1, 0)]), 0.9),
        (0.0, noise(0.06, [(0, 1), (1, 0)], 8), 0.35),
        (0.04, voice(0.22, [(0, 900), (0.3, 1150), (1, 700)], [(0, "e"), (1, "i")], [(0, 0), (0.1, 1), (0.7, 0.8), (1, 0)]), 0.55)),
    # dizzy, rubbing the head: a wobbly "ooo-ooh" going down + small stars
    "dizzy": lambda: mix(
        (0.0, voice(0.9, [(0, 620), (0.3, 520), (0.6, 560), (1, 400)], [(0, "o"), (0.5, "u"), (1, "o")],
                    [(0, 0), (0.1, 1), (0.8, 0.8), (1, 0)], vib=7.5, vib_d=0.06), 0.6),
        *twinkle(0.35)),
    # surprise (an orb, a close call): a quick rising "huh?!"
    "surprise": lambda: mix(
        (0.0, voice(0.32, [(0, 480), (0.6, 980), (1, 1150)], [(0, "u"), (0.5, "a"), (1, "e")],
                    [(0, 0), (0.15, 1), (0.85, 0.9), (1, 0)], vib_d=0.01), 0.65),
        (0.27, tone(0.08, [(0, 1400), (1, 2200)], [(0, 1), (1, 0)]), 0.25)),
    # falling down a hole: "wheee-ooo" going down
    "fall": lambda: mix(
        (0.0, voice(1.0, [(0, 1100), (0.25, 1200), (1, 280)], [(0, "ee"), (0.4, "i"), (1, "u")],
                    [(0, 0), (0.08, 1), (0.7, 0.7), (1, 0)], vib=5, vib_d=0.015), 0.6),
        (0.0, noise(1.0, [(0, 0), (0.3, 0.4), (1, 0)], 30), 0.25)),
    # happy (new best / win pose): two little "yay!" chirps
    "happy": lambda: mix(
        (0.0, voice(0.16, [(0, 800), (1, 1050)], [(0, "a"), (1, "e")], [(0, 0), (0.2, 1), (1, 0)]), 0.55),
        (0.17, voice(0.26, [(0, 1050), (0.5, 1350), (1, 1250)], [(0, "a"), (1, "ee")], [(0, 0), (0.15, 1), (1, 0)]), 0.6),
        *twinkle(0.3, 2, 2200)),
}


def write(name, s):
    s = s / (np.abs(s).max() + 1e-9) * 0.85
    fade = int(0.01 * SR)
    s[-fade:] *= np.linspace(1, 0, fade)
    wav = os.path.join(OUT, "gappi_%s.wav" % name)
    with wave.open(wav, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((s * 32767).astype(np.int16).tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-b:a", "128k", wav[:-4] + ".mp3"], check=True)
    os.remove(wav)


def main():
    os.makedirs(OUT, exist_ok=True)
    allp = []
    for name, fn in SOUNDS.items():
        s = fn()
        write(name, s)
        allp.append(s)
        allp.append(np.zeros(int(0.7 * SR)))
        print(name, round(len(s) / SR, 2), "s")
    write("all", np.concatenate(allp))


if __name__ == "__main__":
    main()
