"""SnapGap sound effects, made from scratch in code (fully ours, no licences needed).

Writes archive/cleanup_d181/game/sound_lab/sfx/<name>.wav and list.json there (name + what it is for).
The game uses the copies in game/sound/sfx/ (some were changed later: see docs/DECISIONS.md).
To change a sound: edit its function below (pitch in Hz, length in seconds, volume) and run
    python3 tools/make_sfx.py
"""
import json
import os
import wave

import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "archive", "cleanup_d181", "game", "sound_lab", "sfx")
rng = np.random.default_rng(7)


# ---------- building blocks ----------
class Sig(np.ndarray):
    """a sound: adding two sounds of different length pads the shorter one with silence"""
    def _pad(self, other):
        a = np.asarray(self)
        b = np.asarray(other)
        if b.ndim == 1 and b.shape != a.shape:
            n = max(len(a), len(b))
            a = np.pad(a, (0, n - len(a)))
            b = np.pad(b, (0, n - len(b)))
        return a, b

    def __add__(self, other):
        a, b = self._pad(other)
        return (a + b).view(Sig)

    __radd__ = __add__


def S(x):
    return np.asarray(x, float).view(Sig)



def t_(sec):
    return np.arange(int(SR * sec)) / SR


def sweep(f0, f1, sec, curve=1.0):
    """frequency going from f0 to f1 (curve > 1 = changes late, < 1 = changes early)"""
    x = np.linspace(0, 1, int(SR * sec)) ** curve
    return f0 + (f1 - f0) * x


def osc(freq, kind="sine"):
    ph = 2 * np.pi * np.cumsum(freq) / SR
    if kind == "sine":
        return S(np.sin(ph))
    if kind == "tri":
        return S(2 / np.pi * np.arcsin(np.sin(ph)))
    if kind == "square":
        return S(np.tanh(4 * np.sin(ph)))               # soft square (not harsh)
    if kind == "saw":
        return S(2 * ((ph / (2 * np.pi)) % 1) - 1)
    raise ValueError(kind)


def env(n, attack=0.005, decay=None, sustain=0.0, curve=3.0):
    """fast attack, smooth decay to `sustain`"""
    a = max(1, int(SR * attack))
    e = np.ones(n)
    e[:a] = np.linspace(0, 1, a)
    rest = n - a
    if rest > 0:
        x = np.linspace(0, 1, rest)
        e[a:] = sustain + (1 - sustain) * (1 - x) ** curve
    return e


def noise(sec):
    return S(rng.uniform(-1, 1, int(SR * sec)))


def lowpass(x, cutoff):
    """simple one-pole low-pass; cutoff may be a number or an array (Hz)"""
    c = np.broadcast_to(np.asarray(cutoff, float), x.shape)
    a = 1 - np.exp(-2 * np.pi * c / SR)
    y = np.zeros_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += a[i] * (x[i] - acc)
        y[i] = acc
    return S(y)


def highpass(x, cutoff):
    return S(np.asarray(x) - np.asarray(lowpass(x, cutoff)))


def bell(f, sec, bright=1.0):
    """a soft chime: a few partials that die away at different speeds"""
    t = t_(sec)
    s = np.zeros_like(t)
    for mult, amp, dec in ((1, 1.0, 3.5), (2.0, 0.5 * bright, 6), (3.01, 0.25 * bright, 9), (4.2, 0.12 * bright, 14)):
        s += amp * np.sin(2 * np.pi * f * mult * t) * np.exp(-dec * t / sec * 1.2)
    return S(s * env(len(t), 0.002, curve=1.0) ** 0.1)


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[:len(p)] += np.asarray(p)
    return S(out)


def at(sec, x):
    """x, starting `sec` seconds later"""
    return S(np.concatenate([np.zeros(int(SR * sec)), np.asarray(x)]))


def room(x, amount=0.18):
    """a little space (short echoes) so sounds feel soft and full, not dry"""
    x = np.asarray(x)
    out = np.concatenate([x, np.zeros(int(SR * 0.25))])
    for d, g in ((0.031, 0.5), (0.047, 0.4), (0.071, 0.3), (0.113, 0.2)):
        k = int(SR * d)
        out[k:k + len(x)] += x * g * amount
    return S(out)


