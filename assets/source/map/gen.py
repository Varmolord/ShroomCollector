"""Mapa ShroomCollectoru: každý kraj je samostatný svět uzavřený horami, do sousedních se chodí tunelem. Vše ve studech, sever je -Z."""
import numpy as np, heapq
from scipy.ndimage import gaussian_filter, distance_transform_edt
RES=10; WL=-4.; GAP=3200                                   # rozteč středů krajů, aby jeden z druhého nebylo vidět
CELLS={'Forest':(0,0,1300),'Frost':(0,-1,1100),'Canyon':(-1,0,1100),'Beach':(0,1,1100),'Grove':(1,0,1100),'Swamp':(1,1,1100),'Blossom':(-1,1,1100),'Kingdom':(1,-1,1100),'Volcano':(2,-1,1100),'Starfall':(-1,-1,1100)}
NAMES=list(CELLS)
LINKS=[('Forest','Frost'),('Forest','Canyon'),('Forest','Beach'),('Forest','Grove'),('Frost','Starfall'),('Canyon','Starfall'),('Canyon','Blossom'),('Beach','Blossom'),('Beach','Swamp'),('Grove','Swamp'),('Grove','Kingdom'),('Frost','Kingdom'),('Kingdom','Volcano')]
# kde na straně kraje tunel je (posun od středu strany)
SHIFT={('Forest','Frost'):-260,('Forest','Canyon'):-180,('Forest','Beach'):240,('Forest','Grove'):-120,('Frost','Forest'):180,('Frost','Starfall'):250,('Frost','Kingdom'):-200,('Canyon','Forest'):150,('Canyon','Starfall'):-250,('Canyon','Blossom'):200,
 ('Beach','Forest'):-150,('Beach','Blossom'):-560,('Beach','Swamp'):-480,('Grove','Forest'):220,('Grove','Swamp'):-260,('Grove','Kingdom'):240,('Swamp','Beach'):120,('Swamp','Grove'):-200,('Blossom','Canyon'):-240,('Blossom','Beach'):180,
 ('Kingdom','Grove'):-280,('Kingdom','Frost'):260,('Kingdom','Volcano'):150,('Volcano','Kingdom'):-220,('Starfall','Frost'):-240,('Starfall','Canyon'):220}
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
def base(n,x,z):
  """Krajina kraje bez řek a okraje. x, z jsou od středu kraje."""
  f=lambda *a,**k:fbm(x,z,*a,**k)
  if n=='Forest':
    X,Z=x-160,z+150; g=lambda *a:fbm(X,Z,*a); return 18+g(360,101,4)*30+g(90,102,3)*6+S((np.hypot(x,z)-500)/500)*np.clip(g(520,103,3)+.1,0,1)*46
  if n=='Frost': return 44+ridge(x,z,620,111,5)**1.25*235*S((f(900,112,2)+.62)*1.2)+f(80,113,3)*8
  if n=='Canyon': m=f(380,121,3); return 20+S((m-.02)/.07)*34+S((m-.2)/.05)*32+S((m-.36)/.05)*30+f(70,122,3)*5
  if n=='Grove': t=f(480,131,3)*74+54; return (np.floor(t/11)+S((t/11-np.floor(t/11)-.62)/.38))*11+f(60,132,2)*2
  if n=='Kingdom': return 28+f(560,141,3)*24+f(120,142,2)*3
  if n=='Swamp': return .5+f(150,151,3)*9-S((f(110,152,2)-.12)/.2)*7
  if n=='Blossom': return 28+np.abs(f(320,161,3))*66+f(90,162,2)*5
  if n=='Beach': return 7+f(190,171,3)*8+S((-z-380)/520)*(18+f(300,172,3)*26)
  if n=='Volcano': d=np.hypot(x-CRATER[0],z-CRATER[1]); return 24+S(1-(d-90)/640)**1.7*240-S(1-(d-40)/75)*95+ridge(x,z,300,181,3)*38*S((d-150)/200)
  cr=np.zeros_like(x); rng=np.random.default_rng(5)
  for _ in range(30):
    a,b=rng.uniform(-900,900,2); q=rng.uniform(50,150); d=np.hypot(x-a,z-b)/q; cr+=np.where(d<1.5,(S(1-abs(d-1)/.45)*.32-S(1-d/.85)*.38)*q*.55,0)
  return 82+f(560,191,3)*46+cr
