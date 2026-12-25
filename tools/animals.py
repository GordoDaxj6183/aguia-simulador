"""Bichos por SDF + marching cubes. COLOR.a = parte (0 corpo, .1-.4 patas FE,FD,TE,TD, .5 cabeca, .6 asa D, .7 asa E, .8 cauda, .9 mandibula/ braco); UV = pivo(y,z); UV2.x = peso"""
import numpy as np, sys
from skimage.measure import marching_cubes
from meshlib import *
class A:
    def __init__(s): s.P=[]
    def cap(s,a,b,ra,rb,col,part=0,k=None,sq=(1,1,1)): s.P.append(('c',np.array(a,float),np.array(b,float),ra,rb,np.array(col,float),part,k,np.array(sq,float))); return s
    def ell(s,c,r,col,part=0,k=None,R=None): s.P.append(('e',np.array(c,float),np.array(r,float),None,R,np.array(col,float),part,k,None)); return s
    def both(s,fn):
        for g in(1,-1): fn(g)
        return s
    def field(s,X,k0):
        d=None;W=[];
        for t,a,b,ra,rb,col,part,k,sq in s.P:
            if t=='c':
                pa=(X-a)*sq;ba=(b-a)*sq;h=np.clip((pa@ba)/(ba@ba+1e-12),0,1); e=np.linalg.norm(pa-h[...,None]*ba,axis=-1)-(ra+(rb-ra)*h)
            else:
                q=X-a; q=q@rb if rb is not None else q; k1=np.linalg.norm(q/b,axis=-1);k2=np.linalg.norm(q/(b*b),axis=-1); e=k1*(k1-1)/np.maximum(k2,1e-9)
            W.append(e); kk=k if k else k0
            if d is None: d=e
            else: h=np.clip(.5+.5*(d-e)/kk,0,1); d=d*(1-h)+e*h-kk*h*(1-h)
        return d,np.stack(W,-1)
    def mesh(s,name,res,k,paint=None,piv={},extra=None,mats=None):
        lo=np.min([np.minimum(p[1],p[2] if p[0]=='c' else p[1]-p[2])-(max(p[3],p[4]) if p[0]=='c' else 0) for p in s.P],0)-res*2.5; hi=np.max([np.maximum(p[1],p[2] if p[0]=='c' else p[1]+p[2])+(max(p[3],p[4]) if p[0]=='c' else 0) for p in s.P],0)+res*2.5
        ax=[np.arange(lo[i],hi[i],res) for i in range(3)]; G=np.stack(np.meshgrid(*ax,indexing='ij'),-1); d,_=s.field(G,k); v,f,_,_=marching_cubes(d,0,spacing=(res,)*3); v=v+lo
        e=res*.6; n=np.stack([s.field(v+np.eye(3)[i]*e,k)[0]-s.field(v-np.eye(3)[i]*e,k)[0] for i in range(3)],-1); n=np.nan_to_num(nz(n))
        fn=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]); f=f[:,[0,2,1]] if (fn*n[f[:,0]]).sum()<0 else f
        _,W=s.field(v,k); w=np.exp(-np.maximum(W-W.min(1,keepdims=True),0)/(k*.45)); w/=w.sum(1,keepdims=True); col=w@np.array([p[5] for p in s.P]); parts=np.array([p[6] for p in s.P]); pw=np.stack([(w*(parts==q)).sum(1) for q in range(10)],-1); part=pw.argmax(1); 
        if paint is not None: col=paint(v,n,col,part)
        pv=np.array([piv.get(q,(0,0)) for q in range(10)])[part]; S=Surf('animal'); wt=pw[np.arange(len(v)),part]; wt=np.where(part==0,0,wt); S.add(v,f,n,pv,np.c_[wt,np.zeros(len(v))],np.c_[np.clip(col,0,1),part/10.])
        if extra: extra(S)
        write(name,[S],uv2=True)
def eyes(S,c,r,col=(.03,.025,.02),part=5,piv=(0,0)):
    from props import ico
    v,f=ico(1)
    for g in(1,-1): S.add(v*r+np.array(c)*[g,1,1],f,v,np.tile(piv,(len(v),1)),(1,0),(*col,part/10.))
