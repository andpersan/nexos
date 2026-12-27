"""Looks at an app somebody made: what it is, how it starts, and whether anything's wrong with it. Nothing in it is ever run here.
Used by the Store ("Try it") and by the check on GitHub, so both say the same."""
import hashlib, io, ipaddress, json, os, re, shutil, socket, stat, tarfile, tempfile, urllib.parse, urllib.request, zipfile
MAX = 2 * 10 ** 9; UNPACKED = 8 * 10 ** 9; COUNT = 60000
KINDS = {"linux": "Linux app", "windows": "Windows program", "android": "Android app", "web": "Web app", "maker": "Made with App Maker"}
CATS = {"game": "Games", "chat": "Chat & Web", "media": "Music & Video", "art": "Art & Design", "code": "Coding", "work": "Work & School", "tool": "Tools"}
class Bad(Exception): pass

# ---------------------------------------------------------------- getting it
def link(u):
    u = (u or "").strip().strip("<>"); m = re.fullmatch(r"\[[^\]]*\]\((\S+?)\)", u); u = m.group(1) if m else u
    p = urllib.parse.urlsplit(u)
    if p.scheme != "https" or not p.hostname or p.username or len(u) > 1500 or re.search(r"[\s\"'<>`\\]", u): raise Bad("The link has to start with https://")
    if "." not in p.hostname or p.port not in (None, 443): raise Bad("That link doesn't lead to a public website.")
    # pages that show a file instead of being one
    m = re.fullmatch(r"https://github\.com/([^/]+/[^/]+)/blob/(.+)", u); u = f"https://github.com/{m.group(1)}/raw/{m.group(2)}" if m else u
    m = re.match(r"https://drive\.google\.com/(?:file/d/|open\?id=|uc\?(?:.*&)?id=)([\w-]{20,})", u); u = f"https://drive.usercontent.google.com/download?id={m.group(1)}&export=download&confirm=t" if m else u
    if re.match(r"https://(?:www\.)?dropbox\.com/", u): u = re.sub(r"([?&])dl=0", r"\1dl=1", u) if "dl=0" in u else u if "dl=1" in u else u + ("&" if "?" in u else "?") + "dl=1"
    return u
def public(host):
    try: l = {i[4][0] for i in socket.getaddrinfo(host, 443, type=socket.SOCK_STREAM)}
    except OSError: raise Bad("The website in the link can't be found.")
    if os.environ.get("NEXOS_STORE_TEST"): return
    if any(not ipaddress.ip_address(a.split("%")[0]).is_global for a in l): raise Bad("That link doesn't lead to a public website.")
class Hop(urllib.request.HTTPRedirectHandler):
    max_redirections = 6
    def redirect_request(self, req, fp, code, msg, headers, new):
        p = urllib.parse.urlsplit(new)
        if p.scheme != "https" and not os.environ.get("NEXOS_STORE_TEST"): raise Bad("The link leads to an unsafe address (http).")
        if not os.environ.get("https_proxy") and not os.environ.get("HTTPS_PROXY"): public(p.hostname)
        return super().redirect_request(req, fp, code, msg, headers, new)
def fetch(u, to, limit=MAX, tell=None):
    """Downloads u into the file `to`. Returns name, size, sha256 and content type."""
    host = urllib.parse.urlsplit(u).hostname
    if not os.environ.get("https_proxy") and not os.environ.get("HTTPS_PROXY"): public(host)
    r = urllib.request.Request(u, headers={"User-Agent": "Nexos-Store/1 (+https://github.com/andpersan/nexos)", "Accept": "*/*"})
    try: h = urllib.request.build_opener(Hop).open(r, timeout=40)
    except Bad: raise
    except urllib.error.HTTPError as e: raise Bad("Nothing is at that link any more." if e.code in (404, 410) else "The file is private. Make it public first." if e.code in (401, 403) else f"The website answered with error {e.code}.")
    except (OSError, ValueError): raise Bad("The link couldn't be opened.")
    with h, open(to, "wb") as f:
        size = int(h.headers.get("Content-Length") or 0); got = 0; s = hashlib.sha256()
        if size > limit: raise Bad(f"The file is too big. The limit is {human(limit)}.")
        while True:
            try: b = h.read(1 << 18)
            except OSError: raise Bad("The download stopped halfway.")
            if not b: break
            got += len(b); s.update(b); f.write(b)
            if got > limit: raise Bad(f"The file is too big. The limit is {human(limit)}.")
            if tell: tell(got, size)
        if size and got < size: raise Bad("The download stopped halfway.")
        m = re.search(r"filename\*?=(?:UTF-8'')?\"?([^\";]+)", h.headers.get("Content-Disposition") or "", re.I)
        name = urllib.parse.unquote(m.group(1) if m else urllib.parse.urlsplit(h.url).path.split("/")[-1]) or "file"
        return dict(name=clean(name, 120), size=got, sha=s.hexdigest(), type=(h.headers.get("Content-Type") or "").split(";")[0].lower())
