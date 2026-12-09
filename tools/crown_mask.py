"""Find Gapster's crown in a picture with GrabCut (follows the real crystal edges).
Use: python3 -I tools/crown_mask.py IN.png OUT_MASK.png
Seeds: clearly crystal pixels = crown; fur, eyes, belly and everything low = not crown.
"""
import sys
import numpy as np
import cv2
from PIL import Image
from scipy import ndimage


def crown_mask(path):
    im = np.array(Image.open(path).convert('RGBA'))
    rgb = im[..., :3].astype(np.uint8)
    a = im[..., 3]
    H, W = a.shape
    hsv = cv2.cvtColor(rgb, cv2.COLOR_RGB2HSV_FULL).astype(float) / 255.0
    h, s, v = hsv[..., 0], hsv[..., 1], hsv[..., 2]
    yy = np.arange(H)[:, None] * np.ones((1, W))
    vis = a > 10
    top = yy < H * 0.42
    furlike = (h > 0.42) & (h < 0.535) & (s > 0.07) & (s < 0.49)
    core = vis & top & ~furlike & ((s >= 0.5) | ((h >= 0.535) & (h < 0.95) & (s > 0.15)))
    core = core & (v > 0.62)                     # never the dark eyes
    core = ndimage.binary_opening(core, iterations=1)
    # the crown: the biggest crystal group and the pieces close to it (not an ear or an eye further away)
    grp = ndimage.binary_dilation(core, iterations=5)
    lab, n = ndimage.label(grp)
    if n == 0:
        return np.zeros((H, W), bool)
    sz = ndimage.sum(core, lab, range(1, n + 1))
    # the crown is the TOP group (a blown stream can be bigger but sits lower)
    tops = ndimage.minimum(yy, lab, range(1, n + 1))
    cand = [i for i in range(n) if sz[i] > 0.15 * sz.max()]
    best = min(cand, key=lambda i: tops[i])
    core = core & (lab == best + 1)
    near = ndimage.binary_dilation(core, iterations=12)
    m = np.full((H, W), cv2.GC_BGD, np.uint8)
    m[vis & near] = cv2.GC_PR_BGD
    m[vis & ndimage.binary_dilation(core, iterations=3)] = cv2.GC_PR_FGD
    m[ndimage.binary_erosion(core, iterations=1)] = cv2.GC_FGD
    # sure fur: teal fur a bit away from the crystals
    far = ~ndimage.binary_dilation(core, iterations=5)
    m[vis & near & far & furlike & (v < 0.9)] = cv2.GC_BGD
    m[~vis] = cv2.GC_BGD
    bg = np.zeros((1, 65), np.float64); fg = np.zeros((1, 65), np.float64)
    ys, xs = np.where(near)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    sub = m[y0:y1, x0:x1].copy()
    cv2.grabCut(np.ascontiguousarray(rgb[y0:y1, x0:x1][..., ::-1]), sub, None, bg, fg, 8, cv2.GC_INIT_WITH_MASK)
    out = np.zeros((H, W), bool)
    out[y0:y1, x0:x1] = (sub == cv2.GC_FGD) | (sub == cv2.GC_PR_FGD)
    out = ndimage.binary_fill_holes(ndimage.binary_closing(out, structure=np.ones((7, 7)))) & vis   # no tiny gaps
    # the pale glow painted around the crown, between the crystals and the empty background
    rg = max(4, int(round(16 * H / 720.0)))
    glow = vis & ndimage.binary_dilation(out, iterations=rg) & ndimage.binary_dilation(~vis, iterations=max(3, rg * 3 // 4)) & ~out & (v > 0.72) & (s < 0.3)
    # and pale pixels next to the crown that sit above (or beside) it, never below it on the fur
    if out.any():
        bottom = np.where(out.any(0), H - 1 - np.argmax(out[::-1], 0), -1)
        bottom = ndimage.maximum_filter1d(bottom, 7)
        above = yy < (bottom[None, :] - 2)
        r = max(4, int(round(18 * H / 720.0)))            # smaller pictures (gameplay frames): smaller reach
        glow |= vis & ~out & above & ndimage.binary_dilation(out, iterations=r) & (v > 0.74) & (s < 0.3)
        # pale crystals (white / lavender / pink) next to the crown: anything up there that is not teal fur
        rgbf = rgb.astype(float) / 255.0
        teal = (rgbf[..., 1] > rgbf[..., 0] + 0.06) & (s > 0.2)
        glow |= vis & ~out & above & ndimage.binary_dilation(out, iterations=r * 3) & (v > 0.7) & ~teal
    return out, glow


if __name__ == '__main__':
    mk, gl = crown_mask(sys.argv[1])
    Image.fromarray((mk * 255 + gl * 128).astype(np.uint8)).save(sys.argv[2])   # 255 crown, 128 glow
