"""Kajaanin Commons-kuvat: luokat HTML-sivuilta (API antaa 429), tiedostot your.org-peilistä tai esikatselukokona
thumb.wikimedia.orgista. Tallentaa index.jsonin (tiedosto, luokat) ja kuvat kansioon."""
import hashlib, json, os, re, sys, time, urllib.parse, urllib.request, html

OUT = sys.argv[1]
UA = {"User-Agent": "normipaiva-kartta/1.0 (reference images; slow crawl)"}
os.makedirs(os.path.join(OUT, "img"), exist_ok=True)
IDX = os.path.join(OUT, "index.json")
idx = json.load(open(IDX)) if os.path.exists(IDX) else {"files": {}, "cats": {}}

def get(url, tries=8):
    delay = 3.0
    for t in range(tries):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=60) as r:
                return r.status, r.read()
        except urllib.error.HTTPError as e:
            if e.code in (429, 503):
                time.sleep(delay); delay = min(delay * 2, 120); continue
            return e.code, b""
        except Exception:
            time.sleep(delay); delay = min(delay * 2, 120)
    return 0, b""

def cat_page(cat):
    files, subs, url = [], [], "https://commons.wikimedia.org/wiki/Category:" + urllib.parse.quote(cat)
    while url:
        st, b = get(url)
        time.sleep(2.0)
        if st != 200:
            print("luokka", cat, st, flush=True); break
        h = b.decode("utf-8", "replace")
        m = re.search(r'id="mw-subcategories"(.*?)</div>\s*</div>\s*</div>', h, re.S)
        if m:
            subs += [html.unescape(urllib.parse.unquote(x)) for x in re.findall(r'href="/wiki/Category:([^"#?]+)"', m.group(1))]
        files += [html.unescape(urllib.parse.unquote(x)) for x in re.findall(r'href="/wiki/File:([^"#?]+)"', h)]
        nx = re.search(r'href="([^"]*filefrom=[^"]*)"[^>]*>next page', h)
        url = "https://commons.wikimedia.org" + html.unescape(nx.group(1)) if nx else None
    return sorted(set(files)), sorted(set(subs))

def want_cat(c):
    return re.search(r"Kajaan|Kajaani", c) is not None and not re.search(r"Vuolijoki|Otanmäki|Paltaniemi airport", c)

queue, depth = [("Kajaani", 0)], {}
seen = set(idx["cats"].keys())
while queue:
    cat, d = queue.pop(0)
    if cat in seen and cat in idx["cats"]:
        files, subs = idx["cats"][cat]["files"], idx["cats"][cat]["subs"]
    else:
        files, subs = cat_page(cat)
        idx["cats"][cat] = {"files": files, "subs": subs, "depth": d}
        json.dump(idx, open(IDX, "w"), ensure_ascii=False)
        print("luokka %s (%d): %d tiedostoa, %d alaluokkaa" % (cat, d, len(files), len(subs)), flush=True)
    seen.add(cat)
    for f in files:
        idx["files"].setdefault(f, {"cats": []})
        if cat not in idx["files"][f]["cats"]:
            idx["files"][f]["cats"].append(cat)
    if d < 5:
        for s in subs:
            if s not in seen and want_cat(s) and all(s != q[0] for q in queue):
                queue.append((s, d + 1))
json.dump(idx, open(IDX, "w"), ensure_ascii=False)
print("luokat valmis: %d luokkaa, %d tiedostoa" % (len(idx["cats"]), len(idx["files"])), flush=True)

ok = 0
for i, f in enumerate(sorted(idx["files"])):
    ext = f.rsplit(".", 1)[-1].lower()
    if ext not in ("jpg", "jpeg", "png", "tif", "tiff", "gif", "webp"):
        continue
    name = f.replace(" ", "_")
    dst = os.path.join(OUT, "img", re.sub(r'[^A-Za-z0-9._-]', '_', name))
    if not dst.lower().endswith((".jpg", ".jpeg", ".png")):
        dst += ".jpg"
    if os.path.exists(dst) and os.path.getsize(dst) > 2000:
        ok += 1; idx["files"][f]["path"] = dst; continue
    h = hashlib.md5(name.encode()).hexdigest()
    q = urllib.parse.quote(name)
    st, b = 0, b""
    if ext in ("jpg", "jpeg", "png"):
        st, b = get("https://ftpmirror.your.org/pub/wikimedia/images/wikipedia/commons/%s/%s/%s" % (h[0], h[:2], q), tries=2)
        if st == 200 and len(b) > 6_000_000:
            st = 0  # liian iso: esikatselukoko riittää
    if st != 200:
        th = "%s/%s/%s/1600px-%s" % (h[0], h[:2], q, q) + (".jpg" if ext in ("tif", "tiff", "gif", "webp") else "")
        st, b = get("https://thumb.wikimedia.org/wikipedia/commons/thumb/" + th)
        if st != 200:
            st, b = get("https://upload.wikimedia.org/wikipedia/commons/thumb/" + th, tries=4)
        time.sleep(1.5)
    if st == 200 and len(b) > 2000:
        open(dst, "wb").write(b); ok += 1; idx["files"][f]["path"] = dst
    else:
        idx["files"][f]["err"] = st
    if i % 20 == 0:
        json.dump(idx, open(IDX, "w"), ensure_ascii=False)
        print("kuvia %d/%d" % (ok, len(idx["files"])), flush=True)
json.dump(idx, open(IDX, "w"), ensure_ascii=False)
print("VALMIS kuvia %d / %d tiedostoa" % (ok, len(idx["files"])), flush=True)
