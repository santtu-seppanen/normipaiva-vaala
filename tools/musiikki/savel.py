"""Pysyykö laulu kirjoitetussa sävelmässä: savel.py <wav> <biisi.abc> <bpm> <ylennykset, esim. F tai FC> <alku> <loppu>
Erottaa laulun (Demucs), mittaa sävelkorkeuden ja etsii parhaan kohdistuksen nuottiin (aika, tempo ±2 %, sävellaji)."""
import sys, re, numpy as np
from karheus import laulu
w, js, bpm, yl, a, b = sys.argv[1], open(sys.argv[2]).read(), float(sys.argv[3]), sys.argv[4], float(sys.argv[5]), float(sys.argv[6])
P = dict(C=0, D=2, E=4, F=5, G=7, A=9, B=11); nuotti = []  # sävel (tai -1) joka 1/32-nuotille
aani = ""
for r in js.split("\n"):  # vain lauluäänen (V: Vocal) nuottirivit ilman sointuja
    if r.startswith("V:"): aani = r.split()[1]
    if aani != "Vocal" or re.match(r"[A-Za-z]:|%", r): continue
    for n, m, k in re.findall(r"([A-Ga-gz])([,']*)(\d+)", re.sub(r'"[^"]*"', "", r)):
        p = -1 if n == "z" else 60 + P[n.upper()] + (n.upper() in yl) + 12 * n.islower() + 12 * m.count("'") - 12 * m.count(",")
        nuotti += [p] * int(k)
nuotti = np.array(nuotti); yks = 60 / bpm / 8
v = laulu(w, a, b).mean(1); sr, N, H = 44100, 2048, 882; f0 = []; e = []
for i in range(0, len(v) - N, H):
    y = v[i:i + N] * np.hanning(N); A = np.fft.irfft(np.abs(np.fft.rfft(y, 2 * N)) ** 2)[:N]; W = np.fft.irfft(np.abs(np.fft.rfft(np.hanning(N), 2 * N)) ** 2)[:N]
    r = A / (W / W[0] + 1e-3) / (A[0] + 1e-12); j = 88 + int(r[88:551].argmax())
    for d in (2, 3):  # lyhin jakso, joka on lähes yhtä hyvä: ei oktaavia liian matalalle
        k = round(j / d)
        if k >= 60 and r[k - 1:k + 2].max() > .9 * r[j]: j = k - 1 + int(r[k - 1:k + 2].argmax()); break
    f0.append(69 + 12 * np.log2(sr / j / 440) if r[j] > .75 else np.nan); e.append(np.sqrt((y ** 2).mean()))
f0, e = np.array(f0), np.array(e); f0[e < .25 * np.percentile(e, 90)] = np.nan
t = np.arange(len(f0)) * H / sr; ok = ~np.isnan(f0); paras = (0,)
for tempo in np.arange(.98, 1.021, .005):
    for alku in np.arange(-a - 12, 12, .04):  # nuotin alkuhetki ikkunan alusta
        i = np.floor((t - alku) / yks * tempo).astype(int); hyva = ok & (i >= 0) & (i < len(nuotti)); s = np.where(hyva, nuotti[np.clip(i, 0, len(nuotti) - 1)], -1); m = s >= 0
        if m.sum() < .5 * ok.sum(): continue
        d = (f0 - s)[m]
        for tr in range(12):
            q = (np.abs((d - tr + 6) % 12 - 6) < .7).sum() / ok.sum()
            if q > paras[0]: paras = (q, tempo, a + alku, tr, m.sum() / ok.sum())
rng = np.random.default_rng(1); s = nuotti[nuotti >= 0]; sat = np.mean([(np.abs((f0[ok] - rng.choice(s, ok.sum()) - tr + 6) % 12 - 6) < .7).mean() for tr in range(12)])
print("%s %.0f–%.0f s: laulusta %.0f %% oikealla sävelellä (sattuma n. %.0f %%), alku %.2f s, tempo x%.3f, sävellaji %+d, nuotin kohdalla %.0f %%" % (w.split("/")[-1], a, b, 100 * paras[0], 100 * sat, paras[2], paras[1], paras[3], 100 * paras[4]))
