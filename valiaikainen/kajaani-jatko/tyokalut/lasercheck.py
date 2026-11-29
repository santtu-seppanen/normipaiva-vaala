import json, struct, numpy as np, sys
d=json.load(open('assets/kajaani/kartta.json'))
b=open('assets/kajaani/maasto.bin','rb').read()
nx,nz=struct.unpack_from('<II',b,4); x0,z0,cell=struct.unpack_from('<fff',b,12)
g=np.frombuffer(b,dtype='<f4',count=nx*nz,offset=24).reshape(nz,nx)
def h(x,z):
    fx=min(max((x-x0)/cell,0),nx-1.01); fz=min(max((z-z0)/cell,0),nz-1.01); i=int(fx); j=int(fz); u=fx-i; v=fz-j
    return (g[j,i]*(1-u)+g[j,i+1]*u)*(1-v)+(g[j+1,i]*(1-u)+g[j+1,i+1]*u)*v
known={37901713:'Seurahuone 4krs tasa',173780332:'Kajanus 4krs tasa',706391238:'Valjus 3krs tasa',233176822:'Wuori 3krs',37901712:'Kauppakatu26 2krs',
 232553552:'Anttila 2krs',670307938:'Kansanpirtti 2krs satula',121529266:'Kirjasto',516817389:'Kainuun museo',571430612:'Kaupungintalo',165054528:'Kirkko',643058456:'Raatihuone'}
B={b['id']:b for b in d['buildings']}
for k,nm in known.items():
    bb=B.get(k)
    if not bb: print(k,nm,'puuttuu'); continue
    gav=np.mean([h(*p) for p in bb['pts']])
    if 'ez' in bb:
        print(f"{nm:28s} räystäs {bb['ez']-gav:5.1f} m harja {bb['rz']-gav:5.1f} m  {bb['lroof']:5s} harja{bb['lridge']} pisteitä {bb['ln']}  ~{(bb['ez']-gav)/3.1:.1f} krs")
    else: print(nm,'ei laseria')
hs=[b['ez']-min(h(*p) for p in b['pts']) for b in d['buildings'] if 'ez' in b]
print('räystäskorkeus maasta: p10 %.1f p50 %.1f p90 %.1f max %.1f' % tuple(np.percentile(hs,[10,50,90,100])))
from collections import Counter
print(Counter((b['type'],b['lroof']) for b in d['buildings'] if 'ez' in b).most_common(14))
