"""Vypeče mapu z gen.py do Luau dat. Spuštění: python3 assets/source/map/bake.py (z kořene repozitáře)."""
import os,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import gen as g, numpy as np
from scipy.ndimage import gaussian_filter,map_coordinates,distance_transform_edt as edt
OUT='src/shared/Modules/'; STEP=20
CH=''.join(chr(c) for c in range(35,127) if chr(c) not in '[]\\'); B=len(CH); LOW=-50; SC=.075
W=g.world(); lines=[]; info=[]; roads=[]; rivers=[]; ports=[]; lakes=[]
def cum(P): return np.r_[0,np.cumsum(np.hypot(*np.diff(P,axis=0).T))]
def res(P,s=15): c=cum(P); m=max(1,round(c[-1]/s)); t=np.linspace(0,c[-1],m+1); return np.c_[np.interp(t,c,P[:,0]),np.interp(t,c,P[:,1])]
for r in W:
  H=r['H']; n=2*H//STEP+1; at=np.arange(n)*STEP/g.RES-.5; gx,gz=np.meshgrid(at,at)
  q=np.clip(np.round((map_coordinates(gaussian_filter(r['h'],.6),[gz,gx],order=1,mode='nearest')-LOW)/SC),0,B*B-1).astype(int)
  lines+=[''.join(CH[v//B]+CH[v%B] for v in row) for row in q]
  # síť cest: ze společných úseků zůstane jen jeden
  R=[]
  for P in r['roads']:
    P=res(P,5)
    if not R: R.append(P); continue
    A=np.concatenate([res(p,3) for p in R]); far=np.array([np.hypot(*(A-p).T).min() for p in P])>16; i=0
    while i<len(P):
      if not far[i]: i+=1; continue
      j=i
      while j<len(P) and far[j]: j+=1
      if j-i>9:
        seg=P[max(0,i-2):min(len(P),j+2)].copy()
        for e,ok in((0,i>0),(-1,j<len(P))):
          if ok: t=A[np.hypot(*(A-seg[e]).T).argmin()]; seg=np.r_[[t],seg] if e==0 else np.r_[seg,[t]]
        R.append(seg)
      i=j
  o=np.array([r['cx'],r['cz']]); roads+=[p+o for p in R]; rivers+=[(w,p+o) for w,p in r['riv']]; lakes+=[(x+o[0],z+o[1],q) for x,z,q in r['lakes']]
  free=(~r['water'])&(r['e']>150); d=edt(np.pad(free&(r['h']>g.WL+3),1))[1:-1,1:-1]; a,b=np.unravel_index(d.argmax(),d.shape); hub=g.HUB[r['n']]
  info.append((r['n'],r['cx'],r['cz'],H,r['x'][a,b]+o[0],r['z'][a,b]+o[1],((~r['sea'])&(r['e']>120)).sum()*g.RES**2,hub[0]+o[0],hub[1]+o[1]))
  ports+=[(r['n'],t,x+o[0],z+o[1],nx,nz) for t,(x,z,nx,nz) in r['ports'].items()]
half=(len(lines)+1)//2
for k,part in enumerate((lines[:half],lines[half:]),1):
  t='-- Vygenerováno skriptem assets/source/map/bake.py. Výšky krajiny po 20 studech, kraj za krajem.\nreturn [[\n'+'\n'.join(part)+'\n]]\n'; assert len(t)<195000,len(t); open(f'{OUT}MapHeights{k}.luau','w').write(t)
lst=lambda P,s:', '.join(f'{x:.0f}, {z:.0f}' for x,z in res(P,s))
crater=g.CRATER[0]+W[8]['cx'],g.CRATER[1]+W[8]['cz']; assert W[8]['n']=='Volcano'
with open(OUT+'MapData.luau','w') as f:
  f.write('-- Vygenerováno skriptem assets/source/map/bake.py. Kraje, cesty, řeky a tunely mezi kraji.\nreturn {\n')
  f.write(f'\tStep = {STEP},\n\tLow = {LOW},\n\tScale = {SC},\n\tAlphabet = "{CH.replace(chr(34),chr(92)+chr(34))}",\n\tWaterLevel = {g.WL:.0f},\n')
  f.write('\t-- Každý kraj je čtverec kolem X, Z. Center = nejprostornější místo, Place = kam vede hlavní cesta.\n\tRegions = {\n'+''.join(f'\t\t{{ Id = "{n}", X = {x}, Z = {z}, Half = {h}, Center = {{ {a:.0f}, {b:.0f} }}, Area = {s:.0f}, Place = {{ {c:.0f}, {d:.0f} }} }},\n' for n,x,z,h,a,b,s,c,d in info)+'\t},\n')
  f.write('\t-- Tunely. Nx a Nz = kam otvor míří, tedy dovnitř kraje.\n\tPortals = {\n'+''.join(f'\t\t{{ From = "{a}", To = "{b}", X = {x:.0f}, Z = {z:.0f}, Nx = {u:.0f}, Nz = {v:.0f} }},\n' for a,b,x,z,u,v in ports)+'\t},\n')
  f.write('\tRoads = {\n'+''.join('\t\t{ '+lst(P,15)+' },\n' for P in roads)+'\t},\n\tRivers = {\n'+''.join(f'\t\t{{ Width = {w}, {lst(P,18)} }},\n' for w,P in rivers)+'\t},\n')
  f.write('\tLakes = { '+', '.join(f'{{ {x}, {z}, {q} }}' for x,z,q in lakes)+f' }},\n\tCrater = {{ {crater[0]}, {crater[1]} }},\n\tPlaces = {{ Castle = {{ {3200+60}, {-3200-260} }}, Quest = {{ 190, -60 }} }},\n}}\n')
print('cest',len(roads),'délka',int(sum(cum(P)[-1] for P in roads)),'řádků',len(lines))
