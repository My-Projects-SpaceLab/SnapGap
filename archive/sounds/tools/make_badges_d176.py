"""D176 (preview only): completely NEW surprise badge sounds. A short rise while the badge pops in, the big chord exactly when it is
there (0.44 s), then a small tune of its own that rings out. Celesta bells, harp, a soft choir, a deep soft drum, a big soft hall. In C.
Writes docs/sound_previews/v6/.  Use: python3 tools/make_badges_d176.py"""
import os
import numpy as np
from scipy.io import wavfile
import make_sounds_d173 as m
SR = m.SR
OUT = os.path.join(m.HERE, "..", "docs", "sound_previews", "v6")
B = 0.44
K = dict(C=0, Db=1, D=2, Eb=3, E=4, F=5, Gb=6, G=7, Ab=8, A=9, Bb=10, B=11)
hz = lambda n: 440 * 2 ** ((K[n[:-1]] + 12 * int(n[-1]) + 12 - 69) / 12)
T = lambda s: np.arange(int(s * SR)) / SR


def out(x, sec):
    n = int(min(.3, sec * .4) * SR)
    x[-n:] *= np.cos(np.linspace(0, np.pi / 2, n)) ** 2
    return x


def bell(n, sec=1.8, cents=0.0):         # celesta: a small hammer on a metal bar over a wooden box
    f, t = hz(n) * 2 ** (cents / 1200), T(sec)
    x = sum(a * np.sin(2 * np.pi * f * r * t) * np.exp(-t * d) for r, a, d in ((1, 1, 2.4), (2.001, .20, 4), (3.0, .07, 7), (4.02, .16, 13), (6.7, .06, 30)) if f * r < 17000)
    k = np.random.default_rng(int(f)).standard_normal(len(t)) * np.exp(-t * 400)
    return out((x + m.eq(k, 900, 6000) * .12) * np.minimum(1, t / .0015), sec)


def harp(n, sec=1.2):                    # a plucked string: many overtones, the high ones die first
    f, t = hz(n), T(sec)
    x = sum(np.sin(np.pi * k * .23) / k ** 1.25 * np.sin(2 * np.pi * f * k * np.sqrt(1 + 1e-4 * k * k) * t) * np.exp(-t * (2.2 + .9 * k)) for k in range(1, 15) if f * k < 16000)
    return out(x * np.minimum(1, t / .001), sec)


def choir(ns, sec, rise, side=0):        # soft "aah": five slightly different voices a note
    t, r = T(sec), np.random.default_rng(3 + side)
    x = np.zeros(len(t))
    for n in ns:
        for _ in range(5):
            f = hz(n) * 2 ** (r.uniform(-9, 9) / 1200) * (1 + .0035 * np.sin(2 * np.pi * r.uniform(4.6, 5.8) * t + r.uniform(0, 6)))
            ph = 2 * np.pi * np.cumsum(f) / SR + r.uniform(0, 6)
            for k in range(1, 13):
                h = hz(n) * k
                x += np.sin(k * ph) / k * (np.exp(-((h - 750) / 260) ** 2) + .6 * np.exp(-((h - 1150) / 260) ** 2) + .25 * np.exp(-((h - 2800) / 500) ** 2) + .12)
    x *= np.minimum(1, t / rise) ** 1.7
    return out(x / np.abs(x).max(), sec)


def chord(at, ns, g, sec=2.0):           # a wide bell chord, rolled by a few milliseconds
    p = []
    for i, n in enumerate(ns):
        s = (-1) ** i * .55 * i / len(ns)
        p += [(at + i * .007, bell(n, sec, -2), g, s - .3), (at + i * .007, bell(n, sec, 2), g, s + .3)]
    return p


