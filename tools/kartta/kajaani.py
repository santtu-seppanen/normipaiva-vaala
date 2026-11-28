"""Kajaanin keskusta (assets/kajaani/kartta.json ja maasto.bin) samoilla lähteillä kuin mökki ja Vaala.

Kajaani on 1:1 ilman tiivistyksiä: kehyksen origo on Kajaanin rautatieaseman (OSM 157295018) keskellä, x itään,
z etelään, metreinä (lon x 111 320 x cos(lat0), lat x 111 320 kuten mökin kartta.json). 90-luvun tila: OSM:n
nykyisistä kohteista pudotetaan vuoden 1999 jälkeen rakennetut (DROP_*-taulukot ja start_date), ks.
docs/pelin-sisalto.md "Kajaani".

Lähteet (ks. LUEMINUT.md):
- OSM-ote https://api.openstreetmap.org/api/0.6/map?bbox=27.712,64.214,27.756,64.234 (--osm) sekä vesialueiden
  relaatiot kokonaisina (--osm-lisa): relation/444013/full (Oulujärvi, johon Kajaaninjoen uoma kuuluu) ja
  relation/18103441/full (Kaupunginlampi). Kartan API palauttaa relaatiosta vain otteen sisällä olevat jäsenet.
- MML:n korkeusmalli 2 m, lehdet Q5214D, Q5214F, Q5223C, Q5223E (--lehdet).

Tuotos:
- maasto.bin: "KAJ1", nx, nz (u32), x0, z0, cell (f32), maanpinta nx*nz f32 (vesiruuduissa pohja 1,2 m pinnan
  alla), vedenpinta nx*nz f32 (-1000 = ei vettä lähellä), maankäyttö nx*nz u8 (CODES).
- kartta.json: tiet, radat, rakennukset, laiturit, parkit, kävelyalueet, puut, nimetyt paikat ja leikkiala.

Ajo: python3 tools/kartta/kajaani.py --lehdet <kansio> --osm <kajaani.osm> --osm-lisa <rel_444013.osm> <rel_18103441.osm>
Riippuvuudet: numpy, pillow, tifffile, imagecodecs (requirements.txt).
"""
import argparse
import json
import math
import os
import struct
import sys
import xml.etree.ElementTree as ET

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kartta import tm35  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "kajaani")

LAT0, LON0 = 64.2199934, 27.7385040  # Kajaanin rautatieasema (Nominatim, OSM 157295018)
M_PER_DEG = 111320.0
BBOX = (27.712, 64.214, 27.756, 64.234)  # länsi, etelä, itä, pohjoinen
CELL = 4.0
WATER_DEPTH = 1.2

CODES = {"forest": 0, "grass": 1, "yard": 2, "paved": 3, "water": 4, "rail": 5, "gravel": 6}

# 90-luvun Kajaani: vuoden 1999 jälkeen rakennetut tai muuten väärät rakennukset pois (OSM-tunniste: syy).
# Täydennetään esikuvien mukaan (docs/pelin-sisalto.md "Kajaani").
DROP_BUILDINGS = {
    827696810: "Raatikeskus (Kauppakatu 30), avattu 2021",
    953685013: "Raatikeskuksen parkkihalli, 2021",
    336869005: "Vesiliikuntakeskus Kaukavesi (Jokikatu 5), 2013",
    121260111: "Prisma (Veturitie 1), 2000-luku: 90-luvulla ratapihaa (VARMISTA vuosi)",
    121260113: "ABC-katos (Veturitie 1), 2000-luku",
    1109034010: "Sammonkaaren kerrostalo (Sammonkatu 14), 2020-luku: 90-luvulla linja-autoasema",
    826153646: "Sammonkaaren pikkurakennus (Sammonkatu 14), 2020-luku: 90-luvulla linja-autoaseman piha",
}
# Nimen osat, joiden rakennukset ovat 2000-luvulta (varmistettu lähteistä, ks. docs).
DROP_NAMES = []

