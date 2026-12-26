"""Karhun verkko (scripts/karhu.gd): etäisyyskenttä (lihakset, kyttyrä, kovera kuono) -> verkko -> luiden painot ja turkin tiedot.

Ajo: blender --background --python tools/blender/karhu.py -- <tuloskansio> [kuva]
Tulos: <tuloskansio>/karhu.json (luut, pisteet, kolmiot, painot), josta tools/karhu_verkko.tscn tekee assets/animals/karhu.res:n.
"kuva" kirjoittaa myös harmaat koekuvat (sivu, edestä, viistosti).

Mitat metreinä: aikuinen uros, säkä noin 1,15 m, kuonosta häntään 2,1 m. Tässä tiedostossa +Y = eteen, +Z = ylös, +X = karhun oikea puoli;
Godotiin (x, z, -y), jolloin karhu katsoo -Z:aan kuten beast.gd. Esikuvat: suomalaisten haaskakarhujen kuvat 1992-2010 (Suomen Erä- ja
metsästysmuseo, finna.fi): pää vaalean ruskea, runko tumma, jalat lähes mustat, kyttyrä ja niska harmahtavat.
"""
import json
import math
import os
import sys

import bpy
import numpy as np
import openvdb
from mathutils import Vector

ARGIT = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["/tmp"]
ULOS = ARGIT[0]
VOXELI = 0.006

# --- Luut: nimi, emo, nivel (y eteen, z ylös) -------------------------------------------------------------------------------------
LUUT = [
    ("juuri", None, (0, -0.52, 0.84)),
    ("lanne", "juuri", (0, -0.28, 0.90)),
    ("selka", "lanne", (0, 0.02, 0.92)),
    ("rinta", "selka", (0, 0.32, 0.92)),
    ("kaula", "rinta", (0, 0.60, 0.94)),
    ("niska", "kaula", (0, 0.77, 0.97)),
    ("paa", "niska", (0, 0.93, 0.98)),
    ("leuka", "paa", (0, 1.02, 0.905)),
]
for _p, _s in (("_o", 1), ("_v", -1)):
    LUUT += [
        ("korva" + _p, "paa", (_s * 0.128, 0.955, 1.045)),
        ("lapa" + _p, "rinta", (_s * 0.13, 0.36, 1.02)),
        ("olka" + _p, "lapa" + _p, (_s * 0.19, 0.55, 0.72)),
        ("kyynar" + _p, "olka" + _p, (_s * 0.20, 0.37, 0.46)),
        ("ranne" + _p, "kyynar" + _p, (_s * 0.185, 0.45, 0.12)),
        ("lonkka" + _p, "juuri", (_s * 0.15, -0.54, 0.74)),
        ("polvi" + _p, "lonkka" + _p, (_s * 0.20, -0.36, 0.44)),
        ("nilkka" + _p, "polvi" + _p, (_s * 0.180, -0.54, 0.115)),
    ]
NIVEL = {n: np.array(p, dtype=float) for n, _e, p in LUUT}


# --- Etäisyyskenttä ---------------------------------------------------------------------------------------------------------------
RAJAT = ((-0.42, 0.42), (-0.98, 1.44), (-0.04, 1.40))
_ax = [np.arange(a, b, VOXELI, dtype=np.float32) for a, b in RAJAT]
KOKO = tuple(len(a) for a in _ax)
kentta = np.full(KOKO, 0.5, dtype=np.float32)


def _ala(lo, hi):
    """Viipaleet ja koordinaatit laatikolle lo..hi (kenttä lasketaan vain osan ympäristössä)."""
    s = []
    for k in range(3):
        i0 = max(0, int((lo[k] - RAJAT[k][0]) / VOXELI))
        i1 = min(KOKO[k], int((hi[k] - RAJAT[k][0]) / VOXELI) + 2)
        s.append(slice(i0, i1))
    s = tuple(s)
    return s, np.meshgrid(_ax[0][s[0]], _ax[1][s[1]], _ax[2][s[2]], indexing="ij", sparse=True)


