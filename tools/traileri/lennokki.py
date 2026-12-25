"""Pudotustraileri: Kaisuan lennokintorjunta (docs/kehitys.md "Pudotustraileri"). Kuva ja tekstit jytina.py:n koneistolla.

Raakaotokset kuvaa --scene=jytina --tr-osa=lennokki, lennokki_peli ja lennokki_vaala (tools/traileri/jytina.gd); otosten
ruudut ja pamausten hetket luetaan ajojen lokeista (<osa>.txt: rivit OTOS, PAMAUS, LAUKAUS ja MAAHAN).

Ajo: python3 tools/traileri/lennokki.py <raakakansio> <ulos.mp4>   (tai kaikki: tools/traileri/lennokki.sh)
"""
import os
import re
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor, ThreadPoolExecutor

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import jytina as J  # noqa: E402

RAAKA = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else os.environ["LENNOKKI_RAAKA"]
os.environ["LENNOKKI_RAAKA"] = RAAKA
FPS, SR, B1 = J.FPS, J.SR, J.B1
T1 = 12.6  # pudotus: ensimmäinen laukaus


def b(n):
    return T1 + n * B1


T2 = b(69)  # nimi
T3 = T2 + 5.6
T4 = T3 + 3.8
OTOS, TAPAHTUMA = {}, {}
for osa in ("lennokki", "lennokki_peli", "lennokki_vaala"):
    for r in open(f"{RAAKA}/{osa}.txt", encoding="utf-8", errors="replace"):
        m = re.match(r"OTOS (l_\w+) (\d+) (\d+)", r)
        if m:
            OTOS[m[1]] = (osa, int(m[2]), int(m[3]))
        m = re.match(r"(PAMAUS|LAUKAUS|MAAHAN) (l_\w+) ([\d.]+)", r)
        if m:
            TAPAHTUMA.setdefault(m[2], []).append((m[1], float(m[3])))
J.O.clear()
J.SUB.clear()
J.TEKIJAT = ["Musiikki pelistä:", "\"90s Racer Techno\" – Bogart VGM, OpenGameArt, CC BY 4.0 (lyhennetty ja miksattu)",
             "Kuvattu pelin moottorilla. Lennokit, kerho ja tykki ovat keksittyjä."]
ISKUT = []  # (aika, laji, otos)


def ot(loppu, nimi, viive=0, /, **v):
    """Otos nimi alkaen viive ruutua sen alusta. Tapahtumat lokista: pamaus välähtää, kaikki soivat (ISKUT)."""
    alku = J.O[-1][0] if J.O else 0.0
    if nimi == "":
        J.O.append((loppu, "", 0, 1.0, 540, v))
        return
    osa, a, _ = OTOS[nimi]
    nop, n = v.get("nopeus", 1.0), round((loppu - alku) * FPS)
    if not v.pop("hiljaa", False):
        pam = []
        for laji, t in TAPAHTUMA.get(nimi, []):
            q = round((t * FPS - viive) / nop)
            if 0 <= q < n:
                ISKUT.append((round(alku * FPS) / FPS + q / FPS, laji, nimi))
                if laji == "MAAHAN" or (laji == "PAMAUS" and nimi in ("l_osuma", "l_isku", "l_juhla")):
                    pam.append(q)
        if pam:
            v["pam"] = pam
    J.O.append((loppu, osa, a + viive, v.pop("z", 1.0), v.pop("cy", 540), v))


ot(3.5, "l_taivas", 2)
ot(6.3, "l_rakkarit", 6)
ot(9.1, "l_isanta", 4)
ot(T1, "l_tykki", 16)
ot(b(6), "l_tulitus", 2)
ot(b(13), "l_rinnalla", 1, isku=1)
ot(b(20), "l_osuma", 9, isku=1)
ot(b(24), "l_syoksy", 0)
ot(b(34), "l_isku", 6)
ot(b(36), "", kortti="YKS ALHAALLA.")
ot(b(47), "l_peli", 248, isku=1)
ot(b(53), "l_peli", 402, isku=1)
ot(b(60), "l_juhla", 7, isku=1)
ot(b(63), "", kortti="MUUTEN NE LENTÄVÄT\nVAALAAN.")
ot(T2, "l_vaala", 112, isku=1, z=1.25, cy=560)
ot(T3, "l_isku", 76, nopeus=0.3, nimi=1, hiljaa=True)
ot(T4, "", tekijat=1)
J.SUB += [(0.4, 3.4, "Kaisuan tila, Neittävä. Taivaalla pörisee."), (3.6, 6.2, "Utajärven rakkarit lennättää taas."),
          (6.5, 9.0, "Isäntä: Mää kaivoin ladon alta isävainaan tykin."), (9.4, 12.3, "Isäntä: Ammu nokan ETTEEN!"),
          (b(53.5), b(59.5), "Isäntä: Molemmat alhaalla! Nyt on taas taivas hiljaa.")]


