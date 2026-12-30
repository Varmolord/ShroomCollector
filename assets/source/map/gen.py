"""Nová mapa ShroomCollectoru: kontinent. Vše v studech, sever je -Z."""
import numpy as np, heapq, sys, pickle
from scipy.ndimage import gaussian_filter, distance_transform_edt, zoom, map_coordinates, label
SEED=11; HALF=2500; RES=8; N=2*HALF//RES
ax=(np.arange(N)+.5)*RES-HALF; X,Z=np.meshgrid(ax,ax)  # [řádek=z, sloupec=x]
def perlin(x,z,size,seed):
  rng=np.random.default_rng(seed); g=rng.uniform(0,2*np.pi,(256,256)); x=x/size+97.3; z=z/size+41.7
  xi=np.floor(x).astype(int); zi=np.floor(z).astype(int); fx=x-xi; fz=z-zi; u=fx**3*(fx*(fx*6-15)+10); v=fz**3*(fz*(fz*6-15)+10)
  def d(i,j): a=g[(zi+j)%256,(xi+i)%256]; return np.cos(a)*(fx-i)+np.sin(a)*(fz-j)
  return ((d(0,0)*(1-u)+d(1,0)*u)*(1-v)+(d(0,1)*(1-u)+d(1,1)*u)*v)*1.5
def fbm(x,z,size,seed,oct=4,gain=.5): return sum(perlin(x,z,size/2**i,seed+i*13)*gain**i for i in range(oct))
def ridge(x,z,size,seed,oct=4): 
  o=0;w=1
  for i in range(oct): n=1-np.abs(perlin(x,z,size/2**i,seed+i*7))*1.6; n=np.clip(n,0,1)**2; o=o+n*w*.5**i; w=np.clip(n*1.4,0,1)
  return o/1.6
S=lambda t:(lambda t:t*t*(3-2*t))(np.clip(t,0,1))
# ---- zóny: semínka nepravidelně, tvar dělá pokroucený prostor
ZONES={
 'Forest':((-160,120,60),(-520,420,40),(260,330,20),(60,-330,10),(-560,-120,0)),
 'Frost':((-350,-1330,80),(300,-1480,60),(-900,-1600,40),(850,-1820,10),(-50,-1950,30)),
 'Canyon':((-1480,-330,60),(-1750,150,30),(-1330,280,-40)),
 'Starfall':((-1750,-1150,60),(-1480,-1700,-30),(-2050,-800,-20)),
 'Kingdom':((1130,-760,70),(760,-1080,-10),(1480,-420,20)),
 'Grove':((880,60,30),(560,-420,-30),(1180,420,0)),
 'Volcano':((1720,-1330,60),(1950,-1000,0),(1450,-1640,-10)),
 'Swamp':((1180,1080,60),(1650,760,20),(760,820,-40)),
 'Blossom':((-1180,1000,60),(-1560,760,10),(-760,1050,0)),
 'Beach':((-250,1560,40),(400,1480,40),(980,1750,10),(-800,1700,10)),
}
NAMES=list(ZONES)
wx=X+fbm(X,Z,620,3)*230+fbm(X,Z,170,31,3)*55; wz=Z+fbm(X,Z,620,5)*230+fbm(X,Z,170,37,3)*55
D=np.stack([np.min([np.hypot(wx-a,wz-b)-w for a,b,w in ZONES[n]],axis=0) for n in NAMES])
# ---- pevnina: sever uzavírají hory, jih a východ moře
ang=np.arctan2(Z,X); r=np.hypot(X/1.03,(Z+60)/.99)
shore=2130+fbm(X,Z,760,71,5)*330+130*np.cos(ang*3+.7)-150*np.exp(-((ang-1.35)/.28)**2)+330*np.exp(-((ang+.66)/.3)**2)
land=(shore-r)                                   # kladné = studů od pobřeží (zhruba)
# velikosti zón se vyrovnají: les a zima o něco větší, ostatní podobné
goal=np.array([{'Forest':1.25,'Frost':1.15}.get(n,1) for n in NAMES]); goal/=goal.sum(); wgt=np.zeros(len(NAMES)); inside=land>0
for _ in range(120):
  zone=(D-wgt[:,None,None]).argmin(0); a=np.array([((zone==i)&inside).sum() for i in range(len(NAMES))])/inside.sum(); wgt+=np.clip((goal-a)/goal,-1,1)*22
