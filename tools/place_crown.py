# D148 owner: the new crystal crown (art_source/crown/crown_new.webp) on every Gappi frame of every
# Gappi skin (not Gapster). It covers the old small crown, at the old crown's place and size.
# Originals are copied once to archive/cleanup_d181/art_source/gappi_before_crown/ (run again = starts from those).
import os, glob, shutil, sys
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage
G = 'game/art/gappi'; BK = 'archive/cleanup_d181/art_source/gappi_before_crown'
SKINS = ['', 'gold', 'cream', 'lilac', 'peach', 'pink']
SKIP = {'shield', 'shield_clean', 'crush_1', 'crush_2', 'crush_3'}     # no crown to see there
FIXED = {'jump_top': (132, 142, 12, 22), 'headhit': (129, 142, 37, 56), 'bodyhit': (129, 142, 38, 56),
         'stuck': (63, 76, 25, 39)}                                        # boxes checked by eye
SCALE = float(os.environ.get('CROWN_SCALE', '1.08'))

def blue_mask(a):
    r, g, b, al = a[..., 0], a[..., 1], a[..., 2], a[..., 3]
    mx = a[..., :3].max(2); mn = a[..., :3].min(2); s = (mx - mn) / np.maximum(mx, 1e-6); d = np.maximum(mx - mn, 1e-6)
    h = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) / 6
    return (al > 0.5) & (s > 0.28) & (h > 0.55) & (h < 0.83) & (mx > 0.35)

def find_crown(a, name):
    blue = blue_mask(a)
    if name in FIXED:
        x0, x1, y0, y1 = FIXED[name]
        m = np.zeros_like(blue); m[y0:y1 + 1, x0:x1 + 1] = blue[y0:y1 + 1, x0:x1 + 1]
        return m
    lab, n = ndimage.label(ndimage.binary_dilation(blue))
    best = None
    for i in range(1, n + 1):
        ys, xs = np.nonzero(lab == i)
        if len(ys) < 6: continue
        bw = xs.max() - xs.min() + 1; bh = ys.max() - ys.min() + 1
        if max(bw, bh) > 24 or max(bw, bh) < 5: continue
        if (a[ys, xs][:, :3].max(1) > 0.8).sum() < 2: continue
        if len(ys) / (bw * bh) < 0.3: continue
        if best is None or ys.min() < best[0]: best = (ys.min(), i)
    return None if best is None else (lab == best[1]) & (a[..., 3] > 0.3)

crown = Image.open('art_source/crown/crown_cut.png').convert('RGBA')
if not os.path.isdir(BK):
    for sk in SKINS:
        os.makedirs(os.path.join(BK, sk), exist_ok=True)
        for f in glob.glob(os.path.join(G, sk, '*.png')):
            shutil.copy(f, os.path.join(BK, sk, os.path.basename(f)))
names = [os.path.basename(f)[:-4] for f in sorted(glob.glob(os.path.join(BK, '*.png')))]
boxes = {}
for nm in names:
    if nm in SKIP: continue
    a = np.asarray(Image.open(os.path.join(BK, nm + '.png')).convert('RGBA')).astype(float) / 255
    m = find_crown(a, nm)
    if m is None or m.sum() < 6:
        print('no crown:', nm); continue
    ys, xs = np.nonzero(m)
    boxes[nm] = (xs.min(), xs.max(), ys.min(), ys.max())
for sk in SKINS:
    for nm, (x0, x1, y0, y1) in boxes.items():
        src = os.path.join(BK, sk, nm + '.png')
        if not os.path.exists(src): continue
        im = Image.open(src).convert('RGBA')
        bw, bh = x1 - x0 + 1, y1 - y0 + 1
        w = int(round(max(bw, bh * crown.width / crown.height) * SCALE))
        h = int(round(w * crown.height / crown.width))
        c = crown.resize((w * 4, h * 4), Image.LANCZOS).resize((w, h), Image.LANCZOS)
        c = c.filter(ImageFilter.UnsharpMask(radius=0.6, percent=60, threshold=1))
        cx = (x0 + x1) / 2.0; by = y1 + 1                   # bottom-centre on the old crown's base
        px = int(round(cx - w / 2.0)); py = int(round(by - h + h * 0.02))
        layer = Image.new('RGBA', im.size, (0, 0, 0, 0)); layer.paste(c, (px, py), c)
        Image.alpha_composite(im, layer).save(os.path.join(G, sk, nm + '.png'))
print(len(boxes), 'frames x', len(SKINS), 'skins')
