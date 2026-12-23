"""Humppabändi ja ysärikoneet Normipäivän palauteäänille.

Kaksi soittajistoa:
  humppa: kotiurut (oma synteesi), sähköurut, haitari, sähköbasso, akustiset rummut ja bändin huudot
  ysäri:  sahasyntikka, urkubasso, talopiano, orkesteri-isku, konerummut ja rave-torvi
Kaikki on kuivaa: huone on pieni tanssisali (jälkikaiunta noin 0,35 s), ei pitkää kaikua.

Äänitteet (lisenssit ja haku: docs/aanet.md):
  FreePats General MIDI (CC0; basso ja rummut GPL + sävellyspoikkeus), MuseScore General (MIT),
  Hydrogenin Colombo- ja rumpf-rummut (GPL + sävellyspoikkeus, CC BY 3.0)
"""
import functools
import os
import struct

import numpy as np
import soundfile as sf
from scipy.signal import butter, fftconvolve, resample_poly, sosfilt, sosfiltfilt

SR = 44100
FP = os.environ.get("FREEPATS_SF2", "/usr/share/soundfonts/freepats-general-midi.sf2")
MS = os.environ.get("MUSESCORE_SF2", "/usr/share/sounds/sf2/MuseScore_General_Full.sf2")
RUMMUT = os.environ.get("HYDROGEN_KITS", "/usr/share/hydrogen/data/drumkits/")


# ---------------------------------------------------------------- SF2
class Sf2:
    def __init__(self, polku):
        self.d = open(polku, "rb").read()
        self.c = {}
        self._kay(0, len(self.d))
        pal = lambda k, f, n: [struct.unpack(f, self.d[a:a + n]) for a in range(self.c[k][0], self.c[k][0] + self.c[k][1] - n + 1, n)]
        self.phdr, self.pbag, self.pgen = pal(b"phdr", "<20sHHHIII", 38), pal(b"pbag", "<HH", 4), pal(b"pgen", "<HH", 4)
        self.inst, self.ibag, self.igen = pal(b"inst", "<20sH", 22), pal(b"ibag", "<HH", 4), pal(b"igen", "<HH", 4)
        self.shdr = pal(b"shdr", "<20sIIIIIBbHH", 46)

    def _kay(self, a, b):
        while a + 8 <= b:
            k, n = self.d[a:a + 4], struct.unpack("<I", self.d[a + 4:a + 8])[0]
            if k in (b"RIFF", b"LIST"):
                self._kay(a + 12, a + 8 + n)
            else:
                self.c[k] = (a + 8, n)
            a += 8 + n + (n & 1)

    @staticmethod
    def _alueet(bag, gen, a, b, viimeinen):
        yht, out = {}, []
        for z in range(a, b):
            g = dict(gen[bag[z][0]:bag[z + 1][0]])
            if viimeinen in g:
                out.append({**yht, **g})
            elif z == a:
                yht = g
        return out

    @functools.lru_cache(None)
    def soitin(self, pankki, ohjelma):
        i = next(i for i, p in enumerate(self.phdr[:-1]) if (p[2], p[1]) == (pankki, ohjelma))
        out = []
        for pg in self._alueet(self.pbag, self.pgen, self.phdr[i][3], self.phdr[i + 1][3], 41):
            for g in self._alueet(self.ibag, self.igen, self.inst[pg[41]][1], self.inst[pg[41] + 1][1], 53):
                h, kr = self.shdr[g[53]], g.get(43, 127 << 8)
                etu = lambda v: v - 65536 if v > 32767 else v
                juuri = g.get(58, 255)
                out.append(dict(k=(kr & 255, kr >> 8), juuri=(juuri if juuri < 128 else h[6]) - (h[7] + etu(g.get(52, 0))) / 100 - etu(g.get(51, 0)),
                                sr=h[5], a=h[1], b=h[2], ls=h[3] - h[1], le=h[4] - h[1], silmukka=g.get(54, 0) & 1))
        return out

    def data(self, r):
        return np.frombuffer(self.d, "<i2", r["b"] - r["a"], self.c[b"smpl"][0] + 2 * r["a"]).astype(np.float64) / 32768