ROAD_W = {"motorway": 14, "trunk": 12, "trunk_link": 7, "primary": 11, "primary_link": 7, "secondary": 10,
          "secondary_link": 7, "tertiary": 9, "tertiary_link": 6, "unclassified": 6.5, "residential": 7,
          "living_street": 6, "service": 4.5, "pedestrian": 6, "track": 3.0, "cycleway": 3.0, "footway": 2.5,
          "path": 1.8, "steps": 2.2, "bridleway": 2.0, "corridor": 0}


def local(lat, lon):
    return ((lon - LON0) * math.cos(LAT0 * math.pi / 180.0) * M_PER_DEG, -(lat - LAT0) * M_PER_DEG)


class Data:
    def __init__(self):
        self.node, self.node_tag, self.way, self.rel = {}, {}, {}, {}

    def read(self, path):
        cur = None
        for ev, el in ET.iterparse(path, events=("start", "end")):
            if ev == "end":
                if el.tag in ("node", "way", "relation"):
                    cur = None
                    el.clear()
                continue
            t = el.tag
            if t == "node":
                nid = el.get("id")
                self.node[nid] = local(float(el.get("lat")), float(el.get("lon")))
                cur = ("n", nid)
            elif t == "way":
                cur = ("w", el.get("id"))
                self.way.setdefault(cur[1], {"id": cur[1], "nd": [], "tag": {}})
                self.way[cur[1]]["nd"] = []
            elif t == "relation":
                cur = ("r", el.get("id"))
                self.rel[cur[1]] = {"id": cur[1], "mem": [], "tag": {}}
            elif t == "nd" and cur and cur[0] == "w":
                self.way[cur[1]]["nd"].append(el.get("ref"))
            elif t == "member" and cur and cur[0] == "r":
                self.rel[cur[1]]["mem"].append((el.get("type"), el.get("ref"), el.get("role")))
            elif t == "tag" and cur:
                k, v = el.get("k"), el.get("v")
                if cur[0] == "n":
                    self.node_tag.setdefault(cur[1], {})[k] = v
                elif cur[0] == "w":
                    self.way[cur[1]]["tag"][k] = v
                else:
                    self.rel[cur[1]]["tag"][k] = v

    def pts(self, ids):
        return [self.node[i] for i in ids if i in self.node]

    def rings(self, r, role):
        segs = [list(self.way[m[1]]["nd"]) for m in r["mem"]
                if m[0] == "way" and m[1] in self.way and ((m[2] == "inner") == (role == "inner"))]
        out = []
        while segs:
            ring = segs.pop(0)
            grew = True
            while ring[0] != ring[-1] and grew:
                grew = False
                for i, s in enumerate(segs):
                    if s[0] == ring[-1]:
                        ring += s[1:]
                    elif s[-1] == ring[-1]:
                        ring += s[::-1][1:]
                    elif s[-1] == ring[0]:
                        ring = s[:-1] + ring
                    elif s[0] == ring[0]:
                        ring = s[::-1][:-1] + ring
                    else:
                        continue
                    segs.pop(i)
                    grew = True
                    break
            if ring[0] == ring[-1] and len(ring) > 3:
                out.append(ring)
        return out


def r1(v):
    return round(v, 1)


def pl(p):
    return [[r1(q[0]), r1(q[1])] for q in p]


# Vanha linja-autoasema (Kauko Tiihonen 1968, purettiin 2018), Sammonkatu 14: Sammonkadun, Lönnrotinkadun ja
# Sotkamontien välinen LA-tontti (kortteli 17, kaavaselostus Sammonkaari 2020). Yksikerroksinen halli Sammonkadun
# varressa, julkisivu ja laiturit lounaaseen asfalttipihalle (ilmakuva 2018). Mitat lasketaan Sammonkadun vinosta
# osuudesta: s = matka Lönnrotinkadun risteyksestä kaakkoon kadun suuntaan, t = etäisyys kadun keskilinjasta
# lounaaseen. Halli s 30..94, t 11..24 (64 x 13 m, kaavan rakennusoikeus 1000 k-m2, I krs); piha t 8..76 ja
# ajoliittymä Lönnrotinkadulle t 32..44.
BUS_SAMMON = 22990638  # Sammonkatu, päättyy Lönnrotinkadun risteykseen
BUS_ID = -17  # oma tunniste (kortteli 17); pelissä kajaani.gd BUS_ID