def _smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
    return b * (1.0 - h) + a * h - k * h * (1.0 - h)


def _kier(v, akseli, aste):
    a = math.radians(aste)
    c, s = math.cos(a), math.sin(a)
    x, y, z = v
    if akseli == "x":
        return x, y * c + z * s, -y * s + z * c
    if akseli == "y":
        return x * c - z * s, y, x * s + z * c
    return x * c + y * s, -x * s + y * c, z


def _ell_d(X, Y, Z, c, r, kulmat):
    p = (X - c[0], Y - c[1], Z - c[2])
    for ak, aste in kulmat:
        p = _kier(p, ak, aste)
    k0 = np.sqrt((p[0] / r[0]) ** 2 + (p[1] / r[1]) ** 2 + (p[2] / r[2]) ** 2)
    k1 = np.sqrt((p[0] / r[0] ** 2) ** 2 + (p[1] / r[1] ** 2) ** 2 + (p[2] / r[2] ** 2) ** 2)
    return np.where(k1 > 1e-6, k0 * (k0 - 1.0) / np.maximum(k1, 1e-6), -min(r))


def ell(c, r, k=0.05, kulmat=(), miinus=False):
    """Ellipsoidi keskellä c, puoliakselit r; kulmat = [("x", asteet), ...] osan omaan kehykseen. miinus = kaiverra."""
    m = max(r) + k + 0.06
    s, (X, Y, Z) = _ala([c[i] - m for i in range(3)], [c[i] + m for i in range(3)])
    d = _ell_d(X, Y, Z, c, r, kulmat).astype(np.float32)
    kentta[s] = -_smin(-kentta[s], d, k) if miinus else _smin(kentta[s], d, k)


def tappi(a, b, ra, rb, k=0.05, litteys=1.0):
    """Kartiomainen kapseli a -> b säteillä ra, rb; litteys < 1 kaventaa sivusuunnassa (x)."""
    a, b = np.array(a, float), np.array(b, float)
    m = max(ra, rb) + k + 0.06
    s, (X, Y, Z) = _ala(np.minimum(a, b) - m, np.maximum(a, b) + m)
    u = b - a
    px, py, pz = X - a[0], Y - a[1], Z - a[2]
    t = np.clip((px * u[0] + py * u[1] + pz * u[2]) / float(u @ u), 0.0, 1.0)
    dx, dy, dz = (px - t * u[0]) / litteys, py - t * u[1], pz - t * u[2]
    d = (np.sqrt(dx * dx + dy * dy + dz * dz) - (ra + (rb - ra) * t)).astype(np.float32)
    kentta[s] = _smin(kentta[s], d, k)


def runko():
    ell((0, 0.36, 0.775), (0.275, 0.35, 0.335), 0.10)  # rintakehä
    ell((0, 0.00, 0.735), (0.300, 0.44, 0.320), 0.12)  # vatsa
    ell((0, -0.47, 0.800), (0.268, 0.31, 0.290), 0.12)  # lantio
    ell((0, 0.38, 1.050), (0.130, 0.24, 0.115), 0.12)  # kyttyrä
    ell((0, -0.12, 1.00), (0.12, 0.45, 0.06), 0.10)  # selkälihas
    tappi((0, 0.46, 0.89), (0, 0.88, 0.955), 0.270, 0.178, 0.10)  # kaula
    ell((0, 0.68, 0.77), (0.14, 0.19, 0.11), 0.08)  # kurkun nahka
    ell((0, -0.785, 0.88), (0.045, 0.045, 0.055), 0.05)  # häntä