def human(n):
    for u in ("bytes", "KB", "MB", "GB"):
        if n < 1000 or u == "GB": return f"{n:.0f} {u}" if u == "bytes" or n >= 10 else f"{n:.1f} {u}"
        n /= 1000
def clean(t, n): # one tidy line
    return re.sub(r"\s+", " ", re.sub(r"[\x00-\x1f\x7f\u200b-\u200f\u202a-\u202e\u2060-\u206f\ufeff]", " ", str(t or ""))).strip()[:n].strip()
def slug(t): return re.sub(r"[^a-z0-9]+", "-", t.lower()).strip("-")[:40] or "app"

# ---------------------------------------------------------------- archives
def names(f, zipped):
    """[(name, size, is folder, looks runnable)] and it says so when something's off"""
    l = []; total = 0
    if zipped:
        try: z = zipfile.ZipFile(f); it = z.infolist()
        except (zipfile.BadZipFile, OSError, ValueError): raise Bad("The .zip is damaged.")
        if any(i.flag_bits & 1 for i in it): raise Bad("The .zip has a password. Send it without one.")
        rows = [(i.filename, i.file_size, i.is_dir(), stat.S_ISLNK(i.external_attr >> 16), bool((i.external_attr >> 16) & 0o111)) for i in it]
    else:
        rows = []
        try:
            with tarfile.open(f) as t:
                for i in t:
                    if not (i.isfile() or i.isdir() or i.issym() or i.islnk()): raise Bad("There's something in the archive that isn't a file.")
                    rows.append((i.name, i.size, i.isdir(), i.issym() or i.islnk(), bool(i.mode & 0o111)))
                    if len(rows) > COUNT: break
        except (tarfile.TarError, OSError, EOFError): raise Bad("The archive is damaged.")
    if len(rows) > COUNT: raise Bad("There are too many files in it.")
    for n, s, d, ln, x in rows:
        n = n.replace("\\", "/")
        if n.startswith("./"): n = n[2:]
        if n in ("", "."): continue
        if n.startswith("/") or re.match(r"[A-Za-z]:", n) or ".." in n.split("/") or "\0" in n: raise Bad("The archive wants to write outside its own folder.")
        total += s
        if total > UNPACKED: raise Bad("It's too big once it's unpacked.")
        if not n.startswith("__MACOSX/") and not n.endswith("/.DS_Store") and n != ".DS_Store": l.append((n.rstrip("/"), s, d or n.endswith("/"), x, ln))
    if not l: raise Bad("The archive is empty.")
    return l
def head(f, zipped, n, k=64):
    if zipped:
        with zipfile.ZipFile(f) as z:
            for i in z.infolist():
                if i.filename.replace("\\", "/").removeprefix("./") == n:
                    with z.open(i) as h: return h.read(k)
    else:
        with tarfile.open(f) as t:
            for i in t:
                if i.name.removeprefix("./") == n and i.isfile(): return t.extractfile(i).read(k)
    return b""