def notes(seq, kind="tri", gap=0.0, length=0.12, vol=1.0):
    """a little tune: seq = [(freq, length or None), ...]"""
    parts, pos = [], 0.0
    for f, ln in seq:
        ln = ln or length
        n = osc(np.full(int(SR * ln), f), kind) * env(int(SR * ln), 0.004, curve=2.0) * vol
        parts.append(at(pos, n))
        pos += ln + gap
    return mix(*parts)


# ---------- the sounds ----------
def jump():
    f = sweep(300, 720, 0.12, 0.6)
    return room(osc(f, "tri") * env(len(f), 0.003, curve=2.0) + 0.15 * lowpass(noise(0.06), 3000) * env(int(SR * 0.06)))


def jump_high():
    f = sweep(260, 980, 0.2, 0.7)
    return room(osc(f, "tri") * env(len(f), 0.003, curve=1.6) + 0.15 * lowpass(noise(0.08), 3000) * env(int(SR * 0.08)))


def land():
    f = sweep(140, 60, 0.09)
    return osc(f) * env(len(f), 0.002) * 0.9 + 0.4 * lowpass(noise(0.07), 900) * env(int(SR * 0.07))


def throw():
    f = sweep(1300, 320, 0.2, 0.5)
    vib = 1 + 0.04 * np.sin(2 * np.pi * 30 * t_(0.2))
    zap = osc(f * vib, "sine") * env(len(f), 0.002, curve=1.5)
    sp = highpass(noise(0.2), 5000) * env(int(SR * 0.2), 0.002, curve=2) * 0.25
    return room(zap + sp, 0.25)


def hole_open():
    t = t_(0.4)
    s = sum(np.sin(2 * np.pi * f * t * (1 + 0.6 * t)) for f in (330, 415, 494)) / 3
    trem = 0.7 + 0.3 * np.sin(2 * np.pi * 18 * t)
    return room(s * trem * env(len(t), 0.05, curve=2.0), 0.3)


def hole_warn():
    tick = osc(np.full(int(SR * 0.04), 1500), "sine") * env(int(SR * 0.04), 0.001, curve=4)
    return mix(tick, at(0.12, tick))


def snap():
    click = osc(sweep(900, 150, 0.05), "square") * env(int(SR * 0.05), 0.001, curve=3) * 0.6
    thunk = osc(sweep(120, 70, 0.14)) * env(int(SR * 0.14), 0.002, curve=2)
    return room(mix(click, thunk), 0.12)


def pass_through():
    n = noise(0.3)
    cut = np.linspace(800, 5000, len(n))
    w = highpass(lowpass(n, cut), 400) * np.sin(np.linspace(0, np.pi, len(n))) ** 2
    return room(w * 1.4, 0.2)


def crush():
    squish = lowpass(noise(0.35), sweep(2500, 300, 0.35)) * env(int(SR * 0.35), 0.003, curve=1.5)
    crunch = highpass(noise(0.12), 1500) * env(int(SR * 0.12), 0.001, curve=4) * 0.6
    boom = osc(sweep(90, 45, 0.4)) * env(int(SR * 0.4), 0.002, curve=2)
    return room(mix(squish, crunch, boom * 0.9), 0.2)


def bonk():
    f = sweep(260, 110, 0.25, 0.4)
    wob = 1 + 0.08 * np.sin(2 * np.pi * 14 * t_(0.25))
    return room(osc(f * wob, "tri") * env(len(f), 0.002, curve=2) + 0.3 * osc(f * 2.5) * env(len(f), 0.002, curve=5))


def fall():
    f = sweep(1200, 180, 0.8, 0.8)
    return room(osc(f, "sine") * env(len(f), 0.02, sustain=0.2, curve=1.0) * 0.7, 0.25)


