import sys, json, math, importlib.util, numpy as np
spec=importlib.util.spec_from_file_location('kaj','tools/kartta/kajaani.py'); m=importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
d=json.load(open('assets/kajaani/kartta.json'))
S=sys.argv[1]
ids=None
bl=[b for b in d['buildings'] if 'pts' in b and 200<sum(p[0] for p in b['pts'])/len(b['pts'])<330 and 330<sum(p[1] for p in b['pts'])/len(b['pts'])<420]
# monkeypatch: capture per-building internals by re-running with debug
import types
src=open('tools/kartta/kajaani.py').read()
start=src.index('def laser_heights'); end=src.index('\n\n\n', start)
code=src[start:end]
code=code.replace('        stats[roof] += 1','        print(b["id"], b["type"], "n", len(z), "rise %.2f cv %.2f cu %.2f" % (rise, cv, cu), "fits", [(round(a_,2), round(b_,2)) for a_,b_ in fits], "hx %.1f hy %.1f" % (o["hx"], o["hy"]), roof)\n        stats[roof] += 1')
ns=dict(m.__dict__)
exec(code, ns)
for b in bl:
    for k in ('ez','rz','lroof','lridge','ln'): b.pop(k,None)
ns['laser_heights'](S+'/dl_laser', bl, (-1280.0,-1556.0,840.0,660.0), lambda x,z: 140.0)
