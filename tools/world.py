"""Gera a ilha: relevo com erosao, lago, cachoeira, rio, vila, mascaras e arvores."""
import os; os.makedirs("_tmp",exist_ok=True)
import numpy as np, ctypes, json, sys, zlib, time
from scipy import ndimage as ndi
from scipy.interpolate import PchipInterpolator, splprep, splev
from scipy.spatial import cKDTree
from PIL import Image
T0=time.time()
N=4096; SIZE=8192.0; HMIN,HMAX=-100.0,1200.0
OUT='../game/data/'
lib=ctypes.CDLL('./erosion.so')
F=np.ctypeslib.ndpointer(np.float32,flags='C')
lib.erode.argtypes=[F,F,ctypes.c_int,ctypes.c_int,ctypes.c_int]+[ctypes.c_float]*7+[ctypes.c_int,ctypes.c_uint32]
# ordem real: n,drops,radius,inertia,cap,minslope,ero,dep,evap,grav,life,seed
lib.thermal.argtypes=[F,F,ctypes.c_int,ctypes.c_int,ctypes.c_float]
def log(*a): print(f'[{time.time()-T0:5.1f}s]',*a,flush=True)
def sm(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)

# ---------- ruido de gradiente vetorizado ----------
lib.gnoise.argtypes=[F,F,F,ctypes.c_int,F,F]
def gnoise(x,y,seed):
    r=np.random.default_rng(seed); G=r.random((256,256))*2*np.pi
    x=np.ascontiguousarray(x,'f4');y=np.ascontiguousarray(np.broadcast_to(y,x.shape),'f4');o=np.empty_like(x)
    lib.gnoise(x,y,o,x.size,np.cos(G).astype('f4'),np.sin(G).astype('f4')); return o
def fbm(x,y,o,seed,gain=.5,lac=2.03):
    s=0;a=1;t=0
    for i in range(o): s=s+a*gnoise(x+i*17.3,y-i*9.1,seed+i); t+=a; a*=gain; x=x*lac;y=y*lac
    return s/t
def ridged(x,y,o,seed,gain=.52,lac=2.07):
    s=0;a=1;t=0;w=1
    for i in range(o):
        n=1-np.abs(gnoise(x+i*11.7,y+i*5.3,seed+i)); n=n*n*w; w=np.clip(n*1.6,0,1); s=s+a*n; t+=a; a*=gain; x=x*lac;y=y*lac
    return s/t
def grid(n):
    c=(np.arange(n,dtype='f4')*(SIZE/n)-SIZE/2); return np.meshgrid(c,c)
def seg(px,pz,pts):
    """distancia ate a polilinha e valor interpolado (pts: x,z,valor)"""
    D=np.full(px.shape,1e9,'f4');V=np.zeros(px.shape,'f4')
    for a,b in zip(pts[:-1],pts[1:]):
        dx,dz=b[0]-a[0],b[1]-a[1];t=np.clip(((px-a[0])*dx+(pz-a[1])*dz)/(dx*dx+dz*dz),0,1)
        d=np.hypot(px-a[0]-t*dx,pz-a[1]-t*dz);m=d<D;D[m]=d[m];V[m]=(a[2]+(b[2]-a[2])*t)[m]
    return D,V

CACHE='_tmp/stage4.npz'
from os.path import exists
FAST='--fast' in sys.argv and exists(CACHE)
LAKE=dict(x=470.,z=-330.,rx=500.,rz=300.,rot=.30,level=118.0)
def lake_d(X,Z):
    c,s=np.cos(LAKE['rot']),np.sin(LAKE['rot']); x=X-LAKE['x'];z=Z-LAKE['z'];u=(x*c+z*s)/LAKE['rx'];v=(-x*s+z*c)/LAKE['rz']
    a=np.arctan2(v,u); return np.hypot(u,v)-(1+.13*np.sin(3*a+.6)+.08*np.sin(5*a+2.1)+.05*np.sin(9*a))