@functools.lru_cache(None)
def _sf(polku):
    return Sf2(polku)


@functools.lru_cache(None)
def _nelin(polku, pankki, ohjelma, nro):
    s = _sf(polku)
    return resample_poly(s.data(s.soitin(pankki, ohjelma)[nro]), 4, 1)


def _lue(x4, kohta):
    """Kuutiollinen luku nelinkertaisesta näytteestä (kohta alkuperäisissä näytteissä)."""
    p = np.clip(kohta * 4, 1, len(x4) - 3)
    i = p.astype(int)
    u = p - i
    a, b, c, d = x4[i - 1], x4[i], x4[i + 1], x4[i + 2]
    return b + .5 * u * (c - a + u * (2 * a - 5 * b + 4 * c - d + u * (3 * (b - c) + d - a)))


def naute(polku, pankki, ohjelma, midi, kesto, taivutus=None, alku=0.):
    """Yksi nuotti SF2-soittimesta. taivutus = puolisävelaskelia ajan funktiona."""
    rs = _sf(polku).soitin(pankki, ohjelma)
    nro = next((i for i, r in enumerate(rs) if r["k"][0] <= midi <= r["k"][1]), min(range(len(rs)), key=lambda i: abs(rs[i]["juuri"] - midi)))
    r = rs[nro]
    x4 = _nelin(polku, pankki, ohjelma, nro)
    n = int(kesto * SR)
    t = np.arange(n) / SR
    st = midi - r["juuri"] + (taivutus(t) if taivutus else np.zeros(n))
    p = np.concatenate([[0], np.cumsum(2 ** (st / 12) * r["sr"] / SR)[:-1]]) + alku * r["sr"]
    if r["silmukka"]:
        p = np.where(p > r["le"], r["ls"] + (p - r["ls"]) % max(1, r["le"] - r["ls"]), p)
        y = _lue(x4, p)
    else:
        y = np.where(p < len(x4) / 4 - 2, _lue(x4, p), 0)
    return y


# ---------------------------------------------------------------- apu
db = lambda g: 10 ** (g / 20)
hz = lambda m: 440 * 2 ** ((m - 69) / 12)


def suodin(x, laji, f, aste=2):
    return sosfilt(butter(aste, np.array(f) / (SR / 2), laji, output="sos"), x, axis=0)


def hylly(x, f, g, yla=True):
    """Hyllykorjaus: nostaa tai laskee ylä- tai alapäätä g desibeliä."""
    y = suodin(x, "high" if yla else "low", f, 1)
    return x + (db(g) - 1) * y


def huippu(x, f, g, q=1.):
    a, w = 10 ** (g / 40), 2 * np.pi * f / SR
    al = np.sin(w) / (2 * q)
    b = np.array([1 + al * a, -2 * np.cos(w), 1 - al * a])
    c = np.array([1 + al / a, -2 * np.cos(w), 1 - al / a])
    return sosfilt(np.concatenate([b, c])[None] / c[0], x, axis=0)


def vaippa(n, hyokkays, paasto, kesto, taso=1., lasku=0.):
    """Kosketinsoittimen vaippa: nousu, pito (haluttaessa laskeva) ja päästö; kesto = koskettimen painallus (s)."""
    t = np.arange(n) / SR
    y = np.minimum(1, t / max(hyokkays, 1e-4)) * (taso + (1 - taso) * np.exp(-t / max(lasku, 1e-3)))
    k = np.clip((t - kesto) / max(paasto, 1e-3), 0, 1)
    return y * .5 * (1 + np.cos(np.pi * k))


def saro(x, d):
    """Pehmeä särö nelinkertaisella näytetaajuudella (ei laskostu)."""
    y = resample_poly(x, 4, 1, axis=0)
    return resample_poly(np.tanh(y * d) / np.tanh(d), 1, 4, axis=0)


def stereo(x, pan=0.):
    a = (pan + 1) * np.pi / 4
    return np.stack([x * np.cos(a), x * np.sin(a)], 1) * 2 ** .5 if x.ndim == 1 else x * np.array([min(1, 1 - pan), min(1, 1 + pan)])


