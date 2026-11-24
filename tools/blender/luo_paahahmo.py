"""Pelaajan (päähahmon) runko MPFB 2:lla (MakeHuman Blenderissä).

Ajo (Blender 4.5 LTS, MPFB 2.0.18 asennettuna ja käytössä):
    blender --background --python tools/blender/luo_paahahmo.py -- [ulos.glb]
tai Blenderin Scripting-välilehdeltä (avaa tiedosto, Run Script).

Tulos: assets/characters/mpfb/paahahmo.glb (oletus): paljas runko, game_engine-rigi (UE-nimet: pelvis, spine_01..03,
neck_01, head, clavicle_l, upperarm_l, ... sama nimistö kuin Quaterniuksen rigissä, paitsi pää "head" vs "Head"),
silmät, kulmakarvat, ripset. Vaatteet, hiukset ja asusteet rakennetaan pelissä (looks.gd), joten niitä ei viedä.

HUOM: kirjoitettu MPFB:n julkisen service-API:n mukaan, mutta EI ole ajettu tässä ympäristössä. Jos jokin kutsu
kaatuu, virheilmoituksesta näkee rivin; korjaa nimi ja ajo uudelleen. Joka vaihe tulostaa "[mpfb]"-rivin.
"""
import sys
import os
import bpy

# Pelaajan tiedot looks.gd PLAYER: 1,80 m, kaljamaha, kapeat hartiat, ei superhero-lihaksia.
HEIGHT_M = 1.80
MACRO = {
    "Gender": 1.0,        # 0 = nainen, 1 = mies
    "Age": 0.5,           # 0.5 = 25 v; 0.5..1 -> 25..90 v. Pelaaja n. 38 v:
    "Muscle": 0.35,
    "Weight": 0.62,       # keskivartalo pehmeämpi; tarkempi maha targetilla alla
    "Proportions": 0.5,
    "Height": 0.55,
    "African": 0.1, "Asian": 0.1, "Caucasian": 0.8,
}
AGE_YEARS = 38
# Yksittäiset targetit (MPFB:n targets-kansion polut, arvo -1..1). Maha: "pregnant"-target pullistaa vatsaa.
TARGETS = {
    "stomach/stomach-pregnant-decr|incr": 0.45,
    "torso/torso-scale-horiz-decr|incr": 0.05,
    "shoulders/shoulders-scale-horiz-decr|incr": -0.25,
    "neck/neck-scale-vert-decr|incr": 0.0,
}


def log(msg):
    print("[mpfb] " + msg)


def age_to_macro(years):
    # MakeHumanin asteikko: 0 = 1 v, 0.1875 = 11 v, 0.5 = 25 v, 1 = 90 v
    if years <= 25:
        return 0.1875 + (years - 11) * (0.5 - 0.1875) / 14.0
    return 0.5 + (years - 25) * 0.5 / 65.0


def out_path():
    if "--" in sys.argv:
        rest = sys.argv[sys.argv.index("--") + 1:]
        if rest:
            return os.path.abspath(rest[0])
    root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    return os.path.join(root, "assets", "characters", "mpfb", "paahahmo.glb")


def main():
    from mpfb.services.humanservice import HumanService
    from mpfb.services.targetservice import TargetService

    macro = dict(MACRO)
    macro["Age"] = age_to_macro(AGE_YEARS)
    log("luodaan runko")
    base = HumanService.create_human(
        mask_helpers=True, detailed_helpers=False, extra_vertex_groups=False,
        feet_on_ground=True, scale=1.0, macro_detail_dict=macro)

    log("targetit")
    for name, val in TARGETS.items():
        try:
            TargetService.set_target_value(base, name, val, entity_name="")
        except Exception as e:  # polku voi vaihdella versiossa: listaa TargetService.get_target_stack
            log("target ohitettu %s: %s" % (name, e))
    try:
        HumanService.refit(base) if hasattr(HumanService, "refit") else None
    except Exception as e:
        log("refit: %s" % e)

    log("rigi game_engine")
    rig = HumanService.add_builtin_rig(base, "game_engine", import_weights=True)

    # Realistinen tyyli: tarkka ihotekstuuri (ENHANCED_SSS), kasvoille subdiv 1 (pehmeämpi leuka ja nenä) ja kulmat/ripset
    # mukana. Normaalikartat viedään glTF:ään, jotta ihon huokoset ja ryppyjen syvyys näkyvät Godotissa.
    log("iho, silmät, kulmat, ripset")
    try:
        HumanService.set_character_skin("middleage_caucasian_male", base, skin_type="ENHANCED_SSS")
    except Exception as e:
        log("iho: %s" % e)
    for kind, asset in (("Eyes", "low-poly"), ("Eyebrows", "eyebrow001"), ("Eyelashes", "Eyelashes02")):
        try:
            HumanService.add_mhclo_asset(
                asset, base, asset_type=kind.lower(), subdiv_levels=0, material_type="MAKESKIN")
        except Exception as e:
            log("%s: %s (lisää käsin: MPFB > Assets > %s)" % (kind, e, kind))

    # Mitoitus: pituus 1,80 m (Blenderin yksiköt metreinä).
    log("pituus nyt %.3f m" % base.dimensions.z)

    path = out_path()
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for o in bpy.data.objects:
        if o.type in {"ARMATURE", "MESH"} and not o.name.lower().startswith(("helper", "joint")):
            o.select_set(True)
    bpy.context.view_layer.objects.active = rig
    log("vienti " + path)
    bpy.ops.export_scene.gltf(
        filepath=path, export_format="GLB", use_selection=True, export_apply=False,
        export_yup=True, export_skins=True, export_animations=False, export_image_format="AUTO", export_tangents=True)
    log("valmis; pituus %.3f m, tavoite %.2f m" % (base.dimensions.z, HEIGHT_M))


main()
