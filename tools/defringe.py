"""D139: the outer edge (a few px) takes the colour just inside it where the edge is lighter: no light line."""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage


def defringe(path, out, px=3):
    a = np.array(Image.open(path).convert('RGBA')).astype(float)
    solid = a[..., 3] > 230
    inner = ndimage.binary_erosion(solid, iterations=px)
    if not inner.any():
        Image.fromarray(a.astype(np.uint8)).save(out); return
    _, (iy, ix) = ndimage.distance_transform_edt(~inner, return_indices=True)
    near = a[iy, ix, :3]
    lum = lambda c: c[..., 0] * 0.3 + c[..., 1] * 0.59 + c[..., 2] * 0.11
    ring = (a[..., 3] > 0) & ~inner & (lum(a[..., :3]) > lum(near) + 6)
    a[..., :3] = np.where(ring[..., None], near, a[..., :3])
    Image.fromarray(a.astype(np.uint8)).save(out)


if __name__ == '__main__':
    defringe(sys.argv[1], sys.argv[2], int(sys.argv[3]) if len(sys.argv) > 3 else 3)
