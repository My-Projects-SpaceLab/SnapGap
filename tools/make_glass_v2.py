"""D162 preview: a new glass wall picture (made in code). Use: python3 tools/make_glass_v2.py"""
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
H,W=2000,160
rng=np.random.default_rng(4)
y,x=np.mgrid[0:H,0:W].astype(float)
u=x/(W-1)
# body colour: deep teal blue in the middle, light at the rims, slow aurora tint along the height
mid=np.array([96,150,200.]);rim=np.array([206,240,255.])
e=np.clip(np.abs(u-.5)*2,0,1)[...,None]**2.6
rgb=mid*(1-e)+rim*e
aur=(.5+.5*np.sin(y/H*2*np.pi*2.0+u*1.8))[...,None]
rgb=rgb*(1-.20)+.20*(np.array([190,150,255.])*aur+np.array([110,240,235.])*(1-aur))
al=.42+.30*e[...,0]
def add(m,c,k):
    global rgb,al
    m=np.clip(m*k,0,1)
    rgb=rgb*(1-m[...,None])+np.array(c,float)*m[...,None]; al=np.maximum(al,al*(1-m)+m)
# slanted reflections: wide soft + thin crisp, uneven spacing
s=y-x*1.15
for c,w,k in((180,95,.34),(300,16,.5),(700,130,.28),(860,14,.42),(905,7,.4),(1240,80,.32),(1345,18,.5),(1700,120,.30),(1835,12,.45)):
    add(np.clip(1-np.abs(s-c)/w,0,1)**.7,(238,250,255),k)
# bevels: left bright rim + inner line, right cool rim
add((x<5)*1.,(250,254,255),.95); add(np.exp(-((x-13)/2.2)**2),(255,255,255),.55); add(np.exp(-((x-9)/3.)**2),(70,120,175),.35)
add((x>W-6)*1.,(150,200,235),.9); add(np.exp(-((x-W+14)/2.)**2),(235,250,255),.6); add(np.exp(-((x-W+10)/3.)**2),(60,105,160),.35)
# frost dust near the rims, tiny bubbles
n=gaussian_filter(rng.standard_normal((H,W)),1.1);n/=n.max()
add(np.clip(n-.35,0,1)*np.clip((np.abs(u-.5)-.28)*5,0,1),(255,255,255),1.2)
for _ in range(34):
    cx,cy,r=rng.uniform(25,W-25),rng.uniform(0,H),rng.uniform(1.6,4.2);d=np.hypot(x-cx,y-cy)
    add(np.exp(-((d-r)/.9)**2),(245,252,255),.55)
# four-point sparkles
for cx,cy,r in((34,330,20),(118,820,15),(46,1330,22),(112,1690,16)):
    d=np.abs(x-cx)*np.abs(y-cy);m=np.exp(-d/6.)*np.exp(-np.hypot(x-cx,y-cy)/r*1.6);add(m,(255,255,255),1.)
im=np.dstack([np.clip(rgb,0,255),np.clip(al,0,1)*255]).astype(np.uint8)
Image.fromarray(im,"RGBA").save(__import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)), '..', 'archive', 'cleanup_d181', 'docs', 'art_refs', 'holes', 'wall_glass_new.png'))
