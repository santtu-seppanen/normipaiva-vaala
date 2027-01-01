#!/usr/bin/env python3
"""Rakennettujen pintojen yksityiskohdat yhteen kuvaan (assets/luonto/pinnat.png) CC0-valokuvista.

Käyttö: python3 -I tools/luonto/pinnat.py <lähdekansio> <kohdekansio>
Lähteet (Poly Haven, CC0, ks. docs/tekijanoikeudet.md): rough_wood.jpg, white_stucco_02.jpg, granular_concrete.jpg,
asphalt_04.jpg, worn_asphalt.jpg ja fine_grained_wood.jpg.

Kanavat ovat kertoimia, eivät värejä: 0,5 = pinnan oma väri, 0,25 = puolet siitä. R = harmaantunut puu (syyt pystyyn),
G = rappaus ja betoni, B = asfaltti ja huopa, A = maalattu tai sileä puu (syyt pystyyn). Laajat vaihtelut on poistettu, joten
toisto ei erotu, ja pienennetty kuva (mipmap) on tasainen 0,5: yksityiskohta häipyy kaukana itsestään.
"""
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

N = 512


def lin(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def harmaa(polku, tasoitus, voima):
    """Kirkkaus suhteessa laajaan keskiarvoon, keskiarvo 1. tasoitus = poistettavan vaihtelun koko kuvan osina."""
    a = lin(np.array(Image.open(polku).convert("RGB")).astype(np.float64) / 255.0) @ np.array([0.3, 0.5, 0.2])
    r = a / np.maximum(ndimage.gaussian_filter(a, a.shape[0] * tasoitus, mode="wrap"), 1e-4)
    r = np.array(Image.fromarray(r.astype(np.float32)).resize((N, N), Image.LANCZOS)).astype(np.float64)
    r = np.power(np.maximum(r, 1e-3), voima)
    return r / r.mean()


def main(src, dst):
    kanavat = [
        harmaa(f"{src}/rough_wood.jpg", 0.12, 1.0),
        harmaa(f"{src}/white_stucco_02.jpg", 0.08, 1.3) * harmaa(f"{src}/granular_concrete.jpg", 0.05, 0.8),
        harmaa(f"{src}/asphalt_04.jpg", 0.10, 1.3) * harmaa(f"{src}/worn_asphalt.jpg", 0.05, 0.5),
        harmaa(f"{src}/fine_grained_wood.jpg", 0.08, 0.9),
    ]
    for nimi, r in zip("RGBA", kanavat):
        r /= r.mean()
        print(nimi, "hajonta %.3f" % r.std(), "leikkautuu %.2f %%" % ((r > 2.0).mean() * 100.0))
    k = np.stack([np.clip(r / r.mean() * 0.5 * 255.0 + 0.5, 0, 255) for r in kanavat], axis=2).astype(np.uint8)
    Image.fromarray(k, "RGBA").save(f"{dst}/pinnat.png", optimize=True)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
