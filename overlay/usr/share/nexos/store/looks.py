"""A look that somebody shares: only these settings, only with values that make sense. "@" stands for the wallpaper that came with it."""
import json, re
from appcheck import Bad, clean
B = lambda v: isinstance(v, bool); N = lambda a, b: lambda v: isinstance(v, (int, float)) and not isinstance(v, bool) and a <= v <= b; O = lambda *l: lambda v: v in l
W = lambda v: isinstance(v, str) and (v == "@" or bool(re.fullmatch(r"#[0-9A-Fa-f]{6}|living:[\w ]{1,30}|/usr/share/backgrounds/nexos/[\w ]{1,40}\.(?:jpg|png)", v)))
OK = dict(dark=B, accent=lambda v: isinstance(v, str) and bool(re.fullmatch(r"#[0-9A-Fa-f]{6}", v)), accentAuto=B, wallpaper=W, wallpaperDark=W, wallpaperAuto=B, wallpaperFit=O("fill", "fit", "stretch", "center", "tile"), wallpaperFx=O("", "snow", "rain", "fireflies", "bubbles", "stars"), glass=B, dockSide=O("left", "bottom", "right"),
    dockStyle=O("float", "edge", "clear"), dockSize=N(24, 96), dockGap=N(0, 40), dockMark=O("dot", "line", "none"), dockMagnify=B, dockZoom=N(1, 3), barStyle=O("glass", "solid", "clear"), barMenus=B, barClock=O("right", "center"), buttonsSide=O("left", "right"), buttonsStyle=O("color", "gray", "symbols"), corners=N(0, 24), shadow=O("none", "soft", "strong"),
    slimTitles=B, font=lambda v: isinstance(v, str) and bool(re.fullmatch(r"[\w .-]{1,40}", v)))
def read(t):
    t = re.sub(r"^\s*```\w*\s*|\s*```\s*$", "", t.strip())
    try: d = json.loads(t)
    except ValueError: raise Bad("The look code is damaged. Copy it again: Settings › Appearance › Share.")
    if not isinstance(d, dict) or len(t) > 6000: raise Bad("That isn't a look code.")
    r = {}
    for k, v in d.items():
        if k not in OK: continue
        if not OK[k](v): raise Bad(f"The look code has an impossible value for “{clean(k, 30)}”.")
        r[k] = v
    if len(r) < 2: raise Bad("There's nothing in that look code.")
    return r