if not FAST:
    # ---------- 1. forma da ilha ----------
    n=2048; X,Z=grid(n)
    wx=X+620*fbm(X/1300,Z/1300,4,1)+70*fbm(X/210,Z/210,3,5); wz=Z+620*fbm(X/1300+40,Z/1300,4,2)+70*fbm(X/210+9,Z/210,3,3)
    r=np.hypot(wx/3350,wz/3000)
    coast=1-r+.10*fbm(X/620,Z/620,4,11)
    # baia ao sul (vila), enseada a leste, cabo a oeste (farol)
    coast-=.62*np.exp(-(((wx-60)/620)**2+((wz-2950)/760)**2))
    coast-=.40*np.exp(-(((wx-3000)/620)**2+((wz-200)/300)**2))+.30*np.exp(-(((wx+3000)/520)**2+((wz+1500)/230)**2))+.3*np.exp(-(((wx-700)/260)**2+((wz+3000)/600)**2))
    d,_=seg(wx,wz,[(-2300,1000,0),(-2850,1500,0),(-3080,1760,0)]); coast=np.maximum(coast,.17-d/1500)
    for cx,cz,rr,a in [(2900,2700,330,.16),(3300,-2700,360,.2),(-3000,-2850,420,.22),(-3350,-200,120,.05),(1500,3250,150,.06),(3500,1500,170,.08)]:
        coast=np.maximum(coast,a-np.hypot(wx-cx,wz-cz)/rr*a)
    land=sm(-.02,.30,coast)
    h=np.where(coast>0, 3+44*sm(0,.2,coast)+16*land*fbm(X/420,Z/420,4,20), np.maximum(-70,coast*330))
    # montanhas
    D1,V1=seg(wx,wz,[(-2350,-650,300),(-1900,-1250,560),(-1050,-1650,1010),(-250,-1480,690),(700,-1850,860),(1500,-1500,520),(2250,-1050,330)])
    D2,V2=seg(wx,wz,[(-1050,-1650,760),(-1350,-700,520),(-1650,150,400),(-1500,900,250)])
    D3,V3=seg(wx,wz,[(1500,-1500,430),(2050,-300,330),(1950,700,290),(1500,1500,170)])
    R=ridged(wx/1150,wz/1150,7,40); R2=ridged(wx/520,wz/520,6,60)
    def mt(D,V,w): return V*np.exp(-(D/w)**1.35)
    M=(mt(D1,V1,640)**3+(.9*mt(D2,V2,450))**3+(.95*mt(D3,V3,480))**3)**(1/3)
    h=h+land*M*(.30+.74*R+.14*R2)
    h+=land*sm(20,200,h)*22*fbm(X/170,Z/170,4,80)
    log('base',h.min(),h.max())

    # ---------- 2. planalto do lago e degrau da cachoeira ----------
    FALLZ=318.
    def step(X,Z,k):
        zc=FALLZ+34*np.sin(X/140)*np.clip(np.abs(X-760)/160,0,1)+22*np.sin(X/57)*np.clip(np.abs(X-760)/160,0,1)
        return sm(0,1,(zc-Z)/k+.5)
    reg=np.exp(-np.clip((np.abs(X-760)-520)/260,0,9)**2)*sm(900,200,np.abs(Z-FALLZ))
    plateau=124+14*fbm(X/260,Z/260,3,90)
    low=62+12*fbm(X/200,Z/200,3,91)-np.clip(Z-FALLZ,0,700)*.045
    s=step(X,Z,26)
    target=low+(plateau-low)*s
    h=h*(1-reg)+np.where(h>target,target+(h-target)*.25,target)*reg
    h=h.astype('f4').copy(order='C')

    # ---------- 3. erosao ----------
    flow=np.zeros_like(h); h0=h.copy()
    lib.erode(h,flow,n,1500000,3,.06,5.0,.012,.32,.3,.012,4.,90,777)
    lib.erode(h,flow,n,900000,2,.03,4.0,.01,.3,.28,.02,4.,60,4242)
    lib.thermal(h,np.full_like(h,4.6),n,14,.25)
    kc=sm(16,3,h0); h=h*(1-kc)+(ndi.gaussian_filter(np.minimum(h,h0+1),1.2)*.0+h0)*kc; h=np.where(h0>1.2,np.maximum(h,1.2+.15*np.minimum(h0,20)),h); h=h.astype('f4').copy(order='C')
    log('erosao 1',h.min(),h.max())

    # ---------- 4. subir pra 2 m e detalhar ----------
    h=ndi.zoom(h,2,order=3,mode='nearest',grid_mode=True).astype('f4'); flow=ndi.zoom(flow,2,order=1,mode='nearest',grid_mode=True)
    n=N; X,Z=grid(n)
    gz,gx=np.gradient(h,2.0); slope=np.hypot(gx,gz)
    rock=sm(.55,1.1,slope)
    det=ridged(X/70,Z/70,4,120)-.45
    h+=rock*7.5*det
    # estratos nos penhascos
    st=h+5*gnoise(X/90,Z/90,133); ter=np.sin(st*2*np.pi/9.0)*1.25+np.sin(st*2*np.pi/3.7)*.5
    h+=sm(.8,1.5,slope)*ter
    h+=(.35+.8*sm(.2,.6,slope))*fbm(X/14,Z/14,3,140)*sm(1,8,h)
    h=h.astype('f4').copy(order='C'); f2=np.zeros_like(h); hb=h.copy()
    lib.erode(h,f2,n,1800000,2,.05,3.0,.01,.2,.3,.02,4.,50,991)
    kc=sm(9,3,hb); h=h*(1-kc)+hb*kc; h=np.where(hb>1.2,np.maximum(h,1.2),h).astype('f4')
    log('detalhe',h.min(),h.max())


    np.savez(CACHE,h=h,flow=flow)