R=np.random.default_rng(4)
def rabbit():
    b=(.50,.39,.27);d=(.36,.27,.19);w=(.86,.80,.70);a=A(); a.ell((0,.115,.05),(.072,.080,.115),b).ell((0,.105,-.06),(.055,.062,.080),b).cap((0,.135,-.10),(0,.165,-.135),.036,.034,b,5).ell((0,.182,-.165),(.032,.036,.050),b,5).ell((0,.172,-.205),(.018,.018,.018),(.62,.52,.42),5)
    a.both(lambda g:a.cap((g*.014,.205,-.150),(g*.030,.300,-.105),.0125,.0095,d,5,.008,(1,1,1.0)).cap((g*.034,.09,-.085),(g*.036,.012,-.095),.017,.012,b,1 if g>0 else 2).cap((g*.036,.012,-.095),(g*.036,.010,-.125),.012,.010,w,1 if g>0 else 2).ell((g*.050,.085,.085),(.032,.058,.062),b,3 if g>0 else 4).cap((g*.052,.018,.11),(g*.052,.014,.02),.017,.014,b,3 if g>0 else 4))
    a.ell((0,.115,.172),(.026,.028,.024),(.95,.93,.90),0)
    p=lambda v,n,c,q:c*(1-.0)+(np.array(w)-c)*(sm(.03,.0,v[:,1]-.055)*sm(-.2,-.8,n[:,1]))[:,None]*.8+R.normal(0,.018,(len(v),1))
    a.mesh('coelho',.0090,.018,p,{1:(.09,-.085),2:(.09,-.085),3:(.09,.09),4:(.09,.09),5:(.13,-.09)},lambda S:eyes(S,(.0285,.190,-.172),.0078,piv=(.13,-.09)))
def mouse():
    b=(.42,.32,.23);a=A(); a.ell((0,.026,.01),(.018,.020,.034),b).ell((0,.026,-.034),(.011,.012,.018),b,5).cap((0,.018,.04),(.008,.012,.105),.0032,.0014,(.5,.38,.34),8); a.both(lambda g:a.ell((g*.010,.040,-.024),(.007,.008,.003),(.55,.42,.36),5).cap((g*.011,.010,-.02),(g*.012,.002,-.026),.004,.003,b,1).cap((g*.013,.010,.022),(g*.014,.002,.014),.005,.003,b,3)); a.mesh('rato',.0034,.006,None,{5:(.026,-.02)},lambda S:eyes(S,(.0095,.031,-.040),.0022,piv=(.026,-.02)))
def fish(name,L,back,side,belly,spots,red=0):
    a=A(); h=L*.125; a.ell((0,0,-L*.06),(L*.062,h,L*.36),side).cap((0,0,L*.18),(0,0,L*.36),L*.052,L*.024,side,0,None,(1.35,1,1)).ell((0,0,L*.45),(L*.016,L*.105,L*.055),back,8).ell((0,h*1.02,0),(L*.013,L*.055,L*.06),back).ell((0,-h*.95,L*.16),(L*.013,L*.045,L*.045),back).ell((0,h*.70,L*.23),(L*.012,L*.025,L*.022),back).both(lambda g:a.ell((g*L*.055,-h*.55,-L*.20),(L*.045,L*.010,L*.03),back)).cap((0,-h*.10,-L*.36),(0,-h*.16,-L*.435),L*.036,L*.018,side,0,None,(1.2,1,1))
    def p(v,n,c,q):
        t=v[:,1]/h; o=np.array(belly)*(1-sm(-.55,-.05,t))[:,None]+np.array(side)*(sm(-.55,-.05,t)*(1-sm(.15,.6,t)))[:,None]+np.array(back)*sm(.15,.6,t)[:,None]; s=(np.sin(v[:,2]/L*95+7*np.sin(v[:,1]/h*6))*np.sin(v[:,1]/h*13+v[:,2]/L*60)>.62)*sm(-.05,.3,t); o=o*(1-.62*spots*s[:,None]); r=np.exp(-((t+.02)/.28)**2)*red; return o*(1-r[:,None])+np.array([.86,.28,.26])*r[:,None]
    a.mesh(name,L/64,L*.022,p,{},lambda S:eyes(S,(L*.034,h*.10,-L*.37),L*.013,(.05,.05,.04),0))
