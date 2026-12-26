"""Nesu's orb: two layers of soft light that turn against each other. Original artwork, made with numbers."""
import numpy as np
from PIL import Image
N=240; y,x=np.mgrid[0:N*2,0:N*2]/(N*2-1)*2-1; r=np.hypot(x,y); a=np.arctan2(y,x)
C={"mint":(24,224,178),"blue":(47,125,246),"violet":(138,84,245),"rose":(255,92,140),"sky":(90,200,255)}
def layer(lobes,name,core):
    rgb=np.zeros((N*2,N*2,3)); w=np.zeros((N*2,N*2))
    for c,ang,dist,size,p in lobes:
        cx,cy=np.cos(ang)*dist,np.sin(ang)*dist; d=np.hypot(x-cx,y-cy)/size; g=np.exp(-d**2*2.2)*p
        rgb+=np.array(C[c])[None,None,:]*g[...,None]; w+=g
    rgb/=np.maximum(w,1e-6)[...,None]
    edge=np.clip((.93-r)/.05,0,1); al=np.clip(w,0,1)**.8*edge*core
    im=Image.fromarray(np.dstack([np.clip(rgb,0,255),al*255]).astype("uint8"),"RGBA").resize((N,N),Image.LANCZOS); im.save(f"logo/{name}.png",optimize=True)
t=2*np.pi
layer([("mint",0,.52,.78,1),("blue",t*.27,.5,.8,1),("violet",t*.52,.52,.8,1),("rose",t*.78,.55,.62,.95),("blue",0,0,.7,.7)],"orb-a",1)
layer([("sky",t*.1,.45,.42,.75),("rose",t*.45,.5,.36,.6),("mint",t*.75,.5,.4,.7)],"orb-b",.85)
# the glass on top: a bright rim and a highlight
rim=np.exp(-((r-.875)/.045)**2)*.5*(.55+.45*np.sin(-a+.6)); hi=np.exp(-(((x+.28)/.42)**2+((y+.52)/.2)**2)*1.6)*.55; low=np.exp(-(((x-.1)/.6)**2+((y-.72)/.16)**2)*1.5)*.18
al=np.clip(rim+hi+low,0,1)*np.clip((.93-r)/.05,0,1)
Image.fromarray(np.dstack([np.full((N*2,N*2,3),255),al*255]).astype("uint8"),"RGBA").resize((N,N),Image.LANCZOS).save("logo/orb-c.png",optimize=True)
