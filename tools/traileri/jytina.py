"""Jytinätraileri 2027: leikkaus, tekstit ja ääni (docs/kehitys.md "Jytinätraileri").

Raakaotokset (<tunnus>.avi, 1920x1080 30 fps) kuvaa tools/traileri/jytina.sh. Leikkauslista on alla: ajat tulevat
biisien iskuista (90s Racer Techno 140,74 bpm, pudotus 20,65 s; Normipäivä 90s 134,96 bpm, viimeinen kertosäe 204,0 s).
Räjähdysten jyrähdys lasketaan (basso ja kohina) ja päälle tulevat pelin omat haulikko, ukkonen, isku ja halko; muut
tehosteet, puheet ja musiikki ovat pelin tiedostoja.

Ajo: python3 tools/traileri/jytina.py <raakakansio> <ulos.mp4> [--aani]   (--aani: vain ääni uusiksi, kuva edellisestä)
Riippuvuudet: numpy, Pillow, ffmpeg.
"""
import os
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor, ThreadPoolExecutor

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

JUURI = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
FPS, W, H, KH = 30, 1920, 1080, 804  # KH = kuvan korkeus mustien palkkien välissä (2,39:1)
SR = 48000
B1, B2 = 60 / 140.74, 60 / 134.96  # iskun pituus (s)
T1 = 23.65  # pudotus: savusauna räjähtää
T2 = T1 + 80 * B1  # suvanto
T3 = T2 + 10.25  # loppukiri
T4 = T3 + 56 * B2  # nimiruutu
T5 = T4 + 6.3  # loppuvitsi
T6 = T5 + 5.75  # tekijätiedot
T7 = T6 + 4.2
IMPACT = "/System/Library/Fonts/Supplemental/Impact.ttf"
TEKSTI = "/System/Library/Fonts/HelveticaNeue.ttc"

# --- Leikkauslista: (loppuaika, lähde, alkuruutu, zoomaus, keskikohta y, valinnat) ------------------------------------
# lähde "" = musta. valinnat: isku (zoomisku leikkauksessa), pam (välähdys ja tärähdys n ruutua leikkauksesta), tag, kortti,
# nopeus, haivy, nimi, tekijat
O = []


def ot(loppu, lahde, a=0, z=1.0, cy=540, **v):
    O.append((loppu, lahde, a, z, cy, v))


ot(3.6, "alkuvideo", 48)
ot(8.3, "alkuvideo", 262, 1.22, 465)
ot(10.9, "alkuvideo", 528, 1.22, 465)
ot(14.0, "alkuvideo", 738, 1.22, 465)
ot(16.6, "alkuvideo", 1002, 1.22, 465)
ot(T1 - 3.6, "alkuvideo", 1640, 1.22, 465)
ot(T1 + 10 * B1, "saunapommi", 45, 1.0, 480, pam=[108])


def b(n):
    return T1 + n * B1


ot(b(13), "", kortti="HÄN MENETTI KAIKEN.")
ot(b(18), "autovarkaus_vaala", 53, 1.0, 522, isku=1)
ot(b(24), "pako", 137, 1.0, 560, isku=1)
ot(b(28), "pako", 274, 1.0, 560, isku=1)
ot(b(29), "ralli", 138, 1.2, 525, isku=1)
ot(b(30), "ralli", 119, 1.2, 525, isku=1)
ot(b(31), "ralli", 198, 1.2, 525, isku=1)
ot(b(32), "ralli", 160, 1.2, 525, isku=1)
ot(b(37), "pako", 341, 1.0, 560, isku=1)
ot(b(45), "pako", 546, 1.0, 520, isku=1, pam=[11, 35, 60])
ot(b(48), "", kortti="NYT HÄN OTTAA\nSEN TAKAISIN.")
ot(b(53), "turnajaiset", 283, 1.2, 600, isku=1, tag="TURNAJAISKUNINGAS")
ot(b(56), "penkkarit", 121, 1.0, 540, isku=1, tag="PENKKARIT KAUPPAKADULLA")
ot(b(60), "keisarin_kyyti", 640, 1.25, 545, isku=1, tag="KEISARIN KYYTI")
ot(b(61), "mokkisiitaritappelu", 94, 1.0, 402, isku=1)
ot(b(64), "mokkisiitaritappelu", 141, 1.0, 402, isku=1, pam=[7])
ot(b(67), "mokkilava", 126, 1.45, 465, isku=1, tag="LAVATANSSIT")
ot(b(73), "pannu", 76, 1.0, 540, isku=1, pam=[12])
ot(T2, "mopopako", 134, 1.0, 560, isku=1)
ot(T2 + 0.75, "")
ot(T2 + 1.95, "tarina_tynnyri", 377, 1.25, 460, tag="TYNNYRISAUNA")
ot(T2 + 5.1, "tarina_kajaani", 443, 1.2, 470, haivy=6)
ot(T2 + 7.3, "tarina_tynnyri", 516, 1.08, 500, haivy=6)
ot(T3, "getaway_ajo_vaala", 100, 1.0, 600, isku=1)


