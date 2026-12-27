#!/usr/bin/env python3
"""The Store's helper on GitHub. It answers the issues people open to send something in. See .github/workflows/store.yml
  bot.py check      looks at what was sent and writes down what it found
  bot.py approve    the label "approved": puts exactly what was checked into the Store
  bot.py remove     the label "removed": takes it out again
  bot.py review     an issue "Review: ...": stars and a few words about an app
The Store reads the branch "store": apps.json, pictures, small files and reviews. Nothing people send is ever run here."""
import base64, datetime, io, json, os, re, shutil, subprocess, sys, tempfile, time, urllib.error, urllib.parse, urllib.request, zipfile
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "overlay/usr/share/nexos/store"))
import appcheck as A
import looks as L
REPO = os.environ.get("GITHUB_REPOSITORY", "andpersan/nexos"); API = os.environ.get("GITHUB_API_URL", "https://api.github.com"); TOKEN = os.environ.get("GH_TOKEN", ""); BOT = "github-actions[bot]"
GIT = os.environ.get("NEXOS_STORE_GIT", f"https://x-access-token:{TOKEN}@github.com/{REPO}"); EV = json.load(open(os.environ["GITHUB_EVENT_PATH"], encoding="utf-8")) if os.environ.get("GITHUB_EVENT_PATH") else {}
SMALL = 24 * 10 ** 6
def api(method, path, body=None):
    r = urllib.request.Request(API + path, method=method, data=json.dumps(body).encode() if body is not None else None, headers={"Authorization": "Bearer " + TOKEN, "Accept": "application/vnd.github+json", "X-GitHub-Api-Version": "2022-11-28", "User-Agent": "nexos-store"})
    for t in range(3):
        try:
            with urllib.request.urlopen(r, timeout=40) as h: b = h.read(); return json.loads(b) if b else None
        except urllib.error.HTTPError as e:
            if e.code < 500 or t == 2: raise
        except OSError:
            if t == 2: raise
        time.sleep(2 + t * 4)
R = f"/repos/{REPO}"
def comment(n, t): api("POST", f"{R}/issues/{n}/comments", {"body": t})
def comments(n):
    l = []; p = 1
    while True:
        c = api("GET", f"{R}/issues/{n}/comments?per_page=100&page={p}"); l += c
        if len(c) < 100: return l
        p += 1
LABELS = {"app": ("3E6DF0", "Somebody made an app"), "look": ("A855F7", "A look or a wallpaper"), "ready": ("22A565", "Checked, waiting for your yes"), "needs work": ("E5A11A", "Something has to be fixed first"), "approved": ("1C9FB5", "Add this to put it in the Store"), "removed": ("EB4D4B", "Add this to take it out of the Store"), "review": ("8A93A5", "Stars for an app"), "report": ("EB4D4B", "Something's wrong with an app")}
def labels(n, add=(), drop=()):
    for l in add:
        c, d = LABELS[l]
        try: api("POST", f"{R}/labels", {"name": l, "color": c, "description": d})
        except urllib.error.HTTPError: pass   # it's there already
    if add: api("POST", f"{R}/issues/{n}/labels", {"labels": list(add)})
    for l in drop:
        try: api("DELETE", f"{R}/issues/{n}/labels/{urllib.parse.quote(l)}")
        except urllib.error.HTTPError: pass
def everylabel():
    for l, (c, d) in LABELS.items():
        try: api("POST", f"{R}/labels", {"name": l, "color": c, "description": d})
        except urllib.error.HTTPError: pass
def safe(t, n=300): # what people wrote, without pings, pictures or html
    return re.sub(r"([\\`*_{}\[\]()#+!|<>~$])", r"\\\1", A.clean(t, n)).replace("@", "@\u200b")

# ---------------------------------------------------------------- what's in the issue
FIELDS = {"name": "Name", "sum": "In one sentence", "desc": "About it", "file": "File or link", "start": "Which file starts it", "ver": "Version", "cat": "Kind", "icon": "Icon", "shots": "Pictures", "site": "Website", "look": "Look code", "paper": "Wallpaper"}
def form(body):
    out = {}; known = {v.lower(): k for k, v in FIELDS.items()}; at = None
    for line in (body or "").replace("\r\n", "\n").split("\n"):
        m = re.fullmatch(r"### (.{1,60}?)\s*", line); k = known.get(m.group(1).lower()) if m else None
        if k and k not in out: at = k; out[k] = []
        elif m and not k and at != "desc": at = None
        elif at: out[at].append(line)
    out = {k: "\n".join(v).strip() for k, v in out.items()}; return {k: "" if v in ("_No response_", "None") else v for k, v in out.items()}
