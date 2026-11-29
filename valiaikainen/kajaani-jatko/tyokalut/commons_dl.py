import hashlib, json, os, re, sys, time, urllib.parse, urllib.request
OUT = sys.argv[1]
UA = {"User-Agent": "normipaiva-kartta/1.0 (reference images; slow crawl)"}
IDX = os.path.join(OUT, "index.json")
idx = json.load(open(IDX))
def get(url, tries=6):
    delay = 4.0
    for t in range(tries):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=60) as r:
                return r.status, r.read()
        except urllib.error.HTTPError as e:
            if e.code in (429, 503):
                time.sleep(delay); delay = min(delay * 2, 90); continue
            return e.code, b""
        except Exception:
            time.sleep(delay); delay = min(delay * 2, 90)
    return 0, b""
KEY = ["Buildings", "Street", "Kauppakatu", "Raatihuone", "Market", "History", "Black_and_white", "Church", "station",
       "Castle", "Town_Hall", "Theatre", "Hotel", "Kirkkokatu", "Kajaaninjoki", "Monument", "Statue", "Sculpture", "school", "lyseo"]
def prio(f):
    cats = " ".join(idx["files"][f]["cats"])
    p = 0
    if re.search(r"(19[0-9]{2})", f) and not re.search(r"20[0-9]{2}", f):
        p -= 5
    if re.search(r"Black_and_white|History", cats):
        p -= 4
    p -= sum(1 for k in KEY if k.lower() in cats.lower())
    return p
files = sorted(idx["files"], key=prio)
ok = sum(1 for f in files if idx["files"][f].get("path"))
for i, f in enumerate(files):
    ext = f.rsplit(".", 1)[-1].lower()
    if ext not in ("jpg", "jpeg", "png", "tif", "tiff", "gif", "webp") or idx["files"][f].get("path"):
        continue
    name = f.replace(" ", "_")
    dst = os.path.join(OUT, "img", re.sub(r'[^A-Za-z0-9._-]', '_', name))
    if not dst.lower().endswith((".jpg", ".jpeg", ".png")):
        dst += ".jpg"
    h = hashlib.md5(name.encode()).hexdigest()
    q = urllib.parse.quote(name)
    st, b = 0, b""
    if ext in ("jpg", "jpeg", "png"):
        st, b = get("https://ftpmirror.your.org/pub/wikimedia/images/wikipedia/commons/%s/%s/%s" % (h[0], h[:2], q), tries=1)
        if st == 200 and len(b) > 6_000_000:
            st = 0
    if st != 200:
        th = "%s/%s/%s/1280px-%s" % (h[0], h[:2], q, q) + (".jpg" if ext in ("tif", "tiff", "gif", "webp") else "")
        st, b = get("https://thumb.wikimedia.org/wikipedia/commons/thumb/" + th)
        time.sleep(2.0)
    if st == 200 and len(b) > 2000:
        open(dst, "wb").write(b); ok += 1; idx["files"][f]["path"] = dst
    else:
        idx["files"][f]["err"] = st
    if i % 10 == 0:
        json.dump(idx, open(IDX, "w"), ensure_ascii=False)
        print("kuvia %d / %d (%d käsitelty)" % (ok, len(files), i + 1), flush=True)
json.dump(idx, open(IDX, "w"), ensure_ascii=False)
print("VALMIS kuvia %d / %d" % (ok, len(files)), flush=True)