def c(n):
    return T3 + n * B2


ot(c(5), "autopommi", 190, 1.0, 500, pam=[0])
ot(c(8), "mopopako", 250, 1.0, 560, isku=1)
ot(c(10), "tarina_kajaani", 100, 1.0, 540, isku=1)
ot(c(12), "tarina_kajaani", 268, 1.0, 540, isku=1)
ot(c(16), "turnajaiset", 692, 1.2, 600, isku=1, pam=[3])
ot(c(18), "mopopako", 350, 1.0, 560, isku=1)
ot(c(20), "keisarin_kyyti", 100, 1.2, 480, isku=1)
ot(c(24), "tarina_muutto", 470, 1.0, 480, isku=1)
ot(c(26), "tarina_helena", 582, 1.25, 480, isku=1, nopeus=0.66)
ot(c(28), "getaway_ajo_vaala", 340, 1.0, 540, isku=1, tag="GETAWAY-VIDEO")
ot(c(30), "mokkilava", 170, 1.45, 465, isku=1)
ot(c(32), "ralli", 120, 1.2, 525, isku=1)
ot(c(36), "pako", 553, 1.0, 520, isku=1, pam=[4, 28])
ot(c(38), "mokkisiitaritappelu", 146, 1.0, 402, isku=1, pam=[2])
ot(c(40), "autovarkaus_vaala", 74, 1.0, 522, isku=1)
ot(c(41), "ralli", 138, 1.2, 525, isku=1)
ot(c(42), "mopopako", 160, 1.0, 560, isku=1)
ot(c(43), "turnajaiset", 302, 1.2, 600, isku=1)
ot(c(44), "keisarin_kyyti", 664, 1.25, 545, isku=1)
ot(c(45), "penkkarit", 140, 1.0, 540, isku=1)
ot(c(46), "mokkilava", 150, 1.45, 465, isku=1)
ot(c(47), "alkuvideo", 380, 1.22, 465, isku=1)
ot(c(48), "tarina_kajaani", 500, 1.2, 470, isku=1)
ot(c(50), "pannu", 87, 1.0, 540, pam=[0])
ot(c(52), "autopommi", 196, 1.0, 500, pam=[0])
ot(T4, "saunapommi", 168, 1.0, 540, pam=[0])
ot(T5, "saunapommi", 226, 1.0, 540, nopeus=0.32, pam=[0], nimi=1)
ot(T6, "hylky", -1, 1.0, 540, haivy=6)
ot(T7, "", tekijat=1)

# Tekstitys kuvan alla: (alku, loppu, teksti)
SUB = [(4.0, 8.2, "Mä tein pelin. Siinä vaimo näytti vähän... huonolta. Se löysi sen."),
       (T1 - 4.6, T1 - 0.5, "Tuossa on savusauna. Retuperällä, mutta meidän."),
       (b(14.6), b(18), "HEI! MUN AUTO!"), (b(18.2), b(25.6), "Vyö kiinni. Mää luen, sää ajat."),
       (b(28.2), b(32.8), "Tie on tuolla!"), (b(32.8), b(37.4), "Me ollaan metässä!"),
       (T2 + 0.95, T2 + 5.3, "Ei se peli sitä tehny. Kyllä sää sen tiiät."),
       (T5 + 0.4, T5 + 4.9, "Maalissa. Auto on ainakin melkein ehjä.")]


# --- Kuva ------------------------------------------------------------------------------------------------------------

