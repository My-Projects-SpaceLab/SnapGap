"""D162 previews (owner listens first; NOT in the game): Gappi's voice 3, glass, badge reveal, smooth song change.
All made in code: ours, no licences. Older tries are kept (make_gappi_voice.py, make_gappi_voice_v2.py).

Writes archive/sounds/previews/v3/*.mp3. Use:  python3 tools/make_sound_previews_v3.py
"""
import os
import subprocess
import sys

import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.io import wavfile
from scipy.signal import butter, fftconvolve, resample_poly, sosfilt, sosfiltfilt

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
SR = 44100
OUT = os.path.join(HERE, "..", "archive", "sounds", "previews", "v3")
SND = os.path.join(HERE, "..", "game", "sound")


def T(s):
    return np.arange(int(SR * s)) / SR


def path(pts, n):
    xs, ys = zip(*pts)
    return PchipInterpolator(xs, ys)(np.linspace(0, 1, n))


def band(x, lo, hi, o=2):
    return sosfiltfilt(butter(o, [lo, hi], "band", fs=SR, output="sos"), x)


def lay(*parts):
    n = max(int(t * SR) + len(s) for t, s, _ in parts)
    o = np.zeros(n)
    for t, s, g in parts:
        o[int(t * SR):int(t * SR) + len(s)] += s * g
    return o


def hall(x, sec=0.5, wet=0.15, lo=500, hi=6000, seed=5):
    """a smooth little space (no metal echo)"""
    rng = np.random.default_rng(seed)
    n = int(sec * SR)
    ir = band(rng.standard_normal(n), lo, hi) * np.exp(-np.arange(n) / SR * 6.9 / sec) * np.minimum(1, np.arange(n) / 400)
    ir /= np.sqrt((ir ** 2).sum())
    w = fftconvolve(x, ir)
    w[:len(x)] += x / max(wet, 1e-6)
    return w * wet


def norm(x, pk=0.75):
    return x / (np.abs(x).max() + 1e-9) * pk


# ------------------------------------------------ Gappi's voice 3 ------------------------------------------------
def coo(dur, f, amp, mouth, seed, gem=0.0):
    """small, round, clear: a tiny rabbit-size voice that slides between notes, mouth opening = brighter.
    gem = a faint crystal ring that follows him (his crown)"""
    rng = np.random.default_rng(seed)
    n = int(dur * SR)
    a = np.clip(path(amp, n), 0, None)
    m = np.clip(path(mouth, n), 0, 1)
    k = max(5, int(dur * 9) + 4)
    wob = PchipInterpolator(np.linspace(0, 1, k), rng.standard_normal(k))(np.linspace(0, 1, n))
    f0 = path(f, n) * (1 + 0.005 * wob + 0.010 * np.sin(2 * np.pi * 6.2 * np.arange(n) / SR) * np.linspace(0, 1, n))
    ph = 2 * np.pi * np.cumsum(f0) / SR
    x = np.sin(ph) + (0.10 + 0.22 * m) * np.sin(2 * ph + 0.4) + (0.02 + 0.10 * m) * np.sin(3 * ph + 1.1) + 0.035 * m * np.sin(4 * ph)
    air = band(rng.standard_normal(n), 1800, 6500)
    x = x * a + 0.05 * air / air.std() * a ** 0.7 * (1 - 0.5 * m)
    if gem:
        g = np.sin(3 * ph + 0.3 * np.sin(ph * 0.5)) * a ** 1.5
        x += gem * g
    return x


