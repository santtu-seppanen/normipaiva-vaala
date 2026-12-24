# Blender: glb_lahikuva.py -- <ulos_etuliite> <keskus x,y,z> <ortho m> <a.glb> [b.glb]: Workbench-lähikuvat edestä, alta 45°, takaa,
# sivulta (vain runko ja bikinit). Jokainen glb omaan kuvaansa.
import bpy, sys, math
from mathutils import Vector
a = sys.argv[sys.argv.index("--") + 1:]
out, cen, osc, files = a[0], Vector([float(v) for v in a[1].split(",")]), float(a[2]), a[3:]
views = {"etu": (0, 0), "alta": (0, 45), "taka": (180, 0), "sivu": (90, 0), "vino": (40, 10)}
for fi, f in enumerate(files):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=f)
    for o in bpy.data.objects:
        if o.type == "MESH":
            nm = o.name.split(".")[0]
            keep = nm in ("Body", "base", "Shirt_bikini", "Pants_bikini")
            o.hide_render = not keep
            o.color = (0.1, 0.1, 0.12, 1) if nm in ("Shirt_bikini", "Pants_bikini") else (0.92, 0.72, 0.6, 1)
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "STUDIO"; sc.display.shading.color_type = "OBJECT"; sc.display.shading.show_cavity = True
    sc.world = bpy.data.worlds.new("w"); sc.world.color = (1, 1, 1)
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x = sc.render.resolution_y = 800
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.type = "ORTHO"; cam.data.ortho_scale = osc
    for vn, (yaw, pitch) in views.items():
        y, p = math.radians(yaw), math.radians(pitch)
        d = Vector((math.sin(y) * math.cos(p), -math.cos(y) * math.cos(p), -math.sin(p)))  # kamerasta poispäin (edestä: -y on etu)
        cam.location = cen + d * 2.0
        cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = "%s_%d_%s.png" % (out, fi, vn)
        bpy.ops.render.render(write_still=True)
