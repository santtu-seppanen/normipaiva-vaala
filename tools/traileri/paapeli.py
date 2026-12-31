"""Paapelin esittelyvideon leikkaus: otokset (paapeli.gd) vuorokauden järjestyksessä, ristihäivytykset, tekstit ja ääni.

Otosten ruudut luetaan ajojen lokeista (<osa>.txt: rivit OTOS). Musiikki on pelin tunnusbiisi, alla linnut ja nuotion ääni
(pelin omat äänet).

Ajo: python3 tools/traileri/paapeli.py <raakakansio> <ulos.mp4> [--vain-tekstit]   (tai kaikki: tools/traileri/paapeli.sh)
"""
import glob
import os
import re
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

JUURI = os.path.abspath(os.path.join(os.path.dirname(__file__), "../.."))
RAAKA, ULOS = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2])
FPS, HAIVE = 30, 0.7
L, K = 1920, 1080

# [otos, teksti, tarkenne]: tyhjä = ei tekstiä
LISTA = [
    ("aamu", "PAAPELI", "Mökkiranta, piha ja metsä uusittuna"),
    ("jarvi", "Oikea metsä", "Puut on istutettu laserkeilauksen mukaan"),
    ("mokki", "Mökki", "Lautaseinät, räystäät, kuisti ja ikkunat uusiksi"),
    ("kuisti", "", ""),
    ("ilma", "Koko piha", "Maasto Maanmittauslaitoksen korkeusmallista"),
    ("nurmi", "Nurmikko kasvaa", "Ja joku sen joutuu ajamaan"),
    ("metsa", "Uudet puut", "Männyt, kuuset ja koivut"),
    ("terva", "Tervahauta", "Metsän puolella"),
    ("tie", "Mopolla perille", ""),
    ("savusauna", "Savusauna", "Hirttä ja nokea"),
    ("huussi", "Huussi", ""),
    ("halot", "Kesäkeittiö", "Savustin, halot ja kottikärryt"),
    ("nuotio", "Ilta nuotiolla", "Ja palju ihan vieressä"),
    ("loppu", "Normipäivä", "Maasto, puut ja kartta: Maanmittauslaitos ja Luonnonvarakeskus (CC BY 4.0), © OpenStreetMap"),
]


def fontti(nimet, koko):
    for n in nimet:
        for p in glob.glob(f"/usr/share/fonts/**/{n}", recursive=True) + glob.glob(f"/System/Library/Fonts/**/{n}", recursive=True):
            return ImageFont.truetype(p, koko)
    raise SystemExit(f"fonttia ei löydy: {nimet}")


ISO = ["InterDisplay-SemiBold.*", "HelveticaNeue.ttc", "LiberationSans-Bold.ttf"]
PIENI = ["Inter-Medium.*", "Inter-Regular.*", "HelveticaNeue.ttc", "LiberationSans-Regular.ttf"]


def rivi(d, xy, teksti, f, harva=0.0, vari=(255, 255, 255, 255)):
    x, y = xy
    if harva == 0:
        d.text((x, y), teksti, font=f, fill=vari, anchor="ls")
        return
    for m in teksti:
        d.text((x, y), m, font=f, fill=vari, anchor="ls")
        x += f.getlength(m) + harva


def tekstikuva(polku, otsikko, tarkenne, alku):
    kuva = Image.new("RGBA", (L, K), (0, 0, 0, 0))
    d = ImageDraw.Draw(kuva)
    if alku:
        rivi(d, (110, 880), otsikko, fontti(ISO, 130), 16)
        rivi(d, (118, 950), tarkenne, fontti(PIENI, 42))
    else:
        rivi(d, (110, 930 if tarkenne else 965), otsikko, fontti(ISO, 66))
        if tarkenne:
            rivi(d, (112, 984), tarkenne, fontti(PIENI, 34), 0, (255, 255, 255, 235))
    # Pehmeä varjo tekstin alle: luettava taivasta ja hiekkaa vasten ilman laatikkoa.
    varjo = Image.new("RGBA", (L, K), (0, 0, 0, 0))
    varjo.putalpha(kuva.getchannel("A").filter(ImageFilter.GaussianBlur(14)).point(lambda v: min(255, round(v * 1.9))))
    ohut = Image.new("RGBA", (L, K), (0, 0, 0, 0))
    ohut.putalpha(kuva.getchannel("A").filter(ImageFilter.GaussianBlur(3)).point(lambda v: round(v * 0.75)))
    Image.alpha_composite(Image.alpha_composite(varjo, ohut), kuva).save(polku)


otokset = {}
for loki in sorted(glob.glob(f"{RAAKA}/*.txt")):
    for r in open(loki, encoding="utf-8", errors="replace"):
        m = re.match(r"OTOS (\w+) (\d+) (\d+)", r)
        if m:
            otokset[m[1]] = (loki[:-4] + ".avi", int(m[2]), int(m[3]))
