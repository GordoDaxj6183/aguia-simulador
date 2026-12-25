"""Aguia-careca: malha com pele, ~3000 penas reais, 116 ossos. Frente=-Z, cima=+Y, direita=+X. Metros."""
import numpy as np
from meshlib import *
from scipy.interpolate import PchipInterpolator as PC
rg=np.random.default_rng(7)
F=Surf('feather');H=Surf('hard');E=Surf('eye')
bones=[];BI={}
def bone(name,o,B=None): BI[name]=len(bones); bones.append((name,np.asarray(o,float),np.eye(3) if B is None else np.asarray(B,float))); return BI[name]
S=np.diag([-1.,1,1])
# ---------- ossos do eixo ----------
bone('body',(0,0,0))
NZ=[-.150,-.180,-.210,-.240]
for i,z in enumerate(NZ): bone(f'neck{i+1}',(0,.0-.002*(3-i),z))
bone('head',(0,.012,-.268)); bone('jaw',(0,-.006,-.318))
bone('tail',(0,.008,.185))
TR=[]
for i in range(12):
    k=(i-5.5)/5.5; a=k*np.radians(30); B=rot((0,1,0),a); o=np.array([k*.030,.004+.0035*(1-abs(k))*1.0+.0009*((5.5-abs(i-5.5))),.195]); bone(f'tr{i}',o,B); TR.append((o,a,k))
# ---------- asa direita em repouso (aberta, plana) ----------
SH=np.array([.060,.040,-.105]); LH,LU,LM=.165,.205,.165
PH=np.radians([14,-16,8.])     # angulo de cada osso no plano da asa (positivo = pra tras)
di=lambda a:np.array([np.cos(a),0,np.sin(a)])
EL=SH+di(PH[0])*LH; WR=EL+di(PH[1])*LU; TI=WR+di(PH[2])*LM
fr=lambda a:np.c_[di(a),(0,1,0),np.cross(di(a),(0,1,0))]  # X=ao longo, Y=dorsal, Z=tras
arm={'hum':(SH,fr(PH[0])),'uln':(EL,fr(PH[1])),'han':(WR,fr(PH[2]))}
rem=[]  # (nome, osso pai, t, psi, L, larg, tipo)
PL=[.335,.350,.372,.402,.440,.482,.508,.512,.485,.425]
for i in range(10): t=(i+.4)/9.6; rem.append((f'p{i}','han',t**.92,np.radians(np.interp(i,[0,3,6,9],[74,57,36,13])),PL[i],.062,'p',i))
for i in range(14): t=1-(i+.35)/14; rem.append((f's{i}','uln',t,np.radians(np.interp(i,[0,13],[78,92])),np.interp(i,[0,6,13],[.322,.312,.292]),.064,'s',i))
for i in range(4): t=.92-i*.23; rem.append((f't{i}','hum',t,np.radians(94+i*1.5),[.272,.25,.225,.20][i],.066,'t',i))
def fbasis(psi,roll):
    z=di(psi); y=np.array([0,1.,0]); x=np.cross(y,z); R=rot(z,roll); return np.c_[R@x,R@y,z]
wing=[]
order=[r[0] for r in rem][::-1]
for (nm,par,t,psi,L,W,ty,i) in rem:
    o,B=arm[par]; ln=dict(hum=LH,uln=LU,han=LM)[par]
    lay={'p':-i*.0011,'s':(i+1)*.0009,'t':.0135+i*.001}[ty]   # internas por cima
    c=o+B@np.array([t*ln,lay-.002,.010]); wing.append((nm,c,fbasis(psi,np.radians(4.5)),par,t,psi,L,W,ty,i,lay))
GR=[('hum',.12),('hum',.45),('hum',.80),('uln',.10),('uln',.30),('uln',.50),('uln',.70),('uln',.90),('han',.18),('han',.48),('han',.82)]
GO=[arm[p][0]+arm[p][1][:,0]*t*dict(hum=LH,uln=LU,han=LM)[p] for p,t in GR]
for sd in 'RL':
    M=np.eye(3) if sd=='R' else S
    for g,o in enumerate(GO): bone(f'g{g}{sd}',M@o)
    for k,(o,B) in arm.items(): bone(k+sd,M@o,M@B@M)
    bone('alu'+sd,M@(WR+np.array([.004,.006,-.006])),M@fr(np.radians(28))@M)
    for w in wing: bone(w[0]+sd,M@w[1],M@w[2]@M)
# ---------- pernas ----------
HIP=np.array([.040,-.030,.050]);KNE=np.array([.054,-.070,-.035]);ANK=np.array([.050,-.198,.022]);FOT=np.array([.050,-.276,-.010])
def seg(a,b,up=(0,0,-1)): y=nz(a-b); z=np.asarray(up,float)*-1; z=nz(z-(z@y)*y); return np.c_[np.cross(y,z),y,z]  # Y aponta pro inicio do osso, -Z = frente
TOES=[('a',0.,[.033,.029],.036),('b',-33.,[.027,.023],.041),('c',31.,[.027,.025],.032),('d',180.,[.021,.015],.044)]  # meio, interno, externo, halux
for sd in 'RL':
    M=np.eye(3) if sd=='R' else S
    for nm,a,b in(('fem',HIP,KNE),('tib',KNE,ANK),('tar',ANK,FOT)): bone(nm+sd,M@a,M@seg(a,b)@M)
    bone('foo'+sd,M@FOT)
    for t,yaw,ph,cl in TOES:
        B=rot((0,1,0),np.radians(-yaw)); o=FOT+B@np.array([0,-.003,-.010]) if t!='d' else FOT+B@np.array([0,-.002,-.006])
        for j in range(3): bone(f't{t}{j}{sd}',M@o,M@B@M); o=o+B@np.array([0,0,-ph[j]]) if j<2 else o