run = lambda ns, t0, t1, g0, g1, v=harp: [(t0 + (t1 - t0) * (i / len(ns)) ** .92, v(n), g0 + (g1 - g0) * i / len(ns), .7 * np.sin(i * 1.3)) for i, n in enumerate(ns)]
aah = lambda at, ns, g, sec, rise: [(at, choir(ns, sec, rise, 0), g, -.8), (at, choir(ns, sec, rise, 1), g, .8)]
drum = lambda at, g: [(at, m.eq(m.rec("boom-hit-soft", .97), 45, 700), g)]
glit = lambda at, g: [(at, m.rec("shimmer-long-sparkle"), g, .3)]
S = {
    # a small harp ripple, a warm chord, two bells answer
    "rare": lambda: m.end(m.room(m.lay(*run(["C4", "E4", "G4", "B4", "D5"], .0, B, .22, .42), *chord(B, ["C4", "G4", "E5", "B5"], .26), *aah(.1, ["C4", "G4"], .10, 1.7, .5),
                                       (.70, bell("G5"), .30, -.4), (.86, bell("D6"), .34, .4), *drum(B, .22)), 1.3, .20), 2.5),
    # a fast harp glide up, a big open chord, a climbing answer, a choir breath, glitter
    "epic": lambda: m.end(m.room(m.lay(*run(["F3", "A3", "C4", "E4", "F4", "A4", "C5", "E5", "F5", "A5"], .0, B, .16, .42), *aah(.0, ["F3", "C4", "A4"], .16, .55, .42), *chord(B, ["C3", "G4", "C5", "E5", "D6"], .25, 2.4),
                                       *aah(B - .05, ["C4", "G4", "E5"], .20, 2.2, .12), (.72, bell("G5"), .28, -.5), (.86, bell("C6"), .30, .5), (1.0, bell("E6"), .32, -.3), (1.18, bell("G6"), .30, .3), *drum(B, .45), *glit(B + .02, .16)), 1.7, .22), 3.2),
    # the hero's three steps: A flat ... B flat ... C! (ta, ta, TAAA), then bells rain down
    "legend": lambda: m.end(m.room(m.lay(*chord(0, ["Ab3", "C5", "Eb5", "Ab5"], .17, .6), *chord(.22, ["Bb3", "D5", "F5", "Bb5"], .20, .6), *aah(0, ["Ab3", "Eb4", "C5"], .20, .30, .04), *aah(.22, ["Bb3", "F4", "D5"], .24, .30, .04),
                                         *aah(B, ["C3", "C4", "G4", "E5"], .36, 2.8, .05), *chord(B, ["C3", "C4", "G4", "E5", "G5", "C6"], .25, 2.8), *drum(0, .30), *drum(.22, .36), *drum(B, .80), *glit(B + .02, .20),
                                         *[(.80 + i * .105, bell(n, 1.5), .23 - .012 * i, .8 * (-1) ** i) for i, n in enumerate(["C7", "G6", "E6", "D6", "C6", "G5", "E6", "C7"])]), 2.0, .24), 4.0),
    # tip-toe, tip-toe ... a slide up, POP, and a giggle of tiny bells
    "funny": lambda: m.end(m.room(m.lay((0, harp("C4", .25), .6, -.3), (.13, harp("Gb4", .25), .6, .3), (.22, harp("G4", .5)[:int(.24 * SR)] * 0 + np.sin(2 * np.pi * np.cumsum(hz("G4") * 2 ** (np.linspace(0, 1, int(.24 * SR)) ** 1.6 * 1.25)) / SR) * np.sin(np.linspace(0, np.pi * .97, int(.24 * SR))) ** .7, .26),
                                        (B + .02, m.rec("pop-large-bubble", 1.05), .75), (B + .02, harp("C4", .5), .5), *[(.62 + t, bell(n, .5), .30, s) for t, n, s in ((0, "E6", -.6), (.075, "C6", .6), (.15, "E6", -.6), (.225, "C6", .6), (.36, "Gb6", -.3), (.45, "G6", .3))],
                                        (1.24, harp("C4", .5), .5), (1.24, bell("C6", .8), .3)), .6, .13), 1.9),
}


def main():
    os.makedirs(OUT, exist_ok=True)
    for t, f in S.items():
        o = m.read(os.path.join(m.HERE, "..", "art_source", "sound_old", "badge_" + t + ".wav"))
        x = m.eq(f(), 32)
        x *= 10 ** ((m.loud(o) - m.loud(x)) / 20)
        x *= min(1.0, 1.05 / np.abs(x).max())
        pk = np.abs(x).max()
        x = m.limit(x)
        x[:, :30] *= np.linspace(0, 1, 30)
        wavfile.write(os.path.join(OUT, "badge_" + t + ".wav"), SR, (x.T * 32767).astype(np.int16))
        st = [m.loud(x[:, int(a * SR):int((a + .1) * SR)]) for a in np.arange(0, 1.5, .1)]
        print(f"{t:7} {x.shape[1] / SR:.1f} s  loud {m.loud(x):.1f} (old {m.loud(o):.1f})  peak {pk:.2f}  0.1 s steps:", " ".join("%.0f" % v for v in st))


if __name__ == "__main__":
    main()
