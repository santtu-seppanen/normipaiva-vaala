"""Sotatrailerin alku: piirretty kartta Utajärven ja Säräisniemen (Vaalan) rajariidoista ja Vaalan maakuntavaihdoksesta.

Tiedot rajakartta.json (kuntarajat, Oulujärvi ja Oulujoki: © OpenStreetMapin tekijät, ODbL; Niskan alue 1954: Jussi Kärnä,
*Kainuun kuopus, Oulun ottopoika*, Oulun yliopisto 2023, kuva 2). Vuodet ja luvut samasta tutkielmasta, s. 9–12. Vain
utajärvisten lepyttely on keksitty. Ajat (VAIHEET) ovat sekunteja kartan alusta, ja lennokki.py lukee ne tekstityksiin ja ääniin.

Ajo: python3 tools/traileri/rajakartta.py <ulos.avi> [sekunti kuva.png]
"""
import json
import math
import os
import random
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor

from PIL import Image, ImageDraw, ImageFilter, ImageFont

W, H, FPS, SS = 1920, 1080, 30, 2
IMPACT = "/System/Library/Fonts/Supplemental/Impact.ttf"
KONE = "/System/Library/Fonts/Supplemental/AmericanTypewriter.ttc"
KESTO = 29.0


def _tyyli(i):
    try:
        return ImageFont.truetype(KONE, 20, index=i).getname()[1].lower()
    except OSError:
        return ""


LIHAVA = next((i for i in range(8) if "bold" == _tyyli(i)), 0)
# (alku, leima, tekstitys)
VAIHEET = [(0.0, "1920-LUKU", "1920-luku: Niskaa tarjotaan Säräisniemelle. Säräisniemi ei huoli."),
           (4.8, "1946", "1946: Niskassa on voimaloita ja rautatie. Nyt Säräisniemelle kelpaa."),
           (9.6, "1951", "Utajärvi vastustaa: yhdistetään sitten vaikka koko kunnat!"),
           (14.2, "1954", "1954: Niska siirretään silti. Utajärvi menettää joka kolmannen asukkaansa."),
           (19.4, "MAAKUNNAT", "Riita jatkuu: Vaala päätyy Kainuuseen, Utajärvi Pohjois-Pohjanmaalle."),
           (23.6, "SUUNNITELMA", "Vaala suunnittelee: vaihdetaan Kainuusta Pohjois-Pohjanmaahan."),
           (26.6, "", "Ehkä utajärviset sitten leppyvät.")]
D = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "rajakartta.json"), encoding="utf-8"))
PAPERI, MUSTE, VESI = (233, 217, 180), (62, 44, 30), (128, 164, 176)
UTA, SAR, KAI, POH = (201, 84, 62), (70, 112, 160), (96, 140, 84), (214, 160, 66)


def pehmea(a, b, t):
    u = min(1.0, max(0.0, (t - a) / (b - a)))
    return u * u * (3 - 2 * u)


def seos(a, b, u):
    return tuple(round(x + (y - x) * u) for x, y in zip(a, b))