VIA={('Forest','Frost'):(-84,-186),('Forest','Canyon'):(-84,-186)} # rozcestí až za mostem
CRATER=(120,-160)
# srovnaná místa { x, z, poloměr, výška }, hlavní místo kraje, řeky { šířka, body } a jezera
FLAT={'Forest':[(0,0,118,0)],'Kingdom':[(60,-260,150,58)]}
HUB={'Forest':(0,0),'Frost':(-60,90),'Canyon':(80,-60),'Beach':(-40,-120),'Grove':(40,60),'Swamp':(-60,-40),'Blossom':(60,-80),'Kingdom':(40,20),'Volcano':(-420,260),'Starfall':(-40,40)}
# řeka kolem vesnice vede přesně takhle, stojí u ní Finnovo molo
FIXED=[(-10,-441),(0,-427),(13,-414),(28,-404),(43,-394),(59,-387),(76,-381),(94,-377),(111,-375),(129,-372),(146,-367),(162,-358),(174,-344),(181,-328),(185,-311),(185,-293),(183,-275),(180,-257),(176,-240),(170,-223),(161,-208),(149,-194),(137,-181),(123,-169),(110,-157),(97,-145),(83,-134),(67,-126),(50,-121),(32,-119),(14,-120),(-4,-122),(-22,-125),(-40,-126),(-58,-125),(-75,-122),(-91,-114),(-103,-100),(-110,-84),(-114,-66),(-117,-49),(-120,-31),(-122,-13),(-123,5),(-123,23),(-121,41),(-118,58),(-114,76),(-109,93),(-107,111),(-111,128),(-122,142),(-136,154),(-149,165),(-162,178),(-174,191),(-185,206),(-193,222),(-198,239),(-201,256),(-202,274),(-201,292),(-198,310),(-196,328),(-192,346),(-189,363),(-185,381),(-179,398),(-172,414)]
# místa v lese, kterým se cesty vyhnou { x, z, poloměr }: domy, vesnička v korunách, vyhlídky, chata, jeskyně
AVOID=[(-60,10,30),(46,38,30),(20,-58,26),(14,-84,28),(14,-112,22),(-44,-27,20),(42,-30,18),(-32,34,22),(26,-6,14),(-232,68,92),(-284,308,34),(216,24,34),(130,180,34),(-120,-480,34),(-470,310,34),(370,-140,34),(140,460,34),(-30,-190,34)]
RIVERS={'Forest':[(13,[(-60,-1190),(-40,-700),FIXED[0],FIXED[-1],(-400,490)]),(7,[(1010,-760),(620,-420),(520,60),(610,430),(420,860)])],
 'Frost':[(12,[(520,-980),(380,-320),(180,330),(-300,560)])],'Canyon':[(12,[(-980,-420),(-420,-260),(-330,330),(120,560)])],'Beach':[(13,[(420,-980),(330,-420),(440,150),(400,520)])],
 'Grove':[(12,[(-300,-990),(-420,-380),(-260,260),(300,520)])],'Kingdom':[(13,[(-980,-560),(-380,-420),(-260,260),(260,560)])],'Swamp':[(13,[(980,-420),(420,-240),(330,320),(-320,520)])],
 'Blossom':[(9,[(980,420),(460,300),(-160,360),(-520,160)])]}
