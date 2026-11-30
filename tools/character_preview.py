# Preview of the character drawing in main.gd draw_runner (same shapes and numbers), rendered with PIL.
import math
from PIL import Image, ImageDraw
S = 220
def mk(form, run, grounded=True, vy=0.0, now=0.3, combo=1):
    img = Image.new("RGB", (int(S*1.6), int(S*1.6)), (34, 31, 61))
    d = ImageDraw.Draw(img, "RGBA")
    ox, oy = S*0.8, S*1.35
    def P(v): return (ox + v[0]*S, oy - v[1]*S)
    def col(c): return tuple(int(max(0,min(1,x))*255) for x in c[:3]) + ((int(c[3]*255),) if len(c)>3 else (255,))
    def poly(pts, c): d.polygon([P(p) for p in pts], fill=col(c))
    def ell(c, rx, ry, cc, n=22): poly([(c[0]+math.cos(2*math.pi*i/n)*rx, c[1]+math.sin(2*math.pi*i/n)*ry) for i in range(n)], cc)
    def add(a,b): return (a[0]+b[0], a[1]+b[1])
    def mul(a,k): return (a[0]*k, a[1]*k)
    def lighten(c,k): return tuple(x+(1-x)*k for x in c[:3])
    def darken(c,k): return tuple(x*(1-k) for x in c[:3])
    def ear(base, ang, L, w, oc, ic):
        dd=(math.cos(ang), math.sin(ang)); n=(-dd[1], dd[0]); pts=[]; inn=[]
        for i in list(range(13)) + list(range(11,-1,-1)):
            pass
        side=[]
        for i in range(13):
            t=i/12; ww=w*math.sin(math.pi*(0.15+0.85*t))*(1-0.25*t)
            pts.append(add(add(base,mul(dd,L*t)),mul(n,ww))); inn.append(add(add(base,mul(dd,L*t*0.92)),mul(n,ww*0.5)))
        for i in range(11,-1,-1):
            t=i/12; ww=w*math.sin(math.pi*(0.15+0.85*t))*(1-0.25*t)
            pts.append(add(add(base,mul(dd,L*t)),mul(n,-ww))); inn.append(add(add(base,mul(dd,L*t*0.92)),mul(n,-ww*0.5)))
        poly(pts, oc); poly(inn, ic)
    def crystal(c, w, h, tilt, cc):
        up=(math.sin(tilt), math.cos(tilt)); side=(up[1], -up[0])
        poly([add(c,mul(side,-w/2)), add(add(c,mul(up,h*0.35)),mul(side,-w/2)), add(c,mul(up,h)), add(add(c,mul(up,h*0.35)),mul(side,w/2)), add(c,mul(side,w/2))], cc)
        poly([c, add(add(c,mul(up,h*0.35)),mul(side,w/2)), add(c,mul(up,h))], lighten(cc,0.35))
    fur=[(0.56,0.86,0.80),(0.42,0.80,0.74),(0.50,0.84,0.80)][form]
    fur_d=darken(fur,0.22); fur_l=lighten(fur,0.45); pink=(0.86,0.62,0.86)
    bob=abs(math.sin(run))*0.035 if grounded else 0
    air=0 if grounded else max(-1,min(1,vy/9.0))
    swing=math.sin(run)*0.18 if grounded else 0
    head=(0.07,0.66+bob); body=(0,0.30+bob); L=0.5+0.06*form
    ea=math.radians(232)+math.radians(26)*air
    if form==2:
        for i in range(5):
            a=now*0.8+i*2*math.pi/5
            crystal(add(head,(-0.12+math.cos(a)*0.38, 0.15+math.sin(a)*0.22)),0.07,0.15,0.3*math.sin(a),(0.62,0.55,1.0,0.75))
    ear(add(head,(-0.12,0.18)), ea+0.12-swing*0.6, L, 0.11, fur_d, darken(pink,0.2))
    ell((-0.25,0.30+bob),0.08,0.08,fur_l)
    lift=max(0,math.cos(run))*0.07 if grounded else 0; lift2=max(0,-math.cos(run))*0.07 if grounded else 0
    f1=(math.sin(run)*0.13,0.05+lift) if grounded else (-0.07,0.1)
    f2=(-math.sin(run)*0.13,0.05+lift2) if grounded else (0.09,0.08)
    ell(add(f2,(0.02,0)),0.1,0.055,fur_d)
    ell(body,0.25,0.23,fur)
    glow=max(0.25,min(1,0.25+0.1*combo)); bc=add(body,(0.07,0))
    ell(bc,0.15,0.15,(0.6,0.45,1.0,0.35*glow),18); ell(bc,0.12,0.12,(0.1,0.08,0.32))
    for arm in range(2):
        pts=[]
        for i in range(16):
            t=i/15; a=-now*3+arm*math.pi+t*4.5
            pts.append(P(add(bc,mul((math.cos(a),math.sin(a)),0.11*t))))
        d.line(pts, fill=col((0.55+0.4*glow,0.6,1.0,0.9)), width=max(1,int(0.018*S)))
    ell(bc,0.022,0.022,(1,1,1,0.6+0.4*glow),10)
    ell(add(f1,(0.03,0)),0.1,0.055,darken(fur,0.08))
    ell(add(body,(0.22-swing*0.2,-0.1+(0.08 if not grounded else 0))),0.05,0.06,darken(fur,0.05))
    ell(head,0.28,0.26,fur); ell(add(head,(0.17,-0.09)),0.1,0.07,fur_l)
    ell(add(head,(0.03,-0.1)),0.06,0.035,(1,0.6,0.7,0.45))
    poly([add(head,(0.24,-0.05)),add(head,(0.28,-0.05)),add(head,(0.26,-0.08))],(0.9,0.5,0.6))
    ell(add(head,(0.08,0.03)),0.055,0.07,(0.08,0.06,0.18)); ell(add(head,(0.08,0.025)),0.04,0.05,(0.55,0.35,0.85))
    ell(add(head,(0.20,0.03)),0.065,0.08,(0.08,0.06,0.18)); ell(add(head,(0.20,0.025)),0.048,0.058,(0.2,0.7,0.7))
    ell(add(head,(0.215,0.06)),0.018,0.018,(1,1,1),8); ell(add(head,(0.095,0.06)),0.015,0.015,(1,1,1),8)
    cc=(0.7,0.6,1.0)
    if form==0: crystal(add(head,(0.04,0.24)),0.08,0.15,0.1,cc)
    else:
        n=5 if form==1 else 7; big=1.0 if form==1 else 1.45
        for i in range(n):
            t=i/(n-1)-0.5; hh=(0.2-abs(t)*0.16)*big
            c2=tuple(cc[j]+((0.55,0.85,1.0)[j]-cc[j])*abs(t) for j in range(3))
            crystal(add(head,(0.02+t*0.36,0.2-abs(t)*0.06)),0.07*big,hh,t*0.9,c2)
        if form==2: d.line([P(add(head,(-0.18,0.19))),P(add(head,(0.02,0.22))),P(add(head,(0.22,0.19)))],fill=col((1,0.82,0.4)),width=4)
    ear(add(head,(-0.04,0.2)), ea-swing*0.6, L, 0.12, fur, pink)
    # hitbox for reference
    d.rectangle([P((-0.22,0.86)), P((0.22,0))], outline=(255,255,255,60))
    return img
row=[mk(0,0.4),mk(0,2.0),mk(0,0,False,8.0),mk(0,0,False,-8.0),mk(1,1.0),mk(2,1.0)]
W=sum(i.width for i in row); out=Image.new("RGB",(W,row[0].height)); x=0
for i in row: out.paste(i,(x,0)); x+=i.width
out.save('__import__("os").path.join(__import__("os").path.dirname(__file__), "..", "docs", "character_preview.png")'); print(out.size)
