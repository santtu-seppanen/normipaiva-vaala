#!/usr/bin/env python3
"""25 kilon sokerisäkin painokuva (scripts/pontikkavehkeet.gd): voimapaperi, sininen painoväri, sokerijuurikas ja punos päiden saumoissa. Oma työ,
ei oikeaa merkkiä; tekstit pelin omilla fonteilla (assets/fontit).

Ajo repon juuressa: python3 tools/sokerisakki_painatus.py   (tarvitsee Pillow'n ja numpyn, FreeType luvun woff2)
Tulos: assets/mokki/sokerisakki.png 1024 x 768: x 0..511 etupuoli, 512..1023 takapuoli; ylhäällä suu, alhaalla pohja.
"""
import math

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

K = 2  # piirretään kaksinkertaisena ja pienennetään
W, H = 1024 * K, 768 * K
SININEN = (32, 58, 122)
PUNAINEN = (158, 38, 30)


def fontti(nimi, koko):
    return ImageFont.truetype("assets/fontit/%s.woff2" % nimi, koko * K)


def teksti(d, x, y, s, nimi, koko, vari, lev=None):
    """Keskitetty teksti; lev = suurin leveys (kirjasin pienenee siihen)."""
    f = fontti(nimi, koko)
    while lev and f.getlength(s) > lev * K:
        koko -= 1
        f = fontti(nimi, koko)
    d.text((x * K, y * K), s, font=f, fill=vari, anchor="mm")


def juurikas(d, x, y, k, vari):
    """Sokerijuurikas lehtineen yhdellä painovärillä; uurteet paperin värillä (alfa 0)."""
    def p(a, b):
        return (x + a * k) * K, (y + b * k) * K
    runko = []
    for i in range(41):
        t = i / 40
        lev = 35 * min(1.0, (t / 0.16) ** 0.5) * (1 - t) ** 1.15 * (1 + 0.55 * t) + 0.8  # leveä niska, pitkä kapeneva kärki
        runko.append((lev + 2.5 * math.sin(t * 9), -8 + t * 96))
    d.polygon([p(a, b) for a, b in runko] + [p(-a * 0.96, b) for a, b in reversed(runko)], fill=vari)
    for b, w0, w1 in ((14, -20, 12), (28, -10, 24), (42, -18, 4), (56, -4, 11)):
        d.arc([*p(w0, b - 5), *p(w1, b + 5)], 20, 160, fill=(0, 0, 0, 0), width=int(2.4 * k * K))
    for kul, pit in ((-52, 60), (-26, 78), (0, 86), (26, 76), (52, 58)):
        a = math.radians(kul)
        o = []
        for i in range(21):
            t = i / 20
            lev = 11.5 * math.sin(math.pi * t ** 0.75) + 1.2 * math.sin(t * 26)
            o.append((t * pit, max(lev, 0.8)))
        def q(s, l):
            return p(math.sin(a) * s + math.cos(a) * l, -10 - math.cos(a) * s + math.sin(a) * l)
        d.polygon([q(s, l) for s, l in o] + [q(s, -l) for s, l in reversed(o)], fill=vari)
        d.line([q(6, 0), q(pit * 0.86, 0)], fill=(0, 0, 0, 0), width=int(2.2 * k * K))