def voice_set(gem):
    D6, E6, G6, A6 = 1174.7, 1318.5, 1568.0, 1760.0
    return {
        # a tiny startled "mip!" (the game's own thump stays the hit)
        "hit": norm(hall(coo(0.20, [(0, 900), (0.25, 1330), (1, 820)], [(0, 0), (0.12, 1), (0.45, 0.7), (1, 0)],
                             [(0, 0.1), (0.25, 0.9), (1, 0.1)], 1, gem), 0.30, 0.10)),
        # rubbing his head: a sleepy "moo-oo-oo", three small rocks, each lower
        "dizzy": norm(hall(coo(1.15, [(0, 760), (0.14, 900), (0.32, 740), (0.47, 850), (0.64, 690), (0.78, 760), (1, 560)],
                               [(0, 0), (0.1, 0.9), (0.31, 0.45), (0.46, 0.85), (0.63, 0.4), (0.77, 0.7), (1, 0)],
                               [(0, 0), (0.14, 0.45), (0.32, 0.1), (0.47, 0.4), (0.64, 0.1), (0.78, 0.3), (1, 0)], 2, gem), 0.45, 0.13)),
        # losing the ground: a short "ee-yip!" that stays above the game's falling whistle
        "fall": norm(hall(coo(0.30, [(0, 1450), (0.35, 1500), (0.7, 1980), (1, 1850)], [(0, 0), (0.12, 0.7), (0.4, 0.5), (0.65, 1), (1, 0)],
                              [(0, 0.2), (0.4, 0.3), (0.7, 1), (1, 0.3)], 3, gem), 0.35, 0.12)),
        # new best: "pi-pii!" two happy notes in the chime's own key (G)
        "happy": norm(hall(lay(
            (0.0, coo(0.13, [(0, D6 * 0.93), (0.4, D6), (1, D6)], [(0, 0), (0.2, 1), (0.6, 0.7), (1, 0)], [(0, 0.2), (0.4, 0.8), (1, 0.4)], 4, gem), 0.85),
            (0.15, coo(0.34, [(0, E6), (0.2, G6), (0.6, G6), (0.8, A6 * 0.99), (1, G6)], [(0, 0), (0.15, 1), (0.55, 0.65), (0.75, 0.6), (1, 0)],
                       [(0, 0.3), (0.25, 1), (1, 0.4)], 5, gem), 1.0)), 0.45, 0.14)),
    }


# ------------------------------------------------ glass ------------------------------------------------
def ping(f, sec, seed):
    """one piece of glass: overtones of a thin plate, high ones die first"""
    rng = np.random.default_rng(seed)
    t = T(sec)
    x = np.zeros(len(t))
    for r, a in ((1, 1), (2.32, 0.55), (4.25, 0.32), (6.63, 0.18), (9.38, 0.09)):
        fr = f * r * rng.uniform(0.99, 1.01)
        if fr < 17000:
            x += a * np.sin(2 * np.pi * fr * t + rng.uniform(0, 6)) * np.exp(-t * (7 + 5.5 * r) / sec * 0.55)
    return x * np.minimum(1, t / 0.0006)


def glass_break():
    rng = np.random.default_rng(21)
    crack = band(rng.standard_normal(int(0.05 * SR)), 1500, 12000) * np.exp(-T(0.05) * 95)
    body = band(rng.standard_normal(int(0.16 * SR)), 350, 1600) * np.exp(-T(0.16) * 32)       # the pane giving way
    parts = [(0.0, norm(crack), 0.75), (0.004, norm(body), 0.5)]
    for i in range(10):                                                                     # big shards, close together
        parts.append((0.006 + 0.07 * rng.random() ** 1.5, ping(rng.uniform(1500, 3400), rng.uniform(0.16, 0.34), 30 + i), rng.uniform(0.07, 0.17)))
    t = 0.12
    for i in range(24):                                                                     # small pieces falling, fewer and softer
        t += rng.exponential(0.018 + 0.0022 * i)
        parts.append((t, ping(rng.uniform(3000, 6800), rng.uniform(0.05, 0.15), 60 + i), 0.10 * np.exp(-t * 1.9) * rng.uniform(0.5, 1.2)))
    return norm(hall(lay(*parts), 0.4, 0.16, 900, 9000))


def glass_open():
    """the hole opens in glass: a finger on a wine glass, then a clear 'ting' (the game plays a plain hiss now)"""
    t = T(0.42)
    f = 1174.7
    rub = (np.sin(2 * np.pi * f * t) + 0.35 * np.sin(2 * np.pi * 2 * f * t + 0.6) + 0.2 * np.sin(2 * np.pi * f * 1.004 * t)) * np.sin(np.pi * np.minimum(t / 0.30, 1)) ** 2
    return norm(hall(lay((0.0, rub, 0.35), (0.10, ping(2349.3, 0.32, 5), 0.5), (0.16, ping(3520.0, 0.26, 6), 0.28)), 0.5, 0.2, 900, 9000), 0.6)