def links(t): return list(dict.fromkeys(u.rstrip(".,)") for u in re.findall(r"https://[^\s\"'<>)\]]+", t or "")))
def picture(u, to, w, h, square=False, kind="JPEG"):
    from PIL import Image, ImageOps
    Image.MAX_IMAGE_PIXELS = 60_000_000; t = to + ".in"
    if u.startswith("/"): shutil.copy(u, t)   # out of a project, not from the internet
    else: A.fetch(A.link(u), t, 30_000_000)
    try:
        with Image.open(t) as im:
            if im.format not in ("PNG", "JPEG", "WEBP", "GIF"): raise A.Bad("Pictures have to be .png, .jpg or .webp.")
            im.load(); im = ImageOps.exif_transpose(im)
            if square and (min(im.size) < 64 or not .8 < im.width / im.height < 1.25): raise A.Bad("The icon has to be square and at least 64 pixels wide. 256 is best.")
            if kind == "PNG": im = im.convert("RGBA"); im.thumbnail((w, h), Image.LANCZOS)
            else: a = im.convert("RGBA"); im = Image.new("RGB", a.size, "white"); im.paste(a, mask=a.getchannel("A")); im.thumbnail((w, h), Image.LANCZOS)
            im.save(to, kind, **({"quality": 86, "optimize": True} if kind == "JPEG" else {"optimize": True})); return im.size
    except A.Bad: raise
    except Exception: raise A.Bad("One of the pictures can't be opened. Use a .png or .jpg.")
    finally:
        if os.path.exists(t): os.remove(t)
def virus(f):
    if not shutil.which("clamscan"): return None, "No virus scan this time"
    p = subprocess.run(["clamscan", "--no-summary", "--infected", "--max-filesize=2000M", "--max-scansize=2000M", "--max-files=60000", f], capture_output=True, text=True)
    if p.returncode == 0: return True, "Nothing found"
    m = re.search(r": (\S+) FOUND", p.stdout); return (False, "Found " + safe(m.group(1), 80)) if p.returncode == 1 else (None, "The virus scan didn't work this time")