def elf(b): return b[:4] == b"\x7fELF"
def arch(b): return {62: "x86_64", 183: "arm64", 3: "x86", 40: "arm"}.get(int.from_bytes(b[18:20], "little"), "?") if elf(b) and b[5:6] == b"\1" else "?"
SKIP = re.compile(r"(?:unins\w*|uninstall\w*|setup|unitycrashhandler\w*|crashpad_handler|vc_?redist\S*|dxwebsetup|notification_helper|elevate|python\w*|7z\w*|ffmpeg|update\w*)\.exe$", re.I)
def pick(l, want, test, what):
    want = (want or "").strip().replace("\\", "/").strip("/")
    if want:
        hit = [n for n in l if n == want] or [n for n in l if n.split("/")[-1].lower() == want.split("/")[-1].lower()]
        if not hit: raise Bad(f"“{want}” isn't in the archive.")
        return min(hit, key=lambda n: n.count("/"))
    top = min(n.count("/") for n in l); l = [n for n in l if n.count("/") == top]
    if len(l) > 1: raise Bad(f"There's more than one {what} in it ({', '.join(x.split('/')[-1] for x in l[:4])}). Say which file starts it.")
    return l[0]
def archive(f, zipped, want):
    l = names(f, zipped); files = [(n, s, x) for n, s, d, x, ln in l if not d and not ln]; every = [n for n, _, _ in files]; unpacked = sum(s for _, s, _ in files)
    if zipped and "project.json" in every and maker(f): return dict(kind="maker", start="", unpacked=unpacked, files=len(files))
    if want:
        n = pick(every, want, None, "file"); b = head(f, zipped, n)
        if elf(b) or b[:2] == b"#!": cand, kind = [n], "linux"
        elif b[:2] == b"MZ": cand, kind = [n], "windows"
        elif re.search(r"\.html?$", n, re.I): cand, kind = [n], "web"
        else: raise Bad(f"“{n.split('/')[-1]}” isn't something that can be started.")
        return done(f, zipped, kind, n, b, unpacked, files)
    apk = [n for n in every if n.lower().endswith(".apk")]
    if apk:
        n = pick(apk, "", None, ".apk"); t = tempfile.NamedTemporaryFile(suffix=".apk")
        with t:
            if zipped:
                with zipfile.ZipFile(f) as z:
                    for i in z.infolist():
                        if i.filename.replace("\\", "/").removeprefix("./") == n: shutil.copyfileobj(z.open(i), t, 1 << 20)
            else: raise Bad("Put the .apk into a .zip.")
            t.flush(); inspect(t.name, "app.apk")
        return dict(kind="android", start=n, unpacked=unpacked, files=len(files))
    exe = [n for n in every if n.lower().endswith(".exe") and not SKIP.search(n)]; page = [n for n in every if re.search(r"(?:^|/)index\.html?$", n, re.I)]
    run = [n for n, s, x in files if (x or "." not in n.split("/")[-1] or re.search(r"\.(?:x86_64|appimage|sh|run)$", n, re.I)) and not re.search(r"\.(?:so(?:\.\d+)*|py|js|txt|pck|dll|json|png)$", n, re.I)]; elfs = [n for n in sorted(run, key=lambda n: n.count("/"))[:60] if elf(head(f, zipped, n))]
    ready = [n for n in elfs if re.search(r"\.x86_64$|\.appimage$", n, re.I)] or elfs
    if page and (not exe or min(n.count("/") for n in page) < min(n.count("/") for n in exe)) and not ready: n = pick(page, "", None, "web page"); return done(f, zipped, "web", n, b"", unpacked, files)
    if ready: n = pick(ready, "", None, "program"); return done(f, zipped, "linux", n, head(f, zipped, n), unpacked, files)
    if exe: n = pick(exe, "", None, ".exe"); return done(f, zipped, "windows", n, head(f, zipped, n), unpacked, files)
    sh = [n for n in run if n.lower().endswith(".sh")]
    if sh: n = pick(sh, "", None, "script"); return done(f, zipped, "linux", n, b"#!", unpacked, files)
    raise Bad("There's nothing in it that can be started. It needs a Linux program, an .exe or an index.html.")
def done(f, zipped, kind, n, b, unpacked, files):
    if kind == "linux" and elf(b) and arch(b) != "x86_64": raise Bad("The program is for another kind of processor. It has to be made for x86_64 (Intel and AMD).")
    return dict(kind=kind, start=n, unpacked=unpacked, files=len(files))
def maker(f):
    try:
        with zipfile.ZipFile(f) as z:
            i = z.getinfo("project.json")
            if i.file_size > 8_000_000: return None
            d = json.loads(z.read(i)); return d if isinstance(d, dict) and d.get("maker") else None
    except (KeyError, ValueError, zipfile.BadZipFile, OSError): return None

