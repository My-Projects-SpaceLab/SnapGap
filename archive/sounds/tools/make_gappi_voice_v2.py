"""Gappi's voice, version 2: natural and soft, made to fit AROUND the game's own sounds. PREVIEW ONLY: not in the game.
(Version 1 = make_gappi_voice.py, kept.) Made from scratch in code: ours, no licences.

How the voice works (like a real small animal): a glottal pulse with small random pitch / loudness wobble and breath
that puffs with each pulse, through a moving mouth (4 resonances, small body), soft edges, a very small room.
No thump, star or chime inside: the game already plays those (bonk, new_best, pass...).

Writes docs/sound_previews/v2/gappi_<name>.mp3 (voice alone) and in_game_mix.mp3 (with the real game sounds, their real
volumes, the ducked music, at the real moments).
Use:  python3 tools/make_gappi_voice_v2.py
"""
import os
import subprocess

import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.io import wavfile
from scipy.signal import butter, fftconvolve, resample_poly, sosfiltfilt, stft

SR = 44100
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "docs", "sound_previews", "v2")
SFX = os.path.join(HERE, "..", "game", "sound", "sfx")
MUSIC = os.path.join(HERE, "..", "game", "sound", "music", "sunny.ogg")
BODY = 1.32          # small body: the mouth resonances sit this much higher than a grown-up's
MOUTH = {"a": (760, 1350, 2600), "o": (500, 900, 2500), "u": (340, 760, 2300), "e": (520, 1800, 2600),
         "i": (310, 2150, 2900), "m": (260, 1050, 2200)}


def smooth(points, n):
    xs, ys = zip(*points)
    return PchipInterpolator(xs, ys)(np.linspace(0, 1, n))


def drift(n, hz, rng):
    """slow random wobble around 0 (about -1..1)"""
    k = max(4, int(n / SR * hz) + 4)
    y = PchipInterpolator(np.linspace(0, 1, k), rng.standard_normal(k))(np.linspace(0, 1, n))
    return y / 1.6


def resonator(x, f, bw):
    """a mouth resonance whose pitch f moves in time (Klatt), run sample by sample"""
    r = np.exp(-np.pi * bw / SR)
    b = 2 * r * np.cos(2 * np.pi * f / SR)
    c = -r * r
    a = 1 - b - c
    out = np.empty(len(x))
    y1 = y2 = 0.0
    for i, (xi, ai, bi) in enumerate(zip(x.tolist(), a.tolist(), b.tolist())):
        y = ai * xi + bi * y1 + c * y2
        out[i] = y
        y2, y1 = y1, y
    return out


def voice(dur, f0, mouth, amp, breath=0.12, effort=0.5, wobble=0.012, seed=1):
    rng = np.random.default_rng(seed)
    n = int(dur * SR)
    a = np.clip(smooth(amp, n), 0, None)
    p = smooth(f0, n) * (1 + wobble * drift(n, 9, rng) + 0.004 * drift(n, 70, rng))
    ph = np.cumsum(p) / SR
    # voiced source: harmonics that fall off like a real voice; louder moments are brighter
    src = np.zeros(n)
    tilt = 1.35 - 0.6 * effort * a / max(a.max(), 1e-9)
    for k in range(1, 22):
        g = k ** -tilt * np.clip((9500 - p * k) / 1500, 0, 1)
        src += g * np.sin(2 * np.pi * k * ph + 0.35 * k)
    src *= a * (1 + 0.07 * drift(n, 45, rng))
    # breath: noise that puffs with each pulse, more of it at the start and the end
    nz = sosfiltfilt(butter(2, [900, 7500], "band", fs=SR, output="sos"), rng.standard_normal(n))
    puff = 0.55 + 0.45 * np.cos(2 * np.pi * ph)
    x = src + 4.0 * breath * nz * puff * np.sqrt(a) * (1.35 - 0.6 * a / max(a.max(), 1e-9))
    xs = [q for q, _ in mouth]
    y = np.zeros(n)
    for j, (bw, g) in enumerate(((260, 0.6), (260, 0.55), (360, 0.42))):
        f = PchipInterpolator(xs, [MOUTH[m][j] * BODY for _, m in mouth])(np.linspace(0, 1, n))
        y += g * resonator(x, f, bw)
    y = 0.75 * y + 0.25 * src                       # a little of the plain voice: warm, not hollow
    y = sosfiltfilt(butter(2, [230, 7000], "band", fs=SR, output="sos"), y)   # below 230 Hz belongs to the thump
    return y / (np.abs(y).max() + 1e-9)


