"""SnapGap menu pictures (D94): builds game/art/ui/ from the owner's pictures in art_source/ui/.

- backgrounds (loading, home, and a blurred home for settings / skins), a little dimmer
- the logo, Gappi standing (one per skin), Gappi dizzy (the game draws the turning stars)
- glossy "jelly" buttons (blue, dark), the round PLAY button, glass icon buttons, lock / check
The game draws the glass panels, text, switches and animations itself (scripts/menu.gd).
Run:  python3 tools/make_ui.py   (after tools/make_skins.py)
"""
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from cut_objects import objects  # noqa: E402
from cutout import components  # noqa: E402
from make_skins import SKINS, recolor  # noqa: E402

SRC = os.path.join(HERE, "..", "art_source", "ui")
OUT = os.path.join(HERE, "..", "game", "art", "ui")
DIM = 0.92                     # owner: backgrounds a little darker


def L(n):
    return Image.open(os.path.join(SRC, n)).convert("RGBA")


def unmark(img):
    """paint out the AI tool's star mark (bottom-right)"""
    a = np.array(img).astype(float)
    h, w = a.shape[:2]
    y0, x0 = int(h * .72), int(w * .78)
    r = a[y0:, x0:, :3]
    med = np.asarray(Image.fromarray(r.astype(np.uint8)).filter(ImageFilter.MedianFilter(41))).astype(float)
    m = ((r.mean(2) - med.mean(2)) > 14) & ((r.max(2) - r.min(2)) < 45)
    m = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(11))) > 0
    r[m] = med[m]
    a[y0:, x0:, :3] = r
    return Image.fromarray(a.astype(np.uint8))


def dim(img, k=DIM):
    rgb = ImageEnhance.Brightness(img.convert("RGB")).enhance(k).convert("RGBA")
    rgb.putalpha(img.getchannel("A"))
    return rgb


def defringe(im):
    """remove the white halo left from a white background"""
    a = np.asarray(im).astype(float)
    al = a[..., 3:4] / 255.0
    edge = (al > 0.02) & (al < 0.98)
    a[..., :3] = np.clip(np.where(edge, (a[..., :3] - (1 - al) * 255) / np.maximum(al, 0.02), a[..., :3]), 0, 255)
    al2 = np.asarray(im.getchannel("A").filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(1.0))).astype(float)
    a[..., 3] = np.minimum(a[..., 3], al2 + 10)
    return Image.fromarray(a.astype(np.uint8))


def pop(im):
    """premium sharp + pop (the owner's pick for characters)"""
    rgb = im.convert("RGB").filter(ImageFilter.UnsharpMask(radius=2, percent=140, threshold=1))
    rgb = ImageEnhance.Color(ImageEnhance.Contrast(rgb).enhance(1.12)).enhance(1.12)
    out = rgb.convert("RGBA")
    out.putalpha(im.getchannel("A"))
    return out


def rim_light(im, col=(150, 225, 255), amount=0.35):
    """a soft coloured light on the outline, so the character sits in the night scene"""
    a = np.asarray(im).astype(float)
    a[..., :3] *= 0.95
    inner = np.asarray(im.getchannel("A").filter(ImageFilter.MinFilter(13)).filter(ImageFilter.GaussianBlur(5))).astype(float) / 255
    band = np.clip(a[..., 3] / 255 - inner, 0, 1)[..., None]
    a[..., :3] = a[..., :3] * (1 - band * amount) + np.array(col) * band * amount * 1.1
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


# D97: outline of Gappi's lower body and feet, traced on art_source/ui/gappi_stand.webp (picture
# pixels): the ice block under the feet is not part of Gappi (owner)
STAND_LOWER = [(318, 672), (326, 700), (342, 733), (368, 742), (398, 750), (408, 765), (415, 785), (428, 805),
               (450, 822), (480, 826), (505, 820), (517, 805), (520, 782), (550, 778), (578, 780), (585, 796),
               (600, 812), (630, 817), (660, 812), (673, 795), (680, 770), (690, 745), (703, 722), (715, 700),
               (722, 672)]


def gappi_stand():
    """Gappi standing, without the ice block: above y 672 the cut-out, below it the traced outline"""
    box, o, _ = objects(os.path.join(SRC, "gappi_stand.webp"), min_size=3000)[0]
    a = np.asarray(o).astype(float)
    h, w = a.shape[:2]
    ox, oy = int(box[0]), int(box[1])
    m = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(m)
    d.rectangle((0, 0, w, 672 - oy), fill=255)
    d.polygon([(x - ox, y - oy) for x, y in STAND_LOWER], fill=255)
    m = np.asarray(m.filter(ImageFilter.GaussianBlur(1.6))).astype(float)
    rgb = a[..., :3]
    v = rgb.max(2) / 255
    sat = (rgb.max(2) - rgb.min(2)) / np.maximum(rgb.max(2), 1)
    yy = np.arange(h)[:, None] + oy
    xx = np.arange(w)[None, :] + ox
    snow = (v > 0.9) & (sat < 0.12) & (yy > 640) & ((xx < 405) | (xx > 690))   # snow between the tail tufts
    snow = np.asarray(Image.fromarray((snow * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2))).astype(float)
    a[..., 3] = np.minimum(a[..., 3], m) * (1 - snow / 255 * 0.9)
    im = Image.fromarray(a.astype(np.uint8))
    return defringe(im.crop(im.getbbox()))


def rmask(w, h, r):
    m = Image.new("L", (w, h), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, w - 1, h - 1), r, fill=255)
    return m