LAKES={'Forest':[(-400,490,120),(420,880,85),(780,-250,55)],'Frost':[(-330,590,130)],'Canyon':[(140,590,95)],'Grove':[(330,560,120)],'Kingdom':[(290,590,125)],'Swamp':[(-350,550,130),(480,620,90)],'Blossom':[(-560,140,115)],'Volcano':[(-430,560,95)],'Starfall':[(330,420,95)]}
def build(n):
  cx,cz,H=CELLS[n]; N=2*H//RES; ax=(np.arange(N)+.5)*RES-H; x,z=np.meshgrid(ax,ax); idx=lambda px,pz:(int(np.clip((pz+H)/RES,0,N-1)),int(np.clip((px+H)/RES,0,N-1)))
  sd=NAMES.index(n)*17
  h=base(n,x,z)
  # okraj: hradba hor, jen pláž má na jih od sebe moře
  e=H-(np.abs(x)**4.5+np.abs(z)**4.5)**(1/4.5)+fbm(x,z,560,407+sd,2)*95+fbm(x,z,230,401+sd,3)*50
  e=np.minimum(e,(H-np.maximum(np.abs(x),np.abs(z)))*1.5+12)   # hory nesmí nikde chybět úplně
  sea=np.zeros((N,N),bool)
  if n=='Beach':
    shore=330+fbm(x,z,520,403,4)*190-z; isl=np.zeros((N,N),bool)
    for ix,iz,ir in((-560,820,120),(120,900,85),(660,760,130)): q=ir-np.hypot(x-ix,z-iz)+fbm(x,z,140,ir,3)*45; isl|=(q>0)&(shore<0); shore=np.maximum(shore,q)
    sea=shore<0; h=np.where(sea,WL-4-np.clip(-shore,0,220)*.16,h*S(shore/320)+2.5*(1-S(shore/320))); h=np.where(isl,np.clip(2+shore*.17,1.5,50),h)
    e=np.where(z>0,e+S(z/420)*400,e)
  for a,b,q,y in FLAT.get(n,[]): k=S(1-(np.hypot(x-a,z-b)-q)/110); h=h*(1-k)+y*k
  # portály leží v úpatí hor
  ports={}
  for a,b in LINKS:
    if n in(a,b):
      o=b if a==n else a; dx,dz=np.sign(CELLS[o][0]-cx),np.sign(CELLS[o][1]-cz); s=SHIFT[(n,o)]
      for d in range(H-40,300,-5):
        px,pz=(dx*d,s) if dx else (s,dz*d)
        if e[idx(px,pz)]>168: break
      ports[o]=(float(px),float(pz),float(-dx),float(-dz))
  # řeky
  global cost_step,MIN
  rough=perlin(x,z,260,301+sd)*.5+perlin(x,z,110,302+sd)*.35; wind=np.clip(perlin(x,z,190,311+sd)*1.5+perlin(x,z,95,312+sd)*.8+.6,0,None)
  keep=np.zeros((N,N))
  for a,b,q,y in FLAT.get(n,[]): keep+=60*np.exp(-(np.hypot(x-a,z-b)/(q*.78))**8)
  for px,pz,_,_ in ports.values(): keep+=60*np.exp(-(np.hypot(x-px,z-pz)/110)**4)
  riv=[]; rd=np.full((N,N),1e9); rw=np.zeros((N,N))
  for w,pts in RIVERS.get(n,[]):
    MIN=.2; cost_step=lambda c,u,v:max(.2,c[v]+max(0,(c[v]-c[u]))*18); c=np.clip(h,-5,None)/40+.35+wind*4+keep
    P=np.concatenate([(np.array(FIXED,float) if n=='Forest' and p==FIXED[0] else astar(p,q,c,H))[(1 if i else 0):] for i,(p,q) in enumerate(zip(pts,pts[1:]))])
    if (n,w)!=('Forest',13):
      for _ in range(6): P[1:-1]=(P[:-2]+2*P[1:-1]+P[2:])/4
    riv.append((w,P)); d=polydist(P,N,H); near=(d-w)<(rd-rw); rw=np.where(near,w,rw); rd=np.where(near,d,rd)
  for a,b,q in LAKES.get(n,[]): d=np.clip(np.hypot(x-a,(z-b)*1.15)-q-perlin(x,z,90,307+sd)*28,0,None); near=(d-12)<(rd-rw); rw=np.where(near,12,rw); rd=np.where(near,d,rd)
  valley=S(1-(rd-rw)/150)*.8; h=np.where(sea,h,h*(1-valley)+np.minimum(h,12)*valley); k=S(1-(rd-rw+8)/26); h=np.where(sea,h,h*(1-k)+(-11)*k)
  rim=S((150-e)/120); wall=h+rim*(120+ridge(x,z,300,405+sd,4)*90)+S((60-e)/90)*40; dry=S((rd-rw-6)/60); h=np.where(sea,h,h*(1-dry)+wall*dry*(1)+0) if n!='Beach' else np.where(sea,h,wall)
  water=h<WL
  # cesty: z hlavního místa ke každému tunelu a okruh po čtyřech zákoutích kraje
  gz,gx=np.gradient(gaussian_filter(h,1.2),RES); slope=np.hypot(gx,gz)
  cost=1+slope*6+np.where(sea,60,np.where(water,2.4,0))+rough*1.1+np.where(e<150,8,0)+(30*np.exp(-(np.hypot(x-CRATER[0],z-CRATER[1])/230)**6) if n=='Volcano' else 0)+(sum(14*np.exp(-(np.hypot(x-a,z-b)/q)**6) for a,b,q in AVOID) if n=='Forest' else 0); MIN=.4; cost_step=lambda c,u,v:max(.4,c[v])
  rng=np.random.default_rng(40+sd); r=H*.52; Q=[]
  for sx,sz in((-1,-1),(1,-1),(1,1),(-1,1)):
    best=None
    for _ in range(60):
      px,pz=sx*r+rng.uniform(-170,170),sz*r+rng.uniform(-170,170)
      if n=='Beach' and sz>0: pz=rng.uniform(60,230)
      i=idx(px,pz); s=slope[i]*3+(9 if rd[i]<70 or h[i]<WL+4 else 0)
      if best is None or s<best[0]: best=(s,px,pz)
    Q.append(best[1:])
  goals=[(VIA.get((n,o),HUB[n]),p[:2]) for o,p in ports.items()]+[(Q[i],Q[(i+1)%4]) for i in range(4)]+[(HUB[n],Q[1]),(HUB[n],Q[3])]
  if n=='Forest': goals+=[(HUB[n],(190,-60)),((-420,-190),(-292,-28)),(HUB[n],(-84,-186))]
  if n=='Kingdom': goals.append((HUB[n],(60,-170)))
  roads=[]; road=np.zeros((N,N),bool)
  for a,b in goals:
    P=astar(a,b,np.where(road,cost*.5,cost),H); P[0],P[-1]=a,b; roads.append(P); road|=polydist(P,N,H)<14
  # posledních pár kroků vede k tunelu rovně
  for P,(px,pz,nx,nz) in zip(roads,ports.values()):
    i=max(1,len(P)-3); P[-1]=(px,pz); P[i:-1]=[(px+nx*(len(P)-1-j)*20,pz+nz*(len(P)-1-j)*20) for j in range(i,len(P)-1)]
  xd=np.min([polydist(P,N,H) for P in roads],axis=0); river=(rd<rw+14)
  hs=np.where(water&~river,2.5,gaussian_filter(h,3)); hs=gaussian_filter(np.maximum(hs,2.5),2); k=S(1-(xd-7)/26)*np.where(river&water,0,1); h=h*(1-k)+hs*k
  # skála za každým tunelem, ať je vchod zapuštěný v hoře
  for px,pz,nx,nz in ports.values():
    y=h[idx(px+nx*12,pz+nz*12)]; back=-((x-px)*nx+(z-pz)*nz); side=np.abs((x-px)*nz-(z-pz)*nx); k=S((back-6)/24)*S((62-side)/36); h=np.where(k>0,np.maximum(h,(h*(1-k)+(y+40)*k)),h)
  return dict(n=n,cx=cx*GAP,cz=cz*GAP,H=H,x=x,z=z,h=h,e=e,sea=sea,water=h<WL,riv=riv,roads=roads,ports=ports,Q=Q,lakes=LAKES.get(n,[]),xd=xd,rd=rd,slope=slope)
