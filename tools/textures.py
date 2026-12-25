"""Texturas procedurais (todas geradas aqui, nada baixado)."""
import os; os.makedirs("_tmp",exist_ok=True)
import numpy as np, sys
from scipy import ndimage as ndi
from scipy.spatial import cKDTree
from PIL import Image, ImageDraw, ImageFilter
from concurrent.futures import ProcessPoolExecutor
OUT='../game/tex/'
def sm(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def pn(n,f,seed):
    """gradiente periodico"""
    r=np.random.default_rng(seed); a=r.random((f,f))*2*np.pi; gx,gy=np.cos(a),np.sin(a)
    t=np.arange(n)/n*f; i=t.astype(int); u=t-i; U=u*u*u*(u*(u*6-15)+10); X,Y=np.meshgrid(u,u); UX,UY=np.meshgrid(U,U)
    def g(p,q): I=(i+q)%f;J=(i+p)%f; return gx[np.ix_(I,J)]*(X-p)+gy[np.ix_(I,J)]*(Y-q)
    return 1.5*((g(0,0)*(1-UX)+g(1,0)*UX)*(1-UY)+(g(0,1)*(1-UX)+g(1,1)*UX)*UY)
def fb(n,f,o,seed,gain=.5): return sum(pn(n,f*2**i,seed+i)*gain**i for i in range(o))/sum(gain**i for i in range(o))
def rid(n,f,o,seed,gain=.5): return sum((1-np.abs(pn(n,f*2**i,seed+i))*1.4)*gain**i for i in range(o))/sum(gain**i for i in range(o))
def vor(n,c,seed,k=2):
    r=np.random.default_rng(seed); p=r.random((c,2)); P=np.concatenate([p+[a,b] for a in(-1,0,1) for b in(-1,0,1)]); 
    g=(np.arange(n)+.5)/n; X,Y=np.meshgrid(g,g); d,i=cKDTree(P).query(np.c_[X.ravel(),Y.ravel()],k=k); s=np.sqrt(c)
    return d.reshape(n,n,k)*s,(i%c).reshape(n,n,k)
def warp(a,dx,dy):
    n=a.shape[0]; y,x=np.mgrid[0:n,0:n]; return ndi.map_coordinates(a,[y+dy,x+dx],order=1,mode='wrap')
def nrm(h,k):
    gx=(np.roll(h,-1,1)-np.roll(h,1,1))*k; gy=(np.roll(h,-1,0)-np.roll(h,1,0))*k; L=np.sqrt(gx*gx+gy*gy+1); return -gx/L,-gy/L
def ramp(t,cs):
    t=np.clip(t,0,1)*(len(cs)-1); i=np.minimum(t.astype(int),len(cs)-2); f=(t-i)[...,None]; c=np.array(cs,float); return c[i]*(1-f)+c[i+1]*f
def save(name,rgb,h,k,rough):
    h=(h-h.min())/(h.max()-h.min()); nx,ny=nrm(h,k); b=ndi.gaussian_filter(h,9,mode='wrap'); ao=np.clip(1-2.2*np.clip(b-h,0,1),.3,1)
    Image.fromarray((np.clip(np.dstack([rgb,h]),0,1)*255+.5).astype('u1'),'RGBA').save(OUT+name+'_a.png')
    Image.fromarray((np.clip(np.dstack([nx*.5+.5,-ny*.5+.5,rough*np.ones_like(h),ao]),0,1)*255+.5).astype('u1'),'RGBA').save(OUT+name+'_n.png')
n=1024
def rock():
    w1,w2=fb(n,3,4,1)*70,fb(n,3,4,9)*70
    strat=rid(n,4,6,20,.55); cr,_=vor(n,46,3); km=sm(-.05,.25,fb(n,4,3,77)); crack=1-(1-warp(sm(0,.07,cr[...,1]-cr[...,0]),w1*1.6,w2*1.6))*km*.8; cr2,ci=vor(n,170,4); c2=warp(cr2[...,0]*.9+.35*np.random.default_rng(5).random(170)[ci[...,0]],w2*.5,w1*.5)
    h=warp(strat,w1,w2)*.62+.16*crack+.34*c2+.08*fb(n,40,3,30)
    t=.5+.55*fb(n,4,5,40)+.25*(h-h.mean())/h.std()*.35
    c=ramp(t,[(.20,.195,.19),(.33,.32,.305),(.45,.435,.41),(.58,.565,.53)]); li=sm(.18,.42,fb(n,7,5,50))*.55; c=c*(1-li[...,None])+np.array((.40,.41,.30))*li[...,None]
    o=sm(.25,.5,fb(n,5,4,60))*.3; c=c*(1-o[...,None])+np.array((.46,.34,.24))*o[...,None]
    save('rock',c*(.55+.45*crack)[...,None],h,9,.86)
def strokes(seed,cnt,lens,wid,cols,bg,curve=.5,dirs=None,order=True):
    r=np.random.default_rng(seed); S=2; im=Image.new('RGB',(n*S,n*S),tuple(int(c*255) for c in bg)); hi=Image.new('L',(n*S,n*S),0); d=ImageDraw.Draw(im); dh=ImageDraw.Draw(hi)
    for i in range(cnt):
        x,y=r.random(2)*n*S; a=r.random()*2*np.pi if dirs is None else r.normal(dirs,.5); L=r.uniform(*lens)*S; w=r.uniform(*wid)*S; k=r.normal(0,curve); t=i/cnt
        c=np.array(cols[r.integers(len(cols))])*(.45+.62*t)*r.uniform(.85,1.12); c=tuple(int(np.clip(v,0,1)*255) for v in c)
        q=np.linspace(0,1,6); an=a+k*q; px=x+np.cumsum(np.cos(an))*L/6; py=y+np.cumsum(np.sin(an))*L/6; ww=w*(1-q)**.7*.5+.3
        nx,ny=-np.sin(an),np.cos(an); poly=np.r_[np.c_[px+nx*ww,py+ny*ww],np.c_[px-nx*ww,py-ny*ww][::-1]]
        for ox in(-n*S,0,n*S) if (x<L or x>n*S-L) else (0,):
            for oy in(-n*S,0,n*S) if (y<L or y>n*S-L) else (0,):
                p=[(u+ox,v+oy) for u,v in poly]; d.polygon(p,fill=c); dh.polygon(p,fill=int(40+215*t))
    return np.asarray(im.resize((n,n),Image.LANCZOS))/255.,np.asarray(hi.resize((n,n),Image.LANCZOS))/255.
def grass():
    c,h=strokes(1,26000,(26,74),(2.2,5.2),[(.33,.45,.16),(.27,.40,.13),(.42,.50,.20),(.24,.36,.13),(.50,.50,.25)],(.10,.12,.05)); save('grass',c,h*.8+.2*(fb(n,5,3,70)+.5),3.2,.92)
def forest():
    c,h=strokes(2,15000,(16,46),(1.4,3.),[(.36,.24,.14),(.28,.19,.11),(.42,.30,.17),(.22,.15,.09)],(.10,.075,.05),.25)
    m=sm(-.02,.22,fb(n,5,5,81)); g,hg=strokes(3,16000,(8,22),(2,4),[(.20,.31,.10),(.26,.37,.12),(.16,.26,.09)],(.07,.11,.04))
    c=c*(1-m[...,None])+g*m[...,None]; h=h*(1-m)*.7+m*(.45+.55*hg); save('forest',c,h,3.4,.95)
def gravel():
    d,i=vor(n,1500,5); r=np.random.default_rng(6); s=sm(1.,.25,d[...,0]/(.5*(d[...,0]+d[...,1])+1e-6)*1.0); d2,i2=vor(n,300,7); big=sm(.62,.38,d2[...,0]); s2=np.sqrt(np.clip(1-(d2[...,0]/.6)**2,0,1))
    cs=np.array([(.44,.42,.39),(.52,.49,.44),(.36,.35,.34),(.56,.50,.42),(.40,.39,.40)]); c=cs[r.integers(5,size=1500)][i[...,0]]*(.8+.3*r.random(1500))[i[...,0]][...,None]; cb=cs[r.integers(5,size=300)][i2[...,0]]*(.85+.25*r.random(300))[i2[...,0]][...,None]
    h=s*.5*(1-big)+big*(.4+.6*s2); c=(c*(.5+.5*s)[...,None])*(1-big[...,None])+cb*(.5+.5*s2)[...,None]*big[...,None]; save('gravel',c*(1+.25*fb(n,30,3,71))[...,None],h,3.,.8)
def bark():
    y,x=np.mgrid[0:n,0:n]/n; w=fb(n,4,4,90)*60; a=rid(n,10,5,91,.55); a=ndi.gaussian_filter1d(a,14,axis=0,mode='wrap'); pl=np.abs(pn(n,14,95)); pl=ndi.gaussian_filter1d(pl,22,axis=0,mode='wrap'); pl=(pl-pl.min())/np.ptp(pl)
    h=warp(sm(.05,.55,pl),w,w*0)*.8+.2*a; t=h*.8+.3*fb(n,12,4,96)
    save('bark',ramp(t,[(.10,.075,.06),(.25,.19,.15),(.38,.31,.25),(.48,.42,.36)]),h,7,.95)
def noise():
    """R fbm, G fbm fino, B worley, A ridged - ladrilhavel"""
    m=512; d,_=vor(m,120,11,1); f=lambda a:(a-a.min())/np.ptp(a)
    Image.fromarray((np.dstack([f(fb(m,4,6,1)),f(fb(m,16,4,20)),f(1-d[...,0]),f(rid(m,4,5,30))])*255).astype('u1'),'RGBA').save(OUT+'noise.png')
    h=fb(m,5,5,40)+.5*fb(m,12,4,41); nx,ny=nrm(h,26); h2=fb(m,9,4,50); mx,my=nrm(h2,26)
    Image.fromarray(((np.dstack([nx,-ny,mx,-my])*.5+.5)*255).astype('u1'),'RGBA').save(OUT+'waves.png')
def noise3():
    """64^3: R perlin-worley, G worley fino; atlas de fatias 8x8"""
    m=64; r=np.random.default_rng(3); g=(np.arange(m)+.5)/m; Z,Y,X=np.meshgrid(g,g,g,indexing='ij'); P=np.c_[X.ravel(),Y.ravel(),Z.ravel()]
    def w(c,s): p=np.random.default_rng(s).random((c,3)); t=cKDTree(p,boxsize=1.0); d,_=t.query(P,workers=1); return np.clip(1-d.reshape(m,m,m)*c**(1/3)*.95,0,1)
    def per(f,s):
        q=np.random.default_rng(s).normal(size=(f,f,f)); return ndi.zoom(np.pad(q,3,mode='wrap'),m/f,order=3,mode='grid-wrap',grid_mode=True)[int(3*m/f):int(3*m/f)+m,int(3*m/f):int(3*m/f)+m,int(3*m/f):int(3*m/f)+m]
    pe=per(4,1)+.5*per(8,2)+.25*per(16,3); pe=(pe-pe.min())/np.ptp(pe); wo=.6*w(40,4)+.3*w(300,5)+.1*w(2000,6); a=np.clip((pe-(1-wo)*.55)/(1-(1-wo)*.55+1e-3),0,1); b=.6*w(300,7)+.4*w(2400,8)
    v=np.stack([a/a.max(),b],-1); at=np.zeros((512,512,3)); 
    for k in range(64): at[(k//8)*64:(k//8+1)*64,(k%8)*64:(k%8+1)*64,:2]=v[k]
    np.stack([(v[...,0]*255).astype('u1'),(v[...,1]*255).astype('u1')],-1).tofile('../game/data/cloud3d.bin')
def branch():
    """galho de conifera: agulhas ao longo de ramos; RGBA + normal"""
    S=2;W=1024;im=Image.new('RGBA',(W*S,W*S),(28,44,22,0)); d=ImageDraw.Draw(im); r=np.random.default_rng(8)
    def twig(x,y,a,L,lv,sh):
        k=int(L/4.6); 
        for i in range(k):
            t=i/k; x+=np.cos(a)*L/k; y+=np.sin(a)*L/k; a+=r.normal(0,.0035 if lv==0 else .02)
            if lv==0 and i%5==2 and t>.05:
                for sd in(-1,1): twig(x,y,a+sd*r.uniform(.75,1.0),L*(.52*(1-t)**.75+.05)*r.uniform(.8,1.1),1,sh)
            if lv==1 and i%5==3 and L>90*S and t<.8:
                twig(x,y,a+r.choice([-1,1])*.6,L*.3*(1-t),2,sh)
            for sd in(-1,1):
                for q in range(2):
                    b=a+sd*r.uniform(.45,1.0); l=r.uniform(13,22)*S*(1-.4*t); g=r.uniform(.55,1.35)*(.62+.6*t); col=(int(np.clip(46*g+14*t,0,255)),int(np.clip(70*g+16*t,0,255)),int(np.clip(42*g+6*t,0,255)),255)
                    d.line([(x,y),(x+np.cos(b)*l,y+np.sin(b)*l)],fill=col,width=int(1.6*S))
        return
    twig(W*S*.5,W*S*.985,-np.pi/2,W*S*.93,0,1)
    d.line([(W*S*.5,W*S),(W*S*.5,W*S*.45)],fill=(64,46,34,255),width=3*S)
    a=np.asarray(im.resize((W,W),Image.LANCZOS)).copy(); save_alpha('branch',a)
def save_alpha(name,a,dil=24):
    """dilata a cor sob o alfa pra nao dar borda"""
    al=a[...,3]; idx=ndi.distance_transform_edt(al<128,return_distances=False,return_indices=True); a[...,:3]=a[...,:3][idx[0],idx[1]]; Image.fromarray(a,'RGBA').save(OUT+name+'.png')
def leaves():
    S=2;W=512;im=Image.new('RGBA',(W*S,W*S),(60,80,30,0)); d=ImageDraw.Draw(im); r=np.random.default_rng(12)
    for i in range(16):
        a=r.uniform(-2.6,-.55);L=r.uniform(.4,.92)*W*S*.5; d.line([(W*S*.5,W*S*.97),(W*S*.5+np.cos(a)*L,W*S*.6+np.sin(a)*L)],fill=(74,58,42,255),width=2*S)
    for i in range(620):
        a=r.random()*6.283;q=np.sqrt(r.random())*.455*W*S;x=W*S*.5+np.cos(a)*q;y=W*S*.48+np.sin(a)*q*.96; t=r.random()*6.283;L=r.uniform(15,25)*S;w=L*.36;g=.55+.6*i/620
        col=(int(92*g+r.integers(-8,20)),int(118*g+r.integers(-8,14)),int(44*g),255); u=np.linspace(0,1,9);ww=w*np.sin(np.pi*u**.8); c,s=np.cos(t),np.sin(t); lx=np.r_[u*L,u[::-1]*L]; ly=np.r_[ww,-ww[::-1]]
        d.polygon([(x+c*p-s*v,y+s*p+c*v) for p,v in zip(lx,ly)],fill=col); d.line([(x,y),(x+c*L,y+s*L)],fill=tuple(int(v*.8) for v in col[:3])+(255,),width=S)
    save_alpha('leaves',np.asarray(im.resize((W,W),Image.LANCZOS)).copy())
def feathers():
    """atlas 4 colunas: corpo, lanceolada (cabeca), plumagem/perna, rêmige. RGB=(detalhe barbas, raque, borda) A=alfa"""
    W,H=512,1024; out=np.zeros((H,W*4,4)); v,u=np.mgrid[0:H,0:W]; v=1-(v+.5)/H; u=(u+.5)/W*2-1
    for k,(prof,frq,spl,sh) in enumerate([
        (lambda v:.92*np.clip(v/.10,0,1)**.6*np.sqrt(np.clip(1-((v-.36)/.64).clip(0,1)**2.6,0,1)),150,.16,.018),
        (lambda v:.74*np.clip(v/.12,0,1)**.6*np.clip(1-((v-.28)/.72).clip(0,1)**1.55,0,1),110,.30,.016),
        (lambda v:.86*np.clip(v/.10,0,1)**.5*np.sqrt(np.clip(1-((v-.25)/.75).clip(0,1)**1.9,0,1)),70,.6,.010),
        (lambda v:.97*np.clip(v/.035,0,1)**.6*np.sqrt(np.clip(1-((v-.86)/.14).clip(0,1)**2.2,0,1)),420,.045,.026)]):
        r=np.random.default_rng(20+k); w=prof(v[:,:1]); w=np.maximum(w,.02*(v[:,:1]<.12)); 
        # barbas saem inclinadas da raque
        bc=(v-np.abs(u)*(.30 if k<3 else .16)*(1 if k!=2 else 1.5))*frq; row=np.floor(bc).astype(int)%4096; j=r.random(4096); j2=ndi.gaussian_filter1d(r.random(4096),3); fr=np.abs(bc-np.floor(bc)-.5)*2
        edge=w*(1-spl*(j[row]*.55+(j2[row]-.5)*2.2).clip(0,1)*np.clip(v*1.4,0,1)); 
        if k==3:
            for q in range(7):
                c0=r.uniform(.2,.95);sd=r.choice([-1,1]); edge=np.where((np.sign(u)==sd)&(np.abs(v-np.abs(u)*.16-c0)<.0035*(np.abs(u)-.35).clip(0,1)*4),.35,edge)
        al=np.clip((edge-np.abs(u))*W*.35+.5,0,1); 
        if k==2: al*=np.clip(1.6-fr*1.5*sm(.25,.7,np.abs(u)/np.maximum(w,.01)),0,1)
        sw=sh*(1-v*.8)*2; shaft=np.clip((sw-np.abs(u))*W*.4+.5,0,1); al=np.maximum(al,shaft*(v<.97)*(v>.0))
        det=.5+.35*(.5-fr)+.32*(j2[row]-.5)*2+.12*(j[row]-.5); bd=sm(.62,1.0,np.abs(u)/np.maximum(edge,.02))+sm(.80,.98,v)*(1 if k<3 else .3)
        out[:,k*W:(k+1)*W]=np.dstack([det,shaft,np.clip(bd,0,1),al])
    Image.fromarray((np.clip(out,0,1)*255).astype('u1'),'RGBA').save(OUT+'feathers.png')
def grassblade():
    S=2;W=256;im=Image.new('RGBA',(W*4*S,W*S),(60,80,30,0));d=ImageDraw.Draw(im);r=np.random.default_rng(31)
    def bl(cx,k,n_,cols,hh,wd,sp):
        for i in range(n_):
            x=cx+r.normal(0,.13)*W*S;L=r.uniform(*hh)*W*S;b=r.normal(0,sp);q=np.linspace(0,1,9);w=wd*S*r.uniform(.7,1.2)*(1-q)**.6;px=x+b*L*q**1.8;py=W*S-L*q*(1-.12*abs(b)*q);c=np.array(cols[r.integers(len(cols))])
            for a in range(8):
                g=(.42+.72*q[a])*r.uniform(.95,1.05); d.polygon([(px[a]-w[a],py[a]),(px[a+1]-w[a+1],py[a+1]),(px[a+1]+w[a+1],py[a+1]),(px[a]+w[a],py[a])],fill=tuple(int(np.clip(v*g,0,1)*255) for v in c)+(255,))
            yield px[-1],py[-1]
    G=[(.33,.46,.15),(.28,.41,.13),(.40,.50,.20)]
    list(bl(W*S*.5,0,34,G,(.45,.93),2.6,.32)); 
    for x,y in bl(W*S*1.5,1,30,G+[(.55,.52,.28)],(.5,.95),2.1,.28):
        if r.random()<.45:
            for q in range(7): d.ellipse([x-2.4*S+r.normal(0,1)*S,y+q*4*S-3*S,x+2.4*S,y+q*4*S+4*S],fill=(168,146,88,255))
    for x,y in bl(W*S*2.5,2,26,G,(.4,.85),2.4,.3):
        if r.random()<.42:
            c=[(236,226,240),(196,120,200),(244,206,70)][r.integers(3)]
            for a in range(6): t=a/6*6.283; d.ellipse([x+np.cos(t)*5*S-4*S,y+5*S+np.sin(t)*5*S-4*S,x+np.cos(t)*5*S+4*S,y+5*S+np.sin(t)*5*S+4*S],fill=c+(255,))
            d.ellipse([x-3*S,y+2*S,x+3*S,y+8*S],fill=(226,170,40,255))
    for i in range(13):  # samambaia
        a=-np.pi/2+(i-6)*.23;L=W*S*r.uniform(.62,.9);x,y=W*S*3.5,W*S*.99
        for j in range(40):
            t=j/40;x+=np.cos(a)*L/40;y+=np.sin(a)*L/40;a+=.022*np.sign(np.cos(a)) if abs(i-6)>0 else 0;l=L*.17*np.sin(np.pi*(t*.92+.08))
            for sd in(-1,1):
                b=a+sd*1.15;g=.55+.5*t; d.line([(x,y),(x+np.cos(b)*l,y+np.sin(b)*l)],fill=(int(62*g),int(104*g),int(38*g),255),width=3*S)
    a=np.asarray(im.resize((W*4,W),Image.LANCZOS)).copy(); a[-1]=a[-2]; save_alpha('tufts',a)
if __name__=='__main__':
    fs=[rock,grass,forest,gravel,bark,noise,noise3,branch,leaves,feathers,grassblade]
    if len(sys.argv)>1: fs=[f for f in fs if f.__name__ in sys.argv[1:]]
    with ProcessPoolExecutor(4) as ex:
        for f in [ex.submit(f) for f in fs]: f.result()
    ims=[Image.open(OUT+f'{a}.png').convert('RGBA').resize((330,330)) for a in('rock_a','grass_a','forest_a','gravel_a','bark_a','noise','branch','leaves')]
    s=Image.new('RGB',(1320,1000),(120,140,160))
    for i,m in enumerate(ims): 
        if i<6: m.putalpha(255)
        s.paste(m,((i%4)*330,(i//4)*330),m)
    f=Image.open(OUT+'feathers.png').resize((660,330)); s.paste(f,(0,660),f.getchannel('A')); g=Image.open(OUT+'tufts.png').resize((660,165)); s.paste(g,(660,740),g)
    s.save('_tmp/tex.png')
