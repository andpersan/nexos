"""Turns Unicode's lists into one small text file for the Characters app.   make_chars.py <folder with UnicodeData.txt NameAliases.txt NamesList.txt Blocks.txt Scripts.txt PropList.txt emoji-data.txt and han/Unihan_Readings.txt>

g <tab> id <tab> section <tab> name <tab> what's in it, like 41-5A,E9 <tab> one to show for all <tab> other words for it
b <tab> 0-7F <tab> name of the block
m <tab> everything that sits on another letter (Qt only knows the ones from its own year)
then one line for each character that has a name of its own: number <tab> name <tab> other words
and for Chinese characters: number <tab> * meaning <tab> how it's said"""
import re, sys, unicodedata as ud
D = sys.argv[1] + "/"
def ranges(f):
    for l in open(D + f, encoding="utf8"):
        m = re.match(r"([0-9A-F]+)(?:\.\.([0-9A-F]+))?\s*;\s*([^#]+?)\s*(?:#|$)", l)
        if m: yield int(m[1], 16), int(m[2] or m[1], 16), m[3]
name = {}; gc = {}; dec = {}; first = None; plain = set()
for l in open(D + "UnicodeData.txt"):
    f = l.split(";"); c = int(f[0], 16)
    if f[2] in ("Cs", "Co"): continue
    if f[1].endswith("First>"): first = c; continue
    if f[1].endswith("Last>"):
        for k in range(first, c + 1): gc[k] = f[2]
        continue
    gc[c] = f[2]; name[c] = f[1] if f[1] != "<control>" else ""
    if f[5]: d = f[5].split(); dec[c] = [int(x, 16) for x in d if x[0] != "<"]; plain.add(c) if d[0][0] != "<" else None
word = {}
for l in open(D + "NameAliases.txt"):
    f = l.strip().split(";")
    if len(f) == 3 and f[0][0] != "#": c = int(f[0], 16); (name.__setitem__(c, f[1]) if not name.get(c) else word.setdefault(c, []).append(f[1].lower()))
cur = None
for l in open(D + "NamesList.txt", encoding="utf8"):
    m = re.match(r"([0-9A-F]{4,6})\t", l)
    if m: cur = int(m[1], 16)
    elif l.startswith("\t= ") and cur: word.setdefault(cur, []).append(re.sub(r"\s*\(.*?\)", "", l[3:].strip()).lower())
    elif l[0] == "@": cur = None
block = list(ranges("Blocks.txt")); script = {}; emoji = set(); hidden = set()
for a, b, s in ranges("Scripts.txt"):
    for c in range(a, b + 1): script[c] = s
for a, b, s in ranges("emoji-data.txt"):
    if s == "Emoji_Presentation": emoji |= set(range(a, b + 1))
blk = {}
for a, b, n in block:
    for c in range(a, b + 1):
        if c in gc: blk[c] = n
# the plain letter under é, ø, ǻ
OWN = dict(zip("øØłŁđĐħĦŧŦßẞæÆœŒıİðÐþÞŋŊəƏĸſ", "oOlLdDhHtTsSaAoOiIdDtTnNeEks"))
def base(c):
    s = chr(c)
    if s in OWN: return OWN[s]
    while c in dec and c in plain and dec[c]: c = dec[c][0]
    if chr(c) in OWN: return OWN[chr(c)]
    if 65 <= c <= 90 or 97 <= c <= 122: return chr(c)
    m = re.match(r"(?:MODIFIER LETTER )?LATIN (?:SMALL|CAPITAL) (?:LETTER|LIGATURE) (?:\w+ )*?([A-Z])\b", name.get(c, "")); return m[1].lower() if m else ""
