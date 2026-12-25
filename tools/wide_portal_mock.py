# Preview: the hole (snap) in a wide wall. NOW vs glass portal / visible wall edges ideas.
# Out: docs/wide_portal_mock.png (mock only, the game is not changed)
import json, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageOps

D = 'game/art/world/'; G = 'game/art/gappi/'
PW, PH = 1100, 520; ppm = 82.0; GY = PH - 0.9 * ppm          # ground line on screen
WALL_H, HOLE_H, WX, WW = 5.0, 1.4, 4.6, 3.0                  # 3 m wide wall from x=4.6


def T(n): return Image.open(D + n + '.png').convert('RGBA')


def P(x, y): return (x * ppm, GY - y * ppm)


def put(img, im, x, y, w, h, alpha=1.0):
    X, Y = P(x, y + h); r = im.resize((max(1, int(w * ppm)), max(1, int(h * ppm))), Image.LANCZOS)
    if alpha < 1.0: r.putalpha(r.getchannel('A').point(lambda v: int(v * alpha)))
    img.alpha_composite(r, (int(X), int(Y)))


def background():
    img = Image.new('RGBA', (PW, PH), (18, 15, 40, 255))
    sky = T('bg_sky'); s = PH / sky.height; img.alpha_composite(sky.resize((int(sky.width * s), PH)), (-80, 0))
    hl = T('bg_hills'); hh = PH * 0.5; hl = hl.resize((int(hl.width * hh / hl.height), int(hh)))
    img.alpha_composite(hl, (-100, int(GY - hh + PH * 0.08)))
    g = T('ground_mid_frost'); gh = 4.0; gw = gh * g.width / g.height; x = -1.0
    while x < PW / ppm:
        put(img, g, x, 0.53 - gh, gw, gh); x += gw
    return img


def gappi(img, x):
    meta = json.load(open(G + 'sprites.json')); m = meta['sprites']['run_4']; k = ppm / meta['art_ppm']
    g = Image.open(G + 'run_4.png').convert('RGBA'); g = g.resize((int(g.width * k), int(g.height * k)), Image.LANCZOS)
    ax, ay = P(x, meta['belly_y_m']); img.alpha_composite(g, (int(ax - m['anchor']['x'] * k), int(ay - m['anchor']['y'] * k)))


def tiled(tex, w, h, tw, th):
    # w x h metres of a picture tiled every tw x th metres (like tile_tex in main.gd)
    out = Image.new('RGBA', (int(w * ppm), int(h * ppm)))
    t = tex.resize((int(tw * ppm), int(th * ppm)), Image.LANCZOS); y = out.height
    while y > -t.height:
        x = 0
        while x < out.width:
            out.alpha_composite(t, (x, y - t.height)); x += t.width
        y -= t.height
    return out


def poly(img, pts, col):
    lay = Image.new('RGBA', img.size); ImageDraw.Draw(lay).polygon([P(*p) for p in pts], fill=col); img.alpha_composite(lay)


def tunnel_mask(x0, x1, y0, y1, rx):
    # rounded-end tube (as the game draws it): half ellipse at each end
    m = Image.new('L', (PW, PH)); d = ImageDraw.Draw(m)
    a, b = P(x0, y1), P(x0 + 2 * rx, y0); d.ellipse((a[0], a[1], b[0], b[1]), fill=255)
    a, b = P(x1 - 2 * rx, y1), P(x1, y0); d.ellipse((a[0], a[1], b[0], b[1]), fill=255)
    a, b = P(x0 + rx, y1), P(x1 - rx, y0); d.rectangle((a[0], a[1], b[0], b[1]), fill=255)
    return m


