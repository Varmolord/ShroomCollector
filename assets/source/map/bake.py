"""Vypeče mapu z gen.py do Luau dat. Spuštění: python3 assets/source/map/bake.py (z kořene repozitáře)."""
import os,sys,pickle
sys.path.insert(0,os.path.dirname(__file__)); import gen as g, numpy as np
from scipy.ndimage import gaussian_filter,map_coordinates
OX,OZ,OY=160,-150,-2                                   # posun: vesnice do nuly
OUT='src/shared/Modules/'; STEP=16; n=2*g.HALF//STEP+1; at=np.arange(n)*STEP/g.RES-.5
gx,gz=np.meshgrid(at,at); sample=lambda f,o=1:map_coordinates(f,[gz,gx],order=o,mode='nearest')
H=sample(gaussian_filter(g.h,.6))+OY
CH=''.join(chr(c) for c in range(35,127) if chr(c) not in '[]\\'); B=len(CH); LOW=-50; SC=.06
q=np.clip(np.round((H-LOW)/SC),0,B*B-1).astype(int); rows=[''.join(CH[v//B]+CH[v%B] for v in r) for r in q]
half=(n+1)//2
for k,part in enumerate((rows[:half],rows[half:]),1):
  open(f'{OUT}MapHeights{k}.luau','w').write('-- Vygenerováno skriptem assets/source/map/bake.py. Výšky krajiny po 16 studech.\nreturn [[\n'+'\n'.join(part)+'\n]]\n')
# zóny: okraje se vyhladí, aby bariéry nebyly zubaté
W=np.stack([sample(gaussian_filter((g.zone==i).astype(float),5)) for i in range(len(g.NAMES))]); Z=W.argmax(0)
def rle(r):
  o='';i=0
  while i<len(r):
    j=i
    while j<len(r) and r[j]==r[i]: j+=1
    o+='ABCDEFGHIJ'[r[i]]+str(j-i); i=j
  return o
# síť cest: ze společných úseků zůstane jen jeden
def cum(P): return np.r_[0,np.cumsum(np.hypot(*np.diff(P,axis=0).T))]
def res(P,s=15): c=cum(P); m=max(1,round(c[-1]/s)); t=np.linspace(0,c[-1],m+1); return np.c_[np.interp(t,c,P[:,0]),np.interp(t,c,P[:,1])]
ROADS=[]
for a,b,P in g.ROADS:
  P=res(P,5)
  if not ROADS: ROADS.append(P); continue
  A=np.concatenate([res(q,3) for q in ROADS]); d=np.array([np.hypot(*(A-p).T).min() for p in P]); far=d>16; i=0
  while i<len(P):
    if not far[i]: i+=1; continue
    j=i
    while j<len(P) and far[j]: j+=1
    if j-i>9:
      seg=P[max(0,i-2):min(len(P),j+2)].copy()
      for e,ok in((0,i>0),(-1,j<len(P))):
        if ok: t=A[np.hypot(*(A-seg[e]).T).argmin()]; seg=np.r_[[t],seg] if e==0 else np.r_[seg,[t]]
      ROADS.append(seg)
    i=j
lst=lambda P,s:'{ '+', '.join(f'{x+OX:.0f}, {z+OZ:.0f}' for x,z in res(P,s))+' }'
poi={k:(x+OX,z+OZ) for k,(x,z) in g.POI.items()}
with open(OUT+'MapData.luau','w') as f:
  f.write('-- Vygenerováno skriptem assets/source/map/bake.py. Tvar kontinentu: zóny, cesty, řeky a důležitá místa.\nreturn {\n')
  f.write(f'\tStep = {STEP},\n\tCount = {n},\n\tMinX = {-g.HALF+OX},\n\tMinZ = {-g.HALF+OZ},\n\tLow = {LOW},\n\tScale = {SC},\n\tAlphabet = "{CH.replace(chr(34),chr(92)+chr(34))}",\n\tWaterLevel = {g.WL+OY:.0f},\n')
  f.write('\tZoneNames = { '+', '.join(f'"{m}"' for m in g.NAMES)+' },\n\t-- Řádek mřížky: písmeno zóny a kolikrát za sebou.\n\tZones = {\n'+''.join(f'\t\t"{rle(r)}",\n' for r in Z)+'\t},\n')
  f.write('\tRoads = {\n'+''.join('\t\t'+lst(P,15)+',\n' for P in ROADS)+'\t},\n\tRivers = {\n'+''.join('\t\t'+lst(P,18)+',\n' for P in g.RIV)+'\t},\n')
  from scipy.ndimage import distance_transform_edt as edt
  cen=[]
  for i,m in enumerate(g.NAMES):
    d=edt(np.pad((g.zone==i)&(g.h>g.WL+2),1))[1:-1,1:-1]; a,b=np.unravel_index(d.argmax(),d.shape); cen.append((m,g.X[a,b]+OX,g.Z[a,b]+OZ,((g.zone==i)&~g.sea).sum()*g.RES**2))
  f.write('\t-- Nejprostornější místo zóny a její plocha.\n\tCenters = {\n'+''.join(f'\t\t{m} = {{ {x:.0f}, {z:.0f}, {a:.0f} }},\n' for m,x,z,a in cen)+'\t},\n\tLakes = { '+', '.join(f'{{ {x+OX}, {z+OZ}, {q} }}' for x,z,q in g.LAKES)+' },\n')
  f.write(f'\tCrater = {{ {1700+OX}, {-1290+OZ} }},\n\tPlaces = {{\n'+''.join(f'\t\t{k} = {{ {x:.0f}, {z:.0f} }},\n' for k,(x,z) in poi.items())+'\t},\n\tCaves = {\n'+''.join(f'\t\t{{ {x+OX:.0f}, {z+OZ:.0f}, "{m}" }},\n' for x,z,m in g.CAVES)+'\t},\n}\n')
print('cest',len(ROADS),[int(cum(P)[-1]) for P in ROADS],'výšky',H.min().round(1),H.max().round(1))
pickle.dump(dict(h=g.h,zone=g.zone,W=g.W,sea=g.sea,water=g.h<g.WL,land=g.land,ROADS=g.ROADS,RIV=g.RIV,CAVES=g.CAVES,POI=g.POI,LAKES=g.LAKES,NAMES=g.NAMES,xd=g.xd,rd=g.rd,slope=g.slope,isl=g.isl),open('/home/claude/viz/map/map.pkl','wb'))
