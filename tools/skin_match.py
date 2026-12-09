"""D139 owner: every skin picture gets the SAME colour depth, light and shadow as that skin on the home
picture. The fur is found in the normal (mint) version of each picture (same pixels), so the skin's own
colour never confuses it. Crown, eyes, belly, ears' inside and dark lines are left alone.
Use (python): match(skin_pic, normal_pic, home_skin_pic, home_normal_pic, out)
"""
import os, sys
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import crown_mask as CM
from paint_form_skin import rgb_to_hsv, hsv_to_rgb


def fur_weight(normal_path):
    """soft fur weight 0..1 (no hard edges = no bands)"""
    im = np.array(Image.open(normal_path).convert('RGBA')).astype(float) / 255
    hsv = rgb_to_hsv(im[..., :3]); h, s, v = hsv[..., 0], hsv[..., 1], hsv[..., 2]
    w = np.clip((0.575 - h) / 0.04, 0, 1) * np.clip((h - 0.38) / 0.04, 0, 1) * np.clip((s - 0.04) / 0.08, 0, 1)
    w *= np.clip((v - 0.2) / 0.15, 0, 1) * np.clip((im[..., 3] - 0.5) / 0.4, 0, 1)
    try:
        c, g = CM.crown_mask(normal_path)
        w *= 1.0 - ndimage.gaussian_filter(ndimage.binary_dilation(c | g, iterations=2).astype(float), 1.0)
    except Exception:
        pass
    return np.clip(ndimage.gaussian_filter(w, 1.2), 0, 1)


def fur_mask(normal_path):
    return fur_weight(normal_path) > 0.6


def match(skin_pic, normal_pic, home_skin, home_normal, out, sharpen=0.0):
    ref = np.array(Image.open(home_skin).convert('RGBA')).astype(float) / 255
    rm = fur_mask(home_normal)
    rh = rgb_to_hsv(ref[..., :3])[rm]
    im = np.array(Image.open(skin_pic).convert('RGBA')).astype(float) / 255
    fm = fur_mask(normal_pic)
    if fm.sum() < 30 or len(rh) < 30:
        Image.fromarray((im * 255 + 0.5).astype(np.uint8)).save(out); return
    hsv = rgb_to_hsv(im[..., :3]); h, s, v = hsv[..., 0], hsv[..., 1], hsv[..., 2]
    def qmap(x, refv):
        src = np.sort(x[fm]); r = np.searchsorted(src, x) / max(len(src) - 1, 1)
        return np.interp(np.clip(r, 0, 1), np.linspace(0, 1, len(refv)), np.sort(refv))
    # hue: circular shift to the home skin's hue
    ang = lambda a: np.angle(np.mean(np.exp(2j * np.pi * a))) / (2 * np.pi)
    nh = (h + (ang(rh[:, 0]) - ang(h[fm]))) % 1.0
    ns = qmap(s, rh[:, 1]); nv = qmap(v, rh[:, 2])
    new = hsv_to_rgb(np.stack([nh, ns, nv], -1))
    w = fur_weight(normal_pic) * (im[..., 3] > 0.02)
    rgb = im[..., :3] * (1 - w[..., None]) + new * w[..., None]
    res = Image.fromarray((np.concatenate([np.clip(rgb, 0, 1), im[..., 3:]], -1) * 255 + 0.5).astype(np.uint8))
    if sharpen > 0:
        a = res.getchannel('A'); c = res.convert('RGB').filter(ImageFilter.UnsharpMask(radius=1.4, percent=int(sharpen), threshold=2))
        res = c.convert('RGBA'); res.putalpha(a)
    res.save(out)
