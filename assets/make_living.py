"""Living wallpapers: the same place at eight times of the day. Computed from maths, nothing is copied from anywhere."""
import numpy as np, sys, os
from PIL import Image, ImageFilter
W,H=2560,1440; w,h=W//2*1,H//2*1; OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),"../overlay/usr/share/backgrounds/nexos/living")
w,h=1920,1080
Y,X=np.mgrid[0:h,0:w].astype(np.float32); u=X/w; v=Y/h; AR=w/h
def hexc(s): return np.array([int(s[i:i+2],16)/255 for i in (1,3,5)],np.float32)
def ramp(t,stops):
    t=np.clip(t,0,1)[...,None]; out=np.zeros(t.shape[:-1]+(3,),np.float32)
    for (a,ca),(b,cb) in zip(stops,stops[1:]):
        k=np.clip((t-a)/(b-a),0,1); k=k*k*(3-2*k); out=np.where(t>=a,hexc(ca)*(1-k)+hexc(cb)*k,out)
    return out
def save(img,name,at):
    rng=np.random.default_rng(5); os.makedirs(f"{OUT}/{name}",exist_ok=True)
    a=np.asarray(Image.fromarray((np.clip(img,0,1)*255).astype(np.uint8)).resize((W,H),Image.BICUBIC)).astype(np.float32); a+=rng.normal(0,1.0,a.shape[:2])[...,None]
    Image.fromarray(np.clip(a,0,255).astype(np.uint8)).save(f"{OUT}/{name}/{at}.jpg",quality=84); print(name,at)
def noise1(x,seed,octs=6,base=2.0):
    r=np.random.default_rng(seed); y=np.zeros_like(x); a=1.0; f=base
    for _ in range(octs):
        k=r.uniform(-1,1,int(f)+3); p=x*f; i=np.clip(p.astype(int),0,len(k)-2); t=p-i; t=t*t*(3-2*t); y+=a*(k[i]*(1-t)+k[i+1]*t); a*=.5; f*=2.05
    return y