# ---------- pena ----------
ATL={'body':0,'lanc':1,'down':2,'fl':3}
def feather(P,B,L,W,typ,col,edge,part,b,w=None,nl=4,nc=1,curl=.10,camb=.22,lift=0.,surfn=None,mixn=.35,flex=0.,side=0.,ruff=1.,wo=None,sweep=0.,prof=None,mir=False,emb=None,under=False):
    """P base, B colunas (x=lateral externa,y=dorsal,z=raque)."""
    v=np.linspace(0,1,nl+1)**(.85 if typ!='fl' else 1); cs=np.linspace(-1,1,2*nc+1)
    pr=np.ones_like(v) if prof is None else prof(v); wi=W if wo is None else wo[0]; wo_=W if wo is None else wo[1]
    X=np.where(cs[None]<0,wi*cs[None],wo_*cs[None])*.5*(pr[:,None] if prof is not None else 1); Z=np.repeat((v*L)[:,None],len(cs),1)
    Y=-camb*np.abs(cs[None])**1.7*W*.5-curl*L*(v[:,None]**2)+np.sin(lift)*L*(v[:,None]-.5*v[:,None]**2)
    X=X-sweep*L*v[:,None]**2; loc=np.stack([X*np.ones_like(Y),Y,Z],-1).reshape(-1,3)
    ny=np.stack([np.repeat(camb*1.5*np.sign(cs)[None]*np.abs(cs[None])**.7,len(v),0),np.ones_like(Y),2*curl*np.repeat(v[:,None],len(cs),1)],-1).reshape(-1,3)
    p=P+loc@B.T; n=nz(ny@B.T)
    if surfn is not None: n=nz(n*mixn+np.asarray(surfn)*(1-mixn))
    if under: n=-n
    k=ATL[typ]; uv=np.stack([(k+.5+.488*np.repeat(cs[None],len(v),0))/4,np.repeat(1-v[:,None]*.996-.002,len(cs),1)],-1).reshape(-1,2)
    r=rg.random(); vv=np.repeat(v[:,None],len(cs),1).ravel(); i=grid_idx(nl+1,2*nc+1)
    f=np.cross(p[i[:,1]]-p[i[:,0]],p[i[:,2]]-p[i[:,0]]); 
    if (f*n[i[:,0]]).sum()<0: i=i[:,[0,2,1]]
    F.add(p,i,n,uv,np.stack([vv,np.full_like(vv,r)],-1),np.r_[col,edge],np.stack([np.full_like(vv,part),flex*vv**2,np.full_like(vv,ruff),np.full_like(vv,side)],-1),b,w)
def both(fn):
    for sd in 'RL': fn(sd,np.eye(3) if sd=='R' else S)
