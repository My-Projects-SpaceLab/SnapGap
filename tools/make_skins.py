"""D89: Gappi skins. Makes a gold copy of every Gappi picture (game/art/gappi/*.png -> game/art/gappi/gold/).
Only the fur changes colour (light and shadow kept, so it still looks like soft fur); the galaxy belly,
eyes, crown gem and inner ears keep their colours. Run after tools/make_sprites.py:
    python3 tools/make_skins.py
"""
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cutout import components  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "..", "game", "art", "gappi")
SKINS = {"gold": (255, 208, 130), "pink": (255, 196, 214), "lilac": (214, 192, 255), "cream": (255, 238, 212), "peach": (255, 190, 150)}   # skin -> fur colour (D94)
SKIP = ("shield.png",)


def recolor(im, target, keep_bottom=0.0):
    """D95: change the FUR colour only (light and shadow kept). Fur = pale pixels (the old rule) plus
    all mint / cyan fur, outline and edge light (hue 135-215). Kept: the galaxy belly (biggest deep
    blue / violet blob, as an oval), the crystal crown (biggest saturated light-blue piece at the top),
    the eyes (coloured pixels next to the dark eye lines), pink ears / cheeks, mouth, and the ice
    under the feet (keep_bottom = that part of the picture's height)."""
    a=np.asarray(im.convert('RGBA')).astype(float)
    hsv=np.asarray(im.convert('RGB').convert('HSV')).astype(float)
    h=hsv[...,0]*360/255; s=hsv[...,1]/255; v=hsv[...,2]/255
    al=a[...,3]>20; H,W=al.shape; rows=np.arange(H)[:,None]
    gal=al&(h>205)&(h<290)&(s>0.35)&(v<0.92)
    lab,sz=components(gal); gm=np.zeros_like(al)
    if sz:
        k=max(sz,key=sz.get); ys,xs=np.nonzero(lab==k); cy,cx=ys.mean(),xs.mean()
        ry=max((ys.max()-ys.min())/2*0.98,1); rx=max((xs.max()-xs.min())/2*0.98,1)
        yy,xx=np.mgrid[0:H,0:W]; gm=(((yy-cy)/ry)**2+((xx-cx)/rx)**2)<1
    cm=np.zeros_like(al)
    if al.any():
        ys,_=np.nonzero(al); top,hh=ys.min(),ys.max()-ys.min()
        cand=al&(h>190)&(h<235)&(s>0.3)&(v>0.6)&((rows-top)<hh*0.35)
        lab,sz=components(cand)
        if sz:
            k=max(sz,key=sz.get)
            if sz[k]>12: cm=lab==k
        cm=np.asarray(Image.fromarray((cm*255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5)))>0
    ch=a[...,:3].max(2)-a[...,:3].min(2)
    old=(ch<70)&(a[...,:3].max(2)>60)          # the old fur rule (pale pixels)
    cyan=(h>=135)&(h<=215)&(v>0.28)             # mint / cyan fur, outline and edge light
    fur=al&(old|cyan)&~gm&~cm
    pink=(h>300)|(h<20)
    fur&=~(pink&(s>0.18))                       # inner ears / cheeks stay pink
    fur&=~(v<0.22)                              # eyes, mouth
    # eyes: the coloured iris sits right next to the dark pupil / eye line: saturated pixels there stay
    dark=(v<0.3)&al
    near=np.asarray(Image.fromarray((dark*255).astype(np.uint8)).filter(ImageFilter.MaxFilter(9)))>0
    lab2,sz2=components(dark); big=np.zeros_like(al)
    for kk,nn in sz2.items():
        if nn>=8: big|=lab2==kk
    nearb=np.asarray(Image.fromarray((big*255).astype(np.uint8)).filter(ImageFilter.MaxFilter(11)))>0
    eye=nearb&(s>0.35)&(h>180)&(h<260)&((rows-(np.nonzero(al)[0].min() if al.any() else 0))<H*0.6)
    fur&=~eye
    if keep_bottom>0: fur&=rows<H*(1-keep_bottom)
    lum=a[...,:3]@[0.3,0.59,0.11]; sel=lum[fur]; ref=np.percentile(sel,95) if sel.size else 255.
    n=np.clip(lum/ref,0,1.15)
    out=np.clip(np.array(target,float)*n[...,None]**0.9+np.clip(n-1,0,1)[...,None]*255,0,255)
    m=np.asarray(Image.fromarray((fur*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.6)))/255.0
    a[...,:3]=out*m[...,None]+a[...,:3]*(1-m[...,None])
    return Image.fromarray(a.astype(np.uint8))


def main():
    for skin, col in SKINS.items():
        out = os.path.join(SRC, skin)
        os.makedirs(out, exist_ok=True)
        n = 0
        for f in sorted(os.listdir(SRC)):
            if f.endswith(".png") and f not in SKIP and not f.startswith("_"):
                recolor(Image.open(os.path.join(SRC, f)), col).save(os.path.join(out, f))
                n += 1
        print(skin, n, "pictures")


if __name__ == "__main__":
    main()
