# 1996 peruskartan rakennusmaski (tumma täyttö) pelin 1 m ruudukkoon (YKSI_RECT).
import os, sys
import numpy as np, math
from PIL import Image
from pyproj import Transformer
from scipy import ndimage
Image.MAX_IMAGE_PIXELS=None
S=sys.argv[1].rstrip('/') + '/'
LAT0,LON0,M=64.5054523,26.6672225,111320.0
X0,Z0,X1,Z1=6600.0,-6800.0,9100.0,-4500.0
for yr in ['1996']:
    im=Image.open(S+'kartta96/k%s.tif'%yr); sx,sy,_=im.tag_v2[33550]; E0,N0=im.tag_v2[33922][3],im.tag_v2[33922][4]
    a=np.asarray(im.convert('RGB')).astype(np.int16)
    R,G,Bc=a[...,0],a[...,1],a[...,2]
    dark=(R<120)&(G<120)&(Bc<120)&(abs(R-G)<30)&(abs(G-Bc)<30)
    dark=ndimage.binary_opening(dark,iterations=1)
    # julkiset rakennukset: punainen vinoviivoitus (keskiarvo n. 215,140,133), ei kiinteä punainen tie
    sm=np.stack([ndimage.uniform_filter(a[...,i].astype(float),3) for i in range(3)],-1)
    julk=(sm[...,0]>185)&(sm[...,1]>105)&(sm[...,1]<180)&(sm[...,2]>95)&(sm[...,2]<175)&(sm[...,0]-sm[...,1]>40)
    julk=ndimage.binary_opening(ndimage.binary_closing(julk,iterations=1),iterations=2)
    dark=dark|julk
    xs=np.arange(X0,X1)+0.5; zs=np.arange(Z0,Z1)+0.5
    gx,gz=np.meshgrid(xs,zs)
    lat=LAT0-gz/M; lon=LON0+gx/(math.cos(math.radians(LAT0))*M)
    e,n=Transformer.from_crs(4326,3067,always_xy=True).transform(lon,lat)
    px=((e-E0)/sx).astype(int); py=((N0-n)/sy).astype(int)
    ok=(px>=0)&(px<a.shape[1])&(py>=0)&(py<a.shape[0])
    out=np.zeros(gx.shape,bool); out[ok]=dark[py[ok],px[ok]]
    np.save(S+'lv/k%s.npy'%yr,out); print(yr,out.mean())