SHOW = dict(latin="é", punct="&", money="€", arrows="→", math="√", numbers="½", fancy="𝓐", shapes="★", greek="Ω", cyrillic="Я", ascii="A", emoji="😀", music="♫", games="♞", tech="⌘", braille="⠿", marks="◌́", hidden="␣", east="〒", other="©", han="字", hangul="한", hiragana="あ", katakana="ア", arabic="ع", hebrew="א", devanagari="अ", thai="ก", egyptian_hieroglyphs="𓂀", cuneiform="𒀭")
ALSO = dict(latin="french spanish german polish vietnamese turkish czech portuguese swedish norwegian danish finnish hungarian romanian accents", punct="quotes dashes brackets", money="currency", marks="diacritics combining", hidden="invisible", shapes="symbols hearts", cyrillic="russian ukrainian bulgarian serbian belarusian macedonian kazakh", han="chinese japanese kanji hanzi hanja mandarin cantonese", hiragana="kana", katakana="kana", bopomofo="chinese zhuyin taiwanese", arabic="persian farsi urdu pashto kurdish", hebrew="yiddish", devanagari="marathi nepali sanskrit", bengali="bangla assamese", ethiopic="tigrinya", canadian_aboriginal="native", myanmar="burma", thaana="dhivehi", oriya="oriya", egyptian_hieroglyphs="egypt", cuneiform="sumerian babylonian akkadian", yi="chinese", tibetan="dzongkha", tifinagh="berber amazigh", nko="mandinka bambara", hangul="korea hangeul", runic="runes viking", greek="", signwriting="deaf hands", games="mahjong dominoes")
FIRST = dict(greek=(0x391, 0x3CE), cyrillic=(0x410, 0x44F), arabic=(0x621, 0x64A), han=(0x4E00, 0x9FFF), hangul=(0xAC00, 0xD7A3), georgian=(0x10D0, 0x10FA), arrows=(0x2190, 0x21FF), hiragana=(0x3041, 0x3096), katakana=(0x30A1, 0x30FA), egyptian_hieroglyphs=(0x13000, 0x1342F))
def usual(i):  # the everyday part first, then letters before the marks, digits and signs
    a, b = FIRST.get(i, (0, 0)); return lambda c: (not a <= c <= b, {"L": 0, "M": 1, "N": 2}.get(gc[c][0], 3) if gc[c] != "So" or i in ("greek", "cyrillic", "arabic") else 0, i == "han" and blk[c] in ("CJK Radicals Supplement", "Kangxi Radicals"), c)
def spans(cs):
    out = []
    for c in cs:
        if out and out[-1][1] + 1 == c: out[-1][1] = c
        else: out.append([c, c])
    return ",".join(f"{a:X}" if a == b else f"{a:X}-{b:X}" for a, b in out)
seen = set(); G = []
def group(i, sec, n, cs, order=None):
    cs = [c for c in cs if c in gc]; cs = sorted(cs, key=order or (lambda c: c)); assert cs, n; seen.update(cs)
    G.append((i, sec, n, spans(cs), SHOW.get(i) or next((chr(c) for c in cs if gc[c][0] in "LNS"), chr(cs[0])), ALSO.get(i, "")))