isl=np.zeros((N,N),bool)
land=np.minimum(land,2390+fbm(X,Z,300,77,3)*70-np.maximum(abs(X),abs(Z)))   # svět nesmí končit uprostřed pevniny
for ix,iz,ir in ((760,2210,175),(1190,2330,110),(-1020,2240,120),(2270,1430,110),(-2280,1090,95)):  # ostrovy
  q=(ir-np.hypot(X-ix,Z-iz))+fbm(X,Z,140,int(ir),3)*45; isl|=(q>0)&(land<0); land=np.maximum(land,q)
sea=land<0
# ---- výšky
f=lambda *a,**k:fbm(X,Z,*a,**k); H={}
H['Forest']=20+f(360,101,4)*30+f(90,102,3)*6
H['Frost']=44+ridge(X,Z,560,111,5)**1.25*235*S((f(900,112,2)+.62)*1.2)+f(80,113,3)*8
m=f(330,121,3); H['Canyon']=22+S((m-.02)/.07)*34+S((m-.2)/.05)*30+S((m-.36)/.05)*26+f(70,122,3)*5
ter=f(420,131,3)*70+42; H['Grove']=(np.floor(ter/11)+S((ter/11-np.floor(ter/11)-.62)/.38))*11+f(60,132,2)*2
H['Kingdom']=30+f(520,141,3)*20+f(120,142,2)*3
H['Swamp']=1.5+f(150,151,3)*9-S((f(110,152,2)-.12)/.2)*7
H['Blossom']=30+np.abs(f(300,161,3))*62+f(90,162,2)*5
H['Beach']=7+f(190,171,3)*8
vd=np.hypot(X-1700,Z+1290); H['Volcano']=26+S(1-(vd-90)/560)**1.7*215-S(1-(vd-40)/75)*95+ridge(X,Z,260,181,3)*34*S((vd-150)/200)
cr=np.zeros_like(X); rng=np.random.default_rng(5)
for _ in range(26):
  a,b=rng.uniform(-2250,-1200),rng.uniform(-1950,-650); q=rng.uniform(45,140); d=np.hypot(X-a,Z-b)/q; cr+=np.where(d<1.5,(S(1-abs(d-1)/.45)*.32-S(1-d/.85)*.38)*q*.55,0)
H['Starfall']=96+f(520,191,3)*42+cr
W=np.stack([gaussian_filter((zone==i).astype(float),7 if n not in('Frost','Volcano') else 9) for i,n in enumerate(NAMES)]); W/=W.sum(0)
h=sum(W[i]*H[n] for i,n in enumerate(NAMES))
# okrajové hory na severu a západě, útesy jinde
rim=S((r-1620)/420)*S((-Z+X*-.35-600)/700); h+=rim*(ridge(X,Z,420,201,4)*150)*np.where(zone==NAMES.index('Volcano'),.15,1)
coast=np.clip(land,0,None); beachy=gaussian_filter(((zone==NAMES.index('Beach'))|isl).astype(float),10); soft=60+260*beachy
h=np.where(sea,-6-np.clip(-land,0,220)*.16, h*S(coast/soft)+2.5*(1-S(coast/soft)))
h=np.where(isl,np.clip(2+coast*.17+f(80,211,3)*8,1.5,60),h); WL=-2.
# ---- krajina kolem důležitých míst se srovná
SPOT={'Village':(-160,150,118,2),'Castle':(1160,-800,150,62),'Harbor':(120,1690,60,3)}
def flat(x,z,q,y,e=70):
  global h; k=S(1-(np.hypot(X-x,Z-z)-q)/e); h=h*(1-k)+y*k