DK=np.array([.178,.135,.104]);BR=np.array([.285,.208,.150]);LB=np.array([.30,.225,.16]);WH=np.array([.93,.925,.90]);WT=np.array([.90,.885,.84])
jit=lambda c,a=.13:np.clip(c*(1+rg.normal(0,a))*(1+rg.normal(0,.028 if np.mean(c)<.6 else .006,3)),0,1)
# ---------- rêmiges e coberteiras ----------
def wingside(sd,M):
    sg=1. if sd=='R' else -1.
    for nm,o,B,par,t,psi,L,W,ty,i,lay in wing:
        b=(BI[nm+sd],0,0,0); O=M@o; Bm=M@B      # x local espelhado junto
        c=jit(DK,.07); 
        if ty=='p':
            fing=np.interp(i,[3,5,9],[0,.42,.56]); pr=lambda v,f=fing:np.interp(v,[0,.05,.40,.58,.9,1],[.55,.9,1,1-f,.94-f,.80-f*.9])
            feather(O,Bm,L,.062,'fl',c,.10,2,b,nl=12,nc=1,curl=.045,camb=.10,wo=(.072,.034 if i>4 else .044),sweep=.10 if i>5 else .05,prof=pr,flex=1.+.12*i,side=sg)
        else: feather(O,Bm,L,W,'fl',c,.22,2,b,nl=8,nc=1,curl=.05,camb=.14,wo=(.070,.050),sweep=.04,prof=lambda v:np.interp(v,[0,.08,.6,1],[.6,.95,1,.96]),flex=.45,side=sg)
        # coberteiras presas na mesma pena: grandes, medias (cima) e grandes/medias (baixo)
        for lv,(kl,ww,up,dz,lf,ex) in enumerate([(.44 if ty!='p' else .36,.052,.0050,-.006,.02,.55),(.27 if ty!='p' else .22,.046,.0085,-.014,.05,.7),(.17,.040,.0118,-.020,.08,.75)]):
            Lc=L*kl if ty!='p' else .33*[.40,.26,.16][lv]*1.12
            feather(O+Bm@np.array([.004*rg.normal(),up,dz]),Bm@rot((0,1,0),rg.normal(0,.03)),Lc*rg.uniform(.95,1.06),ww,'body',jit(BR*(.86+.10*lv),.10),ex,2,b,nl=4,curl=.06,camb=.20,lift=lf,flex=.12,side=sg,ruff=.5)
        for lv,(kl,ww,up,dz,ex) in enumerate([(.36,.054,-.0055,-.004,.35),(.20,.046,-.0088,-.012,.45)]):
            Lc=(L if ty!='p' else .33)*kl; Bu=Bm@np.diag([1.,-1.,1.]); feather(O+Bm@np.array([.004*rg.normal(),up,dz]),Bu,Lc,ww,'body',jit(BR*.80+.02,.12),ex,2,b,nl=3,curl=.03,camb=.10,flex=.10,side=sg,ruff=.4)
    # braco: aerofolio + pequenas coberteiras
    J=[SH+np.array([-.03,-.004,0]),SH,EL,WR,TI]; 
    st=np.linspace(0,1,40); Lc=np.r_[0,np.cumsum([np.linalg.norm(b-a) for a,b in zip(J[:-1],J[1:])])]; 
    lead=np.array([SH+(-.03,0,-.030),SH+(.02,0,-.040),SH+(.09,0,-.052),EL+(.02,0,-.062),EL+(.10,0,-.040),WR+(0,0,-.016),WR+(.06,0,-.010),TI+(.0,0,-.004)]); bk=np.array([SH+(-.03,0,.05),SH+(.02,0,.045),SH+(.09,0,.038),EL+(.02,0,.024),EL+(.10,0,.022),WR+(0,0,.022),WR+(.06,0,.016),TI+(.0,0,.006)])
    u=np.linspace(0,1,8); fl=PC(u,lead,axis=0);fb=PC(u,bk,axis=0); th=PC(u,[.026,.026,.022,.017,.014,.012,.008,.003])
    q=np.linspace(0,1,30); ch=np.linspace(0,2*np.pi,18,endpoint=False)
    def sk(p):  # pesos do braco (na pose de repouso, lado direito)
        x=p[...,0]; e=sm(EL[0]-.03,EL[0]+.03,x);w_=sm(WR[0]-.02,WR[0]+.02,x);bd=sm(SH[0]+.03,SH[0]-.02,x)
        W=np.stack([bd,(1-bd)*(1-e),(1-bd)*e*(1-w_),(1-bd)*w_],-1); return W
    bb=(BI['body'],BI['hum'+sd],BI['uln'+sd],BI['han'+sd])
    def srf(a,c):  # c: 0 bordo de ataque(cima)...; angulo
        l,b_=fl(a),fb(a); xc=.5-.5*np.cos(c); y=th(a)*np.sin(c)*(1-.45*xc)*np.where(np.sin(c)>0,1,.55)+.25*th(a); return l+(b_-l)*xc[...,None]+np.stack([0*y,y,0*y],-1)
    A,C=np.meshgrid(q,ch,indexing='ij'); p=srf(A.ravel(),C.ravel()); i=grid_idx(30,18,wrap=True); n=normals(p,i); 
    if n[(np.sin(C.ravel())>.7)][:,1].mean()<0: i=i[:,[0,2,1]];n=-n
    if sd=='L': i=i[:,[0,2,1]]
    H.add((p-n*.0035)@M.T,i,n@M.T,c=np.r_[DK*1.1,0.],b=bb,w=sk(p))
    for up in(1,0):
        rows=[.003,.05,.12,.20,.28,.37,.46,.55,.64] if up else [.01,.07,.17,.29,.41,.53]
        for r,xc in enumerate(rows):
            nn=int((34 if up else 26)*np.interp(xc,[0,.06,.16],[1.7,1.35,1.])); 
            for j in range(nn):
                a=np.clip((j+.5*(r&1)+rg.uniform(-.2,.2))/nn,0.0,.985); an=np.arccos(1-2*xc); an=an if up else 2*np.pi-an
                P=srf(np.array([a]),np.array([an]))[0]; e=1e-3; T1=nz(srf(np.array([min(a+e,1)]),np.array([an]))[0]-srf(np.array([max(a-e,0)]),np.array([an]))[0]); T2=nz(srf(np.array([a]),np.array([an+(.02 if up else -.02)]))[0]-P); N_=nz(np.cross(T2,T1)); N_=N_ if (N_[1]>0)==bool(up) else -N_
                z=nz(T2+T1*(.10+.42*sm(.55,1,a))+rg.normal(0,.04,3)); z=nz(z-(z@N_)*N_); x=np.cross(N_,z); l=np.interp(xc,[0,.7],[.026,.052])*np.interp(a,[0,.7,1],[1.1,1,.62])
                Bf=np.c_[x,N_,z]; g_=int(np.argmin([np.hypot(P[0]-o[0],(P[2]-o[2])*.35) for o in GO])); c=jit(BR*(1.06-.25*(a>.72)) if up else BR*.86,.14); fr_=np.interp(xc,[0,.06,.16],[.52,.68,1.]); l*=fr_; feather(M@(P-N_*.001),M@Bf,l*rg.uniform(.9,1.12),l*.66,'body',c,.95 if up else .55,2,(BI[f'g{g_}{sd}'],0,0,0),None,nl=3,curl=.16,camb=.24,lift=.16*fr_,surfn=M@N_,mixn=.4,ruff=.6,side=sg)
    for k,(l,x0) in enumerate([(.115,.0),(.092,.012),(.07,.022)]): 
        B=fr(np.radians(28))@np.c_[(0,0,-1),(0,1,0),(1,0,0)]; B=np.c_[-B[:,0],B[:,1],B[:,2]]; B=np.c_[np.cross(B[:,1],B[:,2]),B[:,1],B[:,2]]
        feather(M@(WR+np.array([.004+x0,.0095+.002*k,-.006])),M@B,l,.026,'fl',jit(DK*1.05,.05),.2,2,(BI['alu'+sd],0,0,0),nl=5,curl=.08,camb=.12,sweep=0,flex=.2,side=sg)
