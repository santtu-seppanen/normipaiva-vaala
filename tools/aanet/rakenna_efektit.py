#!/usr/bin/env python3
"""Rakentaa pelin efektit (assets/sounds) kuuntelusivulla hyväksytyistä äänitteistä.

Lähteet, lisenssit ja hyväksytyt kohdat ovat tiedostossa ehdokkaat.json (kohta/ehdokkaan numero). Skripti leikkaa, tekee
saumattomat silmukat, tasaa moottorien kierrokset, erottelee askeleet ja iskut yksittäisiksi, sovittaa tasot ja kirjoittaa
OGG Vorbis -tiedostot (48 kHz) sekä lisenssitaulukon assets/sounds/LICENSE_efektit.md.

Käyttö: python3 tools/aanet/rakenna_efektit.py [--lahteet KANSIO] [nimi ...]
Lähteet ladataan kansioon (oletus ~/.cache/normipaiva-aanet, n. 2 Gt). Wikimedia Commonsin tiedostot haetaan sinne käsin:
Wikimedia estää automaattisen latauksen; nimi on LAHDE_SHA1:n mukainen ja sisältö tarkistetaan. Vaatii: numpy, ffmpeg."""
import argparse
import hashlib
import json
import os
import sys
import urllib.request
from concurrent.futures import ProcessPoolExecutor

import numpy as np

TASSA = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, TASSA)
import aanityokalut as T  # noqa: E402

ULOS = os.path.normpath(os.path.join(TASSA, "../../assets/sounds"))
EHD = {(k["id"], e["n"]): e for k in json.load(open(os.path.join(TASSA, "ehdokkaat.json"), encoding="utf-8")) for e in k["ehdokkaat"]}
# Commonsin tiedostojen SHA-1 (Commonsin rajapinnasta), tiedostonimi kansiossa <SHA-1>.ogg.
LAHDE_SHA1 = json.load(open(os.path.join(TASSA, "commons_sha1.json"), encoding="utf-8"))

# Tasot (LUFS): silmukat integroitu, kertaäänet suurin hetkellinen. Pelin kutsut säätävät lopullisen voimakkuuden.
MOOTTORI, TAUSTA, ISKU, ASKEL = -18.0, -23.0, -18.0, -22.0


def moottori(nimi, kohta, osat, hidas=1.0, **o):
    """Kierrossilmukka. hidas = äänitteen kierrokset / peruskierrokset (moottori.gd): saman ajoneuvon kerrokset soivat
    samalla sävelkorkeuden kertoimella."""
    return dict(nimi=nimi, laji="silmukka", kohta=kohta, osat=osat, hidas=hidas, taso=MOOTTORI, **o)


def tausta(nimi, kohta, osat=None, risti=3.0, **o):
    return dict(dict(nimi=nimi, laji="silmukka", kohta=kohta, osat=osat, risti=risti, haku=0.0, taso=TAUSTA), **o)


def kerta(nimi, kohta, osat=None, **o):
    return dict(dict(nimi=nimi, laji="kerta", kohta=kohta, osat=osat, taso=ISKU), **o)


def iskut(nimi, kohta, osat=None, maara=8, **o):
    return dict(dict(nimi=nimi, laji="iskut", kohta=kohta, osat=osat, maara=maara, taso=ISKU), **o)


def askel(nimi, kohta, maara=8, **o):
    return iskut(nimi, kohta, maara=maara, taso=ASKEL, **o)


