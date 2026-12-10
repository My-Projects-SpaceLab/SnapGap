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

def paint(src, dst, hue, sk, vk, sadd=0.0, ref=None, ears=False, match=None):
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
            comp = lab == (i + 1)
            if sz[i] == sz.max() or sz[i] > 0.25 * sz.max():
                keep |= comp                 # the belly (and a big blown stream)
            elif sz[i] > 0.05 * sz.max():
                # an extra shape is galaxy if it is a dark stream into the open air, or strongly coloured
                # (a belly galaxy, s > 0.5); a greyish ear shadow (s ~0.4, surrounded by fur) is not
                ring = ndimage.binary_dilation(comp, iterations=3) & ~comp
                open_bg = (~vis)[ring].mean() if ring.any() else 0.0
                if (mv[i] < 0.72 and open_bg > 0.25) or float(s[comp].mean()) > 0.5:
                    keep |= comp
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
            bh, bw = ys.max() - ys.min() + 1, xs.max() - xs.min() + 1
            if max(bh, bw) / max(min(bh, bw), 1) > 1.7 or sz[i] / float(bh * bw) < 0.45:
                continue                     # D139: an eye is round; a long dark patch (ear shadow) is not
            if v[lab == i + 1].min() > 0.24:
                continue                     # D139: an eye has a really dark pupil
            cy, cx = ys.mean(), xs.mean()
            ry = (ys.max() - ys.min()) * 0.5 * 1.45 + 3
            rx = (xs.max() - xs.min()) * 0.5 * 1.35 + 3
            em |= ((yy - cy) / ry) ** 2 + ((xx - cx) / rx) ** 2 <= 1.0
    em = em & ~((h > 0.38) & (h < 0.56) & (s > 0.06))     # teal fur (and the nose) inside the circle is still fur
    protect = cm | gm | em
    if os.environ.get('PFS_DEBUG'):
        for nm_, mk_ in (('cm', cm), ('gm', gm), ('em', em)):
            Image.fromarray((mk_ * 255).astype(np.uint8)).save(os.environ['PFS_DEBUG'] + '_' + nm_ + '.png')
    # fur weight: 1 in the teal band, fading out towards purple (0.56 .. 0.66)
    w = np.clip((0.76 - h) / 0.04, 0, 1) * np.clip((h - 0.28) / 0.05, 0, 1)
    w = np.where(s < 0.06, 1.0, w)                     # near-grey fur highlights / shadows too
    w = w * vis * (~protect)
    # D139: pink paw pads, nose and blush keep their own pink on every skin
    pinkish = ((h < 0.06) | (h > 0.88)) & (s > 0.14) & (rgb[..., 0] > rgb[..., 1] + 0.06)
    w = w * (1.0 - ndimage.gaussian_filter(pinkish.astype(float), 0.8))
    # D138: dark grey / black lines (swirl eyes, mouth, outlines) are never recoloured: they stay crisp
    w = w * np.where(s < 0.16, np.clip((v - 0.38) / 0.17, 0, 1), 1.0)   # only real grey/black lines; dark teal fur shadow still changes
    # D138: near the crown only clear teal fur changes; pale / white / pink crystal bits keep their colour
    if cm.any():
        cy1 = np.where(cm)[0].max() + 3
        zk = H / 720.0
        zone = (yy <= cy1) & ndimage.binary_dilation(cm, iterations=max(3, int(25 * zk)))
        tealfur = (h > 0.42) & (h < 0.545) & (s > 0.09)
        w = np.where(zone & ~tealfur, 0.0, w)
        # small coloured islands up there (inside crystals) keep the crystal's own colour
        isl = (w > 0.05) & zone
        li, ni = ndimage.label(isl)
        if ni:
            si_ = ndimage.sum(isl, li, range(1, ni + 1))
            w = np.where(np.isin(li, [i + 1 for i in range(ni) if si_[i] < max(6, 200 * zk * zk)]), 0.0, w)
    # tiny spots (< 80 px) that the crown almost surrounds are crown: they keep their colour
    ch = w > 0.2
    labc, nc = ndimage.label(ch)
    if nc:
        szc = ndimage.sum(ch, labc, range(1, nc + 1))
        near_c = ndimage.binary_dilation(cm, iterations=4)
        for i in np.nonzero(szc < 80)[0]:
            comp = labc == (i + 1)
            ring = ndimage.binary_dilation(comp, iterations=2) & ~comp & vis
            if ring.any() and (cm[ring].mean() > 0.5 or near_c[comp].mean() > 0.9):
                w = np.where(comp, 0.0, w)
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
    if match is not None:
        # D138 owner: same colour depth, light and shadow as the home picture (match = its fur values):
        # every fur pixel keeps its rank, its colour comes from the same rank in the home picture
        # the pink blush and near-white light on the fur keep their own colour (no blotches)
        w = w * np.clip((rgb[..., 1] - rgb[..., 0] - 0.05) / 0.08, 0, 1)
        fur = (w > 0.9)
        if fur.sum() > 50:
            mh, ms, mv = match
            def qmap(x, ref_vals):
                src_sorted = np.sort(x[fur])
                ranks = np.searchsorted(src_sorted, x) / max(len(src_sorted) - 1, 1)
                return np.interp(np.clip(ranks, 0, 1), np.linspace(0, 1, len(ref_vals)), ref_vals)
            nh = h + (np.median(mh) - np.median(h[fur]))
            ns = qmap(s, np.sort(ms))
            nv = qmap(v, np.sort(mv))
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

def fur_values(path):
    """hue, saturation, value of the fur in a picture (the reference for match)"""
    im = np.array(Image.open(path).convert('RGBA')).astype(float) / 255
    hsv = rgb_to_hsv(im[..., :3]); h, s, v = hsv[..., 0], hsv[..., 1], hsv[..., 2]
    f = (im[..., 3] > 0.9) & (h > 0.42) & (h < 0.54) & (s > 0.12)
    return h[f], s[f], v[f]


if __name__ == '__main__':
    a = sys.argv
    paint(a[1], a[2], float(a[3]), float(a[4]), float(a[5]), float(a[6]) if len(a) > 6 else 0.0, None,
          len(a) > 7 and a[7] == 'ears')