both(wingside)
# ---------- corpo (secoes) ----------
SEC=np.array([ # z, yc, meia-largura, cima, baixo
[-.340,.008,.0135,.0150,.0150],[-.332,.011,.0195,.0205,.0195],[-.318,.0135,.0265,.0258,.0245],[-.300,.014,.0310,.0285,.0290],[-.280,.012,.0332,.0290,.0325],[-.255,.007,.0345,.0290,.0350],[-.225,.002,.0400,.0340,.0410],[-.190,-.003,.0520,.0430,.0530],[-.150,-.008,.0690,.0530,.0760],[-.100,-.011,.0820,.0600,.0950],[-.040,-.012,.0850,.0620,.0980],[.030,-.010,.0780,.0570,.0860],[.090,-.004,.0600,.0470,.0560],[.140,.002,.0440,.0345,.0385],[.185,.006,.0290,.0210,.0250],[.215,.008,.0160,.0110,.0150]])
fS=PC(SEC[:,0],SEC[:,1:],axis=0)
def bsurf(z,th):
    yc,a,ut,ub=np.moveaxis(fS(z),-1,0); s,c=np.sin(th),np.cos(th); hd=np.exp(-((z+.302)/.026)**2)
    # cabeca: topo mais plano, arcada acima do olho e bochecha recolhida
    r=1+hd*(.10*np.exp(-((np.abs(np.abs(th)-1.02))/.20)**2)-.10*np.exp(-((np.abs(th)-1.55)/.26)**2)-.06*np.exp(-(th/.5)**2))
    return np.stack([a*s*r,yc+np.where(c>0,ut,ub)*c*r,z*np.ones_like(th)],-1)
def bw(p):
    """pesos ao longo de pescoco"""
    z=p[...,2]; js=[-.135,-.165,-.195,-.225,-.254]; w=[]; prev=np.ones_like(z)
    for j in js: k=sm(j+.018,j-.018,z); w.append(k)
    W=[1-w[0],w[0]-w[1],w[1]-w[2],w[2]-w[3],w[3]-w[4],w[4]]; ids=[BI['body'],BI['neck1'],BI['neck2'],BI['neck3'],BI['neck4'],BI['head']]
    W=np.stack(W,-1); o=np.argsort(-W,-1)[...,:4]; return np.array(ids)[o],np.take_along_axis(W,o,-1)
