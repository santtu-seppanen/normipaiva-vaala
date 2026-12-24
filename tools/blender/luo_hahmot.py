"""Pelin hahmojen rungot MPFB 2:lla (MakeHuman Blenderissä): yksi glb per ruumiintyyppi.

Ajo (Blender 5.2 LTS tai 4.5 LTS, MPFB 2.0.18 laajennuksena, MakeHuman system assets purettu MPFB:n käyttäjädataan):
    blender --background --python tools/blender/luo_hahmot.py -- [tyyppi ...]
Tyypit (ARKKITYYPIT): m_norm, m_heavy, m_slim, m_old, f_norm, f_slim, f_sinikka, f_heavy, f_old, f_bust, f_strippari,
m_heavy_old, f_heavy_old. Ilman argumentteja kaikki. Vanhojen ihot tehdään tämän jälkeen: vanha_iho.py. Blender 5.2 kirjoittaa jaettuihin tekstuureihin (tex/) eri metatiedot: palauta ne (git checkout) ja lisää vain uudet.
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
# HAHMO_ULOS: koeleivonta muuhun kansioon kuin peliin.
OUT_DIR = os.environ.get("HAHMO_ULOS") or os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "assets", "characters", "mpfb"))


def _vanhat_kasvot(**muutos):
    """Noin 75–85-vuotiaan kasvot MakeHumanin kasvomuodoista (makron age pyöristää kasvot vain keski-ikäisiksi): posket valahtavat
    ja kuihtuvat, silmäluomet laskeutuvat ja alla on pussit, ohimot painuvat, huulet ohenevat, suupielet kääntyvät alas, nenä
    ja korvat ovat isommat, leuan alla on löysää ihoa. l-/r-alkuiset annetaan parina (avain ilman etuliitettä, "lr:")."""
    t = {"head-age-incr": 0.9, "lr:eye-bag-incr": 0.6, "lr:eye-bag-height-incr": 0.2, "lr:eye-eyefold-down": 0.7,
         "lr:eye-eyefold-angle-down": 0.6, "lr:eye-corner2-down": 0.4, "lr:eye-height2-decr": 0.35, "lr:eye-push2-in": 0.35,
         "lr:cheek-trans-down": 0.8, "lr:cheek-inner-decr": 0.7, "lr:cheek-bones-incr": 0.35, "forehead-temple-decr": 0.7,
         "eyebrows-trans-down": 0.35, "nose-point-down": 0.1, "nose-scale-vert-incr": 0.2, "nose-hump-incr": 0.12,
         "lr:ear-scale-incr": 0.35, "lr:ear-lobe-incr": 0.6, "mouth-upperlip-volume-decr": 0.8,
         "mouth-lowerlip-volume-decr": 0.7, "mouth-upperlip-height-decr": 0.6, "mouth-angles-down": 0.6,
         "mouth-laugh-lines-in": 0.8, "mouth-trans-backward": 0.35, "neck-double-incr": 0.6, "chin-prominent-incr": 0.25,
         "mouth-trans-down": 0.6, "nose-base-up": 0.3}  # ylähuuli pitenee iän myötä (viikset tarvitsevat tilan)
    t.update(muutos)
    out = {}
    for k, v in t.items():
        if k.startswith("lr:"):
            out["l-" + k[3:]] = v
            out["r-" + k[3:]] = v
        elif v:
            out[k] = v
    return out


# Makrot: gender 0 nainen / 1 mies; age 0.5 = 25 v, 1.0 = 90 v; weight 0.5 normaali.
ARKKITYYPIT = {
    "m_norm": {"macro": {"gender": 1.0, "age": 0.55, "muscle": 0.4, "weight": 0.5, "height": 0.55}, "skin": "middleage_caucasian_male",
               "targets": {}},
    "m_heavy": {"macro": {"gender": 1.0, "age": 0.58, "muscle": 0.35, "weight": 0.75, "height": 0.55}, "skin": "middleage_caucasian_male",
                "targets": {"stomach-pregnant-incr": 0.55}},
    "m_slim": {"macro": {"gender": 1.0, "age": 0.45, "muscle": 0.3, "weight": 0.25, "height": 0.55}, "skin": "young_caucasian_male",
               "targets": {}},
    "m_old": {"macro": {"gender": 1.0, "age": 1.0, "muscle": 0.2, "weight": 0.5, "height": 0.5}, "skin": "old_caucasian_male",
              "targets": {"stomach-pregnant-incr": 0.2, **_vanhat_kasvot()}},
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
    "f_old": {"macro": {"gender": 0.0, "age": 1.0, "muscle": 0.2, "weight": 0.5, "height": 0.45, "cupsize": 0.5}, "skin": "old_caucasian_female",
              "targets": _vanhat_kasvot(**{"lr:eye-bag-incr": 0.45, "lr:ear-scale-incr": 0.15, "nose-scale-vert-incr": 0.1, "lr:cheek-bones-incr": 0.5,
                                          "mouth-angles-down": 0.45, "eyebrows-trans-down": 0.15})},
    # Tukevat vanhukset (belly, bulk): pyöreämmät kasvot, riippuvat posket ja kaksoisleuka. Ihotekstuuri on sama kuin
    # m_old:lla ja f_old:lla (mpfb_rig.gd texture_for).
    "m_heavy_old": {"macro": {"gender": 1.0, "age": 1.0, "muscle": 0.25, "weight": 0.74, "height": 0.52}, "skin": "old_caucasian_male",
                    "targets": {"stomach-pregnant-incr": 0.55, **_vanhat_kasvot(**{
                        "head-fat-incr": 0.35, "lr:cheek-inner-decr": 0.1, "lr:cheek-volume-incr": 0.45, "lr:cheek-bones-incr": 0.0,
                        "forehead-temple-decr": 0.2, "neck-double-incr": 1.0, "lr:eye-bag-incr": 0.8, "nose-volume-incr": 0.35,
                        "nose-width2-incr": 0.35, "nose-hump-incr": 0.0, "nose-point-down": 0.0, "nose-scale-vert-incr": 0.0, "chin-width-incr": 0.3, "chin-prominent-incr": 0.0,
                        "lr:eye-push2-in": 0.2, "mouth-angles-down": 0.4})}},
    "f_heavy_old": {"macro": {"gender": 0.0, "age": 1.0, "muscle": 0.25, "weight": 0.72, "height": 0.45, "cupsize": 0.6}, "skin": "old_caucasian_female",
                    "targets": _vanhat_kasvot(**{
                        "head-fat-incr": 0.3, "lr:cheek-inner-decr": 0.1, "lr:cheek-volume-incr": 0.45, "lr:cheek-bones-incr": 0.2,
                        "forehead-temple-decr": 0.2, "neck-double-incr": 1.0, "lr:eye-bag-incr": 0.6, "nose-volume-incr": 0.25,
                        "nose-width2-incr": 0.25, "nose-hump-incr": 0.0, "chin-prominent-incr": 0.0, "lr:ear-scale-incr": 0.15,
                        "nose-scale-vert-incr": 0.0, "eyebrows-trans-down": 0.15, "mouth-angles-down": 0.25})},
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


# Bikinien tyyli tyypeittäin (make_bikini). "ala": "normaali" = matala alaosa, "string" = stringialaosa (_bikini_string:
# pieni etulappu, korkeat sivunauhat solmuineen, string pakaravaossa). "yla": "normaali" = kolmiokupit, alapoimun nauha ja
# olkaimet, "mikro" = pienet kolmiokupit nännipihan päällä ja ohuet nauhat niskaan ja selkään (_bikini_mikro). Muut
# naistyypit: normaali (sama kuin ennen).
BIKINI_TYYLI = {"f_strippari": {"ala": "string", "yla": "mikro"}}


def make_bikini(rig, body, bg, neck, sh_top, pel, kind=""):
    """Bikinit rungon pinnasta (naiset): yläosa = kolmiokupit rintojen päälle, nauha rinnan alapoimussa selän ympäri ja olkaimet
    kupin kärjestä olan yli selän nauhaan; alaosa = matala, sivuilta kapea, lahjeaukot vinosti haarasta lanteille.
    Leikkaukset tasoilla (suorat reunat). Paksunnus: kupit ja alaosa 6 mm, nauhat 4 mm (jäävät kupin alle). Tyypin tyyli
    BIKINI_TYYLI:stä: string-alaosa (_bikini_string) ja mikrokupit (_bikini_mikro)."""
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

    style = BIKINI_TYYLI.get(kind, {})
    if style.get("yla", "normaali") == "mikro":
        ref = [keep_part(body, "Bikini_cup_l", cup(1.0)), keep_part(body, "Bikini_cup_r", cup(-1.0))]  # vertailuala
        ref_area = sum(_area(o) for o in ref)
        for o in ref:
            bpy.data.objects.remove(o, do_unlink=True)
        top = _bikini_mikro(rig, body, bg, neck, sh_top, yc, p1, n_back, ref_area)
    else:
        top = [keep_part(body, "Bikini_cup_l", cup(1.0)), keep_part(body, "Bikini_cup_r", cup(-1.0)),
               keep_part(body, "Bikini_band", band), keep_part(body, "Bikini_strap_l", strap(1.0)),
               keep_part(body, "Bikini_strap_r", strap(-1.0))]
        top = join_parts(top, "Shirt_bikini")

    # Alaosa: haaran alapinta keskiviivalla (kuten make_vulva: normaali ei osoita sivulle, joten toisiinsa painuvat reisien
    # sisäpinnat eivät kelpaa) ja lantion puolileveys sivunauhan korkeudella.
    zc = min(v.co.z for v in body.data.vertices if abs(v.co.x) < 0.006 and pel - 0.30 < v.co.z < pel and abs(v.normal.x) < 0.5)
    hx = max(abs(v.co.x) for v in body.data.vertices if abs(v.co.z - (pel - 0.02)) < 0.01 and abs(v.co.x) < 0.4)
    log("bikinit: kuppi z %.3f..%.3f, alaosa haara z %.3f lantio %.3f" % (fold - 0.003, z_top, zc, hx))
    if style.get("ala", "normaali") == "string":
        return [top, _bikini_string(rig, body, pel, zc, hx)]

    def bottom(bm):
        inflate(bm, 0.006)
        cut(bm, Vector((0, 0, pel - 0.01)), Vector((0, 0, 1)), "outer")
        cut(bm, Vector((0, 0, zc - 0.03)), Vector((0, 0, 1)), "inner")
        for sx in (1.0, -1.0):
            cut_line(bm, (sx * 0.035, zc - 0.005), (sx * (hx + 0.02), pel - 0.03), (0.0, pel - 0.05))

    return [top, keep_part(body, "Pants_bikini", bottom)]


def _split(bm, co, no, only=None):
    """Leikkaa verkon tasolla poistamatta mitään: reuna syntyy tason kohdalle (alue rajataan myöhemmin pintojen
    keskipisteistä, joten jokainen raja on tasoleikkaus eikä porrastu). Alle 0,1 mm tasosta olevat pisteet ovat tasolla
    (ei suikalekolmioita). only(keskipiste): leikkaa vain nämä pinnat."""
    if only is None:
        geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
    else:
        fs = [f for f in bm.faces if only(f.calc_center_median())]
        geom = list({v for f in fs for v in f.verts}) + list({e for f in fs for e in f.edges}) + fs
    bmesh.ops.bisect_plane(bm, geom=geom, plane_co=Vector(co), plane_no=Vector(no).normalized(), dist=0.0001)


def _xz_plane(p, q):
    """Taso, joka sisältää xz-janan p-q ja y-akselin suunnan (edestä katsottuna suora viiva): (piste, normaali)."""
    return Vector((p[0], 0.0, p[1])), Vector((-(q[1] - p[1]), 0.0, q[0] - p[0])).normalized()


def _xy_plane(p, q):
    """Taso, joka sisältää xy-janan p-q ja z-akselin suunnan (alta katsottuna suora viiva): (piste, normaali)."""
    return Vector((p[0], p[1], 0.0)), Vector((q[1] - p[1], -(q[0] - p[0]), 0.0)).normalized()


def _keep_region(bm, inside, min_faces=8):
    """Jätä pinnat, joiden keskipiste on alueella; irtopalat (alle min_faces pintaa) pois. Palauttaa palojen määrän."""
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if not inside(f.calc_center_median())], context="FACES")
    seen, small, n = set(), [], 0
    for f in bm.faces:
        if f in seen:
            continue
        stack, isl = [f], []
        seen.add(f)
        while stack:
            g = stack.pop()
            isl.append(g)
            for e in g.edges:
                for h in e.link_faces:
                    if h not in seen:
                        seen.add(h)
                        stack.append(h)
        if len(isl) < min_faces:
            small += isl
        else:
            n += 1
    if small:
        bmesh.ops.delete(bm, geom=small, context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    return n


def _keep_largest(bm):
    """Jätä vain suurin yhtenäinen pala (leikkausalue voi osua xz-tasossa myös kainaloon tai käsivarteen)."""
    seen, isls = set(), []
    for f in bm.faces:
        if f in seen:
            continue
        stack, isl = [f], []
        seen.add(f)
        while stack:
            g = stack.pop()
            isl.append(g)
            for e in g.edges:
                for h in e.link_faces:
                    if h not in seen:
                        seen.add(h)
                        stack.append(h)
        isls.append(isl)
    isls.sort(key=len)
    for isl in isls[:-1]:
        bmesh.ops.delete(bm, geom=isl, context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    return len(isls)


def _inflate_smooth(bm, thickness, pinta=None, min_d=0.0, rings=3):
    """Paksunnus tasoitettujen normaalien suuntaan (normaali keskiarvona rings renkaan naapureista): kapeissa kuopissa
    (pakaravako, haaran ja nivusen poimut) vastakkaiset seinät eivät siirry toistensa läpi kuten pistenormaaleilla.
    Lopuksi pisteet, jotka jäivät alle min_d rungon pinnasta, siirretään pinnan normaalin suuntaan min_d:hen."""
    bm.normal_update()
    nrm = {v: v.normal.copy() for v in bm.verts}
    for _ in range(rings):
        nrm = {v: (nrm[v] + sum((nrm[e.other_vert(v)] for e in v.link_edges), Vector())).normalized() for v in bm.verts}
    for v in bm.verts:
        v.co += nrm[v] * thickness
    if pinta is not None and min_d > 0.0:
        for v in bm.verts:
            loc, n, fno, _ = pinta.nearest(v.co)
            if (v.co - loc).dot(fno) < min_d:
                v.co = loc + n * min_d


class _Pinta:
    """Rungon pinta bikinien mittoihin ja irto-osien (nauhat, solmut) painoihin, lepoasento (rungon verkon avaruus =
    maailma): säteet, lähin piste, sileä normaali ja luupainot lähimmän pinnan pisteistä painopistekoordinaatein."""

    def __init__(self, rig, body):
        from mathutils.interpolate import poly_3d_calc
        self._poly = poly_3d_calc
        self.bm = bmesh.new()
        self.bm.from_mesh(body.data)
        self.bm.faces.ensure_lookup_table()
        self.bm.normal_update()
        self.bvh = BVHTree.FromBMesh(self.bm)
        bones = set(rig.data.bones.keys())
        self.gname = {vg.index: vg.name for vg in body.vertex_groups if vg.name in bones}
        self.vw = [[(g.group, g.weight) for g in v.groups if g.group in self.gname] for v in body.data.vertices]

    def ray(self, o, d):
        return self.bvh.ray_cast(Vector(o), Vector(d).normalized())[0]

    def front_y(self, x, z):
        h = self.ray((x, -2.0, z), (0, 1, 0))
        return h.y if h is not None else None

    def back_y(self, x, z):
        h = self.ray((x, 2.0, z), (0, -1, 0))
        return h.y if h is not None else None

    def side_x(self, y, z):
        h = self.ray((1.0, y, z), (-1, 0, 0))
        return h.x if h is not None else None

    def nearest(self, p):
        """Lähin pinnan piste, sileä normaali, pinnan normaali ja pinnan indeksi."""
        loc, fno, idx, _ = self.bvh.find_nearest(Vector(p))
        f = self.bm.faces[idx]
        w = self._poly([v.co for v in f.verts], loc)
        n = Vector((0.0, 0.0, 0.0))
        for v, wi in zip(f.verts, w):
            n += v.normal * wi
        return loc, (n.normalized() if n.length > 1e-9 else fno), fno, idx

    def weights(self, p):
        """Luupainot pisteelle p lähimmän pinnan pisteistä (enintään 4, summa 1)."""
        loc, _, _, idx = self.nearest(p)
        f = self.bm.faces[idx]
        acc = {}
        for v, wi in zip(f.verts, self._poly([v.co for v in f.verts], loc)):
            for g, gw in self.vw[v.index]:
                acc[g] = acc.get(g, 0.0) + gw * wi
        top = sorted(acc.items(), key=lambda t: -t[1])[:4]
        s = sum(w for _, w in top) or 1.0
        return [(self.gname[g], w / s) for g, w in top if w > 1e-4]

    def signed(self, p):
        """Etäisyys rungon pinnasta (negatiivinen = rungon sisällä)."""
        loc, _, fno, _ = self.nearest(p)
        d = (Vector(p) - loc)
        return d.length if d.dot(fno) >= 0.0 else -d.length

    def free(self):
        self.bm.free()


def _path(pinta, ctrl, step=0.004, tight=True, smooth=20, axis=None, max_gap=None, relax=0):
    """Nauhan keskiviiva rungon päällä: ctrl = [(piste, nosto)]; ohjauspisteet siirretään pinnalle (nosto normaalin
    suuntaan) ja niiden läpi kulkee Catmull-Rom-käyrä step-välein, nosto interpoloituna. tight: kireä nauha, käyrä nostetaan
    vain sinne, missä se menisi nostoa lähemmäs pintaa (ylittää kuopat); muuten myös liian kaukana olevat pisteet
    palautetaan pinnalle (roikkuva nauhanpää). Lopuksi tasoitus ja nosto vuorotellen (ei sahaa pinnan särmissä).
    axis = vartalon pystyakselin y (x = 0): pinnalle siirto vaakasuoraan säteittäin akselista eikä lähimpään pisteeseen,
    jolloin rinnan kyljen yli kiertävä nauha pysyy suorana eikä liu'u pullistuman reunalle (porras). max_gap: kireä nauha
    saa ylittää notkon enintään tämän päässä pinnasta (joustava nauha painuu notkoon, mutta ei portaana). relax: lopuksi
    näin monta tasoituskierrosta ilman max_gap-rajaa (pyöristää taitteen, jonka raja tekee notkon reunaan)."""
    mg_on = [True]

    def radial(p, lift, keep):
        r = Vector((p.x, p.y - axis, 0.0))
        if r.length < 1e-4:
            return None
        r.normalize()
        h = pinta.bvh.ray_cast(p + r * 0.08, -r, 0.5)
        if h[0] is None:
            return None
        d = (p - h[0]).dot(r)
        if keep and d >= lift:
            if max_gap is not None and mg_on[0] and d > max_gap:
                return h[0] + r * max_gap
            return p
        return h[0] + r * lift

    def snap(p, lift):
        if axis is not None:
            q = radial(p, lift, False)
            if q is not None:
                return q
        loc, n, _, _ = pinta.nearest(p)
        return loc + n * lift

    P = [snap(Vector(p), l) for p, l in ctrl]
    L = [l for _, l in ctrl]
    pts, lifts = [], []
    for k in range(len(P) - 1):
        p0, p1, p2, p3 = P[max(k - 1, 0)], P[k], P[k + 1], P[min(k + 2, len(P) - 1)]
        n = max(1, int((p2 - p1).length / step))
        for i in range(n):
            t = i / n
            pts.append(0.5 * (2.0 * p1 + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t * t * t))
            lifts.append(L[k] + (L[k + 1] - L[k]) * t)
    pts.append(P[-1])
    lifts.append(L[-1])

    def push(p, lift):
        if axis is not None:
            q = radial(p, lift, tight)
            if q is not None:
                return q
        loc, n, fno, _ = pinta.nearest(p)
        d = (p - loc).dot(fno)
        if d >= lift and (tight or d <= lift * 1.4):
            return p
        return loc + n * lift

    pts = [push(p, l) for p, l in zip(pts, lifts)]
    for _ in range(smooth):
        pts = [pts[0]] + [push((pts[i - 1] + pts[i] * 2.0 + pts[i + 1]) * 0.25, lifts[i]) for i in range(1, len(pts) - 1)] + [pts[-1]]
    mg_on[0] = False
    for _ in range(relax):
        pts = [pts[0]] + [push((pts[i - 1] + pts[i] * 2.0 + pts[i + 1]) * 0.25, lifts[i]) for i in range(1, len(pts) - 1)] + [pts[-1]]
    return pts


_KASI = ("upperarm", "lowerarm", "hand", "thumb", "index", "middle", "ring", "pinky")


def _ribbon_weights(pinta, pts, win=3, keep_arm=False):
    """Nauhan painot: lähimmän pinnan painot tasoitettuna nauhaa pitkin (±win näytettä). Oletuksena ilman käsivarren luita
    (nauhanpäät, solmut); keep_arm: kaikki luut kuten iholla, jolloin ihoa pitkin kulkeva nauha (selkänauha kyljessä)
    liikkuu ihon mukana eikä jää käsi ylhäällä kyljen pullistuman sisään."""
    raw = []
    for p in pts:
        w = pinta.weights(p)
        f = [(g, x) for g, x in w if keep_arm or not g.startswith(_KASI)]
        s = sum(x for _, x in f)
        raw.append({g: x / s for g, x in f} if s > 1e-6 else dict(w))
    out = []
    for i in range(len(raw)):
        acc = {}
        ks = range(max(0, i - win), min(len(raw), i + win + 1))
        for k in ks:
            for g, x in raw[k].items():
                acc[g] = acc.get(g, 0.0) + x / len(ks)
        top = sorted(acc.items(), key=lambda t: -t[1])[:4]
        s = sum(x for _, x in top) or 1.0
        out.append([(g, x / s) for g, x in top if x > 1e-4])
    return out


def _anchor_weights(pinta, pts, anchors):
    """Kireän nauhan painot: ankkuripisteissä (kupin kulma, kaulan juuri, selkä) lähimmän pinnan painot kaikkine luineen
    (samat kuin kupilla ja iholla siinä kohdassa) ja niiden välissä lineaarisesti kaaren pituuden mukaan. Nauha liikkuu
    ankkuriensa välissä suorana janana eikä kopioi 1–1,4 cm alla olevan ihon paikallisia painumia (käsi ylhäällä Z-mutka)."""
    idx = sorted({min(range(len(pts)), key=lambda i: (pts[i] - Vector(a)).length) for a in anchors} | {0, len(pts) - 1})
    arc = [0.0]
    for i in range(1, len(pts)):
        arc.append(arc[-1] + (pts[i] - pts[i - 1]).length)
    aw = {i: dict(pinta.weights(pts[i])) for i in idx}
    out = []
    for i in range(len(pts)):
        k = max(j for j in range(len(idx)) if idx[j] <= i)
        a = idx[k]
        b = idx[min(k + 1, len(idx) - 1)]
        t = 0.0 if b == a else (arc[i] - arc[a]) / max(arc[b] - arc[a], 1e-9)
        acc = {}
        for g, x in aw[a].items():
            acc[g] = acc.get(g, 0.0) + x * (1.0 - t)
        for g, x in aw[b].items():
            acc[g] = acc.get(g, 0.0) + x * t
        top = sorted(acc.items(), key=lambda q: -q[1])[:4]
        sm = sum(x for _, x in top) or 1.0
        out.append([(g, x / sm) for g, x in top if x > 1e-4])
    return out


def _ribbon(pinta, pts, width, thick=0.0012, taper_end=False, taper_start=0, anchors=None, keep_arm=False):
    """Litteä nauha (poikkileikkaus width x thick, päät suljettu) keskiviivan pts mukaan; nauhan alapinta on keskiviivalla
    ja leveyssuunta pinnan suuntainen. taper_start = näytteiden määrä, jolla nauha ohenee ja kapenee alkuun (nauha tulee
    kupin pinnasta eikä alussa näy päätyä). anchors: kireän nauhan ankkuripisteet painoille (_anchor_weights); muuten
    _ribbon_weights. Palauttaa (pisteet, pinnat, painot)."""
    verts, faces, wts = [], [], []
    m = len(pts)
    pw = _anchor_weights(pinta, pts, anchors) if anchors is not None else _ribbon_weights(pinta, pts, keep_arm=keep_arm)
    # Pinnan normaalit tasoitetaan nauhaa pitkin (±4 näytettä): lähin pinta voi vaihtua kesken nauhan (rinnan sivu ->
    # kylki), jolloin nauha kiertyisi syrjälleen (porras).
    raw = [pinta.nearest(p)[1] for p in pts]
    nrm = []
    for i in range(m):
        a = sum((raw[k] for k in range(max(0, i - 4), min(m, i + 5))), Vector())
        nrm.append(a.normalized() if a.length > 1e-9 else raw[i])
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, m - 1)] - pts[max(i - 1, 0)]).normalized()
        n = nrm[i]
        b = t.cross(n).normalized()
        n = b.cross(t).normalized()
        hw = width * 0.5 * (1.0 - 0.45 * max(0.0, (i - (m - 4)) / 3.0) if taper_end else 1.0)
        th = thick
        if taper_start and i < taper_start:
            k = _sst(0.0, 1.0, i / float(taper_start))
            hw *= 0.35 + 0.65 * k
            th *= 0.15 + 0.85 * k
        w = pw[i]
        for q in (p + b * hw, p - b * hw, p - b * hw + n * th, p + b * hw + n * th):
            verts.append(q)
            wts.append(w)
    for i in range(m - 1):
        a, c = 4 * i, 4 * (i + 1)
        for k in range(4):
            k2 = (k + 1) % 4
            faces.append((a + k, a + k2, c + k2, c + k))
    faces.append((3, 2, 1, 0))
    e = 4 * (m - 1)
    faces.append((e, e + 1, e + 2, e + 3))
    return verts, faces, wts


def _knot(pinta, c, t, n, r=(0.009, 0.006, 0.004), seg=10, rings=6):
    """Solmu: litistetty ellipsoidi keskipisteessä c (t = nauhan suunta, n = pinnan normaali), painot lähimmästä pinnasta."""
    t = Vector(t).normalized()
    n = Vector(n).normalized()
    b = n.cross(t).normalized()
    t = b.cross(n).normalized()
    w = pinta.weights(c)
    verts, faces, wts = [], [], []
    verts.append(c - n * r[2])
    for j in range(1, rings):
        th = math.pi * j / rings
        for i in range(seg):
            ph = 2.0 * math.pi * i / seg
            verts.append(c + t * (r[0] * math.sin(th) * math.cos(ph)) + b * (r[1] * math.sin(th) * math.sin(ph)) - n * (r[2] * math.cos(th)))
    verts.append(c + n * r[2])
    top = len(verts) - 1
    for i in range(seg):
        faces.append((0, 1 + (i + 1) % seg, 1 + i))
    for j in range(rings - 2):
        for i in range(seg):
            a = 1 + j * seg
            faces.append((a + i, a + (i + 1) % seg, a + seg + (i + 1) % seg, a + seg + i))
    last = 1 + (rings - 2) * seg
    for i in range(seg):
        faces.append((last + i, last + (i + 1) % seg, top))
    wts = [w] * len(verts)
    return verts, faces, wts


def _gen_object(name, body, pieces):
    """Irto-osat (nauhat, solmut) yhdeksi objektiksi: samat luuryhmät nimillä kuin rungossa ja UV-kartta samalla nimellä,
    jotta yhdistäminen rungon kopioon (join_parts) pitää yhden UV:n ja painot."""
    verts, faces, wts = [], [], []
    for v, f, w in pieces:
        o = len(verts)
        verts += [tuple(p) for p in v]
        faces += [tuple(i + o for i in ff) for ff in f]
        wts += w
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])  # suljetut kappaleet: normaalit ulospäin
    bm.to_mesh(me)
    bm.free()
    me.update()
    for p in me.polygons:
        p.use_smooth = True
    uvname = body.data.uv_layers.active.name if body.data.uv_layers.active else "UVMap"
    me.uv_layers.new(name=uvname)
    obj = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(obj)
    obj.matrix_world = body.matrix_world.copy()
    groups = {}
    for i, w in enumerate(wts):
        for g, x in w:
            if g not in groups:
                groups[g] = obj.vertex_groups.new(name=g)
            groups[g].add([i], x, "REPLACE")
    return obj


def _area(obj):
    return sum(p.area for p in obj.data.polygons)


def _cloth_report(name, obj, pinta, skip=None):
    """Tarkistus lokiin: pienin etäisyys rungon pinnasta (negatiivinen = ihon sisällä), pisteet alle 2 mm, palat."""
    d = []
    for v in obj.data.vertices:
        p = obj.matrix_world @ v.co
        if skip is not None and skip(p):
            continue
        d.append((pinta.signed(p), p))
    d.sort(key=lambda t: t[0])
    worst = ", ".join("%.1f mm (%.3f, %.3f, %.3f)" % (x * 1000, p.x, p.y, p.z) for x, p in d[:4])
    d = [x for x, _ in d]
    low = sum(1 for x in d if x < 0.002)
    log("%s: %d pistettä, %d pintaa, etäisyys rungosta min %.1f mm, 1 %% %.1f mm, mediaani %.1f mm, alle 2 mm %d" % (
        name, len(obj.data.vertices), len(obj.data.polygons), d[0] * 1000, d[len(d) // 100] * 1000, d[len(d) // 2] * 1000, low))
    log("%s: lähimmät %s" % (name, worst))
    return d[0]


def _vulva_box(body):
    """Häpyosan (make_vulva) ulottuvuus samasta keskiviivan profiilista: (y edessä, y takana, z alin, z ylin). Leveys on
    make_vulvan huulten mukaan vakio (|x| < 1,6 cm)."""
    me = body.data
    h_tot = max(v.co.z for v in me.vertices)
    mid = [v.co.copy() for v in me.vertices if abs(v.co.x) < 0.006 and v.co.z > 0.35 * h_tot and abs(v.normal.x) < 0.5]
    zmin = min(c.z for c in mid)
    low = [c for c in mid if c.z < zmin + 0.008]
    front = min(low, key=lambda c: c.y)
    rear = max(low, key=lambda c: c.y)
    prof = sorted({(round(c.y, 4), round(c.z, 4)) for c in mid if c.y <= rear.y + 0.001 and c.z < zmin + 0.09}, key=lambda p: -p[0])
    pts = [Vector(p) for p in prof]
    arc = [0.0]
    for k in range(1, len(pts)):
        arc.append(arc[-1] + (pts[k] - pts[k - 1]).length)
    fu = arc[min(range(len(pts)), key=lambda k: (pts[k] - Vector((front.y, front.z))).length)]

    def at(u):
        u = min(max(u, arc[0]), arc[-1])
        for k in range(len(pts) - 1):
            if arc[k] <= u <= arc[k + 1]:
                t = (u - arc[k]) / max(arc[k + 1] - arc[k], 1e-9)
                return pts[k].lerp(pts[k + 1], t)
        return pts[-1]

    back, top = at(fu - 0.045), at(fu + 0.028)
    return min(top.x, front.y), back.x, zmin, max(top.y, zmin)


def _sst(e0, e1, t):
    """Smoothstep skalaarille (0 kohdassa e0, 1 kohdassa e1)."""
    u = min(max((t - e0) / (e1 - e0), 0.0), 1.0)
    return u * u * (3.0 - 2.0 * u)


class _Ref:
    """Sileä vertailupinta bikinien kankaalle: tihennetty (sileä jako) kopio rungon pinnasta. Lähin piste ja interpoloitu
    normaali; kangas mitoitetaan tämän mukaan, jolloin rungon karkeat (1–2 cm) monikulmiot eivät näy kankaan varjostuksessa."""

    def __init__(self, bm):
        from mathutils.interpolate import poly_3d_calc
        self._poly = poly_3d_calc
        self.bm = bm.copy()
        self.bm.verts.index_update()
        self.bm.faces.index_update()  # BVH:n tulos on pinnan indeksi: kopion indeksit ajan tasalle ennen puuta
        self.bm.faces.ensure_lookup_table()
        self.bm.normal_update()
        self.bvh = BVHTree.FromBMesh(self.bm)

    def nearest(self, p):
        loc, fno, idx, _ = self.bvh.find_nearest(Vector(p))
        f = self.bm.faces[idx]
        n = Vector((0.0, 0.0, 0.0))
        for v, wi in zip(f.verts, self._poly([v.co for v in f.verts], loc)):
            n += v.normal * wi
        return loc, (n.normalized() if n.length > 1e-9 else fno)

    def free(self):
        self.bm.free()


def _vulva_geom(body, pinta):
    """Häpyosan (make_vulva) verkko bikinien mitoitukseen: sama runko ja sama koodi kuin --lisat-viennin Genitals, joten
    verkko on sama. Pintojen normaalit käännetään tarvittaessa ulospäin (rungon normaalin puolelle). Väliaikainen objekti
    poistetaan; palauttaa (BVH, pisteet) rungon verkon avaruudessa tai None."""
    try:
        g = make_vulva(body, set())
    except Exception as e:  # noqa: BLE001 (mitoitus ilman häpyosaa: _vulva_box)
        log("string: häpyosan verkkoa ei saatu (%s)" % e)
        return None
    bm = bmesh.new()
    bm.from_mesh(g.data)
    bm.normal_update()
    if sum(f.normal.dot(pinta.nearest(f.calc_center_median())[1]) for f in bm.faces) < 0.0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
        bm.normal_update()
    pts = [v.co.copy() for v in bm.verts]
    bvh = BVHTree.FromBMesh(bm)
    bm.free()
    me = g.data
    bpy.data.objects.remove(g, do_unlink=True)
    bpy.data.meshes.remove(me)
    return bvh, pts


def _membrane(bm, ref, pinta, c_edge, c_base, c_min, iters=100, lam=0.5, kappa=0.01, vul=None, gap=0.0012, smooth=0, fixed=None):
    """Kireä kangas: pisteet liikkuvat vain vertailupinnan normaalin suuntaan (ei liukumista pinnan suuntaan). Reunapisteet
    kiinni c_edge:n päässä vertailupinnasta (reuna myötäilee ihoa: ei rakoa reunan alle), sisäpisteille Laplace-tasoitus ja
    heikko jousi c_base:en (kangas ylittää kuopat ja poimut, mutta palaa ihon lähelle n. 2 cm:n matkalla). Rajoitteet joka
    kierroksella: vähintään c_min rungon pinnasta ja gap häpyosan (vul) pinnasta, jolloin kangas kaartuu häpyosan yli sileänä
    kumpuna eikä painu huulten väliin. Lopuksi smooth kierrosta Taubin-tasoitusta myös pinnan suuntaan (ei kutista):
    leikkausreunojen porrastus ja rypyt pois; reunapisteet tasoitetaan vain reunaa pitkin ja palautetaan c_edge:n päähän."""
    bm.verts.index_update()
    vs = list(bm.verts)
    ix = {v: i for i, v in enumerate(vs)}
    P = [v.co.copy() for v in vs]
    B, N = [], []
    for p in P:
        b, n = ref.nearest(p)
        B.append(b)
        N.append(n)
    fx = [v.index in fixed for v in vs] if fixed else [False] * len(vs)
    bnd = [any(e.is_boundary for e in v.link_edges) and not fx[i] for i, v in enumerate(vs)]
    nb = [[ix[e.other_vert(v)] for e in v.link_edges] for v in vs]
    free = [i for i in range(len(vs)) if not bnd[i] and not fx[i] and nb[i]]
    for i in range(len(vs)):
        if bnd[i]:
            P[i] = B[i] + N[i] * c_edge

    def constrain(i):
        body_c(i)
        if vul is not None:
            vul_c(i)
            body_c(i)

    def body_c(i):
        p = P[i]
        loc, nl, fno, _ = pinta.nearest(p)
        d = (p - loc).dot(fno)
        if d < c_min:  # normaalin suuntaan, jos se osoittaa ulos pinnasta; muuten lähimmästä pisteestä (ei karkaa)
            k = N[i].dot(fno)
            p = p + N[i] * ((c_min - d) / k) if k > 0.5 else p + nl * (c_min - d)  # ei lähimpään pisteeseen: kapeassa
            # vaossa useampi piste osuisi samaan kohtaan (nollapinta-alaiset kolmiot)
        P[i] = p

    def vul_c(i):
        p = P[i]
        q, nq, _, dist = vul.find_nearest(p, 0.03)
        if q is not None:
            s = (p - q).dot(nq)
            if s < gap and (p - q - nq * s).length < 0.0005:
                k = N[i].dot(nq)
                p = p + N[i] * ((gap - s) / k) if k > 0.5 else p + nq * (gap - s)
        P[i] = p

    for _ in range(iters):
        upd = []
        for i in free:
            m = sum((P[j] for j in nb[i]), Vector()) / len(nb[i])
            n = N[i]
            upd.append((i, P[i] + n * (lam * (m - P[i]).dot(n) + kappa * (B[i] + n * c_base - P[i]).dot(n))))
        for i, p in upd:
            P[i] = p
        for i in free:
            constrain(i)
    bnb = [[ix[e.other_vert(v)] for e in v.link_edges if e.is_boundary] for v in vs]
    for it in range(2 * smooth):
        f = 0.5 if it % 2 == 0 else -0.53
        upd = []
        for i in range(len(vs)):
            nbs = bnb[i] if bnd[i] else nb[i]
            if nbs:
                m = sum((P[j] for j in nbs), Vector()) / len(nbs)
                upd.append((i, P[i] + (m - P[i]) * f))
        for i, p in upd:
            P[i] = p
        for i in range(len(vs)):
            if bnd[i]:
                b, n = ref.nearest(P[i])
                P[i] = b + n * c_edge
                N[i] = n
    for i in range(len(vs)):
        if bnd[i]:
            b, n = ref.nearest(P[i])
            P[i] = b + n * c_edge
        constrain(i)
        vs[i].co = P[i]


def _crotch_strip(bm, body, pinta, vul, y0, y1, g_half, floor_at, corner_at, xmax0, zmax0, xmax1, zmax1,
                  c_edge, c_base, c_min, vz0, step=0.002, half_cols=10, iters=200, kappa=0.02, gap=0.0012, relax=80):
    """Haarakaistale omana säännöllisenä verkkona etulapun (reuna tasossa y = y0) ja stringin (reuna tasossa y = y1)
    välissä: rivit 2 mm:n välein y:n suunnassa, sarakkeet x = v·g_half(y). Rungon kopio ei sovi tähän: haaran alapinta on
    harva ja sisäreidet pystysuoria, joten tasoleikkaukset jäävät rosoisiksi. Korkeus alhaalta: kangas c_base haaran
    alapinnan alla, reunat c_edge; kireys korkeuskenttänä (naapurien keskiarvo, heikko jousi c_base:en), rajoitteina
    vähintään c_min rungosta ja gap häpyosan pinnasta (säteet alhaalta). Ensimmäinen ja viimeinen rivi liitetään
    olemassa oleviin reunapisteisiin vetoketjukolmioin (yhtenäinen verkko). Painot lähimmästä rungon pinnasta.
    Palauttaa pisteet, joita kalvo ei siirrä (uudet pisteet ja reunaketjut)."""
    bm.verts.ensure_lookup_table()
    dl = bm.verts.layers.deform.verify()
    gidx = {vg.name: vg.index for vg in body.vertex_groups}

    def chain(yp, xmax, zmax):
        """Reunapisteet tasossa y = yp järjestettynä reunaa pitkin (ei x:n mukaan: nivustaipeen kulmassa reuna nousee
        pystysuoraan, ja x-järjestys antaisi ristikkäiset vetoketjukolmiot eli koukun kulmaan)."""
        vs = {v for e in bm.edges if e.is_boundary for v in e.verts
              if abs(v.co.y - yp) < 3e-4 and abs(v.co.x) <= xmax and v.co.z < zmax}
        adj = {v: [] for v in vs}
        for e in bm.edges:
            if e.is_boundary and e.verts[0] in vs and e.verts[1] in vs:
                adj[e.verts[0]].append(e.verts[1])
                adj[e.verts[1]].append(e.verts[0])
        best = []
        for s0 in sorted((v for v in vs if len(adj[v]) <= 1), key=lambda v: v.co.x)[:2]:
            path, seen = [s0], {s0}
            while True:
                nxt = [u for u in adj[path[-1]] if u not in seen]
                if not nxt:
                    break
                path.append(nxt[0])
                seen.add(nxt[0])
            if len(path) > len(best):
                best = path
        if len(best) < len(vs):
            log("string: reunaketju y %.3f: %d / %d pistettä reunaa pitkin" % (yp, len(best), len(vs)))
        if len(best) < 2:
            return sorted(vs, key=lambda v: v.co.x)
        return best if best[0].co.x < best[-1].co.x else best[::-1]

    def arc(pts):
        """Kaaren pituuden osuus 0..1 pistejonon kullekin pisteelle."""
        d = [0.0]
        for a_, b_ in zip(pts, pts[1:]):
            d.append(d[-1] + (b_ - a_).length)
        return [x / max(d[-1], 1e-9) for x in d]

    def resample(pts, n):
        """n pistettä tasavälein kaaren pituuden mukaan."""
        t = arc(pts)
        out = []
        for k in range(n):
            u = k / (n - 1)
            i = 0
            while i < len(t) - 2 and t[i + 1] < u:
                i += 1
            w = (u - t[i]) / max(t[i + 1] - t[i], 1e-9)
            out.append(pts[i].lerp(pts[i + 1], min(max(w, 0.0), 1.0)))
        return out

    # Etulapun reunaketjussa on nivustaipeen kulmassa tasoleikkausten risteyksessä pisteitä 0,1–0,3 mm:n välein: niistä
    # vetoketju tekisi suikalekolmioita, jotka kääntyvät nurin (tumma laskos kulmassa). Lähekkäiset yhdistetään.
    A = chain(y0, xmax0, zmax0)
    bmesh.ops.remove_doubles(bm, verts=[v for v in A if abs(v.co.x) > 0.5 * xmax0], dist=0.0008)
    bm.verts.ensure_lookup_table()
    A = chain(y0, xmax0, zmax0)
    Z = chain(y1, xmax1, zmax1)
    if len(A) < 2 or len(Z) < 2:
        log("string: haarakaistaleen reunat puuttuvat (%d, %d)" % (len(A), len(Z)))
        return set()
    M = max(2, int(math.ceil((y1 - y0) / step)))
    K = half_cols
    # Etulapun reuna voi ulottua tasossa y0 hieman g_half(y0):n yli (kolmion sivu nivustaipeessa): kaistale alkaa yhtä
    # leveänä ja kapenee g_half:iin 1 cm:n matkalla (ei porrasta kulmaan).
    xa = max(abs(A[0].co.x), abs(A[-1].co.x))
    extra = max(0.0, xa - g_half(y0))

    def g_of(y):
        return g_half(y) + extra * max(0.0, 1.0 - (y - y0) / 0.010) ** 2

    rows = []
    for i in range(1, M):
        y = y0 + (y1 - y0) * i / M
        g = g_of(y)
        rows.append([(v / K * g, y) for v in range(-K, K + 1)])

    def zmax(x, y, edge=False):
        f = floor_at(x, y)
        zm = f - (c_edge if edge else c_min)
        if vul is not None and not edge:
            h = vul.ray_cast(Vector((x, y, vz0 - 0.03)), Vector((0, 0, 1)), 0.06)
            if h[0] is not None:
                zm = min(zm, h[0].z - gap)
        return f, zm

    def interp(ch, x):
        xs = [v.co.x for v in ch]
        if x <= xs[0]:
            return ch[0].co.z
        for k in range(len(ch) - 1):
            if x <= xs[k + 1]:
                t = (x - xs[k]) / max(xs[k + 1] - xs[k], 1e-9)
                return ch[k].co.z * (1 - t) + ch[k + 1].co.z * t
        return ch[-1].co.z

    nR, nC = len(rows), 2 * K + 1
    base = [[0.0] * nC for _ in range(nR)]
    lim = [[0.0] * nC for _ in range(nR)]
    Zs = [[0.0] * nC for _ in range(nR)]
    for i, row in enumerate(rows):
        for j, (x, y) in enumerate(row):
            edge = j in (0, nC - 1)
            f, zm = zmax(x, y, edge)
            base[i][j] = f - (c_edge if edge else c_base)
            lim[i][j] = zm
            Zs[i][j] = min(base[i][j], zm)
    # Reunasarakkeet tasoitetaan y:n suunnassa (±3 riviä): rungon harva alapinta antaisi reunalle porrastuneen korkeuden
    # (etukuvassa rosoinen reuna). Ei kuitenkaan rungon sisään.
    for j in (0, nC - 1):
        col = [Zs[i][j] for i in range(nR)]
        for i in range(nR):
            w = col[max(0, i - 3):i + 4]
            Zs[i][j] = min(sum(w) / len(w), lim[i][j] + c_edge - c_min)
    gA = g_of(y0)
    gZ = g_half(y1)
    topA = [interp(A, (v / K) * gA) for v in range(-K, K + 1)]
    topZ = [interp(Z, (v / K) * gZ) for v in range(-K, K + 1)]
    for _ in range(iters):
        new = [r[:] for r in Zs]
        for i in range(nR):
            for j in range(1, nC - 1):
                up = topA[j] if i == 0 else Zs[i - 1][j]
                dn = topZ[j] if i == nR - 1 else Zs[i + 1][j]
                m = 0.25 * (up + dn + Zs[i][j - 1] + Zs[i][j + 1])
                z = m + kappa * (base[i][j] - m)
                new[i][j] = min(z, lim[i][j])
        Zs = new
    # 3D-tasoitus: korkeuskenttä mittaa etäisyyden pystysuoraan, mutta reuna on nivustaipeen kulmassa reiden
    # sisäpinnan vieressä (rako reiteen jopa alle 0). Pisteitä siirretään pinnan normaalin suuntaan vähintään c_edge
    # (reuna) tai c_min (muu kangas) rungosta ja gap häpyosasta, ja välissä Laplace-tasoitus x:n ja z:n suunnassa (rivin y
    # pysyy): reuna asettuu kulmasta irti tasaisena viivana eikä pisteittäin (ei sahaa). Päätyrivit liittyvät etulapun ja
    # stringin reunaan (kaaren pituuden mukaan tasavälein), jolloin liitos on sileä.
    PA = resample([v.co.copy() for v in A], nC)
    PZ = resample([v.co.copy() for v in Z], nC)
    P = [[Vector((x, y, Zs[i][j])) for j, (x, y) in enumerate(row)] for i, row in enumerate(rows)]
    P0 = [[p.copy() for p in r] for r in P]

    def push(p, edge):
        c_req = c_edge if edge else c_min
        for _ in range(3):
            loc, _n, fno, _ = pinta.nearest(p)
            d = (p - loc).dot(fno)
            if d >= c_req:
                break
            dv = Vector((fno.x, 0.0, fno.z))
            if dv.length < 0.3:
                dv = Vector((0.0, 0.0, -1.0))
            dv.normalize()
            p = p + dv * ((c_req - d) / max(dv.dot(fno), 0.3))
        if vul is not None and not edge:
            q, nq, _, _ = vul.find_nearest(p, 0.03)
            if q is not None:
                sv = (p - q).dot(nq)
                if sv < gap and (p - q - nq * sv).length < 0.0005:
                    dv = Vector((nq.x, 0.0, nq.z))
                    if dv.length > 0.3:
                        dv.normalize()
                        p = p + dv * ((gap - sv) / max(dv.dot(nq), 0.3))
        return p

    for it in range(relax):
        new = [r[:] for r in P]
        for i in range(nR):
            for j in range(nC):
                up = PA[j] if i == 0 else P[i - 1][j]
                dn = PZ[j] if i == nR - 1 else P[i + 1][j]
                if j in (0, nC - 1):
                    m = (up + dn) * 0.5
                else:
                    m = (up + dn + P[i][j - 1] + P[i][j + 1]) * 0.25
                q = P[i][j] + (m - P[i][j]) * 0.5 + (P0[i][j] - P[i][j]) * 0.02
                q.y = P0[i][j].y
                new[i][j] = push(q, j in (0, nC - 1))
        P = new
    grid = []
    for i, row in enumerate(rows):
        r = []
        for j, (x, y) in enumerate(row):
            p = P[i][j]
            v = bm.verts.new(p)
            for name, w in pinta.weights(p):
                if name in gidx:
                    v[dl][gidx[name]] = w
            r.append(v)
        grid.append(r)
    newv = {v for r in grid for v in r}

    def face(vs):
        f = bm.faces.new(vs)
        f.normal_update()
        c = f.calc_center_median()
        if f.normal.dot(pinta.nearest(c)[1]) < 0.0:
            f.normal_flip()
        f.smooth = True

    def zipper(P, Q):
        tp = arc([v.co for v in P])
        tq = arc([v.co for v in Q])
        i = j = 0
        while i < len(P) - 1 or j < len(Q) - 1:
            if j == len(Q) - 1 or (i < len(P) - 1 and tp[i + 1] <= tq[j + 1]):
                face((P[i], P[i + 1], Q[j]))
                i += 1
            else:
                face((P[i], Q[j + 1], Q[j]))
                j += 1

    zipper(A, grid[0])
    for i in range(nR - 1):
        for j in range(nC - 1):
            face((grid[i][j], grid[i][j + 1], grid[i + 1][j + 1], grid[i + 1][j]))
    zipper(grid[-1], Z)
    bm.verts.index_update()
    log("string: haarakaistale %d riviä x %d saraketta, reunat %d ja %d pistettä (etureuna x %.3f..%.3f, z %.3f..%.3f), "
        "leveys %.1f..%.1f cm" % (nR, nC, len(A), len(Z), A[0].co.x, A[-1].co.x, min(v.co.z for v in A), max(v.co.z for v in A),
                                  200 * max(g_of(r[0][1]) for r in rows), 200 * min(g_of(r[0][1]) for r in rows)))
    # Etulapun ja stringin reunaketjut pysyvät kalvossa paikallaan (kaistale on sovitettu niihin), päätypisteitä lukuun
    # ottamatta (ne ovat reunaa ja asettuvat c_edge:n päähän kuten muu reuna).
    return newv, set(A[1:-1]) | set(Z[1:-1])


def _untangle(bm, pinta, centers, radius, c_edge, c_min, protect, iters=30):
    """Paikallinen 3D-oikaisu (kankaan kulmat jyrkissä poimuissa): paksunnus normaalin suuntaan taittaa kankaan ristiin
    poimussa, jonka säde on paksunnusta pienempi, eikä kalvo (vain normaalin suuntaan) avaa sitä. Laplace-tasoitus kaikkiin
    suuntiin (reunapisteet vain reunaa pitkin; Taubinin vastaaskel palauttaisi laskoksen) ja työntö rungosta irti (c_edge
    reuna, c_min muu) vuorotellen; paino laskee keskuksista säteen päähän nollaan. Työntö lähimmästä pinnan pisteestä
    poispäin (etäisyyskentän gradientti), ei pinnan normaalin suuntaan: poimussa normaalin suuntaan työnnetty piste
    menee kohti vastakkaista seinää ja ohi naapureistaan. protect: pisteet, joita ei siirretä. Palauttaa siirrettyjen
    pisteiden määrän."""
    V, W = [], {}
    for v in bm.verts:
        if v in protect:
            continue
        d = min((v.co - Vector(c)).length for c in centers)
        if d < radius:
            V.append(v)
            W[v] = 1.0 - _sst(0.5 * radius, radius, d)
    bnd = {v: [e.other_vert(v) for e in v.link_edges if e.is_boundary] for v in V}
    nbs = {v: [e.other_vert(v) for e in v.link_edges] for v in V}
    for _ in range(iters):
        new = {}
        for v in V:
            nb = bnd[v] or nbs[v]
            if nb:
                m = sum((u.co for u in nb), Vector()) / len(nb)
                new[v] = v.co + (m - v.co) * (0.5 * W[v])
        for v, p in new.items():
            v.co = p
        for v in V:
            c_req = c_edge if bnd[v] else c_min
            p = v.co.copy()
            for _ in range(3):
                loc, _n, fno, _ = pinta.nearest(p)
                r = p - loc
                if r.dot(fno) <= 0.0:
                    p = loc + fno * c_req
                elif r.length < c_req:
                    p = loc + r * (c_req / r.length)
                else:
                    break
            v.co = p
    return len(V)


def _unflip(bm, pinta, region, c_edge, c_min, rounds=40, collapses=3):
    """Nurin kääntyneiden kolmioiden korjaus (kangas rungon päällä, normaali rungosta poispäin): nurin olevan pinnan
    pisteet naapureineen naapuriensa keskiarvoon (reunapisteet reunaa pitkin) ja irti rungosta kuten _untangle, kunnes
    yksikään pinta alueella ei ole nurin. Jos tasoitus ei auta (kapea poimu, jossa etäisyysehto kokoaa pisteet samalle
    viivalle ja ne vaihtavat järjestystä), nurin olevan pinnan lyhin särmä yhdistetään yhdeksi pisteeksi ja tasoitetaan
    uudelleen. Alueen monikulmiot kolmioiksi ensin: viennissä taipunut nelikulmio jaetaan kolmioiksi, ja toinen
    kolmioista voi olla nurin, vaikka monikulmion keskimääräinen normaali ei ole. Palauttaa jäljelle jääneiden nurin
    olevien pintojen määrän ja yhdistettyjen särmien määrän."""
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3 and region(f.calc_center_median())],
                          quad_method="BEAUTY", ngon_method="BEAUTY")

    def find():
        bm.normal_update()
        out = []
        for f in bm.faces:
            c = f.calc_center_median()
            if region(c):
                loc, nl, fno, _ = pinta.nearest(c)
                if f.normal.dot(nl) < 0.0 or f.normal.dot(fno) < 0.0:  # poimussa sileä ja pinnan normaali eroavat
                    out.append(f)
        return out

    n_col = 0
    for k in range(collapses + 1):
        left = _unflip_smooth(bm, pinta, find, c_edge, c_min, rounds)
        if not left or k == collapses:
            return len(left), n_col
        done = set()
        for f in left:
            if not f.is_valid or any(v in done for v in f.verts):
                continue
            e = min(f.edges, key=lambda e: e.calc_length())
            a, b = e.verts
            done |= {a, b}
            bmesh.ops.pointmerge(bm, verts=[a, b], merge_co=(a.co + b.co) * 0.5)
            n_col += 1
        bmesh.ops.dissolve_degenerate(bm, edges=bm.edges[:], dist=1e-6)
    return 0, n_col


def _unflip_smooth(bm, pinta, find, c_edge, c_min, rounds):
    flipped = []
    for _ in range(rounds):
        flipped = find()
        if not flipped:
            break
        vs = {v for f in flipped for v in f.verts}
        vs |= {e.other_vert(v) for v in vs for e in v.link_edges}  # myös naapurit: siksakissa jumiin jäänyt piste
        new = {}
        for v in vs:
            nb = [e.other_vert(v) for e in v.link_edges if e.is_boundary] or [e.other_vert(v) for e in v.link_edges]
            new[v] = sum((u.co for u in nb), Vector()) / len(nb)
        for v, p in new.items():
            c_req = c_edge if v.is_boundary else c_min
            for _ in range(3):
                loc, _n, fno, _ = pinta.nearest(p)
                r = p - loc
                if r.dot(fno) <= 0.0:
                    p = loc + fno * c_req
                elif r.length < c_req:
                    p = loc + r * (c_req / r.length)
                else:
                    break
            v.co = p
    return flipped


def _bikini_string(rig, body, pel, zc, hx):
    """Stringialaosa rungon pinnasta (Pants_bikini): yksi kopio rungosta, joka jaetaan tasoilla ja josta jätetään alue
    (reunat suoria tasoleikkauksia, ei päällekkäisiä pintoja): etulappu (kolmio, yläreuna loiva V), haarakaistale häpyosan
    alla (reisien väliin asti, jolloin häpyosaa ei näe alta), kaistaleen sileä kapeneminen stringiksi, string pakaravakoa
    pitkin, pieni kolmio vaon yläpäässä ja sivunauhat (taso etulapun yläkulman, lanteen ja vaon yläpään kautta: nousevat
    kulmasta korkealle lanteelle ja laskevat selässä vaon yläpäähän). Rungon kopio tihennetään ensin sileällä jaolla
    (n. 4 mm), ja kangas muotoillaan kireäksi (_membrane): reunat myötäilevät ihoa ja kangas kaartuu häpyosan yli. Sivuille
    solmu ja kaksi nauhanpäätä (irto-osat, painot lähimmästä rungon pinnasta). Kaikki mitat vartalosta, luista ja
    häpyosan verkosta; vaatteen omat mitat (leveydet) vakioita. Blender: x sivulle, -y eteen, z ylös."""
    pinta = _Pinta(rig, body)
    me = body.data
    h_tot = max(v.co.z for v in me.vertices)
    s1 = bone_world(rig, "spine_01")[0].z
    # Häpyosa: make_vulvan verkko (ulottuvuus ja kankaan vähimmäisetäisyys), varalla keskiviivan profiili.
    vy0, vy1, vz0, vz1 = _vulva_box(body)
    VX = 0.016
    vg = _vulva_geom(body, pinta)
    vul = None
    if vg is not None:
        vul, vpts = vg
        vy0, vy1 = min(p.y for p in vpts), max(p.y for p in vpts)
        vz0, vz1 = min(p.z for p in vpts), max(p.z for p in vpts)
        VX = max(abs(p.x) for p in vpts)
    C_EDGE, C_BASE, C_MIN = 0.0018, 0.0025, 0.0016  # kankaan etäisyys: reunat, muu kangas, vähintään
    s2 = 0.005  # string (10 mm; pinnalla kapeimmillaan n. 9,4 mm)
    # Haarakaistale alta katsottuna: puolileveys = häpyosan puolileveys + 11 mm (häpyosan verkosta 5 mm:n viipaleina,
    # tasoitettuna), kuitenkin enintään 3 mm haaran ja sisäreiden kulman yli, jolloin reuna osuu nivustaipeeseen eikä
    # kangas nouse reisien sisäpinnoille. Reisien välissä kangas ulottuu z_w:hen asti (4 mm haaran alapinnan ja 2 mm
    # häpyosan alimman kohdan alapuolelle). Häpyosan takapään (+10 mm) jälkeen kaistale kapenee stringiksi 2,6 cm:n matkalla
    # (smoothstep). Etulapun kolmion sivut kulkevat haarakaistaleen etureunan kulman (gk0, z_s) kautta; sen alapuolella
    # (haaran alapinta) reunana on pystytaso |x| = gk0, joten etukuvassa kolmio jatkuu suoraan kaistaleeseen (ei korvia).
    m_g = 0.011  # tavoite 10 mm:n peittovara; nivustaipeen kulma rajaa takaosassa n. 6 mm:iin (V-391)
    z_w = min(zc - 0.004, vz0 - 0.002)
    y_S = vy0 + 0.015
    y_B = vy1 + 0.010
    L_t = 0.026

    def xv(y):
        """Häpyosan puolileveys tasossa y (±2,5 mm): säteet sivuilta häpyosan verkkoon 1,5 mm:n korkeusvälein."""
        if vul is None:
            return VX
        best = 0.0
        for dy in (-0.0025, 0.0, 0.0025):
            z = vz0
            while z <= vz1:
                for sx in (1.0, -1.0):
                    hit = vul.ray_cast(Vector((sx * 0.06, y + dy, z)), Vector((-sx, 0.0, 0.0)), 0.06)
                    if hit[0] is not None:
                        best = max(best, abs(hit[0].x))
                z += 0.0015
        return best

    def corner(y):
        """Haaran alapinnan ja sisäreiden kulma alta katsottuna: säteet alhaalta 1 mm:n välein ulospäin; kulma on viimeinen
        piste ennen kuin pinta putoaa jyrkästi (yli 3 mm / mm: pystysuora sisäreisi)."""
        prev = None
        x = 0.0
        while x < 0.05:
            h = pinta.ray((x, y, zc - 0.10), (0, 0, 1))
            z = h.z if h is not None else None
            if prev is not None and (z is None or z < prev - 0.003):
                return x - 0.001
            prev = z
            x += 0.001
        return 0.05

    ys = [y_S + (y_B - y_S) * k / 8.0 for k in range(9)]
    xs_ = [xv(y) for y in ys]
    xs_ = [max(xs_[max(k - 1, 0)], xs_[k], xs_[min(k + 1, 8)]) for k in range(9)]  # tasoitus: viipaleiden suurin
    cs_ = [corner(y) for y in ys]
    cs_ = [sorted(cs_[max(k - 1, 0):k + 2])[len(cs_[max(k - 1, 0):k + 2]) // 2] for k in range(9)]  # mediaani
    # Reuna enintään 3 mm kulman yli sisäreiden puolelle: kaistale ei nouse pystysuorille sisäreisille (ei korvia etukuvassa).
    gk = [min(x + m_g, c + 0.001) for x, c in zip(xs_, cs_)]

    def ridge(y, xmax):
        """Nivustaipeen harja alta katsottuna tasossa y: kohta, jossa haaran alapinta on korkeimmillaan ennen kuin pinta
        laskee reiden sisäpinnalle (säteet alhaalta 0,25 mm:n välein)."""
        best, bx, x = None, xmax, 0.0
        while x <= xmax:
            h = pinta.ray((x, y, zc - 0.10), (0, 0, 1))
            if h is not None and h.z > zc - 0.006 and (best is None or h.z > best):
                best, bx = h.z, x
            x += 0.00025
        return bx

    # Etulapun alakulma (tasossa y_S) enintään harjalle: harjan yli reiden puolelle ulottuva kulma laskeutui reiden
    # pinnalle, ja kangas taittui kulmassa laskokseksi (koukku etukuvassa). Harjan sisäpuolelle ei: peittovara pienenee.
    gk[0] = min(gk[0], ridge(y_S, gk[0]) + 0.0005)
    for k in range(1, 9):
        gk[k] = min(gk[k], gk[k - 1])  # kapenee taaksepäin (ei kuroumaa)
    yk = list(ys)
    for k in range(1, 9):
        t = k / 8.0
        yk.append(y_B + L_t * t)
        gk.append(s2 + (gk[8] - s2) * (1.0 - _sst(0.0, 1.0, t)))

    def floor_z(x, y):
        h = pinta.ray((x, y, zc - 0.10), (0, 0, 1))
        return h.z if h is not None and h.z > zc - 0.006 else zc

    y_J = yk[-1]

    def corner_at(y):
        if y <= ys[0]:
            return cs_[0]
        for k in range(8):
            if y <= ys[k + 1]:
                return cs_[k] + (cs_[k + 1] - cs_[k]) * (y - ys[k]) / (ys[k + 1] - ys[k])
        return cs_[8]

    def floor_at(x, y):
        """Haaran alapinnan korkeus alhaalta (x, y): jos säde osuu reiteen (yli 6 mm haaran alle), siirrytään sisäänpäin."""
        sx = 1.0 if x >= 0.0 else -1.0
        ax = abs(x)
        while ax >= 0.0:
            h = pinta.ray((sx * ax, y, zc - 0.10), (0, 0, 1))
            if h is not None and h.z > zc - 0.006:
                return h.z
            ax -= 0.0005
        return zc

    def g_half(y):
        if y <= yk[0]:
            return gk[0]
        for k in range(len(yk) - 1):
            if y <= yk[k + 1]:
                return gk[k] + (gk[k + 1] - gk[k]) * (y - yk[k]) / (yk[k + 1] - yk[k])
        return s2

    # Etulappu: yläreuna 8,5 cm haaran alapinnan yläpuolella, leveys 12 cm, loiva V (6 mm); sivut suoraan (etukuvassa)
    # yläkulmasta haarakaistaleen reunaan tasossa y_S (rungon pinnan korkeus siinä säteellä alhaalta).
    z_top = zc + 0.085
    xc = 0.060
    dv = 0.006
    navel = zc + 0.045 + 0.17 * h_tot / 1.79  # kuten Mpfb.hair_landmarks
    hs = pinta.ray((gk[0], y_S, zc - 0.10), (0, 0, 1))
    z_s = hs.z if hs is not None and hs.z < z_top - 0.02 else zc + 0.02

    def tri_half(z):
        return gk[0] + (xc - gk[0]) * (z - z_s) / (z_top - z_s)

    # Pakaravaon yläpää: korkein kohta, jossa selän pinta keskiviivalla on yli 3 mm syvemmällä kuin 1,5 cm sivussa.
    z_cleft = None
    z = pel + 0.10
    while z > pel - 0.03:
        b0, b1 = pinta.back_y(0.0, z), pinta.back_y(0.015, z)
        if b0 is not None and b1 is not None and b1 - b0 > 0.003:
            z_cleft = z
            break
        z -= 0.002
    if z_cleft is None:
        z_cleft = pel + 0.05
    # Sivunauhan pisteet: etulapun yläkulma F, lanne H (suoliluun harjanteen tuntumassa: spine_01:n tyvi + 1 cm) ja vaon
    # yläpää B.
    z_side = s1 + 0.010
    ym = 0.5 * (pinta.front_y(0.0, z_side) + pinta.back_y(0.0, z_side))
    F = Vector((xc, pinta.front_y(xc, z_top), z_top))
    Hp = Vector((pinta.side_x(ym, z_side), ym, z_side))
    Bp = Vector((0.0, pinta.back_y(0.0, z_cleft), z_cleft))
    n_l = (Hp - F).cross(Bp - F).normalized()
    if n_l.z < 0.0:
        n_l = -n_l
    # Laatan paksuus niin, että nauha on pinnalla n. 8 mm leveä (taso leikkaa pinnan vinosti).
    sins = []
    for p in (F, Hp, Bp):
        _, ns, _, _ = pinta.nearest(p)
        sins.append(math.sqrt(max(1.0 - n_l.dot(ns) ** 2, 0.05)))
    w_s = 0.008 * sum(sins) / len(sins)
    straps = []
    for sx in (1.0, -1.0):
        straps.append((sx, Vector((sx * n_l.x, n_l.y, n_l.z)), Vector((sx * F.x, F.y, F.z))))
    # Vaon yläpään kolmio: yläreuna sivunauhan keskiviivalla (nauhan alla), alas 2,5 cm stringin levyiseksi.
    a_t, h_t = 0.012, 0.025
    z_tb = z_cleft - h_t
    log("string: haara z %.3f, häpyosa y %.3f..%.3f z %.3f..%.3f |x| < %.3f (%s), haarakaistale %s cm (y %.3f..%.3f), z_w %.3f, "
        "kulma %s cm, kolmion alakulma x %.3f z %.3f, kapenee y %.3f..%.3f, string %.0f mm" % (
            zc, vy0, vy1, vz0, vz1, VX, "verkko" if vul is not None else "profiili", "/".join("%.1f" % (200 * g) for g in gk[:9]),
            y_S, y_B, z_w, "/".join("%.1f" % (100 * c) for c in cs_), gk[0], z_s, y_B, y_B + L_t, 2000 * s2))
    log("string: etulappu z %.3f..%.3f (napa n. %.3f, %.1f cm yläreunan yläpuolella), leveys %.0f cm, vako z %.3f, lanne z %.3f x %.3f, "
        "sivunauha %.1f mm (laatta %.1f mm)" % (zc, z_top, navel, 100 * (navel - z_top), 200 * xc, z_cleft, z_side, Hp.x, 1000 * 0.008, 1000 * w_s))

    def inside(c):
        ax = abs(c.x)
        for sx, n, p0 in straps:
            if sx * c.x >= 0.0 and abs(n.dot(c - p0)) <= w_s * 0.5 and z_top - 0.02 < c.z < z_side + 0.04 and ax < Hp.x + 0.05:
                if not (c.y < ym and ax < xc - 0.008):  # etulapun kulmassa 8 mm lapun päälle: ei rakoa kulmaan
                    return True
        if c.z < z_w:
            return False
        if c.y < y_S:
            if c.z < z_s:
                return ax <= gk[0]
            # Viiste kolmion alakulmassa: tasossa y_S kolmio ei ulotu kaistaleen reunan yli nivustaipeeseen (ei kärkeä).
            return c.z <= z_top - dv + dv * min(ax / xc, 1.0) and ax <= tri_half(c.z) and ax <= gk[0] + 1.5 * (y_S - c.y)
        if c.y < y_J:
            return False  # haarakaistale: oma säännöllinen verkko (_crotch_strip)
        if c.y > 0.0 and z_tb <= c.z <= z_cleft + 0.01:
            sx, n, p0 = straps[0] if c.x >= 0.0 else straps[1]
            edge = s2 + (a_t - s2) * (c.z - z_tb) / (z_cleft + 0.004 - z_tb)
            return ax <= edge and n.dot(c - p0) <= 0.0
        return c.z < z_tb and ax <= s2

    holder = {}

    def fn(bm):
        # Rajaus lantion seutuun ja tihennys: sileä jako kahdesti (rungon 1–2 cm:n monikulmiot n. 4 mm:iin), sitten
        # vertailupinta ja paksunnus.
        dead = [f for f in bm.faces if not (z_w - 0.03 < f.calc_center_median().z < z_side + 0.08 and abs(f.calc_center_median().x) < Hp.x + 0.07)]
        bmesh.ops.delete(bm, geom=dead, context="FACES")
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
        for _ in range(2):
            bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=1, use_grid_fill=True, smooth=1.0)
        ref = _Ref(bm)
        holder["ref"] = ref
        x0 = bm.verts.layers.float.new("x0")  # paksuntamaton x (vaon ylitys: puoliskot eivät mene ristiin)
        for v in bm.verts:
            v[x0] = v.co.x
        _inflate_smooth(bm, C_BASE, pinta, C_MIN, rings=2)
        planes = [((0, 0, z_w), (0, 0, 1)), ((0, y_S, 0), (0, 1, 0)), ((0, 0, z_tb), (0, 0, 1))]
        for sx in (1.0, -1.0):
            planes.append(_xz_plane((0.0, z_top - dv), (sx * xc, z_top)))
        for co, no in planes:
            _split(bm, co, no)
        for sx in (1.0, -1.0):
            co, no = _xz_plane((sx * xc, z_top), (sx * gk[0], z_s))
            _split(bm, co, no, only=lambda c: c.z > z_s - 0.004)
            _split(bm, (sx * gk[0], 0, 0), (1, 0, 0), only=lambda c: c.y < y_S + 0.004 and c.z < z_s + 0.004)
        _split(bm, (0, 0, z_s), (0, 0, 1), only=lambda c: c.y < y_S + 0.004 and abs(abs(c.x) - gk[0]) < 0.012)
        for sx in (1.0, -1.0):
            co, no = _xy_plane((sx * gk[0], y_S), (sx * (gk[0] + 0.015), y_S - 0.010))
            _split(bm, co, no, only=lambda c: y_S - 0.02 < c.y < y_S + 0.004 and c.z < z_s + 0.02)
        _split(bm, (0, y_J, 0), (0, 1, 0), only=lambda c: c.z < zc + 0.03)
        for sx in (1.0, -1.0):
            _split(bm, (sx * s2, 0, 0), (1, 0, 0), only=lambda c: c.y > y_J - 0.005)
            _split(bm, (sx * (xc - 0.008), 0, 0), (1, 0, 0), only=lambda c: c.y < ym)
            co, no = _xz_plane((sx * a_t, z_cleft + 0.004), (sx * s2, z_tb))
            _split(bm, co, no, only=lambda c: c.y > 0.0)
        for sx, n, p0 in straps:
            for co, no in ((p0 + n * (w_s * 0.5), n), (p0 - n * (w_s * 0.5), n), (p0, n)):
                _split(bm, co, no)
        _split(bm, (0, 0, 0), (1, 0, 0), only=lambda c: c.y > 0.0 and c.z > z_tb - 0.01)  # sivunauhojen raja selässä
        _keep_region(bm, inside)
        strip_v, chain_v = _crotch_strip(bm, body, pinta, vul, y_S, y_J, g_half, floor_at, corner_at, gk[0] + 0.012,
                                         z_s + 0.01, s2 + 0.002, zc + 0.03, C_EDGE, C_BASE, C_MIN, vz0)
        fixed_v = strip_v | chain_v
        pre = {v: v.co.copy() for v in fixed_v}
        log("string: palat %d" % _keep_region(bm, lambda c: True))
        bm.verts.index_update()  # saarten poisto voi siirtää indeksejä: kiinteät pisteet indekseiksi vasta nyt
        fixed = {v.index for v in fixed_v if v.is_valid}
        _membrane(bm, ref, pinta, C_EDGE, C_BASE, C_MIN, vul=vul, fixed=fixed)
        mv = [(v.co - c).length for v, c in pre.items() if v.is_valid]
        log("string: kalvo siirsi kiinteitä pisteitä enintään %.2f mm (%d yli 0,2 mm)" % (1000 * max(mv or [0.0]), sum(1 for d in mv if d > 2e-4)))
        # Etulapun alakulmat nivustaipeessa: paksunnus taittoi kankaan ristiin (nurin kääntyneet kolmiot, koukku).
        n_u = _untangle(bm, pinta, [(sx * gk[0], y_S - 0.002, z_s - 0.004) for sx in (1.0, -1.0)], 0.008, C_EDGE, C_MIN,
                        set(), iters=40)
        n_f, n_c = _unflip(bm, pinta, lambda c: c.y < -0.055 and abs(c.x) > 0.010 and c.z < zc + 0.045, C_EDGE, C_MIN)
        log("string: alakulmien oikaisu %d pistettä, %d särmää yhdistetty, nurin jäi %d" % (n_u, n_c, n_f))
        # Pakaravaossa string ylittää vaon (ei painu sen pohjalle): vaon seinät ovat alle stringin leveyden päässä
        # toisistaan, ja seinien normaalien suuntaan siirretyt puoliskot painuisivat vastakkain (kaksinkertainen pinta).
        # Pisteet vaon kohdalla siirretään taaksepäin tasoon, jonka stringin reunojen kohdalla oleva iho määrää. Siirto
        # alkaa liukuvasti (w: 0 -> 1 haaran takana ylöspäin noustessa): portaana alkava siirto käänsi kolmioita
        # nurin (taite, joka näkyi alta vaaleana läikkänä).
        n_br = 0
        for v in bm.verts:
            c = v.co
            if c.y > 0.010 and abs(c.x) < s2 + 0.002 and zc + 0.008 < c.z < z_tb + 0.012:
                w = _sst(zc + 0.008, zc + 0.028, c.z) * _sst(0.010, 0.022, c.y)
                if w <= 0.0:
                    continue
                b0, b1 = pinta.back_y(s2, c.z), pinta.back_y(-s2, c.z)
                if b0 is None or b1 is None:
                    continue
                t = min(abs(v[x0]) / s2, 1.0)
                yb = min(b0, b1) + C_EDGE + (C_BASE - C_EDGE) * (1.0 - t * t)
                # x paksuntamattomaksi myös pisteille, joita ei siirretä taaksepäin: paksunnus siirsi vaon seinien pisteet
                # keskelle päin ristiin, ja ristiin jääneet pisteet käänsivät kolmioita nurin.
                c.x += (max(-s2, min(s2, v[x0])) - c.x) * w
                if c.y < yb:
                    c.y += (yb - c.y) * w
                    n_br += 1
        bm.verts.layers.float.remove(x0)
        log("string: vaon ylitys %d pistettä" % n_br)
        # Kapeneminen ja stringin alku vaon reunalle asti: kaistaleen pää, stringin alku ja vaon ylityksen alku tulevat eri
        # vaiheista, ja niiden saumaan jäi poikittainen taite ja kuoppa (alta katsottuna vaalea läikkä). Tasoitus kuin
        # alakulmissa, keskukset stringin keskilinjalla.
        cen = []
        for k in range(15):
            yk = -0.016 + 0.004 * k
            pts = [v.co for v in bm.verts if abs(v.co.x) < 0.003 and abs(v.co.y - yk) < 0.002 and v.co.z < zc + 0.035]
            if pts:
                cen.append(tuple(sum(pts, Vector()) / len(pts)))
        n_u = _untangle(bm, pinta, cen, 0.010, C_EDGE, C_MIN, set(), iters=40)
        log("string: kapenemisen tasoitus %d pistettä, %d keskusta" % (n_u, len(cen)))

    part = keep_part(body, "Pants_bikini", fn)
    holder["ref"].free()
    for p in part.data.polygons:
        p.use_smooth = True
    # Sivusolmut ja nauhanpäät lanteelle (H): solmu nauhan päällä, päät roikkuvat lanteen pintaa pitkin eteen- ja taaksepäin
    # vinosti alas. Painot lähimmästä rungon pinnasta: liikkuvat lantion ja reiden pinnan mukana eivätkä mene sen sisään.
    pieces = []
    for sx, n, p0 in straps:
        H = Vector((sx * Hp.x, Hp.y, Hp.z))
        loc, ns, _, _ = pinta.nearest(H)
        t = n.cross(ns).normalized()
        pieces.append(_knot(pinta, loc + ns * 0.0075, t, ns))
        for fwd, ln in ((-1.0, 0.065), (1.0, 0.055)):
            d = Vector((0.0, 0.42 * fwd, -1.0))
            d = (d - ns * d.dot(ns)).normalized()
            start = loc - Vector((0, 0, 0.004))
            ctrl = [(start, 0.0065), (start + d * 0.012, 0.0045), (start + d * ln * 0.5, 0.0030), (start + d * ln, 0.0028)]
            pieces.append(_ribbon(pinta, _path(pinta, ctrl, tight=False), 0.007, taper_end=True))
    extra = _gen_object("Bikini_ties", body, pieces)
    part = join_parts([part, extra], "Pants_bikini")
    _cloth_report("string", part, pinta, skip=lambda p: abs(p.x) < 0.012 and p.y > 0.0 and p.z < z_cleft)
    _cloth_report("string vako mukaan", part, pinta)
    if vul is not None:
        dv_ = []
        for v in part.data.vertices:
            q, nq, _, dist = vul.find_nearest(v.co, 0.03)
            if q is not None and (v.co - q - nq * (v.co - q).dot(nq)).length < 0.0005:
                dv_.append((v.co - q).dot(nq))
        if dv_:
            log("string: kangas häpyosan pinnasta min %.1f mm (%d pistettä häpyosan päällä)" % (1000 * min(dv_), len(dv_)))
    pinta.free()
    return part


def _areola(body, pinta, bg):
    """Nännipiha ihotekstuurista (MPFB:n ihossa piha on maalattu tekstuuriin): rinnan kärjen ympäriltä (7 cm, vasen
    rinta) näytteet pintojen UV:stä; piha = ympäristöä (5–7 cm) tummemmat näytteet. Palauttaa (keskus, pisteet) tai None."""
    import numpy as np
    img = next((i for i in bpy.data.images if "skinned" in i.name.lower() and "diffuse" in i.name.lower() and i.size[0] > 0), None)
    uvl = body.data.uv_layers.active
    if img is None or uvl is None:
        return None
    w, h = img.size
    px = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(px)
    px = px.reshape(h, w, 4)
    apex = Vector((bg["x"], bg["y"], bg["z"]))
    me = body.data
    samples = []
    for poly in me.polygons:
        if (poly.center - apex).length > 0.075 or poly.center.x < 0.0:
            continue
        li = list(poly.loop_indices)
        for k in range(1, len(li) - 1):
            tri = (li[0], li[k], li[k + 1])
            P = [me.vertices[me.loops[l].vertex_index].co for l in tri]
            U = [uvl.data[l].uv for l in tri]
            for a in range(6):
                for b in range(6 - a):
                    u, v = a / 5.0, b / 5.0
                    c = 1.0 - u - v
                    p = P[0] * u + P[1] * v + P[2] * c
                    uv = U[0] * u + U[1] * v + U[2] * c
                    col = px[min(h - 1, max(0, int(uv.y * h))), min(w - 1, max(0, int(uv.x * w)))]
                    samples.append((p.x, p.y, p.z, 0.3 * col[0] + 0.59 * col[1] + 0.11 * col[2]))
    s = np.array(samples)
    d = np.linalg.norm(s[:, :3] - np.array(apex), axis=1)
    ring = (d > 0.05) & (d < 0.075)
    if ring.sum() < 20:
        return None
    dark = s[(s[:, 3] < s[ring, 3].mean() - 0.06) & (d < 0.05), :3]
    if len(dark) < 20:
        return None
    cen = dark.mean(axis=0)
    dark = dark[np.linalg.norm(dark - cen, axis=1) < 0.04]
    cen = dark.mean(axis=0)
    return Vector(cen), dark


def _smooth_weights(bm, iters):
    """Luupainojen tasoitus verkon naapureiden yli (kupin ulkoreuna ei painu kuopalle, kun käsi nousee)."""
    dl = bm.verts.layers.deform.active
    if dl is None:
        return
    for _ in range(iters):
        new = []
        for v in bm.verts:
            acc = dict(v[dl])
            nb = [e.other_vert(v) for e in v.link_edges]
            for u in nb:
                for g, x in u[dl].items():
                    acc[g] = acc.get(g, 0.0) + x
            s = sum(acc.values()) or 1.0
            new.append({g: x / s for g, x in acc.items()})
        for v, w in zip(bm.verts, new):
            v[dl].clear()
            for g, x in w.items():
                if x > 1e-4:
                    v[dl][g] = x


def _bikini_mikro(rig, body, bg, neck, sh_top, yc, p1, n_back, ref_area):
    """Mikrokolmiokupit (Shirt_bikini): tasakylkinen kolmio (kärkikulma 54°, kärki 10° keskelle päin), jonka sisäympyrän
    keskus on nännipihan keskus; koko valitaan niin, että kuppien pinta-ala on n. 51 % tavallisista (ref_area) ja piha on
    vähintään 8 mm kupin reunasta (edestä katsottuna, mikä aliarvioi pinnan matkan). Nauhat 5,5 mm: kupin kärjestä niskaan
    (solmu ja nauhanpäät niskan takana), kuppien alakulmista selkään (solmu ja päät selässä) ja kuppien välissä kireä nauha
    rintojen välin yli. Kupit 5 mm, nauhat 6,5 mm rungon pinnan yläpuolella kupin päällä ja 3 mm muualla."""
    import numpy as np
    pinta = _Pinta(rig, body)
    ar = _areola(body, pinta, bg)
    if ar is None:
        c3 = Vector((bg["x"], bg["y"], bg["z"]))
        th = np.linspace(0, 2 * math.pi, 24, endpoint=False)
        dark = np.array([(c3.x + 0.022 * math.cos(a), c3.y, c3.z + 0.022 * math.sin(a)) for a in th])
        log("mikro: nännipihaa ei löytynyt tekstuurista, oletus kärki ja säde 2,2 cm")
    else:
        c3, dark = ar
    cx, cz = c3.x, c3.z
    fold = bg["fold"] if bg["fold"] is not None else bg["z"] - 0.05
    lim_x = bg["side"] + 0.010  # ulkokulma rinnan sivureunaan (tavallisen kupin ulkokulma on sivu + 6 mm)
    MG = 0.008  # pihan ja nännin reunasta kupin reunaan vähintään (edestä katsottuna; pinnan matka on pidempi)
    dk = [(float(q[0]), float(q[2])) for q in dark]
    # Peitettävä alue: tekstuurin nännipiha ja rungon nännimateriaalin (Human.nipple) pinta, joka ulottuu pihaa alemmas.
    me = body.data
    nip = {i for i, m in enumerate(me.materials) if m is not None and "nipple" in m.name.lower()}
    nv = {vi for poly in me.polygons if poly.material_index in nip for vi in poly.vertices}
    dk += [(me.vertices[vi].co.x, me.vertices[vi].co.z) for vi in nv if me.vertices[vi].co.x > 0.0]
    log("mikro: nännimateriaali %d pistettä (oikea puoli %d), peitettävä alue x %.3f..%.3f z %.3f..%.3f" % (
        len(nv), sum(1 for vi in nv if me.vertices[vi].co.x > 0.0), min(q[0] for q in dk), max(q[0] for q in dk),
        min(q[1] for q in dk), max(q[1] for q in dk)))

    def unit(deg):
        return Vector((math.cos(math.radians(deg)), math.sin(math.radians(deg))))

    def meet(n1, c1, n2, c2):
        det = n1.x * n2.y - n1.y * n2.x
        if abs(det) < 1e-9:
            return Vector((9.0, 9.0))
        return Vector(((c1 * n2.y - c2 * n1.y) / det, (n1.x * c2 - n2.x * c1) / det))

    hcache = {}

    def supp(deg):
        if deg not in hcache:
            n = unit(deg)
            hcache[deg] = max(n.x * x + n.y * z for x, z in dk) + MG
        return hcache[deg]

    def tri_of(fb, fo, fi, eb, ei):
        """Kolmio kolmesta suorasta (ulkonormaalit kulmissa fb = alareuna, fo = ulkoreuna, fi = sisäreuna): jokainen reuna MG
        pihan uloimman pisteen ulkopuolella, alareuna ja sisäreuna lisäksi eb ja ei kauempana. (kärki, sisäkulma, ulkokulma)."""
        ns = [unit(fb), unit(fo), unit(fi)]
        cs = [supp(fb), supp(fo), supp(fi)]
        cs[0] += eb
        cs[2] += ei
        return [meet(ns[1], cs[1], ns[2], cs[2]), meet(ns[0], cs[0], ns[2], cs[2]), meet(ns[0], cs[0], ns[1], cs[1])]

    def area2(t3):
        a_, b_, c_ = t3
        return 0.5 * abs((b_ - a_).x * (c_ - a_).y - (b_ - a_).y * (c_ - a_).x)

    def margin(t3):
        m = 9.0
        for k in range(3):
            a_, b_, o_ = t3[k], t3[(k + 1) % 3], t3[(k + 2) % 3]
            e = (b_ - a_).normalized()
            nrm = Vector((-e.y, e.x))
            if nrm.dot(o_ - a_) < 0.0:
                nrm = -nrm
            m = min(m, min(nrm.dot(Vector(q) - a_) for q in dk))
        return m

    ref2 = area2([Vector((bg["x"] - 0.01, bg["top_z"])), Vector((0.012, fold - 0.003)), Vector((lim_x - 0.002, fold - 0.003))])
    cands = []
    for fb in range(-100, -64, 5):
        for fo in range(10, 61, 5):
            for fi in range(140, 191, 5):
                for eb in (0.0, 0.005, 0.01, 0.015, 0.02):
                    for ei in (0.0, 0.005, 0.01, 0.015, 0.02, 0.025):
                        t3 = tri_of(fb, fo, fi, eb, ei)
                        ap_, in_, out_ = t3
                        if not (ap_.y > max(in_.y, out_.y) and out_.x > in_.x):
                            continue
                        lean = ap_.x - 0.5 * (in_.x + out_.x)
                        if out_.x > lim_x or ap_.y > bg["top_z"] - 0.007 or in_.x < 0.025 or lean > 0.0:
                            continue
                        e1 = (in_ - ap_).normalized()
                        e2 = (out_ - ap_).normalized()
                        ang = math.degrees(math.acos(max(-1.0, min(1.0, e1.dot(e2)))))
                        cands.append((area2(t3) / ref2, ang, fb, (fb, fo, fi, eb, ei)))
    if not cands:
        raise RuntimeError("mikro: kolmiota ei löytynyt")
    # Muodosta: kärkikulma n. 55° ja alareuna lähes vaakasuora; koko oikeilla kupeilla (ala paksunnettuna) n. 50 %:iin.
    pick = []
    for target in (0.40, 0.43, 0.46, 0.49, 0.52, 0.55, 0.58, 0.61):
        c = min(cands, key=lambda r: abs(r[0] - target) + 0.002 * abs(r[1] - 55.0) / 5.0 + 0.002 * abs(r[2] + 85.0) / 5.0)
        if c not in pick:
            pick.append(c)

    def on_cup(x, z, lift):
        y = pinta.front_y(x, z)
        loc, n, _, _ = pinta.nearest(Vector((x, y if y is not None else bg["y"] + 0.05, z)))
        return loc + n * lift

    # Selkänauhan kylkipiste (kainalon alla) ja nauhan suunta ulkokulmassa pinnan tangenttitasossa.
    z_bk = (bg["fold"] if bg["fold"] is not None else bg["z"] - 0.05) + 0.008
    zs = z_bk + 0.012
    LC = 0.0053  # nauhan alapinta kupin päällä (kuppi 5 mm rungosta)
    y_sp = bone_world(rig, "spine_03")[0].y
    xs = pinta.side_x(y_sp, zs)

    def band_z(O):
        """Selkänauhan korkeus kyljessä ja selässä: lähes vaakasuoraan kupin ulkokulmasta (kylki 1,8 cm ja selkä 4 cm
        kulman alapuolella, ei kuitenkaan poimun alle), jolloin nauha kiertää rintakehän eikä sukella rinnan alle."""
        return max(zs, O.y - 0.018), max(z_bk, O.y - 0.040)

    def band_dir(O, sx):
        O3 = on_cup(O.x, O.y, LC)
        z_s3, _ = band_z(O)
        side3 = Vector((sx * (pinta.side_x(y_sp, z_s3) + 0.004), y_sp, z_s3))
        _, n3, _, _ = pinta.nearest(O3)
        tb = side3 - O3
        return O3, side3, (tb - n3 * tb.dot(n3)).normalized()

    def cupfn(prm, sx):
        t_, i_, o_ = [(sx * q.x, q.y) for q in tri_of(*prm)]
        mid = ((t_[0] + i_[0] + o_[0]) / 3.0, (t_[1] + i_[1] + o_[1]) / 3.0)
        O3, _, tb = band_dir(Vector(o_), sx)
        co = O3 + tb * 0.004

        def near(c):
            return (c - O3).length < 0.05

        def fn(bm):
            inflate(bm, 0.005)
            cut(bm, Vector((0, yc, 0)), Vector((0, 1, 0)), "outer")
            cut(bm, p1, n_back, "outer")
            cut_line(bm, t_, i_, mid)
            cut_line(bm, t_, o_, mid)
            cut_line(bm, i_, o_, mid)
            # Ulkokulma rinnan kyljellä: xz-kolmio venyy kyljen pinnalla pitkäksi kärjeksi. Kulma katkaistaan 4 mm
            # selkänauhan alun taakse kohtisuoraan nauhaa vastaan (vain kulman lähellä).
            _split(bm, co, tb, only=near)
            bmesh.ops.delete(bm, geom=[f for f in bm.faces if near(f.calc_center_median()) and (f.calc_center_median() - co).dot(tb) > 0.0], context="FACES")
            _keep_largest(bm)
            _smooth_weights(bm, 4)
        return fn

    best = None
    for c in pick:
        cups = [keep_part(body, "Bikini_cup_l", cupfn(c[3], 1.0)), keep_part(body, "Bikini_cup_r", cupfn(c[3], -1.0))]
        a = sum(_area(o) for o in cups) / ref_area
        for o in cups:
            bpy.data.objects.remove(o, do_unlink=True)
        if best is None or abs(a - 0.50) < abs(best[1] - 0.50):
            best = (c, a)
    (fratio, ang, _, prm), ratio = best
    t3 = tri_of(*prm)
    mg = margin(t3)
    log("mikro: piha keskus x %.3f z %.3f (%d näytettä, x %.3f..%.3f z %.3f..%.3f), kolmio kärki (%.3f, %.3f) sisä (%.3f, %.3f) "
        "ulko (%.3f, %.3f), kärkikulma %.0f°, pinta-ala %.0f %% tavallisesta (edestä %.0f %%), pihan reunasta %.1f cm" % (
            cx, cz, len(dark), min(q[0] for q in dk), max(q[0] for q in dk), min(q[1] for q in dk), max(q[1] for q in dk),
            t3[0].x, t3[0].y, t3[1].x, t3[1].y, t3[2].x, t3[2].y, ang, 100 * ratio, 100 * fratio, 100 * mg))
    cups = [keep_part(body, "Bikini_cup_l", cupfn(prm, 1.0)), keep_part(body, "Bikini_cup_r", cupfn(prm, -1.0))]

    nz = neck
    ny = bone_world(rig, "neck_01")[0].y
    xn = pinta.side_x(ny, nz + 0.015)
    by_neck = pinta.back_y(0.0, nz + 0.02)
    by_back = pinta.back_y(0.0, z_bk)
    ay = 0.5 * (pinta.front_y(0.0, z_bk) + by_back)  # vartalon pystyakseli selkänauhan korkeudella
    W = 0.0055
    pieces = []
    t_, i_, o_ = t3
    ends = {}
    for sx in (1.0, -1.0):
        T = Vector((sx * t_.x, t_.y))
        I = Vector((sx * i_.x, i_.y))
        O = Vector((sx * o_.x, o_.y))
        # Niskanauha: kupin kärjen alta (1,2 cm kupin sisällä) kaulan juuren sivulle ja niskan taakse.
        # Alku kupin pinnalla (LC) ohentuen ja kapeten: nauha nousee kupista eikä alussa ole päätyä. Alku on kärjen ja
        # kaulan juuren suoralla 1,5 cm kupin sisällä (edestä katsottuna), jolloin nauha jatkuu kärjestä suoraan ja
        # kireänä kaulalle eikä kärjen yläpuolelle tule mutkaa.
        nk = Vector((sx * (xn + 0.006), ny - 0.01, nz + 0.005))
        tip = on_cup(T.x, T.y, LC)
        d2 = Vector((nk.x - tip.x, nk.z - tip.z)).normalized()
        # Alkuosa (8 mm) kupin päällä: niskanauhan suunnan jatke, mutta rajattuna kupin kärkikulman keskelle (30 % puolikulmasta),
        # muuten alku jää kupin reunan ulkopuolelle ja näkyy käsi ylhäällä piikkinä kupin vieressä.
        e_in, e_out = (I - T).normalized(), (O - T).normalized()
        bis = (e_in + e_out).normalized()
        half = math.atan2(abs(e_in.x * bis.y - e_in.y * bis.x), e_in.dot(bis))
        hd = -d2
        rel = math.atan2(bis.x * hd.y - bis.y * hd.x, bis.dot(hd))
        rel = max(-0.3 * half, min(0.3 * half, rel))
        hd = Vector((bis.x * math.cos(rel) - bis.y * math.sin(rel), bis.x * math.sin(rel) + bis.y * math.cos(rel)))
        a0 = T + hd * 0.008
        ctrl = [(on_cup(a0.x, a0.y, LC), LC), (tip, LC), (nk, 0.003),
                (Vector((sx * xn * 0.75, by_neck - 0.01, nz + 0.02)), 0.003), (Vector((sx * 0.006, by_neck, nz + 0.022)), 0.003)]
        pieces.append(_ribbon(pinta, _path(pinta, ctrl, smooth=40), W, taper_start=4, anchors=[c for c, _ in ctrl[1:]]))
        # Selkänauha: ulkokulman sisältä kylkeen kainalon alle ja selän keskelle.
        O3, side3, tb = band_dir(O, sx)
        _, zb = band_z(O)
        back_pt = Vector((sx * 0.006, pinta.back_y(0.0, zb), zb))
        # Alku 1,4 cm kupin sisällä sen suoran jatkeella, jota pitkin nauha lähtee kulmasta kylkeen (esilaskettu polku
        # kulmasta selkään): ei koukkua kulmassa.
        pre = _path(pinta, [(O3, LC), (side3, 0.003), (back_pt, 0.003)], axis=ay, smooth=60, max_gap=0.006, relax=40)
        O3 = pre[0]  # säteittäin siirretty kulma: alkuosa päättyy samaan pisteeseen (ei hyppyä)
        _, n3, _, _ = pinta.nearest(O3)
        d0 = pre[min(4, len(pre) - 1)] - pre[0]
        d0 = (d0 - n3 * d0.dot(n3)).normalized()
        o0 = O3 - d0 * 0.014
        # Kupin päällä oleva alku ilman säteittäistä siirtoa (se siirtäisi rinnan etusivun pisteen kauas: lenkki) ja
        # kulmasta eteenpäin esilaskettu polku: kireä, mutta enintään 6 mm pinnasta, jolloin nauha painuu rinnan sivun ja
        # kyljen väliseen notkoon (joustava nauha) eikä jää 1–2 cm:n kaareksi.
        head = _path(pinta, [(o0, LC), (O3, LC)], smooth=0)
        head[-1] = O3
        # Painot ihon mukaan (kaikki luut): nauha kulkee 2–9 mm iholla, ja kyljen iho nousee käsi ylhäällä olkavarren mukana.
        pieces.append(_ribbon(pinta, head[:-1] + pre, W, taper_start=4, keep_arm=True))
        ends[sx] = on_cup(I.lerp(T, 0.08).x, I.lerp(T, 0.08).y, LC)
    # Kuppien välinen nauha: suora ja kireä rintojen välin yli.
    pieces.append(_ribbon(pinta, _path(pinta, [(ends[1.0], LC), (ends[-1.0], LC)]), W, anchors=[]))
    # Solmut ja nauhanpäät niskan takana ja selässä.
    _, zb = band_z(Vector((o_.x, o_.y)))
    for kc, zz in ((Vector((0.0, by_neck, nz + 0.022)), nz + 0.022), (Vector((0.0, pinta.back_y(0.0, zb), zb)), zb)):
        loc, ns, _, _ = pinta.nearest(kc)
        pieces.append(_knot(pinta, loc + ns * 0.007, Vector((1, 0, 0)), ns, r=(0.007, 0.005, 0.0035)))
        for sx, ln in ((1.0, 0.045), (-1.0, 0.04)):
            d = Vector((0.25 * sx, 0.0, -1.0))
            d = (d - ns * d.dot(ns)).normalized()
            start = loc - Vector((0, 0, 0.003))
            ctrl = [(start, 0.006), (start + d * 0.01, 0.0045), (start + d * ln, 0.003)]
            pieces.append(_ribbon(pinta, _path(pinta, ctrl, tight=False), W, taper_end=True))
    extra = _gen_object("Bikini_strings", body, pieces)
    top = join_parts(cups + [extra], "Shirt_bikini")
    _cloth_report("mikro", top, pinta)
    pinta.free()
    return top


def make_clothes(rig, body, female=False, kind=""):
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
        parts += make_bikini(rig, body, bg, neck, sh_top, pel, kind)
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


def suuontelo_ihon_alle(base, vara=0.003):
    """Kuihtunut poski (vanhat kasvot) voi painua suuontelon seinän taakse, jolloin punainen seinä näkyy ihon läpi. Suuontelo ja
    sierainten sisäpinta ovat omia UV-saarekkeitaan (ihotekstuurin punaiset alueet): niiden pisteet, jotka ovat alle vara metriä
    ihon pinnan alla tai sen päällä, siirretään ihon normaalin suuntaan sisään. Reunan pisteet (yhteiset ihon kanssa) ja niiden
    naapurit pysyvät paikallaan, joten huulten reuna ei muutu."""
    me = base.data
    uv = me.uv_layers.active.data
    ryhma = base.vertex_groups["body"].index
    runko = {v.index for v in me.vertices if any(g.group == ryhma and g.weight > 0.5 for g in v.groups)}
    sisa, iho = [], []
    for p in me.polygons:
        if not all(i in runko for i in p.vertices):
            continue
        u = sum(uv[l].uv.x for l in p.loop_indices) / p.loop_total
        v = 1.0 - sum(uv[l].uv.y for l in p.loop_indices) / p.loop_total  # kuvan yläreunasta
        punainen = (u > 0.75 and v > 0.855) or (u < 0.16 and 0.355 < v < 0.465)
        (sisa if punainen else iho).append(p)
    ihon = {i for p in iho for i in p.vertices}
    reuna = ihon & {i for p in sisa for i in p.vertices}
    lahella = {i for p in sisa if any(j in reuna for j in p.vertices) for i in p.vertices}
    siirra = {i for p in sisa for i in p.vertices} - lahella
    bvh = BVHTree.FromPolygons([v.co.copy() for v in me.vertices], [tuple(p.vertices) for p in iho])
    n, suurin = set(), 0.0
    for kierros in range(4):
        for i in siirra:
            q, nor, _, d = bvh.find_nearest(me.vertices[i].co, 0.03)
            if q is None:
                continue
            s = (me.vertices[i].co - q).dot(nor)  # > 0 ihon ulkopuolella
            if s > -vara:
                me.vertices[i].co = q - nor * vara * 1.02
                n.add(i)
                suurin = max(suurin, s + vara)
    log("suuontelo: %d pistettä (reunan lähellä %d ennallaan), ihon alle siirretty %d, enintään %.1f mm" % (len(siirra), len(lahella), len(n), suurin * 1000))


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
    if kind.endswith("_old"):
        suuontelo_ihon_alle(base)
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

    clothes = make_clothes(rig, base, kind.startswith("f_"), kind)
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