def puoli(d, x0, etu):
    c = x0 + 256
    for y, h in ((92, 10), (108, 3), (664, 3), (672, 10)):
        d.rectangle([(x0 + 8) * K, y * K, (x0 + 504) * K, (y + h) * K], fill=SININEN)
    if etu:
        teksti(d, c, 142, "HIENO", "kapea", 44, SININEN)
        teksti(d, c, 204, "KIDESOKERI", "lihava", 84, PUNAINEN, 420)
        teksti(d, c, 262, "STRÖSOCKER  ·  GRANULATED SUGAR", "kapea", 28, SININEN, 400)
        juurikas(d, c, 400, 1.22, SININEN)
        teksti(d, c, 554, "25 kg", "cooper", 70, SININEN)
        teksti(d, c, 622, "NETTO  ·  SÄILYTETTÄVÄ KUIVASSA", "kapea", 26, SININEN, 400)
    else:
        teksti(d, c, 156, "KIDESOKERI", "lihava", 52, SININEN, 300)
        juurikas(d, c, 262, 0.72, SININEN)
        y = 372
        for r in ("Valmistusaine: juurikassokeri", "Paino pakattaessa 25 kg", "Ei saa kastua. Enintään 8 säkkiä päällekkäin.", "Avaa vetämällä narusta."):
            teksti(d, c, y, r, "kapea", 25, SININEN, 400)
            y += 36
        for i, (a, b) in enumerate(((0, 0), (1, 0), (2, 0))):  # käsittelymerkit: sateenvarjo, nuoli ylös, ei koukkua
            x = c - 84 + a * 84
            d.rectangle([(x - 30) * K, 540 * K, (x + 30) * K, 600 * K], outline=SININEN, width=3 * K)
            if i == 0:
                d.pieslice([(x - 21) * K, 551 * K, (x + 21) * K, 593 * K], 180, 360, fill=SININEN)
                d.line([x * K, 572 * K, x * K, 592 * K], fill=SININEN, width=3 * K)
            elif i == 1:
                d.polygon([(x * K, 549 * K), ((x + 15) * K, 568 * K), ((x - 15) * K, 568 * K)], fill=SININEN)
                d.rectangle([(x - 5) * K, 566 * K, (x + 5) * K, 592 * K], fill=SININEN)
            else:
                d.arc([(x - 13) * K, 562 * K, (x + 13) * K, 590 * K], -40, 180, fill=SININEN, width=4 * K)
                d.line([(x + 10) * K, 552 * K, (x + 10) * K, 568 * K], fill=SININEN, width=4 * K)
                d.line([(x - 26) * K, 596 * K, (x + 26) * K, 544 * K], fill=PUNAINEN, width=4 * K)


def main():
    rng = np.random.default_rng(7)
    # Paperi: voimapaperin kuidut ja isot sävyerot. Vaaleus porrastettu, jotta png pysyy pienenä.
    pohja = np.array([214, 196, 158], float)
    iso = np.asarray(Image.fromarray(rng.integers(0, 255, (12, 16), dtype=np.uint8)).resize((1024, 768), Image.BICUBIC), float) / 255 - 0.5
    kuitu = np.asarray(Image.fromarray(rng.integers(0, 255, (768, 200), dtype=np.uint8)).resize((1024, 768), Image.BICUBIC).filter(ImageFilter.GaussianBlur(0.8)), float) / 255 - 0.5
    savy = np.round((iso * 0.07 + kuitu * 0.09) * 90) / 90
    paperi = np.clip(pohja[None, None, :] * (1 + savy[:, :, None]), 0, 255)
    # Painoväri omalle tasolle: hieman epätasainen, paperi kuultaa läpi.
    taso = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(taso)
    puoli(d, 0, True)
    puoli(d, 512, False)
    t = np.asarray(taso.resize((1024, 768), Image.LANCZOS), float)
    a = t[:, :, 3:4] / 255 * (0.90 + np.round(kuitu * 8)[:, :, None] / 8 * 0.16)
    a = np.clip(a, 0, 1)
    kuva = paperi * (1 - a) + t[:, :, :3] * a
    # Päiden saumat: paperinauha ja ommel.
    k = Image.fromarray(np.clip(kuva, 0, 255).astype(np.uint8))
    e = ImageDraw.Draw(k)
    for y0, y1, ommel in ((0, 34, 22), (734, 768, 746)):
        e.rectangle([0, y0, 1023, y1], fill=(196, 172, 128))
        e.line([0, y1 if y0 == 0 else y0, 1023, y1 if y0 == 0 else y0], fill=(150, 128, 92), width=2)
        for x in range(4, 1024, 16):
            e.line([x, ommel, x + 10, ommel], fill=(236, 230, 214), width=3)
            e.line([x + 10, ommel + 2, x + 15, ommel + 2], fill=(120, 100, 70), width=2)
    k.quantize(64, dither=Image.Dither.NONE).convert("RGB").save("assets/mokki/sokerisakki.png", optimize=True)


main()