def paa():
    ell((0, 0.985, 0.985), (0.158, 0.150, 0.128), 0.06)  # kallo
    ell((0, 1.075, 1.000), (0.100, 0.060, 0.058), 0.06)  # otsa
    for s in (-1, 1):
        ell((s * 0.100, 0.985, 0.915), (0.080, 0.110, 0.090), 0.05)  # posket
        ell((s * 0.056, 1.108, 1.004), (0.036, 0.030, 0.018), 0.03)  # kulmakaaret
    tappi((0, 1.07, 0.940), (0, 1.232, 0.918), 0.092, 0.060, 0.040)  # kuono
    ell((0, 1.230, 0.920), (0.056, 0.046, 0.046), 0.02)  # kuonon kärki
    ell((0, 1.258, 0.936), (0.036, 0.022, 0.024), 0.010)  # kirsu
    tappi((0, 1.02, 0.872), (0, 1.172, 0.868), 0.074, 0.043, 0.035)  # alaleuka
    for s in (-1, 1):
        ell((s * 0.072, 1.128, 0.974), (0.019, 0.017, 0.014), 0.016, miinus=True)  # silmäkuopat
        # Korva: pyöreä levy, etupuoli kovera.
        ell((s * 0.136, 0.950, 1.080), (0.054, 0.027, 0.054), 0.03, [("z", s * 24)])
        ell((s * 0.146, 0.981, 1.088), (0.034, 0.021, 0.036), 0.012, [("z", s * 24)], miinus=True)


RAKO = (0.888, 1.09, 0.006, 1.17)  # suun raon korkeus, alku, kaltevuus ja kohta, josta rako nousee kärkeä kohti


def raon_z(Y):
    return RAKO[0] + (Y - RAKO[1]) * 0.02 + RAKO[2] * np.clip((Y - RAKO[3]) / 0.08, 0, 1)


def suurako():
    """Suun rako: kiila kuonon ja leuan väliin, jotta leuka aukeaa."""
    s, (X, Y, Z) = _ala((-0.11, 1.07, 0.84), (0.11, 1.32, 0.96))
    d = np.maximum(np.abs(Z - raon_z(Y)) - 0.0042, 1.105 - Y).astype(np.float32)
    kentta[s] = np.maximum(kentta[s], -d)


def jalat():
    for s in (-1, 1):
        # Etujalka: lapa ja olka, kyynärvarsi, leveä käpälä.
        ell((s * 0.180, 0.42, 0.82), (0.098, 0.170, 0.26), 0.09, [("x", -14)])
        tappi((s * 0.195, 0.53, 0.70), (s * 0.200, 0.40, 0.46), 0.142, 0.122, 0.07)
        tappi((s * 0.200, 0.39, 0.46), (s * 0.188, 0.45, 0.13), 0.120, 0.086, 0.06)
        ell((s * 0.198, 0.42, 0.36), (0.086, 0.092, 0.15), 0.06)
        ell((s * 0.185, 0.505, 0.066), (0.090, 0.112, 0.056), 0.05)
        for i in range(5):
            x = s * 0.185 + (i - 2) * 0.034
            ell((x, 0.608 - 0.008 * (i - 2) ** 2, 0.036), (0.0200, 0.036, 0.027), 0.012)
        # Takajalka: reisi, sääri ja koko jalkapohja maassa.
        ell((s * 0.170, -0.44, 0.63), (0.132, 0.225, 0.265), 0.10, [("x", 16)])
        tappi((s * 0.190, -0.40, 0.52), (s * 0.200, -0.375, 0.40), 0.138, 0.116, 0.07)
        tappi((s * 0.200, -0.39, 0.40), (s * 0.184, -0.510, 0.14), 0.112, 0.080, 0.06)
        tappi((s * 0.182, -0.55, 0.066), (s * 0.185, -0.33, 0.056), 0.058, 0.072, 0.05)
        for i in range(5):
            x = s * 0.185 + (i - 2) * 0.030
            ell((x, -0.255 - 0.008 * (i - 2) ** 2, 0.032), (0.0175, 0.032, 0.025), 0.012)


