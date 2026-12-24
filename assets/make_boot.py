"""The Nexos boot animation: four lights fly in, link up into the N, then a spark keeps running along it."""
import numpy as np, math, os, sys
from PIL import Image
S=400; SS=1; M=150/320      # the finished mark is 150 px, the same size the desktop's startup animation picks up
OUT=__import__("os").path.dirname(__import__("os").path.dirname(__import__("os").path.abspath(__file__)))+"/overlay/usr/share/plymouth/themes/nexos/"
for f in os.listdir(OUT):
    if f.endswith(".png"): os.remove(OUT+f)
Y,X=np.mgrid[0:S,0:S].astype(np.float32); C=S/2
P=[(C+(x-160)*M,C+(y-160)*M) for x,y in((60,260),(60,60),(260,260),(260,60))]
COL=[np.array(c)/255 for c in((56,200,224),(92,242,200),(122,107,255),(56,168,255))]; LINE=np.array((79,182,255))/255
W=46*M/2; R=38*M
def seg(a,b):
    ax,ay=a; bx,by=b; dx,dy=bx-ax,by-ay; L=dx*dx+dy*dy+1e-6; t=np.clip(((X-ax)*dx+(Y-ay)*dy)/L,0,1); return np.hypot(X-ax-t*dx,Y-ay-t*dy)
def aa(d,r): return np.clip(r-d+.5,0,1)
class F:
    def __init__(s): s.c=np.zeros((S,S,3),np.float32); s.a=np.zeros((S,S),np.float32); s.g=np.zeros((S,S,3),np.float32)
    def over(s,col,m): s.c=s.c*(1-m[...,None])+np.array(col,np.float32)*m[...,None]; s.a=s.a+m*(1-s.a)
    def glow(s,col,x,y,r,k): d=np.hypot(X-x,Y-y); s.g+=np.exp(-(d/r)**2)[...,None]*np.array(col,np.float32)*k
    def save(s,n):
        g=np.clip(s.g,0,1.5); ga=np.clip(g.max(2),0,1); a=1-(1-s.a)*(1-ga); c=s.c+g*(1-s.a[...,None]*.35); c=np.where(a[...,None]>1e-3,c/np.maximum(a,1e-3)[...,None],0)
        edge=np.clip((S/2-np.maximum(np.abs(X-C),np.abs(Y-C)))/24,0,1); a=a*edge; a[a<.006]=0; c[a==0]=0
        Image.fromarray((np.clip(np.dstack([c,a]),0,1)*255).astype(np.uint8),"RGBA").save(OUT+n,optimize=True)
LEN=[200*M,282.84*M,200*M]; TOT=sum(LEN); CUM=[0,LEN[0]/TOT,(LEN[0]+LEN[1])/TOT,1]
def along(t):
    for i in range(3):
        if t<=CUM[i+1] or i==2:
            k=(t-CUM[i])/(CUM[i+1]-CUM[i]); return P[i][0]+(P[i+1][0]-P[i][0])*k,P[i][1]+(P[i+1][1]-P[i][1])*k
def lines(f,t,o=.70):
    m=np.zeros((S,S),np.float32)
    for i in range(3):
        if t>CUM[i]: m=np.maximum(m,aa(seg(P[i],along(min(t,CUM[i+1]))),W))
    f.over(LINE,m*o)
def nodes(f,s=(1,1,1,1),bright=(0,0,0,0)):
    for i in range(4):
        if s[i]>0: f.over(COL[i]*(1-bright[i])+bright[i],aa(np.hypot(X-P[i][0],Y-P[i][1]),R*s[i])*min(1,s[i]*3))