def splash():
    body = lowpass(noise(0.6), sweep(4000, 400, 0.6)) * env(int(SR * 0.6), 0.002, curve=2.5)
    bubbles = mix(*[at(rng.uniform(0.05, 0.45), osc(sweep(f, f * 1.8, 0.04)) * env(int(SR * 0.04), 0.002) * 0.3)
                    for f in rng.uniform(500, 1400, 9)])
    return room(mix(body, bubbles), 0.2)


def perfect(step):
    """the 'Perfect' chime: higher with every Perfect in a row (1..5)"""
    f = [1047, 1175, 1319, 1568, 1760][step - 1]
    shimmer = highpass(noise(0.3), 7000) * env(int(SR * 0.3), 0.002, curve=3) * 0.08
    return room(mix(bell(f, 0.5), at(0.05, bell(f * 1.5, 0.4) * 0.35), shimmer), 0.3)


def good():
    return room(bell(660, 0.25, bright=0.5) * 0.8, 0.15)


def coin():
    return room(mix(bell(1320, 0.12, 0.4) * 0.7, at(0.06, bell(1760, 0.3, 0.6) * 0.8)), 0.15)


def crystal():
    arp = mix(*[at(i * 0.05, bell(f, 0.35, 0.8) * 0.6) for i, f in enumerate((1568, 1976, 2349, 3136))])
    return room(arp + highpass(noise(0.5), 6000) * env(int(SR * 0.5), 0.01, curve=2) * 0.06, 0.35)


def power_up():
    return room(notes([(523, None), (659, None), (784, None), (1047, 0.25)], "tri", length=0.07, vol=0.8), 0.25)


def shield_on():
    t = t_(0.6)
    pad = sum(np.sin(2 * np.pi * f * t) for f in (392, 494, 587)) / 3 * env(len(t), 0.08, curve=2)
    wh = lowpass(noise(0.6), sweep(600, 4000, 0.6)) * env(len(t), 0.1, curve=2) * 0.4
    return room(pad + wh, 0.3)


def shield_break():
    glass = highpass(noise(0.3), 3000) * env(int(SR * 0.3), 0.001, curve=3) * 0.5
    down = osc(sweep(900, 200, 0.35), "tri") * env(int(SR * 0.35), 0.002, curve=2) * 0.6
    return room(mix(glass, down), 0.25)


def spring():
    t = t_(0.4)
    f = sweep(180, 620, 0.4, 0.5) * (1 + 0.12 * np.sin(2 * np.pi * 22 * t) * np.exp(-5 * t))
    return room(osc(f, "tri") * env(len(t), 0.002, curve=1.5), 0.2)


def crumble():
    cracks = mix(*[at(d, highpass(noise(0.03), 1200) * env(int(SR * 0.03), 0.001, curve=5)) for d in (0, 0.07, 0.11, 0.2)])
    rumble = lowpass(noise(0.5), 250) * env(int(SR * 0.5), 0.02, curve=2) * 1.6
    return room(mix(cracks * 0.8, rumble), 0.2)


def glass_break():
    shards = highpass(noise(0.4), 4000) * env(int(SR * 0.4), 0.001, curve=3) * 0.6
    pings = mix(*[at(rng.uniform(0, 0.15), bell(f, 0.3, 1.0) * 0.25) for f in (2637, 3136, 3520, 4186)])
    return room(mix(shards, pings), 0.3)


def drop_wall():
    whistle = osc(sweep(1600, 300, 0.5, 0.7)) * env(int(SR * 0.5), 0.05, sustain=0.3, curve=1) * 0.4
    boom = at(0.5, osc(sweep(80, 35, 0.6)) * env(int(SR * 0.6), 0.002, curve=2) + lowpass(noise(0.4), 400) * env(int(SR * 0.4), 0.002) * 0.6)
    return room(mix(whistle, boom), 0.25)


def speed_up():
    n = noise(0.7)
    w = highpass(lowpass(n, sweep(500, 7000, 0.7)), 300) * np.linspace(0, 1, len(n)) ** 2 * env(len(n), 0.6, curve=1) * 0.6
    tone = osc(sweep(300, 900, 0.7), "tri") * np.linspace(0, 1, int(SR * 0.7)) * 0.4
    return room(w + tone, 0.25)