# --- Verkko -----------------------------------------------------------------------------------------------------------------------
def verkko():
    runko()
    jalat()
    paa()
    suurako()
    # Jalkapohjat tasaisiksi maan pintaan.
    Z = _ax[2][None, None, :]
    kentta[:] = np.maximum(kentta, -(Z - 0.004))
    g = openvdb.FloatGrid(0.5)
    g.copyFromArray(kentta)
    pisteet, kolmiot, neliot = g.convertToPolygons(isovalue=0.0, adaptivity=0.0)
    p = pisteet * VOXELI + np.array([RAJAT[k][0] for k in range(3)])
    me = bpy.data.meshes.new("karhu")
    me.from_pydata(p.tolist(), [], [q.tolist() for q in neliot] + [t.tolist() for t in kolmiot])
    me.update()
    ob = bpy.data.objects.new("karhu", me)
    bpy.context.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    sm = ob.modifiers.new("s", "SMOOTH")
    sm.factor, sm.iterations = 0.5, 5
    # Pää, käpälät ja korvat pysyvät tiheämpinä.
    vg = ob.vertex_groups.new(name="harva")
    for v in me.vertices:
        paa_ = max(0.0, min(1.0, (v.co.y - 0.80) / 0.16)) * (1.0 if v.co.z > 0.7 else 0.0)
        kapala = max(0.0, min(1.0, (0.14 - v.co.z) / 0.06))
        vg.add([v.index], 1.0 - 0.94 * max(paa_, 0.75 * kapala), "REPLACE")
    de = ob.modifiers.new("d", "DECIMATE")
    de.ratio = 0.040
    de.vertex_group = "harva"
    de.vertex_group_factor = 1.6
    tr = ob.modifiers.new("t", "TRIANGULATE")
    tr.quad_method = "BEAUTY"
    dg = bpy.context.evaluated_depsgraph_get()
    uusi = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    ob.modifiers.clear()
    ob.data = uusi
    return ob


# --- Painot -----------------------------------------------------------------------------------------------------------------------
KARJET = {"paa": (0, 1.24, 0.92), "leuka": (0, 1.20, 0.868), "korva_o": (0.145, 0.94, 1.13), "korva_v": (-0.145, 0.94, 1.13),
          "ranne_o": (0.182, 0.62, 0.04), "ranne_v": (-0.182, 0.62, 0.04), "nilkka_o": (0.182, -0.25, 0.04), "nilkka_v": (-0.182, -0.25, 0.04)}


LAPSI = {"juuri": "lanne", "lanne": "selka", "selka": "rinta", "rinta": "kaula", "kaula": "niska", "niska": "paa"}
# Luun vaikutussäde (m): rungon luut leveitä, raajojen kapeita.
SADE = {"juuri": 0.27, "lanne": 0.30, "selka": 0.31, "rinta": 0.30, "kaula": 0.24, "niska": 0.19, "paa": 0.16, "lapa": 0.12, "olka": 0.135, "kyynar": 0.11,
        "ranne": 0.08, "lonkka": 0.165, "polvi": 0.115, "nilkka": 0.07, "leuka": 0.05, "korva": 0.05}