else:
    c=np.load(CACHE);h,flow=c['h'],c['flow']
n=N;X,Z=grid(n)
# ---------- 5. rio e lago definitivos ----------
P=np.array([(600,-120),(655,10),(735,140),(762,250),(764,308),(768,350),(800,480),(690,700),(770,930),(640,1150),(430,1330),(480,1560),(330,1790),(120,1960),(150,2180),(70,2420),(40,2700)],float)
tck,u=splprep(P.T,s=0,k=3); uu=np.linspace(0,1,3000); sx,sz=splev(uu,tck); sx,sz=np.array(sx),np.array(sz)
L=np.r_[0,np.cumsum(np.hypot(np.diff(sx),np.diff(sz)))]
def at(zv): return L[np.argmin(np.abs(sz-zv)+1e3*(np.arange(3000)>1500))]
lf=at(312.); lp=at(326.); lm=L[np.argmin(np.hypot(sx-85,sz-2380))]
prof=PchipInterpolator([0,at(0),lf-30,lf,lp,lp+60,lp+(lm-lp)*.3,lp+(lm-lp)*.65,lm,L[-1]],[118,118,117.6,117.0,63,62.6,38,15,0.05,0.0])
lev=prof(L); lev=np.minimum.accumulate(lev)
wid=np.interp(L,[0,at(0),lf-20,lf,lp,lp+18,lp+70,lm*.5,lm,L[-1]],[26,17,13,11,14,30,16,20,38,70])
tree=cKDTree(np.c_[sx,sz])
m=(X>-150)&(X<1150)&(Z>-160)&(Z<2560)
xm,zm=X[m],Z[m]; d0,_=tree.query(np.c_[xm,zm],workers=-1)
zq=zm+(26*gnoise(xm/46,zm/300,401)+9*gnoise(xm/13,zm/90,402))*sm(16,60,d0)
dd,ii=tree.query(np.c_[xm,zq],workers=-1); dd=np.where(d0<60,d0*(1-sm(20,60,d0))+dd*sm(20,60,d0),dd)
wv=1+.22*gnoise(xm/60,zm/60,403)+.12*gnoise(xm/17,zm/17,404)
lv=lev[ii]; wd=wid[ii]*np.where(np.abs(zm-318)<40,1,wv)
nb=gnoise(xm/75,zm/75,405)
bed=lv-.5-2.1*np.sqrt(np.clip(1-(dd/wd)**2,0,1))
hm=h[m]
# garante margem acima da agua e vale suave
bank=lv+.5+(.10+.10*nb)*np.clip(dd-wd,0,1e9)
infl=sm(95+60*nb,8,dd-wd)*sm(2520,2380,zm)
floor=lv+.7+np.clip(dd-wd,0,60)*.02
val=np.minimum(hm,bank+np.clip(dd-wd,0,1e9)**1.25*.12); val=np.where(zm<2340,np.maximum(val,floor),val)
near=hm*(1-infl)+val*infl
bed=np.where(zm>2330,np.minimum(bed,hm),bed)
near=np.where(dd<wd, bed, np.where((dd<wd+5)&(zm<2380), lv-.5+(near-(lv-.5))*sm(0,5,dd-wd), near))
# na faixa do degrau mantem parede de rocha
h[m]=near
ld=lake_d(X,Z)+.045*fbm(X/70,Z/70,3,410)+.05*gnoise(X/170,Z/170,411)
lk=LAKE['level']; inlake=ld<0
bedl=lk-.4-26*(1-np.exp(ld*2.6)); 
shore=lk+.5+np.clip(ld,0,9)*60
mask=(ld<.55)&(Z<160)
lakeh=np.where(ld<0,bedl,np.where(h<lk+.4+ld*14,lk+.4+ld*14,np.minimum(h,lk+.4+np.clip(ld,0,9)*110)))
out=(np.hypot(X-655,Z-10)<200)&m  # saida do rio
inr=np.zeros_like(h,bool); inr[m]=dd<wd+4
kb=sm(.10,.34+.12*gnoise(X/120,Z/120,412),ld); h=np.where(mask&~inr,h*kb+lakeh*(1-kb),h); h=np.where(inlake,np.minimum(h,bedl),h).astype('f4')
log('agua ok')

