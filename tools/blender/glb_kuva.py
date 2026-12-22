"""MPFB-runkojen vertailukuva Blenderissä (Workbench, ortografinen): glb:t rinnakkain T-asennossa edestä, sivulta ja takaa.
Näkyvät vain runko, bikinit (vanhoissa glb:issä tuubitoppi ja alaosa), pitkä hius, kulmat ja silmät (muut osat piiloon).
Ympäristömuuttuja KUVA_OSAT (pilkuin) vaihtaa näkyvät vaate-osat, esim. KUVA_OSAT=Shirt_tube,Pants_brief; KUVA_HIUS=0
piilottaa hiukset (selän nauhat näkyviin takakuvassa). KUVA_ALTA=<asteet> kuvaa alaviistosta (esim. 35).

    blender --background --factory-startup --python tools/blender/glb_kuva.py -- <ulos> a.glb [b.glb ...]

Tulos: <ulos>.png (edestä, sivulta ja takaa allekkain, valkoinen tausta) sekä erikseen <ulos>_etu.png, _sivu.png ja _taka.png. Käyttö: luo_hahmot.py:n koeleivonnat ennen peliin vientiä
(docs/suunnitelma-strippari-vartalo.md)."""
import bpy, sys, math, os
import numpy as np

args = sys.argv[sys.argv.index("--") + 1:]
out, files = args[0], args[1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
GAP = 1.6  # m hahmojen väli: T-asennon kärkiväli on noin 1,5 m
BASE = ("Body", "Human.eyebrow001", "Human.low-poly") + (() if os.environ.get("KUVA_HIUS") == "0" else ("Human.long01",))
CLOTH = (0.1, 0.1, 0.12, 1)
COLS = {"Body": (0.92, 0.72, 0.6, 1)}
roots = []
for i, f in enumerate(files):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=f)
    new = [o for o in bpy.data.objects if o not in before]
    names = {o.name.split(".")[0] for o in new}
    cloth = os.environ.get("KUVA_OSAT", "").split(",") if os.environ.get("KUVA_OSAT") else (
        ["Shirt_bikini", "Pants_bikini"] if "Shirt_bikini" in names else ["Shirt_tube", "Pants_brief"])
    for o in new:
        if o.type != "MESH":
            continue
        base = next((s for s in BASE if o.name.startswith(s)), None)
        is_cloth = o.name.split(".")[0] in cloth
        o.hide_render = base is None and not is_cloth
        o.color = CLOTH if is_cloth else COLS.get(base, (0.55, 0.42, 0.3, 1))
    for r in [o for o in new if o.parent is None]:
        r.location.x += i * GAP
        roots.append(r)
scene = bpy.context.scene
scene.render.engine = "BLENDER_WORKBENCH"
scene.display.shading.light = "STUDIO"
scene.display.shading.color_type = "OBJECT"
scene.display.shading.show_cavity = True
scene.world = bpy.data.worlds.new("valkoinen")
scene.world.color = (1.0, 1.0, 1.0)
scene.render.film_transparent = False
scene.view_settings.view_transform = "Standard"  # AgX harmaannuttaa valkoisen taustan
scene.render.resolution_y = 900
scene.render.resolution_x = int(900 * max(1.0, len(files) * GAP / 1.9))
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
scene.collection.objects.link(cam)
scene.camera = cam
cam.data.type = "ORTHO"
cam.data.ortho_scale = max(1.9, len(files) * GAP)
cx = (len(files) - 1) * GAP / 2
below = math.radians(float(os.environ.get("KUVA_ALTA", "0")))  # kamera kiertää keskikohdan alapuolelle ja katsoo ylöspäin
cam.location = (cx, -4.0 * math.cos(below), 0.88 - 4.0 * math.sin(below))
cam.rotation_euler = (math.radians(90) + below, 0, 0)
scene.render.filepath = out + "_etu.png"
bpy.ops.render.render(write_still=True)
for r in roots:
    r.rotation_mode = "XYZ"  # tuotu luuranko on kvaterniotilassa: euler-kierto ei muuten vaikuta
    r.rotation_euler.z += math.radians(90)
scene.render.filepath = out + "_sivu.png"
bpy.ops.render.render(write_still=True)
for r in roots:
    r.rotation_euler.z += math.radians(90)
scene.render.filepath = out + "_taka.png"
bpy.ops.render.render(write_still=True)
# Yhdistelmä: etu ylhäällä, sivu ja taka alla (Blenderin kuvan rivit alhaalta ylös, joten järjestys käänteinen).
ims = [bpy.data.images.load(out + "_" + v + ".png") for v in ("taka", "sivu", "etu")]
w, h = ims[0].size
px = []
for im in ims:
    a = np.empty(w * h * 4, dtype=np.float32)
    im.pixels.foreach_get(a)
    px.append(a)
comb = bpy.data.images.new("yhdistelma", w, h * len(ims))
comb.pixels.foreach_set(np.concatenate(px))
comb.filepath_raw = out + ".png"
comb.file_format = "PNG"
comb.save()