for x,z,q,y in SPOT.values(): flat(x,z,q,y,110)
# ---- A*
def astar(a,b,cost,st=2):
  c=cost[::st,::st]; n=c.shape[0]; T=lambda p:(int((p[1]+HALF)/RES/st),int((p[0]+HALF)/RES/st)); s,e=T(a),T(b); g={s:0}; pr={}; q=[(0,s)]
  while q:
    _,u=heapq.heappop(q)
    if u==e: break
    for di in(-1,0,1):
      for dj in(-1,0,1):
        if di or dj:
          v=(u[0]+di,u[1]+dj)
          if 0<=v[0]<n and 0<=v[1]<n:
            w=g[u]+np.hypot(di,dj)*cost_step(c,u,v)
            if w<g.get(v,1e18): g[v]=w; pr[v]=u; heapq.heappush(q,(w+np.hypot(v[0]-e[0],v[1]-e[1])*MIN,v))
  P=[e]
  while P[-1]!=s: P.append(pr[P[-1]])
  P=np.array(P[::-1])*st*RES+RES*st/2-HALF; P=P[:,::-1].astype(float)
  for _ in range(5): P[1:-1]=(P[:-2]+2*P[1:-1]+P[2:])/4
  return P
# řeky: z hor dolů k moři
rough=perlin(X,Z,260,301)*.5+perlin(X,Z,110,302)*.35; wind=np.clip(perlin(X,Z,190,311)*1.5+perlin(X,Z,95,312)*.8+.6,0,None)
MIN=.2
def river(a,b): 
  global cost_step
  c=np.clip(h,-5,None)/34+.35+wind*4.2+60*np.exp(-(np.hypot(X+160,Z-150)/92)**8)+60*np.exp(-(np.hypot(X-1160,Z+800)/240)**4)
  cost_step=lambda c,u,v:max(.2,c[v]+max(0,(c[v]-c[u]))*22); return astar(a,b,c)
join=lambda *p:np.concatenate([p[0]]+[q[1:] for q in p[1:]])
def smooth(P,n=6):
  P=P.copy()
  for _ in range(n): P[1:-1]=(P[:-2]+2*P[1:-1]+P[2:])/4
  return P
RIV=[smooth(join(river((-160,-1180),(-262,40)),river((-262,40),(-258,270)),river((-258,270),(-330,560))))]; RIV.append(river(tuple(RIV[0][-1]),(-520,2130))); RIV.append(river((640,-1330),(520,-160))); RIV.append(river(tuple(RIV[2][-1]),(700,2010))); RIV.append(river((-1290,-560),(-2330,330))); RIV.append(river((1500,250),(2330,640)))
LAKES=[(-560,640,120),(470,-120,90),(-330,-1000,85),(1010,620,95),(-1150,560,70)]
def polydist(P):
  m=np.ones((N,N),bool); q=np.concatenate([np.linspace(P[i],P[i+1],6) for i in range(len(P)-1)]); m[np.clip(((q[:,1]+HALF)/RES).astype(int),0,N-1),np.clip(((q[:,0]+HALF)/RES).astype(int),0,N-1)]=False; return distance_transform_edt(m)*RES