zz=np.r_[np.linspace(-.340,-.25,26),np.linspace(-.24,.215,40)]; tt=np.linspace(-np.pi,np.pi,48,endpoint=False); A,C=np.meshgrid(zz,tt,indexing='ij'); p=bsurf(A.ravel(),C.ravel()); i=grid_idx(len(zz),48,wrap=True); n=normals(p,i)
if (n*(p-np.array([0,0,0])*0)*np.array([1,0,0])).sum()<0: i=i[:,[0,2,1]];n=-n
b_,w_=bw(p); wh=sm(-.150,-.175,p[:,2])[:,None]; tw=sm(.12,.15,p[:,2])[:,None]; cc=BR*.75*(1-np.maximum(wh,tw))+WH*.86*np.maximum(wh,tw)
ey=np.exp(-(((p[:,2]+.317)/.015)**2+((p[:,1]-.0165)/.012)**2))[:,None]*sm(.012,.02,np.abs(p[:,0]))[:,None]; fc=sm(-.322,-.333,p[:,2])[:,None]; cc=cc*(1-fc)+np.array([.78,.70,.42])*fc; cc=cc*(1-ey*.9)+np.array([.42,.38,.27])*ey*.9
ins=np.interp(p[:,2],[-.336,-.325,-.28,-.20,-.10],[0,.0012,.0030,.0050,.0075])*(1-.8*ey[:,0]); p=p-n*ins[:,None]
H.add(p,i,n,c=np.c_[cc,np.zeros(len(p))],k=np.c_[(p[:,2]<-.262)*1.,np.zeros((len(p),3))],b=b_,w=w_)
arcz=np.linspace(-.337,.212,900); arc=np.r_[0,np.cumsum(np.linalg.norm(np.diff(bsurf(arcz,np.full(900,1.3)),axis=0),axis=1))]
sz=PC(SEC[:,0],np.interp(SEC[:,0],[-.34,-.325,-.30,-.265,-.225,-.17,-.12,-.03,.08,.16,.215],[.0085,.011,.016,.027,.040,.054,.056,.060,.062,.070,.078]))
s_=0.0; row=0; cnt=0
EYE=np.array([.0258,.0168,-.3175])
while True:
    z=np.interp(s_,arc,arcz); 
    if s_>=arc[-1]-.002: break
    L=float(sz(z)); head=z<-.262; wd=L*np.interp(z,[-.33,-.27,-.2,-.15,-.05],[.62,.50,.46,.52,.64]); per=np.pi*(fS(z)[1]+.5*(fS(z)[2]+fS(z)[3])); nn=max(8,int(per/(wd*.56)))
    for j in range(nn):
        th=(j+.5*(row&1)+rg.uniform(-.22,.22))/nn*2*np.pi-np.pi; zj=np.clip(z+rg.uniform(-.25,.25)*L*.25,-.338,.213); P=bsurf(np.array([zj]),np.array([th]))[0]
        ae=abs(th)
        if np.linalg.norm((np.abs(P)*[1,1,-1]*[1,np.sign(P[1]),1]-EYE)*[0.7,1.25,.95])<.0118: continue
        if zj<-.326 and P[1]<.004: continue
        e=1.5e-3; T=nz(bsurf(np.array([min(zj+e,.2149)]),np.array([th]))[0]-bsurf(np.array([zj-e]),np.array([th]))[0]); U=nz(bsurf(np.array([zj]),np.array([th+.01]))[0]-bsurf(np.array([zj]),np.array([th-.01]))[0]); Nn=nz(np.cross(T,U)); Nn=Nn if Nn@(P-np.array([0,float(fS(zj)[0]),zj]))>0 else -Nn
        z_=nz(T+U*rg.normal(0,.07)); z_=nz(z_-(z_@Nn)*Nn); x_=np.cross(Nn,z_); bn=np.r_[-1]; lim=-.158-.012*np.cos(th)+rg.normal(0,.007)
        white=zj<lim; tl=zj>.135+rg.normal(0,.006)
        if white: c=jit(WH*np.interp(zj,[-.33,-.24],[.99,1]),.03); ty='lanc' if zj<-.18 or rg.random()<.5 else 'body'; ed=.0
        elif tl: c=jit(WT,.03); ty='body'; ed=0.
        else: c=jit(BR*np.interp(np.cos(th),[-1,-.2,1],[.88,.96,1.06])*np.interp(zj,[-.16,-.10],[.9,1]),.15); ty='body' if zj>-.13 else 'lanc'; ed=np.interp(np.cos(th),[-1,0,1],[.75,.9,1.])
        lf=np.interp(zj,[-.33,-.27,-.2,0,.2],[.09,.13,.18,.18,.10]); b_,w_=bw(P); feather(P+Nn*.0004,np.c_[x_,Nn,z_],L*rg.uniform(.9,1.14),wd*(1.12 if ty=='body' else 1.35),ty,c,ed,1 if zj<-.262 else 0,b_,w_,nl=3 if head else 4,curl=.09,camb=.13 if head else .20,lift=lf,surfn=Nn,mixn=.40 if not white else .28,ruff=1.); cnt+=1
    s_+=L*np.interp(z,[-.33,-.26,0],[.26,.23,.25]); row+=1
print('penas de contorno',cnt)
# escapulares: cobrem a junta do ombro
def scap(sd,M):
    for r in range(4):
        for j in range(7):
            P=np.array([.040+.012*r,.052-.004*r+.004*(j<3),-.085+.026*j+.006*(r&1)]); Nn=nz(np.array([.18+.12*r,1,0.])); z_=nz(np.array([.10+.05*r+rg.normal(0,.05),-.06,1])); z_=nz(z_-(z_@Nn)*Nn); w0=.03+.03*r
            feather(M@P,M@np.c_[np.cross(Nn,z_),Nn,z_],rg.uniform(.075,.098),.046,'body',jit(BR*1.05,.14),1.,0,(BI['body'],BI['hum'+sd],0,0),(1-w0,w0,0,0),nl=4,curl=.12,camb=.26,lift=.10,surfn=M@Nn,mixn=.45,ruff=.8)
both(scap)
# ---------- cauda ----------
for i,(o,a,k) in enumerate(TR):
    B=rot((0,1,0),a)@rot((0,0,1),-k*.10); ii=abs(i-5.5)
    feather(o,B,.292-.010*ii*.6,.066,'fl',jit(WT,.02),.05,3,(BI[f'tr{i}'],0,0,0),nl=8,curl=.02,camb=.10,wo=(.062,.062),prof=lambda v:np.interp(v,[0,.12,.7,1],[.55,.8,1,.95]),flex=.35,side=0)
    for up in(1,-1): feather(o+np.array([0,.005*up,-.012]),B@np.diag([1.,up,1.]),.118 if up>0 else .13,.052,'body',jit(WT,.03),0,3,(BI[f'tr{i}'],BI['tail'],0,0),(.5,.5,0,0),nl=4,curl=.04,camb=.2,lift=.06,ruff=.6)
