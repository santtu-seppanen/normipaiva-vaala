"""Pelin hahmojen rungot MPFB 2:lla (MakeHuman Blenderissä): yksi glb per ruumiintyyppi.

Ajo (Blender 5.2 LTS tai 4.5 LTS, MPFB 2.0.18 laajennuksena, MakeHuman system assets purettu MPFB:n käyttäjädataan):
    blender --background --python tools/blender/luo_hahmot.py -- [tyyppi ...]
Tyypit (ARKKITYYPIT): m_norm, m_heavy, m_slim, m_old, f_norm, f_slim, f_sinikka, f_heavy, f_old, f_bust, f_strippari. Ilman argumentteja
kaikki. Blender 5.2 kirjoittaa jaettuihin tekstuureihin (tex/) eri metatiedot: palauta ne (git checkout) ja lisää vain uudet.
Tulos: assets/characters/mpfb/<tyyppi>.glb
Lisäosat: ... -- --lisat [tyyppi ...] -> assets/characters/mpfb/<tyyppi>_lisa.glb (paljaat jalkaterät, sukuelimet, naisilla make_vulva;
varsinainen glb ei muutu). Aineiston polku: ympäristömuuttuja MPFB_DATA (oletus uusimman Blenderin MPFB-käyttäjädata macOS:ssä).

Jokaisessa glb:ssä: luuranko (game_engine-rigi, T-asentoon leivottu lepoasento kuten Quaterniuksen UAL-animaatioilla,
jotta animaatiot sopivat suoraan), runko ("Body"), silmät, kulmat, ripset sekä vaihdettavat osat, jotka character.gd
näyttää ja sävyttää: paidat ("Shirt_short", "Shirt_long"), housut ("Pants_long", "Pants_short"), kengät ("Shoes_<n>")
ja hiukset ("Hair_<nimi>"). Paita ja housut leikataan rungon pinnasta (sopivat siksi jokaiseen vartaloon).
"""
import sys
import os
import math
import importlib
import bpy
import bmesh
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

def _mpfb_data():
    """MPFB:n käyttäjädata: MPFB_DATA tai uusimman Blender-version kansio, jossa data on (5.2, 4.5, ...)."""
    if os.environ.get("MPFB_DATA"):
        return os.environ["MPFB_DATA"]
    root = os.path.expanduser("~/Library/Application Support/Blender")
    found = []
    for ver in (os.listdir(root) if os.path.isdir(root) else []):
        path = os.path.join(root, ver, "extensions", ".user", "blender_org", "mpfb", "data")
        try:
            key = tuple(int(x) for x in ver.split("."))
        except ValueError:
            continue
        # MPFB luo data-kansion jokaiseen Blenderiin, jossa se on päällä: hyväksy vain kansio, jossa assetit ovat purettuina.
        if os.path.isfile(os.path.join(path, "skins", "young_caucasian_female", "young_caucasian_female.mhmat")):
            found.append((key, path))
    return max(found)[1] if found else os.path.join(root, "4.5", "extensions", ".user", "blender_org", "mpfb", "data")


ASSET_ROOT = _mpfb_data()
LISAT = "--lisat" in sys.argv  # vain lisäosat (paljaat jalkaterät, sukuelimet) tiedostoon <tyyppi>_lisa.glb
OUT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "assets", "characters", "mpfb"))

# Makrot: gender 0 nainen / 1 mies; age 0.5 = 25 v, 1.0 = 90 v; weight 0.5 normaali.
ARKKITYYPIT = {
    "m_norm": {"macro": {"gender": 1.0, "age": 0.55, "muscle": 0.4, "weight": 0.5, "height": 0.55}, "skin": "middleage_caucasian_male",
               "targets": {}},
    "m_heavy": {"macro": {"gender": 1.0, "age": 0.58, "muscle": 0.35, "weight": 0.75, "height": 0.55}, "skin": "middleage_caucasian_male",
                "targets": {"stomach-pregnant-incr": 0.55}},
    "m_slim": {"macro": {"gender": 1.0, "age": 0.45, "muscle": 0.3, "weight": 0.25, "height": 0.55}, "skin": "young_caucasian_male",
               "targets": {}},
    "m_old": {"macro": {"gender": 1.0, "age": 0.85, "muscle": 0.2, "weight": 0.5, "height": 0.5}, "skin": "old_caucasian_male",
              "targets": {"stomach-pregnant-incr": 0.2}},
    "f_norm": {"macro": {"gender": 0.0, "age": 0.55, "muscle": 0.3, "weight": 0.5, "height": 0.5, "cupsize": 0.55}, "skin": "middleage_caucasian_female",
               "targets": {}},
    "f_slim": {"macro": {"gender": 0.0, "age": 0.45, "muscle": 0.3, "weight": 0.25, "height": 0.5, "cupsize": 0.5}, "skin": "young_caucasian_female",
               "targets": {}},
    # Sinikka (looks.gd SINIKKA): f_slim isommilla rinnoilla (käyttäjä 2026-12-20: "Sinikalla vois olla isommat rinnat").
    # Oma tyyppi, jotta muut hoikat naiset (f_slim) eivät muutu.
    "f_sinikka": {"macro": {"gender": 0.0, "age": 0.45, "muscle": 0.3, "weight": 0.25, "height": 0.5, "cupsize": 0.95,
                            "firmness": 0.8}, "skin": "young_caucasian_female", "targets": {}},
    "f_heavy": {"macro": {"gender": 0.0, "age": 0.58, "muscle": 0.3, "weight": 0.78, "height": 0.5, "cupsize": 0.7}, "skin": "middleage_caucasian_female",
                "targets": {}},
    "f_bust": {"macro": {"gender": 0.0, "age": 0.5, "muscle": 0.3, "weight": 0.5, "height": 0.5, "cupsize": 1.0}, "skin": "middleage_caucasian_female",
               "targets": {}},  # Helena: iso rintakehä (cupsize 1,0)
    # Titty Twisterin lavatanssija (docs/suunnitelma-strippari-vartalo.md): 90-luvun lavatanssijan mittasuhteet.
    # Hoikka urheilullinen runko makroista (proportions 1,0, firmness 1,0), ja vartalo muotoillaan vapaasti
    # (veisto) niiden mukaisiin ääriviivoihin: rinnat isot, pyöreät, korkealla ja lähellä toisiaan; vyötärö kapea
    # ja kylkikaari poimun alla leveä (n. 0,165 H); lanteet eivät levene rintaa leveämmiksi; pakarat pienet ja pyöreät;
    # reidet hoikat mutta eivät putkia (reikä reisien välissä säilyy). Huulet kuten ennen. Tarkista glb_mitat.py:llä:
    # rangan luut vähintään 3 cm selän pinnasta.
    # leveys: [h, leveys H] tai [h, None] (ei muutosta) tai [h, None, suhde] (rintojen kohdalla, missä alkuperäiset rinnat
    # sotkevat mitatun leveyden). syvyys: [h, syvyys H, etupinnan osuus muutoksesta]. h = korkeus / H. tasoitus: Taubin-
    # kierrokset siirtokentälle. jalat: reiden ja pohkeen leveys sisäreunan ympäri, [h, leveys H] tai [h, None, koko
    # leveys H] (reiden ulkoreuna kapenee sileästi lantiosta polveen, reisirako ennallaan), syvyys osuutena.
    # rinnat: nänni (x, h, eteen) H:n osina, muoto = oktanttiellipsoidi (rx_ulko, rx_sisa, rz_yla, rz_ala; eteen-säde
    # rintakehästä), kierto ulospäin asteina, ylataivutus = yläosan loivuus. Pinta = rintakehän ja rintojen pehmeä yhdiste:
    # k_ala/k_yla = poimun ja yläreunan pyöristys, k_sisa (keskiviivalla, leveys k_sisa_x) = laakso rintojen välissä.
    # alue_* = alue, jonka rintakehä täytetään uudelleen (kalvo 2 = biharmoninen); etuosa ja olka_raja rajaavat kyljet ja
    # käsivarren painot pois. jako = pisteiden tasauskierrokset pinnalla, nanni_muoto = nännin ja pihan kumpu (korkeus,
    # säde, korkeus, säde), tasoitus = Taubin poimun yläpuolella. ylataivutus_ulko/_kulma/_alku = ylä-ulkoneljänneksen
    # (kainalon edessä) lisätaivutus, reuna_siirto = siirron hiipuma kylki- ja olkareunaa kohti pitkin pintaa (H),
    # keskiviiva = rintalastan kaistan tasoitus [leveys H, kierrokset, h-kaista].
    # leveys_tasoitus = tavoiteleveyden Gaussin suodatus vyötärön kaistalla [sigma, h0, h1, h2, h3].
    # selkauurre ja pakarapoimu: syvyys ja leveys H:n osina (leveys_ala = poimun alapuoli). ranka_eteen: rangan nivelet
    # keskiviivalla eteen (H) h-välillä.
    "f_strippari": {"macro": {"gender": 0.0, "age": 0.45, "muscle": 0.45, "weight": 0.28, "height": 0.58, "cupsize": 1.0,
                              "proportions": 1.0, "firmness": 1.0}, "skin": "young_caucasian_female",
                    "targets": {"mouth-upperlip-volume-incr": 0.9, "mouth-lowerlip-volume-incr": 0.9},
                    "veisto": {"leveys": [[0.44, None], [0.48, 0.199], [0.51, 0.197], [0.54, 0.186], [0.57, 0.168],
                                          [0.60, 0.150], [0.635, 0.1335], [0.675, None, 1.15], [0.71, None, 1.12],
                                          [0.75, None]],
                               "leveys_tasoitus": [0.016, 0.56, 0.59, 0.67, 0.70],
                               "syvyys": [[0.45, None], [0.535, 0.108, 0.15], [0.59, 0.105, 0.3], [0.635, 0.096, 0.5],
                                          [0.675, None]],
                               "tasoitus": 10,
                               "jalat": {"leveys": [[0.15, None], [0.20, 0.061], [0.235, 0.064], [0.27, None],
                                                    [0.29, None, 0.1755], [0.32, None, 0.1825], [0.36, None, 0.1895],
                                                    [0.40, None, 0.1935], [0.44, None, 0.1968], [0.47, None]],
                                         "syvyys_osuus": 0.6, "pohje_taakse": 0.003},
                               "rinnat": {"x": 0.051, "h": 0.727, "eteen": 0.125, "rx_ulko": 0.042, "rx_sisa": 0.041,
                                          "rz_yla": 0.060, "rz_ala": 0.040, "kierto": 4, "kallistus": 0, "ylataivutus": 0.9,
                                          "c0": 0.8, "keskus_eteen": 0.0, "k_ala": 0.018, "k_yla": 0.030,
                                          "k_sisa": 0.05, "k_sisa_x": 0.04,
                                          "alue_ulko": 0.08, "alue_sisa": 0.075, "alue_yla": 0.09, "alue_ala": 0.09,
                                          "ylataivutus_ulko": 1.5, "ylataivutus_kulma": 75, "ylataivutus_alku": 0.2,
                                          "etuosa": 0.2, "etuosa_hiipuu": 0.08, "olka_raja": 0.25, "olka_hiipuu": 0.99,
                                          "reuna_siirto": [0.0, 0.09], "kalvo": 2, "esisiirto_r": 0.055,
                                          "jako": 10, "jako_reuna": 2, "nanni": 0, "nanni_r": 0.014,
                                          "nanni_muoto": [0.0012, 0.0075, 0.0005, 0.013],
                                          "tasoitus": 10, "tasoitus_reuna": 2,
                                          "keskiviiva": [0.02, 6, 0.64, 0.67, 0.80, 0.83]},
                               "selkauurre": {"syvyys": 0.0025, "leveys": 0.009, "h": [0.55, 0.59, 0.68, 0.72]},
                               "pakarapoimu": {"syvyys": 0.0045, "leveys": 0.006, "leveys_ala": 0.016, "h": 0.468,
                                               "x": [0.008, 0.02, 0.06, 0.08]},
                               "ranka_eteen": {"maara": 0.0025, "h": [0.57, 0.60, 0.625, 0.66]}}},
    "f_old": {"macro": {"gender": 0.0, "age": 0.85, "muscle": 0.2, "weight": 0.5, "height": 0.45, "cupsize": 0.5}, "skin": "old_caucasian_female",
              "targets": {}},
}
RACE = {"african": 0.05, "asian": 0.05, "caucasian": 0.9}
HAIRS = ["short02", "short03", "short04", "long01", "bob02", "ponytail01"]
SHOES = ["shoes01", "shoes03", "shoes04", "shoes05"]
EYEBROW = "eyebrow001"
EYELASHES = "eyelashes02"


def log(msg):
    print("[mpfb] " + msg)


def mpfb(modname, cls):
    for pkg in ("bl_ext.blender_org.mpfb", "bl_ext.user_default.mpfb", "mpfb"):
        try:
            return getattr(importlib.import_module(pkg + ".services." + modname), cls)
        except ModuleNotFoundError:
            continue
    raise ModuleNotFoundError("mpfb.services." + modname)


def asset(rel):
    return os.path.join(ASSET_ROOT, rel)


def sel(obj):
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)


def bone_world(rig, name):
    b = rig.data.bones[name]
    return rig.matrix_world @ b.head_local, rig.matrix_world @ b.tail_local


