"""Leikkaustyökalut efektien rakentamiseen (rakenna_efektit.py): purku, häivytys, saumaton silmukka, kierrosluvun tasaus,
askelten erottelu, tason sovitus ja kirjoitus. Ääni on taulukossa muodossa (näytteet, kanavat), 48 kHz."""
import math
import re
import subprocess

import numpy as np

SR = 48000


def ff(args, inp=None):
    cmd = ["ffmpeg", "-hide_banner", "-v", "error"] + (["-nostdin"] if inp is None else []) + args
    return subprocess.run(cmd, input=inp, capture_output=True, check=True).stdout


def kanavat(f):
    r = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "a:0", "-show_entries", "stream=channels", "-of", "csv=p=0", f],
                       capture_output=True, text=True, check=True)
    return int(r.stdout.strip().split("\n")[0].strip(","))


def pura(f, a, b, hp=0):
    """Tiedoston kohta a–b (s) 48 kHz:nä. Alkuun luetaan hieman ylimääräistä, ettei ylipäästön alkuheilahdus jää mukaan."""
    c = min(2, kanavat(f))
    e = min(a, 0.5)
    x = ff(["-ss", "%.4f" % (a - e), "-t", "%.4f" % (b - a + e), "-i", f, "-vn"] + (["-af", "highpass=f=%d:p=2" % hp] if hp else []) +
           ["-ac", str(c), "-ar", str(SR), "-f", "f32le", "-"])
    x = np.frombuffer(x, np.float32).reshape(-1, c).astype(np.float64)[int(e * SR):]
    x = x - x.mean(0)
    if c == 2:  # lähes mono: yksi kanava riittää
        s, m = (x[:, 0] - x[:, 1]) / 2, (x[:, 0] + x[:, 1]) / 2
        if (s ** 2).mean() < 1e-5 * (m ** 2).mean():
            x = m[:, None]
    return x


