"""Nexos app icons and symbols. All drawn here from simple shapes; original designs."""
import math, os
OUT="icons"; os.makedirs(OUT+"/apps",exist_ok=True); os.makedirs(OUT+"/sym",exist_ok=True); os.makedirs(OUT+"/places",exist_ok=True); os.makedirs(OUT+"/mimes",exist_ok=True)
def squircle(c=256,a=226,n=5.0):
    pts=[]
    for i in range(96):
        t=2*math.pi*i/96; ct,st=math.cos(t),math.sin(t)
        pts.append((c+a*math.copysign(abs(ct)**(2/n),ct),c+a*math.copysign(abs(st)**(2/n),st)))
    d="M%.1f %.1f"%pts[0]
    for i in range(96):   # smooth closed Catmull-Rom
        p0,p1,p2,p3=pts[i-1],pts[i],pts[(i+1)%96],pts[(i+2)%96]
        d+="C%.1f %.1f %.1f %.1f %.1f %.1f"%(p1[0]+(p2[0]-p0[0])/6,p1[1]+(p2[1]-p0[1])/6,p2[0]-(p3[0]-p1[0])/6,p2[1]-(p3[1]-p1[1])/6,*p2)
    return d+"Z"
SQ=squircle()
def tile(name,c1,c2,body,defs="",angle=(0,0,0,1),rim=.35):
    x1,y1,x2,y2=angle
    svg=f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512"><defs>
