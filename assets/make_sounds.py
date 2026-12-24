"""Nexos sounds, synthesised from sine waves."""
import numpy as np, subprocess, wave
R=48000
def note(f,t,dur,a=.2,att=.02,dec=1.4,harm=((1,1),(2,.32),(3,.12),(4.02,.06)),pan=0):
    n=int(R*dur); x=np.arange(n)/R; e=np.clip(x/att,0,1)*np.exp(-x/dec); s=sum(g*np.sin(2*np.pi*f*h*x+h) for h,g in harm)*e*a
    s*=1-np.clip((x-(dur-.25))/.25,0,1); return t,np.stack([s*np.cos((pan+1)*np.pi/4),s*np.sin((pan+1)*np.pi/4)],1)
def mix(notes,dur,verb=.35):
    b=np.zeros((int(R*dur),2))
    for t,s in notes:
        i=int(t*R); s=s[:len(b)-i]; b[i:i+len(s)]+=s
    rng=np.random.default_rng(1); n=int(R*1.6); ir=rng.normal(0,1,(n,2))*np.exp(-np.arange(n)/R/.42)[:,None]; ir=np.cumsum(ir,0)*.02+ir*.25; ir-=ir.mean(0)
    L=len(b)+n; w=np.stack([np.fft.irfft(np.fft.rfft(b[:,c],L)*np.fft.rfft(ir[:,c],L),L)[:len(b)] for c in (0,1)],1); w/=np.abs(w).max()+1e-9
    o=b/np.abs(b).max()+verb*w; o*=np.clip((len(o)-np.arange(len(o)))/(R*.4),0,1)[:,None]; return o/np.abs(o).max()*.72
def save(n,o):
    with wave.open(n+".wav","wb") as f: f.setnchannels(2);f.setsampwidth(2);f.setframerate(R);f.writeframes((o*32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg","-y","-loglevel","error","-i",n+".wav","-c:a","libvorbis","-q:a","5","sounds/"+n+".oga"],check=True); import os; os.remove(n+".wav")
# four notes, one per dot of the logo, opening into a soft chord
s=[note(293.66,.00,1.8,.20,pan=-.6),note(440.0,.17,1.8,.20,pan=.5),note(587.33,.34,2.0,.20,pan=-.3),note(739.99,.51,2.4,.22,pan=.4)]
s+=[note(f,.60,3.2,.15,att=.35,dec=1.7,pan=p) for f,p in ((146.83,0),(220,-.4),(369.99,.4),(554.37,-.2),(880,.3))]
save("startup",mix(s,4.0,.5))
save("notify",mix([note(880,0,.7,.2,.005,.22),note(1174.66,.09,.9,.2,.005,.3)],1.2,.2)); save("volume",mix([note(660,0,.18,.2,.002,.04)],.25,.05))
save("trash",mix([note(196,0,.3,.2,.004,.06),note(146.8,.07,.4,.2,.004,.09)],.6,.15)); save("screenshot",mix([note(1400,0,.06,.2,.001,.012),note(900,.07,.09,.2,.001,.02)],.3,.1))
