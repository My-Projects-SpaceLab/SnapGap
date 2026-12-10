# D148 owner: the sea without the flat "other side" water band at its top (soft edge instead), without
# the broken right end, and mirrored so the tiles join with no seam. art/world/sea.png is kept.
import numpy as np
from PIL import Image
im = Image.open('game/art/world/sea.png').convert('RGBA')
a = np.asarray(im).astype(float)
TOP = 30                      # rows above the first wave crests (the far water)
X1 = 1860                     # the picture is broken after this column
a = a[TOP:, :X1].copy()
fade = np.clip(np.arange(a.shape[0]) / 12.0, 0, 1)        # soft top edge over 12 rows
a[..., 3] *= fade[:, None]
b = np.concatenate([a, a[:, ::-1]], axis=1)              # mirrored twin: joins exactly at both ends
Image.fromarray(b.astype(np.uint8), 'RGBA').save('game/art/world/sea_clean.png')
print(b.shape)