def kulta(teksti, koko, reuna=8):
    """Pelin otsikon tyyli: Impact, kellanoranssi liukuväri, musta reuna ja punainen varjo."""
    f = ImageFont.truetype(IMPACT, koko)
    rivit = teksti.split("\n")
    lev = int(max(f.getlength(r) for r in rivit)) + 80
    kor = int(koko * 1.18) * len(rivit) + 80
    k = Image.new("RGBA", (lev, kor), (0, 0, 0, 0))
    m = Image.new("L", (lev, kor), 0)
    d, dm = ImageDraw.Draw(k), ImageDraw.Draw(m)
    for i, r in enumerate(rivit):
        x, y = (lev - f.getlength(r)) / 2, 30 + i * int(koko * 1.18)
        d.text((x + koko * .06, y + koko * .05), r, font=f, fill=(165, 20, 25, 255), stroke_width=reuna, stroke_fill=(20, 0, 0, 255))
    for i, r in enumerate(rivit):
        x, y = (lev - f.getlength(r)) / 2, 30 + i * int(koko * 1.18)
        d.text((x, y), r, font=f, fill=(0, 0, 0, 255), stroke_width=reuna, stroke_fill=(0, 0, 0, 255))
        dm.text((x, y), r, font=f, fill=255)
    rh = int(koko * 1.18)
    t = np.clip(((np.arange(kor) - 30) % rh) / koko, 0, 1)[:, None, None]
    g = np.concatenate([np.full_like(t, 255), 242 - 140 * t, 125 - 110 * t, np.full_like(t, 255)], 2)
    g = Image.fromarray(np.broadcast_to(g, (kor, lev, 4)).astype("u1").copy(), "RGBA")
    k.paste(g, (0, 0), m)
    return k


def lappu(nimi):
    f1, f2 = ImageFont.truetype(IMPACT, 27), ImageFont.truetype(IMPACT, 62)
    lev = int(max(f2.getlength(nimi), f1.getlength("LEGENDAARINEN HETKI"))) + 90
    k = Image.new("RGBA", (lev, 124), (0, 0, 0, 0))
    d = ImageDraw.Draw(k)
    d.polygon([(0, 0), (lev, 0), (lev - 34, 124), (0, 124)], fill=(8, 8, 12, 215))
    d.rectangle((0, 0, 11, 124), fill=(255, 196, 40, 255))
    d.text((36, 9), "LEGENDAARINEN HETKI", font=f1, fill=(240, 240, 240, 255))
    d.text((36, 40), nimi, font=f2, fill=(255, 205, 55, 255))
    return k


def valmis_teksti(teksti, f, vari=(245, 245, 240, 255)):
    k = Image.new("RGBA", (W, f.size + 26), (0, 0, 0, 0))
    ImageDraw.Draw(k).text(((W - f.getlength(teksti)) / 2, 6), teksti, font=f, fill=vari, stroke_width=2, stroke_fill=(0, 0, 0, 255))
    return k