def bird(name,L,span,body,wing,tip,head,bill,billL,belly,legc,neck=.14,tailc=None,chord=.17,duck=False,mask=False,tint=None):
    tailc=tailc or wing; Bz=L*.5
    for sit in(0,1):
        a=A(); r=L*.135; y0=L*(.30 if sit and not duck else (.10 if duck else 0)); pit=.35 if sit and not duck else 0; Rm=rot((1,0,0),pit)
        q=lambda x,y,z:Rm@np.array([x,y,z])*1.+[0,y0,0]
        a.ell(q(0,0,0),(r*.92,r,L*.27),body,0,None,Rm); a.cap(q(0,r*.25,-L*.20),q(0,r*(.9 if sit or duck else .35)+neck*L*(1.0 if duck or sit else .15),-L*(.26 if sit or duck else .20+neck)),r*.62,r*.46,body if not duck else head,0); hc=q(0,r*(1.05 if sit or duck else .42)+neck*L*(1.15 if duck or sit else .15),-L*(.30 if sit or duck else .25+neck)); a.ell(hc,(r*.50,r*.52,r*.66),head,5)
        flat=.45 if duck else 1.; a.cap(hc+[0,-r*.08,-r*.45],hc+[0,-r*.20,-r*.45-billL*L],r*.22,r*(.17 if duck else .06),bill,5,L*.008,(1,1/flat,1)); a.cap(q(0,-.0,L*.22),q(0,-r*.05,L*.44),r*.62,r*.42,tailc,8,None,(1,2.6,1))
        if sit: a.both(lambda g:a.ell(q(g*r*.80,r*.16,L*.07),(r*.34,r*.72,L*.29),wing,0,L*.012,Rm).cap(q(g*r*.55,r*.10,L*.26),q(g*r*.18,r*.02,L*.47),r*.20,r*.08,tip,0,L*.012))
        if sit and not duck: a.both(lambda g:a.cap(q(g*r*.38,-r*.8,L*.02),(g*r*.42,.006,q(0,-r,0)[2]-.0),r*.10,r*.08,legc,0,L*.01).cap((g*r*.42,.006,q(0,-r,0)[2]),(g*r*.46,.005,q(0,-r,0)[2]-r*.75),r*.08,r*.05,legc,0,L*.01))
        def p(v,n,c,part,hc=hc):
            w=(sm(-.1,-.7,n[:,1])*(part==0))[:,None]; c=c*(1-w)+np.array(belly)*w
            if mask: m=np.exp(-((v[:,1]-hc[1]+r*.02)/(r*.16))**2)*(part==5)*(v[:,2]>hc[2]-r*.75); c=c*(1-m[:,None])+np.array([.12,.09,.07])*m[:,None]
            if tint is not None: c=tint(v,c,part,hc,r)
            return c
        def wings(S):
            eyes(S,(r*.43,hc[1]+r*.12,hc[2]-r*.28),r*.115,(.9,.75,.2) if mask else (.05,.04,.03),5,(hc[1],hc[2]+r*.5))
            if sit: return
            for g in(1,-1):
                t=np.linspace(0,1,9); x=(r*.5+t*(span/2-r*.5)); le=-L*.17-np.interp(t,[0,.42,1],[0,.055,-.10])*span*.6; c_=span*chord*np.interp(t,[0,.12,.5,.85,1],[1.05,1.,.92,.60,.10]); yy=L*.03+0*t; V=np.linspace(0,1,5); P=np.stack([np.repeat(x[:,None]*g,5,1),yy[:,None]+.02*span*np.sin(np.pi*V[None])*(1-t[:,None])*.6,le[:,None]+c_[:,None]*V[None]],-1); i=grid_idx(9,5); cw=np.array(wing)*(1-sm(.62,.86,t))[:,None]+np.array(tip)*sm(.62,.86,t)[:,None]; col=np.repeat(cw[:,None],5,1)*(1-.18*V[None,:,None]); n=np.tile([0,1.,0],(45,1)); 
                for sgn in(1,-1): ii=i if (sgn*g>0) else i[:,[0,2,1]]; f=np.cross(P.reshape(-1,3)[ii[:,1]]-P.reshape(-1,3)[ii[:,0]],P.reshape(-1,3)[ii[:,2]]-P.reshape(-1,3)[ii[:,0]]); ii=ii if f[:,1].sum()*sgn>0 else ii[:,[0,2,1]]; cc=col.reshape(-1,3) if sgn>0 else col.reshape(-1,3)*.35+np.array(belly)*.6; S.add(P.reshape(-1,3)+[0,.0015*sgn,0],ii,n*sgn,np.tile([yy[0],r*.5],(45,1)),np.c_[np.repeat(t,5),np.zeros(45)],np.c_[cc,np.full(45,.6 if g>0 else .7)])
        a.mesh(name+('_p' if sit else ''),L/46,L*.030,p,{5:(hc[1],hc[2]+r*.5)},wings)