# ------------------------------------------------ surprise badge ------------------------------------------------
def sfx(name, db=0.0, pitch=1.0):
    sr, x = wavfile.read(os.path.join(SND, "sfx", name + ".wav"))
    x = x.astype(float) / 32768
    x = x.mean(1) if x.ndim > 1 else x
    if int(sr * pitch) != SR:
        x = resample_poly(x, SR, int(sr * pitch))
    return x * 10 ** (db / 20)


def chime(f, sec, seed=0):
    t = T(sec)
    x = np.sin(2 * np.pi * f * t) + 0.32 * np.sin(2 * np.pi * 2.0 * f * t) * np.exp(-3 * t) + 0.14 * np.sin(2 * np.pi * 3.0 * f * t) * np.exp(-7 * t)
    return x * np.exp(-t * 5.2 / sec) * np.minimum(1, t / 0.004)


def reveal():
    """'what is it...?' -> it opens: stars climb and gather, one tiny held breath, then a soft bloom (C major, the badges' key)"""
    rng = np.random.default_rng(8)
    scale = [523.3, 659.3, 784.0, 1046.5, 1318.5, 1568.0, 2093.0, 2637.0]
    parts = []
    t = 0.0
    for i, f in enumerate(scale):
        parts.append((t, chime(f, 0.5), 0.10 + 0.022 * i))
        t += 0.056 - 0.0045 * i
    n = int(0.37 * SR)
    rise = band(rng.standard_normal(n), 700, 7000) * np.linspace(0, 1, n) ** 2.6
    rise[-int(0.03 * SR):] *= np.linspace(1, 0, int(0.03 * SR))
    parts.append((0.0, norm(rise), 0.10))
    b = 0.44                                         # the moment the badge picture has popped in (0.45 s), after a tiny held breath
    tt = T(1.6)
    swell = sum(np.sin(2 * np.pi * f * (1 + d) * tt) for f in (261.6, 392.0, 523.3, 659.3) for d in (-0.0015, 0.0015))
    parts.append((b, swell / 8 * np.minimum(1, tt / 0.03) * np.exp(-tt * 2.6), 0.42))
    for i, f in enumerate((1046.5, 1318.5, 1568.0, 2093.0)):
        parts.append((b + 0.012 * i, chime(f, 1.3), 0.17))
    for i in range(12):
        parts.append((b + 0.12 + 0.75 * rng.random(), chime(rng.choice([2093.0, 2637.0, 3136.0, 4186.0]), 0.45), 0.035))
    return norm(hall(lay(*parts), 1.1, 0.22, 400, 8000), 0.7)


# ------------------------------------------------ songs ------------------------------------------------
def song(name, start, sec):
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-ss", str(start), "-t", str(sec), "-i", os.path.join(SND, "music", name + ".ogg"),
                          "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, 2).astype(float)


def sweep_low(x, cut):
    """low-pass whose cutoff follows `cut` (one value per sample), in short blocks"""
    out = np.empty_like(x)
    zi = np.zeros((1, 2, x.shape[1]))
    B = 512
    for i in range(0, len(x), B):
        c = float(np.clip(cut[min(i, len(cut) - 1)], 80, 20000))
        out[i:i + B], zi = sosfilt(butter(2, c, fs=SR, output="sos"), x[i:i + B], axis=0, zi=zi)
    return out


def ramp(t, a, b):
    return np.clip((t - a) / (b - a), 0, 1)