def tpose(rig, base):
    """Käännä käsivarret vaaka-asentoon (+-X) ja jalat suoraan alas, leivo asento lepoasennoksi ja runkoon."""
    bpy.context.view_layer.objects.active = rig
    sel(rig)
    bpy.ops.object.mode_set(mode="POSE")
    chains = []
    for s, sx in (("l", 1.0), ("r", -1.0)):
        for n in ("upperarm", "lowerarm", "hand"):
            chains.append(("%s_%s" % (n, s), Vector((sx, 0.0, 0.0))))
        for n in ("thigh", "calf"):
            chains.append(("%s_%s" % (n, s), Vector((0.0, 0.0, -1.0))))
    for name, target in chains:
        pb = rig.pose.bones[name]
        bpy.context.view_layer.update()
        m = rig.matrix_world @ pb.matrix
        head = m.translation.copy()
        cur = (m.to_3x3() @ Vector((0.0, 1.0, 0.0))).normalized()  # luun suunta on sen paikallinen Y
        r = cur.rotation_difference(target).to_matrix().to_4x4()
        t1 = Matrix.Translation(head)
        t0 = Matrix.Translation(-head)
        pb.matrix = rig.matrix_world.inverted() @ (t1 @ r @ t0 @ m)
    bpy.context.view_layer.update()
    bpy.ops.object.mode_set(mode="OBJECT")
    # Runko poseen: modifier käyttöön, sitten asento lepoasennoksi.
    sel(base)
    for m in list(base.modifiers):
        if m.type == "ARMATURE":
            bpy.ops.object.modifier_apply(modifier=m.name)
    sel(rig)
    bpy.ops.object.mode_set(mode="POSE")
    bpy.ops.pose.select_all(action="SELECT")
    bpy.ops.pose.armature_apply()
    bpy.ops.object.mode_set(mode="OBJECT")
    mod = base.modifiers.new("Armature", "ARMATURE")
    mod.object = rig
    base.parent = rig


def keep_part(obj, name, fn):
    """Kopio rungosta, josta fn(bmesh) leikkaa osan pois; nimi name. Palauttaa uuden objektin."""
    new = obj.copy()
    new.data = obj.data.copy()
    new.name = name
    new.data.name = name
    bpy.context.collection.objects.link(new)
    bm = bmesh.new()
    bm.from_mesh(new.data)
    fn(bm)
    bm.to_mesh(new.data)
    bm.free()
    new.data.update()
    return new


def cut(bm, co, no, drop):
    """Leikkaa tason kohdalta ja poista drop-puoli ('inner' tai 'outer'; no osoittaa outer-puolelle)."""
    geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
    bmesh.ops.bisect_plane(bm, geom=geom, plane_co=co, plane_no=no, clear_inner=(drop == "inner"), clear_outer=(drop == "outer"))


def inflate(bm, thickness):
    bm.normal_update()
    for v in bm.verts:
        v.co += v.normal * thickness


def narrow_waist(rig, base, k, sigma=0.07):
    """Vyötärö kapeammaksi vain sivuilta (x): selän ja vatsan syvyys ennallaan, koska selkäranka kulkee selän ihon alla eikä
    selkä saa kuroutua sen päälle. Gaussin käyrä vyötärön kapeimman kohdan ympärillä (spine_01..spine_03 + 6 cm). T-asennon
    jälkeen (luut ja painot valmiit, vaatteet leikataan tästä rungosta); käsivarsien, olkien ja käsien pisteet eivät liiku."""
    s1 = bone_world(rig, "spine_01")[0].z
    s3 = bone_world(rig, "spine_03")[0].z
    arm = {vg.index for vg in base.vertex_groups if vg.name.startswith(("upperarm", "lowerarm", "hand", "thumb", "index",
                                                                         "middle", "ring", "pinky", "clavicle"))}
    torso = [v for v in base.data.vertices if abs(v.co.x) < 0.3 and sum(g.weight for g in v.groups if g.group in arm) < 0.05]

    def width(z):
        xs = [v.co.x for v in torso if abs(v.co.z - z) < 0.006]
        return max(xs) - min(xs) if xs else 9.0

    zw = min((s1 + (s3 + 0.06 - s1) * i / 40.0 for i in range(41)), key=width)
    w0 = width(zw)
    for v in torso:
        v.co.x *= 1.0 - k * math.exp(-((v.co.z - zw) / sigma) ** 2)
    log("vyötärö z %.3f leveys %.3f -> %.3f (vain sivuilta)" % (zw, w0, width(zw)))


ARM_GROUPS = ("upperarm", "lowerarm", "hand", "thumb", "index", "middle", "ring", "pinky")


def _smoothstep(e0, e1, t):
    import numpy as np
    u = np.clip((t - e0) / (e1 - e0), 0.0, 1.0)
    return u * u * (3.0 - 2.0 * u)


def _ctrl_curve(levels, pts, sigma=0.0):
    """Sileä käyrä ohjauspisteiden (h, arvo) läpi: monotoninen paloittain kuutiollinen (PCHIP: ei ylitystä eikä tasanteita
    pisteiden välissä; ääriarvopisteissä ja päissä vaakasuora), pisteiden ulkopuolella päätepisteen arvo. sigma > 0: lisäksi
    Gaussin suodatus (samoissa yksiköissä kuin levels, tasavälinen)."""
    import numpy as np
    pts = sorted(pts)
    x = np.array([p[0] for p in pts], float)
    y = np.array([p[1] for p in pts], float)
    hk = np.diff(x)
    dk = np.diff(y) / hk
    m = np.zeros_like(y)
    for k in range(1, len(x) - 1):
        if dk[k - 1] * dk[k] > 0.0:
            w1, w2 = 2.0 * hk[k] + hk[k - 1], hk[k] + 2.0 * hk[k - 1]
            m[k] = (w1 + w2) / (w1 / dk[k - 1] + w2 / dk[k])
    t = np.clip(levels, x[0], x[-1])
    i = np.clip(np.searchsorted(x, t, side="right") - 1, 0, len(x) - 2)
    hh = hk[i]
    s = (t - x[i]) / hh
    out = ((2 * s ** 3 - 3 * s ** 2 + 1) * y[i] + (s ** 3 - 2 * s ** 2 + s) * hh * m[i] + (-2 * s ** 3 + 3 * s ** 2) * y[i + 1]
           + (s ** 3 - s ** 2) * hh * m[i + 1])
    if sigma > 0.0:
        step = levels[1] - levels[0]
        r = int(3 * sigma / step) + 1
        k_ = np.exp(-0.5 * (np.arange(-r, r + 1) * step / sigma) ** 2)
        out = np.convolve(np.pad(out, r, mode="edge"), k_ / k_.sum(), mode="valid")
    return out


def _nbr_avg(d, e, deg):
    """Naapurien keskiarvo pistekentälle d (N x k) särmien e yli (pisteillä ilman naapureita oma arvo)."""
    import numpy as np
    n = len(d)
    acc = np.empty_like(d)
    for c in range(d.shape[1]):
        acc[:, c] = (np.bincount(e[:, 0], weights=d[e[:, 1], c], minlength=n)
                     + np.bincount(e[:, 1], weights=d[e[:, 0], c], minlength=n))
    return np.where(deg[:, None] > 0, acc / np.maximum(deg, 1)[:, None], d)


def _taubin(d, e, it, lam=0.5, mu=-0.53, keep=None):
    """Taubinin tasoitus (lambda/mu) pistekentälle d verkon särmien e yli: poistaa lyhytaaltoiset kuhmut, mutta ei kutista
    loivaa muotoa kuten pelkkä Laplace. keep: pisteet (bool), joiden arvo ei muutu."""
    import numpy as np
    deg = np.bincount(e.ravel(), minlength=len(d)).astype(float)
    d0 = d.copy()
    for _ in range(it):
        for f in (lam, mu):
            d = d + f * (_nbr_avg(d, e, deg) - d)
            if keep is not None:
                d[keep] = d0[keep]
    return d


def _fill(val, region, e, n, order=2):
    """Täytä kenttä val (N x k) alueella region (bool) Laplacen (order 1: kalvo, ei pullistu reunojen yli) tai kaksinkertaisen
    Laplacen (order 2: jatkaa ympäristön kaltevuutta ja kaarevuutta) nollakohdaksi; alueen ulkopuolen pisteet (1 tai 2
    rengasta) pysyvät. Tasapainoinen verkon Laplace, pienimmän neliösumman ratkaisu tiheänä (alueessa muutama sata pistettä)."""
    import numpy as np
    src = np.concatenate([e[:, 0], e[:, 1]])
    dst = np.concatenate([e[:, 1], e[:, 0]])
    o = np.argsort(src, kind="stable")
    src, dst = src[o], dst[o]
    start = np.searchsorted(src, np.arange(n + 1))
    R = np.nonzero(region)[0]
    n1 = np.unique(dst[region[src]])
    n1 = n1[~region[n1]]
    in1 = np.zeros(n, bool)
    in1[n1] = True
    n2 = np.unique(dst[in1[src]])
    n2 = n2[~(region[n2] | in1[n2])]
    rows = np.concatenate([R, n1]) if order == 2 else R
    S = np.concatenate([R, n1, n2]) if order == 2 else np.concatenate([R, n1])
    col = -np.ones(n, np.int64)
    col[S] = np.arange(len(S))
    Lm = np.zeros((len(rows), len(S)))
    for ri, k in enumerate(rows):
        nb = dst[start[k]:start[k + 1]]
        Lm[ri, col[k]] += 1.0
        np.add.at(Lm[ri], col[nb], -1.0 / len(nb))
    nR = len(R)
    A, B = Lm[:, :nR], Lm[:, nR:]
    x = np.linalg.solve(A.T @ A, -A.T @ (B @ val[S[nR:]]))
    out = val.copy()
    out[R] = x
    return out


def _breast_F(q, radii, shear):
    """Rinnan muotofunktio paikallisissa koordinaateissa q (N x 3; ulos, eteen, ylös; keskipiste origossa): < 0 sisällä.
    Ellipsoidi, jonka säteet (radii = ulos, sisään, eteen, taakse, ylös, alas) vaihtuvat puolelta toiselle pehmeästi
    (smoothstep-vyö, ei taitetta heijastuksissa), ja yläpuoli taivutettu taaksepäin neliöllisesti (eteen-koordinaattiin
    lisätään shear * z^2 / r_ylös, z > 0): yläosa laskee kärjestä loivasti rintakehään eikä kohoa siitä pystysuorana
    hyllynä. shear = luku tai (taivutus, ylä-ulkotaivutus, kulma rad, alku): ylä-ulkotaivutus lisää saman neliöllisen
    taivutuksen suunnassa, joka on kulman verran ylhäältä ulospäin (kainaloa kohti), alkaen alku * säde kärjestä."""
    import numpy as np

    def blend(v, pos, neg, w):
        return neg + (pos - neg) * _smoothstep(-w, w, v)

    sh, sd, phi, u0 = shear if isinstance(shear, (tuple, list)) else (shear, 0.0, 0.0, 0.0)
    wz = 0.3 * min(radii[4], radii[5])
    zs = q[:, 2] * q[:, 2] * _smoothstep(-wz, wz, q[:, 2])
    y = q[:, 1] + sh * zs / radii[4]
    if sd:
        # lisätaivutus ylä-ulkoneljännekseen (kainaloa kohti, kulma phi ylhäältä ulospäin): yläulkoreuna laskee loivasti
        # rintakehään eikä kohoa siitä jyrkkänä reunana
        ru = radii[4] * math.cos(phi) + radii[0] * math.sin(phi)
        u = q[:, 2] * math.cos(phi) + q[:, 0] * math.sin(phi) - u0 * ru  # alkaa u0 * ru kärjestä (ei nännin kohdalla)
        wu = 0.3 * ru
        y = y + sd * u * u * _smoothstep(-wu, wu, u) / ru
    rx = blend(q[:, 0], radii[0], radii[1], 0.3 * min(radii[0], radii[1]))
    ry = blend(y, radii[2], radii[3], 0.3 * min(radii[2], radii[3]))
    rz = blend(q[:, 2], radii[4], radii[5], wz)
    return (q[:, 0] / rx) ** 2 + (y / ry) ** 2 + (q[:, 2] / rz) ** 2 - 1.0


def _smin(a, b, k):
    """Pehmeä minimi (kuutiollinen, toisen derivaatan osalta jatkuva): täsmälleen min(a, b), kun |a - b| > k; k taulukko."""
    import numpy as np
    hk = np.maximum(k - np.abs(a - b), 0.0) / np.maximum(k, 1e-9)
    return np.minimum(a, b) - hk ** 3 * k / 6.0


def _breast_dist(P, E, Rm, radii, shear, eps=0.001):
    """Likimääräinen etumerkillinen etäisyys (m, ulkona +) muodon _breast_F pintaan: (s - 1) / |grad s|, s = sqrt(F + 1)
    (pallolle tarkka). P (N x 3) maailmassa, E keskipiste, Rm paikalliset akselit sarakkeina."""
    import numpy as np
    q = (P - E) @ Rm

    def s(qq):
        return np.sqrt(np.maximum(_breast_F(qq, radii, shear) + 1.0, 0.0))

    s0 = s(q)
    gr = np.stack([(s(q + eps * e) - s(q - eps * e)) / (2.0 * eps) for e in np.eye(3)], axis=1)
    return (s0 - 1.0) / np.maximum(np.linalg.norm(gr, axis=1), 1e-6)


def _breast_axes(sx, kierto, kallistus):
    """Rinnan paikalliset akselit (sarakkeet: ulos, eteen, ylös) maailman koordinaateissa (Blender: -y eteen, +x vasen):
    eteen-akseli kääntyy kierto astetta ulospäin ja kallistus astetta ylöspäin. Oikea rinta (sx -1) on vasemman peilikuva."""
    import numpy as np
    a, b = math.radians(kierto), math.radians(kallistus)
    out = np.array([sx * math.cos(a), math.sin(a), 0.0])
    fwd = np.array([sx * math.sin(a), -math.cos(a), 0.0])
    up = np.array([0.0, 0.0, 1.0])
    fwd, up = fwd * math.cos(b) + up * math.sin(b), -fwd * math.sin(b) + up * math.cos(b)
    return np.stack([out, fwd, up], axis=1)