def paperi():
    """Vanha paperi: laikut, reunojen tummuminen ja taitokset (sama joka ruudussa)."""
    r = random.Random(1954)
    k = Image.new("RGB", (W // 8, H // 8), PAPERI)
    d = ImageDraw.Draw(k)
    for _ in range(170):
        x, y, s = r.random() * k.width, r.random() * k.height, r.uniform(4, 24)
        d.ellipse((x - s, y - s, x + s, y + s), fill=seos(PAPERI, (206, 182, 136), r.random() * .5))
    k = k.filter(ImageFilter.GaussianBlur(6)).resize((W, H), Image.BICUBIC)
    d = ImageDraw.Draw(k)
    for x in (W // 3, 2 * W // 3):
        d.line((x, 0, x, H), fill=(205, 186, 146), width=3)
        d.line((x + 3, 0, x + 3, H), fill=(242, 230, 200), width=2)
    return k


def ruutu(t):
    # Kamera: yleiskuva, lähelle Niskaa, taas kauemmas maakuntiin. (keskikohta km, pikseliä kilometrillä)
    z1, z2 = pehmea(4.4, 6.6, t), pehmea(19.0, 21.0, t)
    kx = -12 + (-14 + 12) * z1 + (6 + 14) * z2
    ky = 6 + (6 - 6) * z1 + (2 - 6) * z2
    s = (13.0 + 5.0 * z1 - 8.0 * z2) * (1 + .003 * t)

    def P(q, m=SS):
        return ((W / 2 + (q[0] - kx) * s) * m, (H / 2 - (q[1] - ky) * s) * m)

    ker = Image.new("RGBA", (W * SS, H * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(ker)

    def alue(r, vari, a):
        if a > 0:
            d.polygon([P(q) for q in r], fill=vari + (round(a),))

    def raja(r, vari, lev, katko=0.0, vaihe=0.0):
        p = [P(q) for q in r]
        if not katko:
            d.line(p + [p[0], p[1]], fill=vari, width=round(lev * SS), joint="curve")
            return
        jaa, piirra = katko * SS - (vaihe * SS) % (2 * katko * SS), True
        while jaa <= 0:
            jaa, piirra = jaa + katko * SS, not piirra
        for a, b in zip(p, p[1:] + p[:1]):
            m = math.dist(a, b)
            u = 0.0
            while u < m:
                e = min(m, u + jaa)
                if piirra:
                    d.line((a[0] + (b[0] - a[0]) * u / m, a[1] + (b[1] - a[1]) * u / m,
                            a[0] + (b[0] - a[0]) * e / m, a[1] + (b[1] - a[1]) * e / m), fill=vari, width=round(lev * SS))
                jaa -= e - u
                u = e
                if jaa <= 1e-6:
                    jaa, piirra = katko * SS, not piirra

    siirto = pehmea(14.5, 15.2, t)
    maak = pehmea(19.6, 20.8, t)
    aie = pehmea(23.8, 24.6, t)
    yhd = pehmea(9.9, 10.6, t) * (1 - pehmea(13.6, 14.2, t))
    if maak < 1:
        lila = (150, 96, 120)
        a = 150 * (1 - maak)
        alue(D["utajarvi"], seos(UTA, lila, yhd), a)
        alue(D["saraisniemi"], seos(SAR, lila, yhd), a)
        alue(D["niska"], seos(seos(UTA, lila, yhd), SAR, siirto), a)
    if maak > 0:
        alue(D["pp"], POH, 135 * maak)
        alue(D["kainuu"], KAI, 150 * maak)
        # Vaala: Kainuun vihreä, joka vilkkuu suunnitelman aikana kohti Pohjois-Pohjanmaan keltaista.
        v = aie * (.5 - .5 * math.cos((t - 23.8) * 3.4))
        alue(D["vaala"], seos(KAI, POH, v), 165 * maak)
    alue(D["jarvi"], VESI, 255)
    for r in D["saaret"]:
        d.polygon([P(q) for q in r], fill=seos(PAPERI, SAR if maak < .5 else KAI, .45) + (255,))
    d.line([P(q) for q in D["joki"]], fill=VESI + (255,), width=round(max(5, s * .5) * SS), joint="curve")
    r1 = MUSTE + (round(230 * (1 - maak * .6)),)
    raja(D["utajarvi"], r1, 3)
    raja(D["vaala"], MUSTE + (255,), 3 + maak)
    if maak > 0:
        raja(D["kainuu"], MUSTE + (round(255 * maak),), 6)
    # Niskan raja: katkoviiva liikkuu, kun siitä kiistellään, ja välähtää siirrossa.
    if maak < 1:
        sykki = .5 + .5 * math.sin(t * 6)
        kiista = pehmea(.8, 1.4, t) * (1 - pehmea(18.6, 19.4, t))
        raja(D["niska"], seos((178, 20, 20), (255, 214, 60), sykki * (1 if 4.8 < t < 14.2 else .3)) + (round(255 * kiista),), 7, 15, t * 26)
    va = math.exp(-max(0, t - 14.5) * 3) if t >= 14.5 else 0
    if va > .02:
        alue(D["niska"], (255, 246, 210), 235 * va)
    kuva = PAP.copy()
    ker = ker.resize((W, H), Image.BOX)
    kuva.paste(ker, (0, 0), ker)
    d = ImageDraw.Draw(kuva, "RGBA")

    def nimi(q, teksti, koko, a=1.0, vari=MUSTE, f=KONE, dy=0):
        if a <= .01:
            return
        x, y = P(q, 1)
        fo = ImageFont.truetype(f, koko, index=LIHAVA if f == KONE else 0)
        n = round(255 * a)
        d.text((x, y + dy), teksti, font=fo, fill=vari + (n,), anchor="mm", align="center", stroke_width=3, stroke_fill=PAPERI + (round(n * .55),))

    def piste(q, teksti, a=1.0):
        if a <= .01:
            return
        x, y = P(q, 1)
        d.ellipse((x - 7, y - 7, x + 7, y + 7), fill=MUSTE + (round(255 * a),), outline=PAPERI + (round(255 * a),), width=2)
        d.text((x + 14, y), teksti, font=ImageFont.truetype(KONE, 26, index=LIHAVA), fill=MUSTE + (round(255 * a),), anchor="lm", stroke_width=3,
               stroke_fill=PAPERI + (round(190 * a),))

    lahi = 1 - maak
    nimi((-21, 20.5), "UTAJÄRVI", 62, lahi)
    ennen = 1 - pehmea(15.4, 15.9, t)
    nimi((-20, -12), "SÄRÄISNIEMI", 50, lahi * ennen)
    nimi((-20, -12), "VAALA", 74, lahi * pehmea(15.9, 16.3, t))
    nimi((-13.0, 6.2), "NISKA", 36, lahi, (150, 16, 16))
    nimi((8, -19), "Oulujärvi", 34, lahi, (44, 78, 96))
    piste((-72, 51), "Oulu", 1)
    piste((34.9, -36.8), "Kajaani", 1)
    if 4.8 < t < 14.4:  # riidan kohteet: voimalat ja rautatie
        a = pehmea(5.6, 6.2, t) * (1 - pehmea(13.8, 14.4, t))
        for q, n in (((-16.6, 3.0), "Nuojua"), ((-12.4, 1.2), "Jylhämä")):
            x, y = P(q, 1)
            hyp = 1 + .12 * math.sin(t * 7)
            c = [(5, -20), (-9, 3), (0, 3), (-5, 20), (10, -5), (1, -5)]
            d.rectangle((x - 15, y - 25, x + 15, y + 25), fill=(30, 26, 26, round(255 * a)))
            d.polygon([(x + i * hyp, y + j * hyp) for i, j in c], fill=(255, 212, 50, round(255 * a)))
            d.text((x, y + 40), n, font=ImageFont.truetype(KONE, 22, index=LIHAVA), fill=MUSTE + (round(255 * a),), anchor="mm", stroke_width=3,
                   stroke_fill=PAPERI + (round(200 * a),))
    if 15.6 < t < 19.4:  # menetys
        u = pehmea(15.6, 17.0, t)
        nimi((-21, 20.5), f"−{round(2754 * u):d} asukasta".replace("2754", "2 754"), 44, 1 - pehmea(18.9, 19.4, t), (170, 16, 16), dy=62)
    nimi((26, -4), "KAINUU", 70, maak, (40, 76, 34))
    nimi((-52, -14), "POHJOIS-\nPOHJANMAA", 60, maak, (120, 72, 10))
    nimi((-15, -10), "VAALA", 40, maak)
    piste((-27.7, 23.4), "Utajärvi", maak)
    if aie > 0:  # nuoli Kainuusta Pohjois-Pohjanmaalle, piirtyy kasvaen
        u = pehmea(24.0, 25.4, t)
        k = [(-6 - 30 * i / 40, 6 + 13 * math.sin(math.pi * i / 40 * .75)) for i in range(41)][:max(2, round(41 * u))]
        p = [P(q, 1) for q in k]
        for vari, lev in (((255, 240, 205, 255), 24), ((176, 20, 20, 255), 14)):
            d.line(p, fill=vari, width=lev, joint="curve")
            (x0, y0), (x1, y1) = p[-2], p[-1]
            h = math.atan2(y1 - y0, x1 - x0)
            m = lev * 1.35 + 12
            d.polygon([(x1 + math.cos(h + g) * m, y1 + math.sin(h + g) * m) for g in (0, 2.3, -2.3)], fill=vari)
    # Leima vasemmassa yläkulmassa: iskeytyy paikalleen.
    for i, (a, teksti, _) in enumerate(VAIHEET):
        loppu = next((x[0] for x in VAIHEET[i + 1:] if x[1]), KESTO + 1)
        if teksti and a <= t < loppu:
            u = t - a
            koko = 118 if len(teksti) < 6 else 72
            f = ImageFont.truetype(IMPACT, koko)
            lev = round(f.getlength(teksti)) + 60
            m = Image.new("RGBA", (lev, koko + 58), (0, 0, 0, 0))
            e = ImageDraw.Draw(m)
            e.rounded_rectangle((5, 5, lev - 6, koko + 52), 12, fill=(240, 226, 192, 225), outline=(170, 20, 20, 240), width=8)
            e.text((lev / 2, koko / 2 + 27), teksti, font=f, fill=(170, 20, 20, 240), anchor="mm")
            z = 1 + 1.3 * math.exp(-u * 16)
            m = m.resize((round(m.width * z), round(m.height * z)), Image.BICUBIC).rotate(4, Image.BICUBIC, expand=True)
            kuva.paste(m, (round(90 - (z - 1) * 120), round(172 - (z - 1) * 60)), m)
    # Iskun tärähdys
    ta = max((math.exp(-(t - a) * 9) for a, n, _ in VAIHEET if n and t >= a), default=0) * 9
    if ta > .4:
        k2 = Image.new("RGB", (W, H), PAPERI)
        k2.paste(kuva, (round(math.sin(t * 90) * ta), round(math.sin(t * 77 + 1) * ta)))
        kuva = k2
    return kuva


PAP = paperi()


def tavut(n):
    return ruutu(n / FPS).tobytes()


def main():
    if len(sys.argv) > 2:
        ruutu(float(sys.argv[2])).save(sys.argv[3])
        return
    n = round(KESTO * FPS) + 6
    p = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
                          "-c:v", "mjpeg", "-q:v", "2", "-pix_fmt", "yuvj420p", sys.argv[1]], stdin=subprocess.PIPE)
    with ProcessPoolExecutor(8) as e:
        for k in e.map(tavut, range(n), chunksize=6):
            p.stdin.write(k)
    p.stdin.close()
    if p.wait():
        sys.exit("rajakartta: ffmpeg epäonnistui")
    print(f"rajakartta: {sys.argv[1]} ({n} ruutua)")


if __name__ == "__main__":
    main()
