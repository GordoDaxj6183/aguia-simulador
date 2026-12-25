"""Arvores (LOD0/LOD1), rochas, ninho, casas, farol, barcos, cais, etc."""
import numpy as np, sys
from meshlib import *
from scipy import ndimage as ndi
R=np.random.default_rng(11)
# ============ ARVORES ============  CUSTOM/COLOR: rgb tom, a = balanco
def card(S,o,d,up,L,W,sg=(2,2),droop=.25,fold=.18,tone=1.,nrm=None,sway=1.,uvw=None):
    """cartao de folhagem ao longo de d, com queda e dobra central"""
    d=nz(d); up=nz(np.asarray(up)-d*(np.asarray(up)@d)); s=np.cross(d,up); a,b=sg; v=np.linspace(0,1,a+1); u=np.linspace(-1,1,b+1)
    V,U=np.meshgrid(v,u,indexing='ij'); P=o+d*(V[...,None]*L)+s*(U[...,None]*W*.5)-np.array([0,1,0])*(droop*L*V**2)[...,None]-up*(fold*W*np.abs(U)*.5)[...,None]
    n=np.broadcast_to(up,P.shape) if nrm is None else nrm(P)
    uv=np.stack([U*.5+.5,1-V],-1); S.add(P.reshape(-1,3),grid_idx(a+1,b+1),np.asarray(n).reshape(-1,3),uv.reshape(-1,2),c=np.c_[np.tile(np.array([tone,tone,tone]),((a+1)*(b+1),1)),(sway*V).ravel()])
def conifer(name,H,rb,rt,dens,droopf,base,lod):
    T=Surf('bark');Lf=Surf('leaf'); sg=[9,5][lod]; h=np.linspace(0,1,[9,4][lod]); lean=np.c_[.12*np.sin(h*4),h*H,.10*np.cos(h*3)-.10]
    p,i,n,uv=tube(lean,np.interp(h,[0,.03,.10,1],[rt*1.55,rt*1.12,rt*.92,.02]),sg,up=(1,0,0)); T.add(p,i,n,uv*[3,.45],c=np.c_[np.ones((len(p),3)),np.zeros(len(p))])
    rr=np.random.default_rng(int(H*10)); k=int(dens*[1,.36][lod]); 
    prof=lambda t:rb*np.clip((1-t),0,1)**.80*np.interp(t,[0,base,base+.10,base+.2,1],[.2,.45,.82,1,1])
    for j in range(k):
        t=base+(1-base)*((j+.5)/k)**.92; t=min(t,.985); a=j*2.39996+rr.normal(0,.25); L=prof(t)*rr.uniform(.82,1.15)+.35; W=L*rr.uniform(.62,.80)*[1,1.55][lod]; el=np.interp(t,[base,.5,1],[-.28,-.05,.75])+rr.normal(0,.07); o=np.array([np.interp(t*H,lean[:,1],lean[:,0]),t*H,np.interp(t*H,lean[:,1],lean[:,2])]); d=np.array([np.cos(a)*np.cos(el),np.sin(el),np.sin(a)*np.cos(el)])
        c0=np.array([0,t*H-L*.55,0]); nf=lambda P,c0=c0:nz(nz(P-c0)*[1,.8,1]+np.array([0,.45,0]))
        card(Lf,o,d,(0,1,0),L,W,(2,2) if lod==0 else (1,2),droopf,.30,rr.uniform(.78,1.16)*np.interp(t,[0,1],[.80,1.12]),nf)
        if lod==0 and L>1.3 and j%2==0: card(Lf,o+d*L*.12,d+np.array([0,-.32,0]),np.cross(d,(0,1,0))*rr.choice([-1,1])*.8+np.array([0,.6,0]),L*.82,W*.75,(2,1),droopf,.1,rr.uniform(.66,.9),nf)
    for a in ([0,1.57] if lod==0 else [0.]): card(Lf,np.array([0,H*.93,0]),np.array([0,1,0.]),(np.cos(a),0,np.sin(a)),H*.075,H*.045,(1,2),0,.1,1.05)
    write(name+['0','1'][lod],[T,Lf]); return T,Lf
