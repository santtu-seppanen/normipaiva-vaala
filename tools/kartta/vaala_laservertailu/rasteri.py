# Koko Vaalan kartan (YKSI_RECT) laserrasteri 1 m pelin koordinaateissa: maa (luokka 2, min), pinta (max, ei kohinaa),
import os, sys
# rakennuspisteiden maksimi (luokka 6, jos aineistossa) ja pisteiden luokkajakauma.
import laspy, numpy as np, math, glob, sys
from pyproj import Transformer
from scipy import ndimage
S=sys.argv[1].rstrip('/') + '/'
os.makedirs(S + 'lv', exist_ok=True)
LAT0,LON0,M=64.5054523,26.6672225,111320.0
X0,Z0,X1,Z1=6600.0,-6800.0,9100.0,-4500.0
W=int(X1-X0); H=int(Z1-Z0)
tr=Transformer.from_crs(3067,4326,always_xy=True)
top=np.full((H,W),-1e9,np.float32); gr=np.full((H,W),1e9,np.float32); bld=np.full((H,W),-1e9,np.float32)
n1=np.zeros((H,W),np.int16); nm=np.zeros((H,W),np.int16)
cls={}
for f in sorted(glob.glob(S+'laser/R43*.laz')):
    las=laspy.read(f)
    c=np.asarray(las.classification); nr=np.asarray(las.number_of_returns)
    for k,v in zip(*np.unique(c,return_counts=True)): cls[int(k)]=cls.get(int(k),0)+int(v)
    lon,lat=tr.transform(np.asarray(las.x),np.asarray(las.y))
    x=(lon-LON0)*math.cos(math.radians(LAT0))*M; z=-(lat-LAT0)*M; h=np.asarray(las.z).astype(np.float32)
    m=(x>=X0)&(x<X1)&(z>=Z0)&(z<Z1)
    ix=(x[m]-X0).astype(int); iz=(z[m]-Z0).astype(int); hm=h[m]; cm=c[m]; rm=nr[m]
    g=cm==2; np.minimum.at(gr,(iz[g],ix[g]),hm[g])
    ng=(cm!=2)&(cm!=7)&(cm!=18); np.maximum.at(top,(iz[ng],ix[ng]),hm[ng])
    b=ng&(rm==1); np.maximum.at(bld,(iz[b],ix[b]),hm[b]); np.add.at(n1,(iz[b],ix[b]),1)
    v=ng&(rm>1); np.add.at(nm,(iz[v],ix[v]),1)
    print(f.split('/')[-1], m.sum(), flush=True)
top[top<-1e8]=np.nan; bld[bld<-1e8]=np.nan; gr[gr>1e8]=np.nan
mask=np.isnan(gr); idx=ndimage.distance_transform_edt(mask,return_distances=False,return_indices=True); gf=gr[tuple(idx)]
np.save(S+'lv/top.npy',top); np.save(S+'lv/gr.npy',gf); np.save(S+'lv/top1.npy',bld); np.save(S+'lv/n1.npy',n1); np.save(S+'lv/nm.npy',nm)
print('luokat',cls)
# Kattomaski: yksikaikuinen pinta yli 2,5 m maasta, ei monikaikuista kasvillisuutta (tarkistus.py, karttasiirron haku).
top1=np.load(S+'lv/top1.npy'); nm=np.load(S+'lv/nm.npy')
roof=ndimage.binary_closing(np.nan_to_num(top1-gf)>2.5,iterations=2)&(ndimage.uniform_filter(nm.astype(float),5)<0.3)
np.save(S+'lv/roofmask.npy',roof)