inb = lambda *n: [c for c in gc if blk.get(c) in n]; com = lambda c: script.get(c) in ("Common", "Inherited", None)
FANCY = ("Mathematical Alphanumeric Symbols", "Enclosed Alphanumerics", "Enclosed Alphanumeric Supplement", "Letterlike Symbols"); full = lambda c: blk.get(c) == "Halfwidth and Fullwidth Forms"
P = "Popular"
group("latin", P, "Letters with accents", [c for c in gc if script.get(c) == "Latin" and gc[c][0] == "L" and not full(c) and c > 0x7F and blk[c] not in FANCY], lambda c: (c > 0x24F and not 0x1E00 <= c <= 0x1EFF, base(c).lower() or "~", c))
group("punct", P, "Punctuation", [c for c in gc if gc[c][0] == "P" and com(c) and not full(c)])
group("money", P, "Money", [c for c in gc if gc[c] == "Sc"])
group("arrows", P, "Arrows", [c for c in gc if gc[c][0] == "S" and com(c) and re.search(r"ARROW\b|ARROWS\b|ARROWHEAD", name.get(c, "")) and c not in emoji], usual("arrows"))
group("math", P, "Math", [c for c in gc if (gc[c] == "Sm" or blk.get(c) in ("Mathematical Operators", "Supplemental Mathematical Operators", "Miscellaneous Mathematical Symbols-A", "Miscellaneous Mathematical Symbols-B")) and not full(c) and "ARROW" not in name.get(c, "")])
group("numbers", P, "Numbers and fractions", [c for c in gc if gc[c] in ("No", "Nl") and (com(c) or script.get(c) == "Latin") or 0x30 <= c <= 0x39], lambda c: (not (0x30 <= c <= 0x39 or c in range(0xB2, 0xBF) or 0x2070 <= c <= 0x218B), c))
group("fancy", P, "Fancy letters", [c for c in gc if blk.get(c) in FANCY and c not in emoji or full(c) and script.get(c) == "Latin"], lambda c: (blk[c] != FANCY[0], c))
group("shapes", P, "Shapes and stars", [c for c in inb("Geometric Shapes", "Geometric Shapes Extended", "Dingbats", "Ornamental Dingbats", "Miscellaneous Symbols", "Miscellaneous Symbols and Arrows", "Box Drawing", "Block Elements") if gc[c] != "No" and c not in emoji and "ARROW" not in name.get(c, "")], lambda c: (["Miscellaneous Symbols", "Geometric Shapes", "Dingbats"].index(blk[c]) if blk[c] in ("Miscellaneous Symbols", "Geometric Shapes", "Dingbats") else 9 if blk[c] == "Box Drawing" else 5, c not in (0x2605, 0x2606, 0x2665, 0x2661), c))
group("greek", P, "Greek", [c for c in gc if script.get(c) == "Greek"], usual("greek")); group("cyrillic", P, "Cyrillic", [c for c in gc if script.get(c) == "Cyrillic"], usual("cyrillic"))
S = "Signs"
group("emoji", S, "Emoji", emoji)
group("music", S, "Music", [c for c in inb("Musical Symbols", "Musical Symbols Supplement", "Byzantine Musical Symbols", "Znamenny Musical Notation", "Ancient Greek Musical Notation") + list(range(0x2669, 0x2670))])
group("games", S, "Cards, chess and dice", [c for c in inb("Playing Cards", "Domino Tiles", "Mahjong Tiles", "Chess Symbols") + list(range(0x2654, 0x2668)) + list(range(0x2680, 0x2692))])
group("tech", S, "Computers and technology", [c for c in inb("Miscellaneous Technical", "Control Pictures", "Optical Character Recognition", "Symbols for Legacy Computing", "Symbols for Legacy Computing Supplement") if c not in emoji])
group("braille", S, "Braille", [c for c in gc if script.get(c) == "Braille"])
group("marks", S, "Accents to put on letters", [c for c in gc if gc[c][0] == "M" and com(c) and not (0xFE00 <= c <= 0xFE0F or c >= 0xE0100)])
hidden = {c for c in gc if gc[c] in ("Cc", "Cf", "Zs", "Zl", "Zp") or 0xFE00 <= c <= 0xFE0F or c >= 0xE0100}
group("hidden", S, "Spaces and hidden", hidden, lambda c: ({0xA0: 0, 0x202F: 1, 0x2009: 2, 0x200A: 3, 0x2003: 4, 0x2002: 5, 0xAD: 6, 0x200B: 7, 0x200D: 8, 0x2060: 9}.get(c, 20 if gc[c] == "Zs" else 30 if c >= 0x80 and c < 0xE0000 else 50), c))
NOW = "Arabic Armenian Bengali Bopomofo Devanagari Ethiopic Georgian Gujarati Gurmukhi Hangul Han Hebrew Hiragana Kannada Katakana Khmer Lao Malayalam Myanmar Oriya Sinhala Tamil Telugu Thaana Thai Tibetan Adlam Balinese Bamum Batak Canadian_Aboriginal Chakma Cham Cherokee Hanifi_Rohingya Javanese Kayah_Li Lepcha Limbu Lisu Mandaic Meetei_Mayek Miao New_Tai_Lue Newa Nko Nyiakeng_Puachue_Hmong Ol_Chiki Osage Saurashtra Sundanese Syloti_Nagri Syriac Tai_Le Tai_Tham Tai_Viet Tifinagh Vai Wancho Yi Mongolian Buginese Tagalog Hanunoo Buhid Tagbanwa Gunjala_Gondi Masaram_Gondi Medefaidrin Mro Pahawh_Hmong Pau_Cin_Hau Toto Vithkuqi Nag_Mundari Kirat_Rai Garay Gurung_Khema Ol_Onal Sunuwar Tangsa Beria_Erfe Tolong_Siki Tai_Yo Sora_Sompeng Warang_Citi Phags_Pa SignWriting Adlam Deseret Rejang Kawi".split()
NICE = {"Han": "Chinese characters (Han)", "Hangul": "Korean (Hangul)", "Hiragana": "Japanese: Hiragana", "Katakana": "Japanese: Katakana", "Devanagari": "Hindi (Devanagari)", "Canadian_Aboriginal": "Cree and Inuktitut", "Myanmar": "Burmese (Myanmar)", "Thaana": "Maldivian (Thaana)", "Oriya": "Odia", "Gurmukhi": "Punjabi (Gurmukhi)", "Ethiopic": "Amharic (Ethiopic)", "Nko": "N'Ko", "SignWriting": "Sign language", "Egyptian_Hieroglyphs": "Egyptian hieroglyphs", "Anatolian_Hieroglyphs": "Anatolian hieroglyphs", "Old_Italic": "Etruscan and Old Italic", "Seal": "Chinese seal script", "Linear_A": "Linear A", "Linear_B": "Linear B", "Phags_Pa": "Phags-pa", "Yi": "Yi"}
rest = {}
for c, s in script.items():
    if c in gc and c not in seen and s not in ("Common", "Inherited"): rest.setdefault(s, []).append(c)
