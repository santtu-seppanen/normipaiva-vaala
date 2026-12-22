"""Mittaa MPFB-glb:n rungosta (Body) vartalon muotoja: rinnan kärki ja kylki, vyötärö, lantio, pakarat sekä tuubitopin ja
bikinialaosan rajat ja selkärangan luiden etäisyys selän pinnasta (glTF: y ylös, +z eteen; metreinä mallin mittakaavassa).
Ei tarvitse Blenderiä.

    python3 -I tools/blender/glb_mitat.py a.glb [b.glb ...]
    python3 -I tools/blender/glb_mitat.py --taite x=0.14 0.70 0.80 0.005 a.glb [b.glb ...]
    python3 -I tools/blender/glb_mitat.py --taite h=0.75 0.00 0.16 0.010 a.glb [b.glb ...]

Vyötärö on kapein ja lantio levein vartalon leveys hakuväleillä (karkea, vertailuun tyyppien välillä).
--taite: rungon etupinnan leikkauskäyrä pystytasossa x (m; väli ja askel pituuden osina h) tai vaakatasossa h (väli ja
askel x metreinä) ja sen suunnan muutos askelten välillä (astetta; sileällä pinnalla pieni, taite näkyy yksittäisenä
piikkinä). Tulostaa etupinnan z:n (cm) ja muutokset sekä suurimman taitteen paikan."""
import json, math, struct, sys

def positions(path, name):
    b = open(path, 'rb').read()
    l = struct.unpack('<I', b[12:16])[0]
    j = json.loads(b[20:20 + l])
    off = 20 + l
    bl = struct.unpack('<I', b[off:off + 4])[0]
    bin_ = b[off + 8: off + 8 + bl]
    for n in j['nodes']:
        if n.get('name') == name and 'mesh' in n:
            pts = []
            for p in j['meshes'][n['mesh']]['primitives']:
                a = j['accessors'][p['attributes']['POSITION']]
                v = j['bufferViews'][a['bufferView']]
                o = v.get('byteOffset', 0) + a.get('byteOffset', 0)
                st = v.get('byteStride', 12)
                for i in range(a['count']):
                    pts.append(struct.unpack_from('<fff', bin_, o + i * st))
            return pts
    return []

def bones(path, name='Body'):
    """Luiden lepopaikat verkon avaruudessa (skinin inverseBindMatrices)."""
    b = open(path, 'rb').read()
    l = struct.unpack('<I', b[12:16])[0]
    j = json.loads(b[20:20 + l])
    off = 20 + l
    bl = struct.unpack('<I', b[off:off + 4])[0]
    bin_ = b[off + 8: off + 8 + bl]
    node = next(n for n in j['nodes'] if n.get('name') == name and 'skin' in n)
    sk = j['skins'][node['skin']]
    a = j['accessors'][sk['inverseBindMatrices']]
    v = j['bufferViews'][a['bufferView']]
    o = v.get('byteOffset', 0) + a.get('byteOffset', 0)
    out = {}
    for k, ji in enumerate(sk['joints']):
        m = struct.unpack_from('<16f', bin_, o + k * 64)
        t = (m[12], m[13], m[14])
        out[j['nodes'][ji]['name']] = tuple(-(m[c * 4 + 0] * t[0] + m[c * 4 + 1] * t[1] + m[c * 4 + 2] * t[2]) for c in range(3))
    return out


def triangles(path, name='Body'):
    """Verkon kolmiot pistekolmikkoina."""
    b = open(path, 'rb').read()
    l = struct.unpack('<I', b[12:16])[0]
    j = json.loads(b[20:20 + l])
    bin_ = b[28 + l:]
    out = []
    for n in j['nodes']:
        if n.get('name') != name or 'mesh' not in n:
            continue
        for p in j['meshes'][n['mesh']]['primitives']:
            def read(acc, fmt, size):
                a = j['accessors'][acc]
                v = j['bufferViews'][a['bufferView']]
                o = v.get('byteOffset', 0) + a.get('byteOffset', 0)
                st = v.get('byteStride', size)
                return [struct.unpack_from(fmt, bin_, o + i * st) for i in range(a['count'])]
            pos = read(p['attributes']['POSITION'], '<fff', 12)
            fmt, size = {5121: ('<B', 1), 5123: ('<H', 2), 5125: ('<I', 4)}[j['accessors'][p['indices']]['componentType']]
            ix = [i[0] for i in read(p['indices'], fmt, size)]
            out += [(pos[ix[k]], pos[ix[k + 1]], pos[ix[k + 2]]) for k in range(0, len(ix), 3)]
    return out