eo=lambda t:1-(1-min(1,max(0,t)))**3
N1,N2,N3=30,22,12       # fly in, link up, settle  (25 frames a second)
k=0
for n in range(N1):
    f=F(); t=(n+1)/N1
    for i in range(4):
        q=eo((t*1.25-i*.07)); ang=[2.6,3.9,.3,5.4][i]+(1-q)*2.7; rad=(1-q)*250; x,y=P[i][0]+math.cos(ang)*rad,P[i][1]+math.sin(ang)*rad
        for j in range(7):
            qq=eo((t-.014*j)*1.25-i*.07); an=[2.6,3.9,.3,5.4][i]+(1-qq)*2.7; rr=(1-qq)*250; f.glow(COL[i],P[i][0]+math.cos(an)*rr,P[i][1]+math.sin(an)*rr,15-j*1.2,.5*(1-j/7)*(1-.55*q)*min(1,t*5))
        s=.32+.68*max(0,(q-.72)/.28); f.over(COL[i]*.6+.4*(1-q)+COL[i]*.4*q,aa(np.hypot(X-x,Y-y),R*s)*min(1,t*4))
        if q>.96: f.glow(COL[i],*P[i],34,.32*(1-(q-.96)/.04))
    f.save(f"i{k}.png"); k+=1
for n in range(N2):
    f=F(); t=(n+1)/N2; e=t*t*(3-2*t); lines(f,e); x,y=along(e); b=[max(0,1-abs(e-CUM[i])*7)*.6 for i in range(4)]; nodes(f,[1+.22*v for v in b],b); f.glow((.75,.95,1),x,y,24,.95*(1-.6*(t>.96))); f.glow((.4,.75,1),x,y,60,.28); f.save(f"i{k}.png"); k+=1
for n in range(N3):
    f=F(); t=(n+1)/N3; f.glow((.32,.62,1),C,C,40+115*t,.42*(1-t)); lines(f,1); d=1+.10*math.sin(t*math.pi)*(1-t); nodes(f,[d]*4,[.5*(1-t)**2]*4); f.save(f"i{k}.png"); k+=1
INTRO=k; L=40
for n in range(L):      # the running light, a perfect loop
    f=F(); t=n/L; lines(f,1); b=[max(0,1-abs(t*1.3-.1-CUM[i])*7)*.55 for i in range(4)]; nodes(f,[1+.12*v for v in b],b); p=t*1.3-.1
    if 0<=p<=1: x,y=along(p); fade=min(1,p*8,(1-p)*8); f.glow((.8,.97,1),x,y,15,.75*fade); f.glow((.4,.75,1),x,y,44,.22*fade)
    f.save(f"l{n}.png")
f=F(); lines(f,1); nodes(f); f.save("mark.png")
# progress bar
def bar(w,h,fn,n):
    im=Image.new("RGBA",(w*4,h*4)); from PIL import ImageDraw
    m=Image.new("L",(w*4,h*4)); ImageDraw.Draw(m).rounded_rectangle([0,0,w*4-1,h*4-1],h*2,fill=255); x=np.linspace(0,1,w*4); c=np.stack(fn(x),1); a=np.repeat(c[None],h*4,0); im=Image.fromarray((a*255).astype(np.uint8),"RGBA"); im.putalpha(Image.fromarray((np.asarray(m)/255*np.asarray(im)[...,3]).astype(np.uint8))); im.resize((w,h),Image.LANCZOS).save(OUT+n)
bar(240,5,lambda x:(x*0+1,x*0+1,x*0+1,x*0+.16),"track.png")
def aur(x):
    a,b,c=np.array((92,242,200))/255,np.array((56,168,255))/255,np.array((122,107,255))/255; k=x[:,None]; r=np.where(k<.5,a+(b-a)*k*2,b+(c-b)*(k-.5)*2); return r[:,0],r[:,1],r[:,2],x*0+1
bar(240,5,aur,"fill.png"); bar(300,38,lambda x:(x*0+1,x*0+1,x*0+1,x*0+.13),"entry.png"); Image.new("RGBA",(8,8)).save(OUT+"none.png")
from PIL import ImageDraw
d=Image.new("RGBA",(40,40)); ImageDraw.Draw(d).ellipse([2,2,37,37],fill=(255,255,255,255)); d.resize((10,10),Image.LANCZOS).save(OUT+"dot.png")
print(INTRO,L,sum(os.path.getsize(OUT+f) for f in os.listdir(OUT))//1024,"KB")
