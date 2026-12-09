# Paints art/ui/dizzy.png in each skin's colours (learned from stand_normal -> stand_<skin>).
# Use: python3 tools/paint_dizzy_skins.py OUT_DIR gold pink lilac cream peach
import numpy as np, sys, colorsys, os
from PIL import Image
from scipy.spatial import cKDTree
UI=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','game','art','ui')+'/'; OUT=sys.argv[1]
n=np.array(Image.open(UI+'stand_normal.png').convert('RGBA')).astype(np.float32)/255
dz=np.array(Image.open(UI+'dizzy.png').convert('RGBA')).astype(np.float32)/255
m=n[...,3]>0.98
def feats(c):
    r,g,b=c[:,0],c[:,1],c[:,2]
    return np.stack([np.ones_like(r),r,g,b,r*r,g*g,b*b,r*g,g*b,r*b],1)
q=dz[...,:3].reshape(-1,3); vis=dz[...,3].reshape(-1)>0
H,W=dz.shape[:2]; yy=np.repeat(np.arange(H),W)
# hue of dizzy pixels (crown guard)
mx=q.max(1); mn=q.min(1); sat=(mx-mn)/(mx+1e-6)
hue=np.array([colorsys.rgb_to_hsv(*p)[0] for p in q[::1]]) if False else None
r,g,b=q[:,0],q[:,1],q[:,2]
# blue-ness: crown crystals are bluer than the mint fur (b clearly above g)
crown=(yy<int(H*0.24))&((b-g)>0.035)
from scipy import ndimage
cm=crown.reshape(H,W)
cm=ndimage.binary_closing(cm,structure=np.ones((9,9)),iterations=1)
cm=ndimage.binary_fill_holes(cm)
cm=ndimage.binary_dilation(cm,iterations=2)
cm[int(H*0.26):]=False
lab,nl=ndimage.label(cm)
if nl>1:
    sz=ndimage.sum(cm,lab,range(1,nl+1)); cm=lab==(1+int(np.argmax(sz)))
crown=cm.reshape(-1)&~((r<0.62)&(np.abs(b-g)<0.05)&(g>0.45))
Image.fromarray((cm*255).astype(np.uint8)).save(OUT+'/crownmask.png')
# galaxy belly: the big blue blob in the lower part, holes filled (its bright centre too)
gm=((b-g)>0.06).reshape(H,W); gm[:int(H*0.35)]=False
gm=ndimage.binary_opening(gm,iterations=2)
lab,nl=ndimage.label(gm); sz=ndimage.sum(gm,lab,range(1,nl+1)); gm=lab==(1+int(np.argmax(sz)))
gm=ndimage.binary_fill_holes(ndimage.binary_closing(gm,structure=np.ones((15,15))))
gm=ndimage.binary_dilation(gm,iterations=1)
Image.fromarray((gm*255).astype(np.uint8)).save(OUT+'/galaxymask.png')
# cheeks / nose / inner ears: pink stays pink (soft)
pinkw=np.clip(((r-g)-0.02)/0.06,0,1)*np.clip(((r-b)-0.0)/0.05,0,1)
keep=gm.reshape(-1).astype(np.float32)
for k in sys.argv[2:]:
    s=np.array(Image.open(UI+'stand_%s.png'%k).convert('RGBA')).astype(np.float32)/255
    src=n[m][:,:3]; dst=s[m][:,:3]
    changed=np.abs(dst-src).sum(1)>0.06
    # weight of "this colour is fur" from the artist's own recolour (k nearest colours)
    tree=cKDTree(src)
    d,idx=tree.query(q[vis],k=16)
    wfur=changed[idx].mean(1)
    wfur=np.clip((wfur-0.2)/0.6,0,1)
    # smooth colour map fitted on the changed (fur) pixels only
    A=feats(src[changed]); coef,_,_,_=np.linalg.lstsq(A,dst[changed],rcond=None)
    newc=np.clip(feats(q[vis])@coef,0,1)
    light=np.clip((q[vis].min(1)-0.62)/0.12,0,1)*(1-np.clip(((q[vis,0]-q[vis,1])-0.04)/0.06,0,1)*0)
    wf=np.maximum(wfur,light)*(~crown[vis])*(1-keep[vis])
    o=q.copy(); o[vis]=q[vis]*(1-wf[:,None])+newc*wf[:,None]
    # blush: a soft pink on top of the new fur
    pw=(pinkw[vis]*wf*0.55)[:,None]
    o[vis]=o[vis]*(1-pw)+np.array([1.0,0.6,0.7])*o[vis].max(1,keepdims=True)*pw
    out=dz.copy().reshape(-1,4); out[:,:3]=o
    Image.fromarray((out.reshape(dz.shape)*255+0.5).astype(np.uint8)).save(OUT+'/dizzy_%s.png'%k)
    print(k,'fit err',round(float(np.abs(feats(src[changed])@coef-dst[changed]).mean()*255),1))
