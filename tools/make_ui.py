"""SnapGap menu pictures (D94): builds game/art/ui/ from the owner's pictures in art_source/ui/.

- backgrounds (loading, home, and a blurred home for settings / skins), a little dimmer
- the logo, Gappi standing (one per skin), Gappi dizzy (the game draws the turning stars)
- glossy "jelly" buttons (blue, dark), the round PLAY button, glass icon buttons, lock / check
The game draws the glass panels, text, switches and animations itself (scripts/menu.gd).
Run:  python3 tools/make_ui.py   (after tools/make_skins.py)
"""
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


def gappi_stand():
    """Gappi standing, cut off the ice block, with a soft patch of ice under the feet"""
    box, o, _ = objects(os.path.join(SRC, "gappi_stand.webp"), min_size=3000)[0]
    a = np.asarray(o).astype(float)
    h, w = a.shape[:2]
    oy = int(box[1])
    yy = np.arange(h)[:, None] + oy + np.zeros((1, w))
    xx = np.arange(w)[None, :] + np.zeros((h, 1))
    cx = 525
    d = np.sqrt(((xx - cx) / 230.0) ** 2 + ((yy - 805) / 60.0) ** 2)
    ice = np.clip((1.2 - d) / 0.35, 0, 1)
    body = ((np.abs(xx - cx) < 175) & (yy < 800)).astype(float)
    a[..., 3] *= np.where(yy > 690, np.maximum(ice, body), 1.0)
    lab, sz = components(a[..., 3] > 30)
    k = max(sz, key=sz.get)
    a[..., 3] = np.where(lab == k, a[..., 3], 0)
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
        save(rim_light(pop(recolor(st, col, keep_bottom=0.09)), tints.get(name, col)), "stand_" + name)   # D95: edge light in the skin colour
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
    print("ui pictures:", len(os.listdir(OUT)))


if __name__ == "__main__":
    main()
