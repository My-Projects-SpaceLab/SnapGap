# Paints a Gapster picture in a new fur colour. Only the fur changes: crown, eyes, galaxy belly stay.
# The eyebrow marks become a darker shade of the new fur; the inner ears blend smoothly to purple.
# Use: python3 -I tools/paint_form_skin.py IN.png OUT.png HUE SAT_MULT VAL_MULT [SAT_ADD] [ears]   (ears: the inside of the ears in the fur colour too)
import os, sys, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image
from scipy import ndimage

def rgb_to_hsv(c):
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    mx = c.max(-1); mn = c.min(-1); d = mx - mn
    h = np.zeros_like(mx)
    m = d > 1e-6
    rm = m & (mx == r); gm = m & (mx == g) & ~rm; bm = m & ~rm & ~gm
    h[rm] = ((g - b)[rm] / d[rm]) % 6
    h[gm] = (b - r)[gm] / d[gm] + 2
    h[bm] = (r - g)[bm] / d[bm] + 4
    return np.stack([h / 6.0, np.where(mx > 0, d / np.maximum(mx, 1e-6), 0), mx], -1)

def hsv_to_rgb(hsv):
    h, s, v = hsv[..., 0] % 1.0, hsv[..., 1], hsv[..., 2]
    i = np.floor(h * 6).astype(int) % 6; f = h * 6 - np.floor(h * 6)
    p = v * (1 - s); q = v * (1 - f * s); t = v * (1 - (1 - f) * s)
    out = np.zeros(h.shape + (3,))
    for k, (a, b, c) in enumerate([(v, t, p), (q, v, p), (p, v, t), (p, q, v), (t, p, v), (v, p, q)]):
        sel = i == k
        out[sel] = np.stack([a[sel], b[sel], c[sel]], -1)
    return out

