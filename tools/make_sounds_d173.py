"""D173: the whole sound set again, a test the owner said no to (kept in archive/sounds/key2_set). Still needed: make_badges_d175.py uses its tools.
Cut from free sound packs (CC0: art_source/sounds_cc0/), no code-made tones: plucked strings, steel drum, glass, wood, snap,
soft body thumps, a crowd and a party popper. One family: glass + string + wood, all tuned to D (the key of songs 1-3; only
D E G A are used, so they fit the minor songs and the major one). Stereo. Loudness = the same as the old sound it stands for.
Use: python3 tools/make_sounds_d173.py [folder with the full packs, to copy newly used recordings]"""
import glob
import multiprocessing
import os
import shutil
import subprocess
import sys
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, fftconvolve, resample_poly, sosfilt, sosfiltfilt
HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "..", "art_source", "sounds_cc0")
OLD = os.path.join(HERE, "..", "game", "sound", "sfx")
OUT = os.path.join(HERE, "..", "archive", "sounds", "key2_set")
PACKS = sys.argv[1] if len(sys.argv) > 1 else ""
SR = 44100
UP = 4
_c = {}


def raw(name):
    """a recording, 4x finer (so it can be played faster / slower cleanly), peak 1"""
    if name not in _c:
        f = [p for p in glob.glob(os.path.join(SRC, "*", name + ".*"))]
        if not f and PACKS:
            q = [p for p in glob.glob(os.path.join(PACKS, "**", name + ".*"), recursive=True) if p.endswith((".mp3", ".flac"))][0]
            to = os.path.join(SRC, "wyzowl" if "fastmotion" in q else ("opengameart" if "opengameart" in q else "kenney"))
            os.makedirs(to, exist_ok=True)
            f = [shutil.copy(q, to)]
        x = np.frombuffer(subprocess.run(["ffmpeg", "-loglevel", "error", "-i", f[0], "-f", "f32le", "-ac", "1", "-ar", str(SR), "-"],
                                         capture_output=True, check=True).stdout, np.float32).astype(float)
        _c[name] = resample_poly(x / np.abs(x).max(), UP, 1)
    return _c[name]