def hiipu(x, i, o):
    x = x.copy()
    n, m = min(int(i * SR), len(x) // 2), min(int(o * SR), len(x) // 2)
    if n:
        x[:n] *= (np.sin(np.linspace(0, math.pi / 2, n)) ** 2)[:, None]
    if m:
        x[-m:] *= (np.cos(np.linspace(0, math.pi / 2, m)) ** 2)[:, None]
    return x


def taso(x):
    """(integroitu, suurin 400 ms:n hetkellinen, true peak), ffmpeg ebur128."""
    c = x.shape[1]
    y = x if c == 2 else np.repeat(x, 2, 1)  # Godot soittaa monon molempiin kanaviin
    p = np.vstack([np.zeros((SR // 2, 2)), y, np.zeros((SR // 2, 2))]).astype(np.float32)
    r = subprocess.run(["ffmpeg", "-hide_banner", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-af", "ebur128=peak=true",
                        "-f", "null", "-"], input=p.tobytes(), capture_output=True).stderr.decode()
    mm = max([float(v) for v in re.findall(r" M:\s*(-?[\d.]+)", r)] or [-70.0])
    tp = re.findall(r"Peak:\s+(-?[\d.]+|-inf) dBFS", r)[-1]
    return float(re.findall(r"I:\s+(-?[\d.]+) LUFS", r)[-1]), mm, -99.0 if tp == "-inf" else float(tp)


def rajoita(x):
    c = x.shape[1]
    y = ff(["-f", "f32le", "-ar", str(SR), "-ac", str(c), "-i", "-", "-af",
            "aresample=192000,alimiter=limit=0.84:attack=4:release=60:level=disabled:latency=1,aresample=48000", "-f", "f32le", "-"],
           x.astype(np.float32).tobytes())
    return np.frombuffer(y, np.float32).reshape(-1, c).astype(np.float64)


def sovita(x, tavoite, pitka, raja=4.0):
    """Taso tavoitteeseen (LUFS; pitkä = integroitu, lyhyt = hetkellinen), huippu enintään -1,2 dBTP. Yksittäisiä
    piikkejä rajoitetaan enintään `raja` dB; loppu jää hiljaisemmaksi, ei särölle."""
    i, m, tp = taso(x)
    g = tavoite - (i if pitka else m)
    yli = tp + g + 1.2
    if yli <= 0:
        return x * 10 ** (g / 20), 0.0
    lim = min(yli, raja)
    y = rajoita(x * 10 ** ((g - yli + lim) / 20))
    tp = taso(y)[2]
    return (y * 10 ** ((-1.2 - tp) / 20) if tp > -1.2 else y), lim


def _kohdista(a, b, haku):
    """Siirto 0..haku näytettä, jolla b:n alku vastaa parhaiten a:ta (normalisoitu korrelaatio), ja korrelaatio."""
    a, b = a.mean(1), b.mean(1)
    n = len(a)
    L = 1 << int(math.ceil(math.log2(len(b) + n)))
    cc = np.fft.irfft(np.fft.rfft(b, L) * np.conj(np.fft.rfft(a, L)), L)[:haku + 1]
    e = np.concatenate([[0.0], np.cumsum(b ** 2)])
    nb = np.sqrt(e[n:n + haku + 1] - e[:haku + 1])
    r = cc[:len(nb)] / (nb * math.sqrt((a ** 2).sum()) + 1e-12)
    k = int(np.argmax(r))
    return k, float(np.clip(r[k], 0.0, 1.0))


def _risti(tail, head, r):
    """Ristiinhäivytys, jonka teho pysyy tasaisena, kun osien korrelaatio on r."""
    t = np.linspace(0, 1, len(tail))
    g1, g2 = np.cos(t * math.pi / 2), np.sin(t * math.pi / 2)
    n = 1.0 / np.sqrt(g1 ** 2 + g2 ** 2 + 2 * r * g1 * g2)
    return tail * (g1 * n)[:, None] + head * (g2 * n)[:, None]


def liita(osat, risti=0.08, haku=0.05):
    """Osat peräkkäin vaihe kohdistettuna: seuraavan alku siirretään samaan vaiheeseen kuin edellisen loppu."""
    y = osat[0]
    c, h = int(risti * SR), int(haku * SR)
    for x in osat[1:]:
        k, r = _kohdista(y[-c:], x[:c + h], h)
        x = x[k:]
        y = np.vstack([y[:-c], _risti(y[-c:], x[:c], r), x[c:]])
    return y


def silmukka(x, risti=0.5, haku=0.06):
    """Saumaton silmukka: loppu häivytetään alkuun samassa vaiheessa. Tulos jatkuu lopusta suoraan alkuun."""
    c, h = int(risti * SR), int(haku * SR)
    assert len(x) > 2 * c + h, "liian lyhyt silmukaksi"
    # Loppupäästä haetaan kohta, joka on samassa vaiheessa kuin alku.
    loppu = x[len(x) - c - h:]
    k, r = _kohdista(x[:c], loppu, h)
    n = len(x) - c - h + k + c
    y = np.vstack([x[c:n - c], _risti(x[n - c:n], x[:c], r)])
    return y, r


def tasaa(x, opas, kohde=None, leveys=0.06, lohko=9600, askel=480):
    """Kierrosluvun tasaus: kiihtyvä tai huojuva moottori venytetään vakiokierroksiin. `opas` on spektristä luettu yhden
    selvän sävelen likimääräinen kulku [(s, Hz), ...] osan alusta; tarkka kulku haetaan sen ympäriltä (± leveys) Viterbillä.
    Sävel asettuu taajuudelle `kohde` (oletus mediaani). Palauttaa äänen ja sävelen taajuuden."""
    m = np.pad(x.mean(1), (lohko // 2, lohko // 2), "reflect")
    n = (len(m) - lohko) // askel + 1
    w = np.hanning(lohko)
    S = np.abs(np.fft.rfft(np.stack([m[i * askel:i * askel + lohko] * w for i in range(n)]), lohko * 4, axis=1))
    fr = np.arange(S.shape[1]) * SR / (lohko * 4)
    g = np.interp(np.arange(n) * askel / SR, [o[0] for o in opas], [o[1] for o in opas])
    q = np.linspace(1 - leveys, 1 + leveys, 121)
    C = np.stack([np.log(np.interp(f * q, fr, r) + 1e-9) for f, r in zip(g, S)])
    C -= C.mean(1, keepdims=True)
    ero = np.abs(np.arange(121)[:, None] - np.arange(121)[None, :])
    hinta = np.where(ero > 8, 1e9, ero * 0.06)
    D, P = [C[0]], []
    for i in range(1, n):
        v = D[-1][None, :] - hinta
        P.append(v.argmax(1))
        D.append(v.max(1) + C[i])
    s = int(np.argmax(D[-1]))
    polku = [s]
    for p in P[::-1]:
        s = int(p[s])
        polku.append(s)
    f0 = g * q[np.array(polku[::-1])]
    k = np.hanning(9)
    f0 = np.convolve(np.pad(f0, 4, "edge"), k / k.sum(), "valid")
    kohde = kohde or float(np.median(f0))
    s = np.interp(np.arange(len(x)), np.arange(n) * askel, f0 / kohde)
    ulos = np.concatenate([[0.0], np.cumsum(s)])[:-1]  # korkeat kierrokset soitetaan hitaammin
    y = np.interp(np.arange(int(ulos[-1])), ulos, np.arange(len(x)))
    return naytteista(x, y), kohde


def naytteista(x, q):
    """Näytteet murto-osakohdista q (ikkunoitu sinc, 32 pistettä)."""
    i = np.floor(q).astype(int)
    d = q - i
    y = np.zeros((len(q), x.shape[1]))
    N = 16
    X = np.vstack([np.zeros((N, x.shape[1])), x, np.zeros((N + 1, x.shape[1]))])
    for k in range(-N + 1, N + 1):
        u = d - k
        w = np.sinc(u) * np.cos(np.pi * u / (2 * N + 1)) ** 2
        y += X[np.clip(i + k + N, 0, len(X) - 1)] * w[:, None]
    return y


def hidasta(x, k):
    """Soittaa k kertaa hitaammin (k >= 1): korkeat eivät katoa, silmukka pysyy saumattomana (kehämäinen näytteistys)."""
    if abs(k - 1.0) < 1e-6:
        return x
    n = int(round(len(x) * k))
    N = 64
    X = np.vstack([x[-N:], x, x[:N]])
    return naytteista(X, N + np.arange(n) * len(x) / n)


def tasaa_voimakkuus(x, ikkuna=0.6, osuus=1.0):
    """Hidas voimakkuuden vaihtelu pois (ohiajon tai lähestymisen kasvu)."""
    e = (x ** 2).mean(1)
    n = int(ikkuna * SR)
    k = np.hanning(n)
    L = 1 << int(math.ceil(math.log2(len(e) + n)))
    p = np.pad(e, (n // 2, n - n // 2 - 1), "reflect")
    L = 1 << int(math.ceil(math.log2(len(p) + n)))
    s = np.fft.irfft(np.fft.rfft(p, L) * np.fft.rfft(k / k.sum(), L), L)[n - 1:n - 1 + len(e)]
    s = np.sqrt(np.maximum(s, 1e-12))
    return x * ((np.median(s) / s) ** osuus)[:, None]


def alku(x, kynnys=0.03, ennen=0.012):
    """Hiljaisuus pois kertaäänen alusta: ääni kuuluu heti, kun peli sen soittaa."""
    e = verho(x)
    return x[max(0, int(np.argmax(e > kynnys * e.max())) - int(ennen * SR)):]


def verho(x, ms=8):
    e = np.abs(x).max(1)
    n = int(ms * SR / 1000)
    return np.sqrt(np.convolve(e ** 2, np.ones(n) / n, "same"))


def erottele(x, vali=0.3, maara=8, pisin=0.65, ennen=0.02, kynnys=0.25, taustan_yli=2.2, hp=700.0):
    """Yksittäiset iskut (askeleet, vasaranlyönnit) jatkuvasta äänitteestä: isku alkaa verhokäyrän noususta, loppuu kun ääni
    vaimenee taustaan tai seuraava alkaa. Palauttaa `maara` iskua, joiden voimakkuus on lähinnä mediaania."""
    e = verho(x)
    h = SR // 1000
    env = e[::h]  # 1 ms
    nousu = np.maximum(0, env[5:] - env[:-5])
    huiput = []
    for i in np.argsort(-env):
        if env[i] < kynnys * np.percentile(env, 99.5):
            break
        if all(abs(i - j) > vali * 1000 for j in huiput):
            huiput.append(int(i))
    huiput.sort()
    pohja = np.percentile(env, 12)
    osat = []
    for n, p in enumerate(huiput):
        a = p
        alaraja = max(pohja * 1.6, env[p] * 0.06)
        while a > 0 and p - a < 160 and (env[a] > alaraja or env[max(0, a - 12)] > alaraja):
            a -= 1
        a = max(0, a - int(ennen * 1000))
        if n and a < huiput[n - 1] + 90:
            a = huiput[n - 1] + 90
        seur = huiput[n + 1] - 60 if n + 1 < len(huiput) else len(env)
        b = p
        while b < min(seur, a + int(pisin * 1000)) and (env[b] > pohja * taustan_yli or b - p < 90 or env[b:b + 60].max() > pohja * taustan_yli):
            b += 1
        b = min(b + 50, seur, len(env), a + int(pisin * 1000))
        if b - a < 90 or p - a > 200:
            continue
        osat.append((a, b, float(env[p])))
    med = np.median([o[2] for o in osat])
    osat.sort(key=lambda o: abs(math.log(o[2] / med)))
    osat = sorted(osat[:maara])
    return [hiipu(x[a * h:b * h], 0.004, min(0.12, (b - a) / 1000 * 0.45)) for a, b, _ in osat], [(a / 1000, b / 1000) for a, b, _ in osat]


def kirjoita(x, polku, laatu=8):
    c = x.shape[1]
    ff(["-f", "f32le", "-ar", str(SR), "-ac", str(c), "-i", "-", "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact",
        "-c:a", "libvorbis", "-q:a", str(laatu), "-y", polku], np.clip(x, -1, 1).astype(np.float32).tobytes())
