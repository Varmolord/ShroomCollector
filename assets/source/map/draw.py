"""Náhled mapy do jednoho obrázku: python3 draw.py cíl.png"""
import sys,numpy as np; sys.path.insert(0,__file__.rsplit('/',1)[0]); import gen as g
from PIL import Image,ImageDraw
COL=dict(Forest=(92,158,62),Frost=(232,240,244),Canyon=(224,170,104),Beach=(240,220,162),Grove=(82,168,140),Swamp=(122,128,66),Blossom=(244,192,210),Kingdom=(168,196,92),Volcano=(98,86,88),Starfall=(136,116,196))
W=g.world(); T=520; I=Image.new('RGB',(T*4,T*3),(30,40,50))
for r in W:
  h=r['h']; gz,gx=np.gradient(h,g.RES); sh=np.clip(1+(-gx-gz)*.45,.45,1.35); c=np.array(COL[r['n']])[None,None]*sh[...,None]; c=np.where(r['water'][...,None],(70,150,185),c); im=Image.fromarray(np.clip(c,0,255).astype('uint8')); s=(T-12)/im.width; im=im.resize((T-12,T-12)); d=ImageDraw.Draw(im); to=lambda p:((p[0]+r['H'])/g.RES*s,(p[1]+r['H'])/g.RES*s)
  for P in r['roads']: d.line([to(p) for p in P],fill=(150,96,52),width=4)
  for o,(x,z,_,_) in r['ports'].items(): a,b=to((x,z)); d.ellipse([a-7,b-7,a+7,b+7],fill=(255,60,40),outline=(255,255,255)); d.text((a+9,b-6),o,fill=(0,0,0))
  d.text((8,8),f"{r['n']} {((~r['sea'])&(r['e']>120)).sum()*g.RES**2/1e6:.2f}M  h {h.min():.0f}..{h.max():.0f}",fill=(0,0,0)); cx,cz,_=g.CELLS[r['n']]; I.paste(im,((cx+1)*T+6,(cz+1)*T+6))
I.save(sys.argv[1])
