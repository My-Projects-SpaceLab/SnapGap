# D146: game-over line stings. line_clank: a low, short metal clank + buzz (red / anger lines).
# line_ping: a soft bright metal ping (other lines). Writes game/sound/sfx/line_*.wav
import numpy as np, wave, sys
SR=44100; rng=np.random.default_rng(7)
def t(d): return np.arange(int(SR*d))/SR
def save(p,x,peak):
    x=x/np.abs(x).max()*peak; st=np.stack([x*0.98,x],1)
    w=wave.open(p,'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((st*32767).astype(np.int16).tobytes()); w.close()
def metal(parts,d,dec):
    x=t(d); s=np.zeros_like(x)
    for f,a,k in parts: s+=a*np.sin(2*np.pi*f*x+rng.uniform(0,6))*np.exp(-dec*k*x)
    return s*np.minimum(x/0.0015,1)
out=sys.argv[1]
# clank: inharmonic plate partials (low), a 62 Hz buzz under it, a noise click on the hit
d=0.42; x=t(d)
cl=metal([(196,1.0,1.0),(431,0.7,1.4),(617,0.5,1.9),(1013,0.35,2.6),(1490,0.2,3.4)],d,9.0)
bz=0.55*np.sign(np.sin(2*np.pi*62*x))*np.exp(-14*x)*np.minimum(x/0.003,1)
bz=np.convolve(bz,np.ones(18)/18,'same')          # soften the square (no fizz)
ck=rng.standard_normal(len(x))*np.exp(-x/0.006)*0.6
save(out+'/line_clank.wav',cl+bz+ck,0.55)
# ping: higher, lighter, short
d=0.35; x=t(d)
pg=metal([(1180,1.0,1.0),(2730,0.45,1.6),(3910,0.25,2.2)],d,11.0)
save(out+'/line_ping.wav',pg,0.4)
