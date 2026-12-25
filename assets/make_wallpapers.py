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
    Image.fromarray(np.clip(a,0,255).astype(np.uint8)).save(name+".jpg",quality=88,subsampling=0)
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
# ---- 1.3
if not only or "more" in only:
  ribbons("Candy",[(0,"#ffe3f1"),(.5,"#ffc9e3"),(1,"#e9c6ff")],
 [[(0,"#ffd9ec"),(.4,"#ff94c2"),(1,"#c94fb0")],[(0,"#fff1d6"),(.4,"#ffc59e"),(1,"#f2749a")],[(0,"#e6dcff"),(.45,"#b39af9"),(1,"#7a52d6")],[(0,"#d8f4ff"),(.45,"#8fd0fb"),(1,"#7a7bea")]],.16,.10,23)
  ribbons("Ocean",[(0,"#e3f7fb"),(.5,"#b5e6f2"),(1,"#7cc7e4")],
 [[(0,"#d5fbf4"),(.4,"#66d6d0"),(1,"#13809f")],[(0,"#c9efff"),(.45,"#4fb4e2"),(1,"#145c9e")],[(0,"#e9fdfb"),(.4,"#8fe3dc"),(1,"#1c93a8")],[(0,"#bfe6fb"),(.5,"#3f93cf"),(1,"#123f7d")]],.18,.11,31,8)
  ribbons("Mono",[(0,"#0d0e11"),(.5,"#15171b"),(1,"#1d2025")],
 [[(0,"#4a4e57"),(.35,"#26292f"),(1,"#0f1013")],[(0,"#383c44"),(.4,"#1d2025"),(1,"#0b0c0e")],[(0,"#5a5f69"),(.3,"#2c3037"),(1,"#121418")]],.5,.06,41,8)
def noise1(x,seed,octs=6,base=2.0):
    r=np.random.default_rng(seed); y=np.zeros_like(x); a=1.0; f=base
    for _ in range(octs):
        k=r.uniform(-1,1,int(f)+3); p=x*f; i=np.clip(p.astype(int),0,len(k)-2); t=p-i; t=t*t*(3-2*t); y+=a*(k[i]*(1-t)+k[i+1]*t); a*=.5; f*=2.05
    return y
# Sunset: a low sun behind ranges of hills, each one closer and darker
def sunset():
    img=ramp(v*1.18,[(0,"#2b2358"),(.32,"#7b3a78"),(.58,"#e4636b"),(.8,"#ffa765"),(1,"#ffd98c")])
    s=np.hypot((u-.36)*w/h,(v-.565)); img+=(np.exp(-(s/.34)**2)*.42)[...,None]*hexc("#ffcf8a"); m=np.clip((.085-s)*h/1.5+.5,0,1)[...,None]; img=img*(1-m)+hexc("#fff0c4")*m
    cl=np.clip(noise1((u+v*.6)/1.7,5,5,5)*np.exp(-((v-.33)/.13)**2),0,1)[...,None]; img=img*(1-cl*.28)+hexc("#ffb49a")*cl*.28
    P=["#c9576d","#9d4270","#6f3069","#46235a","#271746","#120d2b"]
    for i,c in enumerate(P):
        b=.60+.068*i; r=b-.075*(1-.35*i/5)*noise1(u,60+i,7,2.4+i*.8)*.55; d=v-r; mm=np.clip(d*h/1.2+.5,0,1)[...,None]
        t=np.clip(d/.16,0,1)[...,None]; near=hexc(c); nxt=hexc(P[min(i+1,5)]); mist=np.exp(-((u-.36)/.35)**2)[...,None]*(1-i/5)*.30
        col=near*(1-.25*t)+nxt*.25*t; col=col*(1-mist*(1-t*.4))+hexc("#ff9d74")*mist*(1-t*.4); img=img*(1-mm)+col*mm
    save(img,"Sunset")
# Forest: ridges of pines fading into the mist
def forest():
    img=ramp(v,[(0,"#0b2a2c"),(.35,"#1f5a55"),(.62,"#6fa892"),(1,"#cfe3c8")]); s=np.hypot((u-.68)*w/h,v-.36); img+=(np.exp(-(s/.40)**2)*.30)[...,None]*hexc("#f4f3c2")
    P=["#74a694","#4c8778","#2f6b60","#1b4f49","#0f3634","#071f21","#031214"]; x=np.arange(w)/w
    for i,c in enumerate(P):
        ridge=.40+.085*i-.05*noise1(x,90+i,4,2.2+i*.4)*.6; r=np.random.default_rng(200+i); top=ridge.copy(); hgt=.018+.0135*i; n=int(260/(1+i*.42))+26
        for cx in r.uniform(-.02,1.02,n):   # trees: a spire with ragged edges
            H=hgt*r.uniform(.55,1.25); W_=H*h/w*r.uniform(.20,.27); a=max(0,int((cx-W_)*w)); b=min(w,int((cx+W_)*w)+1)
            if b<=a: continue
            q=np.abs(x[a:b]-cx)/W_; saw=.16*np.abs(((q*(3+i*.35))%1)-.5); base=ridge[min(w-1,max(0,int(cx*w)))]; top[a:b]=np.minimum(top[a:b],base+.012-H*np.clip(1-q-saw,0,1)**1.05)
        d=v-top[None,:]; mm=np.clip(d*h/1.1+.5,0,1)[...,None]; t=np.clip((v-ridge[None,:]+.03)/.20,0,1)[...,None]; fog=(1-i/6.4)*.62; col=hexc(c)*(1-t*fog)+hexc("#c4dcc6")*t*fog; img=img*(1-mm)+col*mm
    save(img,"Forest")
if not only or "more" in only: sunset(); forest()