def wall(img, depth, edge_light=False):
    stone = T('wall_stone')
    if depth > 0:
        top = [(WX, WALL_H), (WX + WW, WALL_H), (WX + WW + depth, WALL_H + depth), (WX + depth, WALL_H + depth)]
        side = [(WX + WW, -0.1), (WX + WW + depth, -0.1 + depth), (WX + WW + depth, WALL_H + depth), (WX + WW, WALL_H)]
        poly(img, top, (78, 66, 92, 255)); poly(img, side, (34, 28, 44, 255))
        if edge_light:   # lighter top, soft light down the side face, so the depth reads
            poly(img, top, (112, 98, 132, 255)); poly(img, side, (48, 40, 62, 255))
            poly(img, [(WX + WW, WALL_H), (WX + WW + depth, WALL_H + depth), (WX + WW + depth, WALL_H + depth - 0.6), (WX + WW, WALL_H - 0.6)], (70, 60, 88, 255))
    put(img, tiled(stone, WW, WALL_H + 0.1, 0.5, 3.03), WX, -0.1, WW, WALL_H + 0.1)
    if edge_light:   # thin light lines on the wall's corners, so the width reads
        d = ImageDraw.Draw(img)
        lines = [((WX, -0.1), (WX, WALL_H)), ((WX, WALL_H), (WX + WW, WALL_H)), ((WX + WW, WALL_H), (WX + WW + depth, WALL_H + depth)),
                 ((WX + WW, -0.1), (WX + WW, WALL_H)), ((WX, WALL_H), (WX + depth, WALL_H + depth)),
                 ((WX + depth, WALL_H + depth), (WX + WW + depth, WALL_H + depth)), ((WX + WW + depth, WALL_H + depth), (WX + WW + depth, depth - 0.1))]
        for a, b in lines:
            d.line([P(*a), P(*b)], fill=(190, 225, 255, 200), width=2)


def rings(img, xl, xr, rw, alpha=1.0):
    r = T('hole_ring'); put(img, r, xl, 0.0, rw, HOLE_H, alpha); put(img, r, xr - rw, 0.0, rw, HOLE_H, alpha)


def panel_now():
    img = background(); gappi(img, 2.0); wall(img, 0.22)
    rw = min(HOLE_H * 0.6, WW * 0.3); x0, x1 = WX, WX + WW + 0.22
    tun = T('hole_tunnel').resize((int((x1 - x0) * ppm), int(HOLE_H * ppm)), Image.LANCZOS)
    lay = Image.new('RGBA', img.size); lay.alpha_composite(tun, tuple(int(v) for v in P(x0, HOLE_H)))
    img.paste(lay, (0, 0), Image.composite(lay.getchannel('A'), Image.new('L', img.size), tunnel_mask(x0, x1, 0, HOLE_H, rw / 2)))
    rings(img, x0, x1, rw)
    return img


def glass_tube(img, bg, x0, x1, depth):
    # the wall's front over the tunnel is clear glass: you see the galaxy tube inside and the scene behind
    rw = HOLE_H * 0.62; m = tunnel_mask(x0, x1, 0, HOLE_H, rw / 2)
    inside = bg.copy()
    tun = T('hole_tunnel').resize((int((x1 - x0) * ppm), int(HOLE_H * ppm)), Image.LANCZOS)
    tl = Image.new('RGBA', img.size); tl.alpha_composite(tun, tuple(int(v) for v in P(x0, HOLE_H)))
    tl.putalpha(tl.getchannel('A').point(lambda v: int(v * 0.55)))
    inside.alpha_composite(tl)
    inside.alpha_composite(Image.new('RGBA', img.size, (120, 80, 220, 70)))        # violet glass tint
    # tunnel floor + ceiling inside (cut stone you see through the glass)
    d = ImageDraw.Draw(inside)
    d.polygon([P(x0 + rw * 0.4, 0.0), P(x1 - rw * 0.4, 0.0), P(x1 - rw * 0.4 + depth, depth * 0.6), P(x0 + rw * 0.4 + depth, depth * 0.6)], fill=(60, 50, 90, 170))
    img.paste(inside, (0, 0), m)
    # glass shine: two soft diagonal streaks + a bright rim line on the top edge
    sh = Image.new('RGBA', img.size); sd = ImageDraw.Draw(sh)
    for k, wdt in ((0.25, 26), (0.55, 12)):
        cx = x0 + (x1 - x0) * k
        sd.polygon([P(cx, HOLE_H), P(cx + 0.35, HOLE_H), P(cx - 0.25, 0.0), P(cx - 0.6, 0.0)], fill=(255, 255, 255, 46 if wdt > 20 else 70))
    sh = sh.filter(ImageFilter.GaussianBlur(3))
    shm = Image.composite(sh.getchannel('A'), Image.new('L', img.size), m); sh.putalpha(shm); img.alpha_composite(sh)
    edge = m.filter(ImageFilter.FIND_EDGES).filter(ImageFilter.MaxFilter(3))
    glow = Image.new('RGBA', img.size, (200, 230, 255, 0)); glow.putalpha(edge.point(lambda v: 210 if v > 40 else 0)); img.alpha_composite(glow)
    return rw