# ---------------------------------------------------------------- what is it?
def inspect(f, name="", want="", ctype=""):
    """{kind, start, unpacked, files, pack} for a downloaded file; Bad says in plain words what's wrong."""
    with open(f, "rb") as h: b = h.read(4096)
    n = name.lower()
    if not b: raise Bad("The file is empty.")
    if b[:4] == b"PK\3\4":
        with_apk = zipfile.is_zipfile(f) and "AndroidManifest.xml" in set(zipfile.ZipFile(f).namelist())
        if with_apk:
            z = zipfile.ZipFile(f).namelist(); libs = {x.split("/")[1] for x in z if x.startswith("lib/") and x.count("/") == 2}
            if not any(x.endswith(".dex") for x in z): raise Bad("That's a part of an Android app, not a whole one.")
            if libs and not libs & {"x86_64", "x86"}: raise Bad("The Android app is only for phone processors (ARM). Build it for x86_64 as well, then it runs on Nexos.")
            return dict(kind="android", start="", unpacked=0, files=0, pack="apk")
        if n.endswith((".jar", ".docx", ".xapk", ".apks", ".aab")): raise Bad("That kind of file can't be sent in. " + ("Export an .apk instead." if n.endswith((".xapk", ".apks", ".aab")) else ""))
        return dict(archive(f, True, want), pack="zip")
    if b[:2] == b"\x1f\x8b" or b[:6] == b"\xfd7zXZ\0" or b[:3] == b"BZh" or b[257:262] == b"ustar": return dict(archive(f, False, want), pack="tar")
    if elf(b):
        if arch(b) != "x86_64": raise Bad("The program is for another kind of processor. It has to be made for x86_64 (Intel and AMD).")
        return dict(kind="linux", start="", unpacked=0, files=0, pack="appimage" if b[8:10] == b"AI" else "elf")
    if b[:2] == b"MZ": return dict(kind="windows", start="", unpacked=0, files=0, pack="exe")
    if b[:8] == b"\xd0\xcf\x11\xe0\xa1\xb1\x1a\xe1" and n.endswith(".msi"): raise Bad("Windows installers (.msi) can't be sent in. Put the program's folder into a .zip instead.")
    if n.endswith(".deb") or b[:7] == b"!<arch>": raise Bad("Packages (.deb) can change the whole computer, so they aren't allowed. Send an AppImage or a .zip.")
    if n.endswith(".flatpak") or b[:7] == b"flatpak": raise Bad("Flatpaks belong on Flathub. Everything there is in the Store by itself.")
    if b[:6] in (b"Rar!\x1a\x07", b"7z\xbc\xaf\x27\x1c"): raise Bad("Please use a .zip instead of a .rar or .7z.")
    t = b.lstrip()[:400].lower()
    if t.startswith((b"<!doctype html", b"<html", b"<?xml", b"<head", b"<meta")) or ctype == "text/html":
        return dict(kind="web", start="", unpacked=0, files=0, pack="site")
    raise Bad("This isn't an app that Nexos can run. Send an AppImage, a .zip, an .exe, an .apk, or the address of a website.")
def unpack(f, pack, to):
    """Unpacks a checked archive. Links only stay when they lead somewhere inside."""
    names(f, pack == "zip"); os.makedirs(to, exist_ok=True)
    if pack == "zip":
        with zipfile.ZipFile(f) as z:
            for i in z.infolist():
                n = i.filename.replace("\\", "/").removeprefix("./"); p = os.path.join(to, n); m = i.external_attr >> 16
                if n.endswith("/") or i.is_dir(): os.makedirs(p, exist_ok=True); continue
                if stat.S_ISLNK(m): inside(to, p, z.read(i).decode("utf-8", "replace")); continue
                os.makedirs(os.path.dirname(p), exist_ok=True)
                with z.open(i) as a, open(p, "wb") as b:
                    while c := a.read(1 << 20): b.write(c)
                os.chmod(p, 0o755 if m & 0o111 else 0o644)
    else:
        with tarfile.open(f) as t: t.extractall(to, filter="data")
def inside(root, p, target):
    r = os.path.realpath(root)
    if not os.path.isabs(target) and os.path.realpath(os.path.join(os.path.dirname(p), target)).startswith(r + "/"): os.makedirs(os.path.dirname(p), exist_ok=True); os.symlink(target, p)
