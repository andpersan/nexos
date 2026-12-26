"""Turns Unicode's own emoji list and the CLDR search words into one small file.   make_emoji.py <folder with the unicode-data and unicode-cldr-core packages>"""
import json,re,sys,xml.etree.ElementTree as T
U=sys.argv[1]+"/usr/share/unicode/"; key={}
for f in ("annotations","annotationsDerived"):
    for a in T.parse(U+f"cldr/common/{f}/en.xml").iter("annotation"):
        if not a.get("type"): key.setdefault(a.get("cp").replace("\ufe0f",""),[]).extend(x.strip() for x in a.text.split("|"))
out=[];group=None;N={"Smileys & Emotion":"Smileys","People & Body":"People","Animals & Nature":"Nature","Food & Drink":"Food","Travel & Places":"Places","Activities":"Fun","Objects":"Things","Symbols":"Symbols","Flags":"Flags"}
for l in open(U+"emoji/emoji-test.txt",encoding="utf8"):
    if l.startswith("# group: "): g=l[9:].strip(); group=[N[g],[]] if g in N else None; group and out.append(group)
    m=re.match(r"^([0-9A-F ]+); fully-qualified\s+# (\S+) E\d+\.\d+ (.+)$",l)
    if not m or group is None or re.search(r"1F3F[B-F]",m[1]): continue
    e,n=m[2],m[3]; words=[w for w in dict.fromkeys(" ".join(key.get(e.replace("\ufe0f",""),[])).lower().split()) if w not in n.lower()]
    group[1].append([e,n," ".join(words[:12])])
json.dump(out,open("emoji.json","w",encoding="utf8"),ensure_ascii=False,separators=(",",":")); print(sum(len(g[1]) for g in out),"emoji",[g[0] for g in out])