def broad(lod):
    T=Surf('bark');Lf=Surf('leaf2'); rr=np.random.default_rng(3); H=11.; h=np.linspace(0,1,6); tr=np.c_[.3*np.sin(h*2.2),h*6.2,.22*np.sin(h*3)]
    p,i,n,uv=tube(tr,np.interp(h,[0,.06,1],[.36,.23,.11]),[8,5][lod],up=(1,0,0)); T.add(p,i,n,uv*[2,.5],c=np.c_[np.full((len(p),3),1.35),np.zeros(len(p))]); C=[]
    for j in range(9):
        a=j*2.4; o=tr[3+(j%3)]; e=np.array([np.cos(a)*rr.uniform(1.6,3.1),rr.uniform(5.2,9.6),np.sin(a)*rr.uniform(1.6,3.1)]); m=(o+e)/2+[0,-.5,0]; q=np.linspace(0,1,5)[:,None]; pt=o*(1-q)**2+2*m*q*(1-q)+e*q*q; C.append(e)
        if lod==0: p,i,n,uv=tube(pt,np.linspace(.10,.03,5),5,up=(1,0,0)); T.add(p,i,n,uv*[1,.5],c=np.c_[np.full((len(p),3),1.35),np.zeros(len(p))])
    C.append(np.array([.2,9.2,.1])); cen=np.array([0,6.6,0]); nf=lambda P:nz(nz(P-cen)+np.array([0,.25,0]))
    for j in range([84,26][lod]):
        c=C[j%len(C)]; q=c+rr.normal(0,1,3)*[.95,.75,.95]; s=rr.uniform(1.5,2.3)*[1,1.65][lod]; d=nz(nz(q-cen)+rr.normal(0,.5,3)); card(Lf,q-d*s*.5,d,rr.normal(0,1,3),s,s,(1,1),.08,.12,rr.uniform(.75,1.2)*np.interp(q[1],[4,10],[.8,1.12]),nf)
    write('broad'+str(lod),[T,Lf])
def snag():
    T=Surf('bark'); rr=np.random.default_rng(9); H=17.; h=np.linspace(0,1,12); tr=np.c_[.5*np.sin(h*2.5),h*H,.3*np.sin(h*4)]; p,i,n,uv=tube(tr,np.interp(h,[0,.04,.9,1],[.62,.42,.13,.10]),9,up=(1,0,0)); T.add(p,i,n,uv*[3,.4],c=np.c_[np.full((len(p),3),[1.75,1.7,1.68]),np.zeros(len(p))])
    for j in range(15):
        t=rr.uniform(.34,.97); a=j*2.4; o=np.array([np.interp(t,h,tr[:,k]) for k in range(3)]); L=rr.uniform(.6,2.9)*(1.25-t); d=np.array([np.cos(a),rr.uniform(-.05,.45),np.sin(a)]); q=np.linspace(0,1,5)[:,None]; pt=o+d*q*L+np.array([0,.25*L,0])*q**2+rr.normal(0,.04,(5,3))*q; p,i,n,uv=tube(pt,np.linspace(.085,.02,5),5,up=(0,1,.1)); T.add(p,i,n,uv*[1,.4],c=np.c_[np.full((len(p),3),[1.75,1.7,1.68]),np.zeros(len(p))])
    write('snag0',[T]); write('snag1',[T])