# ---------------------------------------------------------------- humppabändi
def kotiurku(midi, kesto, voima=1., vibra=.13, kirkas=1., liuku=0.):
    """Halpa kotiurku: jaettu kanttiaalto neljästä jalasta, reipas vibrato, koskettimen naksaus ja pieni kaiutin."""
    n = int((kesto + .08) * SR)
    t = np.arange(n) / SR
    rnd = np.random.default_rng(int(midi * 91 + kesto * 1000))
    cv = vibra * np.sin(2 * np.pi * 6.4 * t + rnd.uniform(0, 6)) * np.minimum(1, t / .12) + liuku * np.exp(-t / .03)
    vaihe = 2 * np.pi * np.cumsum(hz(midi + cv)) / SR
    y = np.zeros(n)
    for jalka, taso in ((.5, .34), (1, 1.), (2, .62), (4, .30), (3, .16)):
        f = hz(midi) * jalka
        for k in range(1, 40):
            if f * k > 15500:
                break
            a = (1 / k if k % 2 else .22 / k) * taso / (1 + (f * k / (3400 * kirkas)) ** 2) ** .5
            if a > .0015:
                y += a * np.sin(k * jalka * vaihe + k * .7 * jalka)
    y *= vaippa(n, .004, .028, kesto, .86, .16)
    naks = rnd.normal(0, 1, int(.006 * SR)) * np.exp(-np.arange(int(.006 * SR)) / (.0013 * SR))
    y[:len(naks)] += .28 * naks
    return huippu(suodin(y, "high", 95), 1500, 3, .8) * .34 * voima


def sahkourku(midi, kesto, voima=1., ohjelma=17):
    """Sähkömekaaniset urut (FreePats, CC0). 16 = täysi, 17 = naksuva, 18 = rock."""
    y = naute(FP, 0, ohjelma, midi, kesto + .07)
    return y * vaippa(len(y), .002, .05, kesto) * voima * 1.5


def haitari(midi, kesto, voima=1., palje=0., liuku=0., hyokkays=.016, tyhjenee=0.):
    """Haitari: kaksi kieltä hieman eri vireessä, palkeen isku nuotin alussa. Palauttaa stereon.
    liuku = alkuliu'un puolisävelaskeleet, tyhjenee = montako puolisävelaskelta vire valuu, kun palje loppuu."""
    rnd = np.random.default_rng(int(midi * 57 + kesto * 911))
    out = []
    for sentit, pan, siirto in ((-3, -.35, 0.), (9, .35, .011)):
        f = lambda t, s=sentit: s / 100 + liuku * np.exp(-t / .045) + .02 * np.sin(2 * np.pi * 5.1 * t + s) - tyhjenee * np.clip(t / kesto, 0, 1.2) ** 2
        y = naute(MS, 0, 21, midi, kesto + .09, f, .03 + siirto + rnd.uniform(0, .01))
        out.append(stereo(y, pan))
    y = (out[0] + out[1]) * .5
    t = np.arange(len(y)) / SR
    isku = 1 + .55 * np.exp(-t / .05) + palje * np.sin(np.pi * np.clip(t / max(kesto, .05), 0, 1))
    y *= (vaippa(len(y), hyokkays, .06, kesto) * isku)[:, None]
    # äänite on 22 kHz: yläpää palautetaan säröttämällä 3-9 kHz:n kaistaa ja ottamalla siitä vain uudet yläsävelet
    k = suodin(y, "band", (3000, 9000))
    yla = suodin(saro(k / (np.abs(k).max() + 1e-9), 3.), "high", 9500, 4) * np.abs(k).max()
    return (huippu(y, 2600, 3, .8) + .5 * yla) * 1.9 * voima


