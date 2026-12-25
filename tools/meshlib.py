import numpy as np, json
D='../game/data/'
def nz(v): v=np.asarray(v,float); return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-12)
def sm(a,b,x): t=np.clip((np.asarray(x,float)-a)/(b-a),0,1); return t*t*(3-2*t)
class Surf:
    """acumula pedacos de malha"""
    def __init__(s,mat): s.mat=mat; s.p=[];s.n=[];s.uv=[];s.uv2=[];s.c=[];s.k=[];s.b=[];s.w=[];s.i=[];s.nv=0
    def add(s,p,i,n=None,uv=None,uv2=None,c=(1,1,1,1),k=None,b=None,w=None):
        p=np.asarray(p,float).reshape(-1,3); m=len(p); i=np.asarray(i,int).reshape(-1,3)
        if n is None: n=normals(p,i)
        bc=lambda a,d,df: np.broadcast_to(np.asarray(df if a is None else a,float),(m,d)).copy()
        s.p.append(p);s.n.append(bc(n,3,0));s.uv.append(bc(uv,2,(0,0)));s.uv2.append(bc(uv2,2,(0,0)));s.c.append(bc(c,4,(1,1,1,1)));s.k.append(bc(k,4,(0,0,0,0)))
        s.b.append(bc(b,4,(0,0,0,0)));s.w.append(bc(w,4,(1,0,0,0)));s.i.append(i+s.nv);s.nv+=m
    def arrays(s): return [np.concatenate(a) for a in(s.p,s.n,s.uv,s.uv2,s.c,s.k,s.b,s.w,s.i)]
def normals(p,i):
    f=np.cross(p[i[:,1]]-p[i[:,0]],p[i[:,2]]-p[i[:,0]]); n=np.zeros_like(p)
    for k in range(3): np.add.at(n,i[:,k],f)
    return nz(n)
def grid_idx(a,b,flip=False,wrap=False):
    """malha a x b (linhas x colunas)"""
    r=np.arange(a-1)[:,None]*b; bb=b if wrap else b-1; c=np.arange(bb)[None]; c2=(c+1)%b
    q=np.stack([r+c,r+b+c,r+c2,r+c2,r+b+c,r+b+c2],-1).reshape(-1,3); return q[:,[0,2,1]] if flip else q
def write(name,surfs,extra=None,skin=False,custom=False,uv2=False):
    """frente do Godot = horario; aqui tudo e anti-horario e invertemos na saida"""
    hd=[];bl=[]
    for s in surfs:
        p,n,uv,u2,c,k,b,w,i=s.arrays(); at=['pos','nrm','uv']+(['uv2'] if uv2 else [])+['col']+(['cus'] if custom else [])+(['bon','wei'] if skin else [])
        hd.append(dict(mat=s.mat,vc=len(p),ic=i.size,attrs=at)); m=dict(pos=p,nrm=nz(n),uv=uv,uv2=u2,col=c,cus=k,wei=w/np.maximum(w.sum(1,keepdims=True),1e-9))
        for a in at: bl.append(b.astype('<i4').tobytes() if a=='bon' else m[a].astype('<f4').tobytes())
        bl.append(i[:,[0,2,1]].astype('<i4').tobytes())
    h=(json.dumps(dict(surfaces=hd,extra=extra or {}),separators=(',',':'))+'\n').encode(); h+=b'\0'*((4-len(h)%4)%4)
    open(D+name+'.bmesh','wb').write(h+b''.join(bl)); print(name,'verts',sum(h_['vc'] for h_ in hd),'tris',sum(h_['ic'] for h_ in hd)//3)
def rot(ax,a):
    ax=nz(ax);x,y,z=ax;c,s=np.cos(a),np.sin(a);C=1-c
    return np.array([[c+x*x*C,x*y*C-z*s,x*z*C+y*s],[y*x*C+z*s,c+y*y*C,y*z*C-x*s],[z*x*C-y*s,z*y*C+x*s,c+z*z*C]])
def tube(path,rad,seg=8,up=(0,1,0),ry=None,cap=True):
    """tubo ao longo de path; rad pode variar; ry = raio no eixo 'up'"""
    path=np.asarray(path,float);n=len(path);rad=np.broadcast_to(rad,n);ry=rad if ry is None else np.broadcast_to(ry,n)
    t=nz(np.gradient(path,axis=0)); u=np.broadcast_to(np.asarray(up,float),t.shape); u=nz(u-(u*t).sum(1,keepdims=True)*t); s=np.cross(t,u)
    a=np.arange(seg)/seg*2*np.pi; p=path[:,None]+s[:,None]*(np.cos(a)*rad[:,None])[...,None]+u[:,None]*(np.sin(a)*ry[:,None])[...,None]
    nn=nz(s[:,None]*(np.cos(a)/np.maximum(rad,1e-6)[:,None])[...,None]+u[:,None]*(np.sin(a)/np.maximum(ry,1e-6)[:,None])[...,None])
    uv=np.stack(np.broadcast_arrays(np.arange(seg)/seg,np.r_[0,np.cumsum(np.linalg.norm(np.diff(path,axis=0),axis=1))][:,None]),-1)
    i=grid_idx(n,seg,flip=False,wrap=True); p=p.reshape(-1,3);nn=nn.reshape(-1,3);uv=uv.reshape(-1,2)
    f=np.cross(p[i[:,1]]-p[i[:,0]],p[i[:,2]]-p[i[:,0]]); 
    if (f*nn[i[:,0]]).sum()<0: i=i[:,[0,2,1]]
    if cap:
        for e,sg in((0,-1),(n-1,1)):
            m=len(p); p=np.r_[p,path[e:e+1]];nn=np.r_[nn,sg*t[e:e+1]];uv=np.r_[uv,[[.5,uv[e*seg,1]]]]; q=np.stack([np.arange(seg)+e*seg,(np.arange(seg)+1)%seg+e*seg,np.full(seg,m)],-1)
            f=np.cross(p[q[:,1]]-p[q[:,0]],p[q[:,2]]-p[q[:,0]]); q=q[:,[0,2,1]] if (f*sg*t[e]).sum()<0 else q; i=np.r_[i,q]
    return p,i,nn,uv
def box(c,s,R=None):
    s=np.asarray(s,float)/2; F=[];N=[];I=[];U=[]
    for a in range(3):
        for sg in(-1,1):
            u,v=(a+1)%3,(a+2)%3; q=np.zeros((4,3)); q[:,a]=sg*s[a]; q[:,u]=[-s[u],s[u],s[u],-s[u]]; q[:,v]=[-s[v],-s[v],s[v],s[v]]; n=np.zeros(3);n[a]=sg
            k=len(F)*4; I+=[[k,k+1,k+2],[k,k+2,k+3]] if sg>0 else [[k,k+2,k+1],[k,k+3,k+2]]; F.append(q);N.append(np.tile(n,(4,1)));U.append(q[:,[u,v]])
    p=np.concatenate(F);n=np.concatenate(N); 
    if R is not None: p=p@R.T;n=n@R.T
    return p+np.asarray(c,float),np.array(I),n,np.concatenate(U)