# ---------- pernas emplumadas ----------
def legs(sd,M):
    prof=PC([0,.18,.42,.7,.9,1],[.042,.046,.038,.025,.0150,.0105]); d=ANK-KNE; Bs=seg(KNE,ANK); ax=nz(d)
    tt=np.linspace(-.12,1,14); path=KNE+d*tt[:,None]; p,i,n,uv=tube(path,prof(np.clip(tt,0,1))*np.interp(tt,[0,.8,1],[.84,.84,.95]),12,up=(0,0,-1)); b=(BI['tib'+sd],BI['body'],0,0); wt=lambda p:np.stack([sm(-.15,.22,(p-KNE)@ax/np.linalg.norm(d)),1-sm(-.15,.22,(p-KNE)@ax/np.linalg.norm(d)),0*p[...,0],0*p[...,0]],-1)
    H.add(p@M.T,i if sd=='R' else i[:,[0,2,1]],n@M.T,c=np.r_[BR*.7,0],b=b,w=wt(p))
    for r in range(13):
        t=-.10+r*.080; R=float(prof(np.clip(t,0,1))); nn=max(9,int(2*np.pi*R/.0135))
        for j in range(nn):
            a=(j+.5*(r&1)+rg.uniform(-.2,.2))/nn*2*np.pi; Nn=Bs[:,0]*np.cos(a)+Bs[:,2]*np.sin(a); P=KNE+d*t+Nn*R; z_=nz(ax-Nn*.10+rg.normal(0,.05,3)); z_=nz(z_-(z_@Nn)*Nn); l=np.interp(t,[0,1],[.056,.034]); feather(M@P,M@np.c_[np.cross(Nn,z_),Nn,z_],l*rg.uniform(.9,1.15),l*.52,'body' if rg.random()<.6 else 'down',jit(BR*.92,.14),.8,0,b,wt(P),nl=3,curl=.02,camb=.28,lift=.13,surfn=M@Nn,mixn=.4,ruff=1.)
    YL=np.array([.93,.68,.16]); q=lambda i:i if sd=='R' else i[:,[0,2,1]]
    # tarso com escudos
    k=26; t=np.linspace(0,1,k); path=ANK+(FOT-ANK)*t[:,None]; rr=np.interp(t,[0,.12,.5,.85,1],[.0088,.0085,.0072,.0080,.0100]); rr=rr*(1+.045*np.cos(t*k*np.pi)); p,i,n,uv=tube(path,rr*.92,12,up=(0,0,-1),ry=rr*1.08); H.add(p@M.T,q(i),n@M.T,uv=uv*[1,60],c=np.r_[YL,.45],b=(BI['tar'+sd],0,0,0))
    # palma
    A,C=np.meshgrid(np.linspace(0,np.pi,9),np.linspace(0,2*np.pi,14,endpoint=False),indexing='ij'); s_=np.stack([np.sin(A)*np.cos(C)*.0125,np.cos(A)*.0088-.003,np.sin(A)*np.sin(C)*.0150],-1).reshape(-1,3); p=FOT+s_; i=grid_idx(9,14,wrap=True); n=nz(s_/[.0125,.0088,.015]); f=np.cross(p[i[:,1]]-p[i[:,0]],p[i[:,2]]-p[i[:,0]]); i=i[:,[0,2,1]] if (f*n[i[:,0]]).sum()<0 else i; H.add(p@M.T,q(i),n@M.T,uv=np.c_[C.ravel(),A.ravel()*8],c=np.r_[YL,.45],b=(BI['foo'+sd],0,0,0))
    for tn,yaw,ph,cl in TOES:
        B=rot((0,1,0),np.radians(-yaw)); o=FOT+B@np.array([0,-.003,-.010]) if tn!='d' else FOT+B@np.array([0,-.002,-.006]); tot=sum(ph); k=30; t=np.linspace(0,1,k); r0=.0072 if tn!='d' else .0078; j1=ph[0]/tot
        rr=r0*np.interp(t,[0,.25,j1,(1+j1)/2,.93,1],[1,.96,.90,.86,.90,.74])*(1+.05*np.cos(t*k*np.pi*.96)); pad=1+.22*np.exp(-((t-j1*.92)/.10)**2)+.20*np.exp(-((t-.92)/.08)**2)+.12*np.exp(-((t-j1*.4)/.12)**2)
        path=np.c_[np.zeros(k),-.0006*np.ones(k),-t*tot]; p,i,n,uv=tube(path,rr,12,up=(0,1,0)); 
        m=np.repeat(pad,12); m=np.r_[m,1,1]; dn=n[:,1]<-.05; p[:,1]=np.where(dn,p[:,1]*m,p[:,1]); jj=sm(j1-.10,j1+.10,np.r_[np.repeat(t,12),0,1]); b=(BI[f't{tn}0{sd}'],BI[f't{tn}1{sd}'],0,0)
        cl_=np.where(dn[:,None],np.array([.80,.62,.24]),YL); H.add((o+p@B.T)@M.T,q(i),n@B.T@M.T,uv=uv*[1,150],c=np.c_[cl_,np.full(len(p),.42)],b=b,w=np.stack([1-jj,jj,0*jj,0*jj],-1))
        # garra curva
        k=14;t=np.linspace(0,1,k); an=t*np.radians(108); R=cl/np.radians(108); path=np.c_[np.zeros(k),-(R-R*np.cos(an))+.0008,-tot+.003-R*np.sin(an)]; rr=.0058*(cl/.04)*(1-t)**.72+.00022; p,i,n,uv=tube(path,rr*.78,10,up=(0,1,0),ry=rr*1.1); H.add((o+p@B.T)@M.T,q(i),n@B.T@M.T,uv=uv,c=np.r_[.055,.050,.050,.92],b=(BI[f't{tn}2{sd}'],0,0,0))