# ---------- 6. praias, pilares de mar e plataformas ----------
def hat(x,z): 
    i=(x+SIZE/2)/2;j=(z+SIZE/2)/2; return float(ndi.map_coordinates(h,[[j],[i]],order=1)[0])
def win(x,z,r):
    a=lambda v:int(np.clip((v+SIZE/2)/2,0,N-1)); return (slice(a(z-r),a(z+r)+1),slice(a(x-r),a(x+r)+1))
h=h.copy()
def flat(x,z,r,y=None,soft=1.8):
    global h
    if y is None: y=max(2.2,hat(x,z))
    W=win(x,z,r*soft+4);d=np.hypot(X[W]-x,Z[W]-z)*(1+.28*gnoise((X[W]-x)/38,(Z[W]-z)/38,77)*(r>30));w=1-sm(r,r*soft,d);h[W]=h[W]*(1-w)+y*w;return y
for x,z,rr,t in [(-3330,520,34,58),(-3400,640,22,41),(-3250,700,17,30),(-3480,420,26,36),(-3200,-900,24,44),(-3290,-820,15,27)]:
    W=win(x,z,rr*2);Xw,Zw=X[W],Z[W];a=np.arctan2(Zw-z,Xw-x);d=np.hypot(Xw-x,Zw-z)/(rr*(1+.18*np.sin(3*a+x)+.1*np.sin(7*a)))
    c=t*(1-sm(.72,1.12,d))+2.5*ridged(Xw/16,Zw/16,3,300)*(d<1.1)
    h[W]=np.maximum(h[W],np.where(d<1.25,c-6*(d>1),-999))
POI={}
def poi(name,x,z,r=0,y=None,rot=0.,soft=1.8):
    y=flat(x,z,r,y,soft) if r else hat(x,z); POI[name]=[x,round(y,3),z,rot]
