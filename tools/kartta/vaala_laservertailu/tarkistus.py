# Vaalan kartan laservertailu (MML 2022) aikakausi huomioiden (1996 peruskartta, siirto +5,-8 m).
import os, sys
import json, math, numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
S=os.path.join(sys.argv[1], 'lv/')
R=os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))) + '/'
X0,Z0,X1,Z1=6600,-6800,9100,-4500
W,H=X1-X0,Z1-Z0
top1=np.load(S+'top1.npy'); gr=np.load(S+'gr.npy'); nm=np.load(S+'nm.npy'); n1=np.load(S+'n1.npy')
roof=np.load(S+'roofmask.npy')
k96=np.roll(np.roll(np.load(S+'k1996.npy'),-8,0),5,1)
k96d=ndimage.binary_dilation(k96,iterations=3)
hrel=np.nan_to_num(top1-gr,nan=0.0)
d=json.load(open(R+'assets/vaala/yksi/tie.json'))
# reitti: päätie, haarat, sivutiet
# Pelin ydinreitti (vaala.gd _route_build, core = true): päätie, Kiertotien kaltaiset _kadut, keskustan sivutiet,
# asema, lavan tie ja keskustan kohteet. Talot yli 150 m ytimestä karsitaan (_cull_buildings), paitsi suojatut.
def dens(pl,step=3.0):
    out=[]
    for a,b in zip(pl,pl[1:]):
        n_=max(1,int(math.dist(a,b)/step))
        for k_ in range(n_): out.append((a[0]+(b[0]-a[0])*k_/n_, a[1]+(b[1]-a[1])*k_/n_))
    out.append(tuple(pl[-1])); return out
rp=dens([(p[0],p[2]) for p in d['road']])
for s in d['side_roads']:
    if s.get('_kadut'): rp+=dens([tuple(q) for q in s['pts']])
ks=d.get('keskusta',{})
for sr in ks.get('side_roads',[]): rp+=dens([tuple(q) for q in sr[1]])
if ks.get('asema'): rp+=[tuple(q) for q in ks['asema']['pts']]
for key in ['zabuki','matkakeskus','kunnantalo','apteekki','kirkko']:
    if key in ks: rp.append(tuple(ks[key]['c']))
lv_=d.get('lava',{})
if lv_: rp+=dens([tuple(q) for q in lv_['road']]); rp.append((lv_['x'],lv_['z']))
rp=np.array(rp)
def rdist(c): return float(np.min(np.hypot(rp[:,0]-c[0],rp[:,1]-c[1])))
# omat mallit (eivät käytä bd.h:ta)
OWN={225699564:'osuuspankki',225699582:'liiketalo i',225699579:'Vaalantie 3',508411673:'terveyskeskus',534430539:'Alatalo',472392144:'koulu 2012 (pois)',692940281:'veturitalli',225699578:'Siitari',571067397:'urheilutalo'}
try:
    import re
    kt=open(R+'scripts/vaala_kiertotie.gd').read()
    for m_ in re.finditer(r'(-\d{6}): (\d+)',kt): OWN[int(m_.group(1))]='Kiertotie '+m_.group(2)
except Exception: pass
def mask_of(pts,shrink=0.0):
    im=Image.new('L',(W,H),0); dr=ImageDraw.Draw(im)
    dr.polygon([(p[0]-X0,p[1]-Z0) for p in pts],fill=1)
    m=np.asarray(im).astype(bool)
    if shrink>0 and m.sum()>40: m=ndimage.binary_erosion(m,iterations=int(round(shrink)))
    return m
foot_all=np.zeros((H,W),bool)
rows=[]
for b in d['buildings']:
    pts=b['pts']
    if len(pts)<3: continue
    c=(sum(p[0] for p in pts)/len(pts), sum(p[1] for p in pts)/len(pts))
    m=mask_of(pts); foot_all|=m
    mi=mask_of(pts,1.0)
    if mi.sum()<4: mi=m
    ring=ndimage.binary_dilation(m,iterations=2)&~ndimage.binary_dilation(m,iterations=1)
    g=gr[ring]; gmed=float(np.median(g)); slope=float(g.max()-g.min())
    hh=top1[mi]; hh=hh[~np.isnan(hh)]-gmed
    cov=float((hrel[mi]>2.0).mean())
    lroof=float(np.percentile(hh,90)) if hh.size>=3 else 0.0
    veg=float(nm[mi].sum()/max(1,(nm[mi]+n1[mi]).sum()))
    on96=float(k96d[m].mean())
    area=float(m.sum())
    rd=rdist(c)
    gh=float(b.get('h',0.0))
    rows.append(dict(id=b['id'],kind=b['kind'],type=b['type'],name=b.get('name',''),x=round(c[0],1),z=round(c[1],1),area=area,rd=round(rd),
        game_h=gh,laser_h=round(lroof,1),cov=round(cov,2),veg=round(veg,2),slope=round(slope,1),on96=round(on96,2),own=OWN.get(int(b['id']),'')))
