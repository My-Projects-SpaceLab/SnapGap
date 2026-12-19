"""D161: 2K / 4K versions of the runner frames with Real-ESRGAN (open source AI upscaler, BSD licence).

Needs (not part of the game): torch + spandrel in a Python venv, and a model file:
  RealESRGAN_x4plus_anime_6B.pth  (github.com/xinntao/Real-ESRGAN releases v0.2.2.4) - best for drawn art
Colour: the model. Edge: pulled in 1 px after (no pale rim). See-through edge (alpha): the model too (run on the alpha as a grey picture), so edges stay sharp.
The see-through pixels get the colour of the nearest body pixel first, so no dark or white rim grows at the edge.

Use:  <venv>/bin/python tools/hd_upscale.py MODEL.pth IN_DIR OUT_DIR [scale 2|4]
Writes the same file names; sprites.json (if any) is copied with art_ppm and every size and anchor times the scale.
"""
import json
import os
import sys

import numpy as np
import torch
from PIL import Image, ImageFilter
from scipy import ndimage
from spandrel import ModelLoader

torch.set_num_threads(os.cpu_count() or 4)


def run(model, rgb):
    t = torch.from_numpy(rgb.astype(np.float32) / 255.0).permute(2, 0, 1)[None]
    with torch.no_grad():
        o = model(t)
    return (o[0].permute(1, 2, 0).clamp(0, 1).numpy() * 255.0 + 0.5).astype(np.uint8)


def upscale(model, im, scale):
    a = np.asarray(im.convert("RGBA"))
    alpha = a[..., 3]
    solid = alpha > 200
    rgb = a[..., :3].copy()
    if solid.any() and not solid.all():
        _, (iy, ix) = ndimage.distance_transform_edt(~solid, return_indices=True)
        rgb = np.where(solid[..., None], rgb, rgb[iy, ix])
    pad = 8   # room so the model sees no hard border
    rgbp = np.pad(rgb, ((pad, pad), (pad, pad), (0, 0)), mode="edge")
    alp = np.pad(alpha, pad)
    big = run(model, rgbp)
    bigA = run(model, np.dstack([alp] * 3))[..., 0]
    k = model.scale
    big = big[pad * k: -pad * k, pad * k: -pad * k]
    bigA = bigA[pad * k: -pad * k, pad * k: -pad * k]
    out = Image.fromarray(np.dstack([big, bigA]), "RGBA")
    if scale != k:
        out = out.resize((im.width * scale, im.height * scale), Image.LANCZOS)
    return trim(out)


def trim(out):
    """the model leaves a thin pale rim on the see-through edge: pull the edge in by 1 px (checked at 3x zoom)"""
    out.putalpha(out.getchannel("A").filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.6)))
    return out


def main():
    mp, src, dst = sys.argv[1], sys.argv[2], sys.argv[3]
    scale = int(sys.argv[4]) if len(sys.argv) > 4 else 2
    model = ModelLoader().load_from_file(mp).model.eval()
    os.makedirs(dst, exist_ok=True)
    done = {}      # the same picture is used by several frames: upscale it once
    for f in sorted(os.listdir(src)):
        if f.endswith(".png"):
            raw = open(os.path.join(src, f), "rb").read()
            if raw not in done:
                done[raw] = upscale(model, Image.open(os.path.join(src, f)), scale)
            done[raw].save(os.path.join(dst, f))
            print(f, flush=True)
    jp = os.path.join(src, "sprites.json")
    if os.path.exists(jp):
        m = json.load(open(jp))
        m["art_ppm"] = float(m["art_ppm"]) * scale
        for s in m["sprites"].values():
            s["w"] *= scale
            s["h"] *= scale
            s["anchor"]["x"] = round(s["anchor"]["x"] * scale, 1)
            s["anchor"]["y"] = round(s["anchor"]["y"] * scale, 1)
        json.dump(m, open(os.path.join(dst, "sprites.json"), "w"), indent=1)


if __name__ == "__main__":
    main()