def quad(name,s,body,bellyc,legc,shape):
    a=A(); shape(a); a.mesh(name,s,s*2.2,*shape.__defaults__[0](body,bellyc,legc)) 
def deer(buck):
    b=(.50,.34,.21);l=(.42,.29,.19);w=(.86,.80,.70);a=A(); a.ell((0,.80,.18),(.155,.185,.30),b).ell((0,.80,-.20),(.145,.195,.26),b).cap((0,.90,-.34),(0,1.24,-.56),.105,.062,b,5).cap((0,1.29,-.58),(0,1.225,-.78),.068,.036,b,5).both(lambda g:a.cap((g*.045,1.33,-.53),(g*.135,1.43,-.50),.026,.012,l,5,.02).cap((g*.085,.74,-.30),(g*.085,.40,-.28),.058,.030,b,1 if g>0 else 2).cap((g*.085,.40,-.28),(g*.085,.03,-.29),.026,.022,l,1 if g>0 else 2).cap((g*.09,.76,.33),(g*.09,.46,.40),.088,.036,b,3 if g>0 else 4).cap((g*.09,.46,.40),(g*.09,.03,.36),.028,.023,l,3 if g>0 else 4)).ell((0,.90,.49),(.045,.080,.035),w,8)
    if buck: a.both(lambda g:a.cap((g*.035,1.35,-.56),(g*.17,1.56,-.46),.027,.022,(.62,.52,.40),5,.012).cap((g*.17,1.56,-.46),(g*.23,1.78,-.58),.022,.017,(.66,.57,.45),5,.012).cap((g*.14,1.52,-.48),(g*.13,1.70,-.62),.019,.015,(.66,.57,.45),5,.012).cap((g*.20,1.66,-.51),(g*.29,1.76,-.42),.019,.015,(.66,.57,.45),5,.012))
    def p(v,n,c,q): u=(sm(-.3,-.9,n[:,1])*(q==0))[:,None]; c=c*(1-u)+np.array(w)*u*.9; h=sm(.05,.0,v[:,1]-.03)[:,None]; c=c*(1-h)+.10*h; return c+R.normal(0,.012,(len(v),1))
    a.mesh('cervo' if buck else 'corca',.024 if buck else .030,.055,p,{1:(.76,-.30),2:(.76,-.30),3:(.80,.33),4:(.80,.33),5:(.92,-.34)},lambda S:(eyes(S,(.058,1.30,-.64),.016,piv=(.92,-.34)),eyes(S,(.0,1.235,-.815),.024,(.05,.04,.04),5,(.92,-.34))))
def bear():
    b=(.24,.155,.10);l=(.17,.11,.075);a=A(); a.ell((0,.74,.30),(.33,.36,.48),b).ell((0,.80,-.28),(.31,.37,.42),b).ell((0,1.02,-.30),(.20,.18,.24),b).cap((0,.88,-.60),(0,.94,-.88),.25,.20,b,5).ell((0,.95,-.98),(.185,.175,.18),b,5).cap((0,.90,-1.10),(0,.87,-1.26),.095,.075,(.36,.25,.17),5).both(lambda g:a.ell((g*.135,1.11,-.92),(.055,.060,.035),l,5).cap((g*.20,.66,-.42),(g*.20,.10,-.44),.145,.10,l,1 if g>0 else 2).ell((g*.20,.055,-.50),(.10,.055,.15),l,1 if g>0 else 2).cap((g*.20,.62,.50),(g*.20,.10,.52),.17,.10,l,3 if g>0 else 4).ell((g*.20,.055,.46),(.10,.055,.15),l,3 if g>0 else 4)).ell((0,.82,.78),(.07,.07,.06),l)
    a.mesh('urso',.052,.10,lambda v,n,c,q:c+R.normal(0,.014,(len(v),1)),{1:(.70,-.42),2:(.70,-.42),3:(.66,.50),4:(.66,.50),5:(.90,-.62)},lambda S:(eyes(S,(.080,1.00,-1.115),.020,piv=(.90,-.62)),eyes(S,(0,.90,-1.325),.040,(.05,.045,.045),5,(.90,-.62))))