def _mirror_index(co, tol=0.001):
    """Peilipari jokaiselle pisteelle (x -> -x): lähin peilattu piste tol:n (m) sisällä (KD-puu). Pari puuttuu: -1;
    keskiviivan piste (|x| < tol / 2) on oma parinsa."""
    import numpy as np
    from mathutils import kdtree
    kd = kdtree.KDTree(len(co))
    for i, p in enumerate(co):
        kd.insert(p, i)
    kd.balance()
    mir = np.full(len(co), -1, dtype=np.int64)
    for i, p in enumerate(co):
        _, j, dist = kd.find((-p[0], p[1], p[2]))
        if j is not None and dist < tol:
            mir[i] = j
    return mir


def _breasts(co, isbody, upper, polys, e_body, H, yc_at, fm_at, rv):
    """Rinnat tavoitepintana (topologia ennallaan, vain pisteiden paikat). Rinta = muotofunktio _breast_F: ellipsoidi, jonka
    säde riippuu suunnasta (ulos/sisään, ylös/alas, vaihto pehmeä) ja jonka yläosa on taivutettu loivasti rintakehään
    (ylataivutus). Rintakehä = kalvo W, joka täyttää rinta-alueen sen ympäristön mukaan (kalvo 2 = biharmoninen; alkuperäinen
    rinta häviää). Alue rajataan rintakehän etuosaan (etuosa) ja pois käsivarren painoilta (olka_raja; isompi raja siirtää
    pisteitä, jotka liikkuvat käsivarren mukana, ja asennossa kainalon eteen tulee harjanne).
    Tavoitepinta S on implisiittinen: G = smin(dW, smin(dl, dr, klr), k) = 0, missä dW on etumerkillinen etäisyys kalvoon
    ja dl, dr likimääräiset etäisyydet kumpaankin rintaan (_breast_dist), smin kuutiollinen pehmeä minimi (_smin). S on yksi
    symmetrinen sileä pinta: keskiviivalla ei taitetta (laakso = rintojen keskinäinen pyöristys klr, isompi keskiviivan
    lähellä: k_sisa, k_sisa_x), alapoimu on todellinen pyöristys (k_ala) ja yläreuna pehmeä (k_yla). Pyöristys hiipuu alueen
    reunaa kohti (hiipuu: alueen ellipsin säde, etuosa ja käsivarren paino olka_hiipuu * olka_raja .. olka_raja), joten
    pinta liittyy alueen reunalla rintakehään ilman porrasta. Ylä-ulkoneljännes (kainalon edessä) taivutetaan lisäksi
    loivaksi (ylataivutus_ulko, ylataivutus_kulma, ylataivutus_alku), ja koko siirto hiipuu pitkin pintaa mitatulla
    etäisyydellä alueen kylki- ja olkareunaan (reuna_siirto [alku, loppu] H): käsivarren paino hyppää kainalon edessä
    yhden kolmiorivin matkalla, joten pelkkä painoon perustuva rajaus jättäisi reunaan portaan.
    Projektio: rinnalla jokainen alueen piste siirretään rinnan sisällä olevasta keskuksesta C0 lähtevää sädettä pitkin
    ensimmäiseen G:n merkinvaihtoon (ruudukko ja puolitus); keskiviivan kaistaleella (suora_x) suunta on kalvon sileä normaali
    (piste ei liu'u sivuttain laakson täyttyessä). Pisteiden jako: jako kierrosta tangentiaalista tasoitusta (naapurien
    keskelle, takaisin S:lle, symmetria peilipareilla joka kierroksella), jolloin poimun ja alapuolen kolmiot eivät veny;
    tasoitus hiipuu alueen reunaa kohti (jako_reuna rengasta, ei taitetta reunaan), ja nännin ympäristö
    (jako_nanni * nanni_r) pysyy, jotta ihon nännipiha pysyy kärjessä. Nänni: nanni_muoto = pehmeä
    pyörähdyssymmetrinen kumpu (nännin korkeus ja säde, pihan korkeus ja säde, H) tai nanni > 0 = alkuperäisen pinnan
    paikallinen muoto takaisin. Lopuksi Taubin (tasoitus) alueessa ja muutamassa renkaassa sen ulkopuolella poimun yläpuolella
    ja keskiviivan kaistan etu-takasuuntainen tasoitus (keskiviiva).
    Palauttaa siirtokentän (N x 3)."""
    import numpy as np
    n = len(co)
    h = co[:, 2] / H
    xa, za = rv["x"] * H, rv["h"] * H
    ya = -rv["eteen"] * H
    deg = np.bincount(e_body.ravel(), minlength=n).astype(float)
    front = (yc_at(h) - co[:, 1]) > rv.get("etuosa", 0.35) * (yc_at(h) - fm_at(h))  # rintakehän etuosa, ei kylkiä
    region = np.zeros(n, bool)
    for sx in (1.0, -1.0):
        dx = co[:, 0] * sx - xa
        dz = co[:, 2] - za
        rx = np.where(dx > 0, rv.get("alue_ulko", 0.075), rv.get("alue_sisa", 0.075)) * H
        rz = np.where(dz > 0, rv.get("alue_yla", 0.085), rv.get("alue_ala", 0.075)) * H
        region |= ((dx / rx) ** 2 + (dz / rz) ** 2 < 1.0) & (co[:, 0] * sx > -0.003)
    region &= isbody & front & (upper < rv.get("olka_raja", 0.05))
    log("veisto rinnat: alueessa %d pistettä" % region.sum())

    # 1. Esisiirto: alkuperäinen kärki (nänni) kohti uutta kärkeä sileällä kumpareella (alueen sisällä), jotta nänni osuu
    # ellipsoidin kärkeen ja pisteiden jakauma on lähellä uutta muotoa.
    p = co.copy()
    sides = {}
    for sx in (1.0, -1.0):
        side = region & (co[:, 0] * sx > 0.01 * H)
        iN = np.nonzero(side)[0][np.argmin(co[side, 1])]
        N = co[iN].copy()
        A = np.array([sx * xa, ya, za])
        dx = (co[:, 0] - N[0]) / (rv.get("esisiirto_r", 0.055) * H)
        dz = (co[:, 2] - N[2]) / (rv.get("esisiirto_r", 0.055) * H)
        g = np.clip(1.0 - (dx * dx + dz * dz), 0.0, 1.0) ** 2 * region * (co[:, 0] * sx > 0)
        p += g[:, None] * (A - N)[None, :]
        sides[sx] = (iN, A)
        log("veisto rinta %+d: nänni x %.3f h %.3f eteen %.3f -> x %.3f h %.3f eteen %.3f (H)" % (
            sx, N[0] / H, N[2] / H, -N[1] / H, A[0] / H, A[2] / H, -A[1] / H))

    # 2. Rintakehä: kalvo alueen yli (alkuperäiset paikat reunalla) ja sen BVH säteiden leikkauksia varten.
    W = _fill(co, region, e_body, n, rv.get("kalvo", 1))
    tris_w = np.array([(q[0], q[j], q[j + 1]) for q in polys for j in range(1, len(q) - 1)], dtype=np.int64)
    bvh = BVHTree.FromPolygons([Vector(w) for w in W], tris_w.tolist())
    fn_w = np.cross(W[tris_w[:, 1]] - W[tris_w[:, 0]], W[tris_w[:, 2]] - W[tris_w[:, 0]])  # pinta-alalla painotettu
    vn_w = np.zeros_like(W)
    for c in range(3):
        np.add.at(vn_w, tris_w[:, c], fn_w)
    vn_w /= np.maximum(np.linalg.norm(vn_w, axis=1), 1e-12)[:, None]

    def cast(o, d, fallback):
        hit = bvh.ray_cast(Vector(o), Vector(d), 1.0)
        return hit[3] if hit[0] is not None else fallback

    ax = {sx: _breast_axes(sx, rv.get("kierto", 0.0), rv.get("kallistus", 0.0)) for sx in (1.0, -1.0)}
    ell = {}
    for sx in (1.0, -1.0):
        A = sides[sx][1]
        fwd = ax[sx][:, 1]
        o = A - fwd * 0.12 * H
        proj = 0.12 * H - cast(o, fwd, 0.12 * H - 0.04 * H)
        ry = rv.get("ry", proj / (1.0 + rv.get("keskus_eteen", 0.0)) / H) * H
        E = A - fwd * ry
        radii = (rv["rx_ulko"] * H, rv["rx_sisa"] * H, ry, ry, rv["rz_yla"] * H, rv["rz_ala"] * H)
        C0 = E - fwd * rv.get("c0", 0.8) * ry
        ell[sx] = (E, radii, C0)
        log("veisto rinta %+d: rintakehä %.3f H kärjen takana, ellipsoidin säteet %s H, keskus %.3f H rintakehän edessä" % (
            sx, proj / H, " ".join("%.3f" % (q / H) for q in radii), (proj - ry) / H))

    # 3. Tavoitepinta S: rintakehän ja kummankin rinnan kappaleiden pehmeä yhdiste (etäisyyskentät, kuutiollinen pehmeä
    # minimi). S on yksi symmetrinen sileä pinta: keskiviivalla ei taitetta, ja poimun ja yläreunan pyöristys on todellinen
    # pyöristyssäde pinnan normaalin suunnassa (k_ala alhaalla, k_yla ylhäällä, k_sisa keskiviivan lähellä).
    # Etäisyys alueen kylki- ja olkareunaan pitkin pintaa (m; Dijkstra niistä alueen ulkopuolisista naapuripisteistä,
    # jotka on rajattu pois rintakehän etuosan tai käsivarren painon takia; ellipsin reuna ylhäällä, alhaalla ja sisällä ei
    # ole lähde). Hiipuma alkaa aina reunan sisäpuolelta, vaikka käsivarren paino hyppää yhden kolmiorivin matkalla
    # (kainalon edessä).
    src_ok = ~front | (upper >= rv.get("olka_raja", 0.05))
    import heapq
    ein = e_body[region[e_body[:, 0]] | region[e_body[:, 1]]]
    nbrs = {}
    for a_, b_ in ein:
        l_ = float(np.linalg.norm(co[a_] - co[b_]))
        nbrs.setdefault(a_, []).append((b_, l_))
        nbrs.setdefault(b_, []).append((a_, l_))
    rdist = np.zeros(n)
    rdist[region] = np.inf
    heap = [(0.0, int(v)) for v in nbrs if not region[v] and src_ok[v]]
    heapq.heapify(heap)
    while heap:
        d_, v = heapq.heappop(heap)
        if d_ > rdist[v]:
            continue
        for w_, l_ in nbrs.get(v, ()):
            if region[w_] and d_ + l_ < rdist[w_]:
                rdist[w_] = d_ + l_
                heapq.heappush(heap, (d_ + l_, w_))
    rdist[np.isinf(rdist)] = 1.0

    def bary(fi, q):
        ia, ib, ic = tris_w[fi]
        a_, b_, c_ = W[ia], W[ib], W[ic]
        n0 = np.cross(b_ - a_, c_ - a_)
        nn = max(float(n0 @ n0), 1e-18)
        wb = float(np.cross(q - a_, c_ - a_) @ n0) / nn
        wc = float(np.cross(b_ - a_, q - a_) @ n0) / nn
        return (1.0 - wb - wc) * upper[ia] + wb * upper[ib] + wc * upper[ic]

    def wall_d(P):
        """Etumerkillinen etäisyys kalvoon ja käsivarren paino (upper). Paino luetaan
        kalvolta kohdasta, johon säde rinnan sisäkeskuksesta C0 pisteen P kautta osuu (jatkuva P:n funktio; lähimmän
        pisteen arvo hyppäisi rinnan yläreunan koverassa kulmassa, kun lähin kohta vaihtuu rinnan takaa sen yläpuolelle)."""
        out = np.empty(len(P))
        up = np.empty(len(P))
        for i, pt in enumerate(P):
            v = Vector(pt)
            loc, nrm, fi, dist = bvh.find_nearest(v)
            out[i] = dist if (v - loc).dot(nrm) >= 0.0 else -dist
            c0 = ell[1.0 if pt[0] >= 0.0 else -1.0][2]
            dv = pt - c0
            hit = bvh.ray_cast(Vector(c0), Vector(dv), 0.5 * H)
            if hit[0] is not None:
                up[i] = bary(hit[2], np.array(hit[0]))
            else:
                up[i] = bary(fi, np.array(loc))
        return out, up

    def kfield(P, up):
        """Pyöristyssäde k (m), joka hiipuu alueen reunaa kohti (alueen ellipsi, rintakehän etuosa ja käsivarren paino)."""
        sz = _smoothstep(za - 0.6 * rv["rz_ala"] * H, za + 0.7 * rv["rz_yla"] * H, P[:, 2])
        k = rv.get("k_ala", 0.010) + (rv.get("k_yla", 0.030) - rv.get("k_ala", 0.010)) * sz
        # alueen ellipsin "säde" e (sileä keskiviivan yli: |x| -> sqrt(x^2 + eps^2), ei taitetta x = 0:ssa)
        dx = np.sqrt(P[:, 0] ** 2 + (0.01 * H) ** 2) - xa
        dz = P[:, 2] - za
        rx = np.where(dx > 0, rv.get("alue_ulko", 0.075), rv.get("alue_sisa", 0.075)) * H
        rz = np.where(dz > 0, rv.get("alue_yla", 0.085), rv.get("alue_ala", 0.075)) * H
        e = np.sqrt((dx / rx) ** 2 + (dz / rz) ** 2)
        hh = P[:, 2] / H
        fr = (yc_at(hh) - P[:, 1]) / np.maximum(yc_at(hh) - fm_at(hh), 1e-6)
        et = rv.get("etuosa", 0.35)
        hp = rv.get("hiipuu", [0.6, 0.95])
        f = (1.0 - _smoothstep(hp[0], hp[1], e)) * _smoothstep(et, et + rv.get("etuosa_hiipuu", 0.25), fr)
        ol = rv.get("olka_raja", 0.05)
        f *= 1.0 - _smoothstep(rv.get("olka_hiipuu", 0.5) * ol, ol, up)
        return np.maximum(k * f, 0.002) * H

    shear = (rv.get("ylataivutus", 0.0), rv.get("ylataivutus_ulko", 0.0), math.radians(rv.get("ylataivutus_kulma", 45.0)),
             rv.get("ylataivutus_alku", 0.0))

    def G(P):
        dw, up = wall_d(P)
        k = kfield(P, up)
        # rintojen keskinäinen pyöristys (laakso niiden välissä) voi olla isompi keskiviivan lähellä (k_sisa)
        klr = np.maximum(k, rv.get("k_sisa", 0.0) * H * (1.0 - _smoothstep(0.0, rv.get("k_sisa_x", 0.03) * H, np.abs(P[:, 0]))))
        dl = _breast_dist(P, ell[1.0][0], ax[1.0], ell[1.0][1], shear)
        dr = _breast_dist(P, ell[-1.0][0], ax[-1.0], ell[-1.0][1], shear)
        return _smin(dw, _smin(dl, dr, klr), k)

    def cast_S(C, U, t0, t1, steps):
        """Säteiden C + t U ensimmäinen ulostulo S:stä (G < 0 -> G >= 0) väliltä t0..t1 (taulukot): ruudukko ja puolitus."""
        ts = t0[:, None] + (t1 - t0)[:, None] * np.linspace(0.0, 1.0, steps)[None, :]
        Gs = np.stack([G(C + U * ts[:, j:j + 1]) for j in range(steps)], axis=1)
        out = Gs >= 0.0
        first = np.argmax(out, axis=1)
        ok = out.any(axis=1) & (first > 0)
        first = np.maximum(first, 1)
        lo = ts[np.arange(len(C)), first - 1]
        hi = ts[np.arange(len(C)), first]
        for _ in range(24):
            mid = 0.5 * (lo + hi)
            o = G(C + U * mid[:, None]) >= 0.0
            hi = np.where(o, mid, hi)
            lo = np.where(o, lo, mid)
        return np.where(ok, 0.5 * (lo + hi), np.nan)

    def wall_n(P):
        """Kalvon sileä normaali (pisteiden normaalit kolmion yli painopistekoordinaatein) lähimmässä kohdassa."""
        out = np.empty((len(P), 3))
        for i, pt in enumerate(P):
            loc, _, fi, _ = bvh.find_nearest(Vector(pt))
            a_, b_, c_ = (W[j] for j in tris_w[fi])
            q = np.array(loc)
            n0 = np.cross(b_ - a_, c_ - a_)
            nn = max(float(n0 @ n0), 1e-18)
            wb = float(np.cross(q - a_, c_ - a_) @ n0) / nn
            wc = float(np.cross(b_ - a_, q - a_) @ n0) / nn
            out[i] = (1.0 - wb - wc) * vn_w[tris_w[fi][0]] + wb * vn_w[tris_w[fi][1]] + wc * vn_w[tris_w[fi][2]]
        return out / np.linalg.norm(out, axis=1)[:, None]

    # Projektion suunta: rinnalla säde rinnan sisällä olevasta keskuksesta C0 (kattaa alapuolen ja poimun), keskiviivan
    # kaistaleella rintakehän normaali (piste ei liu'u sivuttain, kun laakso täyttyy; ei taitetta keskiviivalle).
    def proj(P0, wgt, win=None):
        sg = np.where(P0[:, 0] >= 0.0, 1.0, -1.0)
        Cc = np.where(sg[:, None] > 0, ell[1.0][2][None, :], ell[-1.0][2][None, :])
        vv = P0 - Cc
        rr = np.linalg.norm(vv, axis=1)
        dd = wgt[:, None] * vv / np.maximum(rr, 1e-9)[:, None] + (1.0 - wgt)[:, None] * wall_n(P0)
        dd /= np.linalg.norm(dd, axis=1)[:, None]
        if win is None:
            back = wgt * rr + (1.0 - wgt) * 0.04 * H
            tt = cast_S(P0 - dd * back[:, None], dd, np.zeros(len(P0)), back + 0.15 * H, 120) - back
        else:
            tt = cast_S(P0, dd, np.full(len(P0), -win), np.full(len(P0), win), 16)
        ok = ~np.isnan(tt)
        return np.where(ok[:, None], P0 + dd * np.nan_to_num(tt)[:, None], P0), dd, ok

    idx = np.nonzero(region)[0]
    wgt = _smoothstep(rv.get("suora_x", [0.006, 0.02])[0] * H, rv.get("suora_x", [0.006, 0.02])[1] * H, np.abs(p[:, 0]))
    X = co.copy()
    Xi, dirs, ok = proj(p[idx], wgt[idx])
    if (~ok).any():
        log("veisto rinnat: %d sädettä ilman osumaa (paikka ennallaan)" % (~ok).sum())
    X[idx] = Xi
    mir_ = _mirror_index(co)
    has_ = mir_ >= 0

    def symm(Y):
        Ym = Y.copy()
        Ym[has_] = Y[mir_[has_]]
        Ym[has_, 0] *= -1.0
        return 0.5 * (Y + Ym)

    X = symm(X)
    # 4. Pisteiden jako pinnalla: tangentiaalinen tasoitus (pisteet naapuriensa keskelle ja takaisin S:lle) ja symmetria
    # joka kierroksella. Tasaiset särmät kaarevalle pinnalle: poimun ja alapuolen kolmiot eivät veny. Nännin ympäristö
    # pysyy (ihon nännipiha).
    relax = rv.get("jako", 0)
    if relax:
        fixed = np.zeros(n, bool)
        for sx in (1.0, -1.0):
            fixed |= np.linalg.norm(p - sides[sx][1], axis=1) < rv.get("jako_nanni", 1.6) * rv.get("nanni_r", 0.014) * H
        mov = idx[~fixed[idx]]
        # Alueen reunaa kohti tasoitus hiipuu (jako_reuna renkaan matkalla): reunan lähellä pisteet eivät liu'u kiinteiden
        # naapuriensa suhteen (muuten reunaan tulee taite).
        nr_ = int(rv.get("jako_reuna", 0))
        ring = np.where(region, nr_ + 1, 0)
        for k_ in range(1, nr_ + 1):
            near = np.zeros(n, bool)
            near[e_body[:, 0][ring[e_body[:, 1]] == k_ - 1]] = True
            near[e_body[:, 1][ring[e_body[:, 0]] == k_ - 1]] = True
            ring = np.where(near & (ring == nr_ + 1), k_, ring)
        lam = rv.get("jako_lam", 0.5) * np.clip(ring[mov] / float(nr_ + 1), 0.0, 1.0)
        for _ in range(relax):
            avg = _nbr_avg(X, e_body, deg)
            tgt = X[mov] + lam[:, None] * (avg[mov] - X[mov])
            X[mov] = proj(tgt, wgt[mov], 0.03 * H)[0]
            X = symm(X)
    # 5. Nänni ja nännipiha. nanni_muoto [nännin korkeus, säde, pihan korkeus, säde] (H): pyörähdyssymmetrinen pehmeä
    # kumpu kärjen ympärille (ei kiiltojuovaa; peli lisää nännin päälle oman pintapalan). Muuten nanni > 0: alkuperäisen
    # pinnan säteen ero tasoitettuun (paikallinen muoto) takaisin kärjen ympärille.
    if rv.get("nanni_muoto"):
        nh, nr, ah, ar = (q * H for q in rv["nanni_muoto"])
        sgn = np.where(p[:, 0] >= 0.0, 1.0, -1.0)
        C = np.where(sgn[:, None] > 0, ell[1.0][2][None, :], ell[-1.0][2][None, :])
        uX = X - C
        uX /= np.maximum(np.linalg.norm(uX, axis=1), 1e-9)[:, None]
        for sx in (1.0, -1.0):
            dA = np.linalg.norm(p - sides[sx][1], axis=1)
            bump = nh * np.exp(-2.0 * (dA / nr) ** 2) + ah * (1.0 - _smoothstep(0.4 * ar, ar, dA))
            X += uX * (bump * region * (p[:, 0] * sx > 0))[:, None]
    elif rv.get("nanni", 1.0) > 0.0:
        sgn = np.where(p[:, 0] >= 0.0, 1.0, -1.0)
        C = np.where(sgn[:, None] > 0, ell[1.0][2][None, :], ell[-1.0][2][None, :])
        v = p - C
        r = np.linalg.norm(v, axis=1)
        rs = r[:, None].copy()
        for _ in range(rv.get("nanni_tasoitus", 8)):
            rs = np.where(region[:, None], rs + 0.5 * (_nbr_avg(rs, e_body, deg) - rs), rs)
        detail = r - rs[:, 0]
        uX = X - C
        uX /= np.maximum(np.linalg.norm(uX, axis=1), 1e-9)[:, None]
        for sx in (1.0, -1.0):
            dA = np.linalg.norm(p - sides[sx][1], axis=1)
            ma = (1.0 - _smoothstep(0.5 * rv.get("nanni_r", 0.014) * H, rv.get("nanni_r", 0.014) * H, dA)) * region
            X += uX * (detail * ma * rv.get("nanni", 1.0))[:, None]
    new = np.where(region[:, None], X, co)
    D = new - co
    # Siirto hiipuu alueen reunaa kohti (etäisyys reunaan pitkin pintaa, reuna_siirto H): rinta, joka ulottuu käsivarren
    # painoille asti (ylä-ulkoneljännes kainalon edessä), laskee reunavyöhykkeellä loivasti rintakehään eikä katkea
    # yhden kolmiorivin portaaksi.
    if rv.get("reuna_siirto"):
        D *= _smoothstep(rv["reuna_siirto"][0] * H, rv["reuna_siirto"][1] * H, rdist)[:, None]
    # 6. Kevyt Taubin alueen sisällä (ei nännin ympärillä), vain poimun yläpuolella.
    if rv.get("tasoitus", 0):
        free = region.copy()
        for _ in range(rv.get("tasoitus_reuna", 0)):
            grow = free.copy()
            grow[e_body[free[e_body[:, 1]], 0]] = True
            grow[e_body[free[e_body[:, 0]], 1]] = True
            free = grow & isbody
        keep = ~free
        for sx in (1.0, -1.0):
            keep |= np.linalg.norm(p - sides[sx][1], axis=1) < 1.2 * rv.get("nanni_r", 0.014) * H
        Ds = _taubin(D, e_body, rv["tasoitus"], keep=keep)
        wz = _smoothstep(za - 1.1 * rv["rz_ala"] * H, za - 0.5 * rv["rz_ala"] * H, p[:, 2])
        D = D + wz[:, None] * (Ds - D)
    # 7. Keskiviiva: alkuperäisen verkon keskiviivan pistejono on rintalastan kohdalla hieman muita takana (taite), ja
    # rintojen välinen laakso korostaa sitä. Etu-takasuuntainen (y) Laplace kapealla kaistalla keskiviivan ympärillä
    # (keskiviiva: [leveys H, kierrokset, h0, h1, h2, h3]); kaista hiipuu sivuille ja korkeussuunnassa, ja vain etupinta
    # (selän keskiviivan uurre ei muutu).
    if rv.get("keskiviiva"):
        kw_, kit_, k0_, k1_, k2_, k3_ = rv["keskiviiva"]
        fr_m = (yc_at(h) - co[:, 1]) / np.maximum(yc_at(h) - fm_at(h), 1e-6)
        wm = ((1.0 - _smoothstep(0.4 * kw_ * H, kw_ * H, np.abs(co[:, 0]))) * _smoothstep(k0_, k1_, h)
              * (1.0 - _smoothstep(k2_, k3_, h)) * _smoothstep(0.5, 0.8, fr_m) * isbody)
        deg_ = np.bincount(e_body.ravel(), minlength=n).astype(float)
        Y = (co[:, 1] + D[:, 1])[:, None]
        for _ in range(int(kit_)):
            Y = Y + 0.5 * wm[:, None] * (_nbr_avg(Y, e_body, deg_) - Y)
        D[:, 1] = Y[:, 0] - co[:, 1]
    return D