Wf=win(-3330,1500,300); cand=np.where((h[Wf]>24)&(h[Wf]<48),np.hypot(X[Wf]+3520,Z[Wf]-1500),1e9); kf=np.unravel_index(np.argmin(cand),cand.shape); poi('farol',float(X[Wf][kf]),float(Z[Wf][kf]),12,soft=2.4); poi('vila',250,2215,62,4.2,soft=2.3); poi('vila2',470,2090,46); poi('cabana_lago',150,-560,14,LAKE['level']+3.2)
poi('acampamento',905,640,12); poi('mirante',-560,1250,12); poi('torre',1935,-260,10); poi('ninho',1010,-60,0)
pk=np.unravel_index(np.argmax(h),h.shape); POI['pico']=[float(X[pk]),float(h[pk]),float(Z[pk]),0.]
# estacas de madeira: trilha da vila ao lago
trail=np.array([(250,2215),(330,2040),(470,1900),(620,1700),(600,1420),(790,1180),(900,900),(905,640),(960,470),(1010,340),(960,250),(900,90),(800,20)],float)
tk,_=splprep(trail.T,s=0,k=3);tx,tz=splev(np.linspace(0,1,1200),tk);trail_d,_=cKDTree(np.c_[tx,tz]).query(np.c_[X[::2,::2].ravel(),Z[::2,::2].ravel()],workers=-1,distance_upper_bound=60)
trail_d=np.minimum(trail_d,60).reshape(N//2,N//2)
log('poi',{k:[round(a) for a in v[:3]] for k,v in POI.items()})

# ---------- 7. mapas ----------
lib.thermal(h,np.full_like(h,3.4),n,3,.25)
q=np.clip((h-HMIN)/(HMAX-HMIN)*65535+.5,0,65535).astype('<u2'); h=q.astype('f4')/65535*(HMAX-HMIN)+HMIN
open(OUT+'height.bin','wb').write(zlib.compress(q.tobytes(),3))
hp=np.pad(h,((0,1),(0,1)),mode='edge'); lo=np.stack([hp[a:N+a,b:N+b] for a in(0,1) for b in(0,1)]).min(0).reshape(128,32,128,32).min((1,3)); hi_=np.stack([hp[a:N+a,b:N+b] for a in(0,1) for b in(0,1)]).max(0).reshape(128,32,128,32).max((1,3))
with open(OUT+'minmax.bin','wb') as fo_:
    a_,b_=lo,hi_
    while True:
        fo_.write(np.stack([a_,b_],-1).astype('<f4').tobytes())
        if a_.shape[0]==1: break
        k_=a_.shape[0]//2; a_=a_.reshape(k_,2,k_,2).min((1,3)); b_=b_.reshape(k_,2,k_,2).max((1,3))
gz,gx=np.gradient(h,2.0); nrm=np.dstack([-gx,np.ones_like(gx),-gz]); nrm/=np.linalg.norm(nrm,axis=2,keepdims=True)
Image.fromarray(np.dstack([(nrm[...,0]*.5+.5)*255+.5,(nrm[...,2]*.5+.5)*255+.5,np.zeros_like(h)]).astype('u1')).save(OUT+'../tex/terrain_n.png')
slope=np.hypot(gx,gz)
ao=np.ones_like(h)
for s_,k in ((3,.9),(10,.8),(36,.7)):
    b=ndi.gaussian_filter(h,s_); ao*=np.clip(1-k*np.clip((b-h)/(s_*2.6),-.05,1),.25,1.05)
ao=np.clip(ao,0,1)
wet=np.clip(np.log1p(ndi.gaussian_filter(flow,1.0))/6-.35,0,1)*.6
rd=np.full(h.shape,999.,'f4'); rd[m]=dd-wd; wet=np.maximum(wet,sm(16,0,rd)); wet=np.maximum(wet,sm(.10,0,ld)*(Z<200))
forest=sm(-.12,.22,fbm(X/520,Z/520,4,200)+.16)*sm(1.15,.75,slope)*sm(5,14,h)*sm(600,470,h+70*fbm(X/260,Z/260,3,210))
forest*=sm(4,22,rd)*np.where(Z<200,sm(.015,.08,ld),1)
meadow=np.exp(-(((X+650)/420)**2+((Z-1150)/330)**2))+np.exp(-(((X-960)/150)**2+((Z-640)/130)**2))*.9+np.exp(-(((X+250)/260)**2+((Z-350)/200)**2))
forest*=np.clip(1-1.15*meadow,0,1)
for k,r0 in dict(vila=120,vila2=110,farol=130,cabana_lago=45,acampamento=40,mirante=60,torre=40).items():
    x,_,z,_=POI[k]; forest*=sm(r0*.7,r0*1.35,np.hypot(X-x,Z-z))
td=ndi.zoom(trail_d,2,order=1,mode='nearest',grid_mode=True); forest*=sm(2.5,7,td)
path=sm(2.6,1.1,td+.8*gnoise(X/6,Z/6,250)); 
for k in('vila','vila2'): x,_,z,_=POI[k]; path=np.maximum(path,.75*sm(80,20,np.hypot(X-x,Z-z)+22*gnoise(X/18,Z/18,251)))
half=lambda a:a.reshape(N//2,2,N//2,2).mean((1,3))
ctl=np.dstack([half(forest),half(wet),half(ao),half(path)]); Image.fromarray((np.clip(ctl,0,1)*255+.5).astype('u1'),'RGBA').save(OUT+'../tex/control.png')
log('mapas')

# ---------- 8. arvores ----------
rg=np.random.default_rng(5); S=6.4; g=int(SIZE/S); gx_,gz_=np.meshgrid(np.arange(g),np.arange(g))
tx_=(gx_+rg.random((g,g))*.95)*S-SIZE/2; tz_=(gz_+rg.random((g,g))*.95)*S-SIZE/2; tx_,tz_=tx_.ravel(),tz_.ravel()
smp=lambda a:ndi.map_coordinates(a,[(tz_+SIZE/2)/2,(tx_+SIZE/2)/2],order=1,mode='nearest')
fo,hh,sl,wt=smp(forest),smp(h),smp(slope),smp(wet)
keep=(rg.random(len(tx_))<fo*.80)&(hh>4)
tx_,tz_,hh,sl,fo,wt=[a[keep] for a in(tx_,tz_,hh,sl,fo,wt)]; k=len(tx_)
alt=sm(300,570,hh); dec=sm(.05,.4,gnoise(tx_/160,tz_/160,260)+.35*sm(60,10,hh)-.12)*sm(260,120,hh)
u=rg.random(k); sp=np.where(u<dec*.75,2,np.where(rg.random(k)<.38,1,0)); sp=np.where(rg.random(k)<.007,3,sp)
sc=(.72+.55*rg.random(k)**1.3)*(1-.62*alt)*(.82+.25*fo); big=(rg.random(k)<.012)&(sp<2)&(hh<260); sc[big]*=1.5
rot=rg.random(k)*2*np.pi; tint=rg.random(k); sx_=sc*(.92+.2*rg.random(k)); 
order=np.lexsort((tx_,((tz_+SIZE/2)//128).astype(int)*64+((tx_+SIZE/2)//128).astype(int))) if False else None
cell=((tz_+SIZE/2)//128).astype(int)*64+((tx_+SIZE/2)//128).astype(int)
o=np.lexsort((sp,cell)); tx_,tz_,hh,sp,sc,rot,tint,sx_,cell=[a[o] for a in(tx_,tz_,hh,sp,sc,rot,tint,sx_,cell)]
c,s=np.cos(rot)*sx_,np.sin(rot)*sx_; z0=np.zeros(k)
# MultiMesh: linha a linha (3x4) + custom
on=np.ones(k); B=np.c_[c,z0,s,tx_, z0,sc,z0,hh-.25, -s,z0,c,tz_, on,on,on,on, tint,sp,rot/6.2832,sc].astype('<f4')
idx=np.zeros((4096,5),'<i4')  # inicio + contagem por especie
for ce in range(4096):
    a,b=np.searchsorted(cell,[ce,ce+1]); idx[ce,0]=a
    for q_ in range(4): idx[ce,1+q_]=np.count_nonzero(sp[a:b]==q_)
open(OUT+'trees.bin','wb').write(zlib.compress(B.tobytes(),3)); open(OUT+'trees_idx.bin','wb').write(idx.tobytes())
log('arvores',k,np.bincount(sp))

# ---------- 9. rochas ----------
S=9.0; g=int(SIZE/S); gx_,gz_=np.meshgrid(np.arange(g),np.arange(g)); tx_=((gx_+rg.random((g,g)))*S-SIZE/2).ravel(); tz_=((gz_+rg.random((g,g)))*S-SIZE/2).ravel()
hh,sl,wt=smp(h),smp(slope),smp(wet); pr=.05*sm(.35,.7,sl)*sm(1.6,1.1,sl)+.22*sm(.55,.9,wt)+.10*sm(4,1,np.abs(hh-1.0))+.02*sm(420,600,hh); pr*=(hh>-2.5)
mdr=smp(np.where(ld<0,1.,0.)); pr*=1-mdr
kp=rg.random(len(tx_))<pr; tx_,tz_,hh,sl=[a[kp] for a in(tx_,tz_,hh,sl)]; k=len(tx_)
sc=.35+1.9*rg.random(k)**3.2+.5*(rg.random(k)<.05)*2; rot=rg.random(k)*6.2832; c,s=np.cos(rot)*sc,np.sin(rot)*sc; z0=np.zeros(k); sy=sc*(.65+.5*rg.random(k))
cell=((tz_+SIZE/2)//256).astype(int)*32+((tx_+SIZE/2)//256).astype(int); o=np.argsort(cell,kind='stable')
on=np.ones(k); B=np.c_[c,z0,s,tx_, z0,sy,z0,hh-.12*sc, -s,z0,c,tz_, on,on,on,on, rg.random(k),np.floor(rg.random(k)*3),z0,sc].astype('<f4')[o]; cell=cell[o]
open(OUT+'rocks.bin','wb').write(zlib.compress(B.tobytes(),3)); np.searchsorted(cell,np.arange(1025)).astype('<i4').tofile(OUT+'rocks_idx.bin')
# rio para o jogo
st=np.linspace(0,2999,420).astype(int); ex=np.unique(np.r_[st,np.where((L>lf-14)&(L<lp+20))[0][::3]])
json.dump(dict(size=SIZE,n=N,hmin=HMIN,hmax=HMAX,lake=LAKE,river=[[round(float(v),3) for v in(sx[i],lev[i],sz[i],wid[i])] for i in ex],fall=[762,117.0,float(sz[np.argmin(np.abs(L-lf))]),63.0,float(sz[np.argmin(np.abs(L-lp))])],poi=POI,trail=[[round(float(a),2),round(float(b),2)] for a,b in zip(tx[::12],tz[::12])]),open(OUT+'world.json','w'))
log('rochas',k)
# previa
sun=np.array([-.5,.62,-.6]);sun/=np.linalg.norm(sun);sh=np.clip((nrm*sun).sum(2),0,1)*.85+.2
col=np.dstack([.30+.1*forest*0,.38+0*h,.2+0*h]); 
def mix(c,t,w): return c*(1-w[...,None])+np.array(t)*w[...,None]
col=mix(col,(.10,.19,.11),forest); col=mix(col,(.42,.40,.38),sm(.75,1.1,slope)); col=mix(col,(.75,.68,.5),sm(4,1.5,h)); col=mix(col,(.92,.95,1),sm(560,680,h)*sm(1.5,.9,slope)); col=mix(col,(.5,.42,.3),path)
col=col*sh[...,None]*ao[...,None]*1.25; water=(h<0)|(inlake)|(inr&(rd<0)); col=np.where(water[...,None],np.array([.08,.24,.34])*(1-.5*np.clip(-h/60,0,1))[...,None],col)
Image.fromarray((np.clip(col,0,1)**.8*255).astype('u1')).resize((1400,1400),Image.LANCZOS).save('_tmp/map.png')
i0=lambda v:int((v+4096)/2)
Image.fromarray((np.clip(col[i0(-500):i0(1000),i0(0):i0(1500)],0,1)**.8*255).astype('u1')).resize((1000,1000)).save('_tmp/map_lake.png')
log('fim')