def polydist(P,N,H):
  m=np.ones((N,N),bool); q=np.concatenate([np.linspace(P[i],P[i+1],6) for i in range(len(P)-1)]); m[np.clip(((q[:,1]+H)/RES).astype(int),0,N-1),np.clip(((q[:,0]+H)/RES).astype(int),0,N-1)]=False; return distance_transform_edt(m)*RES
def astar(a,b,cost,H,st=2):
  c=cost[::st,::st]; n=c.shape[0]; T=lambda p:(min(n-1,max(0,int((p[1]+H)/RES/st))),min(n-1,max(0,int((p[0]+H)/RES/st)))); s,e=T(a),T(b); g={s:0}; pr={}; q=[(0,s)]; done=set()
  while q:
    _,u=heapq.heappop(q)
    if u==e: break
    if u in done: continue
    done.add(u)
    for di in(-1,0,1):
      for dj in(-1,0,1):
        if di or dj:
          v=(u[0]+di,u[1]+dj)
          if 0<=v[0]<n and 0<=v[1]<n:
            w=g[u]+np.hypot(di,dj)*cost_step(c,u,v)
            if w<g.get(v,1e18): g[v]=w; pr[v]=u; heapq.heappush(q,(w+np.hypot(v[0]-e[0],v[1]-e[1])*MIN,v))
  P=[e]
  while P[-1]!=s: P.append(pr[P[-1]])
  if len(P)<2: P=[e,s]
  P=np.array(P[::-1])*st*RES+RES*st/2-H; P=P[:,::-1].astype(float)
  for _ in range(5): P[1:-1]=(P[:-2]+2*P[1:-1]+P[2:])/4
  return P
def world(): return [build(n) for n in NAMES]