def veisto(rig, base, vc):
    """Vapaa muotoilu T-asennossa (luut ja painot valmiina, ennen ihoa, vaatteita ja hiuksia), verkon topologia ja pisteiden
    järjestys ennallaan (vain paikat muuttuvat). Tavoitteet esikuvista (docs/suunnitelma-strippari-vartalo.md), pituus H = 1.

    1. Profiili siirtokenttänä: rungon leveys (x) ja syvyys (etu- ja takapinta erikseen) mitataan tarkoista
       poikkileikkauksista korkeuden h = z / H funktiona. Leveys skaalataan kohti tavoitetta (vc["leveys"]: [h, leveys/H tai
       None] tai [h, None, suhde]) ja etu- ja takapinta siirtyvät (vc["syvyys"]: [h, syvyys/H tai None, etuosuus]); ohjauspisteiden välissä sileä
       monotoninen käyrä (PCHIP); vc["leveys_tasoitus"] suodattaa tavoiteleveyden vyötärön kaistalla (ei V-kulmaa
       kapeimpaan kohtaan). Takapinta siirtyy kokonaisena (ei skaalausta keskitasosta), joten rangan uurre säilyy, ja
       keskitaso mitataan keskiviivan etupinnasta (rinnat eivät vaikuta). Jalat (vc["jalat"]["leveys"]): reiden ja pohkeen
       leveys kohti tavoitetta sisäreunan ympäri (reisirako säilyy), joko [h, leveys/H] tai [h, None, koko leveys/H] (ulkoreuna
       koko leveyden puoliväliin: reiden ulkoreuna kapenee sileästi lantiosta polveen), syvyys samassa suhteessa (syvyys_osuus).
       Koko kenttä tasoitetaan verkon yli
       (Taubin), joten kuhmuja ei synny. Käsivarret rajataan pois luiden painoilla.
       Tasoituksen jälkeen kapeat yksityiskohdat: selkäuurre (vc["selkauurre"]) ja pakarapoimu (vc["pakarapoimu"];
       leveys_ala = loivempi alapuoli reiden puolella).
    2. Rinnat (vc["rinnat"]) tavoitepintana profiilin jälkeen (_breasts). Koko siirto symmetrisoidaan peilipareilla.
    3. Luut siirretään profiilikentällä (lonkkanivelet ja ranka seuraavat; syvyyssuunnassa luun paikan mukaan etu- ja
       takapinnan siirron välillä, ja vc["ranka_eteen"] siirtää rangan niveliä eteen); käsivarsien luut ja kaikki painot
       ennallaan."""
    import numpy as np
    me = base.data
    n = len(me.vertices)
    co = np.empty(n * 3)
    me.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    names = {vg.index: vg.name for vg in base.vertex_groups}
    arm = np.zeros(n)
    upper = np.zeros(n)
    isbody = np.zeros(n, bool)
    for v in me.vertices:
        for g in v.groups:
            nm = names[g.group]
            if nm.startswith(ARM_GROUPS):
                arm[v.index] += g.weight
                if nm.startswith("upperarm"):
                    upper[v.index] += g.weight
            elif nm.startswith("clavicle"):
                arm[v.index] += 0.5 * g.weight
            elif nm == "body" and g.weight > 0.0:
                isbody[v.index] = True
    H = co[isbody, 2].max()
    mask = np.clip(1.0 - arm, 0.0, 1.0)
    torso = isbody & (arm < 0.3) & (np.abs(co[:, 0]) < 0.25)
    L = np.arange(0.02, 0.90, 0.0025)
    e_all = np.empty(len(me.edges) * 2, dtype=np.int64)
    me.edges.foreach_get("vertices", e_all)
    e_all = e_all.reshape(-1, 2)
    e_body = e_all[isbody[e_all[:, 0]] & isbody[e_all[:, 1]]]
    me.calc_loop_triangles()
    tri = np.empty(len(me.loop_triangles) * 3, dtype=np.int64)
    me.loop_triangles.foreach_get("vertices", tri)
    tri = tri.reshape(-1, 3)
    tri_edges = np.unique(np.sort(np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]]), axis=1), axis=0)

    def gauss(a, sigma):
        r = int(3 * sigma / 0.0025) + 1
        k_ = np.exp(-0.5 * (np.arange(-r, r + 1) * 0.0025 / sigma) ** 2)
        return np.convolve(np.pad(a, r, mode="edge"), k_ / k_.sum(), mode="valid")

    def slices(c, sel_, cols):
        """Poikkileikkaukset tasoilla L: särmien (molemmat päät sel_) ja vaakatason leikkauspisteistä funktiot cols(s)."""
        ed = tri_edges[sel_[tri_edges].all(axis=1)]
        pa, pb = c[ed[:, 0]], c[ed[:, 1]]
        out = [[] for _ in cols]
        for lv in L:
            z = lv * H
            m = (pa[:, 2] - z) * (pb[:, 2] - z) < 0.0
            if m.sum() < 3:
                for o in out:
                    o.append(np.nan)
                continue
            t = (z - pa[m, 2]) / (pb[m, 2] - pa[m, 2])
            s = pa[m] + (pb[m] - pa[m]) * t[:, None]
            for o, f in zip(out, cols):
                o.append(f(s))
        res = []
        for a in out:
            a = np.array(a)
            ok = ~np.isnan(a)
            res.append(gauss(np.interp(L, L[ok], a[ok]), 0.004) if ok.any() else a)
        return res

    def nmin(a):
        return a.min() if len(a) else np.nan

    def measure(c):
        return slices(c, torso, [lambda s: s[:, 0].max() - s[:, 0].min(), lambda s: s[:, 1].min(), lambda s: s[:, 1].max(),
                                 lambda s: nmin(s[np.abs(s[:, 0]) < 0.008 * H, 1])])

    w0, f0, b0, fm0 = measure(co)
    yc = gauss((fm0 + b0) * 0.5, 0.01)  # rungon keskitaso keskiviivan etupinnan ja selän välissä (ei rintoja)

    # 1. Profiili: leveyden suhde ja etu- ja takapinnan siirto ohjauspisteistä.
    if vc.get("leveys"):
        # [h, leveys H] tai [h, null] (ennallaan) tai [h, null, suhde] (rintojen kohdalla, missä mitattu leveys sisältää
        # alkuperäiset rinnat).
        pts = [(it[0], (it[1] / np.interp(it[0], L, w0 / H)) if it[1] is not None else (it[2] if len(it) > 2 else 1.0))
               for it in vc["leveys"]]
        sx_c = _ctrl_curve(L, pts)
        for hh_, r_ in pts:
            log("veisto leveys h %.3f: %.3f -> %.3f (x %.3f)" % (hh_, np.interp(hh_, L, w0 / H), np.interp(hh_, L, w0 / H) * r_, r_))
        if vc.get("leveys_tasoitus"):
            # Tavoiteleveys (ei suhde) Gaussin suodatukseen kaistalla: alkuperäisen verkon terävä kapein kohta ei jää
            # vyötärölle V-kulmaksi. [sigma, h0, h1, h2, h3] H: kaista hiipuu h0..h1 ja h2..h3.
            sg_, h0_, h1_, h2_, h3_ = vc["leveys_tasoitus"]
            tw = w0 / H * sx_c
            band_ = _smoothstep(h0_, h1_, L) * (1.0 - _smoothstep(h2_, h3_, L))
            sx_c = (tw + band_ * (gauss(tw, sg_) - tw)) / (w0 / H)
    else:
        sx_c = np.ones_like(L)
    dF_pts, dB_pts = [], []
    for item in vc.get("syvyys", []):
        hh_, dd = item[0], item[1]
        share = item[2] if len(item) > 2 else 0.5
        if dd is None:
            dF_pts.append((hh_, 0.0))
            dB_pts.append((hh_, 0.0))
            continue
        cur = np.interp(hh_, L, b0 - fm0)
        delta = dd * H - cur
        dF_pts.append((hh_, -delta * share))
        dB_pts.append((hh_, delta * (1.0 - share)))
        log("veisto syvyys h %.3f: %.3f -> %.3f (etu %+.4f taka %+.4f H)" % (hh_, cur / H, dd, delta * share / H, delta * (1 - share) / H))
    dF_c = _ctrl_curve(L, dF_pts) if dF_pts else np.zeros_like(L)
    dB_c = _ctrl_curve(L, dB_pts) if dB_pts else np.zeros_like(L)

    def field(p, m):
        """Rungon profiilikenttä pisteille p (N x 3), maski m (N)."""
        hh = p[:, 2] / H
        d = np.zeros_like(p)
        d[:, 0] = p[:, 0] * (np.interp(hh, L, sx_c) - 1.0) * m
        wb = _smoothstep(-0.02, 0.02, p[:, 1] - np.interp(hh, L, yc))  # 1 takana (+y)
        d[:, 1] = (np.interp(hh, L, dB_c) * wb + np.interp(hh, L, dF_c) * (1.0 - wb)) * m
        return d

    D = field(co, mask)
    # 1b. Jalat: reisi ja pohje kumpikin erikseen, leveys sisäreunan ympäri, syvyys jalan keskitason ympäri.
    vj = vc.get("jalat")
    if vj:
        for sxl in (1.0, -1.0):
            sv = isbody & (co[:, 2] < 0.50 * H) & (co[:, 0] * sxl > 0.002)
            xin, xout, yf, yb = slices(co, sv, [lambda s: np.abs(s[:, 0]).min(), lambda s: np.abs(s[:, 0]).max(),
                                                lambda s: s[:, 1].min(), lambda s: s[:, 1].max()])
            wl_ = (xout - xin) / H
            # [h, leveys H] (sisäreunan ympäri), [h, None] (ennallaan) tai [h, None, W] (koko leveys W H: ulkoreuna W / 2,
            # sisäreuna ja reisirako ennallaan; reiden ulkoreuna kapenee sileästi lantiosta polveen).
            pts = []
            for it in vj["leveys"]:
                hh_ = it[0]
                if it[1] is not None:
                    pts.append((hh_, it[1] / np.interp(hh_, L, wl_)))
                elif len(it) > 2:
                    pts.append((hh_, (0.5 * it[2] - np.interp(hh_, L, xin) / H) / np.interp(hh_, L, wl_)))
                else:
                    pts.append((hh_, 1.0))
            rt_c = _ctrl_curve(L, pts)
            rd_c = 1.0 + (rt_c - 1.0) * vj.get("syvyys_osuus", 0.7)
            if sxl > 0:
                for hh_, r_ in pts:
                    log("veisto jalka h %.3f: reisi %.3f -> %.3f (x %.3f), koko leveys %.3f -> %.3f" % (
                        hh_, np.interp(hh_, L, wl_), np.interp(hh_, L, wl_) * r_, r_, 2 * np.interp(hh_, L, xout) / H,
                        2 * (np.interp(hh_, L, xin) / H + np.interp(hh_, L, wl_) * r_)))
            hh = co[sv, 2] / H
            ycl = np.interp(hh, L, (yf + yb) * 0.5)
            D[sv, 0] += sxl * (np.abs(co[sv, 0]) - np.interp(hh, L, xin)) * (np.interp(hh, L, rt_c) - 1.0)
            back = _smoothstep(-0.01, 0.02, co[sv, 1] - ycl)
            extra = vj.get("pohje_taakse", 0.0) * back * np.interp(hh, L, _ctrl_curve(L, [(0.13, 0.0), (0.22, 1.0), (0.29, 0.0)]))
            D[sv, 1] += (co[sv, 1] - ycl) * (np.interp(hh, L, rd_c) - 1.0) + extra * H
    if vc.get("tasoitus", 0):
        D = _taubin(D, e_body, vc["tasoitus"], keep=~isbody)
    # 1c. Selkäuurre ja pakarapoimu tasoituksen jälkeen (kapeita, tasoitus veisi ne).
    hh = co[:, 2] / H
    behind = co[:, 1] - np.interp(hh, L, yc)  # + = selän puolella
    vs = vc.get("selkauurre")
    if vs:
        hs = vs["h"]
        band = _smoothstep(hs[0], hs[1], hh) * (1.0 - _smoothstep(hs[2], hs[3], hh))
        D[:, 1] -= (vs["syvyys"] * H * np.exp(-0.5 * (co[:, 0] / (vs["leveys"] * H)) ** 2) * band
                    * _smoothstep(0.0, 0.03, behind) * isbody)
    vg = vc.get("pakarapoimu")
    if vg:
        ax = np.abs(co[:, 0]) / H
        xs_ = vg["x"]
        lat = _smoothstep(xs_[0], xs_[1], ax) * (1.0 - _smoothstep(xs_[2], xs_[3], ax))
        # leveys_ala: poimun alapuolen (reiden) leveys; loivempi alareuna ei nosta reiden yläosaa ylöspäin katsovaksi
        # vaaleaksi vyöksi.
        sg_g = np.where(hh < vg["h"], vg.get("leveys_ala", vg["leveys"]), vg["leveys"])
        D[:, 1] -= (vg["syvyys"] * H * np.exp(-0.5 * ((hh - vg["h"]) / sg_g) ** 2) * lat
                    * _smoothstep(0.01, 0.04, behind) * isbody)
    co1 = co + D

    # 2. Rinnat profiloidun rungon päälle.
    if vc.get("rinnat"):
        _, _, b1, fm1 = measure(co1)
        yc1 = gauss((fm1 + b1) * 0.5, 0.01)
        polys = [tuple(pg.vertices) for pg in me.polygons if isbody[list(pg.vertices)].all()]
        D2 = _breasts(co1, isbody, upper, polys, e_body, H, lambda hh: np.interp(hh, L, yc1), lambda hh: np.interp(hh, L, fm1),
                      vc["rinnat"])
        co2 = co1 + D2
    else:
        co2 = co1
    # Symmetria: peilikeskiarvo koko siirrosta (alkuperäinen verkko on symmetrinen).
    # Pisteet ilman paria pitävät oman siirtonsa (niiden x-siirtoa ei saa nollata).
    mir = _mirror_index(co)
    Dt = co2 - co
    has = mir >= 0
    Dm = Dt.copy()
    Dm[has] = Dt[mir[has]]
    Dm[has, 0] *= -1.0
    Dt = 0.5 * (Dt + Dm)
    log("veisto symmetria: %d / %d pisteellä peilipari" % (has.sum(), n))
    new = co + Dt
    me.vertices.foreach_set("co", new.ravel())
    me.update()

    # 3. Luut profiilikentällä (käsivarsien luut eivät liiku). Uudet paikat lasketaan ensin kaikille: yhdistetyn luun pää on
    # vanhemman häntä, ja peräkkäin asetettuna siirto tulisi kahdesti. Syvyyssuunnassa luu siirtyy etu- ja takapinnan
    # siirron välillä sen mukaan, missä kohtaa syvyyttä se on (ranka lähellä selkää liikkuu lähes selän mukana, mutta
    # paksumpi vyötärö kasvattaa rangan ja selän pinnan väliä kuten oikeassa vartalossa).
    fm_s, b_s = gauss(fm0, 0.01), gauss(b0, 0.01)

    def bone_move(p):
        d = field(np.array([[p.x, p.y, p.z]]), np.ones(1))[0]
        hh_ = p.z / H
        fF, bB = np.interp(hh_, L, fm_s), np.interp(hh_, L, b_s)
        t = float(np.clip((p.y - fF) / max(bB - fF, 1e-6), 0.0, 1.0))
        d[1] = np.interp(hh_, L, dF_c) * (1.0 - t) + np.interp(hh_, L, dB_c) * t
        # Rangan nivelet keskiviivalla hieman eteen (MPFB:n oma spine_02 on vain 2,9 cm selän pinnasta; vaatimus 3 cm).
        vr = vc.get("ranka_eteen")
        if vr and abs(p.x) < 0.03 * H:
            hr = vr["h"]
            d[1] -= vr["maara"] * H * _smoothstep(hr[0], hr[1], hh_) * (1.0 - _smoothstep(hr[2], hr[3], hh_))
        return d

    sel(rig)
    bpy.ops.object.mode_set(mode="EDIT")
    mw = rig.matrix_world
    inv = mw.inverted()
    moves = []
    for eb in rig.data.edit_bones:
        if eb.name.startswith(ARM_GROUPS) or eb.name.startswith("clavicle"):
            continue
        for attr in ("head", "tail"):
            p = mw @ getattr(eb, attr)
            moves.append((eb, attr, inv @ (p + Vector(bone_move(p)))))
    for eb, attr, q in moves:
        setattr(eb, attr, q)
    bpy.ops.object.mode_set(mode="OBJECT")
    w1, f1, b1, fm1 = measure(new)
    for lv in (0.48, 0.50, 0.53, 0.56, 0.60, 0.63, 0.65, 0.67, 0.69, 0.72, 0.74, 0.76):
        log("veisto profiili h %.2f: leveys %.3f -> %.3f, syvyys %.3f -> %.3f" % (
            lv, np.interp(lv, L, w0) / H, np.interp(lv, L, w1) / H, np.interp(lv, L, b0 - f0) / H, np.interp(lv, L, b1 - f1) / H))