def orca():
    k=(.06,.065,.075);w=(.92,.93,.94);a=A(); a.ell((0,0,-.6),(.78,.86,2.5),k).cap((0,0,1.2),(0,.05,3.0),.55,.16,k,0,.4).ell((0,.0,-2.6),(.55,.52,.85),k).cap((0,.75,-.1),(0,2.15,.75),.30,.05,k,0,.2,(3.2,1,1)).both(lambda g:a.ell((g*1.05,-.42,-1.35),(.62,.10,.34),k,0,.15).ell((g*.55,.05,3.35),(.68,.06,.32),k,8,.12))
    def p(v,n,c,q):
        m=sm(-.25,-.6,v[:,1]/.86+.25*np.sin(v[:,2]*1.1))*(np.abs(v[:,0])<.85); e=np.exp(-(((v[:,2]+2.35)/.42)**2+((v[:,1]-.30)/.17)**2))>.45; sd=np.exp(-(((v[:,2]-1.1)/.7)**2+((v[:,1]+.12)/.17)**2))>.5; m=np.maximum(np.maximum(m,e*1.),sd*1.)[:,None]; g=(np.exp(-(((v[:,2]-.75)/.5)**2))*sm(.45,.62,v[:,1])*(v[:,1]<.95))[:,None]*.4; return (c*(1-m)+np.array(w)*m)*(1-g)+.5*g
    a.mesh('orca',.115,.16,p)
def human(name,coat,pants,hair,pose):
    sk=(.80,.60,.47);a=A(); a.ell((0,1.18,0),(.20,.30,.135),coat).ell((0,.93,0),(.17,.13,.13),pants).cap((0,1.45,0),(0,1.52,-.01),.055,.052,sk,5,.02).ell((0,1.635,-.01),(.082,.115,.100),sk,5,.02).ell((0,1.70,.012),(.094,.082,.112),hair,5,.02)
    a.both(lambda g:a.cap((g*.10,.88,0),(g*.115,.48,-.01),.088,.060,pants,1 if g>0 else 2).cap((g*.115,.48,-.01),(g*.12,.10,.02),.060,.045,pants,1 if g>0 else 2).ell((g*.12,.055,-.045),(.052,.055,.135),(.16,.12,.10),1 if g>0 else 2))
    if pose=='bino': a.both(lambda g:a.cap((g*.20,1.38,0),(g*.27,1.18,-.13),.058,.045,coat,9).cap((g*.27,1.18,-.13),(g*.075,1.60,-.19),.045,.036,coat,9).cap((g*.035,1.645,-.13),(g*.040,1.645,-.27),.030,.036,(.07,.07,.08),5,.01))
    elif pose=='pesca': a.both(lambda g:a.cap((g*.20,1.38,0),(g*.24,1.12,-.05),.058,.045,coat,9).cap((g*.24,1.12,-.05),(g*.06,1.10,-.30),.045,.036,coat,9)); a.cap((.03,1.02,-.20),(.02,2.5,-2.2),.013,.006,(.25,.18,.12),9,.01)
    else: a.both(lambda g:a.cap((g*.21,1.38,0),(g*.27,1.10,.01),.058,.045,coat,3 if g>0 else 4).cap((g*.27,1.10,.01),(g*.26,.86,-.05),.043,.040,sk,3 if g>0 else 4))
    a.mesh(name,.030,.045,None,{1:(.88,0),2:(.88,0),3:(1.38,0),4:(1.38,0),5:(1.48,0)},lambda S:eyes(S,(.031,1.645,-.103),.0095,(.05,.04,.04),5,(1.48,0)))