def bus_station(d):
    w = d.way.get(str(BUS_SAMMON)) or d.way.get(BUS_SAMMON)
    if w is None:
        return None
    p = d.pts(w["nd"])
    j = p[-1]
    # Vinon osuuden suunta: janoja taaksepäin risteyksestä niin kauan kuin jana poikkeaa ensimmäisestä alle 15 astetta;
    # suunta on risteyksestä viimeiseen suoran osuuden pisteeseen.
    e0 = None
    end = j
    k = len(p) - 2
    while k >= 0:
        dx, dz = p[k][0] - p[k + 1][0], p[k][1] - p[k + 1][1]
        ln = math.hypot(dx, dz)
        if ln > 0.5:
            u = (dx / ln, dz / ln)
            if e0 is None:
                e0 = u
            elif e0[0] * u[0] + e0[1] * u[1] < math.cos(math.radians(15.0)):
                break
            end = p[k]
        k -= 1
    ln = math.hypot(end[0] - j[0], end[1] - j[1])
    e = ((end[0] - j[0]) / ln, (end[1] - j[1]) / ln)
    # Lounas on Sammonkadun oikea puoli kaakkoon kuljettaessa (x itään, z etelään).
    n = (-e[1], e[0])
    if n[0] > 0.0:
        n = (-n[0], -n[1])

    def at(s_, t_):
        return (j[0] + e[0] * s_ + n[0] * t_, j[1] + e[1] * s_ + n[1] * t_)
    hall = [at(30, 11), at(94, 11), at(94, 24), at(30, 24)]
    # Piha ja ajoliittymä Lönnrotinkadulle hallin luoteispään edestä (ilmakuvassa väistämisvelvollisuusmerkki).
    yard = [at(25, 8), at(125, 8), at(125, 76), at(40, 76), at(25, 62), at(25, 44), at(4, 44), at(4, 32), at(25, 32)]
    return {"hall": hall, "yard": yard}


def area(p):
    a = 0.0
    for i in range(len(p)):
        x0, z0 = p[i]
        x1, z1 = p[(i + 1) % len(p)]
        a += x0 * z1 - x1 * z0
    return a / 2.0


def centroid(p):
    return (sum(q[0] for q in p) / len(p), sum(q[1] for q in p) / len(p))


def inside(p, x, z):
    c = False
    j = len(p) - 1
    for i in range(len(p)):
        if (p[i][1] > z) != (p[j][1] > z) and x < (p[j][0] - p[i][0]) * (z - p[i][1]) / (p[j][1] - p[i][1]) + p[i][0]:
            c = not c
        j = i
    return c


def year(s):
    try:
        return int(str(s)[:4])
    except ValueError:
        return None


