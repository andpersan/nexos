"""Nexos wallpapers: every image is computed from maths, nothing is copied from anywhere."""
import numpy as np, sys
from PIL import Image, ImageFilter
W,H=3840,2160; S=2  # draw at half size then upscale: the shapes are smooth
w,h=W//S,H//S
Y,X=np.mgrid[0:h,0:w].astype(np.float32); u=X/w; v=Y/h
rng=np.random.default_rng(7)
def hexc(s): return np.array([int(s[i:i+2],16)/255 for i in (1,3,5)],np.float32)
def ramp(t,stops):
    t=np.clip(t,0,1)[...,None]; out=np.zeros(t.shape[:-1]+(3,),np.float32)
    for (a,ca),(b,cb) in zip(stops,stops[1:]):
        k=np.clip((t-a)/(b-a),0,1); k=k*k*(3-2*k); m=(t>=a)
        out=np.where(m,hexc(ca)*(1-k)+hexc(cb)*k,out)
    return out
def save(img,name):
    img=np.clip(img,0,1); im=Image.fromarray((img*255).astype(np.uint8)).resize((W,H),Image.BICUBIC)
    a=np.asarray(im).astype(np.float32); a+=rng.normal(0,1.1,a.shape[:2])[...,None]   # fine grain hides banding
    Image.fromarray(np.clip(a,0,255).astype(np.uint8)).save(name+".jpg",quality=90,subsampling=0)
    print(name)
def ribbons(name,sky,pal,shade,glow,seed,n=7):
    r=np.random.default_rng(seed); img=ramp(v*0.9+u*0.25,sky)
    for i in range(n):
        t=i/(n-1); base=0.26+0.72*t
        a1,a2,a3=r.uniform(.05,.13),r.uniform(.02,.05),r.uniform(.008,.02); p=r.uniform(0,6.28,3)
        c=base+a1*np.sin(u*3.1+p[0]+i*.55)+a2*np.sin(u*7.3+p[1]-i*.3)+a3*np.sin(u*13+p[2])-0.16*(u-.5)*(1 if i%2 else -1)
        d=(v-c)                                   # distance below this ribbon's crest
        m=np.clip(d*h/1.4+.5,0,1)[...,None]
        fold=np.clip(d/(.30+.1*np.sin(u*4+p[1])),0,1)
        col=ramp(fold*.85+.18*np.sin(u*2.6+p[2]+i)+.07,pal[i%len(pal)])
        rim=np.exp(-np.clip(d,0,1)*h/9)[...,None]*glow
        sh=np.exp(-np.clip(-d,0,1)*h/70)[...,None]*shade*(d<0)[...,None]
        img=img*(1-sh); img=img*(1-m)+(col+rim)*m
    save(img,name)
only=sys.argv[1:]
if not only or "flow" in only:
  ribbons("Flow Light",[(0,"#dff6f3"),(.45,"#a9dcf5"),(1,"#7db7f5")],
 [[(0,"#c9fbe9"),(.4,"#5fdcc9"),(1,"#1c8fd6")],[(0,"#b5e7ff"),(.45,"#4fa6f7"),(1,"#3557d8")],[(0,"#fff0d9"),(.4,"#ffb98a"),(1,"#e0628a")],[(0,"#d3dcff"),(.5,"#7f8cf5"),(1,"#4338b8")]],.20,.10,11)
  ribbons("Flow Dark",[(0,"#070b18"),(.5,"#0b1a35"),(1,"#10264a")],
 [[(0,"#2f9c93"),(.35,"#125a6e"),(1,"#071a33")],[(0,"#2d6fd0"),(.4,"#1a3a86"),(1,"#0a1230")],[(0,"#c2607a"),(.3,"#5c2a5c"),(1,"#140c2c")],[(0,"#5a5fd6"),(.4,"#2c2a78"),(1,"#0c0a26")]],.45,.09,11)
