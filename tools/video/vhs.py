"""90-luvun videokameran (VHS-C / Hi8) ilme pelin Movie Maker -videolle.

Kuva: 16:9 rajataan 4:3:ksi ja pienennetään 640 x 480:ään (PAL 25 fps), värit kylläisemmiksi ja lämpimiksi, värikkeen
vuoto vaakasuunnassa (chromashift), pehmeys ja VHS:n reunakorostus, kohina, vinjetti ja alareunan "head switching"
-häiriökaista. Kameran näyttö: punainen vilkkuva REC vasemmassa yläkulmassa, päivämäärä vasemmassa ja kellonaika
oikeassa alakulmassa kuten 90-luvun suomalaisissa kameroissa ("14. 6.1996", "19:40:12"), lohkomainen tasalevyinen
fontti mustin reunoin. Ääni: kameran mikrofonin kaista (150 Hz - 7 kHz) ja tuulen kohina.
Lopuksi suurennus 960 x 720:een lähimmän pikselin menetelmällä, ettei matala tarkkuus pehmene.

Nimiruutu (tools/video/nimiruutu.py) eteen: --nimi <nimiruutu.mp4>; ajosta leikataan alusta --leikkaa s (häivytys mustasta
pois, kova leikkaus nimiruudusta suoraan ajoon). Kameran tekstit vasta ajon alusta.

Ajo: python3 tools/video/vhs.py <sisään.avi> <ulos.mp4> [--alku 19:40:00] [--pvm "14. 6.1996"] [--nopeus 1.0]
     [--nimi nimiruutu.mp4 --leikkaa 1.0]
Riippuvuudet: ffmpeg (chromashift, noise, vignette), Pillow.
"""
import argparse
import json
import os
import subprocess
import sys
import tempfile

from PIL import Image, ImageDraw, ImageFont

W, H = 640, 480
FONTS = ["/System/Library/Fonts/Menlo.ttc", "/System/Library/Fonts/Monaco.ttf",
         "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf", "C:/Windows/Fonts/consolab.ttf"]


def font(size):
    for f in FONTS:
        if os.path.exists(f):
            try:
                return ImageFont.truetype(f, size, index=1 if f.endswith(".ttc") else 0)  # Menlo Bold
            except OSError:
                continue
    return ImageFont.load_default()