# ---------------------------------------------------------------- check
MARK = re.compile(r"<!-- nexos-store:([A-Za-z0-9+/=]+) -->")
def check():
    i = EV["issue"]; n = i["number"]; who = i["user"]["login"]; f = form(i["body"]); isLook = i["title"].lower().startswith("look:") or ("look" in f or "paper" in f) and "file" not in f; tmp = tempfile.mkdtemp(); wrong = []; notes = []
    everylabel(); had = {l["name"] for l in i["labels"]}
    def trying(fn, *a):
        try: return fn(*a)
        except A.Bad as e: wrong.append(str(e)); return None
    name = A.clean(f.get("name"), 40); summ = A.clean(f.get("sum"), 110); d = dict(what="look" if isLook else "app", issue=n, by=who, name=name, sum=summ, desc=re.sub(r"\n{3,}", "\n\n", re.sub(r"[^\S\n]+", " ", f.get("desc", ""))).strip()[:4000], ver=A.clean(f.get("ver"), 20) or "1.0")
    if len(name) < 2: wrong.append("It needs a name.")
    if len(summ) < 5: wrong.append("Say in one sentence what it is.")
    d["id"] = who.lower() + "." + A.slug(name)
    if isLook:
        r = trying(L.read, f.get("look", "")) if f.get("look") else {}
        d["look"] = r or {}; u = links(f.get("paper"))
        if u:
            z = trying(picture, u[0], tmp + "/paper.jpg", 3840, 2400)
            if z and min(z) < 700: wrong.append("The wallpaper is too small. 1920 × 1080 or bigger looks good.")
            d["paper"] = u[0]
        if not d["look"] and not u and not wrong: wrong.append("There's neither a look code nor a wallpaper in it.")
    else:
        u = links(f.get("file")); info = None; site = A.clean(f.get("site"), 300); d["site"] = (trying(A.link, site) or "") if site else ""
        d["cat"] = next((k for k, v in A.CATS.items() if A.clean(f.get("cat"), 40).lower() in (k, v.lower())), "tool")
        if not u: wrong.append("There's no file and no link. Drop the file into the box, or paste a link that starts with https://")
        else:
            d["url"] = trying(A.link, u[0])
            if d["url"]:
                got = trying(A.fetch, d["url"], tmp + "/file")
                if got:
                    info = trying(A.inspect, tmp + "/file", got["name"], A.clean(f.get("start"), 200), got["type"])
                    if info: d.update(info, size=got["size"], sha=got["sha"], file=got["name"])
                    if info and info["pack"] == "site": d["sha"] = ""; d["size"] = 0
                    if info and info["kind"] == "maker": d["cat"] = d["cat"] if f.get("cat") else "game"
                    if info and info["pack"] != "site":
                        ok, said = virus(tmp + "/file"); d["virus"] = said
                        if ok is False: wrong.append("The virus scanner doesn't like the file: " + said)
                    if info and info["kind"] in ("linux", "windows", "android") and "user-attachments" not in d["url"] and re.search(r"/latest/|/raw/(?:main|master)/|drive\.usercontent|dropbox", d["url"]): notes.append("The link looks like one where the file can change. Whenever it does, the Store stops offering the app until the new file has been checked.")
        ic = links(f.get("icon"))
        if ic and trying(picture, ic[0], tmp + "/icon.png", 256, 256, True, "PNG"): d["icon"] = ic[0]
        elif not ic and not (info and info["kind"] == "maker"): wrong.append("It needs an icon: a square .png.")
        d["shots"] = [x for x in links(f.get("shots"))[:4] if trying(picture, x, tmp + "/shot.jpg", 1280, 1280)]
    shutil.rmtree(tmp, ignore_errors=True); kind = "look" if isLook else "app"
    if wrong:
        wrong = list(dict.fromkeys(wrong)); labels(n, [kind, "needs work"], [l for l in ("ready", "approved") if l in had])
        comment(n, f"Thanks for sending this in! It isn't ready yet:\n\n" + "\n".join("- " + w for w in wrong) + "\n\nEdit your first message above to fix it. I look at it again by myself."); return
    st = base64.b64encode(json.dumps(d, ensure_ascii=False).encode()).decode(); rows = [("Id", "`" + d["id"] + "`")]
    if isLook: rows += [("Look", ", ".join(sorted(d["look"])) or "none"), ("Wallpaper", "yes" if d.get("paper") else "no")]
    else:
        rows += [("What it is", A.KINDS[d["kind"]] + ("" if d["pack"] != "site" else " (a website)")), ("Version", safe(d["ver"]))]
        if d["size"]: rows += [("File", safe(d["file"], 80) + ", " + A.human(d["size"]) + (f", {d['files']} file{'s' * (d['files'] > 1)} inside" if d.get("files") else "")), ("Starts with", safe(d["start"], 120) or "itself"), ("SHA-256", "`" + d["sha"] + "`"), ("Virus scan", d.get("virus", ""))]
        rows += [("What it can reach", {"linux": "Runs in a box. It can't see anybody's files unless they allow it", "windows": "Runs in a box. It can't see anybody's files unless they allow it", "android": "Only what Android lets it", "web": "Only what a website can", "maker": "Nothing outside its own window"}[d["kind"]])]
    if i.get("state") == "closed": api("PATCH", f"{R}/issues/{n}", {"state": "open"})   # a new version of something that's in the Store
    labels(n, [kind, "ready"], [l for l in ("needs work", "approved") if l in had])
    comment(n, "Everything's there, thank you! Now a person has to say yes.\n\n| | |\n|---|---|\n" + "\n".join(f"| {a} | {b} |" for a, b in rows) + "\n" + "".join("\n> " + x + "\n" for x in notes) + f"\n**For the owner of this repository:** try it in Nexos under **Store › Send yours in › Try number {n}**. If you like it, add the label **approved** on the right side, and it's in the Store a minute later.\n\nIf the first message is changed, all of this starts again.\n\n<!-- nexos-store:{st} -->")

# ---------------------------------------------------------------- the branch "store"
def git(*a, cwd=None, ok=False):
    p = subprocess.run(["git", "-c", "user.name=Nexos Store", "-c", "user.email=nexos@users.noreply.github.com", *a], cwd=cwd, capture_output=True, text=True)
    if p.returncode and not ok: raise SystemExit("git " + a[0] + ": " + p.stderr.replace(TOKEN or "\0", "***")[-600:])
    return p
