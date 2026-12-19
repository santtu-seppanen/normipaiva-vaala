"""MPFB-runkojen vertailukuva Blenderissä (Workbench, ortografinen): glb:t rinnakkain T-asennossa edestä ja sivulta.
Näkyvät vain runko, tuubitoppi, bikinialaosa, pitkä hius, kulmat ja silmät (muut vaihtoehtoiset osat piiloon).

    blender --background --factory-startup --python tools/blender/glb_kuva.py -- <ulos> a.glb [b.glb ...]

Tulos: <ulos>.png (etukuva ylhäällä, sivukuva alla, valkoinen tausta) sekä erikseen <ulos>_etu.png ja <ulos>_sivu.png. Käyttö: luo_hahmot.py:n koeleivonnat ennen peliin vientiä
(docs/suunnitelma-strippari-vartalo.md)."""
import bpy, sys, math
import numpy as np

args = sys.argv[sys.argv.index("--") + 1:]
out, files = args[0], args[1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
GAP = 1.6  # m hahmojen väli: T-asennon kärkiväli on noin 1,5 m
SHOW = ("Body", "Shirt_tube", "Pants_brief", "Human.long01", "Human.eyebrow001", "Human.low-poly")
COLS = {"Body": (0.92, 0.72, 0.6, 1), "Shirt_tube": (0.1, 0.1, 0.12, 1), "Pants_brief": (0.1, 0.1, 0.12, 1)}
roots = []
for i, f in enumerate(files):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=f)
    new = [o for o in bpy.data.objects if o not in before]
    for o in new:
        if o.type != "MESH":
            continue
        base = next((s for s in SHOW if o.name.startswith(s)), None)
        o.hide_render = base is None
        o.color = COLS.get(base, (0.55, 0.42, 0.3, 1))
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
cam.location = (cx, -4.0, 0.88)
cam.rotation_euler = (math.radians(90), 0, 0)
scene.render.filepath = out + "_etu.png"
bpy.ops.render.render(write_still=True)
for r in roots:
    r.rotation_mode = "XYZ"  # tuotu luuranko on kvaterniotilassa: euler-kierto ei muuten vaikuta
    r.rotation_euler.z += math.radians(90)
scene.render.filepath = out + "_sivu.png"
bpy.ops.render.render(write_still=True)
# Yhdistelmä: etu ylhäällä, sivu alla (Blenderin kuvan rivit alhaalta ylös, joten sivu ensin).
ims = [bpy.data.images.load(out + "_sivu.png"), bpy.data.images.load(out + "_etu.png")]
w, h = ims[0].size
px = []
for im in ims:
    a = np.empty(w * h * 4, dtype=np.float32)
    im.pixels.foreach_get(a)
    px.append(a)
comb = bpy.data.images.new("yhdistelma", w, h * 2)
comb.pixels.foreach_set(np.concatenate(px))
comb.filepath_raw = out + ".png"
comb.file_format = "PNG"
comb.save()