def pala(arg):
    """Yksi leikkauslistan rivi videoksi. Tärinä ja zoomaus lasketaan alkuperäisestä ruudusta (ei toista skaalausta)."""
    i, r0, r1, raaka, tmp = arg
    _, lahde, a, z, cy, v = O[i]
    n = r1 - r0
    ulos = f"{tmp}/{i:03d}.mkv"
    nop = v.get("nopeus", 1.0)
    if lahde == "hylky":
        a = HYLKY_PAM(raaka) - int(5.2 * FPS)
    luku = None
    if lahde:
        tarve = int(n * nop) + 3
        luku = subprocess.Popen(["ffmpeg", "-v", "error", "-ss", f"{max(0, a) / FPS:.4f}", "-i", f"{raaka}/{lahde}.avi", "-frames:v",
                                 str(tarve), "-vf", "eq=contrast=1.09:saturation=1.16:gamma=1.04", "-f", "rawvideo",
                                 "-pix_fmt", "rgb24", "-"], stdout=subprocess.PIPE)
    kirj = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS),
                             "-i", "-", "-c:v", "libx264", "-preset", "veryfast", "-crf", "11", "-pix_fmt", "yuv420p", ulos],
                            stdin=subprocess.PIPE)
    yy, xx = np.mgrid[0:KH, 0:W]
    vin = Image.fromarray((np.clip(((xx / W - .5) ** 2 + ((yy / KH - .5) * .85) ** 2) * 1.5 - .16, 0, .5) * 255).astype("u1"))
    kortti = kulta(v["kortti"], 170) if "kortti" in v else None
    tag = lappu(v["tag"]) if "tag" in v else None
    nimi = kulta("NORMIPÄIVÄ", 330, 14) if "nimi" in v else None
    vuosi = kulta("2027", 170, 9) if "nimi" in v else None
    fs = ImageFont.truetype(TEKSTI, 38)
    ruutu, luettu, viim = None, -1, None
    for q in range(n):
        kuva = Image.new("RGB", (W, H))
        t = q / FPS
        if luku:
            halu = int(q * nop)
            while luettu < halu:
                s = luku.stdout.read(W * H * 3)
                if len(s) < W * H * 3:
                    print(f"jytina: {lahde} loppui kesken otoksessa {i} (ruutu {q}/{n})", flush=True)
                    luettu = 10 ** 9
                    break
                viim = s
                luettu += 1
            ruutu = Image.frombytes("RGB", (W, H), viim)
            zz, dx, dy, val = z, 0.0, 0.0, 0.0
            if v.get("isku"):
                zz *= 1 + 0.10 * np.exp(-q / 2.6)
            for p in v.get("pam", []):
                if q >= p:
                    u = (q - p) / FPS
                    e = np.exp(-u * 4.2)
                    zz *= 1 + 0.05 * e
                    dx += np.sin(u * 91 + p) * 26 * e
                    dy += np.sin(u * 77 + p * 2) * 20 * e
                    val = max(val, [0.85, 0.4, 0.15][q - p] if q - p < 3 else 0)
            zz = max(zz, 1.03) if v.get("pam") else zz
            lw, lh = W / zz, KH / zz
            x0 = np.clip(W / 2 - lw / 2 + dx, 0, W - lw)
            y0 = np.clip(cy - lh / 2 + dy, 0, H - lh)
            k = ruutu.resize((W, KH), Image.BICUBIC, box=(x0, y0, x0 + lw, y0 + lh))
            k.paste((0, 0, 0), (0, 0), vin)
            if val:
                k = Image.blend(k, Image.new("RGB", k.size, (255, 246, 225)), val)
            hv = v.get("haivy", 0)
            if hv and q < hv:
                k = Image.blend(Image.new("RGB", k.size), k, q / hv)
            if hv and n - 1 - q < hv and lahde != "hylky":
                k = Image.blend(Image.new("RGB", k.size), k, (n - 1 - q) / hv)
            if i == 0 and q < 24:
                k = Image.blend(Image.new("RGB", k.size), k, q / 24)
            if nimi is not None:
                k = Image.blend(k, Image.new("RGB", k.size), min(.5, .1 + t * .4))
            kuva.paste(k, (0, (H - KH) // 2))
        if tag is not None:
            x = int(-tag.width * max(0.0, 1 - q / 5) ** 2)
            kuva.paste(tag, (x, 770), tag)
        if kortti is not None or nimi is not None:
            tx = kortti if kortti is not None else nimi
            s = 1 + 1.1 * np.exp(-q / 1.7) + 0.014 * t
            m = tx.resize((int(tx.width * s), int(tx.height * s)), Image.BICUBIC)
            hx = int(np.sin(q * 2.9) * 16 * np.exp(-q / 5))
            yk = 540 if kortti is not None else 455
            kuva.paste(m, ((W - m.width) // 2 + hx, yk - m.height // 2), m)
            alku2 = round((2 * B2 * 2) * FPS)
            if vuosi is not None and q >= alku2:
                s = 1 + 1.4 * np.exp(-(q - alku2) / 1.7)
                m = vuosi.resize((int(vuosi.width * s), int(vuosi.height * s)), Image.BICUBIC)
                kuva.paste(m, ((W - m.width) // 2, 760 - m.height // 2), m)
            if nimi is not None and n - q < 10:
                kuva = Image.blend(Image.new("RGB", kuva.size), kuva, (n - q) / 10)
        if "tekijat" in v:
            d = ImageDraw.Draw(kuva)
            f1, f2, f3 = ImageFont.truetype(IMPACT, 84), ImageFont.truetype(TEKSTI, 34), ImageFont.truetype(TEKSTI, 28)
            rv = [("NORMIPÄIVÄ", f1, (255, 205, 55), 330), ("Julkaistaan 2027", f2, (240, 240, 240), 452),
                  ("Musiikki pelistä:", f3, (165, 165, 165), 600),
                  ("\"90s Racer Techno\" – Bogart VGM, OpenGameArt, CC BY 4.0 (lyhennetty ja miksattu)", f3, (165, 165, 165), 640),
                  ("\"Normipäivä 90s\"", f3, (165, 165, 165), 678),
                  ("Kuvattu pelin moottorilla. Räjähdykset on lavastettu traileria varten.", f3, (165, 165, 165), 736)]
            for s, f, va, y in rv:
                d.text(((W - f.getlength(s)) / 2, y), s, font=f, fill=va)
            al = min(1.0, q / 8, (n - 1 - q) / 14)
            kuva = Image.blend(Image.new("RGB", kuva.size), kuva, al)
        aika = (r0 + q) / FPS
        for s0, s1, s in SUB:
            if s0 <= aika < s1:
                st = valmis_teksti(s, fs)
                kuva.paste(st, (0, 975), st)
        kirj.stdin.write(kuva.tobytes())
    kirj.stdin.close()
    kirj.wait()
    if luku:
        luku.kill()
    return ulos


def HYLKY_PAM(raaka):
    """Hylyn pamauksen ruutu lokista (OTOS alku + 5,2 s)."""
    return int(open(f"{raaka}/hylky.alku").read()) + int(5.2 * FPS)


# --- Ääni ------------------------------------------------------------------------------------------------------------

_muisti = {}


def lataa(polku, tempo=1.0):
    av = (polku, tempo)
    if av not in _muisti:
        af = [] if tempo == 1.0 else ["-af", f"asetrate=48000*{tempo},aresample=48000"]
        d = subprocess.run(["ffmpeg", "-v", "error", "-i", os.path.join(JUURI, "assets", polku), "-ar", "48000", "-ac", "2"] +
                           (["-af", f"aresample=48000,asetrate={int(48000 * tempo)},aresample=48000"] if af else []) +
                           ["-f", "f32le", "-"], capture_output=True, check=True).stdout
        _muisti[av] = np.frombuffer(d, "f4").reshape(-1, 2).copy()
    return _muisti[av]


def db(x):
    return 10 ** (x / 20)


def suodata(x, lo=None, hi=None):
    """FFT-suodin (jyrkkyys 2. kertalukua)."""
    n = len(x)
    F = np.fft.rfft(x, axis=0)
    f = np.fft.rfftfreq(n, 1 / SR)
    g = np.ones_like(f)
    if lo:
        g *= (f / lo) ** 2 / (1 + (f / lo) ** 2)
    if hi:
        g *= 1 / (1 + (f / hi) ** 2)
    return np.fft.irfft(F * (g[:, None] if x.ndim > 1 else g), n, axis=0)


def jyrahdys(kesto, koko, rng):
    """Räjähdys: isku, basson pudotus 95 -> 28 Hz, kohina, jonka yläpää sammuu ensin, ja rätinä."""
    n = int(kesto * SR)
    t = np.arange(n) / SR
    fr = 28 + 67 * np.exp(-t * 7)
    basso = np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.exp(-t * 2.1 / koko) * 1.1
    basso = np.tanh(basso * 2.2)
    ulos = np.zeros((n, 2))
    for k in range(2):
        w = rng.standard_normal(n)
        ulos[:, k] = (suodata(w, 30, 5500) * np.exp(-t * 15) * 1.5 + suodata(w, 40, 900) * np.exp(-t * 3.2 / koko) * 2.6 +
                      suodata(w, 25, 220) * np.exp(-t * 1.5 / koko) * 4.5)
        ra = (rng.random(n) < 0.0007 * np.exp(-t * 1.0)) * rng.standard_normal(n)
        ulos[:, k] += np.convolve(ra, np.exp(-np.arange(500) / 70), "same") * np.exp(-t * .9) * .5
    ulos = np.tanh(ulos * 1.1) * .8 + basso[:, None] * .75
    ulos[-SR // 5:] *= np.linspace(1, 0, SR // 5)[:, None]
    return ulos


def nousu(kesto, rng):
    n = int(kesto * SR)
    u = np.arange(n) / n
    w = np.stack([rng.standard_normal(n), rng.standard_normal(n)], 1)
    x = suodata(w, 300, 1200) * (1 - u[:, None]) + suodata(w, 1800, 9000) * u[:, None]
    s = np.sin(2 * np.pi * np.cumsum(120 + 900 * u ** 2) / SR)[:, None] * .22
    return (x * .6 + s) * (u ** 2.2)[:, None]


def humahdus(rng, kesto=.42):
    n = int(kesto * SR)
    u = np.arange(n) / n
    w = np.stack([rng.standard_normal(n), rng.standard_normal(n)], 1)
    return suodata(w, 500, 3800) * (np.sin(np.pi * u) ** 3)[:, None] * .7


def aani(ulos):
    rng = np.random.default_rng(2027)
    N = int((T7 + .2) * SR)
    mus, teh, puh = np.zeros((N, 2)), np.zeros((N, 2)), np.zeros((N, 2))

    def lis(vay, x, t, d=0.0, pan=0.0, alku=0.0, kesto=None, fi=0.005, fo=0.03):
        x = x[int(alku * SR):]
        if kesto:
            x = x[:int(kesto * SR)]
        x = x * db(d)
        x = x * np.array([min(1, 1 - pan), min(1, 1 + pan)])
        a, o = max(1, int(fi * SR)), max(1, int(fo * SR))
        if len(x) > a + o:
            x[:a] *= np.linspace(0, 1, a)[:, None]
            x[-o:] *= np.linspace(1, 0, o)[:, None]
        s = int(t * SR)
        if s < 0:
            x, s = x[-s:], 0
        x = x[:max(0, N - s)]
        vay[s:s + len(x)] += x

    def silmukka(vay, polku, t0, t1, d, tempo=1.0, pan=0.0, fi=.05, fo=.12):
        x = lataa(polku, tempo)
        k = int((t1 - t0) * SR)
        lis(vay, np.tile(x, (k // len(x) + 1, 1))[:k], t0, d, pan, fi=fi, fo=fo)

    # Musiikki
    racer = lataa("music/kuulokkeet/02_90s_Racer_Techno.mp3")
    norm = lataa("music/kuulokkeet/00_Normipaiva_90s.mp3")
    lis(mus, racer, 3.0, -1.0, alku=0.0, kesto=T1 - 3.0, fi=1.0, fo=.01)
    lis(mus, racer, T1, -1.5, alku=20.65, kesto=T2 - T1, fo=.02)
    lis(mus, racer, T2 + .6, -1.0, alku=76.29 + 4 * B1, kesto=T3 - T2 - .6 - 1.2, fi=.8, fo=1.0)  # biisin oma suvanto
    lis(mus, norm, T3, +1.0, alku=203.99, kesto=T5 - T3 + .1, fi=.004, fo=1.6)

    # Räjähdykset: leikkauslistan pam-ruudut. Tappelun ja turnajaisten osumat ovat iskuja.
    alku = 0
    for loppu, lahde, a, z, cy, v in O:
        for p in v.get("pam", []):
            t = round(alku * FPS) / FPS + p / FPS
            if lahde in ("mokkisiitaritappelu", "turnajaiset"):
                lis(teh, lataa("sounds/punch_heavy_0.ogg", .8), t, 4)
                lis(teh, lataa("sounds/isku_1.ogg"), t, 4)
                lis(teh, jyrahdys(.5, .35, rng), t, -9)
                continue
            iso = lahde in ("saunapommi", "autopommi")
            ko = 1.5 if iso else .85
            lis(teh, jyrahdys(3.6 if iso else 2.2, ko, rng), t, 0 if iso else -3.5, pan=0 if iso else [-.35, .35, -.2][p % 3])
            lis(teh, lataa("sounds/shotgun.wav", .55), t, -5)
            lis(teh, lataa("sounds/haulikko.ogg", .7), t, -6)
            for k in range(7 if iso else 3):  # sirpaleet
                lis(teh, lataa(f"sounds/halko_{k % 3}.ogg", .8 + .06 * k), t + .3 + rng.random() * 1.5, -13, pan=rng.uniform(-.7, .7))
        if v.get("isku"):
            lis(teh, humahdus(rng), alku - .24, -17)
        if "kortti" in v:
            lis(teh, jyrahdys(1.3, .6, rng), alku, -4)
            lis(teh, lataa("sounds/vasara_metalli_2.ogg", .5), alku, -4)
        if "tag" in v:
            lis(teh, lataa("sounds/kilahdus_1.ogg", .9), alku + .08, -12)
        alku = loppu
    lis(teh, nousu(3.3, rng), T1 - 3.32, -13, fo=.004)
    lis(teh, nousu(2.9, rng), T3 - 2.92, -13, fo=.004)
    lis(teh, nousu(4 * B2, rng), T4 - 4 * B2, -15, fo=.004)
    lis(teh, lataa("sounds/ukkonen.ogg"), T4, -4, alku=0, kesto=6, fo=2)
    lis(teh, jyrahdys(1.6, .8, rng), T4 + round(4 * B2 * FPS) / FPS, -4)  # vuosi
    lis(teh, jyrahdys(2.4, .9, rng), T5 + 5.2, -1)
    lis(teh, lataa("sounds/shotgun.wav", .55), T5 + 5.2, -5)

    # Alku: kesäyö, kirjoituskone, ovi, puhelin, sade, taksi, linnut
    silmukka(teh, "sounds/tausta_yo_1.ogg", 0, 3.9, 1, fi=.8, fo=.4)
    silmukka(teh, "sounds/tausta_kesailta_1.ogg", 16.4, T1, 0, fi=.3, fo=.01)
    for k in range(9):
        lis(teh, lataa(f"sounds/kirjoituskone_{k % 8}.ogg"), 3.7 + k * .12 + rng.random() * .04, -9)
    lis(teh, lataa("sounds/palaute_virhe_ysari_1.ogg"), 8.35, -5)
    lis(teh, lataa("sounds/cloth.ogg"), 11.0, -4)
    lis(teh, lataa("sounds/body_fall.ogg"), 11.45, -5)
    lis(teh, lataa("sounds/door_close.ogg", .8), 13.55, 3)
    lis(teh, jyrahdys(1.0, .5, rng), 13.55, -10)
    silmukka(teh, "sounds/sade.ogg", 13.9, 16.8, -3)
    lis(teh, lataa("sounds/ukkonen.ogg"), 14.0, -8, kesto=2.9, fo=.6)
    lis(teh, lataa("sounds/puhelin.ogg"), 14.3, -9, kesto=2.2, fo=.2)
    lis(teh, lataa("sounds/auto_lahto.ogg"), 16.7, -9, kesto=3.0, fo=.8)
    for k in range(6):  # sankarin askeleet hidastettuina
        lis(teh, lataa(f"sounds/askel_sora_{k}.ogg", .6), T1 - 3.3 + k * .62, -6)

    # Autot ja sireeni (pelin oma poliisisireeni: horn 1,0 ja 1,35, vaihto 0,55 s)
    def sireeni(t0, t1, d):
        t, k = t0, 0
        while t < t1 - .05:
            lis(teh, lataa("sounds/horn.wav", 1.35 if k % 2 else 1.0), t, d, kesto=min(.56, t1 - t), fo=.05)
            t += .55
            k += 1

    lis(teh, lataa("sounds/autonovi.ogg"), b(13.6), -2)
    lis(teh, lataa("sounds/auto_kaynnistys.ogg"), b(15.5), -5, kesto=1.2)
    silmukka(teh, "sounds/auto_veto.ogg", b(17.5), b(24), -4, 1.05)
    silmukka(teh, "sounds/auto_ajo.ogg", b(24), b(28), -3, 1.05)
    lis(teh, lataa("sounds/torvi_ohi.ogg"), b(24.4), -6, kesto=2.2, fo=.5)
    silmukka(teh, "sounds/auto_veto.ogg", b(28), b(32), -4, 1.12)
    silmukka(teh, "sounds/auto_veto.ogg", b(32), b(45), -5, 1.0)
    sireeni(b(18), b(28), -9)
    sireeni(b(32), b(45), -9)
    silmukka(teh, "sounds/mopo_veto.ogg", b(48), b(53), -5)
    lis(teh, lataa("sounds/punch_heavy_2.ogg", .8), b(48) + .75, 3)
    lis(teh, lataa("sounds/aplodit.ogg"), b(49.7), -8, kesto=1.8, fo=.4)
    lis(teh, lataa("sounds/juna_torvi_0.ogg"), b(53), -9, kesto=1.3, fo=.4)
    silmukka(teh, "sounds/hevonen.ogg", b(56), b(60), 0)
    lis(teh, lataa("sounds/rattle_hard_1.ogg", .8), b(57.5), 0)
    silmukka(teh, "sounds/mopo_veto.ogg", b(73), T2, -4, 1.08)
    sireeni(b(73), T2, -8)
    silmukka(teh, "sounds/mopo_veto.ogg", c(5), c(8), -6, 1.05)
    sireeni(c(5), c(8), -11)
    silmukka(teh, "sounds/mopo_veto.ogg", c(16), c(18), -8)
    silmukka(teh, "sounds/auto_veto.ogg", c(30), c(36), -8, 1.1)
    sireeni(c(32), c(36), -12)
    # Suvanto: avaimet, 3-2-1
    lis(teh, lataa("sounds/tausta_kesailta_2.ogg"), T2 + .7, -5, kesto=6.8, fi=.4, fo=.8)
    lis(teh, lataa("sounds/loyly.ogg"), T2 + 1.15, -3, kesto=2.4, fo=1.2)
    lis(teh, lataa("sounds/kilahdus_0.ogg", 1.2), T2 + 5.7, -7)
    for k, t in enumerate((0.0, .83, 1.87)):
        lis(teh, lataa("sounds/alert.ogg", 1.0), T2 + 7.3 + t, -8)
        lis(teh, jyrahdys(.6, .4, rng), T2 + 7.3 + t, -9)
    # Loppuvitsi: hiljainen tie, rätisevä palo, korppi
    silmukka(teh, "sounds/nuotio.ogg", T5, T6 - .2, -2)
    silmukka(teh, "sounds/tausta_yo_1.ogg", T5, T6 - .2, -4)
    lis(teh, lataa("sounds/korppi_0.ogg"), T5 + 3.9, -10)

    # Puheet
    for polku, t, d in [("pelaaja/6cd5d5707f4f", 4.0, 0), ("santtu/bb3913a5afa7", T1 - 4.6, 1), ("muu/87364e4935de", b(14.6), 3),
                        ("santtu/2994758a9e20", b(18.2), 3), ("santtu/9df753348795", b(28.2), 3),
                        ("santtu/48882952ea7d", b(32.8), 3), ("santtu/7110f11134ef", b(68.6), 2),
                        ("santtu/3b6cd7e3b98c", T2 + .95, 1), ("santtu/386b7d9afec9", T5 + .35, 1)]:
        x = suodata(lataa(f"aanet/{polku}.mp3"), 90)
        lis(puh, x / (np.sqrt(np.mean(x[np.abs(x).max(1) > .02] ** 2)) + 1e-6) * .13, t, d)

    # Väistö: puhe laskee musiikkia ja tehosteita, räjähdys musiikkia.
    def verho(x, nousu_s, lasku_s):
        e = np.abs(x).max(1)[:len(x) // 240 * 240].reshape(-1, 240).max(1)
        o, y = np.zeros(len(e)), 0.0
        ka, kl = np.exp(-240 / SR / nousu_s), np.exp(-240 / SR / lasku_s)
        for k, q in enumerate(e):
            y = q + (y - q) * (ka if q > y else kl)
            o[k] = y
        return np.interp(np.arange(len(x)), np.arange(len(e)) * 240 + 120, o)

    vp = np.clip(verho(puh, .015, .25) / .12, 0, 1)[:, None]
    vt = np.clip((verho(teh, .004, .35) - .35) / .5, 0, 1)[:, None]
    mus *= (1 - .62 * vp) * (1 - .5 * vt)
    teh *= 1 - .55 * vp
    mix = mus * .95 + teh * .72 + puh * 1.5
    # Rajoitin: ennakoiva vaimennus, huippu -1,2 dB
    mix *= db(1.5)
    e = np.abs(mix).max(1)
    k = 240
    e = np.pad(e, (0, k - len(e) % k)).reshape(-1, k).max(1)
    g = np.minimum(1, db(-1.2) / np.maximum(e, 1e-6))
    g = np.minimum.reduce([np.roll(g, s) for s in (-2, -1, 0, 1)])
    for i in range(1, len(g)):
        g[i] = min(g[i], g[i - 1] + .012)
    mix *= np.interp(np.arange(N), np.arange(len(g)) * k + k / 2, g)[:, None]
    mix[-int(.4 * SR):] *= np.linspace(1, 0, int(.4 * SR))[:, None]
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", "48000", "-ac", "2", "-i", "-", "-af",
                    "alimiter=limit=0.84:level=disabled:attack=2", "-c:a", "pcm_s24le", ulos], input=np.clip(mix, -1, 1).astype("f4").tobytes(), check=True)


def main():
    raaka, ulos = sys.argv[1], sys.argv[2]
    tmp = os.path.join(raaka, "leikkaus")
    os.makedirs(tmp, exist_ok=True)
    tyot, r = [], 0
    for i, o in enumerate(O):
        r1 = round(o[0] * FPS)
        tyot.append((i, r, r1, raaka, tmp))
        r = r1
    with ThreadPoolExecutor(1) as saie:
        a = saie.submit(aani, f"{tmp}/aani.wav")
        if "--aani" not in sys.argv:
            with ProcessPoolExecutor(8) as e:
                palat = list(e.map(pala, tyot))
            with open(f"{tmp}/lista.txt", "w") as f:
                f.writelines(f"file '{p}'\n" for p in palat)
        a.result()
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", f"{tmp}/lista.txt", "-i", f"{tmp}/aani.wav",
                    "-map", "0:v", "-map", "1:a", "-c:v", "libx264", "-preset", "medium", "-crf", "17", "-pix_fmt", "yuv420p",
                    "-c:a", "aac", "-b:a", "320k", "-movflags", "+faststart", "-t", f"{r / FPS:.3f}", ulos], check=True)
    print(f"jytina: {ulos} ({r / FPS:.1f} s, {len(O)} otosta)")


if __name__ == "__main__":
    main()