def pala(arg):
    return J.pala(arg)


def aani(ulos):
    rng = np.random.default_rng(96)
    N = int((T4 + .2) * SR)
    mus, teh = np.zeros((N, 2)), np.zeros((N, 2))

    def lis(vay, x, t, d=0.0, pan=0.0, alku=0.0, kesto=None, fi=.004, fo=.03):
        x = x[int(alku * SR):]
        x = (x[:int(kesto * SR)] if kesto else x) * J.db(d) * np.array([min(1, 1 - pan), min(1, 1 + pan)])
        a, o = max(1, int(fi * SR)), max(1, int(fo * SR))
        if len(x) > a + o:
            x[:a] *= np.linspace(0, 1, a)[:, None]
            x[-o:] *= np.linspace(1, 0, o)[:, None]
        s = max(0, int(t * SR))
        x = x[:max(0, N - s)]
        vay[s:s + len(x)] += x

    def silmukka(polku, t0, t1, d, tempo=1.0, pan=0.0, fi=.05, fo=.1):
        x = J.lataa(polku, tempo)
        k = int((t1 - t0) * SR)
        lis(teh, np.tile(x, (k // len(x) + 1, 1))[:k], t0, d, pan, fi=fi, fo=fo)

    def ulvonta(t0, t1, d, p0, p1):
        """Putoavan koneen moottori: korkeus nousee vauhdin mukana."""
        n = int((t1 - t0) * SR)
        x = np.tile(J.lataa("sounds/leikkuri.ogg"), (8, 1))
        idx = np.cumsum(np.linspace(p0, p1, n)) % (len(x) - 2)
        i = idx.astype(int)
        f = (idx - i)[:, None]
        lis(teh, x[i] * (1 - f) + x[i + 1] * f, t0, d, fi=.03, fo=.02)

    racer = J.lataa("music/kuulokkeet/02_90s_Racer_Techno.mp3")
    lis(mus, racer, T1 - 7.0, -1.5, alku=20.65 - 7.0, kesto=7.0, fi=1.5, fo=.01)
    lis(mus, racer, T1, -1.5, alku=20.65, kesto=T3 - T1 + .6, fo=2.2)
    # Alku: kesäilta ja pörinä, joka lähestyy
    silmukka("sounds/tausta_kesailta_1.ogg", 0, 9.4, 1, fi=.5, fo=1.0)
    silmukka("sounds/leikkuri.ogg", 0, 3.5, -5, 1.45, fi=2.0)
    silmukka("sounds/leikkuri.ogg", 3.5, 9.1, -14, 1.5)
    lis(teh, J.lataa("sounds/lintu_lokki.ogg"), 1.2, -12, kesto=2.0, fo=.4)
    for k in range(7):
        lis(teh, J.lataa(f"sounds/rattle_{k % 5}.ogg", .8), 9.5 + k * .36, -9, pan=.3)
    lis(teh, J.lataa("sounds/haulikko_lataus_0.ogg", .75), 11.3, 1)
    lis(teh, J.nousu(3.0, rng), T1 - 3.02, -13)
    # Lennot
    silmukka("sounds/leikkuri.ogg", b(6), b(13), 0, 1.5)
    osuma = next(t for t, l, o in ISKUT if o == "l_osuma")
    silmukka("sounds/leikkuri.ogg", b(13), osuma, 0, 1.5)
    ulvonta(osuma, b(20), -2, 1.2, 1.0)
    isku = next(t for t, l, o in ISKUT if o == "l_isku")
    ulvonta(b(20), isku, 1, 1.5, 3.0)
    ulvonta(b(36), b(47), -7, 1.4, 2.6)
    silmukka("sounds/leikkuri.ogg", b(63), T2, -1, 1.5)
    silmukka("sounds/tausta_kyla.ogg", b(63), T2, 0)
    # Laukaukset, ilmapamaukset ja maahanisut lokin hetkinä
    for t, laji, o in ISKUT:
        if laji == "LAUKAUS":
            lis(teh, J.lataa("sounds/haulikko.ogg", .62), t, 0)
            lis(teh, J.jyrahdys(1.1, .5, rng), t, -4)
        elif o == "l_vaala":
            lis(teh, J.lataa("sounds/body_fall.ogg", .9), t, 4)
            lis(teh, J.lataa("sounds/cloth.ogg", .7), t, 2)
        elif o == "l_juhla" or o == "l_isku" or laji == "MAAHAN":
            lis(teh, J.jyrahdys(3.8, 1.6, rng), t, 0)
            lis(teh, J.lataa("sounds/shotgun.wav", .5), t, -5)
            for k in range(8):
                lis(teh, J.lataa(f"sounds/halko_{k % 3}.ogg", .75 + .06 * k), t + .3 + rng.random() * 1.8, -13, pan=rng.uniform(-.7, .7))
        else:
            lis(teh, J.jyrahdys(1.7, .7, rng), t, -3 if o != "l_osuma" else 0, pan=rng.uniform(-.4, .4))
    t0 = 0.0
    for loppu, lahde, a, z, cy, v in J.O:
        if v.get("isku"):
            lis(teh, J.humahdus(rng), t0 - .24, -17)
        if "kortti" in v:
            lis(teh, J.jyrahdys(1.3, .6, rng), t0, -4)
            lis(teh, J.lataa("sounds/vasara_metalli_2.ogg", .5), t0, -5)
        t0 = loppu
    lis(teh, J.jyrahdys(3.6, 1.5, rng), T2, 0)
    lis(teh, J.jyrahdys(1.8, .8, rng), T2 + round(4 * J.B2 * FPS) / FPS, -3)
    lis(teh, J.lataa("sounds/korppi_0.ogg"), T3 + .9, -9)

    k = 240

    def verho(x, lasku):
        e = np.abs(x).max(1)[:len(x) // k * k].reshape(-1, k).max(1)
        o, y, c = np.zeros(len(e)), 0.0, np.exp(-k / SR / lasku)
        for i, q in enumerate(e):
            y = max(q, y * c)
            o[i] = y
        return np.interp(np.arange(len(x)), np.arange(len(e)) * k + k / 2, o)

    mus *= 1 - .5 * np.clip((verho(teh, .35) - .35) / .5, 0, 1)[:, None]
    mix = (mus * .95 + teh * .72) * J.db(1.5)
    e = np.abs(mix).max(1)
    e = np.pad(e, (0, k - len(e) % k)).reshape(-1, k).max(1)
    g = np.minimum(1, J.db(-1.5) / np.maximum(e, 1e-6))
    g = np.minimum.reduce([np.roll(g, s) for s in (-2, -1, 0, 1)])
    for i in range(1, len(g)):
        g[i] = min(g[i], g[i - 1] + .012)
    mix *= np.interp(np.arange(N), np.arange(len(g)) * k + k / 2, g)[:, None]
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", "48000", "-ac", "2", "-i", "-", "-af",
                    "alimiter=limit=0.74:level=disabled:attack=2", "-c:a", "pcm_s24le", ulos], input=mix.astype("f4").tobytes(), check=True)


def main():
    ulos, tmp = sys.argv[2], os.path.join(RAAKA, "leikkaus")
    os.makedirs(tmp, exist_ok=True)
    tyot, r = [], 0
    for i, o in enumerate(J.O):
        r1 = round(o[0] * FPS)
        tyot.append((i, r, r1, RAAKA, tmp))
        r = r1
    with ThreadPoolExecutor(1) as saie, ProcessPoolExecutor(8) as e:
        a = saie.submit(aani, f"{tmp}/aani.wav")
        palat = list(e.map(pala, tyot))
        a.result()
    with open(f"{tmp}/lista.txt", "w") as f:
        f.writelines(f"file '{p}'\n" for p in palat)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", f"{tmp}/lista.txt", "-i", f"{tmp}/aani.wav", "-map", "0:v",
                    "-map", "1:a", "-c:v", "libx264", "-preset", "medium", "-crf", "17", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "320k",
                    "-movflags", "+faststart", "-t", f"{r / FPS:.3f}", ulos], check=True)
    print(f"lennokki: {ulos} ({r / FPS:.1f} s, {len(J.O)} otosta)")


if __name__ == "__main__":
    main()