def edge_portals(img, xl, xr, depth):
    # the ring sits ON the wall's left / right faces (where Gappi goes in and out), seen at a slant,
    # with a bright cut rim, so you see exactly where the hole meets the wall's edges
    r = T('hole_ring')
    for x, flip in ((xl, False), (xr, True)):
        w = 0.55
        ring = r.resize((int(w * ppm), int(HOLE_H * ppm)), Image.LANCZOS)
        # slant it like the side face (up-right by the wall depth)
        sk = Image.new('RGBA', (ring.width + int(depth * ppm), ring.height + int(depth * ppm)))
        for cx in range(ring.width):
            col = ring.crop((cx, 0, cx + 1, ring.height)); off = int(depth * ppm * cx / ring.width)
            sk.alpha_composite(col, (cx, int(depth * ppm) - off))
        X, Y = P(x - w * 0.5, HOLE_H + depth)
        img.alpha_composite(sk, (int(X), int(Y)))


def panel(glass, edges):
    bg = background(); img = bg.copy(); gappi(img, 2.0)
    depth = 0.55 if edges else 0.22
    wall(img, depth, edge_light=edges)
    x0, x1 = WX, WX + WW + (0.0 if edges else 0.22)
    if glass:
        glass_tube(img, bg, x0, x1, depth)
    else:
        rw = HOLE_H * 0.62; m = tunnel_mask(x0, x1, 0, HOLE_H, rw / 2)
        dark = Image.new('RGBA', img.size, (10, 6, 22, 255))
        tun = T('hole_tunnel').resize((int((x1 - x0) * ppm), int(HOLE_H * ppm)), Image.LANCZOS)
        dark.alpha_composite(tun, tuple(int(v) for v in P(x0, HOLE_H))); img.paste(dark, (0, 0), m)
    if edges:
        edge_portals(img, WX, WX + WW, depth)
    else:
        rings(img, x0, x1, HOLE_H * 0.62)
    return img


def label(img, text, sub):
    d = ImageDraw.Draw(img)
    try:
        f = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 26)
        fs = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 19)
    except OSError:
        f = fs = ImageFont.load_default()
    d.rectangle((0, 0, d.textlength(text, font=f) + 20, 38), fill=(0, 0, 0, 200)); d.text((10, 5), text, font=f, fill=(255, 220, 130))
    d.rectangle((0, 40, d.textlength(sub, font=fs) + 20, 68), fill=(0, 0, 0, 170)); d.text((10, 43), sub, font=fs, fill=(235, 235, 245))


rows = [
    (panel_now(), 'NOW', 'wide wall: flat front, tube + 2 rings, wall width hard to see'),
    (panel(True, False), 'A: GLASS PORTAL', 'front of the tube is glass: you see the portal inside the wall'),
    (panel(False, True), 'B: EDGES', 'thicker top + side, light corner lines, rings sit on the wall edges'),
    (panel(True, True), 'C: GLASS + EDGES', 'A and B together'),
]
out = Image.new('RGBA', (PW, PH * len(rows) + 6 * (len(rows) - 1)), (12, 12, 12, 255))
for i, (im, t, s) in enumerate(rows):
    label(im, t, s); out.alpha_composite(im, (0, i * (PH + 6)))
out.convert('RGB').save(os.environ.get('OUT', 'docs/wide_portal_mock.png')); print('ok')