def breast_geom(rig, body, neck):
    """Rintojen mitat rungosta (Blender: z ylös, -y eteen): kärki (etummainen piste rintakehän korkeudella), sivureuna (suurin |x|
    kärjen korkeudella etupuolella), alapoimu ja kainalo. Alapoimu etuprofiilista (säde edestä taaksepäin kärjen x:llä, 3 mm:n
    välein alas): kun etupinta on vetäytynyt yli 2 cm kärjestä, poimu on viimeinen korkeus ennen kuin pinta lakkaa vetäytymästä
    (rintakehän seinä), tai riippuvan rinnan alla korkeus, jossa säde hyppää rinnasta seinään. Kärjen alla pinta on aluksi lähes pystysuora, joten ehto
    ei koske sitä. Kainalo: alin piste, jonka painavin luu (vain luiden ryhmät; MPFB:n lisäryhmissä paino on 1) on upperarm tai
    clavicle."""
    bones = {vg.index: vg.name for vg in body.vertex_groups if vg.name in rig.data.bones}
    pit = []
    for v in body.data.vertices:
        gs = [g for g in v.groups if g.group in bones]
        if gs and abs(v.co.x) < 0.25 and bones[max(gs, key=lambda g: g.weight).group].startswith(("upperarm", "clavicle")):
            pit.append(v.co.z)
    chest = [v.co for v in body.data.vertices if neck - 0.40 < v.co.z < neck - 0.10 and 0.03 < abs(v.co.x) < 0.2]
    apex = min(chest, key=lambda c: c.y)
    side = [c for c in chest if abs(c.z - apex.z) < 0.05 and -c.y > -apex.y - 0.09 and abs(c.x) < 0.25]
    bm = bmesh.new()
    bm.from_mesh(body.data)
    bvh = BVHTree.FromBMesh(bm)

    def front(z):
        hit = bvh.ray_cast(Vector((abs(apex.x), -2.0, z)), Vector((0.0, 1.0, 0.0)))
        return -hit[0].y if hit[0] is not None else None

    front0 = -apex.y
    prev, last, fold, wall = front0, apex.z, None, front0 - 0.06
    z = apex.z - 0.003
    while z > apex.z - 0.15:
        f = front(z)
        if f is None and front0 - prev > 0.02:
            # Säde ohitti vartalon (kapea vyötärö rinnan kärjen x:n sisäpuolella): poimu on viimeinen osuma, seinä mitataan
            # lähempää keskilinjaa.
            hit = bvh.ray_cast(Vector((abs(apex.x) * 0.6, -2.0, last - 0.006)), Vector((0.0, 1.0, 0.0)))
            fold, wall = last, (-hit[0].y if hit[0] is not None else prev - 0.03)
            break
        if f is not None:
            if prev - f > 0.012:  # hyppy: säde ohitti riippuvan rinnan alareunan ja osui rintakehän seinään
                fold, wall = z, f
                break
            if front0 - prev > 0.02 and f > prev - 0.0006:
                fold, wall = last, prev
                break
            prev, last = f, z
        z -= 0.003
    # Bikinikupin kärki (kolmion yläkulma) ja etupinta siinä: kuppi rajataan alapoimun seinän ja kärjen etupinnan kautta
    # kulkevan kallistetun tason eteen (pystytaso ei käy: karikatyyrin rintakehän yläosa on alapoimun seinää taempana).
    z_top = apex.z + 1.25 * max(apex.z - (fold if fold is not None else apex.z - 0.05), 0.04)
    top_front = front(z_top)
    bm.free()
    g = {"x": abs(apex.x), "y": apex.y, "z": apex.z, "side": max(abs(c.x) for c in side), "fold": fold,
         "armpit": min(pit) if pit else 9.0, "wall_y": -wall, "top_z": z_top,
         "top_y": -(top_front if top_front is not None else wall)}
    log("rinnat: kärki x %.3f z %.3f eteen %.3f, sivu %.3f, alapoimu %s (seinä eteen %.3f), kainalo z %.3f" % (
        g["x"], g["z"], front0, g["side"], "z %.3f" % fold if fold is not None else "ei löytynyt", wall, g["armpit"]))
    return g


