"""Cut characters out of a sheet: coloured pixels -> mask, keep big blobs, fill holes, soft edge."""
import sys
from collections import deque
import numpy as np
from PIL import Image, ImageFilter

def components(mask):
    h, w = mask.shape
    lab = np.zeros((h, w), np.int32); n = 0; sizes = {}
    for y in range(h):
        row = mask[y]
        for x in np.nonzero(row & (lab[y] == 0))[0]:
            if lab[y, x]: continue
            n += 1; q = deque([(y, x)]); lab[y, x] = n; c = 0
            while q:
                cy, cx = q.popleft(); c += 1
                for dy, dx in ((1,0),(-1,0),(0,1),(0,-1)):
                    ny, nx = cy+dy, cx+dx
                    if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not lab[ny, nx]:
                        lab[ny, nx] = n; q.append((ny, nx))
            sizes[n] = c
    return lab, sizes

def fill_holes(mask):
    h, w = mask.shape
    outside = np.zeros_like(mask); q = deque()
    for x in range(w):
        for y in (0, h-1):
            if not mask[y, x] and not outside[y, x]: outside[y, x] = True; q.append((y, x))
    for y in range(h):
        for x in (0, w-1):
            if not mask[y, x] and not outside[y, x]: outside[y, x] = True; q.append((y, x))
    while q:
        cy, cx = q.popleft()
        for dy, dx in ((1,0),(-1,0),(0,1),(0,-1)):
            ny, nx = cy+dy, cx+dx
            if 0 <= ny < h and 0 <= nx < w and not mask[ny, nx] and not outside[ny, nx]:
                outside[ny, nx] = True; q.append((ny, nx))
    return ~outside

def cut(path, chroma=34, min_blob=1500, text_band=0.0):
    im = Image.open(path).convert("RGB")
    a = np.asarray(im).astype(int)
    mx, mn = a.max(2), a.min(2)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    # paper is warm grey (blue lowest); the character is cool (teal / blue / purple) or pink, or dark galaxy
    cool = ((b - r) > 6) | ((g - r) > 9)
    pink = ((r - g) > 22) & ((b - g) > 8)
    dark_cool = (mx < 120) & (b >= r)
    mask = cool | pink | dark_cool
    if text_band:
        mask[int(a.shape[0] * (1 - text_band)):] = False
    lab, sizes = components(mask)
    keep = np.isin(lab, [k for k, s in sizes.items() if s >= min_blob])
    keep = fill_holes(keep)
    alpha = Image.fromarray((keep * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.8))
    out = im.convert("RGBA"); out.putalpha(alpha)
    return out, keep

if __name__ == "__main__":
    out, keep = cut(sys.argv[1], text_band=float(sys.argv[3]) if len(sys.argv) > 3 else 0.0)
    out.save(sys.argv[2])
    bg = Image.new("RGBA", out.size, (40, 30, 70, 255)); bg.alpha_composite(out); bg.convert("RGB").save(sys.argv[2].replace(".png", "_check.png"))