def change(why, fn):
    """Clones the branch, lets fn(dir, catalog) change it, and pushes. Starts over when somebody else was faster."""
    for t in range(6):
        d = tempfile.mkdtemp()
        if git("clone", "-q", "--depth", "1", "--branch", "store", GIT, d, ok=True).returncode:
            shutil.rmtree(d); d = tempfile.mkdtemp(); git("init", "-q", "-b", "store", d); git("remote", "add", "origin", GIT, cwd=d)
            open(d + "/README.md", "w").write("# The Nexos Store\n\nNexos computers read this branch. It's written by the check in `.github/workflows/store.yml`, so please don't change it by hand.\n")
        try: c = json.load(open(d + "/apps.json", encoding="utf-8"))
        except FileNotFoundError: c = {"v": 1, "apps": [], "looks": [], "gone": []}
        r = fn(d, c)
        if r is False: shutil.rmtree(d); return False
        c["updated"] = int(time.time()); json.dump(c, open(d + "/apps.json", "w", encoding="utf-8"), ensure_ascii=False, indent=1)
        git("add", "-A", cwd=d); git("commit", "-q", "-m", why[:70], cwd=d, ok=True); p = git("push", "-q", "origin", "store", cwd=d, ok=True); shutil.rmtree(d)
        if p.returncode == 0: return True
        time.sleep(2 + 3 * t)
    raise SystemExit("The branch couldn't be changed: " + p.stderr.replace(TOKEN or "\0", "***")[-300:])
def boss():
    who = EV["sender"]["login"]
    return who.lower() == REPO.split("/")[0].lower() or api("GET", f"{R}/collaborators/{who}/permission").get("permission") in ("admin", "write", "maintain")
def state(n):
    for c in reversed(comments(n)):
        m = MARK.search(c["body"] or "")
        if c["user"]["login"] == BOT and m: return json.loads(base64.b64decode(m.group(1)))
def approve():
    n = EV["issue"]["number"]
    if not boss(): return
    d = state(n)
    if not d or "ready" not in {l["name"] for l in EV["issue"]["labels"]}: labels(n, drop=["approved"]); comment(n, "This one hasn't passed the check, so it can't go into the Store yet."); return
    tmp = tempfile.mkdtemp(); pics = []
    try:
        if d.get("sha"): # the very same file that was checked
            got = A.fetch(d["url"], tmp + "/file")
            if got["sha"] != d["sha"]: raise A.Bad("The file behind the link isn't the one that was checked any more.")
        if d.get("icon"): picture(d["icon"], tmp + "/icon.png", 256, 256, True, "PNG")
        elif d.get("kind") == "maker":   # App Maker puts the icon into the project
            try:
                with zipfile.ZipFile(tmp + "/file") as z:
                    if z.getinfo("icon.png").file_size < 4_000_000: open(tmp + "/own.png", "wb").write(z.read("icon.png")); picture(tmp + "/own.png", tmp + "/icon.png", 256, 256, True, "PNG")
            except (KeyError, zipfile.BadZipFile, A.Bad): pass
        for k, u in enumerate(d.get("shots", [])): pics.append(picture(u, f"{tmp}/{k}.jpg", 1280, 1280))
        if d.get("paper"): picture(d["paper"], tmp + "/paper.jpg", 3840, 2400); picture(d["paper"], tmp + "/small.jpg", 640, 400)
    except A.Bad as e: labels(n, ["needs work"], ["approved", "ready"]); comment(n, f"It didn't get into the Store: {e}\n\nEdit the first message to have it checked again."); return
    def put(b, c):
        key = "looks" if d["what"] == "look" else "apps"; old = next((x for x in c[key] if x["id"] == d["id"]), None); e = {k: d[k] for k in ("id", "name", "sum", "desc", "ver", "by") if d.get(k)}
        for s in ("icons", "shots", "files", "papers"): os.makedirs(f"{b}/{s}", exist_ok=True)
        v = str(int(time.time()))[-7:]   # a new name for every version, so nobody sees an old picture
        for s in ("icons", "shots", "papers"): [os.remove(f"{b}/{s}/{x}") for x in os.listdir(f"{b}/{s}") if x.startswith(d["id"] + "@")]
        def keep(src, to): shutil.copy(src, f"{b}/{to}"); return to
        if d["what"] == "app":
            e.update({k: d[k] for k in ("kind", "pack", "cat", "url", "size", "sha", "file", "start", "unpacked", "site") if d.get(k)})
            if os.path.exists(tmp + "/icon.png"): e["icon"] = keep(tmp + "/icon.png", f"icons/{d['id']}@{v}.png")
            e["shots"] = [dict(src=keep(f"{tmp}/{k}.jpg", f"shots/{d['id']}@{v}-{k}.jpg"), w=w, h=h) for k, (w, h) in enumerate(pics)]
            if d["kind"] == "maker" or (d["size"] and d["size"] < SMALL and "user-attachments" in d["url"]): # what was dropped into the issue is kept here
                [os.remove(f"{b}/files/{x}") for x in os.listdir(f"{b}/files") if x.startswith(d["id"] + "@")]; e["url"] = keep(tmp + "/file", f"files/{d['id']}@{v}.{'zip' if d['pack'] == 'zip' else 'bin'}") if d["size"] < 90_000_000 else d["url"]
        else:
            e["look"] = d["look"]
            if d.get("paper"): e["paper"] = keep(tmp + "/paper.jpg", f"papers/{d['id']}@{v}.jpg"); e["small"] = keep(tmp + "/small.jpg", f"papers/{d['id']}@{v}-s.jpg")
        e.update(issue=n, date=old["date"] if old else int(time.time()), new=int(time.time()))
        for k in ("stars", "votes"):
            if old and k in old: e[k] = old[k]
        c[key] = [e] + [x for x in c[key] if x["id"] != d["id"]]; c["gone"] = [g for g in c["gone"] if g != d["id"]]
    change("Add " + d["name"], put); shutil.rmtree(tmp, ignore_errors=True); labels(n, drop=["ready", "removed"])
    comment(n, f"**{safe(d['name'], 40)}** is in the Store now. Every Nexos computer sees it within the hour.\n\nA new version? Change the link and the version number in the first message above, and it's checked again.")
    api("PATCH", f"{R}/issues/{n}", {"state": "closed", "state_reason": "completed"})