def paint(src, dst, hue, sk, vk, sadd=0.0, ref=None, ears=False):
    im = np.array(Image.open(src).convert('RGBA')).astype(float) / 255
    rgb, a = im[..., :3], im[..., 3]
    H, W = a.shape
    hsv = rgb_to_hsv(rgb); h, s, v = hsv[..., 0], hsv[..., 1], hsv[..., 2]
    yy = np.arange(H)[:, None] * np.ones((1, W))
    vis = a > 0.02
    # crown: found with GrabCut (tools/crown_mask.py), which follows the real crystal edges;
    # the crown and the pale glow at its outer edge stay exactly as drawn
    import crown_mask as _cmk
    cmk, glow = _cmk.crown_mask(src)
    cm = cmk | glow
    holes = ndimage.binary_fill_holes(cm) & ~cm                      # tiny gaps inside the crown are crown
    lab, n = ndimage.label(holes)
    if n > 0:
        sz = ndimage.sum(holes, lab, range(1, n + 1))
        cm |= np.isin(lab, [i + 1 for i in range(n) if sz[i] < 60])
    # galaxy belly: the big blue / purple blob, holes filled (bright centre too)
    gm = vis & (h > 0.58) & (h < 0.85) & (s > 0.35)
    gm = ndimage.binary_opening(gm, iterations=2)
    lab, n = ndimage.label(gm)
    if n > 0:
        # the belly, and other big dark galaxy shapes (the blown stream in "blow"); never the lighter inner ears
        sz = ndimage.sum(gm, lab, range(1, n + 1)); mv = ndimage.mean(v, lab, range(1, n + 1))
        keep = np.zeros_like(gm)
        for i in range(n):
            if sz[i] == sz.max() or (sz[i] > 0.05 * sz.max() and mv[i] < 0.72):
                keep |= lab == (i + 1)
        gm = keep
    gm = ndimage.binary_fill_holes(ndimage.binary_closing(gm, structure=np.ones((15, 15))))
    gm = ndimage.binary_dilation(gm, iterations=2)
    # eyes: round shapes around the dark pupils (the light lower iris too); fur next to them still changes
    em0 = vis & (v < 0.5) & (h > 0.60) & (h < 0.86) & (yy < H * 0.5)
    em0 = ndimage.binary_opening(em0, iterations=1)
    lab, n = ndimage.label(em0)
    em = np.zeros_like(em0)
    if n > 0:
        sz = ndimage.sum(em0, lab, range(1, n + 1))
        xx = np.ones((H, 1)) * np.arange(W)[None, :]
        for i in np.argsort(-sz)[:2]:
            if sz[i] < 40:
                continue
            ys, xs = np.where(lab == i + 1)
            cy, cx = ys.mean(), xs.mean()
            ry = (ys.max() - ys.min()) * 0.5 * 1.45 + 3
            rx = (xs.max() - xs.min()) * 0.5 * 1.35 + 3
            em |= ((yy - cy) / ry) ** 2 + ((xx - cx) / rx) ** 2 <= 1.0
    em = em & ~((h > 0.38) & (h < 0.56) & (s > 0.06))     # teal fur (and the nose) inside the circle is still fur
    protect = cm | gm | em
    # fur weight: 1 in the teal band, fading out towards purple (0.56 .. 0.66)
    w = np.clip((0.76 - h) / 0.04, 0, 1) * np.clip((h - 0.28) / 0.05, 0, 1)
    w = np.where(s < 0.06, 1.0, w)                     # near-grey fur highlights / shadows too
    w = w * vis * (~protect)
    w = np.minimum(w, 1.0 - 0.5 * (ndimage.binary_dilation(cm, iterations=1) & ~cm))   # soft 1 px seam at the crown
    # hue: teal -> target; the purple side of the band goes to purple the long way round (never via teal)
    tgt = hue % 1.0
    purple = 0.74
    path_end = purple if abs(purple - tgt) < 0.5 and not (min(tgt, purple) < 0.47 < max(tgt, purple)) else (purple - 1.0 if tgt < purple else purple + 1.0)
    t = np.clip((h - 0.56) / 0.18, 0, 1)
    nh = tgt + (path_end - tgt) * t
    ns = np.clip(s * sk + sadd, 0, 1)
    ns = np.where(v < 0.97, np.maximum(ns, 0.16 * min(sk + sadd * 4, 1.0)), ns)   # grey nose / highlights get a soft tint
    nv = np.clip(v * vk, 0, 1)
    newc = hsv_to_rgb(np.stack([nh, ns, nv], -1))
    # inner ear purple: tint gently towards the new colour so it belongs to it
    out = rgb * (1 - w[..., None]) + newc * w[..., None]
    if ears:
        # owner (Snow, Shadow): the inside of the ears is the fur colour too, a little deeper
        ear = vis & (h >= 0.56) & (h < 0.95) & (~gm) & (~em) & (~cm)
        ear = ndimage.binary_opening(ear, iterations=1)
        ew = ndimage.gaussian_filter(ear.astype(float), 1.0) * (~gm) * (~em) * (~cm)
        fur_s = float(np.median(ns[w > 0.9])) if (w > 0.9).any() else 0.2
        earc = hsv_to_rgb(np.stack([np.full_like(h, tgt), np.clip(s * 0 + fur_s * 1.1, 0, 1), np.clip(v * vk * 0.92, 0, 1)], -1))
        out = out * (1 - ew[..., None]) + earc * ew[..., None]
    # clean outline: the light paper edge (outer 2 px) takes the colour just inside it (not on the crown)
    solid = a > 0.9
    inner = ndimage.binary_erosion(solid, iterations=4)
    ring = vis & ~inner & ~ndimage.binary_dilation(cm, iterations=2) & ~gm
    if inner.any() and ring.any():
        _, (iy, ix) = ndimage.distance_transform_edt(~inner, return_indices=True)
        near_c = out[iy, ix]
        light = (out.max(-1) > near_c.max(-1) + 0.04)[..., None]       # only where the edge is lighter
        out = np.where((ring[..., None] & light), near_c, out)
    Image.fromarray((np.concatenate([np.clip(out, 0, 1), a[..., None]], -1) * 255 + 0.5).astype(np.uint8)).save(dst)

if __name__ == '__main__':
    a = sys.argv
    paint(a[1], a[2], float(a[3]), float(a[4]), float(a[5]), float(a[6]) if len(a) > 6 else 0.0, None,
          len(a) > 7 and a[7] == 'ears')
