import numpy as np, wave, glob, json
from scipy.signal import fftconvolve
def load(p):
    w=wave.open(p); sr=w.getframerate(); a=np.frombuffer(w.readframes(w.getnframes()),np.int16).reshape(-1,2).astype(np.float32)/32768; return a,sr
def save(p,a,sr):
    w=wave.open(p,'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(sr); w.writeframes((np.clip(a,-1,1)*32767).astype(np.int16).tobytes()); w.close()
res={}
for p in sorted(glob.glob('*.wav')):
    if p.startswith(('loop_','m_','x_','g_')): continue
    a,sr=load(p); m=a.mean(1)
    hop=int(0.1*sr); N=2048; win=np.hanning(N); edges=np.geomspace(40,14000,25)
    fr=np.fft.rfftfreq(N,1/sr); bands=[(fr>=edges[i])&(fr<edges[i+1]) for i in range(24)]
    F=np.array([[np.log((np.abs(np.fft.rfft(m[i:i+N]*win))**2)[b].sum()+1e-9) for b in bands] for i in range(0,len(m)-N,hop)])
    F-=F.mean(1,keepdims=True); F/=np.linalg.norm(F,axis=1,keepdims=True)+1e-9
    rms=np.sqrt(np.array([(m[i:i+hop]**2).mean() for i in range(0,len(m)-N,hop)])); med=np.median(rms)
    body=np.where(rms>0.6*med)[0]; b0,b1=body[0]+20,body[-1]-60
    S_idx=np.arange(b0,b0+min(700,(b1-b0)//2)); E_idx=np.arange(max(b1-900,S_idx[-1]+500),b1)
    L=40; D=fftconvolve(F[S_idx]@F[E_idx].T,np.eye(L),'valid')/L
    oh=256
    def onset(x):
        e=np.array([np.sum(x[i:i+512]**2) for i in range(0,len(x)-512,oh)]); return np.maximum(np.diff(np.log(e+1e-9)),0)
    flat=np.argsort(D,axis=None)[::-1]; cands=[]
    for f in flat:
        i,j=np.unravel_index(f,D.shape)
        if all(abs(i-a2)>15 or abs(j-b2)>15 for a2,b2 in cands): cands.append((i,j))
        if len(cands)>=20: break
    best=None
    for i,j in cands:
        s=S_idx[i]*hop; E=E_idx[j]*hop
        A=onset(m[s:s+8*sr])
        for lag in range(-int(0.35*sr/oh),int(0.35*sr/oh)+1):
            B=onset(m[E+lag*oh:E+lag*oh+8*sr]); n=min(len(A),len(B))
            c=np.corrcoef(A[:n],B[:n])[0,1]*0.7+D[i,j]*0.3
            if best is None or c>best[0]: best=(c,s,E+lag*oh,D[i,j])
    _,s,E,sp=best
    bw=-2; bE=E; seg=m[s:s+4096]
    for e in range(E-oh,E+oh):
        v=np.dot(seg,m[e:e+4096])/(np.linalg.norm(seg)*np.linalg.norm(m[e:e+4096])+1e-9)
        if v>bw: bw,bE=v,e
    E=bE
    A=onset(m[s:s+8*sr]); B=onset(m[E:E+8*sr]); n=min(len(A),len(B)); bc=np.corrcoef(A[:n],B[:n])[0,1]
    c=int(0.35*sr); r=np.linspace(0,1,c)[:,None]
    out=a[:E].copy(); out[E-c:E]=a[E-c:E]*(1-r)+a[s-c:s]*r
    save('x_'+p,out,sr); res[p]={"loop_start":s/sr,"len":E/sr}
    print(p,'spec %.3f beat %.2f wave %.2f  intro 0-%.1f loop %.1f-%.1f (%.0fs)'%(sp,bc,bw,s/sr,s/sr,E/sr,(E-s)/sr))
json.dump(res,open('loops.json','w'),indent=1)