def room(x, wet=0.10):
    rng = np.random.default_rng(5)
    n = int(0.16 * SR)
    ir = rng.standard_normal(n) * np.exp(-np.arange(n) / SR / 0.035)
    ir = sosfiltfilt(butter(2, [400, 4500], "band", fs=SR, output="sos"), ir)
    ir /= np.sqrt((ir ** 2).sum())
    w = fftconvolve(x, ir)
    out = np.concatenate([x, np.zeros(n - 1)]) + wet * w
    return out


def put(parts):
    n = max(int(t * SR) + len(s) for t, s, _ in parts)
    o = np.zeros(n)
    for t, s, g in parts:
        i = int(t * SR)
        o[i:i + len(s)] += s * g
    return o


# New Best chime = G major (its last note is a high G): Gappi's cheer uses D and G, lower, so they sing together
D5, G5, B5 = 587.3, 784.0, 987.8
SOUNDS = {
    "hit": lambda: voice(0.25, [(0, 560), (0.22, 700), (0.6, 540), (1, 390)], [(0, "e"), (0.35, "a"), (1, "u")],
                         [(0, 0), (0.09, 1), (0.4, 0.8), (0.75, 0.25), (1, 0)], breath=0.22, effort=0.8, seed=2),
    "dizzy": lambda: voice(1.0, [(0, 400), (0.18, 455), (0.42, 385), (0.62, 430), (1, 310)],
                           [(0, "m"), (0.2, "m"), (0.42, "u"), (0.65, "o"), (1, "m")],
                           [(0, 0), (0.12, 0.6), (0.3, 0.55), (0.45, 1), (0.7, 0.7), (1, 0)],
                           breath=0.16, effort=0.25, wobble=0.022, seed=4),
    "surprise": lambda: put([
        (0.0, voice(0.30, [(0, 430), (0.25, 520), (0.6, 740), (1, 690)], [(0, "u"), (0.35, "o"), (0.7, "a"), (1, "o")],
                    [(0, 0), (0.2, 0.7), (0.5, 1), (0.8, 0.5), (1, 0)], breath=0.2, effort=0.55, seed=7), 1.0)]),
    # a short "wah!": over before the game's falling whistle comes down to his notes; the whistle does the rest
    "fall": lambda: voice(0.36, [(0, 470), (0.3, 640), (0.55, 620), (1, 500)], [(0, "u"), (0.3, "a"), (1, "o")],
                          [(0, 0), (0.15, 0.9), (0.35, 1), (0.7, 0.5), (1, 0)], breath=0.17, effort=0.6, seed=9),
    "happy": lambda: put([
        (0.0, voice(0.17, [(0, D5 * 0.9), (0.4, D5), (1, D5 * 1.03)], [(0, "i"), (0.4, "e"), (1, "a")],
                    [(0, 0), (0.2, 0.9), (0.6, 0.8), (1, 0)], breath=0.13, effort=0.6, seed=11), 0.8),
        (0.18, voice(0.36, [(0, D5 * 1.05), (0.25, G5), (0.6, G5 * 1.01), (1, G5 * 0.86)], [(0, "u"), (0.25, "a"), (1, "i")],
                     [(0, 0), (0.18, 1), (0.55, 0.75), (1, 0)], breath=0.13, effort=0.6, seed=12), 1.0)]),
}
VOICE_DB = {"hit": -9.0, "dizzy": -15.0, "surprise": -11.0, "fall": -13.0, "happy": -10.0}      # in the mix


