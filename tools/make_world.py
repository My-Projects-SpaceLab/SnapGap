"""Build the wall and hole pictures from the owner's sheets (art_source/) into game/art/world/.

walls: stone (normal / wide / drop-landed), wood, lava (red wall), glass, falling rock.
holes: the galaxy ring (open), the swirl (opening), the tunnel middle (wide walls).
Each picture is cut from its light-grey background (tools/cut_objects.py); the rings are also
separated from the stone around them by colour (purple / black ring, teal stone).
Run:  python3 tools/make_world.py
"""
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from cut_objects import objects  # noqa: E402
from cutout import components, fill_holes  # noqa: E402

SRC = os.path.join(HERE, "..", "art_source")
OUT = os.path.join(HERE, "..", "game", "art", "world")


PX_PER_M = 120.0
DRAWN_H_M = {        # how tall each picture is drawn in the game (metres)
    "wall_stone": 3.03, "wall_wood": 0.74, "wall_lava": 1.06, "wall_drop": 3.2,
    "hole_ring": 1.6, "hole_swirl": 1.2, "hole_tunnel": 1.4, "coin_*": 0.4, "power_*": 0.9,
    "hurdle_*": 1.0, "spring_up": 1.7, "spring_down": 1.0,
}


def sharpen(im):
    """D84: crisper edges and detail after shrinking (colour only; the alpha edge stays soft)"""
    rgb = im.convert("RGB").filter(ImageFilter.UnsharpMask(radius=1.2, percent=90, threshold=2))
    out = rgb.convert("RGBA")
    out.putalpha(im.getchannel("A"))
    return out


def ring_only(img, keep_dark=True):
    """keep the purple / blue glow and the black inside, drop the teal stone around it"""
    a = np.array(img).astype(int)
    r, g, b, al = a[..., 0], a[..., 1], a[..., 2], a[..., 3]
    purple = (r > g + 12) & (b > g + 12)
    glow = (b > g + 25) & (b > 150)
    dark = (a[..., :3].max(2) < 55) if keep_dark else np.zeros_like(r, bool)
    m = (purple | glow | dark) & (al > 100)
    lab, sizes = components(m)
    if not sizes:
        return img
    k = max(sizes, key=sizes.get)
    m = fill_holes(lab == k)
    alpha = Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2))
    out = img.copy(); out.putalpha(alpha)
    ys, xs = np.nonzero(m)
    return out.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))


def main():
    os.makedirs(OUT, exist_ok=True)
    col = objects(os.path.join(SRC, "wall_stone_column.webp"))[0][1]
    col.save(os.path.join(OUT, "wall_stone.png"))
    ws = objects(os.path.join(SRC, "walls_sheet.webp"))
    for name, i in (("wall_glass", 2), ("wall_drop", 3)):
        ws[i][1].save(os.path.join(OUT, name + ".png"))
    # wood and lava are tiled: keep only their clean middle (no roots / ragged edges)
    wood = ws[0][1]
    wood.crop((int(wood.width * 0.06), int(wood.height * 0.25), int(wood.width * 0.94), int(wood.height * 0.78))).save(os.path.join(OUT, "wall_wood.png"))
    lava = ws[1][1]
    lava.crop((int(lava.width * 0.14), int(lava.height * 0.12), int(lava.width * 0.86), int(lava.height * 0.88))).save(os.path.join(OUT, "wall_lava.png"))
    hs = objects(os.path.join(SRC, "holes_sheet.webp"))
    ring_only(hs[6][1]).save(os.path.join(OUT, "hole_ring.png"))        # frame 15: open
    ring_only(hs[4][1], keep_dark=False).save(os.path.join(OUT, "hole_swirl.png"))   # frame 13: the swirl
    ring_only(hs[1][1]).save(os.path.join(OUT, "hole_tunnel.png"))     # frame 10: tunnel middle
    # D81: items (owner's sheets; object numbers from cut_objects order, checked by eye)
    def obj(sheet, i, min_size=1500):
        return objects(os.path.join(SRC, sheet), min_size=min_size)[i][1]
    coins = objects(os.path.join(SRC, "coins_sheet.webp"), min_size=1500)
    for i in range(8):                                      # the 9th (a big ring) is not a coin
        coins[i][1].save(os.path.join(OUT, f"coin_{i}.png"))
    a = objects(os.path.join(SRC, "items_sheet_a.webp"), min_size=1500)
    b = objects(os.path.join(SRC, "items_sheet_b.webp"), min_size=1500)
    c = objects(os.path.join(SRC, "items_sheet_c.webp"), min_size=1500)
    for name, im in (("hurdle_thorn", a[0][1]), ("hurdle_egg", a[2][1]), ("hurdle_log", b[1][1]),
                     ("hurdle_crystal", c[10][1]), ("hurdle_jelly", c[11][1]), ("hurdle_black", c[12][1]),
                     ("power_magnet", a[9][1]), ("power_double", a[8][1]),
                     ("power_shield", c[1][1]), ("power_auto", c[2][1])):
        im.save(os.path.join(OUT, name + ".png"))
    sp = objects(os.path.join(SRC, "spring_sheet.png"), min_size=1500)
    sp[0][1].save(os.path.join(OUT, "spring_up.png"))
    sp[1][1].save(os.path.join(OUT, "spring_down.png"))
    pl = objects(os.path.join(SRC, "platforms_sheet.webp"), min_size=1500)
    pl[2][1].save(os.path.join(OUT, "brick_float.png"))     # long floating platform
    pl[1][1].save(os.path.join(OUT, "brick_stone.png"))     # stepping stone (short bricks)
    pl[0][1].save(os.path.join(OUT, "brick_sea.png"))
    br = objects(os.path.join(SRC, "bridges_sheet.webp"), min_size=1500)
    br[0][1].save(os.path.join(OUT, "brick_bridge.png"))    # stone bridge with grass
    br[3][1].save(os.path.join(OUT, "crumble_cracked.png"))
    br[2][1].save(os.path.join(OUT, "crumble_breaking.png"))

    # D83: shrink every picture that is drawn at a fixed size to ~2x its size on a 720p screen
    # (120 px per metre) with a good filter: much sharper than the game shrinking it 5-10x on the fly.
    # Pictures that are stretched (platforms, crumbles, glass) keep their full size.
    for f in sorted(os.listdir(OUT)):
        n = f[:-4]
        h_m = DRAWN_H_M.get(n)
        if h_m is None:
            for k, hv in DRAWN_H_M.items():
                if k.endswith("*") and n.startswith(k[:-1]):
                    h_m = hv
        if h_m is None:
            continue
        im = Image.open(os.path.join(OUT, f))
        th = max(8, round(h_m * PX_PER_M))
        if im.height > th:
            im = im.resize((max(1, round(im.width * th / im.height)), th), Image.LANCZOS)
        sharpen(im).save(os.path.join(OUT, f))

    for f in sorted(os.listdir(OUT)):
        im = Image.open(os.path.join(OUT, f)); print(f, im.size)


if __name__ == "__main__":
    main()