def eaglet():
    g=(.52,.49,.46);d=(.30,.25,.21);a=A(); a.ell((0,.115,.02),(.085,.095,.105),g).ell((0,.075,.01),(.092,.065,.100),(.60,.57,.54)).cap((0,.17,-.02),(0,.245,-.045),.050,.042,g,5).ell((0,.275,-.055),(.044,.043,.052),(.60,.57,.54),5).cap((0,.272,-.098),(0,.250,-.136),.019,.007,(.22,.20,.20),5,.006).cap((0,.262,-.085),(0,.256,-.112),.019,.012,(.88,.74,.30),5,.006).both(lambda s:a.ell((s*.082,.120,.045),(.022,.055,.080),d,6 if s>0 else 7).ell((s*.05,.018,-.055),(.022,.016,.045),(.90,.72,.25),0))
    def p(v,n,c,q): m=(R.random(len(v))*.16+.90)[:,None]; return c*m
    def tufts(S):
        eyes(S,(.036,.285,-.075),.0085,piv=(.16,-.02))
        for _ in range(620):
            a_=R.random()*6.283; t=R.random(); c=np.array([0,.02,.01])+np.array([np.cos(a_)*.090*np.sqrt(max(0,1-(t*1.6-.6)**2)),t*.19,np.sin(a_)*.104*np.sqrt(max(0,1-(t*1.6-.6)**2))]); part=0
            if R.random()<.28: c=np.array([0,.275,-.05])+nz(R.normal(size=3)+[0,.5,.4])*[.046,.045,.054]; part=5
            n=nz((c-[0,.1,.0])*[1,.6,1] if part==0 else c-[0,.27,-.05]); u=nz(np.cross(n,R.normal(size=3)))*.007; tp=c+n*R.uniform(.008,.022)+[0,-.006,.004]; k=np.array(g)*R.uniform(.85,1.3); S.add([c-u,c+u,tp],[[0,1,2]],np.tile(n,(3,1)),np.tile((.16,-.02) if part else (0,0),(3,1)),(1. if part else 0,0),(*np.clip(k,0,1),part/10.)); S.add([c-u,c+u,tp],[[0,2,1]],np.tile(n,(3,1)),np.tile((.16,-.02) if part else (0,0),(3,1)),(1. if part else 0,0),(*np.clip(k,0,1),part/10.))
    a.mesh('filhote',.0085,.018,p,{5:(.16,-.02),6:(.16,.0),7:(.16,.0)},tufts)
def mallard(v,c,part,hc,r):
    ring=(np.exp(-((v[:,1]-hc[1]+r*.72)/(r*.13))**2)*(v[:,2]<hc[2]+r*.9))[:,None]; return c*(1-ring)+.93*ring
def run(k):
    J=[rabbit,mouse,lambda:fish('truta',.46,(.26,.30,.20),(.60,.60,.52),(.90,.88,.84),1.,.55),lambda:fish('salmao',.74,(.18,.26,.32),(.66,.70,.72),(.92,.92,.90),.7,.0),lambda:fish('salmaorei',1.02,(.30,.20,.12),(.70,.30,.22),(.78,.62,.52),.5,.35),
     lambda:bird('gaivota',.56,1.35,(.95,.95,.95),(.62,.66,.70),(.08,.08,.09),(.96,.96,.96),(.95,.72,.15),.085,(.97,.97,.97),(.85,.62,.55),tailc=(.96,.96,.96),chord=.115),
     lambda:bird('corvo',.50,1.0,(.055,.055,.070),(.05,.05,.065),(.04,.04,.05),(.05,.05,.06),(.07,.07,.075),.095,(.06,.06,.07),(.07,.07,.07),chord=.17),
     lambda:bird('pescadora',.57,1.65,(.30,.22,.16),(.27,.20,.15),(.16,.12,.10),(.93,.92,.88),(.10,.10,.11),.05,(.94,.93,.90),(.70,.72,.68),chord=.125,mask=True),
     lambda:bird('pato',.56,.92,(.62,.59,.55),(.46,.42,.38),(.22,.20,.19),(.06,.26,.14),(.82,.72,.22),.085,(.76,.74,.70),(.9,.45,.12),neck=.13,duck=True,tint=mallard,chord=.13),
     lambda:deer(True),lambda:deer(False),bear,orca,lambda:human('pescador',(.78,.62,.12),(.24,.28,.34),(.70,.55,.12),'pesca'),lambda:human('observador',(.30,.42,.30),(.42,.36,.28),(.35,.22,.12),'bino'),lambda:human('morador',(.55,.18,.16),(.20,.24,.36),(.15,.11,.09),'anda'),eaglet]; J[k]()
if __name__=='__main__':
    from multiprocessing import Pool
    with Pool(4) as p: p.map(run,range(17),chunksize=1)
