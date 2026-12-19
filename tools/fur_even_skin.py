"""D160 owner: no light / white patches on Gapster's fur in every skin (lime, coral, ...), not only teal.
The masks (fur, crown, eyes, galaxy belly, pink nose / ears / paws, eye shine) are found on the teal
frame (the skins are painted from it, pixel for pixel); the skin's own light fur is then pulled to the
skin's normal fur colour. Crown, crystals, eyes and belly are never changed. Teal: same as fur_even.py.
Use: python3 tools/fur_even_skin.py TEAL.png SKIN.png OUT.png [strength]"""
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from paint_form_skin import rgb_to_hsv, hsv_to_rgb
import crown_mask


def masks(teal):
    im = np.array(Image.open(teal).convert('RGBA')).astype(float) / 255
    a = im[..., 3]
    h, s, v = np.moveaxis(rgb_to_hsv(im[..., :3]), -1, 0)
    vis = a > 0.5
    cm, glow = crown_mask.crown_mask(teal)
    crown = cm | glow
    if crown.any():
        ys, xs = np.nonzero(crown)
        box = np.zeros_like(crown); box[:ys.max() + 6, max(xs.min() - 10, 0):xs.max() + 10] = True
        crown |= box & (s > 0.3) & (v > 0.7) & (h > 0.47) & (h < 0.7)
        crown |= box & (v > 0.85) & (s < 0.25)
    crown = ndimage.binary_dilation(crown, iterations=3)
    galaxy = vis & (h > 0.58) & (h < 0.86) & (s > 0.3)
    galaxy = ndimage.binary_dilation(ndimage.binary_opening(galaxy, iterations=1), iterations=1)
    pink = ndimage.binary_dilation(((h < 0.1) | (h > 0.8)) & (s > 0.04), iterations=2)
    white = vis & (v > 0.88) & (s < 0.18)
    lab, n = ndimage.label(white)
    small = np.zeros_like(white)
    if n:
        sz = ndimage.sum(white, lab, range(1, n + 1))
        small = np.isin(lab, [i + 1 for i in range(n) if sz[i] < 120])
    tealish = ((h > 0.38) & (h < 0.58)) | (s < 0.18)
    fur = vis & tealish & ~crown & ~galaxy & ~pink & ~small & (v > 0.25)
    blush = vis & pink & ~crown & ((h < 0.08) | (h > 0.9)) & (s < 0.3) & (v > 0.7)
    return fur, fur & (s > 0.25), blush, crown


def fur_stats(teal, skin):
    """the skin's normal fur colour (hue, saturation, brightness) on a picture, e.g. the home picture"""
    _, core, _, _ = masks(teal)
    im = np.array(Image.open(skin).convert('RGB')).astype(float) / 255
    h, s, v = np.moveaxis(rgb_to_hsv(im), -1, 0)
    ang = h[core] * 2 * np.pi
    return ((np.arctan2(np.sin(ang).mean(), np.cos(ang).mean()) / (2 * np.pi)) % 1.0,
            float(np.median(s[core])), float(np.median(v[core])))


def even(teal, skin, dst, strength=0.75, ref=None):
    """ref = fur_stats of the home picture: the whole fur moves to that colour (owner: as bright as home)"""
    fur, core, blush, crown = masks(teal)
    im = np.array(Image.open(skin).convert('RGBA')).astype(float) / 255
    rgb, a = im[..., :3], im[..., 3]
    h, s, v = np.moveaxis(rgb_to_hsv(rgb), -1, 0)
    if core.sum() < 100:
        Image.open(skin).save(dst); return
    # the skin's fur hue (circular mean: red skins sit around 0 / 1)
    ang = h[core] * 2 * np.pi
    mh = (np.arctan2(np.sin(ang).mean(), np.cos(ang).mean()) / (2 * np.pi)) % 1.0
    ms, mv = np.median(s[core]), np.median(v[core])
    v75 = np.percentile(v[core], 75)
    lightness = np.clip((v - v75) / 0.18, 0, 1) + np.clip((ms - s) / max(ms, 0.05), 0, 1) * (v > mv)
    w = np.clip(lightness, 0, 1) * fur * strength
    w = ndimage.gaussian_filter(w, 1.2) * fur
    dh = ((mh - h + 0.5) % 1.0) - 0.5
    nh = (h + dh * w) % 1.0
    ns = s + (ms - s) * w
    nv = v + (min(v75, v.max()) - v) * w * (v > v75)
    if ref is not None:
        fw = ndimage.gaussian_filter(fur.astype(float), 1.0) * (a > 0.5) * ~crown
        rh, rs, rv = ref
        nh = (nh + (((rh - mh + 0.5) % 1.0) - 0.5) * fw) % 1.0
        ns = np.clip(ns * (1 + (rs / max(ms, 0.02) - 1) * fw), 0, 1)
        nv = np.clip(nv * (1 + (rv / max(mv, 0.02) - 1) * fw), 0, 1)
    bw = ndimage.gaussian_filter(blush.astype(float), 1.0) * (a > 0.5) * ~crown
    ns = ns + (np.maximum(ns, 0.32) - ns) * bw
    nv = nv + (np.minimum(nv, 0.86) - nv) * bw
    out = hsv_to_rgb(np.stack([nh, ns, nv], -1))
    Image.fromarray((np.concatenate([np.clip(out, 0, 1), a[..., None]], -1) * 255 + 0.5).astype(np.uint8)).save(dst)


if __name__ == '__main__':
    even(sys.argv[1], sys.argv[2], sys.argv[3], float(sys.argv[4]) if len(sys.argv) > 4 else 0.75)