def basso(midi, kesto, voima=1., liuku=0., valuu=0.):
    """Sähköbasso vahvistimen läpi: tukeva perussävel ja plektran naksahdus. valuu = liuku nuotin aikana (puolisävelaskelia)."""
    f = lambda t: liuku * np.exp(-t / .06) + valuu * np.clip(t / kesto, 0, 1)
    y = naute(FP, 0, 33, midi, kesto + .06, f)
    y *= vaippa(len(y), .001, .045, kesto)
    y = saro(hylly(y, 110, 3, False) * 2.2, 1.5)
    if midi < 39:  # äänitteen matalimmista sävelistä puuttuu perustaajuus: "hump" tarvitsee sen
        t = np.arange(len(y)) / SR
        st = midi + (f(t) if liuku or valuu else 0)
        y = y + .55 * np.sin(2 * np.pi * np.cumsum(hz(st) * np.ones(len(y))) / SR) * vaippa(len(y), .004, .045, kesto, .6, .15)
    return (huippu(huippu(y, 95, 3, .9), 1900, 5, .8)) * .62 * voima


@functools.lru_cache(None)
def _rumpu(polku):
    x, sr = sf.read(polku, always_2d=True)
    if sr != SR:
        x = resample_poly(x, SR // 100, sr // 100, axis=0)
    x = np.repeat(x, 2, 1) if x.shape[1] == 1 else x[:, :2]
    e = np.abs(x).max(1)
    a = max(0, int(np.argmax(e > e.max() * .04)) - 40)
    return x[a:] / e.max()


_C, _Z = "ColomboAcousticDrumkit/", "rumpf_kit_z01_h2/"
SETTI = {
    "bassorumpu": [_C + "bassdrum-4mics-br-stereo-normal3.flac", _C + "bassdrum-4mics-br-stereo-soft4.flac"],
    "virveli": [_C + "snare-opaque-normal-mic-rimshot6.flac", _C + "snare-opaque-normal-mic-rimshot7.flac"],
    "virveli_pehmea": [_C + "snare-opaque-normal-mic-normal_shot2.flac", _C + "snare-opaque-normal-mic-normal_shot3.flac"],
    "kantti": [_C + "stick-rim-9.flac"],
    "hihat": [_C + "hihat-closed-1.flac", _C + "hihat-closed-4.flac", _C + "hihat-closed-6.flac"],
    "hihat_auki": [_C + "hihat-open-4.flac", _C + "hihat-open-5.flac"],
    "tomi_ala": [_C + "tom-low-1.flac"], "tomi_keski": [_C + "tom-mid-1.flac"], "tomi_yla": [_C + "tom-hi-1.flac"],
    "pelti": [_C + "crash16i__crash1.flac", _C + "crash20i__crash.flac"],
    "kello": [_C + "crash20i__ride-cup1.flac"], "lehmankello": [_Z + "beats_08-32.flac"],
    "taputus": [_Z + "beats_01-26.flac"],
}


def rumpu(nimi, voima=1., kerta=0, kesto=None, vire=0.):
    x = _rumpu(RUMMUT + SETTI[nimi][kerta % len(SETTI[nimi])])
    if vire:
        p = np.arange(int(len(x) / 2 ** (vire / 12)) - 4) * 2 ** (vire / 12)
        x = np.stack([np.interp(p, np.arange(len(x)), x[:, c]) for c in (0, 1)], 1)
    if kesto:
        n = min(len(x), int((kesto + .05) * SR))
        x = x[:n] * vaippa(n, 1e-4, .05, kesto)[:, None]
    return x * voima


# ---------------------------------------------------------------- ysärikoneet
def potku(voima=1., kesto=.3):
    """Eurodancen bassorumpu: nopea sävelpudotus, naksahdus ja särö."""
    n = int(kesto * SR)
    t = np.arange(n) / SR
    f = 47 + 175 * np.exp(-t / .022) + 60 * np.exp(-t / .006)
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / .16) * vaippa(n, .0006, .05, kesto - .05)
    y[:220] += .35 * np.random.default_rng(3).normal(0, 1, 220) * np.exp(-np.arange(220) / 40)
    return saro(y, 2.4) * voima


