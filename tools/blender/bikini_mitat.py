# Blender: bikini_mitat.py -- <runko.glb> <lisa.glb>: stringin leveys ja kankaan peittovara (häpyosa, nännimateriaali).
# Käyttö: blender --background --factory-startup --python tools/blender/bikini_mitat.py -- f_strippari.glb f_strippari_lisa.glb
# Tulostaa MITTA-rivit: stringin x-leveys z-viipaleina, haarakaistaleen leveys y-viipaleina, häpyosan (Genitals) etäisyys kankaan
# reunaan suunnittain ja nännimateriaalin etäisyys kupin reunaan (3D, glTF:n saumat yhdistetty).
import bpy, bmesh, sys, math
from mathutils import Vector
from mathutils.bvhtree import BVHTree
a = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
for p in a[:2]:
    bpy.ops.import_scene.gltf(filepath=p)
obs = {o.name: o for o in bpy.data.objects if o.type == "MESH"}
def verts(o, mat=None):
    me = o.data; mw = o.matrix_world
    if mat is None:
        return [mw @ v.co for v in me.vertices]
    idx = {i for i, m in enumerate(me.materials) if m and mat in m.name}
    vs = {vi for p in me.polygons if p.material_index in idx for vi in p.vertices}
    return [mw @ me.vertices[i].co for i in vs]
def boundary(o):
    bm = bmesh.new(); bm.from_mesh(o.data); bm.transform(o.matrix_world)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=0.0002)  # glTF jakaa pisteet saumoissa: ei oikeita reunoja
    es = [(e.verts[0].co.copy(), e.verts[1].co.copy()) for e in bm.edges if len(e.link_faces) == 1]
    bm.free(); return es
def seg_d(p, a_, b_):
    ab = b_ - a_; t = max(0.0, min(1.0, (p - a_).dot(ab) / max(ab.length_squared, 1e-12)))
    return (a_ + ab * t - p).length
def find(name):
    for k, o in obs.items():
        if k.startswith(name):
            return o
pants, shirt, gen, base = find("Pants_bikini"), find("Shirt_bikini"), find("Genitals"), find("Body") or find("base")
pv = verts(pants)
print("MITTA alaosa pisteitä %d, z %.3f..%.3f" % (len(pv), min(v.z for v in pv), max(v.z for v in pv)))
# String takana: x-leveys z-viipaleissa (y > 0 = taka, |x| < 3 cm).
back = [v for v in pv if v.y > 0.0 and abs(v.x) < 0.03]
zs = sorted(v.z for v in back)
if back:
    z = max(v.z for v in back)
    rows = []
    while z > min(v.z for v in back):
        sl = [v.x for v in back if abs(v.z - z) < 0.002]
        if len(sl) >= 2:
            rows.append((z, max(sl) - min(sl)))
        z -= 0.01
    print("MITTA string leveys (z: mm) " + " ".join("%.3f:%.1f" % (zz, 1000 * w) for zz, w in rows))
    w_min = min(w for zz, w in rows if zz < max(v.z for v in back) - 0.04) if len(rows) > 4 else 0.0
    print("MITTA string kapein %.1f mm (yläkolmion alapuolella)" % (1000 * w_min))
# Haarakaistale: x-leveys y-viipaleissa alhaalla (z < alin + 3 cm).
zmin = min(v.z for v in pv)
low = [v for v in pv if v.z < zmin + 0.03]
y = min(v.y for v in low); rows = []
while y < max(v.y for v in low):
    sl = [v.x for v in low if abs(v.y - y) < 0.0015]
    if len(sl) >= 2:
        rows.append((y, max(sl) - min(sl)))
    y += 0.005
print("MITTA haara leveys (y: mm) " + " ".join("%.3f:%.1f" % (yy, 1000 * w) for yy, w in rows))
# Peittovara: häpyosan pisteistä lähimpään kankaan reunaan (3D) suunnittain.
be = boundary(pants)
gv = verts(gen) if gen else []
if gv:
    cy = sum(v.y for v in gv) / len(gv); cz = sum(v.z for v in gv) / len(gv)
    y0, y1 = min(v.y for v in gv), max(v.y for v in gv)
    best = {}
    for v in gv:
        d, e = min(((seg_d(v, p, q), (p, q)) for p, q in be), key=lambda r: r[0])
        mid = (e[0] + e[1]) * 0.5
        side = "sivu" if abs(mid.x) > 0.012 and mid.y < y1 + 0.004 else ("taka" if mid.y > y1 - 0.002 else "etu")
        if side not in best or d < best[side][0]:
            best[side] = (d, v, mid)
    for k, (d, v, mid) in sorted(best.items()):
        print("MITTA häpyosan peittovara %s %.1f mm (häpyosan piste %s, reuna %s)" % (k, 1000 * d, tuple(round(c, 3) for c in v), tuple(round(c, 3) for c in mid)))
    print("MITTA häpyosa y %.3f..%.3f x %.3f..%.3f" % (y0, y1, min(v.x for v in gv), max(v.x for v in gv)))
# Kupit: nännimateriaalin pisteistä lähimpään kupin reunaan.
nv = verts(base, "nipple") if base else []
if shirt and nv:
    sb = boundary(shirt)
    m = min(min(seg_d(v, p, q) for p, q in sb) for v in nv)
    print("MITTA nännimateriaalin peittovara kupin reunaan %.1f mm (%d pistettä)" % (1000 * m, len(nv)))