rd=np.min([polydist(P) for P in RIV],axis=0); rw=(13+perlin(X,Z,120,303)*3)*np.min([np.clip(np.hypot(X-RIV[i][0][0],Z-RIV[i][0][1])/420,.18,1) for i in(0,2,4,5)],axis=0)
for x,z,q in LAKES: rd=np.minimum(rd,np.clip(np.hypot(X-x,(Z-z)*1.15)-q-perlin(X,Z,90,307)*28,0,None)+0)
valley=S(1-(rd-rw)/150)*.8; h=np.where(sea,h,h*(1-valley)+np.minimum(h,14)*valley); h=np.where(sea,h,h*(1-S(1-(rd-rw+8)/26))+(-9)*S(1-(rd-rw+8)/26))
water=(h<WL)
# ---- cesty
gz,gx=np.gradient(gaussian_filter(h,1.2),RES); slope=np.hypot(gx,gz)
base=1+slope*6+np.where(sea,60,np.where(water,2.2,0))+rough*1.1+np.clip(h-120,0,None)*.03; MIN=.4
cost_step=lambda c,u,v:max(.4,c[v])
POI={'Village':(-160,150),'Frost':(-280,-1080),'Canyon':(-1210,-230),'Starfall':(-1640,-960),'Kingdom':(1010,-560),'Grove':(700,60),'Volcano':(1420,-960),'Swamp':(1000,930),'Blossom':(-960,930),'Beach':(60,1420),'Castle':(1160,-690),'Harbor':(120,1690),'Quest':(30,90)}
LINK=[('Village','Blossom'),('Village','Frost'),('Village','Canyon'),('Village','Grove'),('Village','Beach'),('Canyon','Blossom'),('Grove','Kingdom'),('Kingdom','Castle'),('Kingdom','Volcano'),('Grove','Swamp'),('Blossom','Beach'),('Canyon','Starfall'),('Frost','Starfall'),('Beach','Harbor'),('Swamp','Beach'),('Village','Quest'),('Frost','Kingdom'),('Kingdom','Swamp')]
ROADS=[]; road=np.zeros((N,N),bool)
for a,b in LINK:
  c=np.where(road,base*.55,base); P=astar(POI[a],POI[b],c); ROADS.append((a,b,P)); road|=polydist(P)<14
xd=np.min([polydist(P) for _,_,P in ROADS],axis=0)
hs=gaussian_filter(h,3); onriver=rd<rw+14; hs=np.where(water&~onriver,2.5,hs); hs=gaussian_filter(np.maximum(hs,2.5),2); k=S(1-(xd-7)/26)*np.where(onriver&water,0,1); h=h*(1-k)+hs*k
# ---- jeskyně: v kopcích, dál od cest a od sebe
CAVES=[]; want={'Forest':2,'Frost':2,'Canyon':1,'Beach':1,'Swamp':1,'Volcano':1,'Kingdom':1,'Starfall':1,'Grove':1,'Blossom':1}; rng=np.random.default_rng(8)
for n,q in want.items():
  ok=(zone==NAMES.index(n))&(W[NAMES.index(n)]>.8)&~water&(xd>45)&(xd<(700 if n=='Frost' else 330))&(land>90); score=np.where(ok,slope+rng.random((N,N))*.12,-1)
  for _ in range(q):
    for x,z,_n in CAVES: score[np.hypot(X-x,Z-z)<520]=-1
    if score.max()<0: continue
    i,j=np.unravel_index(score.argmax(),score.shape); CAVES.append((X[i,j],Z[i,j],n))
if __name__=='__main__':
  a=[(n,round(float(((zone==i)&~sea).sum()*RES*RES/1e6),2)) for i,n in enumerate(NAMES)]; print(a, 'dnes les',round(np.pi*.38**2,2),'jinde',round(np.pi*.14**2,3)); print('max',h.max().round(),'řeky',[len(p) for p in RIV]); print([(int(x),int(z),n) for x,z,n in CAVES])
  L={(a,b):int(np.hypot(*np.diff(P,axis=0).T).sum()) for a,b,P in ROADS}; print(L)
  pickle.dump(dict(h=h,zone=zone,W=W,sea=sea,water=water,land=land,ROADS=ROADS,RIV=RIV,CAVES=CAVES,POI=POI,LAKES=LAKES,NAMES=NAMES,xd=xd,rd=rd,slope=slope,isl=isl),open('/home/claude/viz/map/map.pkl','wb'))