def konehihat(voima=1., auki=False, kerta=0):
    """Konehihat: kuusi epävireistä kanttiaaltoa ja kohinaa."""
    kesto = .19 if auki else .05
    n = int((kesto + .05) * SR)
    t = np.arange(n) / SR
    y = sum(np.sign(np.sin(2 * np.pi * f * 40 * t + kerta)) for f in (205.3, 304.4, 369.6, 522.7, 540, 800)) / 6
    y = suodin(.5 * y + np.random.default_rng(kerta + 5).normal(0, .5, n), "band", (7200, 19000), 4)
    return y * np.exp(-t / (kesto * .45)) * voima


def konetaputus(voima=1., kerta=0):
    n = int(.26 * SR)
    t = np.arange(n) / SR
    r = np.random.default_rng(11 + kerta)
    v = sum(np.where(t >= s, np.exp(-(t - s) / .0045), 0) for s in (0, .0105, .021)) + np.where(t >= .031, .9 * np.exp(-(t - .031) / .055), 0)
    return np.stack([suodin(r.normal(0, 1, n), "band", (950, 9500)) * v for _ in (0, 1)], 1) * .55 * voima


def _saha(f, n, vaihe=0.):
    """Kaistarajattu saha (polyBLEP) muuttuvalla taajuudella."""
    f = np.broadcast_to(f, n) / SR
    p = (np.cumsum(f) + vaihe) % 1
    y = 2 * p - 1
    a, b = p < f, p > 1 - f
    u = p[a] / f[a]
    y[a] -= u + u - u * u - 1
    u = (p[b] - 1) / f[b]
    y[b] -= u * u + u + u + 1
    return y


def _pyyhky(x, fc, q=1.):
    """Alipäästö, jonka rajataajuus liikkuu (tilamuuttujasuodin)."""
    g = np.tan(np.pi * np.clip(fc, 20, 19000) / SR)
    k, a, b, y = 1 / q, 0., 0., np.empty_like(x)
    a1 = 1 / (1 + g * (g + k))
    for i in range(len(x)):
        v3 = x[i] - b
        v1 = a1[i] * a + g[i] * a1[i] * v3
        v2 = b + g[i] * v1
        a, b = 2 * v1 - a, 2 * v2 - b
        y[i] = v2
    return y


def saha(midi, kesto, voima=1., avaus=5200, pohja=900, lasku=.16, liuku=0.):
    """Leveä sahasyntikka (Eurodance-riffi): seitsemän epävireistä sahaa stereona ja sulkeutuva suodin."""
    n = int((kesto + .09) * SR)
    t = np.arange(n) / SR
    r = np.random.default_rng(int(midi * 13))
    k = np.zeros((n, 2))
    for i, s in enumerate((-19, -11, -5, 0, 6, 12, 18)):
        y = _saha(hz(midi + s / 100 + liuku * np.exp(-t / .05)), n, r.random())
        k += stereo(y, (-.9, .7, -.5, 0, .5, -.7, .9)[i])
    fc = pohja + avaus * np.exp(-t / lasku)
    k = np.stack([_pyyhky(k[:, c], fc, .9) for c in (0, 1)], 1)
    return k * vaippa(n, .002, .07, kesto)[:, None] * .11 * voima


def urkubasso(midi, kesto, voima=1.):
    """Ysärihousen urkubasso: kaksi siniaaltoa ja lyhyt naksu."""
    n = int((kesto + .05) * SR)
    t = np.arange(n) / SR
    f = hz(midi)
    y = np.sin(2 * np.pi * f * t) + .55 * np.sin(4 * np.pi * f * t) * np.exp(-t / .12) + .5 * np.sin(6 * np.pi * f * t) * np.exp(-t / .05) + .22 * np.sin(16 * np.pi * f * t) * np.exp(-t / .02)
    return saro(y * vaippa(n, .002, .04, kesto, .7, .1) * .7, 1.3) * .6 * voima


def talopiano(midi, kesto, voima=1.):
    """Kirkas ja litistetty housepiano (FreePats, CC0)."""
    y = naute(FP, 0, 1, midi, kesto + .1)
    y = y * vaippa(len(y), .001, .08, kesto) * 3
    return huippu(hylly(saro(y, 1.8), 2500, 6), 350, -4) * .55 * voima