nice = lambda s: NICE.get(s, s.replace("_", " "))
rest.pop("Latin", None) is None or None
for s in sorted(rest, key=nice): group(s.lower(), "Writing of today" if s in NOW else "Writing of the past", nice(s), rest[s], usual(s.lower()))
SIGN = ("CJK Symbols and Punctuation", "Enclosed CJK Letters and Months", "CJK Compatibility", "CJK Strokes", "Ideographic Description Characters", "Kanbun", "CJK Compatibility Forms", "Vertical Forms", "Small Form Variants", "Halfwidth and Fullwidth Forms", "Enclosed Ideographic Supplement", "Counting Rod Symbols", "Tai Xuan Jing Symbols", "Yijing Hexagram Symbols")
left = [c for c in gc if c not in seen]; group("east", S, "East Asian signs", [c for c in left if blk[c] in SIGN]); left = [c for c in gc if c not in seen and c > 0x7E]
group("other", S, "All other signs", left); group("ascii", P, "On the keyboard", [c for c in range(0x21, 0x7F)])
G.sort(key=lambda g: [P, S, "Writing of today", "Writing of the past"].index(g[1])); assert not [c for c in gc if c not in seen and c != 0x7F and c > 0x20]
out = ["\t".join(("g",) + g) for g in G] + [f"b\t{a:X}-{b:X}\t{n}" for a, b, n in block if any(c in gc for c in (a, b)) or any(blk.get(c) == n for c in range(a, min(b, a + 0x200) + 1))]
out.append("m\t" + spans(sorted(c for c in gc if gc[c][0] == "M")))
MORE = {0x20AC: "euro", 0x2190: "left", 0x2192: "right", 0x2764: "heart love", 0x2665: "heart love", 0x2713: "tick check yes done", 0x2714: "tick check yes done", 0x2717: "cross no wrong", 0x2718: "cross no wrong", 0xB0: "degrees temperature", 0x2013: "dash", 0x2014: "dash long", 0x2026: "dots three dots", 0xD7: "times multiply", 0xF7: "divide", 0x2260: "not equal", 0x2248: "about almost", 0x221E: "infinity endless", 0x2022: "dot list", 0xDF: "sz eszett german", 0x2318: "mac command", 0x2325: "mac option", 0x21E7: "mac shift", 0x23CE: "enter return", 0xA9: "copyright", 0x2122: "tm trademark", 0x3042: "a", 0xA0: "nbsp non-breaking", 0xBF: "spanish question upside down", 0xA1: "spanish exclamation upside down"}
low = lambda s: s.lower()
for c in sorted(gc):
    n = name.get(c)
    if not n or re.search(r"-[0-9A-F]{4,6}$", n): continue
    w = list(word.get(c, [])); b = base(c) if script.get(c) == "Latin" and c > 0x7F else ""
    if b and c in plain: w.append(b + " accent")
    if c in MORE: w.append(MORE[c])
    out.append("\t".join((f"{c:X}", low(n), " ".join(dict.fromkeys(" ".join(w).split())))).rstrip("\t"))
mean = {}; say = {}
for l in open(D + "han/Unihan_Readings.txt", encoding="utf8"):
    f = l.rstrip("\n").split("\t")
    if len(f) == 3 and f[1] in ("kDefinition", "kMandarin"): (mean if f[1] == "kDefinition" else say)[int(f[0][2:], 16)] = f[2]
flat = lambda s: "".join(x for x in ud.normalize("NFD", s) if not ud.combining(x))
for c in sorted(set(mean) | set(say)):
    r = say.get(c, "").split(" ")[0]; m = re.sub(r"\s*\((?:same as|variant|Cant|non-classical)[^)]*\)", "", mean.get(c, "")).strip(); m = m if len(m) < 90 else m[:90].rsplit(" ", 1)[0].rstrip(",;") + "…"
    out.append("\t".join((f"{c:X}", "*" + m, r + (" " + flat(r) if flat(r) != r else ""))).rstrip())
open("chars.txt", "w", encoding="utf8").write("\n".join(out) + "\n"); import zlib; t = open("chars.txt", "rb").read(); print(len(G), "groups,", len(gc), "characters,", len(name), "names,", len(mean), "meanings,", len(t) // 1024, "KB, packed", len(zlib.compress(t, 9)) // 1024, "KB")
