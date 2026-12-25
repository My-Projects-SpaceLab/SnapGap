# Mock of a full game screen with the new art (same sizes / rules as main.gd): docs/scene_mock.png
import json, os
import numpy as np
from PIL import ImageFilter, ImageEnhance
SUGGEST = os.environ.get('SUGGEST') == '1'
from PIL import Image, ImageOps
W, H = 1280, 720; VIEW_H = 9.5; ppm = H / VIEW_H; gy = H - 3.0 * ppm
D = 'game/art/world/'; G = 'game/art/gappi/'
img = Image.new('RGBA', (W, H), (18, 15, 40, 255))
LAND = os.environ.get('LAND', 'frost')
def _T(n): return Image.open(D + n + ('_' + LAND if n.startswith('ground_') else '') + '.png').convert('RGBA')
def warm(im):
    a = np.asarray(im.convert('RGBA')).astype(float); rgb = a[..., :3]
    lum = rgb.mean(2, keepdims=True)
    tone = np.array([1.25, 0.82, 0.5])                    # teal stone -> warm sand stone
    out = np.clip(lum * tone * 1.15 + (rgb - lum) * 0.15, 0, 255)
    return Image.fromarray(np.dstack([out, a[..., 3]]).astype(np.uint8))
def back(im):
    rgb = ImageEnhance.Brightness(ImageEnhance.Color(im.convert('RGB')).enhance(0.55)).enhance(0.6).convert('RGBA')
    rgb.putalpha(im.getchannel('A')); return rgb
def T(n):
    im = _T(n)
    if SUGGEST and (n.startswith('bg_') ): im = back(im)
    if SUGGEST and n.startswith('wall_'): im = warm(im)
    return im
def P(x, y): return (x * ppm, gy - y * ppm)
def put(im, x, y, w, h):
    X, Y = P(x, y + h); img.alpha_composite(im.resize((max(1, int(w * ppm)), max(1, int(h * ppm)))), (int(X), int(Y)))
def layer(n, y_top, h, off=0):
    t = T(n); w = int(h * t.width / t.height); t = t.resize((w, int(h))); x = -off; i = 0
    while x < W:
        img.alpha_composite(t if i % 2 == 0 else ImageOps.mirror(t), (int(x), int(y_top))); x += w; i += 1
layer('bg_sky', 0, H)
st = T('fx_star'); st = st.resize((int(st.width * .45), int(st.height * .45))); img.alpha_composite(st, (850, 40))
for i, (k, x, y) in enumerate((('bg_island_0', 120, 170), ('bg_island_1', 620, 200), ('bg_island_3', 980, 150))):
    t = T(k); sc = 0.55 if k == 'bg_island_0' else 0.75; img.alpha_composite(t.resize((int(t.width * sc), int(t.height * sc))), (x, y))
hh = H * 0.42; layer('bg_hills', gy - hh + H * 0.06, hh)
# ground: segment 0..9 m (caps right), gap 9..12, segment 12..22 (cap left)
GH, TOP = 4.0, 0.53
def ground(x0, x1, cl, cr):
    er, el = T('ground_end_right'), T('ground_end_left')
    crw = GH * er.width / er.height * 0.3 if cr else 0; clw = GH * el.width / el.height * 0.4 if cl else 0
    m0, m1 = x0 + max(clw - 0.45, 0), x1 - max(crw - 0.45, 0)
    t = T('ground_mid'); tw = GH * t.width / t.height; xx = (m0 // tw) * tw
    while xx < m1:
        a0, a1 = max(xx, m0), min(xx + tw, m1)
        src = t.crop((int(t.width * (a0 - xx) / tw), 0, max(int(t.width * (a0 - xx) / tw) + 1, int(t.width * (a1 - xx) / tw)), t.height))
        put(src, a0, TOP - GH, a1 - a0, GH); xx += tw
    if cr:
        fw = GH * er.width / er.height; put(er.crop((int(er.width * (1 - crw / fw)), 0, er.width, er.height)), x1 - crw, TOP - GH, crw, GH)
    if cl:
        fw = GH * el.width / el.height; put(el.crop((0, 0, int(el.width * clw / fw), el.height)), x0, TOP - GH, clw, GH)
ground(-2, 9, False, True); ground(12, 26, True, False)
# a wall with a hole, a hurdle, coins, Gappi
ws = T('wall_stone'); put(ws, 15.0, -0.15, 0.5, 3.03); put(ws, 15.0, 2.88, 0.5, 3.03)
from PIL import ImageDraw
d = ImageDraw.Draw(img)
d.polygon([P(15.5, -0.15), P(15.72, 0.07), P(15.72, 6.13), P(15.5, 5.91)], fill=(32, 28, 40, 255))
X0, Y0 = P(15.0, 1.4); X1, Y1 = P(15.72, 0)
ImageDraw.Draw(img).ellipse((int(X0), int(Y0), int(X1), int(Y1)), fill=(8, 5, 18, 255)); put(T('hole_ring'), 14.94, -0.08, 0.84, 1.56)
gm = T('ground_mid'); mpp = GH / gm.height; tw = GH * gm.width / gm.height
for ya, yb, al in ((0.1, 0.07, .3), (0.07, 0.04, .55), (0.04, 0.01, .8), (0.01, -0.35, 1.0)):
    xa, xb = 14.9, 15.82; xx = (xa // tw) * tw
    piece = gm.crop((int(gm.width * (xa - xx) / tw), int((TOP - ya) / mpp), int(gm.width * (xb - xx) / tw), int((TOP - yb) / mpp)))
    a = piece.getchannel('A').point(lambda v: int(v * al)); piece.putalpha(a); put(piece, xa, yb, xb - xa, ya - yb)
hc = T('hurdle_crystal'); put(hc, 6.0, -0.05, 0.95 * hc.width / hc.height, 0.95)
for i in range(4):
    put(T('coin_%d' % i), 18 + i * 0.7, 0.35, 0.36 * T('coin_%d' % i).width / T('coin_%d' % i).height, 0.36)
put(T('brick_stone'), 9.6, 1.25 - 0.55 + 0.08, 2.2, 0.55)
meta = json.load(open(G + 'sprites.json')); m = meta['sprites']['run_4']; k = ppm / meta['art_ppm']
g = Image.open(G + os.environ.get('SKIN', '') + 'run_4.png').convert('RGBA'); g = g.resize((int(g.width * k), int(g.height * k)))
ax, ay = P(2.22, meta['belly_y_m']); gx, gy2 = int(ax - m['anchor']['x'] * k), int(ay - m['anchor']['y'] * k)
if SUGGEST:
    al = g.getchannel('A').point(lambda v: 255 if v > 128 else 0).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(1.5))
    glow = Image.new('RGBA', g.size, (255, 240, 190, 0)); glow.putalpha(al); img.alpha_composite(glow, (gx, gy2))
img.alpha_composite(g, (gx, gy2))
img.convert('RGB').save(os.environ.get('OUT', 'docs/scene_mock.png')); print('ok')