# luokittelu
for r in rows:
    vis=r['rd']<=150
    r['nakyy']=vis
    cat=[]
    absent = r['cov']<0.25 and r['laser_h']<2.0
    if absent:
        cat.append('ei laserissa, 1996 kartalla (purettu myöhemmin: oikein)' if r['on96']>=0.3 else 'ei laserissa eikä 1996 kartalla')
    else:
        if r['on96']<0.1 and r['area']>=80: cat.append('ei 1996 kartalla (myöhempi talo?)')
        if r['game_h']>2.0 and not r['own'] and r['cov']>=0.4 and r['veg']<0.5:
            dh=r['game_h']-r['laser_h']
            if abs(dh)>1.5: cat.append('korkeus %+.1f m'%dh)
    if r['slope']>1.0 and not absent: cat.append('rinne %.1f m'%r['slope'])
    r['cat']='; '.join(cat)
# laserin talot ilman pelin pohjaa
cand=roof&~ndimage.binary_dilation(foot_all,iterations=2)&(hrel>2.5)&(hrel<25)
lab,n=ndimage.label(cand)
extra=[]
objs=ndimage.find_objects(lab)
for i,sl in enumerate(objs,1):
    mm=lab[sl]==i; a=int(mm.sum())
    if a<40: continue
    zz,xx=np.nonzero(mm); cx=X0+sl[1].start+xx.mean(); cz=Z0+sl[0].start+zz.mean()
    sub=(slice(sl[0].start,sl[0].stop),slice(sl[1].start,sl[1].stop))
    vg=float(nm[sub][mm].sum()/max(1,(nm[sub][mm]+n1[sub][mm]).sum()))
    if vg>0.35: continue  # puusto
    ext=max(sl[0].stop-sl[0].start, sl[1].stop-sl[1].start)
    fill=a/((sl[0].stop-sl[0].start)*(sl[1].stop-sl[1].start))
    if fill<0.45: continue  # hajanainen (puurivi, voimalinja)
    on96=float(k96d[sub][mm].mean())
    hmed=float(np.median(hrel[sub][mm]))
    extra.append(dict(x=round(cx,1),z=round(cz,1),area=a,h=round(hmed,1),on96=round(on96,2),rd=round(rdist((cx,cz))),veg=round(vg,2)))
json.dump(dict(rows=rows,extra=extra),open(S+'tulos.json','w'),ensure_ascii=False,indent=0)
vis=[r for r in rows if r['nakyy']]
print('talot datassa',len(rows),'näkyvät (<=150 m reitistä)',len(vis))
from collections import Counter
cc=Counter()
for r in vis:
    for c_ in (r['cat'].split('; ') if r['cat'] else ['ok']):
        cc[c_.split(' ')[0]+' '+c_.split(' ')[1] if c_.startswith(('korkeus','rinne')) and False else c_]+=1
for k_,v_ in sorted(cc.items(),key=lambda t:-t[1])[:30]: print(v_,k_)
ev=[e for e in extra if e['rd']<=150]
print('laserin talot ilman pelin pohjaa (<=150 m):',len(ev),' joista 1996 kartalla:',sum(1 for e in ev if e['on96']>=0.3))
# 1996 kartan talot ilman pelin pohjaa: purettu (ei laserissa) tai pelistä puuttuva (laserissa).
lab2,n2=ndimage.label(k96)
miss=[]
fd=ndimage.binary_dilation(foot_all,iterations=3)
for i,sl in enumerate(ndimage.find_objects(lab2),1):
    mm=lab2[sl]==i; a=int(mm.sum())
    if a<60: continue
    hgt,wid=sl[0].stop-sl[0].start, sl[1].stop-sl[1].start
    fill=a/(hgt*wid)
    er=ndimage.binary_erosion(mm,iterations=2).sum()
    if fill<0.4 or er<a*0.25: continue  # teksti, viivat
    if (fd[sl][mm]).mean()>0.3: continue
    zz,xx=np.nonzero(mm); cx=X0+sl[1].start+xx.mean(); cz=Z0+sl[0].start+zz.mean()
    lr=float((roof[sl][mm]).mean())
    miss.append(dict(x=round(cx,1),z=round(cz,1),area=a,laser=round(lr,2),rd=round(rdist((cx,cz)))))
mv=[m_ for m_ in miss if m_['rd']<=150]
print('1996 kartan talot ilman pelin pohjaa (<=150 m):',len(mv),' laserissa (yhä olemassa):',sum(1 for m_ in mv if m_['laser']>=0.3),' purettu:',sum(1 for m_ in mv if m_['laser']<0.3))
res=json.load(open(S+'tulos.json')); res['puuttuu96']=miss; json.dump(res,open(S+'tulos.json','w'),ensure_ascii=False,indent=0)
