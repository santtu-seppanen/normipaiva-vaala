"""90-luvun videon nimiruutu: pelin ilmakuva taustana (hidas zoomaus), iso kallistettu otsikko (Impact, kellanoranssi
liukuväri, paksu musta reunus ja punainen varjo), joka iskeytyy esiin välähdyksen kanssa, ylä- ja alaotsikko.
Tuottaa 1280 x 720 30 fps videon ilman ääntä (hiljaisuus), joka liitetään ajon eteen (tools/video/vhs.py --nimi).

Ajo: python3 tools/video/nimiruutu.py <tausta.png> <ulos.mp4> [--kesto 4.0] [--otsikko KAJAANI]
       [--yla "NORMIPÄIVÄ ESITTÄÄ"] [--ala "GETAWAY '96"]
Riippuvuudet: Pillow, ffmpeg.
"""
import argparse
import os
import subprocess
import tempfile

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont

W, H, FPS = 1280, 720, 30
IMPACT = ["/System/Library/Fonts/Supplemental/Impact.ttf", "/usr/share/fonts/truetype/msttcorefonts/Impact.ttf",
          "C:/Windows/Fonts/impact.ttf"]
BLACK = ["/System/Library/Fonts/Supplemental/Arial Black.ttf", "/usr/share/fonts/truetype/msttcorefonts/Arial_Black.ttf",
         "C:/Windows/Fonts/ariblk.ttf"]


def font(cands, size):
    for f in cands:
        if os.path.exists(f):
            return ImageFont.truetype(f, size)
    return ImageFont.load_default()


def ease_out(t):
    t = max(0.0, min(1.0, t))
    return 1 - (1 - t) ** 3


def title_layer(text, size):
    """Otsikko omana RGBA-kuvanaan: varjo, reunus, liukuväri, kallistus."""
    f = font(IMPACT, size)
    pad = 60
    tw, th = int(f.getlength(text)) + pad * 2, size + pad * 2
    # Liukuväri (ylhäältä vaaleankeltainen, alhaalta oranssinpunainen) kirjainten muotoon.
    mask = Image.new("L", (tw, th), 0)
    ImageDraw.Draw(mask).text((pad, pad - size * 0.08), text, font=f, fill=255)
    grad = Image.new("RGBA", (tw, th))
    gd = ImageDraw.Draw(grad)
    for y in range(th):
        t = (y - pad) / max(size, 1)
        t = max(0.0, min(1.0, t))
        c = (int(255), int(240 - 150 * t), int(120 - 110 * t), 255)
        gd.line([(0, y), (tw, y)], fill=c)
    out = Image.new("RGBA", (tw + 30, th + 30), (0, 0, 0, 0))
    d = ImageDraw.Draw(out)
    # Punainen varjo alaoikealle ja paksu musta reunus.
    d.text((pad + 16, pad - size * 0.08 + 14), text, font=f, fill=(170, 20, 25, 255), stroke_width=10, stroke_fill=(20, 0, 0, 255))
    d.text((pad, pad - size * 0.08), text, font=f, fill=(0, 0, 0, 255), stroke_width=10, stroke_fill=(0, 0, 0, 255))
    out.paste(grad, (0, 0), mask)
    # Kiilto: vaalea viiva kirjainten yläosassa.
    # (paste korvasi kirjaimet läpinäkyvillä pikseleillä: kiilto sekoitetaan vain kirjainten kohdalle)
    band = Image.new("L", out.size, 0)
    ImageDraw.Draw(band).rectangle((0, pad + size * 0.12, out.size[0], pad + size * 0.17), fill=110)
    m2 = Image.new("L", out.size, 0)
    m2.paste(mask, (0, 0))
    shine = Image.new("RGBA", out.size, (255, 255, 255, 0))
    shine.putalpha(Image.fromarray(__import__("numpy").minimum(__import__("numpy").array(band), __import__("numpy").array(m2))))
    out.alpha_composite(shine)
    # Kallistus (italic) affiinisella leikkauksella.
    k = 0.18
    out = out.transform((out.size[0] + int(out.size[1] * k), out.size[1]), Image.AFFINE, (1, k, -out.size[1] * k, 0, 1, 0),
                        resample=Image.BICUBIC)
    return out


