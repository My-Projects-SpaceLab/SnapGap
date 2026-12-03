# Google Play feature graphic (1024x500, characters standing on the frost ground) + 512 icon -> store/
# Run: python3 tools/make_play_art.py   (uses tools/make_covers.py helpers)
import sys
from PIL import Image, ImageFilter, ImageDraw, ImageEnhance
sys.path.insert(0,'/home/user/SnapGap/tools')
exec(open(__file__.replace('make_play_art.py','make_covers.py')).read().split('# ---- landscape')[0])   # reuse helpers (bg, put, glow, logo, sparkles)
R='/home/user/SnapGap/'
ground=Image.open(R+'game/art/world/ground_mid_frost.png').convert('RGBA')
def floor(c,y,h):
    # the game's frosty ground strip, repeated across, top at y
    k=h/ground.height; g=ground.resize((round(ground.width*k),round(h)),Image.LANCZOS)
    x=-40
    while x<c.width:
        c.alpha_composite(g,(x,y)); x+=g.width-2
W,H=1024,500
c=cover_bg(W,H)
glow(c,(700,330),330,170,(120,80,255),110); glow(c,(700,300),200,160,(90,230,255),60)
sparkles(c,14,5,(420,30,1000,300))
fy=410                                   # ground surface (characters stand here)
floor(c,fy-40,300)                       # frost top just under the feet, stone down to the bottom
put(c,gapster,215,545,fy+6); put(c,gaplord,230,885,fy+6)
put(c,gappi,300,712,fy+28,shadow=False)  # Gappi's swirl lies on the ground
put_logo(c,430,235,150)
c.convert('RGB').save(R+'store/play_feature_1024x500.png')
# app icon 512: the owner's icon, high-quality downscale
ic=Image.open(R+'art_source/ui/app_icon.webp').convert('RGB').resize((512,512),Image.LANCZOS).filter(ImageFilter.UnsharpMask(0.8,40,2))
ic.save(R+'store/play_icon_512.png')
print('ok')