def replay_change(new):
    """run in land 2, a crash at 6 s, Play again at 9.5 s -> song 1. The game now, or the new way."""
    n = int(24 * SR)
    t = np.arange(n) / SR
    crash, again = 6.0, 9.5
    old = song("glass_bell", 70.0, 24)[:n]
    dead = (t >= crash) & (t < again)
    # the game: 5 dB softer and muffled while the card is open
    duck = np.interp(t, [0, crash, crash + 0.42, again, again + 0.42, 24], [0, 0, -5, -5, 0, 0])
    if not new:
        cut = np.where(dead, 1600 + 18400 * np.exp(-(t - crash) * 5), np.where(t >= again, 20000 - 18400 * np.exp(-np.maximum(t - again, 0) * 5), 20000))
        inc = np.zeros((n, 2))
        i = int(again * SR)
        s = song("midnight", 62.0, 24 - again)            # comes back in the middle of the song, drums on
        inc[i:i + len(s)] = s[:n - i]
        k = ramp(t, again, again + 3.5)
        x = old * (1 - k)[:, None] + inc * k[:, None]
        x = sweep_low(x, cut)
    else:
        # the old song melts away (its drums and highs go first), the new one starts at its own quiet opening
        go = 3.2
        cut_old = np.where(t < crash, 20000, np.where(t < again, 1600 + 18400 * np.exp(-(t - crash) * 5), 1600 * np.exp(-(t - again) * 0.75)))
        k = ramp(t, again, again + go)
        a = sosfilt(butter(1, 30, "high", fs=SR, output="sos"), sweep_low(old, cut_old), axis=0) * np.cos(k * np.pi / 2)[:, None]
        inc = np.zeros((n, 2))
        i = int((again + 0.25) * SR)
        s = song("midnight", 0.0, 24 - again)
        s = s[:n - i]
        inc[i:i + len(s)] = s
        kin = np.sin(ramp(t, again + 0.25, again + 2.4) * np.pi / 2)
        x = a + inc * kin[:, None]
    g = 10 ** ((duck - 4) / 20)
    x = x * g[:, None]
    for name, at in (("bonk", crash), ("ui_tap", again)):
        q = sfx(name)
        x[int(at * SR):int(at * SR) + len(q)] += q[:, None] * 0.8
    return x


def save(name, x):
    x = np.atleast_2d(x.T).T
    x = x * min(1.0, 0.92 / np.abs(x).max())
    f = int(0.01 * SR)
    x[-f:] *= np.linspace(1, 0, f)[:, None]
    p = os.path.join(OUT, name + ".wav")
    wavfile.write(p, SR, (x * 32767).astype(np.int16))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", p, "-b:a", "192k", p[:-4] + ".mp3"], check=True)
    os.remove(p)


def main():
    os.makedirs(OUT, exist_ok=True)
    gap = 1.0
    for tag, gem in (("A_soft_bunny", 0.0), ("B_crystal_bunny", 0.10)):
        v = voice_set(gem)
        # each voice with the game's own sound, at the real moment
        scene = [(0.0, sfx("bonk"), 1.0), (0.09, v["hit"], 0.5), (1.3, v["dizzy"], 0.32)]
        a = 1.3 + 1.5 + gap
        scene += [(a, sfx("fall", -3), 1.0), (a + 0.02, v["fall"], 0.42)]
        a += 1.2 + gap
        scene += [(a, sfx("new_best"), 1.0), (a + 0.60, v["happy"], 0.42)]
        save("voice_" + tag, lay(*scene))
        for k in v:
            save("solo_%s_%s" % (tag[0], k), v[k])
    save("glass_break_now_then_new", lay((0, sfx("glass_break"), 1.0), (1.6, glass_break(), 1.0)))
    fizz = np.random.default_rng(1).uniform(-1, 1, int(SR * 0.0625)) * np.linspace(1, 0, int(SR * 0.0625)) * 0.1 * 0.63
    save("glass_hole_now_then_new", lay((0, fizz, 1.0), (1.2, glass_open(), 0.7)))
    save("badge_reveal_now_then_new", lay((0, sfx("badge_rare", -3), 1.0), (3.6, reveal(), 0.9), (3.6 + 0.44, sfx("badge_rare", -7), 1.0)))
    save("song_change_1_now", replay_change(False))
    save("song_change_2_new", replay_change(True))


if __name__ == "__main__":
    main()