L, M, J = "auto-ajo/c1", "mopo/c1", "juna/c1"
LISTA = [
    # --- Moottorit -------------------------------------------------------------------------------------------------
    kerta("auto_kaynnistys", L, [(4.05, 7.6)], hp=35, loppu=0.9),
    moottori("auto_tyhja", L, [(6.9, 8.4), (9.85, 11.65), (12.15, 13.9)], hp=35),               # 1500 r/min
    moottori("auto_ajo", L, [(30.6, 37.2)], 2900 / 1500, hp=35),
    moottori("auto_veto", L, [(253.2, 257.3)], 3930 / 1500, hp=35, voim=True,
             opas=[(253.2, 112), (255, 127), (257, 142), (257.5, 146)]),
    moottori("mopo_tyhja", "mopo/2", [(4.6, 14.2)]),                                             # 1300 r/min
    moottori("mopo_ajo", M, [(9.12, 10.25), (11.17, 11.95), (12.5, 13.6), (14.05, 14.58)], 3300 / 1300, hp=50, voim=True, kohde=165,
             opas=[(9.1, 166), (9.6, 158), (10.25, 164), (11.15, 141), (11.95, 176), (12.45, 126), (13.6, 204), (14.02, 158), (14.6, 187)]),
    moottori("mopo_veto", "mopo/3", [(25.0, 27.8)], 5500 / 1300, voim=True,
             opas=[(25, 178), (25.35, 190), (25.9, 178), (26.5, 164), (27, 185), (27.4, 200), (27.8, 192)]),
    moottori("bussi_tyhja", "bussi/1", [(3, 15)]),
    moottori("traktori", "traktori/2", [(77.1, 91)], hp=30, voim=True,
             opas=[(77.1, 90), (78, 90), (78.6, 95), (79, 110), (79.4, 126), (80, 130), (81.3, 128), (81.55, 108), (82, 107), (82.6, 103),
                   (83, 112), (84, 116), (84.9, 110), (85.4, 78), (86, 103), (87, 112), (88, 108), (88.6, 115), (89.5, 115), (90, 100),
                   (90.8, 95), (91.5, 108)]),
    moottori("puimuri", "puimuri/3", [(6.6, 18)], hp=30, voim=True,
             opas=[(6.6, 84), (7, 90), (8, 96), (9.5, 96), (10, 86), (12, 85), (18, 87)]),
    moottori("paalain", "paalain/1", [(66.6, 80)], hp=30),
    kerta("muskelivene_kaynnistys", "muskelivene/1", [(4.9, 9.2)], loppu=0.8),
    moottori("muskelivene_tyhja", "muskelivene/1", [(14.8, 18.5)]),                              # 1200 r/min
    moottori("muskelivene_ajo", "muskelivene/3", [(15.0, 26.9)], 3100 / 1200, opas=[(15, 101), (17, 104), (20, 107), (27, 110)]),
    moottori("perämoottori", "peramoottori/2", [(80, 94)], voim=True, tiedosto="peramoottori"),
    moottori("juna", "juna/3", [(17, 24)], voim=True),
    moottori("juna_sisalla", J, [(136, 151)], hp=30),
    moottori("leikkuri", "leikkuri/1", [(10, 22)]),
    moottori("leikkuri_kuorma", "leikkuri/2", [(34, 48)]),
    moottori("pumppu", "pumppu/1", [(9, 21)]),
    moottori("jaakone", "jaakone/1", [(60, 73)]),
    moottori("projektori", "projektori/1", [(10, 24)]),
    # --- Askeleet --------------------------------------------------------------------------------------------------
    askel("askel_sora", "askel-sora/1", 5),
    askel("askel_sora", "askel-sora/3", 5, hp=60, alku=5),
    askel("askel_laatta", "askel-laatta/1"),
    askel("askel_laituri", "askel-laituri/1"),
    askel("askel_metsa", "askel-metsa/2"),
    askel("askel_nurmi", "askel-nurmi/1"),
    askel("askel_puu", "askel-puulattia/1"),
    askel("askel_vesi", "askel-vesi/1"),
    # --- Taustat ---------------------------------------------------------------------------------------------------
    tausta("tausta_kesailta_1", "tausta-kesailta/1"),
    tausta("tausta_kesailta_2", "tausta-kesailta/2"),
    tausta("tausta_metsa", "tausta-metsa/2"),
    tausta("tausta_ranta_1", "tausta-ranta/1"),
    tausta("tausta_ranta_2", "tausta-ranta/2"),
    tausta("tausta_ranta_vene", "tausta-ranta/3", risti=1.2),
    tausta("tausta_koski", "tausta-koski/2"),
    tausta("tausta_yo_1", "tausta-yo/1"),
    tausta("tausta_yo_2", "tausta-yo/2"),
    tausta("tausta_kyla", "tausta-kyla/1"),
    tausta("tausta_kaupunki", "tausta-kaupunki/1"),
    tausta("tausta_sade", "tausta-sade/3"),
    kerta("ukkonen", "tausta-ukkonen/1", loppu=4.0, alkuun=1.0, taso=-20.0),
    tausta("tausta_kauppa", "tausta-kauppa/2"),
    tausta("tausta_baari", "tausta-baari/2"),
    tausta("tausta_kirjasto", "tausta-kirjasto/2"),
    tausta("jaakaappi", "tausta-jaakaappi/1", risti=1.5),
    tausta("puuhella", "tausta-puuhella/1", risti=1.0, raja=12.0),
    tausta("nuotio", "nuotio/2", risti=1.0),
    tausta("ampiaiset", "ampiaiset/1", risti=0.8, taso=-20.0),
    tausta("hana_vesi", "hana/2", risti=0.6, taso=-21.0),
    tausta("suihku_hankaus", "hankaus/1", risti=0.1, haku=0.06, taso=-23.0),  # saippuoivat kädet, vedotus ~2 kertaa sekunnissa
    tausta("hevonen", "hevonen/1", risti=0.6, taso=-20.0),
    # --- Kertaäänet ------------------------------------------------------------------------------------------------
    kerta("tolkki", "tolkki/1"),
    kerta("korkki", "korkki/2"),
    kerta("kaato", "kaato/1"),
    kerta("kilahdus", "kilahdus/2"),
    kerta("tulitikku", "tulitikku/1"),
    kerta("loyly", "loyly/c1", [(0, 9)], hp=80, loppu=3.0),
    kerta("spray", "spray/1"),
    iskut("paperi", "paperi/1", maara=6, vali=0.35, pisin=0.9),
    kerta("paperi_taitto", "paperi/2"),
    kerta("juna_torvi", "junanpilli/1", loppu=0.8),
    kerta("juna_torvi", "junanpilli/2", loppu=1.0, alku=1),
    kerta("torvi", "torvi/1"),
    kerta("torvi_ohi", "torvi/2", loppu=1.0),
    kerta("karhu", "karhu/1", loppu=0.8),
    kerta("hirvi", "hirvi/1", [(56.6, 59.5), (60.4, 63.4)], loppu=0.3),
    kerta("ampiainen", "ampiaiset/2", loppu=0.4),
    kerta("koputus", "koputus/1"),
    kerta("autonovi", "autonovi/2", [(1.9, 3.1)], loppu=0.4),
    kerta("auto_lahto", "autonovi/2", loppu=1.5),
    kerta("molskahdus", "molskahdus/1", loppu=0.6),
    kerta("roiske", "molskahdus/2", loppu=0.8),
    kerta("narina", "narina/1", loppu=0.5),
    kerta("hana", "hana/1"),
    iskut("vasara", "vasara/2", maara=4),
    kerta("kivi", "kivi/1", [(4.53, 5.33)], loppu=0.12),
    iskut("vasara_metalli", "vasara/1", maara=6),
    kerta("halko", "halko/1"),
    kerta("kela", "kela/1"),
    iskut("airo", "airot/1", maara=6, vali=0.9, pisin=1.8),
    iskut("airo_kova", "airot/2", maara=5, vali=0.9, pisin=1.6),
    kerta("aplodit", "aplodit/1", loppu=1.2),
    kerta("aplodit_sali", "aplodit/2", loppu=2.0),
    kerta("yleiso", "yleiso/1", loppu=2.5),
    iskut("pingis", "pingis/1", maara=8, vali=0.18, pisin=0.3),
    iskut("kirjoituskone", "kirjoituskone/1", maara=8, vali=0.09, pisin=0.22),
    kerta("puhelin", "puhelin/1", loppu=0.4),
    kerta("oksa", "oksa/1"),
    iskut("isku", "isku/1", maara=4, vali=0.4, pisin=0.7),
    # --- Eläimet ja ase --------------------------------------------------------------------------------------------
    kerta("lintu_kuikka", "kuikka/1", [(39.0, 46.8)], loppu=0.8),
    kerta("kaakkuri", "kuikka/c1", [(4.8, 6.75), (62.5, 65.0), (65.7, 68.2)], hp=200, loppu=0.25),
    kerta("lintu_lokki", "lokki/2", loppu=0.4),
    kerta("lokit", "lokki/1", loppu=1.0),
    kerta("lintu_tiira", "tiira/2", [(153.05, 157.6), (160.5, 165.2)], loppu=0.6),
    kerta("lintu_saaksi", "saaksi/c1", [(7.3, 10.45), (17.6, 21.45), (23.55, 25.65)], hp=600, loppu=0.2),
    kerta("korppi", "korppi/1", loppu=0.3),
    kerta("korppi", "korppi/2", [(16, 20.5), (20.5, 25)], loppu=0.4, alku=1),
    kerta("kaki", "kaki/1", [(84.6, 90.85)], loppu=0.4),
    kerta("sorsa", "sorsa/1", loppu=0.8),
    kerta("haulikko", "haulikko/1", loppu=1.2, taso=-15.0),
    kerta("haulikko_lataus", "haulikko/3"),
]


