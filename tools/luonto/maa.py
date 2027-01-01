#!/usr/bin/env python3
"""Maanpinnan yksityiskohdat (assets/luonto/) CC0-valokuvista: metsänpohja (neulasia, sammalta, risuja) ja hiekkasora.

Käyttö: python3 -I tools/luonto/maa.py <lähdekansio> <kohdekansio>
Lähteet: forrest_ground_01__Diffuse.jpg ja forrest_ground_01__nor_gl.jpg (Poly Haven), Ground079S_1K-JPG_Color.jpg ja
Ground079S_1K-JPG_NormalGL.jpg (ambientCG). Lisenssi CC0, ks. docs/tekijanoikeudet.md.

maa_nurmi.jpg ja maa_sora.jpg eivät ole värejä vaan kertoimia: arvo 0,5 = pinnan oma väri (maankäytön väri tulee verteksiväristä),
0,25 = puolet siitä. Laajat vaihtelut on poistettu, joten kuvan toisto ei erotu laikkuina. maa_normaali.png: R, G = metsänpohjan ja
B, A = soran normaalin x ja y.
"""
import sys

import numpy as np
from PIL import Image
from scipy import ndimage


def lin(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def kerroin(polku, n, voima, kylla, kohde):
    a = lin(np.array(Image.open(polku).convert("RGB")).astype(np.float64) / 255.0)
    pohja = np.stack([ndimage.gaussian_filter(a[..., i], a.shape[0] / 9.0, mode="wrap") for i in range(3)], axis=-1)
    r = a / np.maximum(pohja, 1e-4)
    k = r.mean(axis=2, keepdims=True)
    r = k + (r - k) * kylla  # sävyerot (risu, neulanen, sammal) lievempinä: maankäytön väri määrää
    r = np.power(np.maximum(r, 1e-4), voima)
    r /= r.mean(axis=(0, 1), keepdims=True)
    im = Image.fromarray(np.clip(r * 0.5 * 255.0 + 0.5, 0, 255).astype(np.uint8)).resize((n, n), Image.LANCZOS)
    im.save(kohde, quality=86)
    print(kohde, np.array(im).mean(axis=(0, 1)).round(1), "leikkautuu %.1f %%" % ((r > 2.0).mean() * 100.0))


def main(src, dst):
    kerroin(f"{src}/forrest_ground_01__Diffuse.jpg", 1024, 1.0, 0.5, f"{dst}/maa_nurmi.jpg")
    kerroin(f"{src}/Ground079S_1K-JPG_Color.jpg", 1024, 1.0, 0.6, f"{dst}/maa_sora.jpg")
    n = [np.array(Image.open(f"{src}/{f}").convert("RGB").resize((512, 512), Image.LANCZOS))[..., :2]
         for f in ("forrest_ground_01__nor_gl.jpg", "Ground079S_1K-JPG_NormalGL.jpg")]
    Image.fromarray(np.concatenate(n, axis=2), "RGBA").save(f"{dst}/maa_normaali.png", optimize=True)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