both(legs)
# ---------- bico ----------
def beak():
    k=30;t=np.linspace(0,1,k)
    top=PC([0,.18,.40,.62,.80,.92,1],np.array([[.0245,-.3295],[.0268,-.3420],[.0255,-.3580],[.0195,-.3725],[.0080,-.3835],[-.0060,-.3872],[-.0165,-.3858]]),axis=0)(t)
    bot=PC([0,.18,.40,.62,.80,.92,1],np.array([[-.0045,-.3180],[-.0052,-.3350],[-.0050,-.3490],[-.0052,-.3610],[-.0072,-.3715],[-.0125,-.3790],[-.0168,-.3850]]),axis=0)(t)
    wd=np.interp(t,[0,.18,.4,.62,.8,.92,1],[.0165,.0140,.0118,.0092,.0062,.0034,.0008]); a=np.linspace(0,2*np.pi,20,endpoint=False); c,s=np.cos(a),np.sin(a)
    mid=(top+bot)/2;hf=(top-bot)/2; sh=np.sign(c)*np.abs(c)**.85; ww=np.abs(s)**.9*np.sign(s)*(1-.28*np.clip(c,0,1)**1.5)
    p=np.stack([wd[:,None]*ww,mid[:,:1]+hf[:,:1]*sh,mid[:,1:]+hf[:,1:]*sh],-1).reshape(-1,3); p=np.r_[p,[[0,top[-1,0],top[-1,1]-.0004]]]; i=np.r_[grid_idx(k,20,wrap=True),np.stack([np.arange(20)+(k-1)*20,np.full(20,k*20),(np.arange(20)+1)%20+(k-1)*20],-1)]
    n=normals(p,i); i,n=(i[:,[0,2,1]],-n) if n[(k//2)*20][1]<0 else (i,n); tt=np.r_[np.repeat(t,20),1.]; cere=sm(.235,.205,tt)[:,None]; col=np.array([.965,.72,.16])*(1-cere)+np.array([.97,.80,.30])*cere; col=col*(1-.18*sm(.75,1,tt)[:,None])
    bump=.0011*sm(.25,.21,tt)*sm(0,.05,tt); p=p+n*bump[:,None]; g=np.where((((tt-.165)/.030)**2+((np.r_[np.tile(c,k),0]-.12)/.17)**2<1)&(np.abs(p[:,0])>.004),1.,0.)[:,None]; col=col*(1-.86*g)
    H.add(p,i,n,uv=np.c_[tt*3,np.r_[np.tile(a,k),0]],c=np.c_[col,np.full(len(p),.72)],k=np.c_[np.full(len(p),4.),np.zeros((len(p),3))],b=(BI['head'],0,0,0))
    k=18;t=np.linspace(0,1,k); top=PC([0,.4,.8,1],np.array([[-.0036,-.3170],[-.0040,-.3440],[-.0046,-.3625],[-.0074,-.3712]]),axis=0)(t); bot=PC([0,.4,.8,1],np.array([[-.0165,-.3180],[-.0172,-.3430],[-.0145,-.3620],[-.0100,-.3715]]),axis=0)(t); wd=np.interp(t,[0,.4,.8,1],[.0150,.0112,.0070,.0015])
    mid=(top+bot)/2;hf=(top-bot)/2; p=np.stack([wd[:,None]*ww,mid[:,:1]+hf[:,:1]*sh,mid[:,1:]+hf[:,1:]*sh],-1).reshape(-1,3); i=grid_idx(k,20,wrap=True); n=normals(p,i); i,n=(i[:,[0,2,1]],-n) if n[(k//2)*20][1]<0 else (i,n); H.add(p,i,n,c=(.95,.71,.18,.65),k=(4,0,0,0),b=(BI['jaw'],0,0,0))
    # boca por dentro e lingua
    p=np.array([[-.012,-.0062,-.318],[.012,-.0062,-.318],[.007,-.0072,-.352],[-.007,-.0072,-.352],[-.012,-.0052,-.316],[.012,-.0052,-.316],[.007,-.0056,-.356],[-.007,-.0056,-.356]]); H.add(p[:4],[[0,1,2],[0,2,3]],np.tile([0,1.,0],(4,1)),c=(.55,.20,.19,.4),k=(4,0,0,0),b=(BI['jaw'],0,0,0)); H.add(p[4:],[[0,2,1],[0,3,2]],np.tile([0,-1.,0],(4,1)),c=(.50,.18,.17,.4),k=(4,0,0,0),b=(BI['head'],0,0,0))
    pt=np.c_[np.zeros(9),-.0068+.0016*np.sin(np.linspace(0,np.pi,9)),np.linspace(-.320,-.353,9)]; p,i,n,uv=tube(pt,np.interp(np.arange(9),[0,6,8],[.0048,.0036,.0008]),8,ry=np.interp(np.arange(9),[0,6,8],[.0022,.0018,.0005])); H.add(p,i,n,c=(.78,.36,.34,.55),k=(4,0,0,0),b=(BI['jaw'],0,0,0))
    def gape(sd,M):  # comissura amarela ate embaixo do olho
        pt=np.array([[.0128,-.0050,-.338],[.0158,-.0052,-.328],[.0196,-.0046,-.317],[.0226,-.0030,-.308]]); p,i,n,uv=tube(PC([0,1,2,3],pt,axis=0)(np.linspace(0,3,10)),np.interp(np.arange(10),[0,7,9],[.0022,.0020,.0010]),7); H.add(p@M.T,i if sd=='R' else i[:,[0,2,1]],n@M.T,c=(.95,.76,.26,.5),k=(4,0,0,0),b=(BI['head'],0,0,0))
        # olho
        A,C=np.meshgrid(np.linspace(0,np.pi,17),np.linspace(0,2*np.pi,24,endpoint=False),indexing='ij'); dr=nz(np.array([.84,-.02,-.54])); u=nz(np.cross((0,1,0),dr)); v=np.cross(dr,u); d_=(np.sin(A)*np.cos(C))[...,None]*u+(np.sin(A)*np.sin(C))[...,None]*v+np.cos(A)[...,None]*dr; r=.0084*(1+.06*np.exp(-(A/.55)**2)); p=(EYE-dr*.0046+np.array([0,-.0010,0])+d_*r[...,None]).reshape(-1,3); n=d_.reshape(-1,3); i=grid_idx(17,24,wrap=True); f=np.cross(p[i[:,1]]-p[i[:,0]],p[i[:,2]]-p[i[:,0]]); i=i[:,[0,2,1]] if (f*n[i[:,0]]).sum()<0 else i; E.add(p@M.T,i if sd=='R' else i[:,[0,2,1]],n@M.T,uv=np.c_[(np.sin(A)*np.cos(C)).ravel()*np.where(A.ravel()<1.6,1,9),(np.sin(A)*np.sin(C)).ravel()*np.where(A.ravel()<1.6,1,9)],c=(1,1,1,1),k=(1,0,0,0),b=(BI['head'],0,0,0))
        a=np.linspace(0,2*np.pi,25); cc_=EYE-dr*.0004+np.array([0,-.0010,0]); pt=cc_+(np.cos(a)[:,None]*u*1.12+np.sin(a)[:,None]*v)*.0070+dr*(-.0010*np.cos(a)**2)[:,None]; p,i,n,uv=tube(pt,.00135,7,up=dr,cap=False); H.add(p@M.T,i if sd=='R' else i[:,[0,2,1]],n@M.T,c=(.34,.29,.20,.25),k=(1,0,0,0),b=(BI['head'],0,0,0))
        # arcada supraorbital: aba ossea que da o olhar bravo
        k=14; t=np.linspace(0,1,k); cx=PC([0,.3,.65,1],np.array([[.0125,.0205,-.3370],[.0222,.0262,-.3275],[.0278,.0268,-.3135],[.0280,.0215,-.3000]]),axis=0)(t); p,i,n,uv=tube(cx,np.interp(t,[0,.25,.7,1],[.0020,.0056,.0060,.0020]),8,up=(0,1,0),ry=np.interp(t,[0,.25,.7,1],[.0014,.0026,.0028,.0014])); H.add(p@M.T,i if sd=='R' else i[:,[0,2,1]],n@M.T,c=(.86,.84,.74,.10),k=(1,0,0,0),b=(BI['head'],0,0,0))
        for j in range(46):
            q=rg.random(); P=PC([0,.3,.65,1],np.array([[.0125,.0218,-.3375],[.0235,.0286,-.3275],[.0296,.0294,-.3135],[.0290,.0236,-.3000]]),axis=0)(q)+rg.normal(0,.0012,3); Nn=nz(np.array([.55,.85,-.1])); z_=nz(np.array([.10,-.02,1.])+rg.normal(0,.08,3)); z_=nz(z_-(z_@Nn)*Nn); feather(M@P,M@np.c_[np.cross(Nn,z_),Nn,z_],rg.uniform(.011,.017),.0082,'lanc',jit(WH,.03),0,1,(BI['head'],0,0,0),nl=2,curl=.06,camb=.2,lift=.05,surfn=M@Nn,mixn=.25)
    both(gape)
beak()
ex=dict(bones=[dict(n=n,o=[round(float(x),6) for x in o],b=[round(float(x),6) for x in B.T.ravel()]) for n,o,B in bones],grp=[dict(par=p,t=t) for p,t in GR],
 wing=[dict(n=w[0],par=w[3],t=float(w[4]),psi=float(w[5]),lay=float(w[10]),ty=w[8],i=w[9]) for w in wing],sh=SH.tolist(),len=[LH,LU,LM],ph=PH.tolist(),
 leg=dict(hip=HIP.tolist(),knee=KNE.tolist(),ank=ANK.tolist(),foot=FOT.tolist()),toes=[dict(n=a,yaw=b,ph=c,claw=d) for a,b,c,d in TOES],eye=EYE.tolist())
print('ossos',len(bones)); write('eagle',[F,H,E],ex,skin=True,custom=True,uv2=True)
