# Mock screen of the item pictures at game size, same placement rules as main.gd (docs/items_mock.png).
from PIL import Image, ImageDraw
D = 'game/art/world/'; W, H = 1600, 720; ppm = H / 12.5; gy = H * 0.75
img = Image.new('RGBA', (W, H), (33, 31, 61, 255)); d = ImageDraw.Draw(img)
d.rectangle([0, gy, W, H], fill=(107, 61, 51, 255)); d.rectangle([0, gy, W, gy + 6], fill=(191, 115, 82, 255))
def P(x, y): return (x * ppm, gy - y * ppm)
def put(n, x, y, w, h, src_frac=1.0):
    im = Image.open(D + n + '.png').convert('RGBA')
    if src_frac < 1.0: im = im.crop((0, 0, im.width, max(1, int(im.height * src_frac))))
    X, Y = P(x, y + h); img.alpha_composite(im.resize((max(1, int(w * ppm)), max(1, int(h * ppm)))), (int(X), int(Y)))
def hurdle(n, x, hh):
    im = Image.open(D + 'hurdle_' + n + '.png'); ww = hh * im.width / im.height
    put('hurdle_' + n, x + 0.15 - ww / 2, -0.05, ww, hh); d.rectangle([P(x, 0.5), P(x + 0.3, 0)], outline=(255, 255, 255, 90))
for i, (n, hh) in enumerate((('jelly', .55), ('crystal', .72), ('thorn', .75), ('egg', .72), ('black', .6))):
    hurdle(n, 1.0 + i * 1.6, hh)
put('hurdle_log', 9.0 - 0.25, -0.05, 1.5, 0.62)
# spring waiting (cap at ground level) and firing
im = Image.open(D + 'spring_down.png'); hd = 1.2 * im.height / im.width; bottom = 0.08 - hd
vis = 0.08 + 0.14; put('spring_down', 11.0, 0.08 - vis, 1.2, vis, vis / hd)
im2 = Image.open(D + 'spring_up.png'); hu = 1.2 * im2.height / im2.width; vis2 = bottom + hu + 0.14
put('spring_up', 13.0, bottom + hu - vis2, 1.2, vis2, vis2 / hu)
# bricks: stepping stone (2 m), floating platform (6 m), crumble
put('brick_stone', 15.0 - 0.1, 1.25 + 0.08 - 0.55, 2.2, 0.55)
put('crumble_cracked', 18.0 - 0.05, 1.25 + 0.05 - 0.5, 2.3, 0.5)
for i in range(5):
    put('coin_%d' % i, 15.5 + i * 0.7, 2.0, 0.3 * 0.9, 0.3 * 1.0)
img.convert('RGB').save('docs/items_mock.png'); print('ok')