# Aurora over a dark ridge
def aurora():
    img=ramp(v,[(0,"#040713"),(.55,"#0a1b33"),(1,"#12324a")])
    st=np.zeros((h,w),np.float32); ys=rng.integers(0,int(h*.75),900); xs=rng.integers(0,w,900); st[ys,xs]=rng.uniform(.25,1,900)
    img+=np.asarray(Image.fromarray((st*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(.8))).astype(np.float32)[...,None]/255*1.8
    for k,(c,off,amp) in enumerate([("#38f0b4",.42,.9),("#39b7ff",.34,.6),("#8d6bff",.26,.55)]):
        x=u+.02*np.sin(v*5+k); y0=off+.09*np.sin(x*5.2+k*1.7)+.045*np.sin(x*11+k*2.1)+.12*(x-.5)
        d=y0-v; curtain=np.where(d>0,np.exp(-d/.17),np.exp(d/.018)); rays=.62+.38*np.sin(x*95+6*np.sin(x*9+k)+k)*np.sin(x*31+k*2)
        img+=(curtain*rays*amp*(.55+.45*np.sin(x*3.3+k*1.3+.6)))[...,None]*hexc(c)
    for j,(c,b,a) in enumerate([("#0c2438",.79,.05),("#071525",.86,.06),("#030913",.93,.05)]):
        r=b+a*np.sin(u*5+j*2)+a*.5*np.sin(u*12+j*3)+a*.18*np.sin(u*37+j); m=np.clip((v-r)*h/1.2+.5,0,1)[...,None]; img=img*(1-m)+hexc(c)*m
    save(img,"Aurora")
if not only or 'aurora' in only: aurora()
# Dunes at first light
def dunes():
    img=ramp(v*1.25,[(0,"#6fb5e8"),(.4,"#f9d9b8"),(.75,"#ffb08a"),(1,"#ff9f7f")])
    s=np.hypot((u-.70)*w/h,(v-.40)); g=(np.exp(-(s/.26)**2)*.62)[...,None]; img=img*(1-g)+hexc("#ffe9c4")*g
    m=np.clip((.052-s)*h/1.5+.5,0,1)[...,None]; img=img*(1-m)+hexc("#fffaf0")*m
    P=[("#f0a987","#c46f72"),("#e08a6c","#9b4f68"),("#c96a58","#6d3659"),("#a94c50","#43244a")]
    for i,(lt,dk) in enumerate(P):
        b=.56+.115*i; c=b+.055*np.sin(u*(3.2+i*.5)+i*2.2)+.02*np.sin(u*8+i); d=v-c; mm=np.clip(d*h/1.3+.5,0,1)[...,None]
        side=np.clip(.5+.5*np.sin(u*(3.2+i*.5)+i*2.2+1.25+d*5),0,1)[...,None]; t=np.clip(d/.35,0,1)[...,None]
        col=(hexc(lt)*side+hexc(dk)*(1-side))*(1-.35*t); 
        haze=.30*(1-i/3); col=col*(1-haze)+hexc("#ffcfae")*haze; img=img*(1-mm)+col*mm
    save(img,"Dunes")
if not only or 'dunes' in only: dunes()
# Nexus: linked points
def nexus():
    from PIL import ImageDraw
    img=ramp(v*.7+u*.4,[(0,"#0a1226"),(.6,"#10244a"),(1,"#0b3a4d")])
    for cx,cy,c,s,a in [(.22,.3,"#2f6bff",.35,.42),(.78,.68,"#19c9a9",.38,.36),(.62,.15,"#6a5bff",.28,.32)]:
        img+=np.exp(-(((u-cx)*w/h)**2+(v-cy)**2)/s**2)[...,None]*hexc(c)*a
    r=np.random.default_rng(3); pts=[]
    while len(pts)<120:
        p=r.uniform([-.03,-.03],[1.03,1.03])
        if all(np.hypot((p[0]-q[0])*w/h,p[1]-q[1])>.095 for q in pts): pts.append(p)
        elif r.random()<.01: pts.append(p)
    ov=Image.new("L",(w*2,h*2)); d=ImageDraw.Draw(ov); P=np.array(pts)*[w*2,h*2]
    for i,a in enumerate(P):
        ds=np.hypot(*(P-a).T); 
        for j in np.argsort(ds)[1:4]: d.line([tuple(a),tuple(P[j])],fill=int(max(18,95-ds[j]/6)),width=2)
    for a in P:
        q=r.uniform(4,11); d.ellipse([a[0]-q,a[1]-q,a[0]+q,a[1]+q],fill=235)
    base=ov.resize((w,h),Image.LANCZOS); g=np.asarray(base.filter(ImageFilter.GaussianBlur(14))).astype(np.float32)/255; l=np.asarray(base).astype(np.float32)/255
    img+=(l*.55+g*1.5)[...,None]*np.array([.62,.9,1],np.float32); save(img,"Nexus")
if not only or 'nexus' in only: nexus()
