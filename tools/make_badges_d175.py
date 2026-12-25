"""D175: the OLD badge sounds, improved: same files, same tunes. Each big chord lands as the badge has popped in
(0.44 s), with a soft deep body, a little sparkle, stereo width, a small room and a shorter tail. Same loudness as the old ones.
In the game since D177 (copied to game/sound/sfx/). Writes archive/sounds/previews/v5/.  Use: python3 tools/make_badges_d175.py"""
import os
import numpy as np
from scipy.io import wavfile
import make_sounds_d173 as m
SR = m.SR
OUT = os.path.join(m.HERE, "..", "archive", "sounds", "previews", "v5")


def old(t, a=0.0, b=None, semi=0.0):
    """a piece of the old sound, moved by semitones"""
    x = m.read(os.path.join(m.HERE, "..", "art_source", "sound_old", "badge_" + t + ".wav")).mean(0)[int(a * SR):int(b * SR) if b else None]
    x = np.interp(np.arange(0, len(x) - 1, 2 ** (semi / 12)), np.arange(len(x)), x)
    if b:
        n = len(x) // 2
        x[-n:] *= np.cos(np.linspace(0, np.pi / 2, n)) ** 2
    if a: x[:80] *= np.linspace(0, 1, 80)
    return x


def wide(t, at):                         # the old sound in the middle, two very soft copies a hair out of tune left and right
    return [(at, old(t), 1.0), (at + .009, old(t, semi=.06), .26, -1), (at + .013, old(t, semi=-.06), .26, 1)]


def shine(at, g):                        # the big moment: a soft deep body (in C like the tunes) + sparkle
    return [(at, m.eq(m.rec("boom-hit-soft", .97), 45, 600), .50 * g), (at + .02, m.rec("shimmer-medium-sparkle"), .17 * g, .35)]


# the bell of the old Rare badge (its first note, G5) also makes the small climb before the tune
climb = lambda ns: [(t, old("rare", 0, .09, s), g, p) for t, s, g, p in ns]
S = {
    "rare": lambda: m.end(m.room(m.lay(*climb([(0, -7, .50, -.4), (.085, -3, .60, .4), (.17, 0, .7, -.2)]), *wide("rare", .255), *shine(.44, .7)), .55, .11), 2.3),
    "epic": lambda: m.end(m.room(m.lay(*climb([(0, -12, .45, -.3)]), *wide("epic", .065), *shine(.44, 1.0)), .65, .12), 2.8),
    "legend": lambda: m.end(m.room(m.lay(*wide("legend", 0), *shine(.50, 1.25), (.52, m.rec("shimmer-long-sparkle"), .15, -.4)), .8, .13), 3.6),
    "funny": lambda: m.end(m.room(m.lay(*wide("funny", 0), (1.42, old("funny", 0, .27, 5), .42, .3)), .3, .08), 2.0),   # ends on a tiny second "boing"
}


def main():
    os.makedirs(OUT, exist_ok=True)
    for t, f in S.items():
        o = m.read(os.path.join(m.HERE, "..", "art_source", "sound_old", "badge_" + t + ".wav"))
        x = f()
        x *= 10 ** ((m.loud(o) - m.loud(x)) / 20)
        x *= min(1.0, 1.05 / np.abs(x).max())
        x = m.limit(x)
        wavfile.write(os.path.join(OUT, "badge_" + t + ".wav"), SR, (x.T * 32767).astype(np.int16))
        steps = [m.loud(x[:, int(a * SR):int((a + .1) * SR)]) for a in np.arange(0, 1.0, .1)]
        print(f"{t:7} {x.shape[1] / SR:.1f} s  loud {m.loud(x):.1f} (old {m.loud(o):.1f})  peak {np.abs(x).max():.2f}  0.1 s steps:", " ".join("%.0f" % v for v in steps))


if __name__ == "__main__":
    main()