def fold(path, plane, a0, a1, step):
    """Etupinnan leikkauskäyrä ja sen suunnan muutokset (--taite)."""
    tris = triangles(path)
    h = max(q[1] for t in tris for q in t)
    ax, val = (0, float(plane[2:])) if plane.startswith('x=') else (1, float(plane[2:]) * h)
    u, k = (1, h) if ax == 0 else (0, 1.0)  # käyrän muuttuja: korkeus (h) tai x (m)
    segs = []
    for t in tris:
        cut = []
        for p, q in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0])):
            if (p[ax] - val) * (q[ax] - val) < 0:
                s = (val - p[ax]) / (q[ax] - p[ax])
                cut.append((p[u] + (q[u] - p[u]) * s, p[2] + (q[2] - p[2]) * s))
        if len(cut) == 2:
            segs.append(cut)
    grid = [a0 + i * step for i in range(int(round((a1 - a0) / step)) + 1)]
    z = []
    for g in grid:
        hit = [a[1] + (b[1] - a[1]) * (g * k - a[0]) / (b[0] - a[0]) for a, b in segs if a[0] != b[0] and (a[0] - g * k) * (b[0] - g * k) <= 0]
        z.append(max(hit) if hit else float('nan'))
    sl = [math.degrees(math.atan2(z[i + 1] - z[i], step * k)) for i in range(len(z) - 1)]
    tn = [sl[i + 1] - sl[i] for i in range(len(sl) - 1)]
    print('%s taso %s (pituus %.3f m)' % (path.split('/')[-1], plane, h))
    print('  %-6s' % ('h' if ax == 0 else 'x m') + ''.join('%7.3f' % g for g in grid))
    print('  %-6s' % 'z cm' + ''.join('%7.1f' % (q * 100) for q in z))
    print('  %-13s' % 'taite' + ''.join('%7.0f' % q for q in tn))
    ok = [i for i in range(len(tn)) if not math.isnan(tn[i])]
    if ok:
        i = max(ok, key=lambda n: abs(tn[n]))
        print('  suurin taite %.0f astetta kohdassa %.3f' % (tn[i], grid[i + 1]))


def band(pts, y0, y1, xmax=0.3):
    return [p for p in pts if y0 <= p[1] <= y1 and abs(p[0]) <= xmax]

if len(sys.argv) > 1 and sys.argv[1] == '--taite':
    for path in sys.argv[6:]:
        fold(path, sys.argv[2], *(float(q) for q in sys.argv[3:6]))
    sys.exit()

for path in sys.argv[1:]:
    body = positions(path, 'Body')
    tube = positions(path, 'Shirt_tube')
    brief = positions(path, 'Pants_brief')
    ys = [p[1] for p in body]
    h = max(ys)
    # Rintojen kärki: etummainen piste rintakehän korkeudella (0,70..0,85 h), |x| 0,03..0,2.
    ch = [p for p in body if 0.7 * h < p[1] < 0.85 * h and 0.03 < abs(p[0]) < 0.2]
    apex = max(ch, key=lambda p: p[2])
    # Vyötärö: kapein vartalon leveys 0,55..0,68 h (vain vartalo |x| < 0,25; käsivarret ovat T-asennossa ylhäällä).
    def width(y):
        s = band(body, y - 0.006, y + 0.006, 0.25)
        return (max(p[0] for p in s) - min(p[0] for p in s)) if s else 0
    def depth(y):
        s = band(body, y - 0.006, y + 0.006, 0.25)
        return (max(p[2] for p in s) - min(p[2] for p in s)) if s else 0
    yw = min((0.55 * h + k * 0.005 for k in range(int(0.13 * h / 0.005))), key=width)
    yh = max((0.45 * h + k * 0.005 for k in range(int(0.12 * h / 0.005))), key=width)
    # Rintojen sivureuna: suurin |x| rintojen korkeudella ennen kainaloa (etupuoli z > apex.z - 0.08).
    side = [p for p in body if abs(p[1] - apex[1]) < 0.05 and p[2] > apex[2] - 0.09 and abs(p[0]) < 0.25]
    breast_x = max(abs(p[0]) for p in side)
    low = min(p[1] for p in body if abs(p[0] - apex[0]) < 0.03 and p[2] > apex[2] - 0.04 and 0.6 * h < p[1] < apex[1])
    back = min(p[2] for p in band(body, yh - 0.08, yh + 0.02, 0.2))
    print(path.split('/')[-1])
    print('  pituus %.3f  rinnan kärki y %.3f x %.3f z(eteen) %.3f  rinnan alareuna y %.3f  rinnan sivu |x| %.3f' % (h, apex[1], abs(apex[0]), apex[2], low, breast_x))
    print('  vyötärö y %.3f leveys %.3f syvyys %.3f   lantio y %.3f leveys %.3f   pakarat z %.3f' % (yw, width(yw), depth(yw), yh, width(yh), back))
    # Selkäranka: luun etäisyys selän pinnasta keskiviivalla (|x| < 0,05) ja vartalon syvyys ja leveys luun korkeudella.
    # Selkä ei saa kuroutua rangan päälle (f_bust: spine_02 3,4 cm, syvyys 17,6 cm).
    bn = bones(path)
    for nm in ('spine_01', 'spine_02', 'spine_03'):
        bx, by, bz = bn[nm]
        sl = [p for p in body if abs(p[1] - by) < 0.02 and abs(p[0]) < 0.05]
        side_ = band(body, by - 0.006, by + 0.006, 0.25)
        print('  %s y %.3f: luusta selkään %.1f cm, syvyys %.1f cm, leveys %.1f cm' % (
            nm, by, (bz - min(p[2] for p in sl)) * 100, (max(p[2] for p in sl) - min(p[2] for p in sl)) * 100,
            (max(p[0] for p in side_) - min(p[0] for p in side_)) * 100))
    if tube:
        print('  tuubitoppi y %.3f..%.3f |x|<=%.3f z %.3f..%.3f' % (min(p[1] for p in tube), max(p[1] for p in tube), max(abs(p[0]) for p in tube), min(p[2] for p in tube), max(p[2] for p in tube)))
    if brief:
        print('  alaosa y %.3f..%.3f' % (min(p[1] for p in brief), max(p[1] for p in brief)))
