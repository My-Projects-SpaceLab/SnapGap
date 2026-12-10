# D147 owner: the gold orbit sparkles video (art_source/fx/sparkles_orbit.mp4) -> a see-through frame
# sheet for the celebration ring around Gappi. The grey background becomes clear, the corner mark is
# cleaned, the edges fade softly. Writes game/art/world/fx_celebrate.png (+ printed grid).
import subprocess, numpy as np, sys, os, tempfile
from PIL import Image
src='art_source/fx/sparkles_orbit.mp4'; out='game/art/world/fx_celebrate.png'
tmp=tempfile.mkdtemp()
subprocess.run(['ffmpeg','-v','error','-i',src,os.path.join(tmp,'f_%03d.png')],check=True)
fs=sorted(os.listdir(tmp))[::2]                      # 60 frames, played at 24 fps = 2.5 s (2x speed)
X0,X1,Y0,Y1=40,600,0,360; SC=0.6; BG=189.0
W=int((X1-X0)*SC); H=int((Y1-Y0)*SC); COLS=10
rows=(len(fs)+COLS-1)//COLS
sheet=Image.new('RGBA',(W*COLS,H*rows),(0,0,0,0))
yy,xx=np.mgrid[0:Y1-Y0,0:X1-X0]
cx,cy=(X1-X0)/2,(Y1-Y0)/2
r=np.sqrt(((xx-cx)/(cx))**2+((yy-cy)/(cy))**2)
vig=np.clip((1.08-r)/0.25,0,1)                       # soft fade at the edges (no hard cut)
for i,f in enumerate(fs):
    a=np.asarray(Image.open(os.path.join(tmp,f))).astype(float)
    a[285:312,562:598]=BG                            # the small corner mark
    a=a[Y0:Y1,X0:X1]
    L=a.max(2)
    al=np.clip((L-BG-4)/(255-BG-4)*1.25,0,1)**0.8*vig     # a little brighter on the night sky
    col=np.clip((a-BG*(1-al[...,None]))/np.maximum(al[...,None],1e-3),0,255)
    col=np.minimum(col*np.array([1.08,1.0,0.86]),255)   # warm gold
    rgba=np.dstack([np.clip(col,0,255),al*255]).astype(np.uint8)
    im=Image.fromarray(rgba,'RGBA').resize((W,H),Image.LANCZOS)
    sheet.paste(im,((i%COLS)*W,(i//COLS)*H))
sheet.save(out,optimize=True)
print(out,W,H,COLS,rows,len(fs))