def painot(ob):
    """Painot etäisyydestä luujanoihin, tasoitettuna verkkoa pitkin; suu, korvat ja käpälät varmistetaan käsin."""
    nimet = [n for n, _, _ in LUUT]
    V = np.array([v.co[:] for v in ob.data.vertices])
    W = np.zeros((len(V), len(nimet)))
    for k, (n, _e, _p) in enumerate(LUUT):
        kanta = n.split("_")[0]
        puoli = n[len(kanta):]
        if n in KARJET:
            b = np.array(KARJET[n], float)
        elif n in LAPSI:
            b = NIVEL[LAPSI[n]]
        else:
            b = NIVEL[{"lapa": "olka", "olka": "kyynar", "kyynar": "ranne", "lonkka": "polvi", "polvi": "nilkka"}[kanta] + puoli]
        a = NIVEL[n]
        u = b - a
        t = np.clip((V - a) @ u / (u @ u), 0, 1)
        d = np.linalg.norm(V - a - t[:, None] * u, axis=1) / SADE[kanta]
        w = np.exp(-(d * 1.35) ** 3.0)
        if puoli:
            sx = 1 if puoli == "_o" else -1
            w *= np.clip(V[:, 0] * sx / 0.07 - 0.15, 0, 1)  # vain oman puolen raaja
            if kanta in ("lonkka", "lapa"):
                w *= np.clip((np.abs(V[:, 0]) - 0.05) / 0.12, 0, 1)
        if kanta == "lonkka":
            w *= 1 - 0.85 * np.clip((V[:, 2] - 0.62) / 0.28, 0, 1)
            w *= np.clip((-0.10 - V[:, 1]) / 0.16, 0, 1)  # kylki ja vatsa jäävät rungolle
        if kanta == "olka":
            w *= 1 - 0.8 * np.clip((V[:, 2] - 0.60) / 0.25, 0, 1)
            w *= np.clip((V[:, 1] - 0.14) / 0.16, 0, 1)
        if kanta == "lapa":
            w *= 0.55 * np.clip((V[:, 2] - 0.55) / 0.2, 0, 1)
        if kanta in ("korva", "leuka"):
            w *= 0.0
        W[:, k] = w
    W += 1e-7
    W /= W.sum(1, keepdims=True)
    # Tasoitus naapureiden keskiarvolla: nivelet taipuvat pehmeästi.
    e = np.array([x.vertices[:] for x in ob.data.edges])
    aste = np.bincount(e.ravel(), minlength=len(V)).astype(float)
    for _ in range(9):
        S = np.zeros_like(W)
        np.add.at(S, e[:, 0], W[e[:, 1]])
        np.add.at(S, e[:, 1], W[e[:, 0]])
        W = 0.45 * W + 0.55 * S / np.maximum(aste, 1)[:, None]
    P = np.array([v.co[:] for v in ob.data.vertices])
    i = nimet.index
    paassa = (P[:, 1] > 0.86) & (P[:, 2] > 0.72)
    # Pää on jäykkä kallo: etuosa kokonaan pään luulla, leuka raon alta.
    etu = np.clip((P[:, 1] - 0.88) / 0.10, 0, 1) * paassa
    kohde = np.zeros_like(W)
    kohde[:, i("paa")] = 1.0
    rako = raon_z(P[:, 1])
    leuka = np.clip((rako - P[:, 2]) / 0.004 + 0.5, 0, 1) * np.clip((P[:, 1] - 1.02) / 0.075, 0, 1) * paassa
    kohde[:, i("paa")] -= leuka
    kohde[:, i("leuka")] = leuka
    for p, s in (("_o", 1), ("_v", -1)):
        ko = np.clip((P[:, 2] - 1.045) / 0.03, 0, 1) * (P[:, 0] * s > 0.085) * (np.abs(P[:, 1] - 0.955) < 0.07)
        kohde[:, i("korva" + p)] = ko * kohde[:, i("paa")]
        kohde[:, i("paa")] *= 1 - ko
    W = W * (1 - etu[:, None]) + kohde * etu[:, None]
    # Varpaat seuraavat rannetta ja nilkkaa jäykästi.
    for p, s in (("_o", 1), ("_v", -1)):
        for luu, y0, y1 in (("ranne", 0.38, 0.70), ("nilkka", -0.68, -0.22)):
            m = (P[:, 0] * s > 0.05) & (P[:, 1] > y0) & (P[:, 1] < y1)
            u = np.clip((0.115 - P[:, 2]) / 0.04, 0, 1) * m
            k = np.zeros(len(nimet))
            k[i(luu + p)] = 1.0
            W = W * (1 - u[:, None]) + k[None, :] * u[:, None]
    W /= np.maximum(W.sum(1, keepdims=True), 1e-9)
    return nimet, P, W


