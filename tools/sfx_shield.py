import numpy as np, wave
SR=44100; rng=np.random.default_rng(11)
def t(d): return np.arange(int(SR*d))/SR
def save(p,L,R):
    st=np.stack([L,R],1); st/=np.abs(st).max()/0.7
    w=wave.open(p,'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((st*32767).astype(np.int16).tobytes()); w.close()
def place(buf,sig,at):
    s=int(at*SR); e=min(len(buf),s+len(sig)); buf[s:e]+=sig[:e-s]
def bloop(f0,f1,d,a,dec=9):
    x=t(d); f=f0*(f1/f0)**(x/d); ph=2*np.pi*np.cumsum(f)/SR
    return a*np.sin(ph)*np.exp(-dec*x)*np.minimum(x/0.004,1)
def tink(f,d,a):
    x=t(d); return a*(np.sin(2*np.pi*f*x)+0.4*np.sin(2*np.pi*f*2.76*x))*np.exp(-12*x)*np.minimum(x/0.002,1)
def noise(d,a,lo,hi,env):
    n=rng.standard_normal(int(SR*d)); F=np.fft.rfft(n); fr=np.fft.rfftfreq(len(n),1/SR); F[(fr<lo)|(fr>hi)]=0
    return a*np.fft.irfft(F,len(n))*env(t(d))
def verb(x,mix=0.18,dec=0.6):
    L=int(SR*dec); ir=rng.standard_normal(L)*np.exp(-np.arange(L)/SR*6/dec); ir[0]=0
    w=np.convolve(x,ir)[:len(x)]; w/=np.abs(w).max()+1e-9; return x*(1-mix)+w*mix*np.abs(x).max()
# SHIELD ON: a soft round bubble forms around Gappi: rising bloops, a warm swell, sparkles that circle (stereo)
D=1.0; L=np.zeros(int(SR*D)); R=np.zeros(int(SR*D))
for i,(f0,f1,at,pan) in enumerate([(280,620,0.00,-0.4),(360,820,0.07,0.4),(450,1050,0.13,-0.1),(520,1300,0.19,0.2)]):
    b=bloop(f0,f1,0.22,0.55-0.08*i); place(L,b*(1-pan)/1.4,at); place(R,b*(1+pan)/1.4,at)
sw=noise(0.7,0.18,300,3000,lambda x:np.sin(np.pi*np.clip(x/0.7,0,1))**2); place(L,sw,0.05); place(R,sw[::-1]*0.9,0.05)
pad=t(0.8); padw=0.16*(np.sin(2*np.pi*523*pad)+0.6*np.sin(2*np.pi*784*pad))*np.sin(np.pi*np.clip(pad/0.8,0,1))
place(L,padw,0.15); place(R,padw,0.15)
for k in range(7):
    f=2000+rng.uniform(0,2500); at=0.25+k*0.07; pan=np.sin(k*1.3)
    s=tink(f,0.25,0.12); place(L,s*(1-pan)/1.5,at); place(R,s*(1+pan)/1.5,at)
save('shield_on.wav',verb(L),verb(R))
# SHIELD BREAK: the bubble pops: a sharp wet pop, a puff of air, glassy droplets falling left and right
D=1.0; L=np.zeros(int(SR*D)); R=np.zeros(int(SR*D))
pop=bloop(900,180,0.09,0.9,dec=30); pop[:2646]+=noise(0.06,0.6,800,7000,lambda x:np.exp(-70*x))
place(L,pop,0.0); place(R,pop,0.0)
puff=noise(0.35,0.35,200,2500,lambda x:np.exp(-9*x)*np.minimum(x/0.01,1)); place(L,puff,0.01); place(R,puff,0.012)
for k in range(9):
    f=3200-k*230+rng.uniform(-120,120); at=0.04+k*0.055+rng.uniform(0,0.02); pan=(-1)**k*0.6
    s=tink(f,0.3,0.22-0.015*k); place(L,s*(1-pan)/1.5,at); place(R,s*(1+pan)/1.5,at)
drip=bloop(1400,700,0.12,0.25,dec=14); place(L,drip,0.33); place(R,drip*0.6,0.36)
save('shield_break.wav',verb(L,0.22),verb(R,0.22))