def lahde(kohta, kansio):
    s, n = kohta.split("/")
    e = EHD[(s, n)]
    if e["url"] in LAHDE_SHA1:
        sha = LAHDE_SHA1[e["url"]]
        p = os.path.join(kansio, sha + ".ogg")
        if not os.path.exists(p):
            sys.exit("Hae käsin %s ja talleta nimellä %s" % (e["url"], p))
        assert hashlib.sha1(open(p, "rb").read()).hexdigest() == sha, "väärä tiedosto: " + p
        return p, e
    p = os.path.join(kansio, hashlib.sha1(e["url"].encode()).hexdigest()[:16] + os.path.splitext(e["url"])[1])
    if not os.path.exists(p):
        r = urllib.request.Request(e["url"], headers={"User-Agent": "audio-research-client/1.0"})
        with urllib.request.urlopen(r, timeout=120) as v, open(p + ".osa", "wb") as u:
            while True:
                b = v.read(1 << 20)
                if not b:
                    break
                u.write(b)
        os.replace(p + ".osa", p)
    return p, e


def tee(a):
    o, f, e = a
    osat = [tuple(s) for s in (o["osat"] or e["leikkaukset_s"])]
    P = [T.pura(f, s, t, o.get("hp", e.get("ylipaasto_hz", 0))) for s, t in osat]
    nimi, tulos, info = o.get("tiedosto", o["nimi"]), [], ""
    if o["laji"] == "silmukka":
        if "opas" in o:
            P = [T.tasaa(x, [(q - s[0], h) for q, h in o["opas"]], o.get("kohde"))[0] for x, s in zip(P, osat)]
        x = T.liita(P)
        if o.get("voim"):
            x = T.tasaa_voimakkuus(x)
        r = min(o.get("risti", 0.5), len(x) / T.SR * 0.15)
        x, k = T.silmukka(x, r, o.get("haku", 0.06))
        x, lim = T.sovita(T.hidasta(x, o["hidas"]) if o.get("hidas", 1.0) != 1.0 else x, o["taso"], True, o.get("raja", 8.0))
        info = "sauma r=%.2f" % k
        tulos.append((nimi, x, lim))
    else:
        if o["laji"] == "iskut":
            kw = {k: o[k] for k in ("vali", "pisin", "kynnys") if k in o}
            # Tyhjä väli osien välissä, jottei osan raja näytä iskulta.
            x = np.vstack([np.vstack([T.hiipu(p, 0.002, 0.02), np.zeros((T.SR // 5, p.shape[1]))]) for p in P])
            P, vaiheet = T.erottele(x, maara=o["maara"], **kw)
            info = "kohdat " + " ".join("%.2f-%.2f" % v for v in vaiheet)
        else:
            P = P if "alkuun" in o else [T.alku(x) for x in P]
            P = [T.hiipu(x, o.get("alkuun", 0.004), o.get("loppu", min(0.12, len(x) / T.SR * 0.15))) for x in P]
        i0 = o.get("alku", 0)
        yksin = len(P) == 1 and not i0 and sum(q["nimi"] == o["nimi"] for q in LISTA) == 1
        for i, x in enumerate(P):
            x, lim = T.sovita(x, o["taso"], len(x) / T.SR > 7)
            tulos.append((nimi if yksin else "%s_%d" % (nimi, i + i0), x, lim))
    rivit = []
    for n, x, lim in tulos:
        p = os.path.join(ULOS, n + ".ogg")
        T.kirjoita(x, p, 7 if len(x) / T.SR > 7 else 8)
        i, m, tp = T.taso(x)
        rivit.append("%-24s %6.2f s %d k  I %6.1f  M %6.1f  TP %5.1f%s  %4d kt  %s" % (n, len(x) / T.SR, x.shape[1], i, m, tp,
                     "  raj %.1f" % lim if lim else "", os.path.getsize(p) // 1024, info))
        info = ""
    return o, [t[0] for t in tulos], rivit


def lisenssit(tiedostot):
    muut = {"CC BY-SA 3.0": "https://creativecommons.org/licenses/by-sa/3.0/", "CC BY-SA 4.0": "https://creativecommons.org/licenses/by-sa/4.0/",
            "CC BY 3.0": "https://creativecommons.org/licenses/by/3.0/"}
    r = ["# Efektien lähteet ja lisenssit", "",
         "Tämän taulukon kirjoittaa `tools/aanet/rakenna_efektit.py`; älä muokkaa käsin. Kaikkia äänitteitä on muokattu: leikattu,",
         "ylipäästetty, tasattu, häivytetty tai tehty silmukaksi. CC BY-SA -lähteistä tehdyt tiedostot ovat samalla lisenssillä.", ""]
    for lis, url in muut.items():
        r.append("- %s: %s" % (lis, url))
    r += ["", "| Tiedosto | Äänite ja tekijä | Lisenssi |", "|---|---|---|"]
    for o, nimet in tiedostot:
        e = EHD[tuple(o["kohta"].split("/"))]
        n = nimet[0] + (".ogg" if len(nimet) == 1 else "–%s.ogg" % nimet[-1].rsplit("_", 1)[1])
        lis = "**%s**" % e["lisenssi"] if e["lisenssi"] in muut else e["lisenssi"]
        r.append("| %s | [%s](%s), %s | %s |" % (n, e["nimi"], e["url"].replace("(", "%28").replace(")", "%29"), e["tekija"], lis))
    open(os.path.join(ULOS, "LICENSE_efektit.md"), "w", encoding="utf-8").write("\n".join(r) + "\n")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--lahteet", default=os.path.expanduser("~/.cache/normipaiva-aanet"))
    ap.add_argument("nimet", nargs="*")
    A = ap.parse_args()
    os.makedirs(A.lahteet, exist_ok=True)
    TYO = [(o, *lahde(o["kohta"], A.lahteet)) for o in LISTA if not A.nimet or o["nimi"] in A.nimet]
    valmiit = []
    with ProcessPoolExecutor(min(4, os.cpu_count() or 1)) as ex:
        for o, nimet, rivit in ex.map(tee, TYO):
            valmiit.append((o, nimet))
            print("\n".join(rivit), flush=True)
    if not A.nimet:
        lisenssit(valmiit)
