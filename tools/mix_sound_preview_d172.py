import sys,os,subprocess,numpy as np
from scipy.io import wavfile
from scipy.signal import butter,sosfilt,stft
from PIL import Image,ImageDraw,ImageFont
R="/home/user/SnapGap/";N=sys.argv[1];SR=44100;V4=R+"docs/sound_previews/v4/";SF=R+"game/sound/sfx/"
def load(p,pitch=1.0):
    sr,x=wavfile.read(p);x=x.astype(float)/32768;x=x.mean(1) if x.ndim>1 else x
    return np.interp(np.arange(0,len(x)-1,pitch*sr/SR),np.arange(len(x)),x)
rng=np.random.default_rng(1);FIZZ=rng.uniform(-1,1,int(SR*.0625))*np.linspace(1,0,int(SR*.0625))*.1*.63
ev=lambda k:[(int(a[1])/60,a[2],float(a[3]),float(a[4])) for a in (l.split() for l in open(f"{N}/{k}/log") if l.startswith("SND"))]
def music(sec,crash,start=70):
    raw=subprocess.run(["ffmpeg","-loglevel","error","-ss",str(start),"-t",str(sec+.1),"-i",R+"game/sound/music/midnight.ogg","-f","f32le","-ac","1","-ar",str(SR),"-"],capture_output=True).stdout
    m=np.frombuffer(raw,np.float32).astype(float)[:int(sec*SR)]*10**(-6.5/20)
    lo=sosfilt(butter(2,1600,fs=SR,output="sos"),m);t=np.arange(len(m))/SR;k=np.clip((t-crash)/.35,0,1)
    return m*(1-k)+lo*k*10**(-5/20)
def mix(k,sec,crash,table,extra=()):
    o=np.zeros(int((sec+3)*SR));P={}
    for t,i,p,d in list(ev(k))+list(extra):
        q=table(i,d)
        if q is None: continue
        x,db=q;x=(x if isinstance(x,np.ndarray) else load(x,p))*10**(db/20);a=int(t*SR);o[a:a+len(x)]+=x;P.setdefault(i,[]).append((a,x))
    o=o[:int(sec*SR)];m=music(sec,crash);r=o.copy();r[:len(m)]+=m
    return r,P,o
def old(i,d):
    if i=="glass_open": return FIZZ,0
    if i=="glass_break2": return SF+"glass_break.wav",0
    if i.startswith("gappi_"): return None
    if i=="badge_pop": return None
    return SF+i+".wav",d
LV={"glass_open":-7.5,"glass_break2":-1.0,"gappi_hit":-5.0,"gappi_dizzy":-12.0,"gappi_happy":-12.0,"gappi_fall":-10.0}
def new(i,d):
    if i in LV: return V4+i+".wav",LV[i]
    if i=="badge_pop": return None
    return SF+i+".wav",d
def badge(n):
    def f(i,d):
        if i=="badge_pop": return V4+n+".wav",-2.5
        if i=="badge_epic": return SF+i+".wav",-10.0
        return None if i.startswith("gappi_") else (SF+i+".wav",d)
    return f
def badge_old(i,d): return (SF+"badge_epic.wav",-3.0) if i=="badge_pop" else None
def out(n,x):
    pk=abs(x).max();print(f"{n:16} peak {pk:.2f}",("-> over, turned down" if pk>.97 else "ok"));x=x*min(1,.95/pk);wavfile.write(f"{N}/{n}.wav",SR,(x*32767).astype(np.int16))
def lab(n,t):
    f=ImageFont.truetype(R+"game/fonts/fredoka-600.woff",30);w=int(f.getlength(t))+36;im=Image.new("RGBA",(w,50),(0,0,0,0));d=ImageDraw.Draw(im);d.rounded_rectangle((0,0,w-1,49),14,fill=(20,14,40,230));d.text((18,4),t,font=f,fill=(255,225,130));im.save(f"{N}/{n}.png")
sec=5.45;crash=278/60
for n,t in(("run_old",old),("run_new",new)):
    x,P,_=mix("run",sec,crash,t);out(n,x)
    if n=="run_new":
        allv=[(i,a,s) for i,L in P.items() for a,s in L]
        for i in("glass_open","glass_break2","gappi_hit","gappi_dizzy","gappi_happy"):
            a,s=P[i][0];bg=np.zeros(len(s)+4)
            for j,b,q in allv:
                if (j,b)==(i,a): continue
                lo=max(a,b);hi=min(a+len(s),b+len(q))
                if hi>lo:bg[lo-a:hi-a]+=q[lo-b:hi-b]
            A,B=(abs(stft(z[:len(s)],SR,nperseg=1024)[2])**2 for z in(s,bg));print(f"   {i:13} covered by other sounds: {100*A[B>=A].sum()/A.sum():3.0f}%")
lab("run_old","NOW");lab("run_new","NEW sounds")
for n,t,l in(("b0",badge_old,"Surprise badge: NOW"),("b1",badge("surprise_1_hole"),"1  galaxy hole: pulled in, silence, POP"),("b2",badge("surprise_2_chest"),"2  treasure box: click click click, opens"),("b3",badge("surprise_3_heart"),"3  heartbeat: dum-dum, silence, party pop")):
    x,_,_=mix("badge",3.4,0.0,t);x=x[int(.55*SR):];out(n,x);lab(n,l)
