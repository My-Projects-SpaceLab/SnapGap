"""D160 owner: no light patches on Gapster's body (pale belly ring, light underside, pale face): light fur is
pulled back to the normal fur colour. Crown, eyes, galaxy belly, pink ears / nose / paws keep their colours.
Use: python3 tools/fur_even.py IN.png OUT.png [strength 0..1]"""
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from paint_form_skin import rgb_to_hsv, hsv_to_rgb
import crown_mask


def even(src, dst, strength=0.75):
    im = np.array(Image.open(src).convert('RGBA')).astype(float) / 255
    rgb, a = im[..., :3], im[..., 3]
    hsv = rgb_to_hsv(rgb); h, s, v = hsv[..., 0], hsv[..., 1], hsv[..., 2]
    vis = a > 0.5
    cm, glow = crown_mask.crown_mask(src)
    crown = cm | glow
    # bright clear crystal colour (cyan / blue / pink) in the crown's area is crown too
    if crown.any():
        ys, xs = np.nonzero(crown)
        box = np.zeros_like(crown); box[:ys.max() + 6, max(xs.min() - 10, 0):xs.max() + 10] = True
        crown |= box & (s > 0.3) & (v > 0.7) & (h > 0.47) & (h < 0.7)
        crown |= box & (v > 0.85) & (s < 0.25)
    crown = ndimage.binary_dilation(crown, iterations=3)
    galaxy = vis & (h > 0.58) & (h < 0.86) & (s > 0.3)
    galaxy = ndimage.binary_dilation(ndimage.binary_opening(galaxy, iterations=1), iterations=1)
    pink = ((h < 0.1) | (h > 0.8)) & (s > 0.04)                     # blush, nose, paws, inner ears (even pale pink)
    pink = ndimage.binary_dilation(pink, iterations=2)
    # small bright white spots = eye shine / sparkles: keep
    white = vis & (v > 0.88) & (s < 0.18)
    lab, n = ndimage.label(white)
    small = np.zeros_like(white)
    if n:
        sz = ndimage.sum(white, lab, range(1, n + 1))
        small = np.isin(lab, [i + 1 for i in range(n) if sz[i] < 120])
    tealish = ((h > 0.38) & (h < 0.58)) | (s < 0.18)
    fur = vis & tealish & ~crown & ~galaxy & ~pink & ~small & (v > 0.25)
    core = fur & (s > 0.25)
    if core.sum() < 100:
        Image.open(src).save(dst); return
    mh, ms, mv = np.median(h[core]), np.median(s[core]), np.median(v[core])
    v75 = np.percentile(v[core], 75)
    lightness = np.clip((v - v75) / 0.18, 0, 1) + np.clip((ms - s) / max(ms, 0.05), 0, 1) * (v > mv)
    w = np.clip(lightness, 0, 1) * fur * strength
    w = ndimage.gaussian_filter(w, 1.2) * fur
    nh = h + (mh - h) * w
    ns = s + (ms - s) * w
    nv = v + (min(v75, v.max()) - v) * w * (v > v75)
    # owner: no white cheeks: a very pale pink blush becomes a soft clear pink
    blush = vis & pink & ~crown & ((h < 0.08) | (h > 0.9)) & (s < 0.3) & (v > 0.7)
    bw = ndimage.gaussian_filter(blush.astype(float), 1.0) * vis * ~crown
    ns = ns + (np.maximum(ns, 0.32) - ns) * bw
    nv = nv + (np.minimum(nv, 0.86) - nv) * bw
    out = hsv_to_rgb(np.stack([nh, ns, nv], -1))
    Image.fromarray((np.concatenate([np.clip(out, 0, 1), a[..., None]], -1) * 255 + 0.5).astype(np.uint8)).save(dst)


if __name__ == '__main__':
    even(sys.argv[1], sys.argv[2], float(sys.argv[3]) if len(sys.argv) > 3 else 0.75)