def orkesteri(midi, voima=1.):
    """Orkesteri-isku, 90-luvun samplerien vakioääni (MuseScore General, MIT)."""
    y = naute(MS, 0, 55, midi, .85)
    return y * vaippa(len(y), .001, .1, .74) * voima


def rave(midi, kesto, voima=1., liuku=-5.):
    """Rave-torvi (hoover): alhaalta liukuva epävireinen pulssisaha."""
    n = int((kesto + .12) * SR)
    t = np.arange(n) / SR
    st = liuku * np.exp(-t / .07) - 7 * np.clip((t - kesto) / .12, 0, 1) ** 2
    k = np.zeros((n, 2))
    for s, o, p in ((-14, 0, -.7), (13, 0, .7), (0, 0, 0), (-7, -12, -.3), (8, -12, .3), (4, 12, 0)):
        k += stereo(_saha(hz(midi + o + s / 100 + st + .12 * np.sin(2 * np.pi * 5.6 * t + s)), n, abs(s) / 20), p) * (.45 if o == 12 else 1)
    return suodin(saro(k * .22, 1.6), "low", 8500) * vaippa(n, .006, .1, kesto)[:, None] * .5 * voima


def kannykka(midi, kesto, voima=1.):
    """90-luvun kännykän soittoääni: yksiääninen kanttiaalto pienestä kaiuttimesta."""
    n = int((kesto + .012) * SR)
    t = np.arange(n) / SR
    f = hz(midi)
    y = sum(np.sin(2 * np.pi * f * k * t) / k for k in range(1, 16, 2) if f * k < 16000)
    return huippu(suodin(y * vaippa(n, .0015, .01, kesto), "high", 700), 3100, 6, 1.4) * .4 * voima


# ---------------------------------------------------------------- miksaus
@functools.lru_cache(None)
def _sali():
    """Pienen tanssisalin vaste: varhaiset heijastukset ja lyhyt häntä."""
    n = int(.42 * SR)
    r = np.random.default_rng(1996)
    t = np.arange(n) / SR
    h = np.zeros((n, 2))
    for ms, g in ((7.3, .5), (11.9, .42), (17.1, .36), (22.7, .3), (29.9, .24), (37.7, .18)):
        for c in (0, 1):
            h[int((ms + c * 1.7) * SR / 1000), c] += g * (1 if r.random() > .3 else -1)
    h += r.normal(0, 1, (n, 2)) * (np.exp(-t / .052) * np.minimum(1, t / .012))[:, None] * .05
    return suodin(suodin(h, "high", 220), "low", 7000)


def humala(x, syvyys=.5, tahti=.9, kiihtyy=False):
    """Väsynyt nauhuri tai soittaja: vire ja tempo huojuvat (puolisävelaskelia)."""
    n = len(x)
    t = np.arange(n) / SR
    k = np.clip(t / t[-1], 0, 1) if kiihtyy else 1.
    p = np.cumsum(2 ** (syvyys * k * np.sin(2 * np.pi * tahti * t) / 12))
    p = np.clip(p - p[0], 0, n - 1)
    return np.stack([np.interp(p, np.arange(n), x[:, c]) for c in range(2)], 1)


