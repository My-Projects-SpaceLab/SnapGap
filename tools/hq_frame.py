"""D140 owner: one Gapster frame, made like the hand-made flying picture, for every skin:
cut from the full-size sheet (its own light background), the mint colour matched to the home picture,
each skin painted and matched to that skin's own home picture, soft pink paw pads, no mint left around
the crown, a clean outline, then shrunk ONCE (sharp) to game size.

Use (python): make(crop_png, name, out_root, target_w)  ->  writes out_root/gapster[_skin]/<name>.png
"""
import os, sys
import numpy as np
import cv2
from PIL import Image, ImageFilter
from scipy import ndimage
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import paint_form_skin as P
import skin_match as S
import crown_mask as CM
import defringe as DF
from key_cut import key_cut
from paint_form_skin import rgb_to_hsv, hsv_to_rgb

FORMS = os.path.join(HERE, "..", "game", "art", "forms")
SKINS = [("coral", 0.036, 1.0, 1.17, 0.02, False), ("lime", 0.238, 0.95, 1.13, 0.02, False),
         ("berry", 0.93, 1.05, 1.12, 0.05, False), ("plum", 0.80, 1.0, 1.0, 0.05, False),
         ("snow", 0.62, 0.12, 1.28, 0.0, True), ("shadow", 0.70, 0.35, 0.62, 0.05, True)]


def pad_mask(src):
    """small mauve shapes surrounded by fur (paw pads), never the big inner ears"""
    hs = rgb_to_hsv(src[..., :3]); h, s, v = hs[..., 0], hs[..., 1], hs[..., 2]
    m = (src[..., 3] > 0.9) & (h > 0.62) & (h < 0.97) & (s > 0.06) & (s < 0.45) & (v > 0.3)
    m = ndimage.binary_opening(m, iterations=1)
    lab, n = ndimage.label(m)
    out = np.zeros_like(m)
    area = float((src[..., 3] > 0.5).sum())
    fur = (h > 0.40) & (h < 0.56) & (s > 0.1)
    for i in range(n):
        c = lab == i + 1
        if c.sum() > 0.012 * area or c.sum() < 6:
            continue
        ring = ndimage.binary_dilation(c, iterations=3) & ~c
        if ring.any() and fur[ring].mean() > 0.55:
            out |= c
    return out


def make(crop_png, name, out_root, target_w, work):
    os.makedirs(work, exist_ok=True)
    cut = os.path.join(work, name + "_cut.png")
    key_cut(crop_png, cut)
    src = np.array(Image.open(cut).convert('RGBA')).astype(float) / 255
    hs = rgb_to_hsv(src[..., :3])
    big = {}
    big[""] = os.path.join(work, name + "_big_.png")
    P.paint(cut, big[""], 0.5, 1, 1, 0, None, False, P.fur_values(os.path.join(FORMS, "gapster_stand.png")))
    try:
        cm, gl = CM.crown_mask(cut)
    except Exception:
        cm = gl = np.zeros(src.shape[:2], bool)
    near = ndimage.binary_dilation(cm | gl, iterations=14) & ~cm
    teal = (hs[..., 0] > 0.40) & (hs[..., 0] < 0.56) & (hs[..., 1] > 0.10) & (src[..., 3] > 0.3)
    pw = ndimage.gaussian_filter(pad_mask(src).astype(float), 1.0)
    for sk, hue, a, b, c, ears in SKINS:
        p = os.path.join(work, name + "_big_%s.png" % sk); big[sk] = p
        P.paint(cut, p, hue, a, b, c, None, ears)
        S.match(p, cut, os.path.join(FORMS, "gapster_stand_%s.png" % sk), os.path.join(FORMS, "gapster_stand.png"), p)
        im = np.array(Image.open(p).convert('RGBA'))
        f = im.astype(float) / 255
        # soft pink paw pads
        hh = hs.copy(); hh[..., 0] = 0.96; hh[..., 1] = np.clip(hs[..., 1] * 1.4 + 0.22, 0, 0.55); hh[..., 2] = np.clip(hs[..., 2] * 1.12, 0, 1)
        f[..., :3] = f[..., :3] * (1 - pw[..., None]) + hsv_to_rgb(hh) * pw[..., None]
        im = (f * 255 + 0.5).astype(np.uint8)
        # mint left around the crown: filled from the skin's fur around it
        same = np.abs(f[..., :3] - src[..., :3]).sum(-1) < 0.06
        bad = ndimage.binary_dilation(near & teal & same, iterations=1) & near & ~cm
        if bad.any():
            fixed = cv2.inpaint(np.ascontiguousarray(im[..., :3][..., ::-1]), (bad * 255).astype(np.uint8), 4, cv2.INPAINT_TELEA)[..., ::-1]
            im[..., :3] = np.where(bad[..., None], fixed, im[..., :3])
        Image.fromarray(im).save(p)
    outs = {}
    for sk, p in big.items():
        DF.defringe(p, p, 5)
        im = Image.open(p).convert('RGBA')
        r = im.resize((target_w, max(1, round(target_w * im.height / im.width))), Image.LANCZOS)
        rgb = r.convert('RGB').filter(ImageFilter.UnsharpMask(radius=0.8, percent=60, threshold=1))
        o = rgb.convert('RGBA'); o.putalpha(r.getchannel('A'))
        d = os.path.join(out_root, "gapster" + ("_" + sk if sk else ""))
        os.makedirs(d, exist_ok=True)
        q = os.path.join(d, name + ".png")
        o.save(q); DF.defringe(q, q, 1)
        outs[sk] = q
    return outs


def sheet_crops(sheet, min_size, row_h, work, prefix):
    """crop every frame of a sheet with its own background around it (for key_cut)"""
    from cutout import cut, components
    out, keep = cut(sheet)
    lab, sizes = components(keep)
    rgb = Image.open(sheet).convert('RGB')
    boxes = []
    for k, s in sizes.items():
        if s < min_size:
            continue
        ys, xs = np.nonzero(lab == k)
        boxes.append((ys.min(), xs.min(), ys.max(), xs.max()))
    boxes.sort(key=lambda b: (b[0] // row_h, b[1]))
    paths = []
    for i, (y0, x0, y1, x1) in enumerate(boxes):
        pad = 8
        box = (max(0, x0 - pad), max(0, y0 - pad), min(rgb.width, x1 + pad + 1), min(rgb.height, y1 + pad + 1))
        p = os.path.join(work, "%s%02d.png" % (prefix, i)); rgb.crop(box).save(p); paths.append(p)
    return paths
