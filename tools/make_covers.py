"""Store cover images (CrazyGames: 1920x1080, 800x1200, 800x800) from the game art -> store/.
Run: python3 tools/make_covers.py"""
import sys
from PIL import Image, ImageFilter, ImageDraw, ImageEnhance
import numpy as np
sys.path.insert(0,'/home/user/SnapGap/tools')
from make_forms import components
R='/home/user/SnapGap/'
# Gappi: keep only the main piece (bunny + swirl), drop the loose stars
g=Image.open(R+'art_source/ui/gappi_jump_cut.png'); ga=np.asarray(g).copy()
lab,sz=components(ga[...,3]>20); k=max(sz,key=sz.get)
keep=np.asarray(Image.fromarray(((lab==k)*255).astype(np.uint8)).filter(ImageFilter.MaxFilter(9)))>0
ga[...,3]=np.where(keep,ga[...,3],0); gappi=Image.fromarray(ga); gappi=gappi.crop(gappi.getbbox())
gapster=Image.open(R+'game/art/forms/gapster_stand.png').convert('RGBA')
gaplord=Image.open(R+'game/art/forms/gaplord_stand.png').convert('RGBA')
logo=Image.open(R+'game/art/ui/logo.png').convert('RGBA'); logo=logo.crop(logo.getbbox())
bg0=Image.open(R+'art_source/ui/bg_home.webp').convert('RGB')

def cover_bg(W,H):
    s=max(W/bg0.width,H/bg0.height); b=bg0.resize((round(bg0.width*s),round(bg0.height*s)),Image.LANCZOS)
    x=(b.width-W)//2; y=(b.height-H)//2; b=b.crop((x,y,x+W,y+H))
    b=b.filter(ImageFilter.GaussianBlur(1.2*s))                     # soft: the characters pop
    b=ImageEnhance.Brightness(b).enhance(0.78)
    v=Image.new('L',(W,H),0); d=ImageDraw.Draw(v); d.ellipse((-W*0.25,-H*0.2,W*1.25,H*1.25),fill=255)
    v=v.filter(ImageFilter.GaussianBlur(min(W,H)*0.15))
    dark=Image.new('RGB',(W,H),(8,6,24)); return Image.composite(b,dark,v).convert('RGBA')

def glow(canvas,c,rx,ry,col,a):
    l=Image.new('RGBA',canvas.size,(0,0,0,0)); d=ImageDraw.Draw(l)
    d.ellipse((c[0]-rx,c[1]-ry,c[0]+rx,c[1]+ry),fill=col+(a,)); l=l.filter(ImageFilter.GaussianBlur(rx*0.45))
    canvas.alpha_composite(l)

def put(canvas,im,h,cx,bottom,shadow=True):
    k=h/im.height; im=im.resize((round(im.width*k),round(h)),Image.LANCZOS)
    im=im.filter(ImageFilter.UnsharpMask(1.2,60,2))
    if shadow:
        sh=Image.new('RGBA',canvas.size,(0,0,0,0)); d=ImageDraw.Draw(sh)
        d.ellipse((cx-im.width*0.35,bottom-h*0.04,cx+im.width*0.35,bottom+h*0.03),fill=(0,0,10,150))
        canvas.alpha_composite(sh.filter(ImageFilter.GaussianBlur(h*0.03)))
    canvas.alpha_composite(im,(round(cx-im.width/2),round(bottom-im.height)))

def sparkles(canvas,n,seed,area):
    rng=np.random.default_rng(seed); d=ImageDraw.Draw(canvas)
    for _ in range(n):
        x=rng.uniform(area[0],area[2]); y=rng.uniform(area[1],area[3]); s=rng.uniform(5,14); a=int(rng.uniform(140,240))
        l=Image.new('RGBA',canvas.size,(0,0,0,0)); dd=ImageDraw.Draw(l)
        dd.polygon([(x,y-s*2),(x+s*0.35,y-s*0.35),(x+s*2,y),(x+s*0.35,y+s*0.35),(x,y+s*2),(x-s*0.35,y+s*0.35),(x-s*2,y),(x-s*0.35,y-s*0.35)],fill=(220,235,255,a))
        canvas.alpha_composite(l.filter(ImageFilter.GaussianBlur(0.6)))

def put_logo(canvas,w,cx,top):
    k=w/logo.width; L=logo.resize((round(w),round(logo.height*k)),Image.LANCZOS).filter(ImageFilter.UnsharpMask(1,50,2))
    sh=Image.new('RGBA',canvas.size,(0,0,0,0)); m=L.split()[3]
    blk=Image.new('RGBA',L.size,(5,0,25,200)); blk.putalpha(m.point(lambda p:p*0.8))
    sh.alpha_composite(blk,(round(cx-L.width/2),round(top+8))); canvas.alpha_composite(sh.filter(ImageFilter.GaussianBlur(10)))
    canvas.alpha_composite(L,(round(cx-L.width/2),round(top)))

# ---- landscape 1920x1080 ----
c=cover_bg(1920,1080)
glow(c,(960,700),620,330,(120,80,255),110); glow(c,(960,640),330,300,(90,230,255),70)
sparkles(c,26,1,(120,120,1800,900))
put(c,gapster,520,470,930); put(c,gaplord,560,1450,930)
put(c,gappi,760,960,1060,shadow=False)
put_logo(c,760,960,40)
c.convert('RGB').save(R+'store/cover_landscape_1920x1080.png')
# ---- portrait 800x1200 ----
c=cover_bg(800,1200)
glow(c,(400,800),380,330,(120,80,255),120); glow(c,(400,760),260,260,(90,230,255),70)
sparkles(c,16,2,(40,260,760,1000))
put(c,gapster,400,165,930); put(c,gaplord,430,640,930)
put(c,gappi,740,400,1185,shadow=False)
put_logo(c,660,400,60)
c.convert('RGB').save(R+'store/cover_portrait_800x1200.png')
# ---- square 800x800 ----
c=cover_bg(800,800)
glow(c,(400,560),340,220,(120,80,255),120); glow(c,(400,520),210,210,(90,230,255),70)
sparkles(c,12,3,(30,200,770,700))
put(c,gapster,300,135,640); put(c,gaplord,320,668,640)
put(c,gappi,560,400,795,shadow=False)
put_logo(c,500,400,24)
c.convert('RGB').save(R+'store/cover_square_800x800.png')
print('ok')