<linearGradient id="bg" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}"><stop offset="0" stop-color="{c1}"/><stop offset="1" stop-color="{c2}"/></linearGradient>
<linearGradient id="rim" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity="{rim}"/><stop offset=".5" stop-color="#fff" stop-opacity=".04"/><stop offset="1" stop-color="#000" stop-opacity=".16"/></linearGradient>
<clipPath id="cl"><path d="{SQ}"/></clipPath>{defs}</defs>
<path d="{SQ}" fill="#000" opacity=".10" transform="translate(0 7)"/><path d="{SQ}" fill="#000" opacity=".10" transform="translate(0 3)"/>
<path d="{SQ}" fill="url(#bg)"/><g clip-path="url(#cl)">{body}</g><path d="{SQ}" fill="none" stroke="url(#rim)" stroke-width="5" transform="translate(256 256) scale(.989) translate(-256 -256)"/></svg>'''
    open(f"{OUT}/apps/{name}.svg","w").write(svg)
def lg(i,a,b,v="0,0,0,1"):
    x1,y1,x2,y2=v.split(","); return f'<linearGradient id="{i}" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}"><stop offset="0" stop-color="{a}"/><stop offset="1" stop-color="{b}"/></linearGradient>'
def sh(path,dy=8,o=.18): return f'<g transform="translate(0 {dy})" opacity="{o}">{path}</g>'
# --- the Nexos mark: four linked nodes that make an N
def mark(sw=46,r=38,node="#fff",line="#fff",lo=.82,s=1.0,cx=256,cy=256):
    k=100*s; A,B,C,D=(cx-k,cy+k),(cx-k,cy-k),(cx+k,cy+k),(cx+k,cy-k)
    l=f'<path d="M{A[0]} {A[1]}L{B[0]} {B[1]}L{C[0]} {C[1]}L{D[0]} {D[1]}" fill="none" stroke="{line}" stroke-opacity="{lo}" stroke-width="{sw*s}" stroke-linecap="round" stroke-linejoin="round"/>'
    return l+"".join(f'<circle cx="{x}" cy="{y}" r="{r*s}" fill="{node}"/>' for x,y in (A,B,C,D))
AUR='<radialGradient id="g1" cx=".15" cy=".1" r="1"><stop offset="0" stop-color="#5cf2c8"/><stop offset=".45" stop-color="#2aa9f4" stop-opacity=".9"/><stop offset="1" stop-color="#3b3fd8" stop-opacity="0"/></radialGradient>'
tile("nexos","#2f7df6","#4b35c9",f'<rect width="512" height="512" fill="url(#g1)"/>'+sh(mark(),9,.22)+mark(),AUR)
open("logo/nexos-mark.svg","w").write(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="96 96 320 320" width="320" height="320"><defs><linearGradient id="n" gradientUnits="userSpaceOnUse" x1="130" y1="130" x2="390" y2="390"><stop offset="0" stop-color="#5cf2c8"/><stop offset=".5" stop-color="#38a8ff"/><stop offset="1" stop-color="#7a6bff"/></linearGradient></defs>{mark(node="url(#n)",line="url(#n)",lo=.62)}</svg>')
open("logo/nexos-mark-white.svg","w").write(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="96 96 320 320" width="320" height="320">{mark()}</svg>')
# --- Files: an open tray with a card
f='<rect x="150" y="126" width="212" height="150" rx="18" fill="#fff"/><rect x="176" y="154" width="112" height="14" rx="7" fill="#9fc4ee"/><rect x="176" y="184" width="160" height="14" rx="7" fill="#cfe0f5"/>'
t='<path d="M104 236q0-22 22-22h66q12 0 18 10l10 16q6 10 18 10h148q22 0 22 22v104q0 24-24 24H128q-24 0-24-24z" fill="url(#t)"/>'
tile("nexos-files","#e9f3ff","#b9d8fb",f+sh(t,-6,.12)+t+'<circle cx="256" cy="326" r="15" fill="#fff" opacity=".95"/><path d="M200 326h112" stroke="#fff" stroke-width="10" stroke-linecap="round" opacity=".6"/>',lg("t","#4aa8ff","#1f63e0"))
# --- Store: a parcel with a down arrow in a ring of dots
b='<path d="M160 214h192l18 150q3 28-26 28H168q-29 0-26-28z" fill="#fff"/><path d="M206 214v-26a50 50 0 0 1 100 0v26" fill="none" stroke="#fff" stroke-width="20" stroke-linecap="round"/>'
tile("nexos-store","#3fd6b3","#0c8fb4",sh(b,10,.16)+b+'<path d="M256 252v82m-34-32 34 34 34-34" fill="none" stroke="url(#a)" stroke-width="22" stroke-linecap="round" stroke-linejoin="round"/>',lg("a","#17b99b","#0c7fb0"))
# --- Settings: three sliders
def sl(y,x,c): return f'<rect x="116" y="{y-9}" width="280" height="18" rx="9" fill="#fff" opacity=".35"/><rect x="116" y="{y-9}" width="{x-116}" height="18" rx="9" fill="{c}"/><circle cx="{x}" cy="{y+5}" r="31" fill="#000" opacity=".2"/><circle cx="{x}" cy="{y}" r="31" fill="#fff"/><circle cx="{x}" cy="{y}" r="11" fill="{c}"/>'
tile("nexos-settings","#6d7a92","#363f54",sl(166,320,"#5cf2c8")+sl(256,196,"#4fb0ff")+sl(346,280,"#ffb35c"))
# --- Launcher: 3x3 colour dots
cs=["#ff7a6b","#ffb84d","#ffe066","#5fe08a","#3fd6c8","#4fb0ff","#6f86ff","#a77bff","#ff7ab8"]
tile("nexos-launcher","#fbfcff","#d5dcea","".join(f'<rect x="{128+i%3*92}" y="{128+i//3*92}" width="72" height="72" rx="22" fill="{c}"/>' for i,c in enumerate(cs)))
# --- Terminal
tile("nexos-terminal","#2b3245","#10141f",'<rect y="0" width="512" height="112" fill="#fff" opacity=".07"/><path d="M130 190l66 62-66 62" fill="none" stroke="#5cf2c8" stroke-width="28" stroke-linecap="round" stroke-linejoin="round"/><rect x="232" y="300" width="132" height="26" rx="13" fill="#e8eefc"/>')
# --- Text editor
p='<path d="M150 104h156l66 66v216q0 22-22 22H150q-22 0-22-22V126q0-22 22-22z" fill="#fff"/><path d="M306 104l66 66h-44q-22 0-22-22z" fill="#d9e2f2"/>'
pen='<g transform="rotate(40 330 330)"><rect x="308" y="212" width="44" height="150" rx="8" fill="#ffb84d"/><rect x="308" y="212" width="44" height="26" rx="8" fill="#ff7a6b"/><path d="M308 362h44l-22 44z" fill="#ffe3b8"/><path d="M322 390h16l-8 16z" fill="#333c52"/></g>'
tile("nexos-text","#ffd66b","#ff9a3d",sh(p,9,.14)+p+"".join(f'<rect x="164" y="{y}" width="{w}" height="14" rx="7" fill="#c3cee2"/>' for y,w in ((196,140),(230,172),(264,120),(298,90)))+sh(pen,6,.15)+pen)
# --- Photos
m='<circle cx="348" cy="168" r="38" fill="#fff3c2"/><path d="M40 402l130-170q16-20 32 0l78 102 40-46q14-16 28 0l132 150v40H40z" fill="#fff" opacity=".95"/><path d="M40 440l130-150q16-18 32 0l110 150z" fill="#bff3e4"/>'
tile("nexos-photos","#5fb8ff","#7a5cf5",m)
# --- Video
pl='<path d="M206 170q0-22 20-11l128 78q18 11 0 22l-128 78q-20 11-20-11z" fill="#fff"/>'
tile("nexos-video","#ff7f6b","#d5336b",'<g fill="#fff" opacity=".28">'+"".join(f'<rect x="{x}" y="{y}" width="34" height="44" rx="10"/>' for x in (62,416) for y in (96,172,248,324,400))+'</g>'+sh(pl,9,.16)+pl)
# --- Calculator
k="".join(f'<rect x="{138+i%4*62}" y="{236+i//4*62}" width="50" height="50" rx="16" fill="{"#ffa53d" if i%4==3 else "#eef2fa"}"/>' for i in range(12))
tile("nexos-calculator","#56617a","#272e3e",'<rect x="138" y="116" width="236" height="92" rx="22" fill="#141926"/><path d="M286 180h60" stroke="#5cf2c8" stroke-width="16" stroke-linecap="round"/>'+k)
# --- Activity monitor
tile("nexos-monitor","#1f2a40","#0c1220",'<g stroke="#fff" stroke-opacity=".08" stroke-width="4">'+"".join(f'<path d="M0 {y}H512M{y} 0V512"/>' for y in range(76,512,60))+'</g><path d="M40 288h92l34-92 52 172 44-232 40 152h28l22-46 26 46h94" fill="none" stroke="url(#l)" stroke-width="22" stroke-linejoin="round" stroke-linecap="round"/>','<linearGradient id="l" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#5cf2c8"/><stop offset="1" stop-color="#4fb0ff"/></linearGradient>')
# --- Android apps (a phone with app tiles), Windows apps (a window with a gear of dots)
ph='<rect x="166" y="92" width="180" height="328" rx="36" fill="#0f1a22"/><rect x="178" y="104" width="156" height="304" rx="26" fill="url(#s)"/><rect x="230" y="116" width="52" height="12" rx="6" fill="#0f1a22"/>'
tile("nexos-android","#a8ec7d","#2fae6b",sh(ph,10,.16)+ph+"".join(f'<rect x="{196+i%2*66}" y="{168+i//2*66}" width="54" height="54" rx="16" fill="#fff" opacity="{.95 if i in(0,3,4) else .6}"/>' for i in range(6)),lg("s","#38c98a","#127a72"))
wn='<rect x="104" y="136" width="304" height="240" rx="26" fill="#fff"/><path d="M104 190v-28q0-26 26-26h252q26 0 26 26v28z" fill="#2c4a86"/><circle cx="136" cy="163" r="9" fill="#ff7a6b"/><circle cx="162" cy="163" r="9" fill="#ffd04d"/><circle cx="188" cy="163" r="9" fill="#5fe08a"/>'
tile("nexos-windows","#7fc3ff","#3d63e0",sh(wn,10,.16)+wn+'<path d="M206 244l-42 40 42 40M306 244l42 40-42 40M276 234l-40 100" fill="none" stroke="#4f7bea" stroke-width="20" stroke-linecap="round" stroke-linejoin="round"/>')
# --- Install, Screenshot, Welcome, Trash
d1='<rect x="112" y="276" width="288" height="112" rx="28" fill="#fff"/><circle cx="352" cy="332" r="14" fill="#38c98a"/><rect x="144" y="325" width="120" height="14" rx="7" fill="#c9d5e8"/>'
tile("nexos-install","#5a78ff","#2b2fa8",sh(d1,9,.16)+d1+'<path d="M256 104v116m-46-44 46 46 46-46" fill="none" stroke="#fff" stroke-width="28" stroke-linecap="round" stroke-linejoin="round"/>')
tile("nexos-screenshot","#ff9ac0","#b04be0",'<g fill="none" stroke="#fff" stroke-width="24" stroke-linecap="round" stroke-linejoin="round"><path d="M136 200v-40q0-24 24-24h40M312 136h40q24 0 24 24v40M376 312v40q0 24-24 24h-40M200 376h-40q-24 0-24-24v-40"/></g><circle cx="256" cy="256" r="52" fill="#fff"/>')
tile("nexos-welcome","#ffcf6b","#ff6b81",'<path d="M256 118l26 92 92 26q18 6 0 14l-92 26-26 92q-6 18-14 0l-26-92-92-26q-18-6 0-14l92-26 26-92q6-18 14 0z" fill="#fff"/><circle cx="376" cy="142" r="18" fill="#fff" opacity=".85"/><circle cx="142" cy="376" r="13" fill="#fff" opacity=".7"/>')
zp='<rect x="140" y="120" width="232" height="272" rx="30" fill="#fff"/><g fill="#e0a458"><rect x="238" y="120" width="18" height="18"/><rect x="256" y="138" width="18" height="18"/><rect x="238" y="156" width="18" height="18"/><rect x="256" y="174" width="18" height="18"/><rect x="238" y="192" width="18" height="18"/><rect x="256" y="210" width="18" height="18"/></g><rect x="230" y="240" width="52" height="84" rx="16" fill="#b9732f"/><rect x="245" y="284" width="22" height="26" rx="8" fill="#fff"/>'
tile("nexos-archive","#f2c078","#c98a3d",sh(zp,9,.15)+zp)
# --- 1.5: Emoji, Clipboard, Calendar, Notes, Reminders, Camera, Voice Memos, Backups, Share, Phone screen, Passwords, Transfer
tile("nexos-emoji","#ffe27a","#ffb02e",'<ellipse cx="190" cy="214" rx="24" ry="34" fill="#5a3410"/><ellipse cx="322" cy="214" rx="24" ry="34" fill="#5a3410"/><circle cx="198" cy="202" r="9" fill="#fff"/><circle cx="330" cy="202" r="9" fill="#fff"/><path d="M150 286q106 26 212 0-10 108-106 108t-106-108z" fill="#5a3410"/><path d="M194 366q62-34 124 0-24 28-62 28t-62-28z" fill="#ff7a6b"/><circle cx="116" cy="276" r="26" fill="#ff8f5c" opacity=".55"/><circle cx="396" cy="276" r="26" fill="#ff8f5c" opacity=".55"/>')
c='<rect x="130" y="118" width="252" height="292" rx="34" fill="#fff"/><rect x="194" y="88" width="124" height="66" rx="26" fill="#2c3a5c"/><circle cx="256" cy="120" r="11" fill="#8fb6ff"/>'
tile("nexos-clips","#7f9dff","#4c3fd1",'<rect x="162" y="150" width="252" height="292" rx="34" fill="#fff" opacity=".28"/>'+sh(c,9,.16)+c+'<rect x="172" y="196" width="168" height="18" rx="9" fill="#6f86ff"/><rect x="172" y="240" width="132" height="18" rx="9" fill="#c3cee2"/><rect x="172" y="284" width="168" height="18" rx="9" fill="#c3cee2"/><rect x="172" y="328" width="92" height="18" rx="9" fill="#c3cee2"/>')
k="".join(f'<circle cx="{160+i%5*48}" cy="{262+i//5*50}" r="13" fill="#c9d4e6"/>' for i in range(15) if i!=7)
c='<rect x="104" y="112" width="304" height="300" rx="44" fill="#fff"/><path d="M104 196v-40q0-44 44-44h216q44 0 44 44v40z" fill="url(#c)"/><rect x="170" y="84" width="24" height="64" rx="12" fill="#fff"/><rect x="318" y="84" width="24" height="64" rx="12" fill="#fff"/>'
tile("nexos-calendar","#8ef0d2","#1ba7a0",sh(c,10,.16)+c+k+'<circle cx="256" cy="312" r="34" fill="#ff7a6b"/><path d="M241 312l11 11 20-22" fill="none" stroke="#fff" stroke-width="10" stroke-linecap="round" stroke-linejoin="round"/>',lg("c","#22c1ae","#0c8a98"))
c='<path d="M140 100h232q32 0 32 32v176l-104 104H140q-32 0-32-32V132q0-32 32-32z" fill="#fff"/><path d="M300 412v-72q0-32 32-32h72z" fill="#ffe3a3"/>'
tile("nexos-notes","#ffd76a","#f59a2c",sh(c,10,.16)+c+'<rect x="150" y="152" width="150" height="22" rx="11" fill="#f5a63c"/><rect x="150" y="206" width="212" height="15" rx="7" fill="#d5dcea"/><rect x="150" y="246" width="188" height="15" rx="7" fill="#d5dcea"/><rect x="150" y="286" width="116" height="15" rx="7" fill="#d5dcea"/>')
tile("nexos-reminders","#b79bff","#5b3fd6",'<circle cx="256" cy="256" r="136" fill="none" stroke="#fff" stroke-opacity=".28" stroke-width="30"/><path d="M256 120a136 136 0 1 1-128 90" fill="none" stroke="#fff" stroke-width="30" stroke-linecap="round"/><path d="M194 262l44 44 86-94" fill="none" stroke="#fff" stroke-width="34" stroke-linecap="round" stroke-linejoin="round"/>')
import math
bl="".join(f'<path d="M{256+math.cos(a)*112:.1f} {256+math.sin(a)*112:.1f}L{256+math.cos(a+1.85)*52:.1f} {256+math.sin(a+1.85)*52:.1f}" stroke="#0e1524" stroke-width="13" stroke-linecap="round"/>' for a in [i*math.pi/3 for i in range(6)])
tile("nexos-camera","#5d6b8c","#1d2436",'<circle cx="256" cy="264" r="150" fill="#000" opacity=".2"/><circle cx="256" cy="256" r="150" fill="#f4f7fc"/><circle cx="256" cy="256" r="118" fill="url(#o)"/>'+bl+'<circle cx="212" cy="206" r="17" fill="#fff" opacity=".85"/><circle cx="398" cy="118" r="17" fill="#ffb35c"/>','<linearGradient id="o" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#5cf2c8"/><stop offset=".5" stop-color="#3f8cff"/><stop offset="1" stop-color="#8b5cf6"/></linearGradient>')
tile("nexos-memos","#ff8f78","#d6336c","".join(f'<rect x="{x}" y="{256-h}" width="24" height="{2*h}" rx="12" fill="#fff" opacity="{o}"/>' for x,h,o in ((92,26,.7),(134,62,.85),(176,112,1),(218,72,1),(260,136,1),(302,88,1),(344,50,.9),(386,24,.7))))
dr='<rect x="112" y="296" width="288" height="104" rx="30" fill="#fff"/><circle cx="352" cy="348" r="13" fill="#38c98a"/><rect x="146" y="341" width="110" height="14" rx="7" fill="#c9d5e8"/>'
tile("nexos-backup","#46d5a5","#0f7f8c",sh(dr,9,.16)+dr+'<path d="M184 128a92 92 0 1 1-20 76" fill="none" stroke="#fff" stroke-width="24" stroke-linecap="round"/><path d="M176 84v52h52" fill="none" stroke="#fff" stroke-width="24" stroke-linecap="round" stroke-linejoin="round"/><path d="M256 140v52l34 22" fill="none" stroke="#fff" stroke-width="20" stroke-linecap="round" stroke-linejoin="round"/>')
pl='<path d="M398 116L112 236q-16 8 0 16l92 36 34 100q8 16 18 2l142-258q6-20 0-16z" fill="#fff"/><path d="M204 288l132-112-92 134-6 78z" fill="#bcd9ff"/>'
tile("nexos-share","#6fd0ff","#2b62e8",'<g fill="none" stroke="#fff" stroke-opacity=".3" stroke-width="16"><circle cx="256" cy="256" r="196"/><circle cx="256" cy="256" r="256"/></g>'+sh(pl,9,.16)+pl)
pc='<rect x="84" y="126" width="280" height="206" rx="28" fill="#fff"/><rect x="104" y="146" width="240" height="166" rx="14" fill="url(#q)"/><rect x="194" y="332" width="60" height="38" fill="#fff"/><rect x="156" y="364" width="136" height="20" rx="10" fill="#fff"/>'
pn='<rect x="300" y="204" width="122" height="216" rx="28" fill="#10182a"/><rect x="311" y="215" width="100" height="194" rx="19" fill="url(#p)"/><rect x="344" y="224" width="34" height="9" rx="4" fill="#10182a"/>'
tile("nexos-mirror","#9aa8ff","#5136c9",sh(pc,9,.16)+pc+sh(pn,8,.2)+pn,lg("q","#4fb0ff","#6f5cf5")+lg("p","#ffb35c","#ff6b81"))
# --- App Maker: three blocks being put together
def blk(x,y,w,c,h=92): return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="16" fill="{c}"/>'+"".join(f'<rect x="{x+20+k*56}" y="{y-20}" width="34" height="26" rx="8" fill="{c}"/>' for k in range(int((w-24)//56)))+f'<rect x="{x}" y="{y}" width="{w}" height="14" rx="7" fill="#fff" opacity=".28"/>'
bk=blk(112,304,144,"#4aa8ff")+blk(264,304,136,"#ffb32e")+blk(168,204,176,"#ff5d73"); st='<path d="M352 74l12 34 34 12-34 12-12 34-12-34-34-12 34-12z" fill="#fff"/><path d="M170 104l7 20 20 7-20 7-7 20-7-20-20-7 20-7z" fill="#fff" opacity=".85"/>'
tile("nexos-maker","#3a3f8f","#1b1c4a",sh(bk,10,.25)+bk+st)
# --- Games: a controller
gp='<path d="M164 176h184c58 0 84 44 94 112 9 62-6 92-40 92-30 0-46-24-66-52H176c-20 28-36 52-66 52-34 0-49-30-40-92 10-68 36-112 94-112z" fill="#fff"/>'
gd='<path d="M160 226h26v-26h30v26h26v30h-26v26h-30v-26h-26z" fill="#7a3df0"/><circle cx="342" cy="214" r="17" fill="#ff5d73"/><circle cx="374" cy="246" r="17" fill="#ffb32e"/><circle cx="310" cy="246" r="17" fill="#4aa8ff"/><circle cx="342" cy="278" r="17" fill="#2fc48d"/>'
tile("nexos-games","#ff6bb5","#7a3df0",sh(gp,12,.2)+gp+gd)
# --- Screen time: an hourglass
hg='<rect x="160" y="112" width="192" height="30" rx="15" fill="#fff"/><rect x="160" y="370" width="192" height="30" rx="15" fill="#fff"/><path d="M182 150h148v28c0 44-46 60-46 78s46 34 46 78v28H182v-28c0-44 46-60 46-78s-46-34-46-78z" fill="#fff" opacity=".5"/><path d="M206 196h100c-10 26-38 36-50 52-12-16-40-26-50-52z" fill="#fff"/><path d="M202 354c4-40 40-44 54-66 14 22 50 26 54 66z" fill="#fff"/>'
tile("nexos-screentime","#5ad1c8","#2467d8",sh(hg,9,.18)+hg)
# --- Characters: letters from around the world on keys
def cap(x,y,c,g): return f'<rect x="{x}" y="{y+10}" width="132" height="132" rx="32" fill="#000" opacity=".16"/><rect x="{x}" y="{y}" width="132" height="132" rx="32" fill="{c}"/>'+g
ch=cap(112,112,"#fff",'<path d="M212 200a34 34 0 1 0-8 26M144 196h68M176 146l22-16" fill="none" stroke="#2467d8" stroke-width="16" stroke-linecap="round" stroke-linejoin="round"/>')
ch+=cap(268,112,"#ffd96b",'<path d="M300 220h22c-16-14-24-28-24-46 0-24 16-38 36-38s36 14 36 38c0 18-8 32-24 46h22" fill="none" stroke="#5a3410" stroke-width="16" stroke-linecap="round" stroke-linejoin="round"/>')
ch+=cap(112,268,"#7ff0d2",'<path d="M206 306c-34-14-58 6-58 32s24 46 58 32M134 326h56M134 350h50" fill="none" stroke="#0d5c5a" stroke-width="16" stroke-linecap="round" stroke-linejoin="round"/>')
ch+=cap(268,268,"#fff",'<path d="M296 314h76M334 296v18M314 332c4 22 24 40 48 48M354 332c-4 22-24 40-48 48" fill="none" stroke="#7a3df0" stroke-width="15" stroke-linecap="round" stroke-linejoin="round"/>')
tile("nexos-characters","#5cc3ff","#4a3fd6",ch)
# --- Text in pictures, printing, storage
tx='<g fill="none" stroke="#fff" stroke-width="22" stroke-linecap="round" stroke-linejoin="round"><path d="M120 184v-28q0-36 36-36h28M328 120h28q36 0 36 36v28M392 328v28q0 36-36 36h-28M184 392h-28q-36 0-36-36v-28"/></g><rect x="156" y="206" width="200" height="30" rx="15" fill="#fff"/><rect x="156" y="252" width="140" height="30" rx="15" fill="#ffe27a"/><rect x="156" y="298" width="172" height="30" rx="15" fill="#fff"/>'
tile("nexos-text-from","#5ad1c8","#2467d8",tx)
pt='<rect x="160" y="96" width="192" height="120" rx="16" fill="#fff"/><rect x="96" y="184" width="320" height="168" rx="36" fill="#eef2fa"/><circle cx="364" cy="236" r="13" fill="#38c98a"/><rect x="152" y="284" width="208" height="140" rx="14" fill="#fff"/><rect x="180" y="316" width="152" height="16" rx="8" fill="#6f86ff"/><rect x="180" y="348" width="112" height="16" rx="8" fill="#c3cee2"/><rect x="180" y="380" width="136" height="16" rx="8" fill="#c3cee2"/>'
tile("nexos-print","#8fa3c8","#3c4a6e",sh(pt,10,.18)+pt)
so='<circle cx="256" cy="256" r="150" fill="#fff" opacity=".22"/><path d="M256 106a150 150 0 0 1 143 196L256 256z" fill="#ffd04d"/><path d="M399 302a150 150 0 0 1-218 84L256 256z" fill="#ff7a6b"/><path d="M181 386a150 150 0 0 1-70-168L256 256z" fill="#5cf2c8"/><circle cx="256" cy="256" r="62" fill="#4a3fd6"/>'
tile("nexos-storage","#8a7bff","#3d2fb8",sh(so,9,.18)+so)
ky='<circle cx="190" cy="226" r="78" fill="none" stroke="#fff" stroke-width="38"/><path d="M246 282l126 126M330 366l38-38M294 330l30-30" fill="none" stroke="#fff" stroke-width="36" stroke-linecap="round" stroke-linejoin="round"/>'
tile("nexos-passwords","#ffc65c","#c9702a",sh(ky,9,.18)+ky)
bx=lambda x:f'<rect x="{x}" y="176" width="126" height="160" rx="26" fill="#fff"/><rect x="{x+24}" y="204" width="78" height="54" rx="10" fill="#d8e6fb"/><circle cx="{x+63}" cy="300" r="12" fill="#38c98a"/>'
tile("nexos-transfer","#58c7ff","#3b45d6",sh(bx(76)+bx(310),9,.16)+bx(76)+bx(310)+'<path d="M196 128q60-44 120 0M316 128l-6-38M316 128l-38 6M316 384q-60 44-120 0M196 384l6 38M196 384l38-6" fill="none" stroke="#fff" stroke-width="20" stroke-linecap="round" stroke-linejoin="round"/>')
mo='<rect x="92" y="112" width="328" height="238" rx="32" fill="#fff"/><rect x="112" y="132" width="288" height="198" rx="18" fill="#0b1430"/><rect x="222" y="350" width="68" height="36" fill="#fff"/><rect x="180" y="378" width="152" height="22" rx="11" fill="#fff"/>'
tile("nexos-saver","#5868b8","#23285c",sh(mo,9,.18)+mo+'<path d="M112 270q70-70 144-20t144-26v88q0 18-18 18H130q-18 0-18-18z" fill="#3fc7b4"/><path d="M112 306q80-46 150-6t138-26v38q0 18-18 18H130q-18 0-18-18z" fill="#4b7ff2"/><path d="M322 160a34 34 0 1 0 38 48 30 30 0 0 1-38-48z" fill="#ffe3a3"/>')
def trash(name,full):
    inner='<path d="M178 168q30-46 66-14 28-44 60-6 34-10 34 26z" fill="#eaf1fb"/><path d="M206 168q14-34 42-14 20-22 44 14z" fill="#cbd9ec"/>' if full else ''
    open(f"{OUT}/apps/{name}.svg","w").write(f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512"><defs>{lg("b","#f6f9fe","#a9b8cf","0,0,1,0")}{lg("r","#ffffff","#c4d0e2")}</defs>
<ellipse cx="256" cy="452" rx="128" ry="14" fill="#000" opacity=".16"/>{inner}<path d="M138 168h236l-26 258q-3 26-30 26H194q-27 0-30-26z" fill="url(#b)" fill-opacity=".9"/>
<g stroke="#7d90ad" stroke-opacity=".45" stroke-width="13" stroke-linecap="round"><path d="M200 214l13 194M256 214v194M312 214l-13 194"/></g><rect x="120" y="148" width="272" height="34" rx="17" fill="url(#r)"/><rect x="120" y="148" width="272" height="34" rx="17" fill="none" stroke="#8598b5" stroke-opacity=".35" stroke-width="3"/></svg>''')
trash("nexos-trash",False); trash("nexos-trash-full",True)
# --- Folders and file types
def folder(name,glyph="",c=("#63b8ff","#2f82ee"),bk="#2369cf"):
    open(f"{OUT}/places/{name}.svg","w").write(f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512"><defs>{lg("f",*c)}</defs><path d="M44 132q0-34 34-34h104q16 0 26 12l20 24q8 10 24 10h182q34 0 34 34v40H44z" fill="{bk}"/>
<rect x="68" y="168" width="376" height="90" rx="16" fill="#fff" opacity=".85"/><path d="M40 222q0-30 30-30h372q30 0 30 30l-6 166q-2 34-36 34H82q-34 0-36-34z" fill="url(#f)"/><path d="M46 214q6-20 26-20h368q20 0 26 20" fill="none" stroke="#fff" stroke-opacity=".5" stroke-width="5" stroke-linecap="round"/><g fill="none" stroke="#fff" stroke-opacity=".8" stroke-width="20" stroke-linecap="round" stroke-linejoin="round">{glyph}</g></svg>''')
folder("folder"); folder("folder-open")
folder("user-home",'<path d="M196 312l60-54 60 54M212 302v58h88v-58"/>'); folder("folder-download",'<path d="M256 258v84m-36-34 36 36 36-36M212 372h88"/>')
folder("folder-documents",'<path d="M212 268h88M212 308h88M212 348h52"/>'); folder("folder-music",'<path d="M232 350v-84l64-14v80"/><circle cx="216" cy="350" r="15"/><circle cx="280" cy="334" r="15"/>')
folder("folder-pictures",'<rect x="196" y="258" width="120" height="96" rx="14"/><path d="M200 340l36-36 28 26 18-14 32 28"/>'); folder("folder-videos",'<path d="M232 268l62 40-62 40z"/>')
folder("user-desktop",'<rect x="196" y="258" width="120" height="78" rx="12"/><path d="M232 366h48"/>'); folder("folder-templates",'<path d="M206 262h100v84H206zM206 300h100"/>')
folder("folder-publicshare",'<circle cx="256" cy="282" r="22"/><path d="M208 362q0-42 48-42t48 42"/>'); folder("folder-remote",'<circle cx="256" cy="310" r="50"/><path d="M206 310h100M256 260q-34 50 0 100 34-50 0-100"/>')
def side(name,g): open(f"{OUT}/places/{name}.svg","w").write(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="512" height="512"><g fill="none" stroke="#7b93b8" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">{g}</g></svg>')
side("go-home",'<path d="M4 11l8-7 8 7M6 9.500V20h12V9.500M10 20v-5.500h4V20"/>'); side("computer",'<rect x="3" y="4.500" width="18" height="12" rx="2"/><path d="M8.500 20h7M12 16.500V20"/>')
side("document-open-recent",'<circle cx="12" cy="12" r="8.500"/><path d="M12 7v5.200l3.500 2"/>'); side("drive-harddisk",'<rect x="3" y="7" width="18" height="10" rx="2.500"/><path d="M6.500 12h7M17.200 12h.01"/>')
side("drive-removable-media",'<path d="M8 9V4h8v5M6.500 9h11v9a2 2 0 0 1-2 2h-7a2 2 0 0 1-2-2zM10.500 6.500h.01M13.500 6.500h.01"/>'); side("media-floppy",'<path d="M4 6a2 2 0 0 1 2-2h10l4 4v10a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2zM8 4v5h7V4M7.500 20v-6h9v6"/>')
side("media-optical",'<circle cx="12" cy="12" r="8.500"/><circle cx="12" cy="12" r="2.200"/>')
def doc(name,label,c,glyph=""):
    open(f"{OUT}/mimes/{name}.svg","w").write(f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512"><path d="M118 40h190l96 96v312q0 24-24 24H118q-24 0-24-24V64q0-24 24-24z" fill="#000" opacity=".12" transform="translate(0 6)"/><path d="M118 40h190l96 96v312q0 24-24 24H118q-24 0-24-24V64q0-24 24-24z" fill="#fbfcff"/><path d="M308 40l96 96h-72q-24 0-24-24z" fill="#d3dcea"/>{glyph}
<rect x="94" y="372" width="310" height="100" rx="24" fill="{c}"/><rect x="94" y="372" width="310" height="40" fill="{c}"/><text x="249" y="444" text-anchor="middle" font-family="Inter,DejaVu Sans,sans-serif" font-weight="700" font-size="54" fill="#fff">{label}</text></svg>''')
ln=lambda c:"".join(f'<rect x="140" y="{y}" width="{w}" height="16" rx="8" fill="{c}"/>' for y,w in ((176,180),(216,218),(256,200),(296,140)))
G='<g fill="none" stroke="{}" stroke-width="22" stroke-linecap="round" stroke-linejoin="round">{}</g>'
doc("text-x-generic","TXT","#8a97ad",ln("#d0d8e6")); doc("application-pdf","PDF","#e5484d",ln("#f3c9cb")); doc("text-html","WEB","#ff8a3d",G.format("#ffb98a",'<path d="M204 196l-48 48 48 48M294 196l48 48-48 48"/>'))
doc("text-x-script","CODE","#2b3245",G.format("#7a88a6",'<path d="M156 200l48 44-48 44M232 290h90"/>')); doc("image-x-generic","IMG","#7a5cf5",'<circle cx="200" cy="200" r="28" fill="#ffd66b"/><path d="M130 330l74-84 50 54 34-34 80 64z" fill="#b9a8ff"/>')
doc("audio-x-generic","AUDIO","#ff5c8a",G.format("#ff9ab8",'<path d="M212 300v-110l96-20v106"/><circle cx="190" cy="300" r="20"/><circle cx="286" cy="276" r="20"/>')); doc("video-x-generic","VIDEO","#d5336b",'<path d="M206 176l110 66-110 66z" fill="#f29bb8"/>')
doc("package-x-generic","ZIP","#c98a3d",G.format("#e2bd8c",'<path d="M249 150v30M249 210v30M249 270v50"/>')); doc("application-vnd.android.package-archive","APK","#2fae6b",'<rect x="196" y="160" width="106" height="180" rx="22" fill="#a9e5c4"/>')
doc("application-x-executable","APP","#3d63e0",G.format("#a3b7f5",'<rect x="156" y="180" width="186" height="140" rx="18"/><path d="M156 222h186"/>')); doc("x-office-document","DOC","#2f7df6",ln("#c6dbfb"))
doc("x-office-spreadsheet","SHEET","#1f9d63",G.format("#a9dcc3",'<path d="M150 180h198v150H150zM150 230h198M150 280h198M216 180v150"/>')); doc("x-office-presentation","SLIDES","#ef7a3a",G.format("#f7c2a3",'<rect x="150" y="180" width="198" height="120" rx="12"/><path d="M249 300v36"/>'))
doc("unknown","?","#8a97ad"); doc("font-x-generic","FONT","#56617a",G.format("#a3aec4",'<path d="M176 320l73-150 73 150M204 266h90"/>'))
# --- one-colour symbols for the menu bar and settings (recoloured in the app)
SYM={
"wifi":'<path d="M3 9.5a13 13 0 0 1 18 0M6.2 13a8.4 8.4 0 0 1 11.6 0M9.3 16.3a4 4 0 0 1 5.4 0"/><circle cx="12" cy="19" r="1.1" fill="#000"/>',
"wifi-off":'<path d="M3 9.5a13 13 0 0 1 4-2.6M11 5.8a13 13 0 0 1 10 3.7M6.2 13a8.4 8.4 0 0 1 4-2.1M9.3 16.3a4 4 0 0 1 5.4 0M4 3l16 17"/><circle cx="12" cy="19" r="1.1" fill="#000"/>',
"ethernet":'<path d="M4 8l-3 4 3 4M20 8l3 4-3 4M8 12h.01M12 12h.01M16 12h.01"/>',
"bluetooth":'<path d="M7 7.5l10 9-5 4.5V3l5 4.5-10 9"/>',
"volume":'<path d="M4 9.5v5h3.5L12 18.5v-13L7.5 9.5z" fill="#000"/><path d="M15.3 9a4.4 4.4 0 0 1 0 6M18 6.3a8.2 8.2 0 0 1 0 11.4"/>',
"volume-low":'<path d="M4 9.5v5h3.5L12 18.5v-13L7.5 9.5z" fill="#000"/><path d="M15.3 9a4.4 4.4 0 0 1 0 6"/>',
"volume-mute":'<path d="M4 9.5v5h3.5L12 18.5v-13L7.5 9.5z" fill="#000"/><path d="M16 9.5l5 5M21 9.5l-5 5"/>',
"mic":'<rect x="9" y="3" width="6" height="11" rx="3"/><path d="M5.5 11.5a6.5 6.5 0 0 0 13 0M12 18v3"/>',
"search":'<circle cx="10.5" cy="10.5" r="6.5"/><path d="M15.5 15.5L21 21"/>',
"control":'<rect x="3" y="5" width="18" height="6" rx="3"/><circle cx="6.2" cy="8" r="1.4" fill="#000"/><rect x="3" y="13" width="18" height="6" rx="3"/><circle cx="17.8" cy="16" r="1.4" fill="#000"/>',
"moon":'<path d="M20 14.2A8.4 8.4 0 0 1 9.8 4a8.4 8.4 0 1 0 10.2 10.2z"/>',"sun":'<circle cx="12" cy="12" r="4"/><path d="M12 2.5v2M12 19.5v2M2.5 12h2M19.5 12h2M5.3 5.3l1.4 1.4M17.3 17.3l1.4 1.4M5.3 18.7l1.4-1.4M17.3 6.7l1.4-1.4"/>',
"bell":'<path d="M6 16.5V11a6 6 0 0 1 12 0v5.5l1.5 1.5h-15zM10 20.5a2.2 2.2 0 0 0 4 0"/>',"bell-off":'<path d="M8 6.5A6 6 0 0 1 18 11v4M6 11v5.5L4.5 18H16M10 20.5a2.2 2.2 0 0 0 4 0M4 3l16 18"/>',
"lock":'<rect x="5" y="10.5" width="14" height="10" rx="2.5"/><path d="M8 10.5V8a4 4 0 0 1 8 0v2.5"/>',"power":'<path d="M12 3v8M6.6 6.6a7.6 7.6 0 1 0 10.8 0"/>',"restart":'<path d="M20 12a8 8 0 1 1-2.6-5.9M20 3v4.5h-4.5"/>',
"logout":'<path d="M14 4h4a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2h-4M10 8l-4 4 4 4M6 12h9"/>',"close":'<path d="M6 6l12 12M18 6L6 18"/>',"plus":'<path d="M12 5v14M5 12h14"/>',"minus":'<path d="M5 12h14"/>',"check":'<path d="M5 12.5l4.5 4.5L19 7"/>',
"chevron-right":'<path d="M9 5l7 7-7 7"/>',"chevron-left":'<path d="M15 5l-7 7 7 7"/>',"chevron-down":'<path d="M5 9l7 7 7-7"/>',"palette":'<path d="M12 3a9 9 0 1 0 0 18c1.6 0 2-1.1 1.5-2.2-.7-1.5.2-2.8 1.8-2.8H18a3 3 0 0 0 3-3c0-5.500-4-10-9-10z"/><circle cx="7.6" cy="12" r="1" fill="#000"/><circle cx="10" cy="7.800" r="1" fill="#000"/><circle cx="14.600" cy="7.800" r="1" fill="#000"/>',
"image":'<rect x="3" y="4.500" width="18" height="15" rx="3"/><circle cx="8.500" cy="9.500" r="1.500"/><path d="M4 17l5-4.500 3.500 3 3-2.500 5 4"/>',"dock":'<rect x="3" y="4" width="18" height="16" rx="3"/><rect x="6" y="14" width="12" height="3.500" rx="1.500" fill="#000"/>',
"sparkle":'<path d="M12 3l1.900 7.100L21 12l-7.100 1.900L12 21l-1.900-7.100L3 12l7.100-1.900z"/>',"display":'<rect x="3" y="4" width="18" height="12.500" rx="2.500"/><path d="M8.500 20.500h7M12 16.500v4"/>',"keyboard":'<rect x="2.500" y="6" width="19" height="12" rx="2.500"/><path d="M6 10h.01M9 10h.01M12 10h.01M15 10h.01M18 10h.01M8 14h8"/>',
"mouse":'<rect x="6.500" y="3" width="11" height="18" rx="5.500"/><path d="M12 7v3"/>',"battery":'<rect x="2.500" y="7.500" width="17" height="9" rx="2.500"/><path d="M22 10.500v3"/>',"info":'<circle cx="12" cy="12" r="9"/><path d="M12 11v5.500M12 7.500h.01"/>',"update":'<path d="M20 12a8 8 0 0 1-14.200 5M4 12A8 8 0 0 1 18.200 7M18.500 3v4.500H14M5.500 21v-4.500H10"/>',
"phone":'<rect x="6.500" y="2.500" width="11" height="19" rx="2.800"/><path d="M10.500 18.500h3"/>',"window":'<rect x="3" y="4.500" width="18" height="15" rx="3"/><path d="M3 9.500h18"/>',"globe":'<circle cx="12" cy="12" r="9"/><path d="M3 12h18M12 3c-5 5.500-5 12.500 0 18 5-5.500 5-12.500 0-18"/>',"clock":'<circle cx="12" cy="12" r="9"/><path d="M12 7v5.200l3.500 2"/>',
"star":'<path d="M12 3.500l2.600 5.500 6 .800-4.400 4.200 1.100 6-5.300-2.900L6.700 20l1.100-6-4.400-4.200 6-.800z"/>',"download":'<path d="M12 4v11m-4.500-4L12 15.500 16.500 11M5 20h14"/>',"game":'<rect x="2.500" y="7" width="19" height="11" rx="5.500"/><path d="M8 10.500v4M6 12.500h4M15.500 11.500h.01M17.500 13.500h.01"/>',"chat":'<path d="M4 6.500A2.500 2.500 0 0 1 6.500 4h11A2.500 2.500 0 0 1 20 6.500v7a2.500 2.500 0 0 1-2.500 2.500H11l-4.500 4v-4A2.500 2.500 0 0 1 4 13.500z"/>',
"music":'<path d="M9 18V6l10-2v11.500"/><circle cx="6.500" cy="18" r="2.500"/><circle cx="16.500" cy="15.500" r="2.500"/>',"code":'<path d="M8 7l-5 5 5 5M16 7l5 5-5 5"/>',"book":'<path d="M4 5.500A2.500 2.500 0 0 1 6.500 3H20v15H6.500A2.500 2.500 0 0 0 4 20.500zM4 20.500A2.500 2.500 0 0 0 6.500 21H20v-3"/>',"brush":'<path d="M20 4c-5 2-9 6-11 9l2.500 2.500C15 13 18 9 20 4zM8 14c-2.500 0-3.500 2-3.500 4 0 1-.8 1.800-1.500 2 4 1 7.500-.500 7.500-3.500"/>',
"play":'<path d="M7 4.500l12 7.500-12 7.500z" fill="#000"/>',"pause":'<path d="M8 5v14M16 5v14"/>',"next":'<path d="M5 5l9 7-9 7z" fill="#000"/><path d="M18 5v14"/>',"prev":'<path d="M19 5l-9 7 9 7z" fill="#000"/><path d="M6 5v14"/>',"user":'<circle cx="12" cy="8" r="4"/><path d="M4.500 20.500c0-4 3-6.500 7.500-6.500s7.500 2.500 7.500 6.500"/>',"gauge":'<path d="M4.500 18a9 9 0 1 1 15 0M12 14l4-5"/>',"trash":'<path d="M4 6.500h16M9 6.500V4h6v2.500M6 6.500l1 14h10l1-14"/>',"folder":'<path d="M3 7a2 2 0 0 1 2-2h4l2 2.500h8a2 2 0 0 1 2 2V17a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/>',"cursor":'<path d="M5 3l14 8.500-6.300 1.200L9.500 19z"/>',"grid":'<rect x="4" y="4" width="6.500" height="6.500" rx="1.800"/><rect x="13.500" y="4" width="6.500" height="6.500" rx="1.800"/><rect x="4" y="13.500" width="6.500" height="6.500" rx="1.800"/><rect x="13.500" y="13.500" width="6.500" height="6.500" rx="1.800"/>'}
SYM.update({"eye-off":'<path d="M9.900 5.700A10 10 0 0 1 12 5.500c5 0 8 4 9 6.500-.5 1.200-1.500 2.800-3 4.100M6.300 7.700C4.600 9 3.500 10.800 3 12c1 2.500 4 6.500 9 6.500 1.500 0 2.800-.3 3.900-.9M4 4l16 16"/>',
"zoom":'<path d="M14 4h6v6M10 20H4v-6M20 4l-7 7M4 20l7-7"/>',"users":'<circle cx="9" cy="8.500" r="3.500"/><path d="M2.500 19.500c.5-3.500 3-5.500 6.500-5.500s6 2 6.500 5.500M15.500 5.300a3.500 3.500 0 0 1 0 6.400M17.500 14.300c2.300.6 3.700 2.400 4 5.200"/>',
"hourglass":'<path d="M6.500 3.500h11M6.500 20.500h11M8 3.500c0 5 8 5.500 8 8.500s-8 3.500-8 8.500M16 3.500c0 5-8 5.500-8 8.500s8 3.500 8 8.500"/>',"headphones":'<path d="M4 15v-2.500a8 8 0 0 1 16 0V15"/><rect x="3.500" y="14" width="4" height="6.500" rx="1.800"/><rect x="16.500" y="14" width="4" height="6.500" rx="1.800"/>',
"bolt":'<path d="M13 3L5.500 13.500H12L11 21l7.500-10.500H12z"/>'})
for n,b in SYM.items(): open(f"{OUT}/sym/{n}.svg","w").write(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24"><g fill="none" stroke="#000" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">{b}</g></svg>')
print(len(os.listdir(OUT+"/apps")),"apps",len(SYM),"symbols")

# --- for Nesu and the Phone app
O=OUT+"/sym/"
def w(n,g,fill=False): open(O+n+".svg","w").write('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24"><g '+('fill="#000" stroke="none"' if fill else 'fill="none" stroke="#000" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"')+'>'+g+'</g></svg>')
H='M6.8 3.6 8.9 3.2a1.4 1.4 0 0 1 1.5 .8l1 2.3a1.4 1.4 0 0 1-.4 1.6L9.6 9.100a11.500 11.500 0 0 0 5.300 5.300l1.200-1.400a1.400 1.400 0 0 1 1.600-.4l2.300 1a1.400 1.400 0 0 1 .8 1.500l-.4 2.100a2 2 0 0 1-2 1.600C10.900 18.800 5.200 13.100 5.200 5.600a2 2 0 0 1 1.600-2z'
w("call",f'<path d="{H}"/>')
w("hangup",f'<path transform="translate(12 13.500) rotate(135) translate(-12.500 -11.500)" d="{H}"/>')
w("send",'<path d="M12 19.500V5M5.800 11 12 4.800l6.200 6.200"/>')
w("keypad","".join(f'<circle cx="{x}" cy="{y}" r="1.500"/>' for x in(6,12,18) for y in(4.500,9.500,14.500))+'<circle cx="12" cy="19.500" r="1.500"/>',True)
w("erase",'<path d="M9 5h9.500A2.500 2.500 0 0 1 21 7.500v9a2.500 2.500 0 0 1-2.500 2.500H9l-6-7zM11.500 9.500l5 5M16.500 9.500l-5 5"/>')
w("cloud",'<path d="M7 18.500a4.300 4.300 0 0 1-.5-8.570A5.700 5.700 0 0 1 17.500 9.200a4.700 4.700 0 0 1-.3 9.300z"/>')
w("rain",'<path d="M7 14.500a4 4 0 0 1-.4-7.970A5.500 5.500 0 0 1 17.300 6a4.300 4.300 0 0 1 0 8.500M8.500 17l-1 3M12.500 17l-1 3M16.500 17l-1 3"/>')
w("snow",'<path d="M12 3v18M4.200 7.500l15.600 9M19.800 7.500l-15.600 9M9.800 4.500 12 6.500l2.200-2M9.800 19.500l2.200-2 2.200 2"/>')
w("storm",'<path d="M7 14.500a4 4 0 0 1-.4-7.970A5.500 5.500 0 0 1 17.300 6a4.300 4.300 0 0 1 .2 8.500M12.500 11l-3 5h4l-3 5"/>')
w("alarm",'<circle cx="12" cy="13" r="7.500"/><path d="M12 9v4.200l2.800 1.600M4 6.500l3-2.700M20 6.500l-3-2.700M6.500 19.500 5 21M17.500 19.500 19 21"/>')
w("timer",'<circle cx="12" cy="13.500" r="7.500"/><path d="M12 13.500V9.500M9.500 3h5M12 3v3M18 7.500l1.300-1.300"/>')
w("edit",'<path d="M19.500 12.500V17A2.500 2.500 0 0 1 17 19.500H7A2.500 2.500 0 0 1 4.500 17V7A2.500 2.500 0 0 1 7 4.500h4.500M10 14l.5-2.800L18 3.700l2.300 2.300-7.500 7.500z"/>')
w("nesu",'<circle cx="12" cy="12" r="9"/><path d="M8.200 10.500v3M12 7.800v8.400M15.800 10.500v3"/>')
# --- for 1.5
w("record",'<circle cx="12" cy="12" r="9"/><circle cx="12" cy="12" r="4" fill="#000"/>')
w("area",'<path d="M4 8V6.500A2.500 2.500 0 0 1 6.500 4H8M16 4h1.500A2.500 2.500 0 0 1 20 6.500V8M20 16v1.500a2.500 2.500 0 0 1-2.500 2.500H16M8 20H6.500A2.500 2.500 0 0 1 4 17.500V16M12 9v6M9 12h6"/>')
w("pen",'<path d="M4 20l1.200-4.800L16 4.400a2 2 0 0 1 2.800 0l.8.8a2 2 0 0 1 0 2.800L8.800 18.800zM14 6.500l3.500 3.500"/>')
w("marker",'<path d="M8 14.500 16.500 4l4 3.300L12 17.800zM8 14.500l-1.200 3.200 1.900 1.600 3.300-1.500M4 21h12"/>')
w("arrow",'<path d="M5 19 19 5M10 5h9v9"/>')
w("line",'<path d="M5 19 19 5"/>')
w("square",'<rect x="4.500" y="5.500" width="15" height="13" rx="2.500"/>')
w("shield",'<path d="M12 3l7 2.800v5.700c0 4.300-2.900 7.700-7 9.500-4.100-1.800-7-5.200-7-9.500V5.800zM9 12l2.200 2.200 4-4.400"/>')
w("printer",'<path d="M7 8.500V4h10v4.500M7 17H5.500A1.500 1.500 0 0 1 4 15.500v-5A2 2 0 0 1 6 8.500h12a2 2 0 0 1 2 2v5a1.500 1.500 0 0 1-1.500 1.500H17M7.500 14h9v6.500h-9zM16.500 11.500h.5"/>')
w("scantext",'<path d="M4 8V6a2 2 0 0 1 2-2h2M16 4h2a2 2 0 0 1 2 2v2M20 16v2a2 2 0 0 1-2 2h-2M8 20H6a2 2 0 0 1-2-2v-2M8 9.500V8h8v1.500M12 8v8M10.500 16h3"/>')
w("vr",'<path d="M5 7h14a2 2 0 0 1 2 2v6a2 2 0 0 1-2 2h-3.200a2 2 0 0 1-1.500-.7L12 14l-2.300 2.300a2 2 0 0 1-1.500.7H5a2 2 0 0 1-2-2V9a2 2 0 0 1 2-2zM7.500 11.500h.5M16 11.500h.5"/>')
w("broom",'<path d="M19 4l-7 7M9 9.500l5.500 5.500c-1 2.500-3 4.500-5.500 5.500L3.500 15C4.500 12.500 6.500 10.500 9 9.500zM7 17.500l2-2"/>')
w("circle",'<circle cx="12" cy="12" r="8"/>')
w("letter",'<path d="M5.500 7V5h13v2M12 5v14M9 19h6"/>')
w("undo",'<path d="M8.500 5 4 9.500 8.500 14M4.500 9.500H15a5 5 0 0 1 0 10h-4"/>')
w("redo",'<path d="M15.500 5 20 9.500 15.500 14M19.500 9.500H9a5 5 0 0 0 0 10h4"/>')
w("crop",'<path d="M7 2.500V14.500A2.500 2.500 0 0 0 9.500 17H21.500M2.500 7H14.500A2.500 2.500 0 0 1 17 9.500V21.500"/>')
w("hide",'<path d="M4 4h5v5H4zM14 4h5v5h-5zM9 9h5v5H9zM4 14h5v5H4zM14 14h5v5h-5z"/>')
w("clip",'<path d="M9 4.500H7.500A2.500 2.500 0 0 0 5 7v11a2.500 2.500 0 0 0 2.500 2.500h9A2.500 2.500 0 0 0 19 18V7a2.500 2.500 0 0 0-2.500-2.500H15M9.500 3h5v3.500h-5zM9 12h6M9 16h4"/>')
w("smile",'<circle cx="12" cy="12" r="9"/><path d="M8.500 14.200a4.300 4.300 0 0 0 7 0M9 9.500v.5M15 9.500v.5"/>')
w("pin",'<path d="M9 4h6l-.8 6 3.300 3.500H6.500L9.800 10zM12 13.500V20"/>')
w("camera",'<path d="M4 9a2 2 0 0 1 2-2h2l1.500-2.500h5L16 7h2a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2z"/><circle cx="12" cy="13" r="3.500"/>')
w("video-cam",'<rect x="3" y="6.500" width="12.500" height="11" rx="2.500"/><path d="M15.500 11 21 8v8l-5.500-3z"/>')
w("calendar",'<rect x="4" y="5" width="16" height="15.500" rx="2.500"/><path d="M4 10h16M8.500 3v4M15.500 3v4M8 14h.500M12 14h.500M16 14h.500M8 17h.500M12 17h.500"/>')
w("note",'<path d="M6.500 4h11A2.500 2.500 0 0 1 20 6.500V14l-6 6H6.500A2.500 2.500 0 0 1 4 17.500v-11A2.500 2.500 0 0 1 6.500 4zM14 20v-3.500a2.500 2.500 0 0 1 2.500-2.500H20M8 9h8M8 13h4"/>')
w("checklist",'<path d="M4 6.500 5.500 8 8.500 5M4 12.500 5.500 14l3-3M4 18.500 5.500 20l3-3M12 6.500h8M12 12.500h8M12 18.500h8"/>')
w("key",'<circle cx="8.500" cy="15.500" r="4.500"/><path d="M12 12 20 4M16.500 7.500 19 10M14 10l1.500 1.500"/>')
w("eye",'<path d="M2.500 12S6 5.500 12 5.500 21.500 12 21.500 12 18 18.500 12 18.500 2.500 12 2.500 12z"/><circle cx="12" cy="12" r="3"/>')
w("share",'<path d="M12 15V3.500M8 7l4-4 4 4M7 11H6a2 2 0 0 0-2 2v6a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2v-6a2 2 0 0 0-2-2h-1"/>')
w("backup",'<path d="M4.500 12a7.500 7.500 0 1 0 2.300-5.400M4 3.500V7.500h4M12 8v4.500l3 2"/>')
w("mirror",'<rect x="3" y="4.500" width="13" height="10" rx="2"/><rect x="14" y="9" width="7" height="12" rx="1.800" fill="#fff" fill-opacity="0"/><path d="M6 18h5M8.500 14.500V18"/>')
w("filter",'<circle cx="9" cy="10" r="5"/><circle cx="15" cy="10" r="5"/><circle cx="12" cy="15" r="5"/>')
w("sort",'<path d="M7 5v14M4 16l3 3 3-3M13 7h7M13 12h5M13 17h3"/>')
hs="M150 128c14-10 36-8 46 8l30 50c9 15 5 34-9 45l-24 19c22 44 55 77 99 99l19-24c11-14 30-18 45-9l50 30c16 10 18 32 8 46l-22 30c-13 18-36 25-57 18C228 404 118 294 82 187c-7-21 0-44 18-57z"
tile("nexos-phone","#4fe3a8","#0f9f83",f'<g transform="translate(30 18) scale(.86)">{sh(f"""<path d="{hs}" fill="#0a4a40"/>""",10,.22)}<path d="{hs}" fill="#fff"/></g><g transform="translate(272 104)"><path d="M26 0h108a26 26 0 0 1 26 26v52a26 26 0 0 1-26 26H72l-34 30v-30H26A26 26 0 0 1 0 78V26A26 26 0 0 1 26 0z" fill="#fff" opacity=".94"/><circle cx="44" cy="52" r="10" fill="#12a386"/><circle cx="80" cy="52" r="10" fill="#12a386"/><circle cx="116" cy="52" r="10" fill="#12a386"/></g>')
def glow(i,c,o=1): return f'<radialGradient id="{i}"><stop offset="0" stop-color="{c}" stop-opacity="{o}"/><stop offset="1" stop-color="{c}" stop-opacity="0"/></radialGradient>'
tile("nexos-nesu","#2a2f4a","#121528",'<circle cx="256" cy="256" r="188" fill="url(#h)"/><g clip-path="url(#o)"><circle cx="256" cy="256" r="150" fill="#4a5ff0"/><circle cx="356" cy="200" r="150" fill="url(#m)"/><circle cx="170" cy="330" r="160" fill="url(#v)"/><circle cx="190" cy="170" r="130" fill="url(#r)"/><circle cx="320" cy="350" r="130" fill="url(#s)"/><ellipse cx="214" cy="164" rx="82" ry="40" fill="#fff" opacity=".28" transform="rotate(-24 214 164)"/></g><circle cx="256" cy="256" r="146" fill="none" stroke="#fff" stroke-opacity=".35" stroke-width="7"/>',glow("h","#7a8bff",.45)+glow("m","#18e0b2")+glow("v","#8a54f5")+glow("r","#ff5c8c",.95)+glow("s","#5ac8ff")+'<clipPath id="o"><circle cx="256" cy="256" r="150"/></clipPath>')