# --- Turkki -----------------------------------------------------------------------------------------------------------------------
def _sm(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def turkki(P, N):
    """Väri (sRGB), karvan pituus (0..1) ja suunta joka pisteelle."""
    x, y, z = np.abs(P[:, 0]), P[:, 1], P[:, 2]
    runko_v = np.array([0.235, 0.175, 0.130])
    paa_v = np.array([0.465, 0.365, 0.260])
    kuono_v = np.array([0.520, 0.420, 0.320])
    jalka_v = np.array([0.110, 0.084, 0.068])
    huppu_v = np.array([0.400, 0.325, 0.245])
    c = np.tile(runko_v, (len(P), 1))
    def sek(v, u):
        nonlocal c
        c = c * (1 - u[:, None]) + v[None, :] * u[:, None]
    sek(huppu_v, _sm(0.90, 1.12, z) * _sm(-0.15, 0.25, y) * 0.8)  # kyttyrän ja niskan vaaleat kärjet
    sek(jalka_v, 1 - _sm(0.30, 0.66, z))
    sek(runko_v * 0.72, (1 - _sm(0.50, 0.66, z)) * _sm(-0.3, 0.1, y) * (1 - _sm(0.5, 0.7, y)) * 0.6)  # vatsa
    ylhaalla = (z > 0.70).astype(float)
    sek(paa_v, _sm(0.62, 0.90, y) * ylhaalla)
    sek(kuono_v, _sm(1.07, 1.17, y) * ylhaalla)
    sek(np.array([0.30, 0.21, 0.14]), _sm(1.050, 1.085, z) * (np.abs(y - 0.955) < 0.075) * (x > 0.085) * 0.9)  # korvat
    silma = np.exp(-(((x - 0.072) / 0.030) ** 2 + ((y - 1.130) / 0.030) ** 2 + ((z - 0.974) / 0.022) ** 2))
    sek(np.array([0.13, 0.09, 0.07]), np.clip(silma * 1.3, 0, 1) * ylhaalla)
    otsa = _sm(1.00, 1.06, z) * _sm(1.0, 1.1, y) * ylhaalla
    sek(paa_v * 0.82, otsa * 0.5)
    pohja = (P[:, 2] < 0.016) & (N[:, 2] < -0.5)
    sek(np.array([0.10, 0.075, 0.065]), pohja.astype(float))
    huuli = (np.abs(z - raon_z(y)) < 0.011) & (y > 1.10)
    sek(np.array([0.09, 0.06, 0.055]), huuli * 0.85)
    nena = _sm(1.258, 1.268, y) * _sm(0.910, 0.920, z)
    sek(np.array([0.07, 0.055, 0.052]), nena)
    # Pituus: kaula ja kyttyrä pitkä, kyljet keskipitkä, pää lyhyt, kuono ja käpälän kärjet lähes sileät.
    L = np.full(len(P), 0.62)
    L += 0.38 * _sm(0.05, 0.45, y) * (1 - _sm(0.78, 0.92, y)) * _sm(0.62, 0.85, z)
    L += 0.22 * (1 - _sm(-0.75, -0.45, y)) * _sm(0.45, 0.7, z)
    L *= 1 - 0.45 * (1 - _sm(0.18, 0.50, z))
    L *= 1 - 0.72 * (1 - _sm(0.05, 0.12, z))
    paa_u = _sm(0.84, 1.00, y) * ylhaalla
    L = L * (1 - paa_u) + 0.40 * paa_u
    L *= 1 - 0.45 * _sm(1.03, 1.10, y) * ylhaalla
    L *= 1 - 0.55 * _sm(1.10, 1.20, y) * ylhaalla
    L *= 1 - 0.97 * np.clip(silma * 1.6, 0, 1) * ylhaalla
    L *= 1 - nena
    L[pohja] = 0.0
    L[huuli] *= 0.15
    sisus = (y > 1.10) & (np.abs(N[:, 2]) > 0.85) & (np.abs(z - raon_z(y)) < 0.008) & (x < 0.060)
    L[sisus] = 0.0
    c[sisus] = np.array([0.30, 0.12, 0.12])
    # Suunta: rungossa taakse ja hieman alas, jaloissa alas, päässä kuonosta taakse.
    D = np.zeros_like(P)
    D[:, 1] = -1.0
    D[:, 2] = -0.35 - 0.5 * (1 - _sm(0.55, 0.95, z))
    j = 1 - _sm(0.42, 0.72, z)
    D = D * (1 - j[:, None]) + np.array([0.0, -0.25, -1.0])[None, :] * j[:, None]
    D[:, 0] += np.sign(P[:, 0]) * 0.45 * paa_u * (1 - _sm(1.10, 1.2, y))
    D -= N * np.sum(D * N, axis=1, keepdims=True)
    D /= np.maximum(np.linalg.norm(D, axis=1, keepdims=True), 1e-6)
    return c, L, D


def kuvat(ob):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.render.resolution_x, sc.render.resolution_y = 1100, 760
    sc.display.shading.light = "STUDIO"
    sc.display.shading.show_cavity = True
    cam = bpy.data.objects.new("k", bpy.data.cameras.new("k"))
    bpy.context.collection.objects.link(cam)
    sc.camera = cam
    cam.data.lens = 70
    for n, p, t in [("sivu", (6, 0.2, 0.9), (0, 0.2, 0.68)), ("viisto", (2.6, 4.4, 1.5), (0, 0.3, 0.70)), ("paa", (0.75, 2.6, 1.12), (0, 1.02, 0.96)),
                    ("paa_sivu", (2.0, 1.05, 1.0), (0, 1.05, 0.96)), ("edesta", (0, 6, 1.0), (0, 0, 0.7))]:
        cam.location = p
        cam.rotation_euler = (Vector(t) - Vector(p)).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = os.path.join(ULOS, "runko_%s.png" % n)
        bpy.ops.render.render(write_still=True)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    ob = verkko()
    for f in ob.data.polygons:
        f.use_smooth = True
    ob.data.update()
    if "kuva" in ARGIT:
        kuvat(ob)
    nimet, P, W = painot(ob)
    N = np.array([v.normal[:] for v in ob.data.vertices])
    c, L, D = turkki(P, N)
    T = np.array([t.vertices[:] for t in ob.data.polygons])
    ind = np.argsort(-W, axis=1)[:, :4]
    w = np.take_along_axis(W, ind, axis=1)
    w /= w.sum(1, keepdims=True)
    g = lambda A: np.stack([A[:, 0], A[:, 2], -A[:, 1]], axis=1)
    r = lambda A, n: np.round(A, n).ravel().tolist()
    with open(os.path.join(ULOS, "karhu.json"), "w") as f:
        json.dump({"luut": [[n, e or "", [p[0], p[2], -p[1]]] for n, e, p in LUUT], "p": r(g(P), 5), "n": r(g(N), 4), "suunta": r(g(D), 4),
                   "vari": r(c, 4), "pituus": r(L, 4), "kolmiot": T.ravel().tolist(), "luu": ind.ravel().tolist(), "paino": r(w, 4)}, f)
    tv = P[T]
    print("KARHU tilavuus %.3f m³ (positiivinen = normaalit ulos)" % (np.einsum("ij,ij->i", tv[:, 0], np.cross(tv[:, 1], tv[:, 2])).sum() / 6))
    print("KARHU pisteitä %d, kolmioita %d, ilman painoja %d, mitat %s" % (len(P), len(T), int((W.sum(1) < 0.5).sum()), (P.max(0) - P.min(0)).round(3)))


main()