def jelly(w, h, top, bot):
    """glossy jelly button (no text): light top, deep bottom, gloss strip, white rim"""
    pad = 24
    img = Image.new("RGBA", (w + 2 * pad, h + 2 * pad), (0, 0, 0, 0))
    sh = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle((pad + 6, pad + 12, pad + w - 6, pad + h + 10), h // 2, fill=(10, 10, 60, 150))
    img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(9)))
    g = np.zeros((h, w, 4))
    t = np.linspace(0, 1, h)[:, None, None]
    g[..., :3] = np.array(top, float) * (1 - t) + np.array(bot, float) * t
    g[..., 3] = 255
    b = Image.fromarray(g.astype(np.uint8))
    gl = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(gl).rounded_rectangle((int(h * .25), 6, w - int(h * .25), int(h * .46)), int(h * .22), fill=(255, 255, 255, 120))
    b.alpha_composite(gl.filter(ImageFilter.GaussianBlur(2)))
    ImageDraw.Draw(b).ellipse((int(h * .27), int(h * .15), int(h * .27) + int(h * .12), int(h * .15) + int(h * .12)), fill=(255, 255, 255, 220))
    img.paste(b, (pad, pad), rmask(w, h, h // 2))
    ImageDraw.Draw(img).rounded_rectangle((pad, pad, pad + w - 1, pad + h - 1), h // 2, outline=(235, 245, 255, 235), width=5)
    return img


def glass_circle(s, inner=None):
    """round glass button with an optional picture inside"""
    pad = 20
    img = Image.new("RGBA", (s + 2 * pad, s + 2 * pad), (0, 0, 0, 0))
    sh = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(sh).ellipse((pad + 4, pad + 10, pad + s - 4, pad + s + 8), fill=(5, 0, 30, 140))
    img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(10)))
    yy, xx = np.mgrid[0:s, 0:s]
    dd = np.hypot(xx - s / 2, yy - s / 2) / (s / 2)
    g = np.zeros((s, s, 4))
    g[..., :3] = np.array([200, 215, 255.])
    g[..., 3] = np.where(dd < 1, 60 + 40 * dd ** 3, 0)
    img.alpha_composite(Image.fromarray(g.astype(np.uint8)), (pad, pad))
    if inner is not None:
        k = s * 0.86 / max(inner.size)
        im = inner.resize((int(inner.width * k), int(inner.height * k)), Image.LANCZOS)
        img.alpha_composite(im, (pad + (s - im.width) // 2, pad + (s - im.height) // 2))
    hl = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(hl).arc((pad + 8, pad + 6, pad + s - 8, pad + s - 20), 200, 330, fill=(255, 255, 255, 160), width=5)
    img.alpha_composite(hl.filter(ImageFilter.GaussianBlur(1)))
    ImageDraw.Draw(img).ellipse((pad, pad, pad + s - 1, pad + s - 1), outline=(255, 255, 255, 200), width=3)
    return img


def play_button(r=150):
    pad = 70
    n = 2 * r
    img = Image.new("RGBA", (n + 2 * pad, n + 2 * pad), (0, 0, 0, 0))
    g = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(g).ellipse((pad - 20, pad - 20, pad + n + 20, pad + n + 20), fill=(150, 120, 255, 170))
    img.alpha_composite(g.filter(ImageFilter.GaussianBlur(30)))
    yy, xx = np.mgrid[0:n, 0:n]
    dd = np.hypot(xx - r, yy - r) / r
    t = (yy / n)[..., None]
    c = np.array([150, 205, 255.]) * (1 - t) + np.array([95, 85, 235.]) * t
    a = np.zeros((n, n, 4))
    a[..., :3] = c
    a[..., 3] = np.where(dd < 1, 245, 0)
    b = Image.fromarray(a.astype(np.uint8))
    gl = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    ImageDraw.Draw(gl).ellipse((int(n * .16), int(n * .06), int(n * .84), int(n * .5)), fill=(255, 255, 255, 80))
    b.alpha_composite(gl.filter(ImageFilter.GaussianBlur(6)))
    img.alpha_composite(b, (pad, pad))
    ImageDraw.Draw(img).ellipse((pad, pad, pad + n - 1, pad + n - 1), outline=(240, 248, 255, 235), width=8)
    return img


def trophy(s=160):
    im = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = s / 2
    g = (255, 205, 90, 255)
    d.pieslice((c - s * .26, c - s * .4, c + s * .26, c + s * .12), 0, 180, fill=g)
    d.rectangle((c - s * .26, c - s * .4, c + s * .26, c - s * .14), fill=g)
    d.rectangle((c - s * .045, c + s * .06, c + s * .045, c + s * .22), fill=g)
    d.rounded_rectangle((c - s * .2, c + s * .2, c + s * .2, c + s * .32), 4, fill=g)
    d.arc((c - s * .42, c - s * .38, c - s * .16, c - s * .06), 90, 270, fill=g, width=7)
    d.arc((c + s * .16, c - s * .38, c + s * .42, c - s * .06), 270, 90, fill=g, width=7)
    d.polygon([(c - s * .08, c - s * .34), (c - s * .02, c - s * .34), (c - s * .1, c - s * .02), (c - s * .16, c - s * .02)], fill=(255, 245, 200, 200))
    return im


def lock(s=120):
    im = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = s / 2
    col = (255, 255, 255, 245)
    d.arc((c - s * .24, c - s * .42, c + s * .24, c + s * .06), 180, 360, fill=col, width=int(s * .1))
    d.line((c - s * .24, c - s * .2, c - s * .24, c), fill=col, width=int(s * .1))
    d.line((c + s * .24, c - s * .2, c + s * .24, c), fill=col, width=int(s * .1))
    d.rounded_rectangle((c - s * .36, c - s * .06, c + s * .36, c + s * .4), int(s * .08), fill=col)
    d.ellipse((c - s * .06, c + s * .08, c + s * .06, c + s * .2), fill=(70, 60, 120, 255))
    return im


def check(s=80):
    im = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse((0, 0, s - 1, s - 1), fill=(105, 225, 165, 255), outline=(255, 255, 255, 230), width=3)
    d.line((s * .27, s * .52, s * .44, s * .68, s * .74, s * .34), fill="white", width=int(s * .12), joint="curve")
    return im


# ================= D96: one design system (icons, buttons, switches) =================
SS = 4                                   # draw 4x bigger, then shrink: smooth edges
VIOLET = (124, 92, 255)
SKY = (62, 197, 255)


class Pen:
    """line icons on a 128 x 128 grid: rounded ends, one stroke width for all icons"""
    def __init__(self, size=128, width=9):
        self.n = size
        self.im = Image.new("L", (size * SS, size * SS), 0)
        self.d = ImageDraw.Draw(self.im)
        self.w = width * SS

    def p(self, x, y):
        return (x * SS, y * SS)

    def line(self, *pts, w=None):
        w = (w or self.w / SS) * SS
        pp = [self.p(x, y) for x, y in pts]
        self.d.line(pp, fill=255, width=int(w), joint="curve")
        for q in (pp[0], pp[-1]):
            self.d.ellipse((q[0] - w / 2, q[1] - w / 2, q[0] + w / 2, q[1] + w / 2), fill=255)

    def arc(self, box, a0, a1, w=None):
        w = (w or self.w / SS) * SS
        b = [v * SS for v in box]
        self.d.arc(b, a0, a1, fill=255, width=int(w))
        cx, cy, rx, ry = (b[0] + b[2]) / 2, (b[1] + b[3]) / 2, (b[2] - b[0]) / 2 - w / 2, (b[3] - b[1]) / 2 - w / 2
        import math
        for a in (a0, a1):
            q = (cx + math.cos(math.radians(a)) * rx, cy + math.sin(math.radians(a)) * ry)
            self.d.ellipse((q[0] - w / 2, q[1] - w / 2, q[0] + w / 2, q[1] + w / 2), fill=255)

    def poly(self, pts, fill=True):
        pp = [self.p(x, y) for x, y in pts]
        if fill:
            self.d.polygon(pp, fill=255)
        else:
            self.line(*(pts + [pts[0]]))

    def circle(self, cx, cy, r, fill=False, w=None):
        b = (cx - r, cy - r, cx + r, cy + r)
        if fill:
            self.d.ellipse([v * SS for v in b], fill=255)
        else:
            self.d.ellipse([v * SS for v in b], outline=255, width=int((w or self.w / SS) * SS))

    def rrect(self, box, r, fill=False, w=None):
        b = [v * SS for v in box]
        if fill:
            self.d.rounded_rectangle(b, r * SS, fill=255)
        else:
            self.d.rounded_rectangle(b, r * SS, outline=255, width=int((w or self.w / SS) * SS))

    def done(self, col=(255, 255, 255)):
        a = self.im.resize((self.n, self.n), Image.LANCZOS)
        out = Image.new("RGBA", (self.n, self.n), col + (0,))
        out.putalpha(a)
        return out


def glyphs():
    import math
    g = {}
    # gear
    p = Pen()
    pts = []
    for i in range(16):
        a = i * math.pi / 8
        r = 46 if (i % 2 == 0) else 36
        pts.append((64 + math.cos(a - math.pi / 16) * r, 64 + math.sin(a - math.pi / 16) * r))
        pts.append((64 + math.cos(a + math.pi / 16) * r, 64 + math.sin(a + math.pi / 16) * r))
    p.poly(pts)
    p.d.ellipse([(64 - 17) * SS, (64 - 17) * SS, (64 + 17) * SS, (64 + 17) * SS], fill=0)
    g["gear"] = p.done()
    # shop bag
    p = Pen()
    p.rrect((26, 46, 102, 108), 12)
    p.arc((44, 22, 84, 66), 180, 360)
    g["bag"] = p.done()
    # skins: bunny head with ears
    p = Pen()
    p.circle(64, 76, 30)
    p.d.ellipse([39 * SS, 10 * SS, 57 * SS, 54 * SS], outline=255, width=9 * SS)
    p.d.ellipse([71 * SS, 10 * SS, 89 * SS, 54 * SS], outline=255, width=9 * SS)
    p.d.ellipse([39 * SS + 9 * SS, 44 * SS, 89 * SS - 9 * SS, 104 * SS], fill=0)
    p.circle(64, 76, 30)
    p.circle(53, 74, 4.5, fill=True)
    p.circle(75, 74, 4.5, fill=True)
    g["bunny"] = p.done()
    # trophy
    p = Pen()
    p.line((38, 24), (90, 24))
    p.arc((38, 2, 90, 80), 0, 180)
    p.line((38, 24), (38, 41))
    p.line((90, 24), (90, 41))
    p.arc((16, 26, 42, 58), 90, 270)
    p.arc((86, 26, 112, 58), 270, 90)
    p.line((64, 80), (64, 98))
    p.line((44, 104), (84, 104))
    g["trophy"] = p.done()
    # pause, play, close, back, home
    p = Pen()
    p.rrect((36, 28, 54, 100), 6, fill=True)
    p.rrect((74, 28, 92, 100), 6, fill=True)
    g["pause"] = p.done()
    p = Pen()
    p.line((38, 38), (90, 90), w=11)
    p.line((90, 38), (38, 90), w=11)
    g["close"] = p.done()
    p = Pen()
    p.line((76, 28), (40, 64), (76, 100), w=11)
    g["back"] = p.done()
    p = Pen()
    p.line((22, 62), (64, 26), (106, 62))
    p.line((36, 52), (36, 102), (92, 102), (92, 52))
    p.rrect((56, 72, 72, 102), 4, fill=True)
    g["home"] = p.done()
    # speaker, music, vibration
    p = Pen()
    p.poly([(22, 50), (42, 50), (66, 28), (66, 100), (42, 78), (22, 78)])
    p.arc((60, 42, 90, 86), -50, 50)
    p.arc((64, 24, 112, 104), -50, 50)
    g["sound"] = p.done()
    p = Pen()
    p.line((52, 92), (52, 28), (98, 18), (98, 80))
    p.circle(40, 92, 14, fill=True)
    p.circle(86, 80, 14, fill=True)
    g["music"] = p.done()
    p = Pen()
    p.rrect((44, 18, 84, 110), 10)
    p.line((24, 46), (24, 82))
    p.line((104, 46), (104, 82))
    p.line((12, 54), (12, 74), w=7)
    p.line((116, 54), (116, 74), w=7)
    g["vibrate"] = p.done()
    # controls (two thumbs: L / R pads), gap, move, replay, code, globe
    p = Pen()
    p.rrect((10, 34, 118, 94), 30)
    p.line((36, 52), (36, 76))
    p.line((24, 64), (48, 64))
    p.circle(88, 56, 6, fill=True)
    p.circle(100, 70, 6, fill=True)
    g["controls"] = p.done()
    p = Pen()
    p.rrect((14, 30, 50, 98), 8)
    p.rrect((78, 30, 114, 98), 8)
    p.line((64, 40), (64, 50), w=6)
    p.line((64, 60), (64, 68), w=6)
    p.line((64, 78), (64, 88), w=6)
    g["gap"] = p.done()
    p = Pen()
    p.line((64, 16), (64, 112))
    p.line((16, 64), (112, 64))
    for a, b, c in (((52, 28), (64, 16), (76, 28)), ((52, 100), (64, 112), (76, 100)), ((28, 52), (16, 64), (28, 76)), ((100, 52), (112, 64), (100, 76))):
        p.line(a, b, c)
    g["move"] = p.done()
    p = Pen()
    p.arc((22, 22, 106, 106), 200, 520)
    p.poly([(18, 44), (34, 70), (48, 44)])
    g["replay"] = p.done()
    p = Pen()
    p.line((44, 32), (16, 64), (44, 96))
    p.line((84, 32), (112, 64), (84, 96))
    p.line((72, 24), (56, 104))
    g["code"] = p.done()
    p = Pen()
    p.circle(64, 64, 46)
    p.d.ellipse([42 * SS, 18 * SS, 86 * SS, 110 * SS], outline=255, width=8 * SS)
    p.line((20, 50), (108, 50), w=7)
    p.line((20, 78), (108, 78), w=7)
    g["globe"] = p.done()
    p = Pen()
    p.rrect((30, 58, 98, 112), 12, fill=True)
    p.arc((40, 18, 88, 78), 180, 360, w=12)
    p.line((40, 48), (40, 62), w=12)
    p.line((88, 48), (88, 62), w=12)
    p.d.ellipse([(64 - 7) * SS, (80 - 7) * SS, (64 + 7) * SS, (80 + 7) * SS], fill=0)
    g["lock"] = p.done()
    p = Pen()
    p.line((30, 66), (54, 90), (98, 40), w=13)
    g["check"] = p.done()
    p = Pen()
    p.poly([(44, 26), (104, 64), (44, 102)])
    g["play"] = p.done()
    return g


def grad_pill(w, h, c0=VIOLET, c1=SKY, glow=True):
    """primary button: violet -> sky gradient, soft glow, a thin light line along the top edge
    (no white bar)"""
    pad = 30
    W, H = (w + 2 * pad) * SS, (h + 2 * pad) * SS
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    if glow:
        g = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        ImageDraw.Draw(g).rounded_rectangle((pad * SS, (pad + 6) * SS, (pad + w) * SS, (pad + h + 6) * SS), h * SS // 2, fill=c0 + (120,))
        img.alpha_composite(g.filter(ImageFilter.GaussianBlur(12 * SS)))
    body = np.zeros((h * SS, w * SS, 4))
    tx = np.linspace(0, 1, w * SS)[None, :, None]
    ty = np.linspace(0, 1, h * SS)[:, None, None]
    body[..., :3] = (np.array(c0, float) * (1 - tx) + np.array(c1, float) * tx) * (1.06 - 0.16 * ty)
    body[..., 3] = 255
    b = Image.fromarray(np.clip(body, 0, 255).astype(np.uint8))
    img.paste(b, (pad * SS, pad * SS), rmask(w * SS, h * SS, h * SS // 2))
    hl = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(hl).rounded_rectangle((pad * SS + SS, pad * SS + SS, (pad + w) * SS - SS, (pad + h) * SS - SS), h * SS // 2, outline=(255, 255, 255, 90), width=2 * SS)
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).rectangle((0, 0, W, (pad + h * 0.45) * SS), fill=255)
    hl.putalpha(Image.fromarray(np.minimum(np.asarray(hl.getchannel("A")), np.asarray(m.filter(ImageFilter.GaussianBlur(4 * SS))))))
    img.alpha_composite(hl)
    return img.resize((w + 2 * pad, h + 2 * pad), Image.LANCZOS)


def glass_pill(w, h, fill=(255, 255, 255, 30), line=(255, 255, 255, 80)):
    pad = 30
    W, H = (w + 2 * pad) * SS, (h + 2 * pad) * SS
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(img).rounded_rectangle((pad * SS, pad * SS, (pad + w) * SS, (pad + h) * SS), h * SS // 2, fill=fill, outline=line, width=2 * SS)
    return img.resize((w + 2 * pad, h + 2 * pad), Image.LANCZOS)


def switch(on):
    w, h = 68, 38
    pad = 30
    img = grad_pill(w, h) if on else glass_pill(w, h, (255, 255, 255, 26), (255, 255, 255, 70))
    big = img.resize((img.width * SS, img.height * SS), Image.LANCZOS)
    d = ImageDraw.Draw(big)
    kx = (pad + (w - h / 2) if on else pad + h / 2) * SS
    ky = (pad + h / 2) * SS
    r = (h / 2 - 4) * SS
    sh = Image.new("RGBA", big.size, (0, 0, 0, 0))
    ImageDraw.Draw(sh).ellipse((kx - r, ky - r + 2 * SS, kx + r, ky + r + 2 * SS), fill=(0, 0, 30, 110))
    big.alpha_composite(sh.filter(ImageFilter.GaussianBlur(2 * SS)))
    d.ellipse((kx - r, ky - r, kx + r, ky + r), fill=(255, 255, 255, 255))
    return big.resize(img.size, Image.LANCZOS)


def tile_circle(s=112, strong=False):
    """round glass button (icons): soft fill, fine light rim, no shine bar"""
    pad = 24
    W = (s + 2 * pad) * SS
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    sh = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    ImageDraw.Draw(sh).ellipse((pad * SS, (pad + 8) * SS, (pad + s) * SS, (pad + s + 8) * SS), fill=(4, 0, 30, 120))
    img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(10 * SS)))
    if strong:
        n = s * SS
        yy, xx = np.mgrid[0:n, 0:n]
        t = (xx + yy) / (2 * n)
        body = np.zeros((n, n, 4))
        body[..., :3] = np.array(VIOLET, float)[None, None] * (1 - t[..., None]) + np.array(SKY, float)[None, None] * t[..., None]
        body[..., 3] = 255
        m = Image.new("L", (n, n), 0)
        ImageDraw.Draw(m).ellipse((0, 0, n - 1, n - 1), fill=255)
        img.paste(Image.fromarray(body.astype(np.uint8)), (pad * SS, pad * SS), m)
    else:
        ImageDraw.Draw(img).ellipse((pad * SS, pad * SS, (pad + s) * SS, (pad + s) * SS), fill=(18, 20, 52, 150))
    ImageDraw.Draw(img).ellipse((pad * SS, pad * SS, (pad + s) * SS, (pad + s) * SS), outline=(255, 255, 255, 110), width=2 * SS)
    return img.resize((s + 2 * pad, s + 2 * pad), Image.LANCZOS)


def design_system(out):
    os.makedirs(os.path.join(out, "icons"), exist_ok=True)
    for n, im in glyphs().items():
        im.save(os.path.join(out, "icons", n + ".png"))
    grad_pill(560, 112).save(os.path.join(out, "btn_primary.png"))
    glass_pill(560, 112).save(os.path.join(out, "btn_glass.png"))
    switch(True).save(os.path.join(out, "switch_on.png"))
    switch(False).save(os.path.join(out, "switch_off.png"))
    tile_circle().save(os.path.join(out, "tile.png"))
    tile_circle(strong=True).save(os.path.join(out, "tile_strong.png"))


# ================= D98: the owner's HD UI kit (art_source/ui/sheet_*.webp, frame_panel.webp) =================
ICONS = {   # name -> approximate centre on art_source/ui/sheet_icons.webp (named by what the picture shows)
    "back": (107, 116), "shop": (271, 116), "skins": (434, 116), "check": (602, 116), "close": (775, 116),
    "code": (943, 116), "controls": (1104, 116), "home": (1268, 116),
    "gap": (271, 300), "gear": (434, 300), "globe": (602, 300), "replay": (947, 300),
    "lock": (107, 485), "move": (270, 485), "music": (434, 485), "pause": (598, 485), "play": (775, 485),
    "sound": (950, 485), "trophy": (1110, 485), "vibrate": (1270, 485),
}
def cut_icons(path, out, size=160):
    im=Image.open(path).convert('RGB'); a=np.asarray(im).astype(float)
    bg=np.median(a[5:25,5:600].reshape(-1,3),0)
    d=np.sqrt(((a-bg)**2).sum(2))
    os.makedirs(out,exist_ok=True)
    for n,(cx,cy) in ICONS.items():
        w=78
        win=d[cy-w:cy+w,cx-w:cx+w]>40
        ys,xs=np.nonzero(win)
        x0,x1,y0,y1=xs.min()+cx-w,xs.max()+cx-w,ys.min()+cy-w,ys.max()+cy-w
        ccx,ccy=(x0+x1)/2,(y0+y1)/2; r=min(x1-x0,y1-y0)/2
        R=int(max(x1-x0,y1-y0)/2+10)
        box=(int(ccx-R),int(ccy-R),int(ccx+R),int(ccy+R))
        crop=a[box[1]:box[3],box[0]:box[2]]; dd=d[box[1]:box[3],box[0]:box[2]]
        H,W=dd.shape; yy,xx=np.mgrid[0:H,0:W]; rr=np.hypot(xx-W/2,yy-H/2)
        inside=np.clip((r-1-rr)/2.0,0,1)                       # solid inside the rim circle
        glow=np.clip((dd-30)/50,0,1)*np.clip((r+9-rr)/4.0,0,1)  # ornaments / glow just outside the rim only
        al=np.maximum(inside,glow)*255
        al=np.asarray(Image.fromarray(al.astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.6))).astype(float)
        # remove the dark sheet colour mixed into the soft edge (no dark halo)
        f=np.clip(al/255,0.02,1)[...,None]
        rgb=np.where(f<0.98,(crop-(1-f)*bg)/f,crop)
        rgba=np.dstack([np.clip(rgb,0,255),al]).astype(np.uint8)
        ic=Image.fromarray(rgba).resize((size,size),Image.LANCZOS)
        c=ic.convert('RGB').filter(ImageFilter.UnsharpMask(radius=1.2,percent=90,threshold=1)).convert('RGBA'); c.putalpha(ic.getchannel('A'))
        c.save(os.path.join(out,n+'.png'))
OX0,OY0,OX1,OY1=186,76,1190,674       # outer box (with glow margin)
IX0,IY0,IX1,IY1=262,142,1108,604       # inner opening
def frame(path):
    im=Image.open(path).convert('RGB'); a=np.asarray(im).astype(float)
    crop=a[OY0:OY1,OX0:OX1].copy(); H,W=crop.shape[:2]
    ix0,iy0,ix1,iy1=IX0-OX0,IY0-OY0,IX1-OX0,IY1-OY0
    # paint over the middle ornaments: copy a plain bar piece over them
    def copy_h(y0,y1,src_x,dst_x0,dst_x1):
        piece=crop[y0:y1,src_x:src_x+1]
        crop[y0:y1,dst_x0:dst_x1]=np.repeat(piece,dst_x1-dst_x0,1)
    def copy_v(x0,x1,src_y,dst_y0,dst_y1):
        piece=crop[src_y:src_y+1,x0:x1]
        crop[dst_y0:dst_y1,x0:x1]=np.repeat(piece,dst_y1-dst_y0,0)
    cx=W//2; cy=H//2
    copy_h(0,iy0+6,cx-200,cx-175,cx+175)           # top ornament
    copy_h(iy1-6,H,cx-200,cx-175,cx+175)           # bottom ornament
    copy_v(0,ix0+6,cy-110,cy-80,cy+80)             # left ornament
    copy_v(ix1-6,W,cy-110,cy-80,cy+80)             # right ornament
    # alpha: the bar itself solid; the inner opening clear; outside the bar: keep only bright glow
    al=np.zeros((H,W))
    yy,xx=np.mgrid[0:H,0:W]
    bar=np.ones((H,W),bool); bar[iy0+4:iy1-4,ix0+4:ix1-4]=False
    lum=crop.mean(2)
    m=Image.new('L',(W,H),0); ImageDraw.Draw(m).rounded_rectangle((12,8,W-20,H-13),40,fill=255)
    outer=np.asarray(m.filter(ImageFilter.GaussianBlur(2))).astype(float)/255
    al=np.where(bar,outer*255,0)
    inner_edge=np.zeros((H,W)); inner_edge[iy0:iy1,ix0:ix1]=1
    al=np.where(inner_edge.astype(bool)&~np.zeros_like(bar),np.clip((np.minimum.reduce([yy-iy0,iy1-yy,xx-ix0,ix1-xx])<5)*255,0,255),al)
    return Image.fromarray(np.dstack([crop,al]).astype(np.uint8)), (ix0,iy0,W-ix1,H-iy1)


def _part(path, box, mask_fn, extra=0):
    """cut a piece: a shape mask (soft edge) plus gold / gem ornaments just outside it (pixels that
    stand out from the blurred sheet background)"""
    im = Image.open(path).convert("RGB")
    a = np.asarray(im).astype(float)
    bgi = np.asarray(im.filter(ImageFilter.GaussianBlur(30))).astype(float)
    x0, y0, x1, y1 = box
    c = a[y0:y1, x0:x1]
    d = np.sqrt(((c - bgi[y0:y1, x0:x1]) ** 2).sum(2))
    H, W = c.shape[:2]
    m = Image.new("L", (W * 4, H * 4), 0)
    mask_fn(ImageDraw.Draw(m), 4)
    m = np.asarray(m.resize((W, H), Image.LANCZOS)).astype(float)
    if extra:
        grow = np.asarray(Image.fromarray(m.astype(np.uint8)).filter(ImageFilter.MaxFilter(extra * 2 + 1))).astype(float)
        r, g, b = c[..., 0], c[..., 1], c[..., 2]
        gold = (r > b + 30) & (r > 110)                       # gold metal
        gem = (g > 150) & (b > 150) & (r < g - 25)            # cyan gems
        orn = np.clip((d - 45) / 40, 0, 1) * 255 * (grow > 0) * (gold | gem)
        orn = np.asarray(Image.fromarray(orn.astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.7))).astype(float)
        m = np.maximum(m, orn)
    return Image.fromarray(np.dstack([c, m]).astype(np.uint8))


def _no_mid_ornament(img, cap):
    """plain middle: the centre ornaments of a pill are painted over with a plain column, so the
    middle can be stretched"""
    a = np.asarray(img).astype(float).copy()
    W = a.shape[1]
    col = a[:, cap + 6:cap + 7].copy()
    a[:, cap:W - cap] = np.repeat(col, W - 2 * cap, 1)
    return Image.fromarray(a.astype(np.uint8))


def ui_kit(out):
    P = os.path.join(SRC, "sheet_parts.webp")
    B = os.path.join(SRC, "sheet_bars.webp")
    cut_icons(os.path.join(SRC, "sheet_icons.webp"), os.path.join(out, "kit"))
    fr, margins = frame(os.path.join(SRC, "frame_panel.webp"))
    fr.save(os.path.join(out, "kit", "frame.png"))
    rr = lambda b, r: (lambda d, k: d.rounded_rectangle([v * k for v in b], r * k, fill=255))
    # pills: dark (secondary) and light (primary), ornaments on the ends, plain middle
    for name, box in (("pill_dark", (98, 596, 676, 732)), ("pill_light", (746, 596, 1304, 732))):
        x0, y0 = box[0], box[1]
        body = (116 - x0 if name == "pill_dark" else 766 - x0, 614 - y0, (655 if name == "pill_dark" else 1286) - x0, 714 - y0)
        im = _part(P, box, rr(body, 50), extra=14)
        im = _no_mid_ornament(im, 120)
        a = np.asarray(im).copy()
        half = a.shape[1] // 2
        a[:, a.shape[1] - half:] = a[:, :half][:, ::-1]       # the right end = the clean left end, mirrored
        Image.fromarray(a).save(os.path.join(out, "kit", name + ".png"))
    # switches
    for name, box in (("switch_on", (258, 476, 418, 546)), ("switch_off", (558, 476, 714, 546))):
        im = _part(P, box, rr((5, 5, box[2] - box[0] - 5, box[3] - box[1] - 5), 30))
        im.save(os.path.join(out, "kit", name + ".png"))
    # round buttons: plain gold (normal) and the one with gems (main)
    for name, (cx, cy) in (("round", (100, 333)), ("round_gem", (231, 333))):
        box = (cx - 62, cy - 62, cx + 62, cy + 62)
        im = _part(P, box, lambda d, k: d.ellipse((13 * k, 13 * k, 111 * k, 111 * k), fill=255), extra=8)
        im.save(os.path.join(out, "kit", name + ".png"))
    # upgrade segments (one filled cell, one empty cell) and the progress bar (caps + plain track)
    _part(B, (279, 158, 343, 204), rr((2, 2, 62, 44), 8)).save(os.path.join(out, "kit", "seg_on.png"))
    _part(B, (911, 158, 975, 204), rr((2, 2, 62, 44), 8)).save(os.path.join(out, "kit", "seg_off.png"))
    bar = _part(B, (246, 356, 1322, 414), rr((6, 4, 1070, 54), 25), extra=10)
    a = np.asarray(bar).astype(float).copy()
    plain = a[:, 900:901].copy()                        # an empty part of the track
    a[:, 60:1016] = np.repeat(plain, 956, 1)
    Image.fromarray(a.astype(np.uint8)).save(os.path.join(out, "kit", "bar.png"))
    with open(os.path.join(out, "kit", "frame_margins.json"), "w") as f:
        json.dump({"frame": margins}, f)


def gold_play(r=150):
    """D100 owner: shining gold PLAY circle, sharp, with a jewelled gold border (cyan gems), no
    shine patch. Drawn 4x bigger and shrunk: crisp edges."""
    k = 4
    R = r * k
    pad = 60 * k
    W = 2 * R + 2 * pad
    c = W / 2
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    g = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    ImageDraw.Draw(g).ellipse((c - R - 22 * k, c - R - 22 * k, c + R + 22 * k, c + R + 22 * k), fill=(255, 196, 80, 140))
    img.alpha_composite(g.filter(ImageFilter.GaussianBlur(24 * k)))
    yy, xx = np.mgrid[0:W, 0:W].astype(float)
    d = np.hypot(xx - c, yy - c) / R
    ang = np.arctan2(yy - c, xx - c)
    t = ((yy - (c - R)) / (2 * R)).clip(0, 1)[..., None]
    face = np.array([255, 222, 120.]) * (1 - t) + np.array([226, 150, 40.]) * t
    # border band: brushed metal (light-dark sweep around the circle), bright edges
    sweep = (0.5 + 0.5 * np.cos(ang * 2 + 0.8))[..., None]
    band = np.array([255, 236, 170.]) * sweep + np.array([196, 120, 30.]) * (1 - sweep)
    col = np.where((d > 0.84)[..., None], band, face)
    for rr, w, cc, a in ((0.84, 0.012, (110, 60, 10), 0.85), (0.995, 0.01, (120, 70, 15), 0.9), (0.865, 0.008, (255, 250, 220), 0.8)):
        m = np.clip(1 - np.abs(d - rr) / w, 0, 1)[..., None] * a
        col = col * (1 - m) + np.array(cc, float) * m
    # a thin sharp shine arc on the face (top-left), not a patch
    arc = np.clip(1 - np.abs(d - 0.72) / 0.012, 0, 1) * ((ang > -2.7) & (ang < -1.6))
    col = col * (1 - arc[..., None] * 0.7) + 255 * arc[..., None] * 0.7
    al = np.clip((1.0 - d) * R / 1.5, 0, 1) * 255
    disc = Image.fromarray(np.dstack([np.clip(col, 0, 255), al]).astype(np.uint8))
    img.alpha_composite(disc)
    # four cyan gems on the border (top, right, bottom, left)
    dr = ImageDraw.Draw(img)
    gr = 0.925 * R
    for a in (-np.pi / 2, 0, np.pi / 2, np.pi):
        gx, gy = c + np.cos(a) * gr, c + np.sin(a) * gr
        sz = 15 * k
        pts = [(gx, gy - sz), (gx + sz * 0.75, gy), (gx, gy + sz), (gx - sz * 0.75, gy)]
        dr.polygon([(x + 3 * k, y + 3 * k) for x, y in pts], fill=(90, 50, 10, 160))
        dr.polygon(pts, fill=(70, 220, 230, 255), outline=(255, 245, 210, 255))
        dr.polygon([(gx, gy - sz), (gx + sz * 0.75, gy), (gx, gy)], fill=(190, 255, 255, 255))
    return img.resize((W // k, W // k), Image.LANCZOS)

def main():
    os.makedirs(OUT, exist_ok=True)

    def save(im, n):
        im.save(os.path.join(OUT, n + ".png"))

    loading = dim(unmark(L("bg_loading.webp")))
    save(loading, "bg_loading")
    home = dim(unmark(L("bg_home.webp")))
    save(home, "bg_home")
    save(ImageEnhance.Brightness(home.filter(ImageFilter.GaussianBlur(10))).enhance(0.82), "bg_home_blur")
    # logo without the white edge
    lg = objects(os.path.join(SRC, "logo.webp"), min_size=3000)
    logo = max(lg, key=lambda o: o[2])[1]
    la = np.asarray(logo).astype(float)
    edge = np.asarray(logo.getchannel("A").filter(ImageFilter.MinFilter(15))).astype(float)
    band = (la[..., 3] > 0) & (edge < 255)
    la[..., 3] = np.where(band, la[..., 3] * np.clip((240 - la[..., :3].min(2)) / 45, 0, 1), la[..., 3])
    save(defringe(Image.fromarray(la.astype(np.uint8))), "logo")
    # Gappi standing, one per skin (home, skins)
    st = gappi_stand()
    k = 600 / st.height
    st = st.resize((int(st.width * k), 600), Image.LANCZOS)
    save(rim_light(pop(st)), "stand_normal")
    tints = {"gold": (255, 220, 150), "pink": (255, 200, 225), "lilac": (220, 200, 255)}
    for name, col in SKINS.items():
        save(rim_light(pop(recolor(st, col)), tints.get(name, col)), "stand_" + name)   # D95: edge light in the skin colour
    # Gappi dizzy: the body only (the game turns the stars)
    dz = objects(os.path.join(SRC, "gappi_dizzy.webp"), min_size=150)
    body = max(dz, key=lambda o: o[2])[1]
    ba = np.asarray(body).astype(float)
    top = (np.arange(ba.shape[0]) < ba.shape[0] * 0.3)[:, None]
    ring = top & (ba[..., 0] > ba[..., 2] + 15)          # the gold orbit lines over the head (warm, not crown blue)
    ring = np.asarray(Image.fromarray((ring * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5))) > 0
    ba[..., 3] = np.where(ring & top, 0, ba[..., 3])
    body = Image.fromarray(ba.astype(np.uint8))
    body = body.crop(body.getbbox())
    k = 520 / body.height
    save(pop(defringe(body.resize((int(body.width * k), 520), Image.LANCZOS))), "dizzy")
    # buttons
    save(jelly(560, 112, (150, 215, 255), (60, 110, 235)), "btn_blue")
    save(jelly(560, 112, (125, 140, 205), (50, 58, 115)), "btn_dark")
    save(play_button(), "btn_play")
    # icons (glass circles)
    shop = defringe(max(objects(os.path.join(SRC, "icon_shop.webp"), min_size=3000), key=lambda o: o[2])[1])
    sett = defringe(max(objects(os.path.join(SRC, "icon_settings.webp"), min_size=3000), key=lambda o: o[2])[1])
    app = max(objects(os.path.join(SRC, "app_icon.webp"), min_size=3000), key=lambda o: o[2])[1]
    face = app.crop((int(app.width * .16), int(app.height * .03), int(app.width * .84), int(app.height * .71)))
    m = Image.new("L", face.size, 0)
    ImageDraw.Draw(m).ellipse((0, 0, face.width - 1, face.height - 1), fill=255)
    face.putalpha(m)
    for n, inner in (("icon_shop", shop), ("icon_settings", sett), ("icon_skins", face), ("icon_trophy", trophy()), ("icon_plain", None)):
        save(glass_circle(160, inner), n)
    save(lock(), "lock")
    save(check(), "check")
    design_system(OUT)
    ui_kit(OUT)
    gold_play().save(os.path.join(OUT, "btn_play_gold.png"))
    # D101 owner: PLAY = the owner's glass ring with gems (kit), enlarged 3x and sharpened
    rg = Image.open(os.path.join(OUT, "kit", "round_gem.png"))
    big = rg.resize((rg.width * 3, rg.height * 3), Image.LANCZOS)
    rgb = big.convert("RGB").filter(ImageFilter.UnsharpMask(radius=2.5, percent=150, threshold=1))
    rgb = ImageEnhance.Contrast(rgb).enhance(1.08)
    hd = rgb.convert("RGBA")
    hd.putalpha(big.getchannel("A"))
    hd.save(os.path.join(OUT, "btn_play_glass.png"))
    print("ui pictures:", len(os.listdir(OUT)))


if __name__ == "__main__":
    main()
