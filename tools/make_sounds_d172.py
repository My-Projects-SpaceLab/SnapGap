"""D172: short game sounds built from REAL recordings (CC0: art_source/sounds_cc0/), cut, layered and tuned for SnapGap.
Sizes come from real play: a hole is passed ~0.25 s after it opens; the badge has popped in 0.44 s after its card opens;
the game-over line lands 0.65 s after a crash. No computer "voice": Gappi's reactions are soft, bubbly toy sounds.
Writes to docs/sound_previews/v4/ (preview) or, with --game, to game/sound/sfx/.  Use: python3 tools/make_sounds_d172.py [--game]"""
import glob
import os
import subprocess
import sys
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, fftconvolve, sosfiltfilt
HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "..", "art_source", "sounds_cc0")
SR = 44100
_c = {}


def rec(name, pitch=1.0, a=0.0, b=None, fade=0.02):
    """a recording: faster / higher with pitch, cut from a to b seconds (after the pitch)"""
    if name not in _c:
        f = glob.glob(os.path.join(SRC, "*", name + ".*"))[0]
        raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", f, "-f", "f32le", "-ac", "1", "-ar", str(SR), "-"], capture_output=True, check=True).stdout
        x = np.frombuffer(raw, np.float32).astype(float)
        _c[name] = x / np.abs(x).max()
    x = _c[name]
    x = np.interp(np.arange(0, len(x) - 1, pitch), np.arange(len(x)), x)[int(a * SR):int(b * SR) if b else None].copy()
    n = min(int(fade * SR), len(x) // 2)
    x[-n:] *= np.cos(np.linspace(0, np.pi / 2, n)) ** 2
    if a > 0:
        x[:60] *= np.linspace(0, 1, 60)
    return x


def lay(*p):
    o = np.zeros(max(int(t * SR) + len(s) for t, s, _ in p))
    for t, s, g in p:
        o[int(t * SR):int(t * SR) + len(s)] += s * g
    return o


def eq(x, lo=None, hi=None):
    if lo: x = sosfiltfilt(butter(1, lo, "high", fs=SR, output="sos"), x)
    if hi: x = sosfiltfilt(butter(1, hi, fs=SR, output="sos"), x)
    return x


def space(x, sec=0.35, wet=0.10, seed=3):
    rng = np.random.default_rng(seed)
    n = int(sec * SR)
    ir = sosfiltfilt(butter(2, [450, 6500], "band", fs=SR, output="sos"), rng.standard_normal(n)) * np.exp(-np.arange(n) / SR * 6.9 / sec)
    ir /= np.sqrt((ir ** 2).sum())
    w = fftconvolve(x, ir) * wet
    w[:len(x)] += x
    return w


def end(x, sec):
    n = int(sec * SR)
    x = np.pad(x, (0, max(0, n - len(x))))[:n].copy()
    f = int(min(0.12, sec * 0.35) * SR)
    x[-f:] *= np.cos(np.linspace(0, np.pi / 2, f)) ** 2
    return x


def warm(freqs, sec, up=0.006):
    """a soft felt-bell chord, only to give a recording its note"""
    t = np.arange(int(sec * SR)) / SR
    return sum((np.sin(2 * np.pi * f * t) + 0.25 * np.sin(4 * np.pi * f * t) * np.exp(-6 * t)) * np.exp(-t * 4.6 / sec) for f in freqs) / len(freqs) * np.minimum(1, t / up)


C5, E5, G5, C6, E6, G6 = 523.3, 659.3, 784.0, 1046.5, 1318.5, 1568.0
B = 0.44            # the badge has popped in
ratchet = [(0.00, 0.85, .16), (0.105, 1.0, .22), (0.20, 1.25, .28), (0.275, 1.55, .34)]


def surprise_hole():     # pulled into the galaxy hole ... nothing ... POP, it is out, glitter falls
    pull = rec("reverse-whoosh-short-strong", 1.0, 0.0, 0.352, 0.006)
    return end(space(lay((0.0, pull, .62), (B, rec("pop-large-bubble", 0.92), .95), (B, rec("pop-large-out", 1.25), .45),
                         (B + .035, rec("shimmer-medium-sparkle", 0.95), .30), (B + .01, warm([C5, G5, E6], .8), .26)), .5, .10), 1.25)


def surprise_chest():    # a small treasure box winds up click click click ... the latch ... it opens and shines
    p = [(t, eq(rec("mechanical-ratchet-light", pi, 0.0, 0.085, 0.03), 500), g) for t, pi, g in ratchet]
    p += [(0.36, rec("mechanical-latch-light", 1.05), .70), (B, eq(rec("props-box-open", 1.35, 0.10, 0.42, 0.10), 200), .42),
          (B + .02, rec("shimmer-short-bright", 1.0), .36), (B + .02, warm([C5, E5, G5], .5), .20), (B + .13, warm([C6, E6], .55), .20), (B + .24, warm([G6], .6), .16),
          (B + .10, rec("shimmer-medium-sparkle", 1.12), .16)]
    return end(space(lay(*p), .55, .11), 1.30)


def surprise_heart():    # dum-dum ... (your heart) ... silence ... a burst of paper stars
    return end(space(lay((0.02, eq(rec("impact-deep-soft", 1.15, 0.0, 0.16, 0.08), None, 260), .80), (0.20, eq(rec("impact-deep-soft", 1.32, 0.0, 0.14, 0.08), None, 300), .62),
                         (B, rec("celebration-popper", 1.05), .62), (B, rec("pop-medium-bubble", 1.0), .55), (B + .03, rec("shimmer-short-sparkle", 1.0), .30),
                         (B + .02, warm([C5, G5, C6, E6], .7), .24)), .5, .09), 1.15)


S = {
    "surprise_1_hole": surprise_hole, "surprise_2_chest": surprise_chest, "surprise_3_heart": surprise_heart,
    # glass: the hole opens = one clean fingertip on real glass; breaking = the pane, the crack, falling pieces
    "glass_open": lambda: end(space(lay((0, rec("impactGlass_light_001", 1.22), .85), (.012, rec("glass_005", 1.12), .28)), .12, .07), .15),
    "glass_break2": lambda: end(space(lay((0, eq(rec("impactGlass_heavy_001", .92), None, 5000), .80), (.004, rec("glass_004", .94), .75), (.018, rec("impactGlass_medium_004", 1.05, 0, .22), .50),
                                          (.105, rec("impactGlass_light_003", 1.5), .20), (.175, rec("impactGlass_light_001", 1.85), .15), (.265, rec("glass_005", 1.6), .10), (.345, rec("impactGlass_light_003", 2.1), .07)), .28, .09), .62),
    # hit: a soft heavy body on stone (goes with the game's bonk); dizzy: a small wobble, his head going round
    "gappi_hit": lambda: end(lay((0, rec("impact-medium-soft", 1.0), .70), (0, eq(rec("impactSoft_heavy_001", 1.12, 0, .16), 45), .65)), .20),
    "gappi_dizzy": lambda: end(eq(rec("notification-failure-wobble", .94), None, 3200), .30),
    "gappi_fall": lambda: end(eq(rec("move-spring", 1.25), 250, 5000), .28),
    "gappi_happy": lambda: end(space(rec("notification-success-bubble", 1.0, .035), .25, .07), .42),
}


def main():
    game = "--game" in sys.argv
    out = os.path.join(HERE, "..", "game", "sound", "sfx") if game else os.path.join(HERE, "..", "docs", "sound_previews", "v4")
    os.makedirs(out, exist_ok=True)
    for k, f in S.items():
        x = f()
        x = np.tanh(x / np.abs(x).max() * 1.05) / np.tanh(1.05) * .72
        x[:30] *= np.linspace(0, 1, 30)
        wavfile.write(os.path.join(out, k + ".wav"), SR, (x * 32767).astype(np.int16))
        print(f"{k:18}{len(x) / SR:.2f} s")


if __name__ == "__main__":
    main()