def stars(img,amount,seed=2,low=.6):
    if amount<=0: return img
    r=np.random.default_rng(seed); st=np.zeros((h,w),np.float32); n=700; ys=(r.uniform(0,1,n)**1.5*h*low).astype(int); xs=r.integers(0,w,n); st[ys,xs]=r.uniform(.2,1,n)
    g=np.asarray(Image.fromarray((st*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(.75))).astype(np.float32)[...,None]/255
    return img+g*2.1*amount
def disc(img,x,y,r,col,glow,g,ga):
    s=np.hypot((u-x)*AR,v-y); k=(np.exp(-(s/g)**1.35)*ga)[...,None]; img=img*(1-k*.72)+hexc(glow)*k*1.02
    if r: m=np.clip((r-s)*h/1.6+.5,0,1)[...,None]; img=img*(1-m)+hexc(col)*m
    return img
def clouds(img,col,a,seed,y0=.22,sp=.10):
    c=np.clip(noise1((u+v*.5)/1.6,seed,5,4)*np.exp(-((v-y0)/sp)**2),0,1)[...,None]*a; return img*(1-c)+hexc(col)*c
TIMES=["0545","0715","1000","1400","1730","1915","2030","2200"]
# ---- a lake between mountains
LAKE={ # sky stops, far and near hill colors, mist, sun (x, y, radius, color, glow, spread, strength), stars, cloud color
"0545":([(0,"#1b2550"),(.45,"#5a5a98"),(.8,"#e79a8f"),(1,"#ffd0a0")],"#7d6f9c","#1c2145","#d8a5a8",(.74,.60,0,"#ffffff","#ffb38a",.34,.55),.25,"#c78fa6"),
"0715":([(0,"#5a86c9"),(.45,"#a9bfe2"),(.8,"#ffd9b4"),(1,"#ffe6be")],"#a99bb8","#3a4a6c","#ffe0c4",(.70,.47,.042,"#fffaf0","#ffd9a0",.36,.60),0,"#ffe9d8"),
"1000":([(0,"#2f86dc"),(.5,"#7cbcf2"),(1,"#d9f0fb")],"#8fb4d2","#2b5a63","#e6f4fa",(.52,.16,.034,"#ffffff","#fff6d8",.30,.42),0,"#ffffff"),
"1400":([(0,"#2478d2"),(.5,"#66aeec"),(1,"#cfeafa")],"#7fa9cb","#255a55","#dcf0f8",(.30,.13,.034,"#ffffff","#fffbe6",.26,.38),0,"#ffffff"),
"1730":([(0,"#3f7fc4"),(.5,"#a8c3dc"),(.85,"#ffe0a8"),(1,"#ffd28f")],"#b39f9f","#3d4a4a","#ffe3b8",(.22,.40,.042,"#fffbe8","#ffd485",.38,.60),0,"#fff0d6"),
"1915":([(0,"#3a3a7c"),(.4,"#a0527f"),(.75,"#f77e62"),(1,"#ffc27a")],"#8e5378","#2b2148","#ff9f7c",(.17,.575,.060,"#fff0c8","#ffa066",.40,.62),.05,"#ff9b85"),
"2030":([(0,"#131a45"),(.5,"#38366f"),(.85,"#8d5b86"),(1,"#c98389")],"#54497c","#15163a","#8b6791",(.12,.66,0,"#ffffff","#e98a8a",.32,.35),.55,"#6b5588"),
"2200":([(0,"#050919"),(.5,"#0c1a3a"),(1,"#1d3a62")],"#22395f","#060c20","#2b4a75",(.78,.20,.030,"#f3f6ff","#9fbcff",.20,.36),1.0,"#233a62")}
def lake():
    x=np.arange(w)/w; HZ=.665
    ridges=[(.50,.150,11,2.2,8),(.545,.105,23,2.9,8),(.59,.075,37,3.6,7),(.628,.045,51,5.0,7)]; tops=[b-a*np.abs(noise1(x,s,o,f))**.9*1.0+a*.25 for b,a,s,f,o in ridges]
    r=np.random.default_rng(9); trees=np.full(w,.668)
    for cx in np.concatenate([r.uniform(-.02,.30,120),r.uniform(.72,1.02,120)]):   # pines on both shores
        k=min(1,abs(cx-.51)*2.1); Ht=(.05+.16*k**2.4)*r.uniform(.6,1.15); Wt=Ht*h/w*r.uniform(.20,.27); a=max(0,int((cx-Wt)*w)); b=min(w,int((cx+Wt)*w)+1)
        if b<=a: continue
        q=np.abs(x[a:b]-cx)/Wt; saw=.16*np.abs(((q*4)%1)-.5); trees[a:b]=np.minimum(trees[a:b],.672-Ht*np.clip(1-q-saw,0,1)**1.05)
    for at in TIMES:
        sky,far,near,mist,sun,st,cl=LAKE[at]; img=ramp(v/HZ,sky); img=stars(img,st); img=disc(img,*sun); img=clouds(img,cl,.42,8,.24,.10); img=clouds(img,cl,.30,14,.40,.06)
        F,N,M=hexc(far),hexc(near),hexc(mist); lit=max(-1,min(1,(sun[0]-.5)*3))
        for i,t in enumerate(tops):
            d=v-t[None,:]; m=np.clip(d*h/1.2+.5,0,1)[...,None]; k=i/4; col=F*(1-k)+N*k
            slope=np.convolve(np.pad(np.gradient(t)*w,8,"edge"),np.ones(17)/17,"valid"); dd=np.clip(d,0,1); q=np.clip(((u+dd*(.55 if lit>0 else -.55)*np.sign(noise1(x,120+i,2,9))[None,:]*0+dd*.42*np.sin(u*37+i*2))*w).astype(int),0,w-1); nz=noise1(x,70+i,6,16)*.5+noise1(x,75+i,4,60)*.18; sh=np.clip(slope[q]*lit*.8+nz[q]*.34,-.32,.36)[...,None]*np.exp(-dd/.12)[...,None]*(1-k*.6)
            snow=np.clip((.33+.02*i-v+noise1(x,90+i,7,20)[None,:]*.02)*30,0,1)[...,None]*(1 if i<2 else 0)*np.clip(M*1.1,0,1)*.55
            c=col*(1+sh)+snow*(.75+sh); f=np.clip(d/.16,0,1)[...,None]*(1-k)*.55; img=img*(1-m)+(c*(1-f)+M*f)*m
        d=v-trees[None,:]; m=np.clip(d*h/1.1+.5,0,1)[...,None]; img=img*(1-m)+(N*.62)*m
        # the water: the upper part upside down, softened and rippled
        n=int(HZ*h); src=img[:n][::-1]; wh=h-n; yy=np.arange(wh); rip=np.sin(yy[:,None]*.9*(1-yy[:,None]/wh*.55)+3*np.sin(X[:wh]/w*9))*(.6+yy[:,None]/wh*9)+4*noise1(u[:wh]*1.0,33,4,6)*(yy[:,None]/wh)*4
        ix=np.clip(X[:wh]+rip,0,w-1).astype(int); iy=np.clip((yy*1.32).astype(int),0,n-1)[:,None]; refl=src[iy,ix]
        refl=np.stack([np.asarray(Image.fromarray((np.clip(refl[...,c],0,1)*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2.2))) for c in range(3)],-1).astype(np.float32)/255
        dp=(yy/wh)[:,None,None]; body=refl*(.80-.22*dp)+N*.30*dp+M*.05*(1-dp); gl=(np.clip(np.sin(yy[:,None]*.55+4*np.sin(X[:wh]/w*21))-.72,0,1)*np.exp(-((u[:wh]-sun[0])/(.05+.10*dp[...,0]))**2)*(sun[2]>0)*1.4)[...,None]*hexc(sun[3]); img[n:]=body+gl
        sh=np.exp(-np.abs(v-HZ)*h/5)[...,None]*.35; img=img*(1-sh)+M*sh*(1-np.clip((np.abs(u-.5)-.18)*5,0,1))[...,None]+img*sh*np.clip((np.abs(u-.5)-.18)*5,0,1)[...,None]
        save(img,"Lake",at)
# ---- a city by the water, whose windows light up
CITY={"0545":([(0,"#25305f"),(.55,"#8a6f9d"),(1,"#ffb79a")],"#8e7ba0","#2b2c55",.45,(.80,.66,0,"#ffffff","#ffb38a",.30,.5),.2,"#d79fb0"),
"0715":([(0,"#6a9ad8"),(.55,"#c5d3e8"),(1,"#ffe2bf")],"#bcb3c6","#5a6484",.10,(.78,.50,.045,"#fffaf0","#ffdca6",.34,.55),0,"#fff0e2"),
"1000":([(0,"#3a93e4"),(.55,"#93caf5"),(1,"#e4f4fc")],"#b5cde0","#5d7c98",0,(.60,.17,.036,"#ffffff","#fff6d8",.28,.4),0,"#ffffff"),
"1400":([(0,"#2d86dc"),(.55,"#7fbef2"),(1,"#dbf0fb")],"#a9c6dc","#527490",0,(.32,.14,.036,"#ffffff","#fffbe6",.26,.36),0,"#ffffff"),
"1730":([(0,"#4d8bcb"),(.55,"#c3cdd6"),(1,"#ffdca0")],"#cdb9ae","#6d6a78",.12,(.20,.42,.045,"#fffbe8","#ffd485",.36,.55),0,"#fff1da"),
"1915":([(0,"#423f84"),(.5,"#b85d85"),(1,"#ffae72")],"#a8648a","#3a2a58",.55,(.16,.58,.062,"#fff0c8","#ffa066",.40,.55),.05,"#ffa48c"),
"2030":([(0,"#161d4b"),(.55,"#443f7c"),(1,"#b0718e")],"#5b4f86","#1d1c45",.9,(.10,.70,0,"#ffffff","#e98a8a",.30,.32),.4,"#75609a"),
"2200":([(0,"#050919"),(.6,"#101d42"),(1,"#2a3b6e")],"#28335f","#0a0f28",1.0,(.82,.17,.030,"#f3f6ff","#9fbcff",.18,.34),.8,"#24335e")}
def city():
    HZ=.735
    def row(seed,lo,hi,wl,wh_,peak):
        r=np.random.default_rng(seed); x=-20; o=[]
        while x<w+20:
            bw=int(r.uniform(wl,wh_)); c=(x+bw/2)/w; e=np.exp(-((c-peak)/.23)**2); ht=int((lo+(hi-lo)*(r.uniform(.15,.65)+.55*e*r.uniform(.6,1)))*h); o.append((x,bw,ht,int(r.integers(0,5)),r.integers(0,1<<30))); x+=bw+int(r.uniform(-4,14))
        return o
    rows=[(row(3,.06,.30,38,92,.42),.0,5),(row(8,.05,.36,54,118,.62),.42,6),(row(15,.03,.20,70,150,.30),.80,7)]
    for at in TIMES:
        sky,far,near,li,sun,st,cl=CITY[at]; img=ramp(v/HZ,sky); img=stars(img,st,4,.45); img=disc(img,*sun); img=clouds(img,cl,.40,18,.20,.09); img=clouds(img,cl,.30,27,.36,.07); F,N=hexc(far),hexc(near); glow=np.zeros((h,w,3),np.float32); n=int(HZ*h); lit=(sun[0]-.5)*2
        for bs,k,win in rows:
            for x0,bw,ht,kind,sd in bs:
                r=np.random.default_rng(sd); a,b=max(0,x0),min(w,x0+bw); t=n-ht
                if b<=a: continue
                base=(F*(1-k)+N*k)*r.uniform(.94,1.07); g=np.linspace(0,1,n-t)[:,None,None]; col=base*(1-.10*g)+F*.16*g*(1-k); side=np.clip((np.arange(a,b)-x0)/bw,0,1)[None,:,None]; col=col*(1+.13*lit*(side-.5)*2*(1-li*.6)); 
                img[t:n,a:b]=np.broadcast_to(col,(n-t,b-a,3))
                if kind==0 and bw>50: # a step on top
                    s=int(bw*.22); q=int(ht*.10); img[t-q:t,a+s:b-s]=base*1.0
                elif kind==1: # an aerial
                    m=(a+b)//2; q=int(ht*.16); img[max(0,t-q):t,m-1:m+2]=base*.95
                    if li>.4: glow[max(0,t-q)-2:max(0,t-q)+2,m-2:m+3]=[1.2,.2,.2]
                elif kind==2: # a slanted roof
                    q=int(bw*.35); yy=np.arange(q)[:,None]; mk=(np.arange(a,b)-x0)[None,:]>=(q-yy)*bw/q; seg=img[t-q:t,a:b]; img[t-q:t,a:b]=np.where(mk[...,None],base,seg)
                # windows
                gx,gy=win+5+int(k*3),win+7+int(k*4); cols=max(1,(bw-14)//gx); rws=max(1,(ht-18)//gy); on=r.random((rws,cols))
                for i in range(rws):
                    y0=t+12+i*gy
                    if y0+win>n-6: break
                    for j in range(cols):
                        xx=x0+9+j*gx
                        if xx<0 or xx+win-1>=w: continue
                        if on[i,j]<li*.52: c=[(1.0,.80,.46),(1.0,.88,.66),(.80,.90,1.0)][int(on[i,j]*1000)%3]; f=.55+.45*k; img[y0:y0+win,xx:xx+win-1]=np.array(c)*f+img[y0,xx]*(1-f)*.5; glow[y0:y0+win,xx:xx+win-1]=np.array(c)*.5*f
                        else: img[y0:y0+win,xx:xx+win-1]=img[y0:y0+win,xx:xx+win-1]*(1-.10*(1-li*.5))+hexc(sky[1][1])*.10*(1-li)
            haze=np.exp(-np.clip(HZ-v,0,1)/.10)[...,None]*(.30*(1-k)); img[:n]=(img*(1-haze)+hexc(sky[-1][1])*haze)[:n]
        if li>.2:
            gl=np.stack([np.asarray(Image.fromarray((np.clip(glow[...,c],0,1)*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(9))) for c in range(3)],-1).astype(np.float32)/255; img+=gl*1.5*li
        wh=h-n; yy=np.arange(wh); src=img[:n][::-1]; rip=np.sin(yy[:,None]*.8+3*np.sin(X[:wh]/w*13))*(1+yy[:,None]/wh*10); ix=np.clip(X[:wh]+rip,0,w-1).astype(int); iy=np.clip((yy*1.7).astype(int),0,n-1)[:,None]; refl=src[iy,ix]
        refl=np.stack([np.asarray(Image.fromarray((np.clip(refl[...,c],0,1)*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur((2.5)))) for c in range(3)],-1).astype(np.float32)/255; dp=(yy/wh)[:,None,None]; img[n:]=refl*(.74-.18*dp)+N*.24*dp
        e=np.exp(-np.abs(v-HZ)*h/2.2)[...,None]*.6; img=img*(1-e)+N*.7*e; save(img,"City",at)
# ---- the Nexos ribbons through the day
def mixs(a,b,t): return "#%02x%02x%02x"%tuple(int(round(255*z)) for z in np.clip(hexc(a)*(1-t)+hexc(b)*t,0,1))
D=([(0,"#dff6f3"),(.45,"#a9dcf5"),(1,"#7db7f5")],[[(0,"#c9fbe9"),(.4,"#5fdcc9"),(1,"#1c8fd6")],[(0,"#b5e7ff"),(.45,"#4fa6f7"),(1,"#3557d8")],[(0,"#fff0d9"),(.4,"#ffb98a"),(1,"#e0628a")],[(0,"#d3dcff"),(.5,"#7f8cf5"),(1,"#4338b8")]],.20,.10)
G=([(0,"#ffe9c9"),(.5,"#ffc79a"),(1,"#f79a86")],[[(0,"#fff3cf"),(.4,"#ffcf7a"),(1,"#e98457")],[(0,"#ffd9b8"),(.45,"#f59a72"),(1,"#c4507a")],[(0,"#ffe3e0"),(.4,"#ff8f8f"),(1,"#b03a7c")],[(0,"#f3d3ff"),(.5,"#b07ae0"),(1,"#5b34a8")]],.24,.12)
N_=([(0,"#070b18"),(.5,"#0b1a35"),(1,"#10264a")],[[(0,"#2f9c93"),(.35,"#125a6e"),(1,"#071a33")],[(0,"#2d6fd0"),(.4,"#1a3a86"),(1,"#0a1230")],[(0,"#c2607a"),(.3,"#5c2a5c"),(1,"#140c2c")],[(0,"#5a5fd6"),(.4,"#2c2a78"),(1,"#0c0a26")]],.45,.09)
def blend(A,B,t):
    st=lambda a,b:[(p*(1-t)+q*t,mixs(c,d,t)) for (p,c),(q,d) in zip(a,b)]; return st(A[0],B[0]),[st(a,b) for a,b in zip(A[1],B[1])],A[2]*(1-t)+B[2]*t,A[3]*(1-t)+B[3]*t
def flow():
    plan={"0545":blend(N_,G,.42),"0715":blend(G,D,.45),"1000":blend(G,D,.92),"1400":D,"1730":blend(D,G,.45),"1915":blend(G,N_,.12),"2030":blend(G,N_,.62),"2200":N_}
    for at in TIMES:
        sky,pal,shade,glow=plan[at]; r=np.random.default_rng(11); n=7; img=ramp(v*0.9+u*0.25,sky)
        for i in range(n):
            t=i/(n-1); base=0.26+0.72*t; a1,a2,a3=r.uniform(.05,.13),r.uniform(.02,.05),r.uniform(.008,.02); p=r.uniform(0,6.28,3)
            c=base+a1*np.sin(u*3.1+p[0]+i*.55)+a2*np.sin(u*7.3+p[1]-i*.3)+a3*np.sin(u*13+p[2])-0.16*(u-.5)*(1 if i%2 else -1); d=(v-c); m=np.clip(d*h/1.4+.5,0,1)[...,None]
            fold=np.clip(d/(.30+.1*np.sin(u*4+p[1])),0,1); col=ramp(fold*.85+.18*np.sin(u*2.6+p[2]+i)+.07,pal[i%len(pal)]); rim=np.exp(-np.clip(d,0,1)*h/9)[...,None]*glow; sh=np.exp(-np.clip(-d,0,1)*h/70)[...,None]*shade*(d<0)[...,None]; img=img*(1-sh); img=img*(1-m)+(col+rim)*m
        save(img,"Flow Day",at)
which=sys.argv[1:] or ["lake","city","flow"]
for k in which: globals()[k]()
for d in os.listdir(OUT):   # the night lasts from ten to four
    p=f"{OUT}/{d}/0400.jpg"
    if not os.path.islink(p): os.symlink("2200.jpg",p)
