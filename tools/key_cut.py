"""Cut a character out of a plain light background (the owner's Gemini pictures) by the background's
own colour: soft edges, pale crystal tips kept, background pockets (between ear and body) removed,
the light background colour taken out of the edge pixels. Keeps only the biggest shape (no watermark).
Use: python3 -I tools/key_cut.py IN.png OUT.png
"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage


def key_cut(src, dst):
    a = np.array(Image.open(src).convert('RGB')).astype(float) / 255
    H, W, _ = a.shape
    border = np.concatenate([a[0], a[-1], a[:, 0], a[:, -1]])
    bg = np.median(border, 0)
    dist = np.sqrt(((a - bg) ** 2).sum(-1))
    near_bg = dist < 0.11
    # background = the near-background area that touches the picture border, plus big closed pockets
    lab, n = ndimage.label(near_bg)
    edge_ids = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    outside = np.isin(lab, list(edge_ids))
    core = dist < 0.05
    plab, pn = ndimage.label(core & ~outside)
    if pn:
        psz = ndimage.sum(core, plab, range(1, pn + 1))
        outside |= np.isin(plab, [i + 1 for i in range(pn) if psz[i] > 40])
    # soft alpha: full where the colour clearly differs from the background
    alpha = np.where(outside, np.clip((dist - 0.035) / 0.075, 0, 1), 1.0)
    alpha = ndimage.gaussian_filter(alpha, 0.6) * (alpha > 0.02)
    # keep the biggest shape only (removes the little star mark in the corner)
    solid = alpha > 0.5
    lab2, n2 = ndimage.label(ndimage.binary_dilation(solid, iterations=2))
    if n2 > 1:
        sz = ndimage.sum(solid, lab2, range(1, n2 + 1))
        alpha *= (lab2 == 1 + int(np.argmax(sz)))
    # take the background colour out of see-through edge pixels (no light fringe)
    am = np.clip(alpha, 1e-3, 1)[..., None]
    rgb = np.clip((a - (1 - am) * bg) / am, 0, 1)
    rgb = np.where(alpha[..., None] > 0.98, a, rgb)
    out = np.concatenate([rgb, alpha[..., None]], -1)
    ys, xs = np.nonzero(alpha > 0.02)
    im = Image.fromarray((out * 255 + 0.5).astype(np.uint8)).crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
    im.save(dst)
    return im


if __name__ == '__main__':
    print(key_cut(sys.argv[1], sys.argv[2]).size)