class Dem:
    """MML-lehtien mosaiikki numpy-taulukkona (tifffile), näytteistys paikallisesta kehyksestä."""

    def __init__(self, folder, sheets):
        import tifffile
        self.sheets = []
        for s in sheets:
            with tifffile.TiffFile(os.path.join(folder, s + ".tif")) as tf:
                pg = tf.pages[0]
                tie = pg.tags["ModelTiepointTag"].value
                arr = pg.asarray().astype(np.float32)
                self.sheets.append((tie[3], tie[4], arr))
                print("lehti %s E %d N %d %s" % (s, tie[3], tie[4], arr.shape))

    def at(self, e, n):
        for e0, n0, a in self.sheets:
            fi, fj = (e - e0 - 1.0) / 2.0, (n0 - 1.0 - n) / 2.0
            i, j = math.floor(fi), math.floor(fj)
            if 0 <= i < a.shape[1] - 1 and 0 <= j < a.shape[0] - 1:
                tx, ty = fi - i, fj - j
                v = (a[j, i] * (1 - tx) + a[j, i + 1] * tx) * (1 - ty) + (a[j + 1, i] * (1 - tx) + a[j + 1, i + 1] * tx) * ty
                if v > -100:
                    return float(v)
        return float("nan")

    def local(self, x, z):
        lat = LAT0 - z / M_PER_DEG
        lon = LON0 + x / (math.cos(LAT0 * math.pi / 180.0) * M_PER_DEG)
        e, n = tm35(lat, lon)
        return self.at(e, n)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--lehdet", required=True)
    ap.add_argument("--osm", required=True)
    ap.add_argument("--osm-lisa", nargs="*", default=[])
    ap.add_argument("--sheets", nargs="+", default=["Q5214D", "Q5214F", "Q5223C", "Q5223E"])
    a = ap.parse_args()

    d = Data()
    for p in [a.osm] + a.osm_lisa:
        d.read(p)
    print("solmuja %d, teitä %d, relaatioita %d" % (len(d.node), len(d.way), len(d.rel)))

    x0, z0 = local(BBOX[3], BBOX[0])
    x1, z1 = local(BBOX[1], BBOX[2])
    x0, z0 = math.ceil(x0 / CELL) * CELL, math.ceil(z0 / CELL) * CELL
    nx = int((x1 - x0) / CELL)
    nz = int((z1 - z0) / CELL)
    print("ruudukko %d x %d (%g m), x %.0f..%.0f, z %.0f..%.0f" % (nx, nz, CELL, x0, x0 + (nx - 1) * CELL, z0, z0 + (nz - 1) * CELL))

    # --- Maankäyttö rasterina (PIL, ruutu = näytepiste) ----------------------------------------------------
    img = Image.new("L", (nx, nz), CODES["yard"])
    dr = ImageDraw.Draw(img)

    def px(p):
        return [((q[0] - x0) / CELL, (q[1] - z0) / CELL) for q in p]

    def fill(p, code):
        if len(p) >= 3:
            dr.polygon(px(p), fill=code)

    def area_code(t):
        if t.get("natural") in ("wood", "scrub") or t.get("landuse") == "forest":
            return "forest"
        if t.get("landuse") in ("grass", "meadow", "cemetery", "flowerbed", "recreation_ground", "village_green") \
                or t.get("leisure") in ("park", "garden", "playground") or t.get("natural") in ("shrubbery", "grassland"):
            return "grass"
        if t.get("leisure") in ("pitch", "track", "stadium"):
            return "gravel"
        if t.get("landuse") in ("commercial", "retail", "industrial") or t.get("amenity") in ("parking", "marketplace") \
                or t.get("highway") == "pedestrian" or t.get("area:highway") or t.get("place") == "square":
            return "paved"
        if t.get("landuse") == "railway":
            return "rail"
        return None

    # Järjestys: laajat ensin, tarkemmat päälle (iso ala ensin).
    areas = []
    for w in d.way.values():
        t = w["tag"]
        if len(w["nd"]) > 3 and w["nd"][0] == w["nd"][-1]:
            c = area_code(t)
            if c:
                areas.append((abs(area(d.pts(w["nd"]))), c, d.pts(w["nd"])))
    for r in d.rel.values():
        if r["tag"].get("type") != "multipolygon":
            continue
        c = area_code(r["tag"])
        if c:
            for ring in r["rings_o"] if "rings_o" in r else d.rings(r, "outer"):
                areas.append((abs(area(d.pts(ring))), c, d.pts(ring)))
    for _, c, p in sorted(areas, key=lambda e: -e[0]):
        fill(p, CODES[c])
    bus = bus_station(d)
    if bus:
        fill(bus["yard"], CODES["paved"])

    # Vedet: ulkorenkaat vedeksi, sisärenkaat (saaret) takaisin maaksi.
    water_polys = []
    for w in d.way.values():
        t = w["tag"]
        if (t.get("natural") == "water" or t.get("waterway") == "riverbank") and w["nd"][0] == w["nd"][-1]:
            water_polys.append(("outer", d.pts(w["nd"]), t.get("name", "")))
    for r in d.rel.values():
        t = r["tag"]
        if t.get("type") == "multipolygon" and (t.get("natural") == "water" or t.get("water")):
            for role in ("outer", "inner"):
                for ring in d.rings(r, role):
                    p = d.pts(ring)
                    xs = [q[0] for q in p]
                    zs = [q[1] for q in p]
                    if max(xs) < x0 - 200 or min(xs) > x1 + 200 or max(zs) < z0 - 200 or min(zs) > z1 + 200:
                        continue
                    water_polys.append((role, p, t.get("name", "")))
    for role, p, _ in sorted(water_polys, key=lambda e: e[0] != "outer"):
        fill(p, CODES["water"] if role == "outer" else CODES["grass"])

    # Radat: ratapiha soraksi 5 m leveydeltä.
    for w in d.way.values():
        t = w["tag"]
        if t.get("railway") == "rail" and t.get("bridge") != "yes":
            dr.line(px(d.pts(w["nd"])), fill=CODES["rail"], width=max(1, int(round(5.0 / CELL))))

    codes = np.array(img, dtype=np.uint8)

    # --- Korkeudet -----------------------------------------------------------------------------------------
    dem = Dem(a.lehdet, a.sheets)
    h = np.zeros((nz, nx), dtype=np.float32)
    for j in range(nz):
        z = z0 + j * CELL
        for i in range(nx):
            h[j, i] = dem.local(x0 + i * CELL, z)
    bad = np.isnan(h)
    if bad.any():
        h[bad] = np.nanmean(h)
        print("korkeusmallin aukkoja %d" % int(bad.sum()))
    water = codes == CODES["water"]
    # Vedenpinta: mallin tasoitettu pinta vesiruuduissa (koskissa ja padoilla porras on oikea), mediaani 5 x 5
    # vesinaapureista; rannan maaruutuihin lähimmän vesiruudun pinta (pinta jatkuu hieman rannan alle).
    wl = np.full((nz, nx), -1000.0, dtype=np.float32)
    js, is_ = np.nonzero(water)
    for j, i in zip(js, is_):
        jj = slice(max(0, j - 2), j + 3)
        ii = slice(max(0, i - 2), i + 3)
        blk = h[jj, ii][water[jj, ii]]
        wl[j, i] = float(np.median(blk))
    for _ in range(2):
        nb = wl.copy()
        for dj, di in ((-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, 1), (-1, 1), (1, -1)):
            sh = np.roll(np.roll(wl, dj, 0), di, 1)
            nb = np.where((nb < -999) & (sh > -999), sh, nb)
        wl = nb
    ground = h.copy()
    ground[water] = wl[water] - WATER_DEPTH
    # Ranta: vesiruudun naapuri ei saa olla pinnan alla (muuten maa kuultaa veden läpi tai vesi tulvii kadulle).
    shore = (~water) & (wl > -999)
    ground[shore] = np.maximum(ground[shore], wl[shore] + 0.15)
    # Linja-autoaseman piha oli tasainen asfalttikenttä: korkeusmallissa (2020-luku) on uudisrakennuksen kaivanto.
    # Pihan ja hallin ruuduille taso, joka sovitetaan pienimmän neliösumman mukaan mallin pisteisiin (kuopat pois),
    # ja yhden ruudun reunus puoliksi tasoon.
    if bus:
        mimg = Image.new("L", (nx, nz), 0)
        mdr = ImageDraw.Draw(mimg)
        mdr.polygon(px(bus["yard"]), fill=255)
        mdr.polygon(px(bus["hall"]), fill=255)
        mask = np.array(mimg) > 0
        js, is_ = np.nonzero(mask)
        hv = h[js, is_]
        ok = hv > float(np.median(hv)) - 0.6
        A = np.stack([np.ones(int(ok.sum())), is_[ok] * CELL, js[ok] * CELL], axis=1)
        coef, *_ = np.linalg.lstsq(A, hv[ok], rcond=None)
        jj, ii = np.mgrid[0:nz, 0:nx]
        plane = (coef[0] + coef[1] * ii * CELL + coef[2] * jj * CELL).astype(np.float32)
        rim = np.zeros_like(mask)
        for dj, di in ((-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, 1), (-1, 1), (1, -1)):
            rim |= np.roll(np.roll(mask, dj, 0), di, 1)
        rim &= ~mask & ~water
        ground[rim] = (ground[rim] + plane[rim]) / 2.0
        ground[mask] = plane[mask]
        print("linja-autoaseman piha: %d ruutua tasoon %.2f..%.2f m" % (int(mask.sum()), float(plane[mask].min()), float(plane[mask].max())))

    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(OUT, "maasto.bin"), "wb") as fh:
        fh.write(b"KAJ1")
        fh.write(struct.pack("<IIfff", nx, nz, x0, z0, CELL))
        fh.write(ground.astype("<f4").tobytes())
        fh.write(wl.astype("<f4").tobytes())
        fh.write(codes.tobytes())

    # --- Kohteet --------------------------------------------------------------------------------------------
    def in_box(p, m=0.0):
        return any(x0 - m <= q[0] <= x1 + m and z0 - m <= q[1] <= z1 + m for q in p)

    roads, rails, buildings, platforms, parkings, squares, barriers, dropped = [], [], [], [], [], [], [], []
    for w in d.way.values():
        t = w["tag"]
        p = d.pts(w["nd"])
        if len(p) < 2 or not in_box(p, 50):
            continue
        hw = t.get("highway")
        if hw in ROAD_W and ROAD_W[hw] > 0 and t.get("area") != "yes" and t.get("tunnel") not in ("yes", "building_passage"):
            w_m = ROAD_W[hw]
            try:
                w_m = float(t.get("width", w_m))
            except ValueError:
                pass
            roads.append({"id": int(w["id"]), "type": hw, "name": t.get("name", ""), "w": w_m,
                          "bridge": 1 if t.get("bridge") in ("yes", "viaduct") else 0, "layer": int(t.get("layer", 0) or 0)
                          if str(t.get("layer", "0")).lstrip("-").isdigit() else 0,
                          "foot": 1 if hw in ("footway", "cycleway", "path", "steps", "pedestrian", "track", "bridleway") else 0,
                          "pts": pl(p)})
        elif hw == "pedestrian" and t.get("area") == "yes" or t.get("place") == "square" or t.get("amenity") == "marketplace":
            squares.append({"id": int(w["id"]), "name": t.get("name", ""), "market": 1 if t.get("amenity") == "marketplace" else 0,
                            "pts": pl(p)})
        if t.get("railway") == "rail":
            rails.append({"id": int(w["id"]), "service": t.get("service", ""), "bridge": 1 if t.get("bridge") == "yes" else 0,
                          "name": t.get("name", ""), "pts": pl(p)})
        if t.get("railway") == "platform" or (t.get("public_transport") == "platform" and t.get("train") == "yes"):
            platforms.append({"id": int(w["id"]), "ref": t.get("ref", ""), "closed": 1 if w["nd"][0] == w["nd"][-1] else 0, "pts": pl(p)})
        if t.get("amenity") == "parking" and w["nd"][0] == w["nd"][-1] and t.get("parking") != "underground":
            parkings.append({"id": int(w["id"]), "pts": pl(p)})
        if t.get("barrier") in ("fence", "wall", "hedge", "retaining_wall"):
            barriers.append({"type": t["barrier"], "pts": pl(p)})
        if "building" in t and w["nd"][0] == w["nd"][-1] and len(p) >= 4:
            if t["building"] in ("roof", "canopy") and t.get("name") is None:
                kind = "roof"
            else:
                kind = t["building"]
            y = year(t.get("start_date", ""))
            reason = DROP_BUILDINGS.get(int(w["id"]))
            if reason is None and y is not None and y > 1999:
                reason = "start_date %d" % y
            name = t.get("name", "")
            if reason is None and any(s in name for s in DROP_NAMES):
                reason = "nimi " + name
            if reason:
                dropped.append([int(w["id"]), name, reason])
                continue
            lv = t.get("building:levels")
            try:
                lv = float(lv) if lv else 0
            except ValueError:
                lv = 0
            ht = 0.0
            try:
                ht = float(t.get("height", "0").replace("m", ""))
            except ValueError:
                pass
            buildings.append({"id": int(w["id"]), "type": kind, "name": name, "levels": lv, "height": ht,
                              "roof": t.get("roof:shape", ""), "amenity": t.get("amenity", ""), "shop": t.get("shop", ""),
                              "addr": (t.get("addr:street", "") + " " + t.get("addr:housenumber", "")).strip(),
                              "pts": pl(p[:-1])})
    if bus:
        buildings.append({"id": BUS_ID, "type": "bus_station", "name": "Linja-autoasema", "levels": 1, "height": 0.0,
                          "roof": "flat", "amenity": "bus_station", "shop": "", "addr": "Sammonkatu 14", "pts": pl(bus["hall"])})
        parkings.append({"id": BUS_ID, "bus": 1, "pts": pl(bus["yard"] + bus["yard"][:1])})
    # Puut ja nimetyt pisteet (nimiä ei näytetä peliin sellaisenaan: nykyiset liikkeet eivät ole 90-luvulta).
    trees, pois = [], []
    for nid, t in d.node_tag.items():
        q = d.node.get(nid)
        if q is None or not (x0 <= q[0] <= x1 and z0 <= q[1] <= z1):
            continue
        if t.get("natural") == "tree":
            trees.append([r1(q[0]), r1(q[1])])
        elif t.get("name") and (t.get("tourism") or t.get("historic") or t.get("amenity") in ("place_of_worship", "townhall", "theatre")):
            pois.append({"name": t["name"], "kind": t.get("tourism") or t.get("historic") or t.get("amenity"), "p": [r1(q[0]), r1(q[1])]})
    # Rakennusten ulkopuoliset nimetyt rakennukset (rauniot: Kajaanin linna on building=ruins).
    station = next((b for b in buildings if b["type"] == "train_station"), None)
    out = {
        "source": "OpenStreetMap (ODbL) ja MML korkeusmalli 2 m (CC BY 4.0, lehdet %s). Origo Kajaanin rautatieasema "
                  "%.7f N %.7f E; x itaan, z etelaan, metreja. Tehty: tools/kartta/kajaani.py." % (" ".join(a.sheets), LAT0, LON0),
        "origin": [LAT0, LON0], "grid": [x0, z0, CELL, nx, nz],
        "station_id": station["id"] if station else 0,
        "roads": roads, "rails": rails, "buildings": buildings, "platforms": platforms, "parkings": parkings,
        "squares": squares, "barriers": barriers, "trees": trees, "pois": pois, "dropped": dropped,
    }
    with open(os.path.join(OUT, "kartta.json"), "w", encoding="utf-8", newline="") as fh:
        json.dump(out, fh, ensure_ascii=False, separators=(",", ":"))
    # Kartan kuva (tutka ja paperikartta, scripts/minimap.gd ja paper_map.gd): 1 px = 1 m ruudukon alueelta.
    pal = np.array([[120, 160, 96], [160, 200, 120], [214, 206, 178], [186, 182, 172], [110, 160, 210], [160, 150, 140],
                    [210, 186, 140]], np.uint8)
    W, H = int((nx - 1) * CELL), int((nz - 1) * CELL)
    base = Image.fromarray(pal[codes]).resize((W, H), Image.NEAREST)
    md = ImageDraw.Draw(base)

    def mp(p):
        return [(q[0] - x0, q[1] - z0) for q in p]
    for r in sorted(roads, key=lambda e: e["w"]):
        col = (255, 250, 236) if not r["foot"] else (232, 222, 200)
        if not r["foot"]:
            md.line(mp(r["pts"]), fill=(120, 110, 96), width=max(1, int(round(r["w"]))) + 2)
        md.line(mp(r["pts"]), fill=col, width=max(1, int(round(r["w"]))))
    for b in buildings:
        md.polygon(mp(b["pts"]), fill=(176, 104, 88), outline=(110, 60, 50))
    for r in rails:
        md.line(mp(r["pts"]), fill=(50, 44, 40), width=3)
    for p in platforms:
        md.line(mp(p["pts"]), fill=(120, 120, 120), width=4)
    base.save(os.path.join(OUT, "kartta.png"))

    cnt = {k: len(v) for k, v in out.items() if isinstance(v, list)}
    print("kohteet", cnt)
    print("vesiruutuja %d, vedenpinta %.2f..%.2f" % (int(water.sum()), float(wl[water].min()), float(wl[water].max())))
    print("kirjoitettu", OUT)


if __name__ == "__main__":
    main()