def tube_limits(bg, neck):
    """Naisten tuubitopin ylä- ja alareuna: yläreuna enintään 6 mm kainalon alle, alareuna vähintään 1 cm rinnan alapoimun alle.
    Oletusreunat (kaula - 0,15 ja - 0,30) pysyvät, jos ne riittävät."""
    bottom = neck - 0.30
    if bg["fold"] is not None:
        bottom = max(min(bottom, bg["fold"] - 0.01), neck - 0.38)
    return min(neck - 0.15, bg["armpit"] - 0.006), bottom


def cut_line(bm, p, q, inside, drop_outer=True):
    """Leikkaa tasolla, joka sisältää xz-janan p-q ja y-akselin (läpi koko vartalon edestä taakse); inside-pisteen puoli jää."""
    n = Vector((-(q[1] - p[1]), 0.0, q[0] - p[0])).normalized()
    if n.x * (inside[0] - p[0]) + n.z * (inside[1] - p[1]) > 0.0:
        n = -n
    cut(bm, Vector((p[0], 0.0, p[1])), n, "outer")


def join_parts(objs, name):
    """Yhdistä osat yhdeksi objektiksi (ensimmäinen jää)."""
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    o = objs[0]
    o.name = name
    o.data.name = name
    return o


def make_bikini(rig, body, bg, neck, sh_top, pel):
    """Bikinit rungon pinnasta (naiset): yläosa = kolmiokupit rintojen päälle, nauha rinnan alapoimussa selän ympäri ja olkaimet
    kupin kärjestä olan yli selän nauhaan; alaosa = matala, sivuilta kapea, lahjeaukot vinosti haarasta lanteille.
    Leikkaukset tasoilla (suorat reunat). Paksunnus: kupit ja alaosa 6 mm, nauhat 4 mm (jäävät kupin alle)."""
    yc = bone_world(rig, "spine_03")[0].y  # rintakehän keskitaso: kupit vain sen etupuolelta
    fold = bg["fold"] if bg["fold"] is not None else bg["z"] - 0.05
    z_top = bg["top_z"]
    ax = bg["x"]
    # Rintakehän pinnan taso (yz): alapoimun seinä ja kupin kärjen etupinta, 1,2 cm sisempänä. Sen takana oleva kylki ei kuulu kuppiin.
    p1 = Vector((0.0, bg["wall_y"] + 0.012, fold))
    p2 = Vector((0.0, bg["top_y"] + 0.012, z_top))
    d = p2 - p1
    n_back = Vector((0.0, d.z, -d.y)).normalized()
    if n_back.y < 0.0:
        n_back = -n_back

    def cup(sx):
        def fn(bm):
            inflate(bm, 0.006)
            cut(bm, Vector((0, yc, 0)), Vector((0, 1, 0)), "outer")
            cut(bm, p1, n_back, "outer")
            t_ = (sx * (ax - 0.01), z_top)
            i_ = (sx * 0.012, fold - 0.003)
            o_ = (sx * (bg["side"] + 0.006), fold - 0.003)
            mid = ((t_[0] + i_[0] + o_[0]) / 3.0, (t_[1] + i_[1] + o_[1]) / 3.0)
            cut_line(bm, t_, i_, mid)
            cut_line(bm, t_, o_, mid)
            cut(bm, Vector((0, 0, fold - 0.003)), Vector((0, 0, 1)), "inner")
        return fn

    def band(bm):
        inflate(bm, 0.004)
        cut(bm, Vector((0, 0, fold + 0.004)), Vector((0, 0, 1)), "outer")
        cut(bm, Vector((0, 0, fold - 0.012)), Vector((0, 0, 1)), "inner")

    def strap(sx):
        def fn(bm):
            inflate(bm, 0.004)
            xs = sx * (ax - 0.01)
            cut(bm, Vector((xs + 0.006, 0, 0)), Vector((1, 0, 0)), "outer")
            cut(bm, Vector((xs - 0.006, 0, 0)), Vector((-1, 0, 0)), "outer")
            cut(bm, Vector((0, 0, fold)), Vector((0, 0, 1)), "inner")
            cut(bm, Vector((0, 0, sh_top + 0.03)), Vector((0, 0, 1)), "outer")
            dead = [f for f in bm.faces if f.calc_center_median().y < yc and f.calc_center_median().z < z_top - 0.01]
            bmesh.ops.delete(bm, geom=dead, context="FACES")  # edessä vain kupin kärjestä ylös (kuppi peittää liitoksen)
        return fn

    top = [keep_part(body, "Bikini_cup_l", cup(1.0)), keep_part(body, "Bikini_cup_r", cup(-1.0)),
           keep_part(body, "Bikini_band", band), keep_part(body, "Bikini_strap_l", strap(1.0)),
           keep_part(body, "Bikini_strap_r", strap(-1.0))]
    top = join_parts(top, "Shirt_bikini")

    # Alaosa: haaran alapinta keskiviivalla (kuten make_vulva: normaali ei osoita sivulle, joten toisiinsa painuvat reisien
    # sisäpinnat eivät kelpaa) ja lantion puolileveys sivunauhan korkeudella.
    zc = min(v.co.z for v in body.data.vertices if abs(v.co.x) < 0.006 and pel - 0.30 < v.co.z < pel and abs(v.normal.x) < 0.5)
    hx = max(abs(v.co.x) for v in body.data.vertices if abs(v.co.z - (pel - 0.02)) < 0.01 and abs(v.co.x) < 0.4)
    log("bikinit: kuppi z %.3f..%.3f, alaosa haara z %.3f lantio %.3f" % (fold - 0.003, z_top, zc, hx))

    def bottom(bm):
        inflate(bm, 0.006)
        cut(bm, Vector((0, 0, pel - 0.01)), Vector((0, 0, 1)), "outer")
        cut(bm, Vector((0, 0, zc - 0.03)), Vector((0, 0, 1)), "inner")
        for sx in (1.0, -1.0):
            cut_line(bm, (sx * 0.035, zc - 0.005), (sx * (hx + 0.02), pel - 0.03), (0.0, pel - 0.05))

    return [top, keep_part(body, "Pants_bikini", bottom)]