# ============ ROCHAS ============
def ico(sub):
    t=(1+5**.5)/2; v=nz([[-1,t,0],[1,t,0],[-1,-t,0],[1,-t,0],[0,-1,t],[0,1,t],[0,-1,-t],[0,1,-t],[t,0,-1],[t,0,1],[-t,0,-1],[-t,0,1]]); f=np.array([[0,11,5],[0,5,1],[0,1,7],[0,7,10],[0,10,11],[1,5,9],[5,11,4],[11,10,2],[10,7,6],[7,1,8],[3,9,4],[3,4,2],[3,2,6],[3,6,8],[3,8,9],[4,9,5],[2,4,11],[6,2,10],[8,6,7],[9,8,1]])
    for _ in range(sub):
        e={};nv=list(v);nf=[]
        def m(a,b):
            k=(min(a,b),max(a,b))
            if k not in e: e[k]=len(nv); nv.append(nz(nv[a]+nv[b]))
            return e[k]
        for a,b,c in f: x,y,z=m(a,b),m(b,c),m(c,a); nf+=[[a,x,z],[b,y,x],[c,z,y],[x,y,z]]
        v=np.array(nv);f=np.array(nf)
    return v,f
def rocks():
  for sub in(3,2):
    v,f=ico(sub)
    for k in range(3):
        r=np.random.default_rng(40+k); p=v.copy()*[1,.78,.9]
        for _ in range(16): d=nz(r.normal(size=3)); h=r.uniform(.50,.86); e=p@d-h; p=p-np.maximum(e,0)[:,None]*d*.94   # faces planas
        for a,fq in((.05,3.),(.022,8.)): p=p*(1+a*np.sin(p@(r.normal(size=3)*fq)+r.random()*6)*np.sin(p@(r.normal(size=3)*fq)))[:,None]
        S=Surf('rock'); S.add(p,f); write(f"rock{'l' if sub==2 else ''}{k}",[S])