class Keikka:
    """Yksi otto: soittimet omille raidoilleen, lopuksi sali, liima ja rajoitin."""

    def __init__(self, bpm=140, siemen=1, svengi=0., hidastuu=0.):
        self.b, self.r, self.raidat, self.svengi = 60 / bpm, np.random.default_rng(siemen), {}, svengi
        self.hidastuu = hidastuu  # osuus, jolla isku pitenee joka iskulla (bändi hyytyy)

    def aika(self, isku):
        """Iskut sekunneiksi; svengi viivästää takapotkun kahdeksasosaa."""
        k = isku % 1
        isku = isku + (self.svengi / 6 if abs(k - .5) < .01 else 0)
        return (isku + self.hidastuu * isku ** 2) * self.b

    def soita(self, raita, isku, x, taso=0., pan=0., inhimillinen=.004):
        a = int(max(0, self.aika(isku) + self.r.normal(0, inhimillinen) * (isku > 0)) * SR)
        self.raidat.setdefault(raita, []).append((a, stereo(x, pan) * db(taso)))

    def raita(self, nimi, n):
        y = np.zeros((n, 2))
        for a, x in self.raidat.get(nimi, []):
            e = min(n, a + len(x))
            if e > a:
                y[a:e] += x[:e - a]
        return y

    # Raitojen äänekkyys toisiinsa nähden (LUFS, laulu = johtava soitin)
    SEKOITUS = dict(laulu=0, laulu2=-3, pah=-6, pah2=-8, basso=-3.5, bassorumpu=-7, virveli=-6, kantti=-9, hihat=-11, pelti=-8, tomi=-7,
                    kello=-9, huuto=0, solo=0, potku=-4.5, taputus=-6, konehihat=-11, matto=-9, isku=-1)

    def valmis(self, kesto=None, sali=.22, tasot=None, liima=1.25, kirkas=4.5):
        n = int(kesto * SR) if kesto else max(a + len(x) for v in self.raidat.values() for a, x in v) + int(.3 * SR)
        kuiva, marka = np.zeros((n, 2)), np.zeros((n, 2))
        for k in self.raidat:
            y = self.raita(k, n)
            y *= db(self.SEKOITUS.get(k, -6) - (4 if k == "pah" and "potku" in self.raidat else 0) + (tasot or {}).get(k, 0) - max(-60, lufs(y)))
            kuiva += y
            marka += y * (.25 if k in ("basso", "potku") else 1)
        y = kuiva + sali * fftconvolve(marka, _sali(), axes=0)[:n]
        y = hylly(suodin(y, "high", 32), 3800, kirkas)  # yläpää pelin omien biisien tasolle
        y = saro(y / (np.abs(y).max() + 1e-9), liima)
        h = int(min(.06, n / SR / 4) * SR)
        y[-h:] *= (.5 + .5 * np.cos(np.linspace(0, np.pi, h)))[:, None]
        return y


# ---------------------------------------------------------------- äänekkyys
def _k(x):
    y = sosfilt([[1.53090959, -2.65116903, 1.16916686, 1, -1.66363794, .71238065]], x, axis=0)
    return sosfilt([[1, -2, 1, 1, -1.98916967, .98919159]], y, axis=0)


def lufs(x, ikkuna=.4):
    """Suurin hetkellinen äänekkyys (BS.1770, 400 ms); lyhyt ääni täydennetään hiljaisuudella."""
    y = _k(np.concatenate([np.zeros((int(.2 * SR), 2)), x, np.zeros((int(.4 * SR), 2))])) ** 2
    c = np.cumsum(np.concatenate([[0], y.sum(1)]))
    w = int(ikkuna * SR)
    return -.691 + 10 * np.log10(((c[w:] - c[:-w]) / w).max() + 1e-12)


def huipputaso(x):
    return 20 * np.log10(np.abs(resample_poly(x, 4, 1, axis=0)).max() + 1e-12)


def taso(x, tavoite, katto=-1.):
    """Säätää äänekkyyden tavoitteeseen; jos huiput eivät mahdu, ne rajoitetaan pehmeästi."""
    y = x * db(tavoite - lufs(x))
    for _ in range(4):
        if huipputaso(y) <= katto:
            break
        raja = db(katto) * .97
        e = np.abs(y).max(1)
        g = np.minimum(1, raja / np.maximum(e, 1e-9))
        w = int(.0025 * SR)
        g = np.array([g[max(0, i - w):i + w].min() for i in range(0, len(g), 8)]).repeat(8)[:len(g)]
        g = np.convolve(np.pad(g, w, "edge"), np.hanning(2 * w + 1) / np.hanning(2 * w + 1).sum(), "valid")
        y = y * g[:len(y), None]
        y *= db(min(0., tavoite - lufs(y)) if lufs(y) > tavoite else min(.8, tavoite - lufs(y)))
    p = huipputaso(y)
    return y * db(min(0., katto - p))
