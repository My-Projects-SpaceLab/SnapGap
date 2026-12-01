# Mock screen of the wall and hole pictures with the same drawing rules as main.gd draw_wall / draw_hole (docs/walls_mock.png).
import json
from PIL import Image, ImageDraw
D='game/art/'; W,H=1600,720; ppm=H/12.5; gy=H*0.75
img=Image.new('RGBA',(W,H),(33,31,61,255)); d=ImageDraw.Draw(img)
d.rectangle([0,H*0.45,W,H],fill=(56,41,71,255)); d.rectangle([0,gy,W,H],fill=(107,61,51,255)); d.rectangle([0,gy,W,gy+6],fill=(191,115,82,255))
def P(x,y): return (x*ppm, gy-y*ppm)
def rect(x,y,w,h): a=P(x,y+h); return (int(a[0]),int(a[1]),max(1,int(w*ppm)),max(1,int(h*ppm)))
def tex(n): return Image.open(D+'world/'+n+'.png').convert('RGBA')
def put(im,x,y,w,h,mod=None):
    X,Y,ww,hh=rect(x,y,w,h); t=im.resize((ww,hh))
    if mod:
        r,g,b,a=t.split(); r=r.point(lambda v:int(v*mod[0])); g=g.point(lambda v:int(v*mod[1])); b=b.point(lambda v:int(v*mod[2])); t=Image.merge('RGBA',(r,g,b,a))
    img.alpha_composite(t,(X,Y))
def tile(im,x0,y0,w,h,tw,th,mod=None):
    x=0.0
    while x<w-1e-3:
        cw=min(tw,w-x); y=0.0
        while y<h-1e-3:
            ch=min(th,h-y); src=im.crop((0,int(im.height*(1-ch/th)),max(1,int(im.width*cw/tw)),im.height)); put(src,x0+x,y0+y,cw,ch,mod); y+=th
        x+=tw
FACE={'brick':(64,110,112),'wood':(158,168,189),'red':(77,31,26),'glass':(190,235,255)}
def faces(x0,w,y0,top,mat):
    dd=0.22; c=FACE[mat]; lt=tuple(min(255,int(v+(255-v)*.25)) for v in c); dk=tuple(int(v*.65) for v in c)
    d.polygon([P(x0,top),P(x0+w,top),P(x0+w+dd,top+dd),P(x0+dd,top+dd)],fill=lt)
    d.polygon([P(x0+w,y0),P(x0+w+dd,y0+dd),P(x0+w+dd,top+dd),P(x0+w,top)],fill=dk)
def wall(x0,w,mat,top=5.0,y0=0.0):
    faces(x0,w,y0,top,mat)
    spec={'brick':('wall_stone',0.5,3.03),'wood':('wall_wood',1.5,0.74),'red':('wall_lava',0.5,1.06),'glass':('wall_glass',0.3,5)}[mat]
    if mat=='glass': put(tex(spec[0]),x0-.05,y0,w+.1,top-y0)
    else: tile(tex(spec[0]),x0,y0,w,top-y0,min(spec[1],w),spec[2])
ring=tex('hole_ring'); swirl=tex('hole_swirl'); tun=tex('hole_tunnel')
# 1 thin stone wall, opening swirl
wall(1.5,0.5,'brick'); hh=1.4*0.6; put(swirl,1.75-hh*.4,0.7-hh*.5,hh*.8,hh)
# 2 thin wall open ring
wall(4.0,0.5,'brick'); rw=1.4*.55; put(ring,4.25-rw/2,-0.07,rw,1.54)
# 3 wide wall tunnel
wall(6.0,3.0,'brick'); put(tun,6.0,0,3.0,1.4); d.line([P(6,1.4),P(9,1.4)],fill=(178,115,255),width=3); put(ring,6-rw/2,-.07,rw,1.54); put(ring,9-rw/2,-.07,rw,1.54)
# 4 closing hot
wall(11.0,0.5,'brick'); put(ring,11.25-0.35,0.0,0.7,0.8,(1.0,0.45,0.2))
# 5 wood, lava, glass, drop falling
wall(13.0,1.5,'wood'); wall(16.0,0.5,'red'); wall(18.0,0.3,'glass')
wall(20.5,0.5,'brick',top=8.0,y0=3.0); put(tex('wall_drop'),20.25,6.8,1.0,3.2)
img.convert('RGB').save('docs/walls_mock.png'); print('ok')
