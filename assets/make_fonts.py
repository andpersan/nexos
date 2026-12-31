"""Makes the fonts in fonts/, so that every character of Unicode shows up as something.

  make_fonts.py <folder>     with  ucd/          UnicodeData.txt from https://www.unicode.org/Public/18.0.0/ucd/
                                   debian/       the unpacked packages fonts-inter fonts-jetbrains-mono fonts-noto-color-emoji fonts-droid-fallback fonts-dejavu-core fonts-noto-core
                                   noto/         newer Noto fonts from https://fonts.google.com
                                   full/         Noto fonts to take whole, because Debian's older ones can't join their letters: Thaana
                                   cjk/          NotoSansCJK-Regular.ttc and -Bold.ttc from the package fonts-noto-cjk, for Korean
                                   jigmo/        Jigmo*.ttf from https://kamichikoichi.github.io/jigmo/
                                   gardiner/     NewGardiner.ttf from https://nederhof.github.io/newgardiner/
                                   seal/         LXGWSeal-Regular.ttf from https://github.com/lxgw/LxgwSeal
                                   unifont/      unifont-*.otf unifont_upper-*.otf from https://ftpmirror.gnu.org/unifont/

Everything a Debian package already has stays out. What's left is taken from the best-looking source that has it."""
import glob, lzma, os, sys
from fontTools import subset
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTCollection, TTFont
SRC = sys.argv[1] + "/"; OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "fonts"); os.makedirs(OUT, exist_ok=True)
for f in glob.glob(OUT + "/*.xz"): os.remove(f)

def assigned():
    first = None
    for l in open(SRC + "ucd/UnicodeData.txt"):
        c, n, g = l.split(";")[:3]; c = int(c, 16)
        if g in ("Cc", "Cs", "Co", "Cf", "Zs", "Zl", "Zp") or 0xFE00 <= c <= 0xFE0F or c >= 0xE0100: continue   # nothing to see
        if n.endswith("First>"): first = c
        elif n.endswith("Last>"): yield from range(first, c + 1)
        else: yield c
def cmap(p):
    s = set()
    for f in TTCollection(p, lazy=True).fonts if p.lower().endswith(".ttc") else [TTFont(p, lazy=True)]:
        for t in f["cmap"].tables:
            if t.isUnicode() and t.format != 14: s |= set(t.cmap)
    return s
ALL = set(assigned()); left = set(ALL)
theirs = set()   # the names of Debian's fonts: a cut-down font must not pretend to be one of them
for r, _, fs in os.walk(SRC + "debian"):
    if "/usr/share/fonts/" not in r + "/": continue   # what lies somewhere else isn't found by anybody
    for f in fs:
        if f.lower().endswith((".ttf", ".otf", ".ttc")) and not os.path.islink(os.path.join(r, f)): p = os.path.join(r, f); left -= cmap(p); theirs |= {t["name"].getDebugName(1) for t in (TTCollection(p, lazy=True).fonts if p.endswith(".ttc") else [TTFont(p, lazy=True)])}
print(f"{len(ALL)} characters, Debian's fonts have {len(ALL) - len(left)}")

def write(font, name):
    p = f"{OUT}/{name}.ttf"; font.save(p); d = open(p, "rb").read(); os.remove(p)
    open(p + ".xz", "wb").write(lzma.compress(d, preset=9 | lzma.PRESET_EXTREME)); print(f"  {name:34} {len(d) // 1024:6} KB, packed {os.path.getsize(p + '.xz') // 1024} KB")
def rename(font, fam, style="Regular"):
    n = font["name"]; keep = [(r.nameID, str(r)) for r in n.names if r.nameID in (0, 5, 13, 14) and r.platformID == 3 and r.langID == 0x409] or [(r.nameID, str(r)) for r in n.names if r.nameID in (0, 5, 13, 14)]
    n.names = []
    for i, t in dict(keep).items(): n.setName(t, i, 3, 1, 0x409)
    for i, t in ((1, fam), (2, style), (3, f"{fam} {style} for Nexos"), (4, fam if style == "Regular" else f"{fam} {style}"), (6, fam.replace(" ", "") + "-" + style)): n.setName(t, i, 3, 1, 0x409)
def cut(path, chars, name, fam=None, layout=True, style="Regular", number=-1):
    global left
    if not chars: return
    o = subset.Options(); o.layout_features = ["*"] if layout else []; o.name_IDs = ["*"]; o.name_languages = ["*"]; o.glyph_names = False; o.hinting = False; o.notdef_outline = True; o.font_number = number; o.drop_tables += ["FFTM", "DSIG"] + ([] if layout else ["GSUB", "GPOS", "GDEF", "vhea", "vmtx", "VORG"])
    f = subset.load_font(path, o); s = subset.Subsetter(o); s.populate(unicodes=chars); s.subset(f)
    if fam: rename(f, fam, style)
    if "CFF " in f: c = f["CFF "].cff; c.fontNames[0] = str(f["name"].getDebugName(6)); [c.topDictIndex[0].rawDict.pop(k, None) for k in ("Weight", "Notice", "FullName", "FamilyName")]
    left -= chars; write(f, name)

