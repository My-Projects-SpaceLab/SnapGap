"""D163: short sounds, sized to real play (measured with the autopilot): 4-5 sounds a second, a hole is passed ~0.25 s after
it opens, the game-over card lands 0.65 s after a crash. So: nothing in play longer than ~0.2 s, reactions under 0.35 s.
Written to game/sound/sfx/. In the game (D177): gappi_ / gapster_ hit, dizzy, fall. The others are in archive/sounds/unused_game_sounds/.
Use: python3 tools/make_sounds_d163.py"""
import os
import sys
import numpy as np
from scipy.io import wavfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_sound_previews_v3 import SR, T, band, chime, coo, hall, lay, norm, path, ping  # noqa: E402
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "sound", "sfx")


def cut(x, sec):
    """ends softly at `sec`"""
    n = int(sec * SR)
    x = np.pad(x, (0, max(0, n - len(x))))[:n].copy()
    f = int(min(0.09, sec * 0.4) * SR)
    x[-f:] *= np.cos(np.linspace(0, np.pi / 2, f)) ** 2
    return x


def glass_open():            # a fingertip 'tink': two clean notes at once, gone before the wall
    return cut(norm(hall(lay((0, ping(2349.3, 0.13, 5), 0.6), (0.018, ping(3520.0, 0.10, 6), 0.30)), 0.12, 0.08, 1500, 9000)), 0.17)


def glass_break():           # crack + the pane giving way + a short fall of pieces (0.5 s)
    rng = np.random.default_rng(21)
    crack = band(rng.standard_normal(int(.035 * SR)), 1300, 11000) * np.exp(-T(.035) * 120)
    body = band(rng.standard_normal(int(.11 * SR)), 160, 900) * np.exp(-T(.11) * 42)
    parts = [(0, norm(crack), .8), (.002, norm(body), .75)]
    for i in range(8):
        parts.append((.004 + .045 * rng.random(), ping(rng.uniform(1500, 3200), rng.uniform(.10, .22), 30 + i), rng.uniform(.07, .15)))
    t = .09
    for i in range(12):
        t += rng.exponential(.022)
        parts.append((t, ping(rng.uniform(3200, 6500), rng.uniform(.04, .10), 60 + i), .09 * np.exp(-t * 3.5)))
    return cut(norm(hall(lay(*parts), .22, .10, 900, 9000)), .50)


def badge_pop():
    """the game's own idea: a galaxy hole pulls everything in (sound runs backwards), dead silence, then POP, it is out"""
    rng = np.random.default_rng(4)
    n = int(.34 * SR)
    u = np.linspace(0, 1, n)
    suck = band(rng.standard_normal(n), 500, 5000)
    ph = 2 * np.pi * np.cumsum(path([(0, 180), (.5, 300), (1, 1250)], n)) / SR
    pull = norm(suck) * .30 * u ** 3.2 + (np.sin(ph) + .4 * np.sin(2 * ph)) * .30 * u ** 2.4
    back = norm(chime(1046.5, .34)[::-1] + .6 * chime(1568.0, .34)[::-1]) * .22          # a bell played backwards
    pull = pull + back
    pull[-int(.004 * SR):] *= np.linspace(1, 0, int(.004 * SR))
    m = int(.11 * SR)                                                                  # the pop: a round cork 'bop'
    pp = 2 * np.pi * np.cumsum(path([(0, 260), (.18, 760), (1, 520)], m)) / SR
    pop = np.sin(pp) * np.exp(-T(.11)[:m] * 38) * np.minimum(1, np.arange(m) / 60)
    return lay((0, pull, 1.), (.42, pop, .85), (.42, norm(band(rng.standard_normal(int(.012 * SR)), 900, 6000)), .12))


def voices(gem):
    D6, E6, G6 = 1174.7, 1318.5, 1568.0
    return {
        "hit": cut(norm(hall(coo(.15, [(0, 920), (.25, 1300), (1, 800)], [(0, 0), (.12, 1), (.45, .65), (1, 0)], [(0, .1), (.25, .9), (1, .1)], 1, gem), .12, .06)), .20),
        "dizzy": cut(norm(hall(coo(.30, [(0, 690), (.25, 800), (.55, 640), (.75, 690), (1, 540)], [(0, 0), (.18, 1), (.5, .5), (.7, .75), (1, 0)],
                                   [(0, 0), (.25, .4), (.55, .1), (.75, .3), (1, 0)], 2, gem), .12, .07)), .34),
        "fall": cut(norm(hall(coo(.20, [(0, 1450), (.35, 1500), (.7, 1950), (1, 1850)], [(0, 0), (.12, .7), (.4, .5), (.65, 1), (1, 0)], [(0, .2), (.4, .3), (.7, 1), (1, .3)], 3, gem), .12, .06)), .25),
        "happy": cut(norm(hall(lay((0, coo(.08, [(0, D6 * .95), (.4, D6), (1, D6)], [(0, 0), (.2, 1), (.6, .7), (1, 0)], [(0, .2), (.4, .8), (1, .4)], 4, gem), .85),
                                   (.095, coo(.17, [(0, E6), (.25, G6), (1, G6)], [(0, 0), (.15, 1), (.55, .6), (1, 0)], [(0, .3), (.25, 1), (1, .4)], 5, gem), 1.)), .14, .08)), .32),
    }


S = {"glass_open": glass_open(), "glass_break2": glass_break(), "badge_pop": badge_pop()}
for who, gem in (("gappi", 0.0), ("gapster", 0.13)):
    S.update({f"{who}_{k}": x for k, x in voices(gem).items()})
for k, x in S.items():
    x = norm(x, 0.70)
    x[:40] *= np.linspace(0, 1, 40)
    wavfile.write(os.path.join(OUT, k + ".wav"), SR, (x * 32767).astype(np.int16))
    print(f"{k:15}{len(x) / SR:.2f} s")