def new_best():
    seq = [(784, 0.1), (988, 0.1), (1175, 0.1), (1568, 0.4)]
    return room(mix(notes(seq, "tri", vol=0.7), notes(seq, "square", vol=0.15)), 0.35)


def unlock():
    seq = [(523, 0.12), (659, 0.12), (784, 0.12), (1047, 0.12), (1319, 0.6)]
    chord = at(0.48, sum(bell(f, 0.9, 0.6) for f in (1047, 1319, 1568)) * 0.4)
    return room(mix(notes(seq, "tri", vol=0.6), chord), 0.4)


def ui_tap():
    return osc(sweep(900, 1300, 0.03)) * env(int(SR * 0.03), 0.001, curve=3) * 0.6


def ui_back():
    return osc(sweep(700, 450, 0.05)) * env(int(SR * 0.05), 0.001, curve=3) * 0.6


def game_over():
    return room(notes([(523, 0.18), (440, 0.18), (330, 0.5)], "tri", gap=0.03, vol=0.7), 0.35)


def streak_bonus():
    return room(mix(osc(sweep(600, 1800, 0.25), "tri") * env(int(SR * 0.25), 0.01, curve=1.2) * 0.5, at(0.2, bell(1760, 0.4) * 0.6)), 0.3)


SOUNDS = [   # name, function, what it is for
    ("jump", jump, "short tap jump"),
    ("jump_high", jump_high, "held jump (higher)"),
    ("land", land, "landing on the ground"),
    ("throw", throw, "throwing the hole (right thumb)"),
    ("hole_open", hole_open, "the hole opening"),
    ("hole_warn", hole_warn, "the hole is about to close"),
    ("snap", snap, "the hole snaps shut"),
    ("pass", pass_through, "going through a hole"),
    ("crush", crush, "crushed by a closing hole"),
    ("bonk", bonk, "head / body hits a wall"),
    ("fall", fall, "falling into a gap"),
    ("splash", splash, "falling into the sea"),
    ("perfect_1", lambda: perfect(1), "Perfect (1st in a row)"),
    ("perfect_2", lambda: perfect(2), "Perfect (2nd in a row)"),
    ("perfect_3", lambda: perfect(3), "Perfect (3rd in a row)"),
    ("perfect_4", lambda: perfect(4), "Perfect (4th in a row)"),
    ("perfect_5", lambda: perfect(5), "Perfect (5th in a row)"),
    ("good", good, "Good timing"),
    ("streak_bonus", streak_bonus, "streak bonus / combo up"),
    ("coin", coin, "coin"),
    ("crystal", crystal, "crystal gained"),
    ("power_up", power_up, "power-up picked up"),
    ("shield_on", shield_on, "shield on"),
    ("shield_break", shield_break, "shield used up"),
    ("spring", spring, "spring"),
    ("crumble", crumble, "crumbling brick breaks"),
    ("glass_break", glass_break, "glass wall breaks"),
    ("drop_wall", drop_wall, "falling wall lands"),
    ("speed_up", speed_up, "speed goes up"),
    ("new_best", new_best, "new best distance"),
    ("unlock", unlock, "gold Gappi / evolving"),
    ("ui_tap", ui_tap, "menu button"),
    ("ui_back", ui_back, "menu back"),
    ("game_over", game_over, "game over"),
]


def save(name, x):
    x = np.asarray(x, float)
    peak = np.max(np.abs(x)) or 1.0
    x = x / peak * 0.7                                   # same loudness, room to spare
    fade = min(len(x), int(SR * 0.01))
    x[-fade:] *= np.linspace(1, 0, fade)
    data = (x * 32767).astype("<i2").tobytes()
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data)


def main():
    os.makedirs(OUT, exist_ok=True)
    listing = []
    for name, fn, what in SOUNDS:
        save(name, fn())
        listing.append({"name": name, "what": what})
        print(name)
    with open(os.path.join(OUT, "list.json"), "w") as f:
        json.dump(listing, f, indent=1)


if __name__ == "__main__":
    main()