def make_clothes(rig, body, female=False):
    """Paita (lyhyt/pitkä hiha) ja housut (pitkät/lyhyet) rungon pinnasta."""
    pel = bone_world(rig, "pelvis")[0].z
    neck = bone_world(rig, "neck_01")[0].z
    knee = bone_world(rig, "calf_l")[0].z
    ankle = bone_world(rig, "foot_l")[0].z
    elbow = bone_world(rig, "lowerarm_l")[0].x
    shoulder = bone_world(rig, "upperarm_l")[0].x
    wrist = bone_world(rig, "hand_l")[0].x
    mid_sleeve = shoulder + (elbow - shoulder) * 0.55
    log("mitat pelvis %.3f neck %.3f knee %.3f ankle %.3f sleeve %.3f/%.3f" % (pel, neck, knee, ankle, mid_sleeve, wrist))
    parts = []
    # Kaula-aukko: olkapäiden yläpinnan korkeudella (naisilla hartiat ovat kaulaluuta korkeammalla).
    sh_top = max(v.co.z for v in body.data.vertices if 0.12 < abs(v.co.x) < 0.25 and neck - 0.15 < v.co.z < neck + 0.12)
    neck_cut = neck + 0.03  # päälaki pois; varsinainen kaula-aukko leikataan laatikolla (neck_hole)
    neck_y = bone_world(rig, "neck_01")[0].y
    bg = breast_geom(rig, body, neck) if female else None
    tube_top, tube_bottom = tube_limits(bg, neck) if female else (neck - 0.15, neck - 0.30)
    log("kaula z %.3f (olkapää %.3f)" % (neck, sh_top))

    def neck_hole(bm):
        """Kaula-aukko pelkillä leikkaustasoilla (reunat suoria, ei sirpaleita): keskellä (|x| < 0,085) kaikki neck - 0,035:n
        yläpuolella pois, sivuilla leikkaus nousee olkapäälle kallistetulla tasolla (loiva V; aiempi pystyseinä jätti sarvia)."""
        z0 = neck - 0.035
        for sx in (0.085, -0.085):
            geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
            bmesh.ops.bisect_plane(bm, geom=geom, plane_co=Vector((sx, 0, 0)), plane_no=Vector((1, 0, 0)))
        geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
        bmesh.ops.bisect_plane(bm, geom=geom, plane_co=Vector((0, 0, z0)), plane_no=Vector((0, 0, 1)))
        dead = [f for f in bm.faces if abs(f.calc_center_median().x) < 0.085 and f.calc_center_median().z > z0 - 0.001]
        bmesh.ops.delete(bm, geom=dead, context="FACES")
        for sx in (1.0, -1.0):
            side = [f for f in bm.faces if sx * f.calc_center_median().x > 0.085 and f.calc_center_median().z > z0 - 0.001]
            verts = {v for f in side for v in f.verts}
            edges = {e for f in side for e in f.edges}
            bmesh.ops.bisect_plane(bm, geom=list(verts) + list(edges) + side, plane_co=Vector((sx * 0.085, 0, z0)),
                                   plane_no=Vector((-sx * 0.8, 0, 1)).normalized(), clear_outer=True)

    def shirt(bm, xcut):
        inflate(bm, 0.017)  # ensin paksuus (pintanormaalit täydestä verkosta), sitten leikkaus: reunat pysyvät siisteinä
        cut(bm, Vector((0, 0, neck_cut)), Vector((0, 0, 1)), "outer")
        cut(bm, Vector((0, 0, pel - 0.07)), Vector((0, 0, 1)), "inner")
        cut(bm, Vector((xcut, 0, 0)), Vector((1, 0, 0)), "outer")
        cut(bm, Vector((-xcut, 0, 0)), Vector((-1, 0, 0)), "outer")
        neck_hole(bm)

    def tube(bm):
        inflate(bm, 0.008)
        cut(bm, Vector((0, 0, tube_top)), Vector((0, 0, 1)), "outer")
        cut(bm, Vector((0, 0, tube_bottom)), Vector((0, 0, 1)), "inner")
        if not female:  # naisilla ei sivuleikkausta: x = ±0,14 halkaisi topin rintojen kohdalta
            cut(bm, Vector((0.14, 0, 0)), Vector((1, 0, 0)), "outer")
            cut(bm, Vector((-0.14, 0, 0)), Vector((-1, 0, 0)), "outer")

    def pants(bm, zcut, waist=0.10):
        inflate(bm, 0.011)
        cut(bm, Vector((0, 0, pel + waist)), Vector((0, 0, 1)), "outer")
        cut(bm, Vector((0, 0, zcut)), Vector((0, 0, 1)), "inner")

    parts.append(keep_part(body, "Shirt_short", lambda bm: shirt(bm, mid_sleeve)))
    parts.append(keep_part(body, "Shirt_long", lambda bm: shirt(bm, wrist - 0.02)))
    parts.append(keep_part(body, "Pants_long", lambda bm: pants(bm, ankle + 0.07)))
    parts.append(keep_part(body, "Pants_short", lambda bm: pants(bm, knee + 0.10)))
    parts.append(keep_part(body, "Pants_brief", lambda bm: pants(bm, pel - 0.13, 0.02)))
    parts.append(keep_part(body, "Shirt_tube", tube))
    if female:
        parts += make_bikini(rig, body, bg, neck, sh_top, pel)
    for p in parts:
        p.data.materials.clear()
        mat = bpy.data.materials.new("Cloth_" + p.name)
        mat.use_nodes = True
        p.data.materials.append(mat)
    return parts


def shoe_delete_verts(path):
    """mhclo:n delete_verts-lohkon pisteindeksit (muodot 'a - b' ja 'a')."""
    out = set()
    on = False
    for line in open(path):
        t = line.split()
        if not on:
            on = bool(t) and t[0] == "delete_verts"
            continue
        if not t:
            break
        i = 0
        while i < len(t):
            if i + 2 < len(t) and t[i + 1] == "-":
                out.update(range(int(t[i]), int(t[i + 2]) + 1))
                i += 3
            else:
                out.add(int(t[i]))
                i += 1
    return out


def build(kind):
    cfg = ARKKITYYPIT[kind]
    HumanService = mpfb("humanservice", "HumanService")
    TargetService = mpfb("targetservice", "TargetService")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    macro = dict(cfg["macro"])
    macro.setdefault("proportions", 0.5)
    macro.setdefault("cupsize", 0.5)
    macro.setdefault("firmness", 0.5)
    macro["race"] = dict(RACE)
    log("[%s] runko" % kind)
    base = HumanService.create_human(mask_helpers=False, detailed_helpers=True, extra_vertex_groups=True,
                                     feet_on_ground=True, scale=0.1, macro_detail_dict=macro)
    dg = bpy.context.evaluated_depsgraph_get()
    z_ground = min(v.co.z for v in base.evaluated_get(dg).to_mesh().vertices)  # makrojen jälkeen (feet_on_ground)
    base.evaluated_get(dg).to_mesh_clear()
    for name, val in cfg["targets"].items():
        path = TargetService.target_full_path(name)
        TargetService.load_target(base, path, weight=val, name=name)
        kb = base.data.shape_keys.key_blocks.get(name) if base.data.shape_keys else None
        if kb is not None and val > kb.slider_max:
            kb.slider_max = val  # Blender rajaa arvon slider_max:iin (oletus 1,0): karikatyyrin painot yli 1,0
            kb.value = val
            log("target %s: paino %.2f (slider_max nostettu)" % (name, val))
    sel(base)
    if base.data.shape_keys:
        bpy.ops.object.shape_key_remove(all=True, apply_mix=True)  # kaikki muodot kiinteästi verkkoon
    dz = z_ground - min(v.co.z for v in base.data.vertices)
    log("maadoitus: siirto %.4f m" % dz)
    for v in base.data.vertices:
        v.co.z += dz  # jalkojen pituustargetit painoivat jalat maan alle; rigi sovitetaan vasta tämän jälkeen

    log("rigi")
    rig = HumanService.add_builtin_rig(base, "game_engine", import_weights=True)
    for n in ("pelvis", "head", "foot_l", "upperarm_l"):
        log("rigi %s %s %s" % (n, rig.data.bones[n].head_local, rig.data.bones[n].tail_local))
    log("mesh z %.3f..%.3f" % (min(v.co.z for v in base.data.vertices), max(v.co.z for v in base.data.vertices)))
    log("T-asento; rig loc %s scale %s rot %s parent %s; base loc %s scale %s" % (rig.location, rig.scale, rig.rotation_euler, rig.parent, base.location, base.scale))
    log("ennen: x-väli %.3f..%.3f" % (min(v.co.x for v in base.data.vertices), max(v.co.x for v in base.data.vertices)))
    tpose(rig, base)
    if cfg.get("waist_x", 0.0) > 0.0:
        narrow_waist(rig, base, cfg["waist_x"])
    if cfg.get("veisto"):
        veisto(rig, base, cfg["veisto"])
    log("jälkeen: x-väli %.3f..%.3f" % (min(v.co.x for v in base.data.vertices), max(v.co.x for v in base.data.vertices)))
    sel(rig)
    for n in ("upperarm_l", "hand_l"):
        pb = rig.pose.bones[n]
        log("%s pose %s rest head %s tail %s" % (n, pb.matrix.to_quaternion(), rig.data.bones[n].head_local, rig.data.bones[n].tail_local))

    log("iho, silmät, kulmat, ripset")
    HumanService.set_character_skin(asset("skins/%s/%s.mhmat" % (cfg["skin"], cfg["skin"])), base, skin_type="ENHANCED_SSS")
    extras = []
    for folder, nm, kindname in (("eyes", "low-poly", "eyes"), ("eyebrows", EYEBROW, "eyebrows"), ("eyelashes", EYELASHES, "eyelashes")):
        extras.append(HumanService.add_mhclo_asset(asset("%s/%s/%s.mhclo" % (folder, nm, nm)), base, asset_type=kindname,
                                                  subdiv_levels=0, material_type="MAKESKIN"))
    for h in HAIRS:
        try:
            extras.append(HumanService.add_mhclo_asset(asset("hair/%s/%s.mhclo" % (h, h)), base, asset_type="hair",
                                                      subdiv_levels=0, material_type="MAKESKIN"))
        except Exception as e:
            log("hius %s: %s" % (h, e))
    for s in SHOES:
        try:
            extras.append(HumanService.add_mhclo_asset(asset("clothes/%s/%s.mhclo" % (s, s)), base, asset_type="clothes",
                                                      subdiv_levels=0, material_type="MAKESKIN"))
        except Exception as e:
            log("kenkä %s: %s" % (s, e))

    # Kenkien alta pois rungon jalkaterä (mhclo delete_verts): paljas jalka pisteli kengän läpi. Kenkä vaihtuu pelissä, joten
    # poistetaan vain pisteet, jotka jokainen käytetty kenkä peittää (leikkaus): matalan kengän yli ei jää reikää.
    keep = None
    for s_ in SHOES:
        idx = shoe_delete_verts(asset("clothes/%s/%s.mhclo" % (s_, s_)))
        keep = idx if keep is None else keep & idx
    keep = {i for i in keep if i < len(base.data.vertices)}
    extra_parts = make_bare_parts(base, keep, cfg["macro"]["gender"] > 0.5) if LISAT else []
    log("jalkaterän pisteitä poistetaan %d (z %.3f..%.3f)" % (
        len(keep), min(base.data.vertices[i].co.z for i in keep), max(base.data.vertices[i].co.z for i in keep)))
    sel(base)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="DESELECT")
    bpy.ops.object.mode_set(mode="OBJECT")
    for v in base.data.vertices:
        v.select = v.index in keep
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.delete(type="VERT")
    bpy.ops.object.mode_set(mode="OBJECT")

    # Apugeometria pois rungosta ("body"-ryhmä jää).
    sel(base)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="DESELECT")
    base.vertex_groups.active_index = base.vertex_groups["body"].index
    bpy.ops.object.vertex_group_select()
    bpy.ops.mesh.select_all(action="INVERT")
    bpy.ops.mesh.delete(type="VERT")
    bpy.ops.object.mode_set(mode="OBJECT")
    for m in [m for m in base.modifiers if m.type == "MASK"]:
        base.modifiers.remove(m)

    clothes = make_clothes(rig, base, kind.startswith("f_"))
    base.name = "Body"
    for c in clothes:
        c.parent = rig
    height = max(v.co.z for v in base.data.vertices)
    log("pituus %.3f m" % height)
    if LISAT:
        for p in extra_parts:
            p.parent = rig
        return rig, base, extra_parts, extras
    return rig, base, clothes, extras


def make_bare_parts(base, foot_idx, male):
    """Paljaan vartalon lisäosat (vienti --lisat): "Feet" = ne rungon pinnat, jotka kenkien alta poistetaan (sauma osuu
    rungon reunaan pisteestä pisteeseen), ja miehillä "Genitals" = perusverkon apugeometria helper-genital (MakeHuman,
    CC0; makrot muotoilevat sen rungon mukana). Luupainot kopioituvat rungosta; apugeometrialla ei ole rigin painoja,
    joten se sidotaan lantioon (pelvis) ja reisien juureen etäisyyden mukaan."""
    parts = []

    # Vain rungon pintaa: perusverkon apu- ja nivelkappaleet (helper-*, joint-*, esim. maan kuutio) pois.
    aux = {vg.index for vg in base.vertex_groups if vg.name.startswith(("helper-", "joint-"))}
    apu = {v.index for v in base.data.vertices if any(g.group in aux and g.weight > 0.0 for g in v.groups)}
    log("Feet: apupisteitä pois %d" % len(apu & set(foot_idx)))

    def feet(bm):
        bm.verts.ensure_lookup_table()
        dead = [f for f in bm.faces if not any(v.index in foot_idx for v in f.verts) or any(v.index in apu for v in f.verts)]
        bmesh.ops.delete(bm, geom=dead, context="FACES")
        loose = [v for v in bm.verts if not v.link_faces]
        bmesh.ops.delete(bm, geom=loose, context="VERTS")
        # Tarkempi muoto: pehmeä jako (jokainen reuna kahtia, uudet pisteet pyöristetään pinnan mukaan; UV ja painot
        # interpoloituvat). Sauman (nilkka) uudet pisteet palautetaan suoraan reunan keskelle, jotta ne osuvat rungon
        # reunaan eikä rakoa synny.
        n0 = len(bm.verts)
        seam = [e for e in bm.edges if e.is_boundary]
        ends = {e: (e.verts[0].co.copy(), e.verts[1].co.copy()) for e in seam}
        res = bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=1, smooth=1.0, use_grid_fill=True, use_smooth_even=True)
        bm.verts.ensure_lookup_table()
        mids = [(a + b) * 0.5 for a, b in ends.values()]
        fixed = 0
        for v in bm.verts:
            if v.index < n0 or not any(e.is_boundary for e in v.link_edges):
                continue
            v.co = min(mids, key=lambda m: (m - v.co).length_squared)
            fixed += 1
        log("Feet: tihennetty %d -> %d pistettä, saumapisteitä suoristettu %d" % (n0, len(bm.verts), fixed))
        for f in bm.faces:
            f.smooth = True

    parts.append(keep_part(base, "Feet", feet))
    if male:
        gi = base.vertex_groups["helper-genital"].index
        gen = {v.index for v in base.data.vertices if any(g.group == gi and g.weight > 0.5 for g in v.groups)}
        log("helper-genital %d pistettä" % len(gen))

        def genitals(bm):
            dead = [f for f in bm.faces if not all(v.index in gen for v in f.verts)]
            bmesh.ops.delete(bm, geom=dead, context="FACES")
            loose = [v for v in bm.verts if not v.link_faces]
            bmesh.ops.delete(bm, geom=loose, context="VERTS")

        g = keep_part(base, "Genitals", genitals)
        bones = {vg.index: vg.name for vg in g.vertex_groups}
        weighted = sum(1 for v in g.data.vertices if any(bones.get(x.group, "") in ("pelvis", "thigh_l", "thigh_r") and x.weight > 0 for x in v.groups))
        log("Genitals %d pistettä, painotettuja %d" % (len(g.data.vertices), weighted))
        if weighted < len(g.data.vertices):
            for vg in list(g.vertex_groups):
                g.vertex_groups.remove(vg)
            pel = g.vertex_groups.new(name="pelvis")
            for v in g.data.vertices:
                pel.add([v.index], 1.0, "REPLACE")
        parts.append(g)
    else:
        parts.append(make_vulva(base, apu))
    for p in parts:
        p.data.materials.clear()
        mat = bpy.data.materials.new("Skin_" + p.name)
        mat.use_nodes = True
        p.data.materials.append(mat)
        log("%s: %d pistettä, z %.3f..%.3f" % (p.name, len(p.data.vertices), min(v.co.z for v in p.data.vertices),
                                             max(v.co.z for v in p.data.vertices)))
    return parts