def osd_frames(folder, seconds, start, date, blank=0):
    """Kameran näyttö sekunneittain läpinäkyvinä PNG-kuvina (REC vilkkuu sekunnin välein); blank ensimmäistä tyhjinä."""
    big = font(26)
    h0, m0, s0 = (int(x) for x in start.split(":"))
    t0 = h0 * 3600 + m0 * 60 + s0
    for i in range(seconds + 1):
        im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        if i < blank:
            im.save(os.path.join(folder, "osd_%05d.png" % (i,)))
            continue
        i -= blank
        d = ImageDraw.Draw(im)
        kw = dict(font=big, stroke_width=2, stroke_fill=(10, 10, 10, 230))
        if i % 2 == 0:
            d.ellipse((34, 33, 52, 51), fill=(230, 30, 30, 255), outline=(10, 10, 10, 230), width=2)
        d.text((60, 28), "REC", fill=(245, 245, 240, 255), **kw)
        d.text((36, H - 62), date, fill=(245, 240, 200, 255), **kw)
        t = (t0 + i) % 86400
        clock = "%2d:%02d:%02d" % (t // 3600, t // 60 % 60, t % 60)
        tw = d.textlength(clock, font=big)
        d.text((W - 36 - tw, H - 62), clock, fill=(245, 240, 200, 255), **kw)
        im.save(os.path.join(folder, "osd_%05d.png" % (i + blank)))


def duration(path):
    out = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "json", path],
                         capture_output=True, text=True, check=True).stdout
    return float(json.loads(out)["format"]["duration"])


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("src")
    ap.add_argument("dst")
    ap.add_argument("--alku", default="19:40:00")
    ap.add_argument("--pvm", default="14. 6.1996")
    ap.add_argument("--nopeus", type=float, default=1.0, help="toistonopeus (1.0 = reaaliaika)")
    ap.add_argument("--nimi", default="", help="nimiruutu eteen (nimiruutu.py)")
    ap.add_argument("--leikkaa", type=float, default=0.0, help="ajon alusta pois (s)")
    a = ap.parse_args()
    title = duration(a.nimi) if a.nimi else 0.0
    dur = (duration(a.src) - a.leikkaa) / a.nopeus + title
    with tempfile.TemporaryDirectory() as tmp:
        osd_frames(tmp, int(dur) + 2, a.alku, a.pvm, int(round(title)))
        sp = "setpts=PTS/%f," % a.nopeus if a.nopeus != 1.0 else ""
        pre = ("[0:v]trim=start=%f,setpts=PTS-STARTPTS,fps=30,scale=1280:720,setsar=1[rv];"
               "[0:a]atrim=start=%f,asetpts=PTS-STARTPTS,aresample=48000[ra];") % (a.leikkaa, a.leikkaa)
        if a.nimi:
            pre += ("[2:v]fps=30,scale=1280:720,setsar=1[tv];[2:a]aresample=48000[ta];"
                    "[tv][ta][rv][ra]concat=n=2:v=1:a=1[cv][ca];")
        else:
            pre += "[rv]null[cv];[ra]anull[ca];"
        vf = pre + (
            "[cv]" + sp + "crop=ih*4/3:ih,scale=%d:%d:flags=bicubic,fps=25,"
            "eq=saturation=1.28:contrast=1.07:brightness=0.015:gamma=0.96,"
            "colorbalance=rs=0.05:gs=0.01:bs=-0.04:rh=0.03:bh=-0.03,"
            "gblur=sigma=0.7,unsharp=5:5:0.9:3:3:0.0,"
            "chromashift=cbh=4:crh=-3:cbv=1,"
            "noise=c0s=9:c0f=t+u:c1s=14:c1f=t+u:c2s=14:c2f=t+u,"
            "vignette=angle=PI/4.5[v0];"
            # Head switching: alimmat 8 riviä vaakasiirrolla ja kohinalla.
            "[v0]split[a][b];[b]crop=iw:8:0:ih-8,lenscorrection=k1=0.0,noise=alls=60:allf=t,"
            "geq=lum='lum(X+6*sin(Y*1.7+T*40),Y)':cb='cb(X+6,Y)':cr='cr(X-6,Y)'[hs];"
            "[a][hs]overlay=0:H-8[v1];"
            "[1:v]format=rgba[osd];[v1][osd]overlay=0:0:shortest=0:eof_action=repeat,"
            "scale=960:720:flags=neighbor,format=yuv420p[v]"
        ) % (W, H)
        af = ("[ca]" + ("atempo=%f," % a.nopeus if a.nopeus != 1.0 else "") +
              "highpass=f=150,lowpass=f=7000,acompressor=threshold=0.2:ratio=3,volume=1.4[a0];"
              "anoisesrc=color=pink:amplitude=0.04:d=%f,lowpass=f=900,highpass=f=60[w];"
              "[a0][w]amix=inputs=2:duration=first:weights='1 0.6'[a]") % dur
        cmd = ["ffmpeg", "-loglevel", "error", "-y", "-i", a.src, "-framerate", "1", "-i", os.path.join(tmp, "osd_%05d.png"),
               ] + (["-i", a.nimi] if a.nimi else []) + [
               "-filter_complex", vf + ";" + af, "-map", "[v]", "-map", "[a]", "-c:v", "libx264", "-preset", "slow",
               "-crf", "22", "-c:a", "aac", "-b:a", "128k", "-movflags", "+faststart", a.dst]
        r = subprocess.run(cmd)
        sys.exit(r.returncode)


if __name__ == "__main__":
    main()
