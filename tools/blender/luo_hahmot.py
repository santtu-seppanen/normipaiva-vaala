"""Pelin hahmojen rungot MPFB 2:lla (MakeHuman Blenderissä): yksi glb per ruumiintyyppi.

Ajo (Blender 4.5 LTS, MPFB 2.0.18 laajennuksena, MakeHuman system assets purettu MPFB:n käyttäjädataan):
    blender --background --python tools/blender/luo_hahmot.py -- [tyyppi ...]
Tyypit (ARKKITYYPIT): m_norm, m_heavy, m_slim, m_old, f_norm, f_slim, f_heavy, f_old, f_bust. Ilman argumentteja kaikki.
Tulos: assets/characters/mpfb/<tyyppi>.glb
Lisäosat: ... -- --lisat [tyyppi ...] -> assets/characters/mpfb/<tyyppi>_lisa.glb (paljaat jalkaterät, sukuelimet, naisilla make_vulva;
varsinainen glb ei muutu). Aineiston polku: ympäristömuuttuja MPFB_DATA (oletus macOS:n MPFB-käyttäjädata).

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

ASSET_ROOT = os.environ.get("MPFB_DATA") or os.path.expanduser("~/Library/Application Support/Blender/4.5/extensions/.user/blender_org/mpfb/data")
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
    "f_heavy": {"macro": {"gender": 0.0, "age": 0.58, "muscle": 0.3, "weight": 0.78, "height": 0.5, "cupsize": 0.7}, "skin": "middleage_caucasian_female",
                "targets": {}},
    "f_bust": {"macro": {"gender": 0.0, "age": 0.5, "muscle": 0.3, "weight": 0.5, "height": 0.5, "cupsize": 1.0}, "skin": "middleage_caucasian_female",
               "targets": {}},  # Helena: iso rintakehä (cupsize 1,0)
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


def make_clothes(rig, body):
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
    female = body.get("is_female", False)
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
        cut(bm, Vector((0, 0, neck - 0.15)), Vector((0, 0, 1)), "outer")
        cut(bm, Vector((0, 0, neck - 0.30)), Vector((0, 0, 1)), "inner")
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
    macro["firmness"] = 0.5
    macro["race"] = dict(RACE)
    log("[%s] runko" % kind)
    base = HumanService.create_human(mask_helpers=False, detailed_helpers=True, extra_vertex_groups=True,
                                     feet_on_ground=True, scale=0.1, macro_detail_dict=macro)
    for name, val in cfg["targets"].items():
        path = TargetService.target_full_path(name)
        TargetService.load_target(base, path, weight=val, name=name)
    sel(base)
    if base.data.shape_keys:
        bpy.ops.object.shape_key_remove(all=True, apply_mix=True)  # kaikki muodot kiinteästi verkkoon

    log("rigi")
    rig = HumanService.add_builtin_rig(base, "game_engine", import_weights=True)
    for n in ("pelvis", "head", "foot_l", "upperarm_l"):
        log("rigi %s %s %s" % (n, rig.data.bones[n].head_local, rig.data.bones[n].tail_local))
    log("mesh z %.3f..%.3f" % (min(v.co.z for v in base.data.vertices), max(v.co.z for v in base.data.vertices)))
    log("T-asento; rig loc %s scale %s rot %s parent %s; base loc %s scale %s" % (rig.location, rig.scale, rig.rotation_euler, rig.parent, base.location, base.scale))
    log("ennen: x-väli %.3f..%.3f" % (min(v.co.x for v in base.data.vertices), max(v.co.x for v in base.data.vertices)))
    tpose(rig, base)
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

    clothes = make_clothes(rig, base)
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