def small_text(text, size, fill, spacing=6):
    f = font(BLACK, size)
    w = sum(int(f.getlength(ch)) + spacing for ch in text) + 20
    im = Image.new("RGBA", (w, size + 30), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    x = 10
    for ch in text:
        d.text((x, 8), ch, font=f, fill=fill, stroke_width=3, stroke_fill=(0, 0, 0, 255))
        x += int(f.getlength(ch)) + spacing
    return im


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("tausta")
    ap.add_argument("ulos")
    ap.add_argument("--kesto", type=float, default=4.0)
    ap.add_argument("--otsikko", default="KAJAANI")
    ap.add_argument("--yla", default="NORMIPÄIVÄ ESITTÄÄ")
    ap.add_argument("--ala", default="GETAWAY '96")
    a = ap.parse_args()
    bg0 = Image.open(a.tausta).convert("RGB").resize((W, H), Image.LANCZOS)
    bg0 = ImageEnhance.Color(bg0).enhance(1.15)
    title = title_layer(a.otsikko, 190)
    top = small_text(a.yla, 30, (235, 235, 230, 255), 8)
    sub = small_text(a.ala, 52, (255, 255, 255, 255), 14)
    n = int(a.kesto * FPS)
    with tempfile.TemporaryDirectory() as tmp:
        for i in range(n):
            t = i / FPS
            z = 1.0 + 0.07 * (i / n)  # hidas zoomaus
            bw, bh = int(W * z), int(H * z)
            bg = bg0.resize((bw, bh), Image.BICUBIC).crop(((bw - W) // 2, (bh - H) // 2 - int(20 * (z - 1) * 10),
                                                            (bw - W) // 2 + W, (bh - H) // 2 - int(20 * (z - 1) * 10) + H))
            # Taivas ja reunat tummemmiksi, jotta teksti erottuu.
            shade = Image.new("L", (W, H), 0)
            sd = ImageDraw.Draw(shade)
            for y in range(H):
                v = int(150 * max(0.0, 1.0 - y / (H * 0.55)))
                sd.line([(0, y), (W, y)], fill=v)
            frame = Image.composite(Image.new("RGB", (W, H), (10, 8, 20)), bg, shade.filter(ImageFilter.GaussianBlur(4)))
            frame = frame.convert("RGBA")
            # Häivytys mustasta alussa (0,0-0,5 s).
            fade = min(1.0, t / 0.5)
            # Otsikko iskeytyy 0,5-0,85 s: iso -> oikea koko, välähdys.
            p = ease_out((t - 0.5) / 0.35)
            if t >= 0.5:
                sc = 1.0 + 0.9 * (1 - p)
                tl = title.resize((int(title.size[0] * sc / 1.0), int(title.size[1] * sc)), Image.BICUBIC)
                if p < 1.0:
                    alpha = tl.split()[3].point(lambda v: int(v * p))
                    tl.putalpha(alpha)
                frame.alpha_composite(tl, ((W - tl.size[0]) // 2, int(H * 0.30) - tl.size[1] // 2))
            if 0.85 <= t < 1.0:
                flash = Image.new("RGBA", (W, H), (255, 245, 220, int(170 * (1.0 - (t - 0.85) / 0.15))))
                frame.alpha_composite(flash)
            # Yläotsikko 0,2 s alkaen, alaotsikko 1,1 s alkaen (liukuu sivulta).
            if t >= 0.2:
                at = top.copy()
                at.putalpha(at.split()[3].point(lambda v: int(v * min(1.0, (t - 0.2) / 0.4))))
                frame.alpha_composite(at, ((W - top.size[0]) // 2, int(H * 0.11)))
            if t >= 1.1:
                q = ease_out((t - 1.1) / 0.5)
                bt = sub.copy()
                bt.putalpha(bt.split()[3].point(lambda v: int(v * q)))
                x = (W - sub.size[0]) // 2 + int(120 * (1 - q))
                frame.alpha_composite(bt, (x, int(H * 0.47)))
                # Ohut punainen viiva alaotsikon alla.
                ImageDraw.Draw(frame).rectangle((x + 10, int(H * 0.47) + sub.size[1] + 2, x + 10 + int((sub.size[0] - 20) * q),
                                                 int(H * 0.47) + sub.size[1] + 7), fill=(210, 30, 30, 255))
            out = frame.convert("RGB")
            if fade < 1.0:
                out = Image.blend(Image.new("RGB", (W, H)), out, fade)
            out.save(os.path.join(tmp, "n_%04d.png" % i))
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-framerate", str(FPS), "-i", os.path.join(tmp, "n_%04d.png"),
                        "-f", "lavfi", "-i", "anullsrc=r=48000:cl=stereo", "-shortest", "-c:v", "libx264", "-crf", "16",
                        "-pix_fmt", "yuv420p", "-c:a", "aac", a.ulos], check=True)


if __name__ == "__main__":
    main()