puuttuu = [o for o, _, _ in LISTA if o not in otokset]
os.makedirs(f"{RAAKA}/tekstit", exist_ok=True)
for n, (o, a, b) in enumerate(LISTA):
    if a:
        tekstikuva(f"{RAAKA}/tekstit/{o}.png", a, b, n == 0)
if "--vain-tekstit" in sys.argv:
    sys.exit()
if puuttuu:
    raise SystemExit(f"otoksia puuttuu: {puuttuu}")

syotteet, suodin, kesto, alku = [], [], [], [0.0]
for o, _, _ in LISTA:
    avi, a, b = otokset[o]
    kesto.append((b - a) / FPS)
    syotteet += ["-ss", f"{(a - 0.5) / FPS:.4f}", "-t", f"{kesto[-1] + 2 / FPS:.4f}", "-i", avi]
nk = len(LISTA)
for i in range(nk):
    suodin.append(f"[{i}:v]setpts=N/{FPS}/TB,trim=end_frame={round(kesto[i] * FPS)},fps={FPS},scale={L}:{K}:flags=lanczos,format=yuv420p,settb=1/{FPS}[v{i}]")
nimi = "v0"
for i in range(1, nk):
    alku.append(alku[-1] + kesto[i - 1] - HAIVE)
    suodin.append(f"[{nimi}][v{i}]xfade=transition=fade:duration={HAIVE}:offset={alku[i]:.4f}[x{i}]")
    nimi = f"x{i}"
pituus = alku[-1] + kesto[-1]
for i, (o, a, _) in enumerate(LISTA):
    if not a:
        continue
    t0 = alku[i] + (1.2 if i == 0 else 0.9)
    t1 = min(alku[i] + kesto[i] - 0.9, t0 + (5.5 if i in (0, nk - 1) else 4.6))
    syotteet += ["-loop", "1", "-framerate", str(FPS), "-t", f"{t1 - t0 + 0.55:.3f}", "-i", f"{RAAKA}/tekstit/{o}.png"]  # vain näkyvä aika: koko videon mittainen tekstikuva moninkertaisti leikkausajan
    j = syotteet.count("-i") - 1
    suodin.append(f"[{j}:v]format=rgba,fade=t=in:st=0:d=0.5:alpha=1,fade=t=out:st={t1 - t0:.3f}:d=0.5:alpha=1,setpts=PTS+{t0:.3f}/TB[t{i}]")
    suodin.append(f"[{nimi}][t{i}]overlay=enable='between(t,{t0:.3f},{t1 + 0.55:.3f})':eof_action=pass[y{i}]")
    nimi = f"y{i}"
# xfade syö ruudun joka liitoksesta: viimeinen ruutu jatkuu, kunnes kuva on yhtä pitkä kuin ääni.
suodin.append(f"[{nimi}]tpad=stop_mode=clone:stop_duration=1,fade=t=in:st=0:d=0.8,fade=t=out:st={pituus - 1.6:.3f}:d=1.6,format=yuv420p[ulos]")
j = syotteet.count("-i")
aanet = f"{JUURI}/assets/sounds"
syotteet += ["-i", f"{JUURI}/assets/music/normipaiva.mp3", "-stream_loop", "-1", "-i", f"{aanet}/amb_birds.ogg", "-stream_loop", "-1", "-i",
             f"{aanet}/fire_loop.wav", "-i", f"{aanet}/lintu_kuikka.ogg"]
ilta = alku[nk - 2]
suodin += [
    f"[{j}:a]aresample=48000,aformat=channel_layouts=stereo,atrim=0:{pituus:.3f},afade=t=in:d=0.6,afade=t=out:st={pituus - 4:.3f}:d=4,volume=0.8[mu]",
    f"[{j + 1}:a]aresample=48000,aformat=channel_layouts=stereo,atrim=0:{ilta + 1.5:.3f},afade=t=in:d=1.5,afade=t=out:st={ilta - 1:.3f}:d=2.5,volume=0.35[li]",
    f"[{j + 2}:a]aresample=48000,aformat=channel_layouts=stereo,atrim=0:{pituus - ilta:.3f},afade=t=in:d=1.2,afade=t=out:st={pituus - ilta - 2:.3f}:d=2,volume=0.6,"
    f"adelay={round(ilta * 1000)}:all=1[tu]",
    f"[{j + 3}:a]aresample=48000,aformat=channel_layouts=stereo,volume=0.5,adelay=1500:all=1[ku]",
    f"[mu][li][tu][ku]amix=inputs=4:duration=longest:normalize=0,alimiter=limit=0.9,atrim=0:{pituus:.3f}[aani]",
]
subprocess.run(["ffmpeg", "-v", "error", "-y", *syotteet, "-filter_complex", ";".join(suodin), "-map", "[ulos]", "-map", "[aani]", "-c:v", "libx264",
                "-preset", "slow", "-crf", "20", "-maxrate", "9M", "-bufsize", "18M", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart",
                "-t", f"{pituus:.3f}", ULOS], check=True)
print(f"paapeli: {ULOS} {pituus:.1f} s, {os.path.getsize(ULOS) / 1e6:.0f} Mt")