# 0. Korean, in two weights, and whole fonts
def korean(c): return 0x1100 <= c <= 0x11FF or 0x3130 <= c <= 0x318F or 0x3200 <= c <= 0x321E or 0x3260 <= c <= 0x327F or 0xA960 <= c <= 0xA97F or 0xAC00 <= c <= 0xD7FF
for w in ("Regular", "Bold"): p = f"{SRC}cjk/NotoSansCJK-{w}.ttc"; cut(p, {c for c in cmap(p) if korean(c)}, "NexosKorean-" + w, "Nexos Korean", True, w, 1)
for p in sorted(glob.glob(SRC + "full/*.ttf")): cut(p, {c for c in cmap(p) if c > 0x7F}, os.path.basename(p)[:-4] + "New", TTFont(p, lazy=True)["name"].getDebugName(1) + " New")
# 1. Noto fonts for scripts Debian doesn't have yet. They keep all of their script, so that letters join the way they should
for p in sorted(glob.glob(SRC + "noto/*.ttf")):
    have = cmap(p); new = have & left; n = os.path.basename(p)[:-4]
    if len(new) < 5: continue
    blocks = {c >> 7 for c in new}; own = {c for c in have if c >> 7 in blocks and c > 0x2FF} | {c for c in have if 0x300 <= c <= 0x36F or c == 0x25CC or 0x200B <= c <= 0x200F}
    fam = TTFont(p, lazy=True)["name"].getDebugName(1); old = fam in theirs or len({c for c in have - own if c > 0x36F and not 0x2000 <= c <= 0x2BFF}) > 20
    cut(p, new if old else own, n + ("New" if old else ""), fam + " New" if old else None)
# 2. Chinese, Japanese, Korean and Vietnamese characters
for f, fam in (("Jigmo", "Nexos Han"), ("Jigmo2", "Nexos Han 2"), ("Jigmo3", "Nexos Han 3")): cut(f"{SRC}jigmo/{f}.ttf", cmap(f"{SRC}jigmo/{f}.ttf") & left, fam.replace(" ", ""), fam, False)
# 3. Egyptian signs
p = SRC + "gardiner/NewGardiner.ttf"; cut(p, {c for c in cmap(p) & left if 0x13000 <= c <= 0x143FF}, "NexosEgyptian", "Nexos Egyptian", False)
p = SRC + "seal/LXGWSeal-Regular.ttf"; cut(p, {c for c in cmap(p) & left if 0x3D000 <= c <= 0x3FC3F}, "NexosSeal", "Nexos Seal", False)   # only the ancient letters: this font also draws today's Chinese that way
# 4. Unifont has nearly everything, but it's made of pixels: only what nobody else has
for i, p in enumerate(sorted(glob.glob(SRC + "unifont/unifont*.otf"))): cut(p, cmap(p) & left, f"NexosPixel{i + 1}", f"Nexos Pixel {i + 1}", False)
# 5. No free font has drawn these yet. A box with the number is better than an empty one
print(f"no picture anywhere: {len(left)}")
mono = TTFont(next(p for p in glob.glob(SRC + "debian/**/JetBrainsMono-Bold.ttf", recursive=True))); mg = mono.getGlyphSet(); mc = mono.getBestCmap(); gl = {}; UP = 1000
def pen(f): q = TTGlyphPen(None); f(q); return q.glyph()
def frame(q):
    for a, b, c, d, cw in ((60, -160, 940, 860, True), (110, -110, 890, 810, False)):
        pts = [(a, b), (a, d), (c, d), (c, b)]; pts = pts if cw else pts[::-1]; q.moveTo(pts[0]); [q.lineTo(x) for x in pts[1:]]; q.closePath()
gl[".notdef"] = pen(frame); gl["frame"] = pen(frame); S = .46 * 1000 / mono["head"].unitsPerEm
for d in "0123456789ABCDEF": gl["d" + d] = pen(lambda q: mg[mc[ord(d)]].draw(TransformPen(q, (S, 0, 0, S, 0, 0))))
order = [".notdef", "frame"] + ["d" + d for d in "0123456789ABCDEF"]; cm = {}; from fontTools.ttLib.tables._g_l_y_f import Glyph, GlyphComponent
adv = mono["hmtx"][mc[ord("0")]][0] * S; gap = (780 - 3 * adv) / 2
for c in sorted(left):
    n = f"u{c:X}"; q = TTGlyphPen(gl); q.addComponent("frame", (1, 0, 0, 1, 0, 0))
    for i, d in enumerate(f"{c:06X}"): q.addComponent("d" + d, (1, 0, 0, 1, round(110 + (780 - 3 * adv) / 2 + (i % 3) * adv), 420 if i < 3 else -30))
    gl[n] = q.glyph(); order.append(n); cm[c] = n
fb = FontBuilder(UP, isTTF=True); fb.setupGlyphOrder(order); fb.setupCharacterMap(cm); fb.setupGlyf(gl); fb.setupHorizontalMetrics({n: (1000, 60) for n in order}); fb.setupHorizontalHeader(ascent=900, descent=-200)
fb.setupNameTable(dict(familyName="Nexos Codes", styleName="Regular", copyright="Made for Nexos. The digits are from JetBrains Mono (SIL Open Font License 1.1).")); fb.setupOS2(sTypoAscender=900, sTypoDescender=-200, usWinAscent=900, usWinDescent=200); fb.setupPost(keepGlyphNames=False); write(fb.font, "NexosCodes")
print(f"{100 * (len(ALL) - len(cm)) / len(ALL):.2f}% have a picture, the rest shows its number")