def rec(name, rate=1.0, a=0.0, b=None, fade=0.02, bend=None):
    """play a recording at `rate` (a number, or bend = f(time) for a pitch that moves); a, b = seconds in the recording"""
    x = raw(name)[int(a * SR * UP):int(b * SR * UP) if b else None]
    top = rate * (1.0 if bend is None else float(np.max(bend(np.linspace(0, .5, 200)))))
    if top > 1.02:                       # played faster: take away what would fold back as a harsh edge
        x = sosfiltfilt(butter(6, 20000 / top, fs=SR * UP, output="sos"), x)
    if bend is None:
        pos = np.arange(0, len(x) - 1, rate * UP)
    else:
        t = np.arange(int(SR * 6)) / SR
        pos = np.cumsum(np.maximum(bend(t), 0.05)) * rate * UP
        pos = pos[pos < len(x) - 1]
    y = np.interp(pos, np.arange(len(x)), x)
    n = min(int(fade * SR), len(y) // 2)
    y[-n:] *= np.cos(np.linspace(0, np.pi / 2, n)) ** 2
    if a > 0:
        y[:50] *= np.linspace(0, 1, 50)
    return y


N = {k: 440 * 2 ** ((m - 69) / 12) for k, m in dict(D2=38, A2=45, D3=50, G3=55, A3=57, D4=62, E4=64, G4=67, A4=69, D5=74, E5=76, G5=79, A5=81,
                                                    D6=86, E6=88, G6=91, A6=93, D7=98, E7=100, A7=105).items()}


def cut(x, sec, f=0.03):
    n = min(len(x), int(sec * SR))
    y = x[:n].copy()
    k = min(int(f * SR), n // 2)
    y[-k:] *= np.cos(np.linspace(0, np.pi / 2, k)) ** 2
    return y


def pz(n, sec=0.35, bend=None):          # a real plucked string
    return cut(rec("jingles_PIZZI09", N[n] / 294.7, 0.118, None, 0.05, bend), sec, sec * .5)


def pan_(n, sec=0.6, bend=None):         # a real steel drum
    return cut(rec("jingles_STEEL00", N[n] / 315.0, 0.105, None, 0.1, bend), sec, sec * .5)


def gl(n, sec=0.4, bend=None):           # a real glass
    return cut(rec("foley-glass-touch", N[n] / 1776.0, 0, None, 0.05, bend), sec, sec * .5)


def gm(n, sec=0.4, bend=None):           # a real thicker glass
    return cut(eq(eq(rec("impactGlass_medium_004", N[n] / 898.0, 0, None, 0.05, bend), 200), 200), sec, sec * .5)


def eq(x, lo=None, hi=None):
    if lo: x = sosfiltfilt(butter(1, lo, "high", fs=SR, output="sos"), x)
    if hi: x = sosfiltfilt(butter(1, hi, fs=SR, output="sos"), x)
    return x


def snap_(r=1.0):                        # the finger snap: the game's own mark
    return lay((0, rec("click-snap-firm", r), .8), (.001, rec("click-clap-firm", r * 1.1), .45))[0]


def lay(*p):
    """layers (start, sound, loudness, side -1..1) -> stereo"""
    o = np.zeros((2, max(int(q[0] * SR) + len(q[1]) for q in p)))
    for q in p:
        s = q[3] if len(q) > 3 else 0.0
        i = int(q[0] * SR)
        o[0, i:i + len(q[1])] += q[1] * q[2] * np.cos((s + 1) * np.pi / 4) * 1.414
        o[1, i:i + len(q[1])] += q[1] * q[2] * np.sin((s + 1) * np.pi / 4) * 1.414
    return o


def room(x, sec=0.35, wet=0.10):
    """a small real-feeling room, different left and right"""
    n = int(sec * SR)
    o = np.pad(x, ((0, 0), (0, n)))
    for c in (0, 1):
        r = sosfiltfilt(butter(2, [400, 7500], "band", fs=SR, output="sos"), np.random.default_rng(5 + c).standard_normal(n)) * np.exp(-np.arange(n) / SR * 6.9 / sec)
        r[:int(.006 * SR)] = 0
        r /= np.sqrt((r ** 2).sum())
        w = fftconvolve(x[c], r) * wet
        o[c, :len(w)] += w[:o.shape[1]]
    return o


def end(x, sec, fade=True):
    n = int(sec * SR)
    x = np.pad(x, ((0, 0), (0, max(0, n - x.shape[1]))))[:, :n].copy()
    f = int(min(0.2, sec * 0.4) * SR) if fade else 400
    x[:, -f:] *= np.cos(np.linspace(0, np.pi / 2, f)) ** 2
    return x


up = lambda a, b, s: (lambda t: a + (b - a) * np.minimum(t / s, 1) ** .6)
B = 0.44                                 # a surprise badge has popped in 0.44 s after its card opens


def perfect(i):
    n, hi = [("D5", "D6"), ("E5", "E6"), ("G5", "G6"), ("A5", "A6"), ("D6", "D7")][i]
    p = [(0, pz(n, .32), .85), (0, gl(hi, .40), .42), (.055, gl(hi, .35), .16, .6), (0, rec("click-snap-soft", 1.2), .25)]
    if i >= 3: p += [(.05, rec("shimmer-short-sparkle", 1.122), .16, -.4)]
    if i == 4: p += [(.0, pz("A5", .3), .45, -.4), (.09, gl("A7", .3), .12, .5), (0, pan_("D5", .5), .35)]
    return end(room(lay(*p), .4, .12), [.36, .38, .40, .46, .60][i])


def run(ns, step, voice, g=.7, wide=.5):
    return [(i * step, voice(n), g, wide * (-1) ** i) for i, n in enumerate(ns)]


def bloom(at, big=1.0):                  # the "snap ... and it opens" chord
    return [(at, snap_(), .75 * big), (at, pan_("D5", 1.0), .55 * big), (at + .012, pan_("A5", .9), .36 * big, -.5), (at + .024, gl("E6", .9), .30 * big, .5),
            (at + .036, gl("D7", .8), .20 * big, -.3), (at, eq(rec("impact-medium-soft", .95), None, 900), .55 * big)]


def crowd(at, sec, g):
    return [(at, cut(rec("celebration-applause-small", 1.0, 1.0), sec, sec * .7) * np.minimum(1, np.arange(int(min(sec, 1.9) * SR))[:len(cut(rec("celebration-applause-small", 1.0, 1.0), sec))] / (.12 * SR)), g)]


def badge_pop():                         # the game's own move: something is pulled into a gap (backwards), a breath of nothing, SNAP: it is there
    back = rev(.385, (0, pan_("D4", .5), .45), (0, pan_("A4", .5), .4), (0, gl("E6", .4), .35), (0, gl("A6", .4), .2))
    k = int(.012 * SR)
    back[-k:] *= np.linspace(1, 0, k)
    ticks = [(t, rec("click-snap-soft", r), g, s) for t, r, g, s in ((0.0, 1.0, .16, -.7), (.13, 1.15, .20, .7), (.225, 1.35, .25, -.5), (.295, 1.6, .30, .5), (.345, 1.9, .34, 0))]
    return end(room(lay((0, back, .75), *ticks, *bloom(B, 1.25), (B + .03, rec("shimmer-medium-sparkle", 1.122), .30, .2)), .5, .13), 1.35)


def dizzy():                             # little glass stars going round his head: left, middle, right, each one a bit lower and wobbly
    w = lambda t: 1 + .05 * np.sin(2 * np.pi * 9 * t)
    p = [(i * .085, gl(n, .22, w), g, s) for i, (n, g, s) in enumerate((("A6", .55, -.8), ("E6", .5, 0), ("G6", .46, .8), ("D6", .42, 0), ("E6", .34, -.8), ("A5", .30, .3)))]
    return end(room(lay(*p, (0, pan_("D4", .6, lambda t: 1 + .07 * np.sin(2 * np.pi * 5.5 * t)), .55)), .3, .10), .66)


def rev(sec, *p):                        # layers played backwards, ending exactly at `sec`
    x = lay(*p)[0][:int(sec * SR)]
    return np.pad(x, (0, int(sec * SR) - len(x)))[::-1] * np.linspace(0.02, 1, int(sec * SR)) ** 1.5


S = {
    # --- Gappi's own reactions ---
    "gappi_hit": lambda: end(lay((0, eq(rec("impactPunch_medium_002", 1.4), 110), .55), (0, pz("A4", .24, lambda t: 1.35 * np.exp(-t * 5) + .25), 1.0), (.004, rec("squish-5", 1.35), .50)), .26),
    "gappi_dizzy": dizzy,
    "gappi_fall": lambda: end(room(lay((0, pz("D5", .5, lambda t: 1.25 - 1.5 * t + .05 * np.sin(2 * np.pi * 14 * t)), .8), (.03, gl("D6", .45, lambda t: 1.2 - 1.3 * t), .30, .4)), .3, .10), .46),
    "gappi_happy": lambda: end(room(lay(*run(["D5", "G5", "A5", "D6"], .075, lambda n: pz(n, .22), .75, .35), (.225, gl("D7", .35), .28), (0, rec("pop-small-bubble", 1.0), .35), (.075, rec("pop-small-bubble", 1.15), .35),
                                             (.15, rec("pop-small-bubble", 1.3), .35)), .3, .10), .52),
    # --- the gap ---
    "throw": lambda: end(room(lay((0, rec("swish-hard", 1.25, .015), .55), (0, gl("A6", .22, lambda t: 1.0 - 1.6 * t), .55), (0, pz("A5", .14), .35)), .2, .10), .20),
    "hole_open": lambda: end(room(lay((0, eq(rec("transform-grow", 1.6), 300), .4), (.1, gl("A6", .3), .5), (.14, gl("D7", .3), .3, .5)), .3, .12), .40),
    "hole_warn": lambda: end(lay((0, rec("foley-wood-touch", 2.81), .9, -.25), (.12, rec("foley-wood-touch", 2.81), .9, .25)), .19),
    "snap": lambda: end(room(lay((0, snap_(), 1.0), (.002, rec("impact-light-hard", .9), .55), (.004, gl("D7", .10), .14)), .16, .10), .17),
    "pass": lambda: end(room(lay((0, rec("zip-in-medium", 1.15, .02), .55, -.7), (.10, rec("swish-soft", 1.0), .50, .7), (.13, gl("A6", .25), .40, .1), (.185, gl("D7", .28), .36, .5)), .3, .12), .42),
    "glass_open": lambda: end(room(lay((0, gm("A5", .14), .8), (0, eq(eq(rec("impactGlass_light_001", 1.3), 260), 260), .5), (.016, gl("E7", .14), .25)), .12, .08), .17),
    "whoosh": lambda: end(room(lay((0, rec("whoosh-medium-medium", 1.1), .8), (0, eq(rec("boom-hit-soft", 1.1), None, 300), .3)), .2, .06), .55),
    "fizz": lambda: end(lay((0, eq(rec("click-snap-soft", .8), 300), .5), (0, rec("foley-card-touch", 1.0), .6)), .09),
    # --- crashes ---
    "bonk": lambda: end(room(lay((0, eq(eq(rec("impactPlank_medium_002", 1.35), 320), 320), 1.7), (0, eq(rec("impactPunch_heavy_002", 1.25), 90), .10), (0, eq(rec("foley-wood-touch", N["A4"] / 417.0), 150), 1.0), (.001, eq(eq(rec("impactWood_medium_002", 1.7, 0, .25), 300), 300), 1.6), (0, snap_(.8), .28)), .22, .10), .32),
    "crush": lambda: end(room(lay((0, snap_(.8), .6), (.004, eq(eq(rec("impactMining_002", 1.2), 170), 170), 1.5), (.01, eq(rec("impactPunch_heavy_001", 1.1), 70), .40), (.05, rec("squish-4", .9), .85)), .25, .08), .42),
    "fall": lambda: end(room(lay((0, pan_("D5", .85, lambda t: 1.2 * np.exp(-t * 1.7) * (1 + .03 * np.sin(2 * np.pi * 8 * t))), .9), (0, rec("faller-1s-soft", 1.1), .22), (.0, gl("D6", .5, lambda t: 1.2 * np.exp(-t * 1.7)), .25)), .4, .10), .78),
    "splash": lambda: end(room(lay((0, rec("splash-1", .9), .7), (.01, rec("props-splash", .9), .8), (0, eq(rec("impact-deep-soft", 1.6, 0, .3), None, 400), .35), (.22, rec("bubbles-2", 1.1), .35, .3)), .3, .08), .78),
    "glass_break": lambda: end(room(lay((0, eq(eq(rec("impactGlass_heavy_001", .95), 260), 260), .75), (.003, eq(eq(rec("impactGlass_medium_001", 1.0), 260), 260), .55), (.012, eq(eq(rec("impactGlass_heavy_003", 1.2), 260), 260), .45), (.07, eq(eq(rec("impactGlass_light_003", 1.5), 260), 260), .32, -.7),
                                             (.125, eq(eq(rec("impactGlass_light_001", 1.8), 260), 260), .26, .7), (.20, gl("E7", .2), .20, -.5), (.275, gl("A7", .2), .14, .6), (.35, gl("D7", .25), .10, -.2), (0, rec("appear-burst", 1.6, 0, .3), .25)), .3, .09), .66),
    "drop_wall": lambda: end(room(lay((0, rec("faller-1s-soft", 1.5, .02, .8), .22), (0, eq(rec("riser-1s-soft", 2.15, 0, 1.08), 250), .20), (.5, eq(rec("boom-hit-medium", 1.1), 40), .40), (.5, eq(eq(rec("impactMining_001", 1.0), 220), 220), 1.8), (.505, eq(eq(rec("impactPlank_medium_001", 1.0), 300), 300), 1.4)), .35, .08), 1.10),
    "crumble": lambda: end(room(lay((0, rec("impactMining_003", 1.6, 0, .5), .5, -.3), (.07, rec("impactPlate_light_000", 1.3), .45, .4), (.12, rec("impactMining_000", 2.0, 0, .4), .40, .2), (.20, rec("impactPlate_light_003", 1.6), .30, -.5)), .2, .07), .48),
    # --- moving ---
    "jump": lambda: end(lay((0, pz("A4", .13, up(.92, 1.25, .1)), .75), (0, rec("pop-small-out", .9), .45), (0, rec("foley-fabric-touch", 1.6, .01), .18)), .14),
    "jump_high": lambda: end(room(lay((0, pz("A4", .24, up(.92, 1.75, .2)), .75), (0, rec("pop-medium-out", 1.0), .45), (.02, rec("swish-soft", 1.0), .28)), .18, .08), .25),
    "land": lambda: end(lay((0, rec("impact-light-soft", 1.0), .7), (0, eq(rec("impactSoft_medium_001", 1.2), 90), .35), (.002, rec("footstep_grass_001", 1.2), .55)), .11),
    "spring": lambda: end(room(lay((0, rec("spring-1", 1.25, 0, .6), .45), (0, pz("D4", .4, lambda t: up(1, 3.0, .28)(t) * (1 + .06 * np.sin(2 * np.pi * 24 * t) * np.exp(-7 * t))), .8), (0, rec("pop-large-out", 1.0), .4)), .22, .08), .46),
    "speed_up": lambda: end(room(lay((0, rec("whoosh-medium-soft", 1.0), .5), *[(i * .062, pz(n, .16), .28 + .055 * i, .5 * (-1) ** i) for i, n in enumerate(["D4", "G4", "A4", "D5", "E5", "G5", "A5", "D6"])], (.5, gl("D7", .3), .28)), .3, .10), .82),
    # --- the good things ---
    **{f"perfect_{i + 1}": (lambda i=i: perfect(i)) for i in range(5)},
    "good": lambda: end(room(lay((0, pz("A4", .22), .85), (0, gl("A5", .2), .25), (0, rec("foley-wood-touch", 1.6), .3)), .2, .08), .24),
    "bullseye": lambda: end(room(lay((0, pz("D5", .2), .7), (.07, pz("A5", .3), .7), (.07, gl("A6", .3), .3)), .3, .10), .36),
    "coin": lambda: end(room(lay((0, gl("A6", .10), .65), (.048, gl("D7", .24), .75), (0, rec("money-coin-drop", 1.32, 0, .12), .22)), .2, .09), .27),
    "crystal": lambda: end(room(lay(*[(i * .055, gl(n, .5), .55 - .03 * i, .6 * (-1) ** i) for i, n in enumerate(["D6", "A6", "D7", "E7", "A7"])], (0, gm("D5", .4), .35), (.2, rec("shimmer-medium-sparkle", 1.122), .22)), .5, .14), .85),
    "power_up": lambda: end(room(lay(*run(["D4", "A4", "D5", "A5"], .052, lambda n: pz(n, .3), .75, .3), (.156, pan_("D5", .4), .4), (.17, gl("D7", .35), .3), (0, eq(rec("transform-grow", 2.2), 300), .25)), .35, .11), .52),
    "streak_bonus": lambda: end(room(lay(*run(["A4", "D5", "E5", "A5", "D6"], .042, lambda n: pan_(n, .5), .5, .5), (.17, gl("D7", .4), .3), (.17, rec("shimmer-short-sparkle", 1.122), .22), (.168, snap_(), .4)), .4, .12), .72),
    "shield_on": lambda: end(room(lay((0, rec("transform-inflate", 1.7), .40), (.0, rec("pop-large-in", .9), .5), (.10, pan_("D4", .7), .5, -.3), (.13, pan_("A4", .7), .42, .3), (.26, gl("D6", .5), .4), (.33, gl("A6", .5), .28, .6), (.40, gl("E7", .4), .16, -.6)), .5, .14), .95),
    "shield_break": lambda: end(room(lay((0, rec("pop-large-bubble", .9), .95), (0, rec("appear-burst", 1.4, 0, .35), .32), *[(.05 + i * .055, gl(n, .25), .42 - .05 * i, .7 * (-1) ** i) for i, n in enumerate(["D7", "A6", "G6", "E6", "D6", "A5"])]), .4, .12), .80),
    # --- badges and celebrations ---
    "badge_pop": badge_pop,
    "badge_common": lambda: end(room(lay((0, snap_(), .4), (0, pz("A5", .3), .7), (.09, pz("D6", .5), .75), (.09, gl("D7", .5), .35)), .5, .13), .80),
    "badge_rare": lambda: end(room(lay(*run(["D5", "A5", "E6"], .085, lambda n: pan_(n, .8), .6, .4), (.17, gl("E7", .6), .3), (.17, rec("shimmer-short-sparkle", 1.122), .22)), .6, .14), 1.10),
    "badge_epic": lambda: end(room(lay(*run(["D5", "G5", "A5", "D6", "E6"], .075, lambda n: pan_(n, .9), .52, .5), *run(["D4", "G4", "A4", "D5", "E5"], .075, lambda n: pz(n, .35), .4, -.5), (.30, rec("celebration-popper", 1.1), .40),
                                            (.32, gl("A7", .6), .16), (.31, rec("shimmer-medium-sparkle", 1.122), .30)), .6, .14), 1.50),
    "badge_legend": lambda: end(room(lay((0, eq(rec("cinematic-drum-big", 1.2, 0, 1.2), 45), .45), *run(["D5", "A5", "D6"], .11, lambda n: pan_(n, .5), .5, .4), (.40, pan_("D5", 1.3), .5), (.40, pan_("A5", 1.3), .42, -.5), (.40, pan_("D6", 1.3), .40, .5), (.41, gl("E7", .9), .25),
                                              (.40, pz("D4", .5), .5), (.40, rec("celebration-popper", 1.0), .50), (.42, rec("shimmer-long-sparkle", 1.122), .28), *crowd(.45, 1.7, .55)), .7, .13), 2.30),
    "badge_funny": lambda: end(room(lay((0, pz("G4", .2, up(1.1, .85, .12)), .8), (.15, pz("E4", .3, up(1.1, .72, .2)), .85), (.40, rec("bicycle_horn-1", 1.0, 0, .55), .42), (.86, rec("pop-large-bubble", 1.2), .4)), .3, .08), 1.05),
    "new_best": lambda: end(room(lay(*run(["D5", "G5", "A5"], .085, lambda n: pan_(n, .4), .55, .4), *run(["D4", "G4", "A4"], .085, lambda n: pz(n, .3), .5, -.4), *bloom(.27, 1.0), (.27, pan_("D6", 1.0), .45), (.27, rec("celebration-popper", 1.05), .45),
                                          (.30, rec("shimmer-medium-sparkle", 1.122), .28), *crowd(.32, 1.2, .42)), .5, .12), 1.60),
    "unlock": lambda: end(room(lay(*run(["D4", "A4", "D5", "E5", "A5", "D6"], .07, lambda n: pz(n, .35), .55, .5), (.0, eq(rec("riser-1s-soft", 2.4), 300), .22), *bloom(.45, 1.1), (.45, pan_("D6", 1.2), .45, .3), (.45, pan_("D4", 1.2), .45, -.2),
                                        (.48, rec("shimmer-long-sparkle", 1.122), .30), (.45, rec("celebration-popper", .95), .40), *crowd(.5, 1.4, .40)), .6, .13), 2.10),
    "game_over": lambda: end(room(lay((0, pz("A4", .3), .8, -.2), (.16, pz("G4", .3), .8, .2), (.32, pz("E4", .3), .8, -.1), (.50, pan_("D4", .7, lambda t: 1 - .06 * np.minimum(t / .6, 1) ** 2), .75), (.50, pz("D4", .5), .5)), .5, .12), 1.15),
    # --- small ones ---
    "ui_tap": lambda: end(lay((0, rec("foley-wood-touch", 2.1), .8), (0, gl("A6", .06), .3)), .08),
    "ui_back": lambda: end(lay((0, rec("foley-wood-touch", 1.4), .8), (0, gl("D6", .07), .25)), .10),
    "line_ping": lambda: end(room(lay((0, gl("D7", .4), .8), (.0, gl("A7", .3), .25, .4)), .3, .11), .42),
    "line_clank": lambda: end(room(lay((0, rec("impactBell_heavy_001", N["A3"] / 240.0), .7), (0, rec("impactPlate_heavy_001", 1.2), .5), (0, eq(rec("impactSoft_heavy_001", 1.1), None, 500), .35)), .25, .08), .50),
    # --- the song change ---
    "mus_rise": lambda: end(lay((0, rec("riser-2s-soft", 1.0, 0, 2.09, .015), .55), (1.28, rev(.80, (0, pan_("D4", .8), .6), (0, pan_("A4", .8), .4), (0, gl("E6", .5), .25)), .8)), 2.09, False),
    "mus_land": lambda: end(room(lay((0, eq(rec("boom-hit-medium", 1.0), 35, 1500), .8), (0, pan_("D5", .9), .28), (0, gl("D7", .8), .22, .4), (.02, rec("shimmer-medium-sparkle", 1.122), .30, -.3)), .5, .12), 1.30),
}
SAME = {"glass_break2": "glass_break"}
FIX = {"badge_pop": -9.4, "mus_rise": -19.0, "mus_land": -15.0, "whoosh": -17.0, "fizz": -24.0, "bullseye": -14.0, "hole_open": -16.0}


def loud(x):
    """how loud it feels: the loudest 0.1 s, highs counted more, deep bass less (K-weighting, in dB)"""
    x = np.atleast_2d(x)
    y = sosfilt(butter(2, 60, "high", fs=SR, output="sos"), x)
    y = y + 0.58 * sosfilt(butter(1, 1500, "high", fs=SR, output="sos"), y)
    p = (y ** 2).mean(0)
    n = int(.1 * SR)
    p = np.pad(p, (0, max(0, n - len(p))))
    return 10 * np.log10(np.convolve(p, np.ones(n) / n, "valid").max() + 1e-12)


def limit(x, top=.89):
    """round only the few highest tips (no hard cut)"""
    k = np.abs(x)
    s = top * .7
    return np.where(k > s, np.sign(x) * (s + (top - s) * np.tanh((k - s) / (top - s))), x)


def read(p):
    sr, x = wavfile.read(p)
    return np.atleast_2d(x.astype(float).T / 32768)


def make(k):
    x = S[k]()
    x = sosfiltfilt(butter(1, 28, "high", fs=SR, output="sos"), x)
    x[:, :24] *= np.linspace(0, 1, 24)
    x[:, -200:] *= np.linspace(1, 0, 200)
    old = os.path.join(OLD, k + ".wav")
    want = FIX.get(k, loud(read(old)) if os.path.exists(old) else -16.0)
    x = x * 10 ** ((want - loud(x)) / 20)
    x *= min(1.0, 1.2 / np.abs(x).max())     # never squash the sharp start: a little softer instead
    peak = np.abs(x).max()
    x = limit(x)
    for name in [k] + [a for a, b in SAME.items() if b == k]:
        wavfile.write(os.path.join(OUT, name + ".wav"), SR, (x.T * 32767).astype(np.int16))
    if k.startswith("gappi_"):       # Gapster / Gaplord: the same reaction, bigger and deeper (a fourth down, still in key)
        r = 2 ** (-5 / 12)
        y = np.array([np.interp(np.arange(0, x.shape[1] - 1, r), np.arange(x.shape[1]), c) for c in x])
        wavfile.write(os.path.join(OUT, k.replace("gappi", "gapster") + ".wav"), SR, (y.T * 32767).astype(np.int16))
    return f"{k:14}{x.shape[1] / SR:5.2f} s  loud {loud(x):6.1f} (wanted {want:6.1f})  peak before limit {peak:.2f}"


def main():
    os.makedirs(OUT, exist_ok=True)
    with multiprocessing.get_context("fork").Pool(4) as pool:
        for line in pool.imap(make, S):
            print(line)


if __name__ == "__main__":
    main()