# ============ CONSTRUCOES ============ cor = tom; a = material (0 madeira,.2 telha,.4 pintura/reboco,.6 vidro,.8 metal,1 pedra)
WD,TL,PN,GL,MT,ST=0,.2,.4,.6,.8,1.
def B(S,c,s,col,m,R=None): p,i,n,uv=box(c,s,R); S.add(p,i,n,uv,c=(*col,m))
def cyl(S,a,b,r0,r1,col,m,seg=12): p,i,n,uv=tube(np.linspace(a,b,2),[r0,r1],seg,up=(1,0,0) if abs(b[1]-a[1])>.01 else (0,1,0)); S.add(p,i,n,uv*[r0*6,1],c=(*col,m))
def rotY(a): return rot((0,1,0),a)
def house(name,w,d,h,wall,roof,porch=True,chim=True,seed=0):
    S=Surf('prop'); r=np.random.default_rng(seed); wood=(.42,.30,.20); trim=(.90,.88,.82)
    B(S,(0,-.9,0),(w+.3,2.4,d+.3),(.45,.44,.42),ST); B(S,(0,.3+h/2,0),(w,h,d),wall,PN if seed%2 else WD)
    rh=w*.42; L=np.hypot(w/2+.5,rh+.42); a=np.arctan2(rh+.42,w/2+.5)
    for sg in(-1,1): B(S,(sg*(w/4+.25),.3+h+rh/2-.05,0),(L,.14,d+1.1),roof,TL,rot((0,0,1),-sg*a))
    B(S,(0,.3+h+rh+.07,0),(.28,.12,d+1.1),tuple(x*.7 for x in roof),TL)
    for z in(-d/2,d/2):  # empena
        p=np.array([[-w/2,.3+h,z],[w/2,.3+h,z],[0,.3+h+rh,z]]); n=np.tile([0,0,np.sign(z)],(3,1)); S.add(p,[[0,1,2]] if z>0 else [[0,2,1]],n,p[:,:2],c=(*wall,PN if seed%2 else WD))
    def win(x,y,z,ax):
        s=(.95,1.05,.10) if ax=='z' else (.10,1.05,.95); B(S,(x,y,z),s,trim,PN); s2=(.78,.88,.14) if ax=='z' else (.14,.88,.78); B(S,(x,y,z),s2,(.20,.26,.30),GL); s3=(.05,.9,.17) if ax=='z' else (.17,.9,.05); B(S,(x,y,z),s3,trim,PN); s4=(.80,.05,.17) if ax=='z' else (.17,.05,.80); B(S,(x,y,z),s4,trim,PN)
    for x in(-w*.28,w*.28): win(x,.3+h*.56,d/2,'z'); win(x,.3+h*.56,-d/2,'z')
    for z in np.arange(-d/2+1.3,d/2-1,2.2): win(w/2,.3+h*.56,z,'x'); win(-w/2,.3+h*.56,z,'x')
    B(S,(0,.3+1.02,d/2),(1.05,2.1,.12),trim,PN); B(S,(0,.3+1.0,d/2+.03),(.88,1.96,.12),(.28,.13,.10),WD); B(S,(.32,1.25,d/2+.11),(.06,.06,.06),(.8,.7,.3),MT)
    if porch:
        B(S,(0,.18,d/2+1.05),(w,.16,2.1),wood,WD); B(S,(0,h*.90+.3,d/2+1.05),(w+.4,.10,2.4),roof,TL,rot((1,0,0),.18))
        for x in(-w/2+.15,-w*.17,w*.17,w/2-.15): B(S,(x,h*.45+.2,d/2+1.95),(.13,h*.88,.13),trim,WD)
        for x in(-w*.34,w*.34): B(S,(x,.95,d/2+1.95),(w*.3,.07,.07),trim,WD); B(S,(x,.60,d/2+1.95),(w*.3,.05,.05),trim,WD)
        for q in range(3): B(S,(0,.10-.18*q,d/2+2.25+.3*q),(1.4,.14,.34),wood,WD)
        B(S,(w*.33,.62,d/2+.9),(1.3,.08,.45),(.5,.34,.2),WD); B(S,(w*.33,.42,d/2+.9),(1.2,.36,.08),(.45,.3,.18),WD)
    if chim: B(S,(-w*.24,h+rh*.9,-d*.18),(.75,rh*1.3+.6,.75),(.42,.30,.26),ST); B(S,(-w*.24,h+rh*1.55+.36,-d*.18),(.92,.14,.92),(.35,.33,.32),ST)
    for q in range(5): cyl(S,(w/2+.35,.35+.26*(q//3)*1.,-d/2+.6+.28*(q%3)+.14*(q//3)),(w/2+1.2,.35+.26*(q//3)*1.,-d/2+.6+.28*(q%3)+.14*(q//3)),.13,.13,(.5,.36,.24),WD,8)
    write(name,[S])
def lighthouse():
    S=Surf('prop'); W=(.93,.92,.89); Rr=(.62,.12,.10); cyl(S,(0,-3,0),(0,.8,0),4.6,4.2,(.5,.49,.47),ST,20)
    for k in range(7): a,b=.8+k*2.6,.8+(k+1)*2.6; cyl(S,(0,a,0),(0,b,0),np.interp(a,[0,19],[2.7,1.65]),np.interp(b,[0,19],[2.7,1.65]),W if k%2==0 else Rr,PN,24)
    cyl(S,(0,19,0),(0,19.25,0),2.65,2.75,(.2,.2,.22),MT,24)
    for k in range(18): a=k/18*6.2832; B(S,(np.cos(a)*2.6,19.75,np.sin(a)*2.6),(.05,1.05,.05),(.15,.15,.17),MT)
    for y in(19.75,20.25): a=np.linspace(0,2*np.pi,25); p,i,n,uv=tube(np.c_[np.cos(a)*2.6,np.full(25,y),np.sin(a)*2.6],.035,6,cap=False); S.add(p,i,n,uv,c=(.15,.15,.17,MT))
    cyl(S,(0,19.25,0),(0,21.5,0),1.25,1.25,(.55,.65,.70),GL,12)
    for k in range(6): a=k/6*6.2832; B(S,(np.cos(a)*1.28,20.4,np.sin(a)*1.28),(.09,2.3,.09),(.15,.15,.17),MT)
    cyl(S,(0,21.5,0),(0,21.7,0),1.65,1.65,Rr,MT,20); cyl(S,(0,21.7,0),(0,22.9,0),1.55,.12,Rr,MT,20); cyl(S,(0,22.9,0),(0,23.35,0),.13,.13,(.2,.2,.2),MT,8); cyl(S,(0,23.35,0),(0,24.4,0),.02,.015,(.2,.2,.2),MT,5)
    B(S,(0,1.9,2.72),(1.0,2.1,.25),(.25,.13,.10),WD); 
    for y,a in((6,1.57),(11,1.57),(15.5,1.57)): B(S,(0,y,np.interp(y,[0,19],[2.7,1.65])),(.6,1.0,.2),(.2,.26,.3),GL)
    write('farol',[S])
def dock():
    S=Surf('prop'); w=(.46,.36,.27); r=np.random.default_rng(2)
    for k in range(62): B(S,(0+r.normal(0,.02),1.15,k*.5),(2.6,.07,.44),tuple(np.array(w)*r.uniform(.8,1.15)),WD)
    for k in range(28): B(S,(-6.7+k*.5,1.15,31),(.44,.07,2.6),tuple(np.array(w)*r.uniform(.8,1.15)),WD)
    for x,z in [(sx*1.2,z) for z in range(0,31,5) for sx in(-1,1)]+[(-6.5,29.9),(-6.5,32.1),(-3,32.1),(0,32.1),(3,32.1),(6.6,29.9),(6.6,32.1)]: cyl(S,(x,-7,z),(x,2.0+r.uniform(-.1,.35),z),.16,.145,(.36,.28,.21),WD,8)
    for z in range(2,30,9): B(S,(.95,1.5,z),(.5,.6,.5),(.52,.40,.26),WD); 
    cyl(S,(-.8,1.2,12),(-.8,2.0,12),.3,.3,(.20,.34,.42),MT,12); cyl(S,(-.9,1.2,12.8),(-.9,2.0,12.8),.3,.3,(.45,.22,.12),MT,12)
    for k in range(4): B(S,(-4.6+k*.9,1.4,30.4),(.75,.42,.5),(.60,.50,.22) if k%2 else (.22,.40,.36),WD)
    write('cais',[S])
def boat(name,L,hullc,cabin=True):
    S=Surf('prop'); k=16; t=np.linspace(0,1,k); z=(t-.5)*L; bw=L*.17*np.interp(t,[0,.12,.45,.8,1],[.05,.55,1,.96,.82]); top=np.interp(t,[0,.3,1],[L*.17,L*.105,L*.10]); bot=np.interp(t,[0,.15,1],[-.02*L,-.06*L,-.05*L]); q=np.linspace(-1,1,9)
    P=np.zeros((k,9,3)); 
    for a in range(k):
        for b in range(9): P[a,b]=[np.sign(q[b])*bw[a]*np.abs(q[b])**.55,bot[a]+(top[a]-bot[a])*np.abs(q[b])**2.4,z[a]]
    p=P.reshape(-1,3); i=grid_idx(k,9); n=normals(p,i); i,n=(i[:,[0,2,1]],-n) if n[4+9*8][1]>0 else (i,n); c=np.where((p[:,1]>.02*L)[:,None],np.array(hullc),np.array([.30,.10,.09])); S.add(p,i,n,p[:,[2,1]],c=np.c_[c,np.full(len(p),PN)])
    q2=np.concatenate([np.stack([-bw*.94,top-.10*L*.35,z],-1),np.stack([bw*.94,top-.10*L*.35,z],-1)]); i=np.stack([np.arange(k-1),np.arange(k-1)+1,np.arange(k-1)+k],-1); j=np.stack([np.arange(k-1)+k,np.arange(k-1)+1,np.arange(k-1)+k+1],-1); S.add(q2,np.r_[i,j],np.tile([0,1.,0],(2*k,1)),q2[:,[0,2]],c=(.52,.40,.28,WD))
    e=q2[-1]; B(S,(0,(top[-1]+bot[-1])/2,z[-1]),(bw[-1]*1.9,top[-1]-bot[-1]-.05,.1),hullc,PN)
    for sg in(-1,1): p_,i_,n_,u_=tube(np.stack([sg*bw,top,z],-1),.035*L/4,6); S.add(p_,i_,n_,u_,c=(.85,.82,.74,WD))
    if cabin:
        h=top[6]; B(S,(0,h+.85,-L*.10),(L*.20,1.9,L*.22),(.92,.91,.87),PN); B(S,(0,h+1.25,-L*.10),(L*.205,.6,L*.18),(.2,.27,.32),GL); B(S,(0,h+1.25,-L*.10),(L*.16,.6,L*.225),(.2,.27,.32),GL); B(S,(0,h+1.86,-L*.10),(L*.235,.10,L*.26),(.55,.14,.12),PN)
        cyl(S,(0,h+1.9,-L*.06),(0,h+4.6,-L*.06),.05,.035,(.8,.78,.7),MT,6); cyl(S,(0,h+4.2,-L*.06),(0,h+2.6,L*.33),.03,.03,(.8,.78,.7),MT,5); B(S,(0,h+.12,L*.24),(L*.16,.5,L*.13),(.75,.42,.12),WD); cyl(S,(L*.09,h-.1,L*.36),(L*.09,h+.55,L*.36),.22,.22,(.18,.35,.55),MT,10)
        for a in range(5): cyl(S,(-L*.10,h+.05+.07*a,L*.12),(-L*.10,h+.12+.07*a,L*.12),.30,.30,(.75,.66,.30) if a%2 else (.62,.52,.22),WD,12)
    else: B(S,(0,.05*L,-.1*L),(L*.3,.05,L*.07),(.5,.36,.22),WD); B(S,(0,.05*L,.22*L),(L*.3,.05,L*.07),(.5,.36,.22),WD)
    write(name,[S])
def tower():
    S=Surf('prop'); H=46.; c=(.70,.16,.12); w=(.9,.9,.88); hw=lambda y:np.interp(y,[0,H],[2.0,.35]); ys=np.linspace(0,H,17)
    for a,b in zip(ys[:-1],ys[1:]):
        col=c if int(a/5.8)%2==0 else w; q=lambda y:[np.array([sx*hw(y),y,sz*hw(y)]) for sx,sz in((-1,-1),(1,-1),(1,1),(-1,1))]; A,Bq=q(a),q(b)
        for k in range(4): cyl(S,A[k],Bq[k],.07,.07,col,MT,5); cyl(S,Bq[k],Bq[(k+1)%4],.035,.035,col,MT,4); cyl(S,A[k],Bq[(k+1)%4],.03,.03,col,MT,4)
    B(S,(0,-.5,0),(5,1.4,5),(.5,.5,.48),ST); cyl(S,(0,H,0),(0,H+4,0),.07,.04,w,MT,6); B(S,(0,H,0),(1.1,.08,1.1),(.4,.4,.42),MT); cyl(S,(.5,H-6,.5),(1.3,H-6,1.3),.9,.9,(.86,.86,.84),MT,14); B(S,(4,1.2,-3),(2.2,2.4,1.8),(.5,.55,.5),PN); write('torre',[S])
def small():
    # estaca da foto
    S=Surf('prop'); r=np.random.default_rng(1); k=22;seg=22; a=np.arange(seg)/seg*2*np.pi; y=np.linspace(-1.2,2.0,k); rad=.115*(1+.05*np.sin(3*a+1)+.035*np.sin(7*a)+.03*r.normal(size=seg)); P=np.stack([np.cos(a)[None]*rad*(1+.02*np.sin(y*3)[:,None]),np.repeat(y[:,None],seg,1),np.sin(a)[None]*rad*(1+.02*np.sin(y*3)[:,None])],-1); P[-1,:,1]+=.012*np.sin(2*a)+.008*r.normal(size=seg); p=P.reshape(-1,3); i=grid_idx(k,seg,wrap=True); n=normals(p,i); i,n=(i[:,[0,2,1]],-n) if (n[:,0]*p[:,0]).sum()<0 else (i,n); S.add(p,i,n,np.stack([np.tile(a*.115,k),p[:,1]],-1),c=(.50,.44,.37,WD)); p=np.r_[P[-1],[[0,2.0,0]]]; i=np.stack([np.arange(seg),np.full(seg,seg),(np.arange(seg)+1)%seg],-1); S.add(p,i,np.tile([0,1.,0],(seg+1,1)),p[:,[0,2]],c=(.56,.50,.42,WD)); write('estaca',[S])
    # tenda, fogueira, placa, varal, ponte
    S=Surf('prop'); p=np.array([[-1.2,0,-1.5],[1.2,0,-1.5],[0,1.45,-1.5],[-1.2,0,1.5],[1.2,0,1.5],[0,1.45,1.5]]); o=(.85,.45,.13); f=np.array([[0,2,3],[3,2,5],[1,4,2],[2,4,5],[0,1,2]]); 
    for t in f: q=p[t]; n=nz(np.cross(q[1]-q[0],q[2]-q[0])); n=n if n[1]>-.01 and (n@(q.mean(0)-[0,.5,0]))>0 else -n; S.add(q,[[0,1,2]] if np.cross(q[1]-q[0],q[2]-q[0])@n>0 else [[0,2,1]],np.tile(n,(3,1)),q[:,:2],c=(*o,PN))
    for a in range(10): t=a/10*6.283; B(S,(3+np.cos(t)*.55,.08,2+np.sin(t)*.55),(.26,.22,.22),(.45,.44,.43),ST,rotY(t))
    for a in range(5): t=a/5*6.283; cyl(S,(3+np.cos(t)*.38,.05,2+np.sin(t)*.38),(3,.42,2),.055,.04,(.22,.15,.10),WD,6)
    cyl(S,(1.7,.22,3.4),(3.9,.22,3.9),.22,.2,(.40,.30,.21),WD,9); B(S,(-1.8,.35,1.6),(.55,.7,.32),(.16,.36,.30),PN); B(S,(1.5,.25,-.4),(.5,.36,.34),(.18,.35,.6),PN); write('camp',[S])
    S=Surf('prop'); n=26; L=26.
    for k in range(n*2): z=(k+.5)/(n*2)*L-L/2; y=1.1*np.cos(z/L*np.pi); B(S,(0,y,z),(2.2,.08,.44),(.46,.35,.25),WD)
    for sg in(-1,1):
        zz=np.linspace(-L/2,L/2,14); pt=np.stack([np.full(14,sg*1.1),1.1*np.cos(zz/L*np.pi)+1.05,zz],-1); p,i,nn,uv=tube(pt,.055,6); S.add(p,i,nn,uv,c=(.44,.33,.23,WD)); p,i,nn,uv=tube(pt-[0,1.15,0],.12,6); S.add(p,i,nn,uv,c=(.38,.29,.2,WD))
        for q in pt: cyl(S,q-[0,1.1,0],q+[0,.06,0],.05,.05,(.44,.33,.23),WD,6)
    for z in(-7,7): cyl(S,(-.9,-4,z),(-.9,.8,z),.16,.16,(.36,.28,.2),WD,8); cyl(S,(.9,-4,z),(.9,.8,z),.16,.16,(.36,.28,.2),WD,8)
    write('ponte',[S])
    S=Surf('prop'); cyl(S,(-2.4,0,0),(-2.4,2.1,0),.06,.05,(.45,.35,.25),WD,7); cyl(S,(2.4,0,0),(2.4,2.1,0),.06,.05,(.45,.35,.25),WD,7); cyl(S,(-2.4,2.0,0),(2.4,2.0,0),.012,.012,(.8,.8,.78),MT,4)
    for k,c in enumerate([(.85,.84,.80),(.65,.18,.16),(.25,.38,.58),(.85,.72,.32),(.82,.82,.86)]): B(S,(-1.8+k*.9,1.58,0),(.66,.82 if k%2 else .6,.02),c,PN)
    write('varal',[S])
    S=Surf('prop'); 
    for k in range(9): a=k*2.4; B(S,(np.cos(a)*.42*(1-k/11),.13+k*.17,np.sin(a)*.42*(1-k/11)),(.75-.055*k,.2,.62-.045*k),(.46,.45,.44),ST,rotY(a))
    write('marco',[S])
    # naufragio
    S=Surf('prop'); 
    for k in range(13):
        z=-9+k*1.5; w=2.6*np.sin(np.pi*(k+1.6)/15.5)**.6; hh=2.5+.9*np.sin(k*1.7); 
        for sg in(-1,1):
            if (k*7+sg)%5==0: hh*=.45
            t=np.linspace(0,1,7); pt=np.stack([sg*w*np.sin(t*1.45),hh*(1-np.cos(t*1.5))+.0*t,np.full(7,z)],-1); p,i,n_,uv=tube(pt,.13,6); S.add(p,i,n_,uv,c=(.30,.24,.19,WD))
    p,i,n_,uv=tube(np.array([[0,-.1,-11],[0,0,-9],[0,0,8],[0,.5,10.5],[0,2.4,11.8]]),.24,8); S.add(p,i,n_,uv,c=(.27,.21,.17,WD)); cyl(S,(0,0,1),(1.7,7.4,2.6),.2,.12,(.32,.26,.2),WD,8)
    for k in range(9): B(S,(-1.75-.12*(k%3),.55+.21*k,-1.+.5*(k%4)),(.09,.19,9-k*.55),(.33,.26,.2),WD,rot((0,0,1),.45-.05*k))
    write('naufragio',[S])
def nest():
    S=Surf('stick'); r=np.random.default_rng(6)
    for k in range(760):
        a=r.random()*6.2832; h=r.random(); rr=.92+.34*h+r.normal(0,.05); y=-.42+h*.62; t=np.array([-np.sin(a),r.normal(0,.13),np.cos(a)])+r.normal(0,.28,3); t[1]*=.5; t=nz(t); L=r.uniform(.45,1.05); c=np.array([np.cos(a)*rr,y,np.sin(a)*rr]); q=np.linspace(-.5,.5,4)[:,None]; pt=c+t*q*L-np.array([np.cos(a),0,np.sin(a)])*(q**2)*L*.35+r.normal(0,.008,(4,3)); w=r.uniform(.006,.017); g=r.uniform(.6,1.25); p,i,n,uv=tube(pt,np.array([.7,1,.95,.5])*w,5,up=(0,1,.1),cap=False); S.add(p,i,n,uv*[1,6],c=(*np.array([.37,.29,.21])*g,0))
    for k in range(620):
        a=r.random()*6.2832; q=np.sqrt(r.random())*.86; c=np.array([np.cos(a)*q,-.10+.22*(q/.86)**3+r.uniform(0,.03),np.sin(a)*q]); b=r.random()*6.28; d=np.array([np.cos(b),r.normal(0,.12),np.sin(b)])*r.uniform(.1,.22); g=r.uniform(.75,1.2); p,i,n,uv=tube(np.array([c-d,c+[0,.012,0],c+d]),.0035,3,up=(0,1,.1),cap=False); S.add(p,i,n,uv,c=(*np.array([.62,.53,.31])*g,0))
    v,f=ico(2); S.add(v*[.98,.30,.98]+[0,-.40,0],f,c=(.20,.15,.11,0)); write('nest',[S])
if __name__=='__main__':
    for l in(0,1): conifer('spruce',22.,3.7,.42,135,.16,.09,l); conifer('fir',27.,2.7,.36,140,.26,.20,l); broad(l)
    snag(); rocks(); lighthouse(); dock(); tower(); small(); nest()
    house('casa0',7.5,8.5,3.0,(.60,.16,.13),(.20,.19,.20),seed=1); house('casa1',6.5,7.5,2.8,(.24,.38,.50),(.27,.20,.17),seed=3); house('casa2',7,9,3.1,(.86,.80,.62),(.17,.22,.20),seed=5); house('cabana',6.5,7,2.7,(.40,.27,.17),(.16,.21,.17),seed=2)
    boat('barco',9.5,(.16,.30,.44)); boat('barco2',8.5,(.78,.76,.70)); boat('canoa',4.2,(.55,.16,.12),False)