def make_vulva(base, apu):
    """Naisen häpy "Genitals" (vienti --lisat; MakeHumanissa ei ole naisen sukuelinten verkkoa). Haaran keskiviivan
    profiilista (y, z) etsitään haaran alapinta (alimmat 8 mm) ja sen etureuna F. Häpy ulottuu keskiviivaa pitkin
    4,5 cm F:stä taaksepäin (välilihaa kohti) ja 2,8 cm F:stä ylös häpykummulle. Rungon pinta tältä alueelta (|x| < 2,6 cm, ei reisien sisäpintoja)
    kopioidaan, tihennetään (3 jakoa, n. 2,5 mm) ja siitä muotoillaan ulkohäpyhuulet: kaksi pehmeää pullistumaa
    (harja 0,85 cm keskeltä, n. 4,5 mm rungon pinnan yli) ja niiden väliin uurre. Reunat ja uurre jäävät 1,5 mm rungon
    pinnan alle, joten saumaa ei näe eikä haaran taivutus nosta reunapaloja esiin. UV ja luupainot rungosta (sama
    ihotekstuuri, taipuu rungon mukana). Blenderin akselit: x sivulle, -y eteen, z ylös."""
    me = base.data
    h_tot = max(v.co.z for v in me.vertices)
    # Keskiviivan pinta: normaali ei osoita sivulle. Lihavilla reisien sisäpinnat painuvat keskiviivalle (x ~ 0),
    # mutta niiden normaalit osoittavat sivuille.
    mid = [v.co.copy() for v in me.vertices
           if v.index not in apu and abs(v.co.x) < 0.006 and v.co.z > 0.35 * h_tot and abs(v.normal.x) < 0.5]
    zmin = min(c.z for c in mid)
    low = [c for c in mid if c.z < zmin + 0.008]
    front = min(low, key=lambda c: c.y)  # alapinnan etureuna
    rear = max(low, key=lambda c: c.y)
    # Profiili: keskiviivan pisteet takaa eteen (y laskee) alapinnan takareunasta ylös häpykummulle; kaarenpituus u
    # etureunasta (negatiivinen taaksepäin).
    prof = sorted({(round(c.y, 4), round(c.z, 4)) for c in mid if c.y <= rear.y + 0.001 and c.z < zmin + 0.09}, key=lambda p: -p[0])
    pts = [Vector(p) for p in prof]
    arc = [0.0]
    for k in range(1, len(pts)):
        arc.append(arc[-1] + (pts[k] - pts[k - 1]).length)
    fu = arc[min(range(len(pts)), key=lambda k: (pts[k] - Vector((front.y, front.z))).length)]
    log("haara: alapinta z %.3f, etureuna y %.3f, takareuna y %.3f, profiilissa %d pistettä" % (zmin, front.y, rear.y, len(pts)))
    U0, U1 = -0.045, 0.028

    def u_of(co):
        """Lähin kohta profiilissa (y, z): kaarenpituus etureunasta ja etäisyys."""
        q = Vector((co.y, co.z))
        best = (1e9, 0.0)
        for k in range(len(pts) - 1):
            a, b = pts[k], pts[k + 1]
            ab = b - a
            t = 0.0 if ab.length_squared == 0 else min(max((q - a).dot(ab) / ab.length_squared, 0.0), 1.0)
            d = (a + ab * t - q).length
            if d < best[0]:
                best = (d, arc[k] + ab.length * t - fu)
        return best[1], best[0]

    def inside(co):
        u, d = u_of(co)
        return abs(co.x) < 0.026 and U0 - 0.012 < u < U1 + 0.012 and d < 0.03

    def smooth(e0, e1, t):
        u = min(max((t - e0) / (e1 - e0), 0.0), 1.0)
        return u * u * (3.0 - 2.0 * u)

    def vulva(bm):
        bm.verts.ensure_lookup_table()
        ok = {v.index: inside(v.co) for v in bm.verts}
        # Reisien sisäpinnat (normaali sivulle) pois: haaran taivutus siirtää niitä eri tavalla kuin runkoa.
        bm.normal_update()
        dead = [f for f in bm.faces if abs(f.normal.x) > 0.55 or any(v.index in apu or not ok[v.index] for v in f.verts)]
        bmesh.ops.delete(bm, geom=dead, context="FACES")
        loose = [v for v in bm.verts if not v.link_faces]
        bmesh.ops.delete(bm, geom=loose, context="VERTS")
        bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=3, use_grid_fill=True)
        bm.normal_update()
        def bulge(v):
            """Huulten pullistuma 0..1 ja uurteen kerroin (ilman reunan häivytystä)."""
            ax = abs(v.co.x)
            u, _ = u_of(v.co)
            env = smooth(U0, U0 + 0.02, u) * (1.0 - smooth(U1 - 0.014, U1, u))
            # Huulet kapenevat päistään (harja 0,85 cm keskeltä, 0,45 cm päissä). Ulkoreuna painuu rungon alle ennen
            # osan reunaa (|x| n. 1,4 cm, nivusen pinnat on jätetty pois), ettei avoin reuna näy.
            mid_w = 0.0045 + 0.004 * smooth(U0, U0 + 0.02, u) * (1.0 - smooth(U1 - 0.022, U1, u))
            lip = math.exp(-((ax - mid_w) / 0.006) ** 2) * (1.0 - smooth(0.0095, 0.0135, ax))
            groove = 0.15 + 0.85 * smooth(0.0, 0.0032, ax)  # uurre keskiviivalla
            return env * lip, groove

        # Pinnat, joissa ei ole muotoa (kaikki pisteet rungon alla), pois: niistä ei ole hyötyä, ja reunaliuska voi
        # taivutuksessa nousta pinnan läpi (f_old).
        raw = {v: bulge(v) for v in bm.verts}
        flat = [f for f in bm.faces if max(raw[v][0] for v in f.verts) < 0.05]
        bmesh.ops.delete(bm, geom=flat, context="FACES")
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
        # Etäisyys osan reunasta pintaa pitkin (Dijkstra): huulet painuvat rungon alle 4 mm ennen jokaista reunaa,
        # myös pois jätettyjen nivuspintojen kohdalla, ettei avoin reuna näy välähdyksenä.
        import heapq
        edge_d = {v: 1.0 for v in bm.verts}
        heap = []
        for v in bm.verts:
            if any(e.is_boundary for e in v.link_edges):
                edge_d[v] = 0.0
                heap.append((0.0, v.index, v))
        heapq.heapify(heap)
        while heap:
            dv, _, v = heapq.heappop(heap)
            if dv > edge_d[v] or dv > 0.01:
                continue
            for e in v.link_edges:
                w = e.other_vert(v)
                nd = dv + e.calc_length()
                if nd < edge_d[w]:
                    edge_d[w] = nd
                    heapq.heappush(heap, (nd, w.index, w))
        moves = []
        for v in bm.verts:
            b, groove = raw[v]
            b *= smooth(0.001, 0.004, edge_d[v])
            moves.append((v, v.normal.copy() * (-0.0015 + 0.006 * b * groove)))
        for v, d in moves:
            v.co += d
        for f in bm.faces:
            f.smooth = True

    part = keep_part(base, "Genitals", vulva)
    # Jakopisteet perivät painot interpoloimalla; varmistus: painoton piste saa lähimmän rungon pisteen painot.
    bare = [v for v in part.data.vertices if not v.groups]
    if bare:
        from mathutils import kdtree
        kd = kdtree.KDTree(len(me.vertices))
        for v in me.vertices:
            kd.insert(v.co, v.index)
        kd.balance()
        names = {vg.index: vg.name for vg in base.vertex_groups}
        for v in bare:
            _, j, _ = kd.find(v.co)
            for g in me.vertices[j].groups:
                part.vertex_groups[names[g.group]].add([v.index], g.weight, "REPLACE")
    # Tarkistus: etäisyys rungon pinnasta (pitää olla 0,6–5,1 mm) ja pisteiden ulottuvuus.
    from mathutils import bvhtree
    import bmesh as _bm
    bb = _bm.new()
    bb.from_mesh(me)
    tree = bvhtree.BVHTree.FromBMesh(bb)
    dists = [tree.find_nearest(v.co)[3] for v in part.data.vertices]
    bb.free()
    log("Genitals (häpy): %d pistettä, painottomia jaossa %d, etäisyys rungosta %.1f..%.1f mm, x %.3f..%.3f, -y %.3f..%.3f, z %.3f..%.3f" % (
        len(part.data.vertices), len(bare), min(dists) * 1000, max(dists) * 1000,
        min(v.co.x for v in part.data.vertices), max(v.co.x for v in part.data.vertices),
        min(-v.co.y for v in part.data.vertices), max(-v.co.y for v in part.data.vertices),
        min(v.co.z for v in part.data.vertices), max(v.co.z for v in part.data.vertices)))
    return part


def save_textures(kind):
    """Tekstuurit jaettuun kansioon assets/characters/mpfb/tex (ei glb:hen): iho 1024 JPEG per tyyppi, muut 512 (silmät 256)."""
    tex = os.path.join(OUT_DIR, "tex")
    os.makedirs(tex, exist_ok=True)
    for img in bpy.data.images:
        if img.size[0] == 0 or img.name in ("Render Result", "Viewer Node"):
            continue
        n = img.name.lower()
        skin = "skinned" in n
        side = 1024 if skin else (256 if ("eye" in n and "brow" not in n and "lash" not in n) else 512)
        if img.size[0] > side:
            img.scale(side, side * img.size[1] // img.size[0])
        alpha = any(k in n for k in ("hair", "bob", "braid", "long", "ponytail", "short", "afro", "brow", "lash"))
        name = "skin_%s" % kind if skin else os.path.splitext(img.name)[0]
        ext = "png" if alpha or not skin and "shoes" not in n else "jpg"
        img.file_format = "PNG" if ext == "png" else "JPEG"
        img.filepath_raw = os.path.join(tex, name + "." + ext)
        img.save()
        log("tekstuuri %s.%s" % (name, ext))


def export_lisat(kind, rig, parts):
    """Vain luuranko ja lisäosat (Feet, Genitals) tiedostoon <tyyppi>_lisa.glb; varsinainen <tyyppi>.glb ei muutu."""
    path = os.path.join(OUT_DIR, kind + "_lisa.glb")
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=False, export_yup=True,
                              export_skins=True, export_animations=False, export_morph=False, export_image_format="NONE",
                              export_tangents=False, export_materials="NONE")
    log("vienti " + path + " %.1f kt" % (os.path.getsize(path) / 1e3))


def export(kind, rig):
    os.makedirs(OUT_DIR, exist_ok=True)
    path = os.path.join(OUT_DIR, kind + ".glb")
    # Nimeä assettiobjektit: hiukset "Hair_<nimi>", kengät "Shoes_<n>".
    for o in bpy.data.objects:
        if o.type != "MESH":
            continue
        n = o.name
        for h in HAIRS:
            if n.lower().startswith(h):
                o.name = "Hair_" + h
        for s in SHOES:
            if n.lower().startswith(s):
                o.name = "Shoes_" + s[-2:]
    save_textures(kind)
    bpy.ops.object.select_all(action="DESELECT")
    for o in bpy.data.objects:
        if o.type in {"ARMATURE", "MESH"}:
            o.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=False, export_yup=True,
                              export_skins=True, export_animations=False, export_morph=False, export_image_format="NONE", export_tangents=False)
    log("vienti " + path + " %.1f Mt" % (os.path.getsize(path) / 1e6))


def main():
    args = [a for a in (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []) if a != "--lisat"]
    kinds = args or list(ARKKITYYPIT)
    for k in kinds:
        rig, base, clothes, extras = build(k)
        if LISAT:
            export_lisat(k, rig, clothes)
        else:
            export(k, rig)


main()