def remove():
    n = EV["issue"]["number"]
    if not boss(): return
    if EV["issue"]["title"].lower().startswith("review:"): return stars(True)
    hit = []
    def out(b, c):
        for k in ("apps", "looks"):
            for x in [x for x in c[k] if x["issue"] == n]:
                hit.append(x); c[k].remove(x); c["gone"] = [x["id"]] + c["gone"][:400]
                for s in ("icons", "shots", "files", "papers"):
                    if os.path.isdir(f"{b}/{s}"): [os.remove(f"{b}/{s}/{y}") for y in os.listdir(f"{b}/{s}") if y.startswith(x["id"] + "@")]
        return None if hit else False
    change("Remove an app", out); labels(n, drop=["approved", "ready"]); comment(n, "It's out of the Store." if hit else "It isn't in the Store."); api("PATCH", f"{R}/issues/{n}", {"state": "closed", "state_reason": "not_planned"})

# ---------------------------------------------------------------- stars
def stars(gone=False):
    i = EV["issue"]; n = i["number"]; who = i["user"]["login"].lower(); b = (i["body"] or "").replace("\r\n", "\n"); m = re.search(r"^App: `?([a-z0-9][a-z0-9.-]{2,90})`?\s*$", b, re.M); s = re.search(r"^Stars: ([★☆]{5}|[1-5])\s*$", b, re.M); found = []
    k = s and (s.group(1).count("★") or (int(s.group(1)) if s.group(1).isdigit() else 0)); text = re.sub(r"[ \t]+", " ", re.sub(r"\n{3,}", "\n\n", b.split("\n---\n", 1)[1] if "\n---\n" in b else "")).strip()[:1200]
    def rate(d, c):
        a = next((x for x in c["apps"] + c["looks"] if m and x["id"] == m.group(1)), None)
        if not a or not k: return False
        os.makedirs(d + "/reviews", exist_ok=True); p = f"{d}/reviews/{a['id']}.json"
        try: l = json.load(open(p, encoding="utf-8"))
        except FileNotFoundError: l = []
        l = [x for x in l if x["by"].lower() != who]
        if not gone: l.insert(0, dict(by=i["user"]["login"], stars=k, text=text, t=int(time.time()), issue=n))
        json.dump(l[:500], open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=1); a["votes"] = len(l); a["stars"] = round(sum(x["stars"] for x in l) / len(l), 2) if l else 0; found.append(a)
    labels(n, ["review"]); ok = change("A review", rate); comment(n, "Thank you! Your stars show up in the Store within the hour. Want to change them? Edit your message." if ok and not gone else "It's gone." if ok else "I couldn't tell which app this is about. Please write the review from the Store."); api("PATCH", f"{R}/issues/{n}", {"state": "closed", "state_reason": "completed" if ok else "not_planned"})
if __name__ == "__main__": {"check": check, "approve": approve, "remove": remove, "review": stars}[sys.argv[1]]()