def sfx(name, db=0.0, pitch=1.0):
    sr, x = wavfile.read(os.path.join(SFX, name + ".wav"))
    x = x.astype(float) / 32768
    if x.ndim > 1:
        x = x.mean(1)
    x = resample_poly(x, SR, int(sr * pitch)) if sr * pitch != SR else x
    return x * 10 ** (db / 20)


def words(start, n=8):
    """the game-over line: the ping as it lands, a tick per word, a soft end"""
    p = [(start, sfx("line_ping"), 1.0)]
    p += [(start + 0.08 + i * 0.075, sfx("ui_tap", -4.0), 1.0) for i in range(n)]
    return p + [(start + 0.08 + n * 0.075, sfx("pass", -7.0, 0.9), 1.0)]


# moment -> (the game's own sounds now, when Gappi's voice comes in)
SCENES = {
    "hit": lambda: ([(0, sfx("bonk"), 1.0)] + words(0.65), 0.07),
    "dizzy": lambda: ([], 0.0),                    # put by hand after the words of "hit"
    "surprise": lambda: ([(0, sfx("pass", -3.0, 1.15), 1.0)], 0.34),
    "fall": lambda: ([(0, sfx("fall", -4.0), 1.0)] + words(0.65), 0.02),
    "happy": lambda: ([(0, sfx("new_best"), 1.0)], 0.56),
}


def level(x):
    e = np.sqrt(np.convolve(x * x, np.ones(2205) / 2205, "same"))
    return e.max()


def save(name, x):
    x = x.copy()
    f = int(0.006 * SR)
    x[-f:] *= np.linspace(1, 0, f)
    tmp = os.path.join(OUT, name + ".wav")
    wavfile.write(tmp, SR, (np.clip(x, -1, 1) * 32767).astype(np.int16))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-b:a", "192k", tmp[:-4] + ".mp3"], check=True)
    os.remove(tmp)


def clash(v, g):
    """how much of the voice fights: the share of its energy where the game sound is nearly as loud (within 10 dB)
    in the same moment and on nearly the same notes"""
    n = max(len(v), len(g))
    V, G = (np.abs(stft(np.pad(q, (0, n - len(q))), SR, nperseg=1024)[2]) ** 2 for q in (v, g))
    k = np.ones((5, 1)) / 5
    G = fftconvolve(G, k, "same")
    V = V * (V > V.max() * 1e-4)
    return float(V[G >= V * 0.1].sum() / V.sum())


def main():
    os.makedirs(OUT, exist_ok=True)
    made = {}
    for name, fn in SOUNDS.items():
        x = room(fn())
        made[name] = x / level(x)
        save("gappi_" + name, x / np.abs(x).max() * 0.75)
    mix, at = [], 0.6
    for name in ["hit", "fall", "surprise", "happy"]:
        game, when = SCENES[name]()
        v = made[name] * 10 ** (VOICE_DB[name] / 20)
        mix += [(at + t, s, g) for t, s, g in game] + [(at + when, v, 1.0)]
        print(f"{name:9} {len(v) / SR:.2f}s  fights with the game sound: {100 * clash(put([(when, v, 1.0)]), put(game)):.0f}%")
        end = 1.9
        if name == "hit":
            mix.append((at + 1.65, made["dizzy"] * 10 ** (VOICE_DB["dizzy"] / 20), 1.0))
            end = 3.4
        if name == "fall":
            end = 2.6
        at += end
    voices = put(mix)
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-ss", "20", "-t", str(len(voices) / SR + 1), "-i", MUSIC, "-f", "f32le",
                          "-ac", "1", "-ar", str(SR), "-"], capture_output=True, check=True).stdout
    m = np.frombuffer(raw, np.float32).astype(float)[:len(voices)]
    m = sosfiltfilt(butter(1, 1600, fs=SR, output="sos"), m) * 10 ** (-9 / 20)         # after a crash: -4 -5 dB, muffled
    full = voices.copy()
    full[:len(m)] += m
    print("mix peak", round(20 * np.log10(np.abs(full).max()), 1), "dB")
    save("in_game_mix", full / max(1.0, np.abs(full).max() / 0.9))


if __name__ == "__main__":
    main()
