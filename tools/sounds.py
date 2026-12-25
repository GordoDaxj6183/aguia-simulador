"""Sons sintetizados: vento, agua, asas, bichos, interface e trilha generativa."""
import numpy as np, wave, sys, subprocess, os
from scipy.signal import butter,sosfilt,sosfiltfilt,fftconvolve
SR=44100; O='../game/snd/'; R=np.random.default_rng(1)
def bp(x,a,b,o=2): return sosfilt(butter(o,[a/(SR/2),min(b/(SR/2),.99)],'band',output='sos'),x)
def lp(x,f,o=2): return sosfilt(butter(o,f/(SR/2),'low',output='sos'),x)
def hp(x,f,o=2): return sosfilt(butter(o,f/(SR/2),'high',output='sos'),x)
def save(n,x,pk=.85,st=False):
    x=x/np.max(np.abs(x))*pk; d=(x*32767).astype('<i2'); w=wave.open(O+n+'.wav','wb'); w.setnchannels(2 if x.ndim>1 else 1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(d.tobytes()); w.close()
def nloop(sec,shape,seed,mod=None):
    """ruido em loop perfeito moldado no espectro"""
    n=int(sec*SR); f=np.fft.rfftfreq(n,1/SR); r=np.random.default_rng(seed); x=np.fft.irfft(np.exp(2j*np.pi*r.random(len(f)))*shape(np.maximum(f,1)),n); x/=x.std()
    if mod is not None: t=np.arange(n)/n; m=sum(a*np.sin(2*np.pi*(k*t+p)) for k,a,p in mod); x=x*(1+m).clip(.05,3)
    return x
g=lambda f,c,w:np.exp(-(np.log2(f/c)/w)**2)
def env(n,a,d,p=1.): t=np.arange(n)/SR; return np.minimum(t/a,1)*np.exp(-np.maximum(t-a,0)/d)**p
def loops():
    save('vento_baixo',nloop(7,lambda f:g(f,170,1.25)+.25*g(f,420,1.),1,[(3,.22,.1),(5,.17,.6),(11,.08,.3)]),.6)
    save('vento_alto',nloop(6,lambda f:g(f,1500,1.1)+.5*g(f,3600,.9),2,[(4,.20,.5),(9,.14,.2),(17,.07,.7)]),.5)
    save('folhas',nloop(6,lambda f:g(f,4200,1.),3,[(2,.45,.5),(5,.30,.2),(13,.14,.7)]),.45)
    save('cachoeira',nloop(6,lambda f:g(f,480,2.2)+.35*g(f,3000,1.5),4,[(7,.06,.5)]),.7); save('riacho',nloop(6,lambda f:g(f,1100,1.2),5,[(9,.25,.5),(23,.22,.2),(41,.18,.7)]),.5)
    n=int(9*SR);t=np.arange(n)/n; w=(np.clip(np.sin(2*np.pi*t),0,1)**1.6+.7*np.clip(np.sin(2*np.pi*(t*2+.35)),0,1)**2)*.8+.16; save('mar',nloop(9,lambda f:g(f,420,1.7)+.3*g(f,2500,1.4),6)*w,.6)
    n=int(4*SR);t=np.arange(n)/SR; x=sum(np.sin(2*np.pi*f*t)*(.5+.5*np.sign(np.sin(2*np.pi*r*t+p)))*(.5+.5*np.sin(2*np.pi*q*t+p)).clip(0,1)**3 for f,r,q,p in((4200,34,.75,0),(4650,41,.5,2),(3900,29,1.,4))); save('grilos',lp(x,9000),.25)
    x=np.zeros(int(5*SR)); 
    for _ in range(420): i=R.integers(len(x)-900);k=R.integers(80,900); x[i:i+k]+=R.normal(size=k)*np.exp(-np.arange(k)/(k/5))*R.random()**3
    save('fogo',bp(x,500,7000)+.10*nloop(5,lambda f:g(f,300,1.2),8),.5); save('chuva',nloop(5,lambda f:g(f,5200,1.6)+.4*g(f,900,1.5),9),.4)
def shots():
    for k in range(5):
        n=int(.34*SR);t=np.arange(n)/SR; e=np.sin(np.pi*np.clip(t/.30,0,1))**1.7; x=bp(R.normal(size=n),90,520+60*k)*2.2+bp(R.normal(size=n),700,2600)*.30*np.exp(-((t-.12)/.05)**2); x+=.5*np.sin(2*np.pi*(62-55*t)*t)*np.exp(-((t-.12)/.06)**2); save(f'asa{k}',x*e,.8)
    for k in range(3): n=int(.5*SR); x=sum(np.roll(hp(R.normal(size=n),1800)*env(n,.004,.03),R.integers(0,9000))*R.random() for _ in range(9)); save(f'folha{k}',x*np.exp(-np.arange(n)/SR/.18),.5)
    for k in range(3):
        n=int((1.0+.3*k)*SR);t=np.arange(n)/SR; x=bp(R.normal(size=n),300,6500)*env(n,.008,.16+.05*k)*1.4+lp(R.normal(size=n),300)*env(n,.004,.08)*3
        for _ in range(26): i=R.integers(3000,n-3500);m=3000;f=R.uniform(500,1900);q=np.arange(m)/SR; x[i:i+m]+=np.sin(2*np.pi*(f*q+f*3.5*q*q))*np.exp(-q/.012)*R.random()*.42*np.exp(-i/SR/.3)
        save(f'agua{k}',x,.85)
    n=int(.35*SR);t=np.arange(n)/SR; save('raspa',bp(R.normal(size=n),1500,6000)*env(n,.02,.10)*(1+.5*np.sin(2*np.pi*37*t)),.4)
    n=int(.22*SR);t=np.arange(n)/SR; save('garra',np.sin(2*np.pi*(150*t-240*t*t))*env(n,.002,.05)*1.5+bp(R.normal(size=n),900,5000)*env(n,.001,.018)*1.4,.9)
    n=int(.30*SR);t=np.arange(n)/SR; save('baque',np.sin(2*np.pi*(95*t-90*t*t))*env(n,.003,.07)*1.6+lp(R.normal(size=n),700)*env(n,.002,.04),.9)
    n=int(.07*SR); save('passo',lp(R.normal(size=n),1400)*env(n,.003,.013),.4); n=int(.12*SR); save('pousa',bp(R.normal(size=n),200,1700)*env(n,.002,.025)+.8*np.sin(2*np.pi*170*np.arange(n)/SR)*env(n,.002,.02),.7)
    n=int(.7*SR);t=np.arange(n)/SR; x=bp(R.normal(size=n),500,3800)*(np.sin(2*np.pi*15*t)*.5+.5)**2*np.sin(np.pi*t/.7); save('sacode',x,.5)
    n=int(.28*SR); x=np.zeros(n)
    for i in(0,2600,5600): m=n-i; x[i:]+=(bp(R.normal(size=m),700,3400)*env(m,.004,.025)+.4*lp(R.normal(size=m),500)*env(m,.002,.03))*R.uniform(.7,1)
    save('come',x,.6)
    # bichos
    def whistle(fr,du,h=(1,.18,.05),vib=0,nz_=.03): n=int(du*SR);t=np.arange(n)/SR;f=np.interp(t/du,np.linspace(0,1,len(fr)),fr)*(1+vib*np.sin(2*np.pi*26*t)); p=2*np.pi*np.cumsum(f)/SR; e=np.sin(np.pi*np.clip(t/du,0,1))**.6; return (sum(a*np.sin(p*(k+1)) for k,a in enumerate(h))+nz_*R.normal(size=n))*e
    sil=lambda s:np.zeros(int(s*SR))
    for k in range(6): r=np.random.default_rng(60+k); b=r.uniform(2600,4600); y=[]; pat=[(r.uniform(.8,1.3,3)*b,r.uniform(.05,.14),r.uniform(.03,.10)) for _ in range(r.integers(2,5))]; [y.extend([whistle(a,b_,(1,.08)),sil(c)]) for a,b_,c in pat*r.integers(1,4)]; save(f'passaro{k}',np.concatenate(y),.35)
    for k in range(3): y=[]; [y.extend([whistle(np.array([900,1500,1250,980])*(1+.08*k)*(1-.03*i),.26-.02*i,(1,.7,.45,.3,.16),.02,.10),sil(.07)]) for i in range(2+k)]; save(f'gaivota{k}',hp(np.concatenate(y),600),.5)
    for k in range(2): 
        y=[]
        for i in range(2+k): n=int(.27*SR);t=np.arange(n)/SR;f=560-120*t/.27; p=2*np.pi*np.cumsum(f)/SR; x=np.tanh(3*np.sin(p)+1.5*np.sin(p*.5)+R.normal(size=n)*.8)*np.sin(np.pi*t/.27)**.4; y+=[bp(x,700,3200),sil(.14)]
        save(f'corvo{k}',np.concatenate(y),.5)
    y=[]; [y.extend([whistle([2500-60*i,3300-70*i,2700-60*i],.085,(1,.15)),sil(.05)]) for i in range(8)]; save('pescadora',np.concatenate(y),.45)
    for k in range(3): y=[]; [y.extend([whistle(np.array([3000,3900,3300])*(1+.05*k),.10,(1,.25,.1),.03),sil(.06+.02*k)]) for i in range(3+k)]; save(f'filhote{k}',np.concatenate(y),.4)
    y=[]; [y.extend([bp(np.tanh(4*np.sin(2*np.pi*np.cumsum(np.linspace(330,240,int(.16*SR)))/SR)+R.normal(size=int(.16*SR))*.5),500,2600)*np.sin(np.pi*np.linspace(0,1,int(.16*SR)))**.5,sil(.09)]) for i in range(5)]; save('pato',np.concatenate(y),.5)
    n=int(1.6*SR); save('baleia',bp(R.normal(size=n),250,3000)*env(n,.10,.38),.7); n=int(.10*SR);t=np.arange(n)/SR; save('coelho',np.sin(2*np.pi*(95*t))*env(n,.002,.02),.5)
    # interface
    bell=lambda f,d=.9:(lambda t:sum(a*np.sin(2*np.pi*f*m*t)*np.exp(-t/(d*.34/(1+.6*k))) for k,(m,a) in enumerate(((1,1),(2.0,.42),(3.01,.20),(4.2,.09)))))(np.arange(int(d*SR))/SR)*np.minimum(np.arange(int(d*SR))/200,1)
    def seq(ns,gap,d=1.1): x=np.zeros(int((gap*len(ns)+d+.1)*SR)); [x.__setitem__(slice(int(i*gap*SR),int(i*gap*SR)+int(d*SR)),x[int(i*gap*SR):int(i*gap*SR)+int(d*SR)]+bell(f,d)) for i,f in enumerate(ns)]; return x
    save('ui_tique',bell(1300,.12),.25); save('ui_ok',seq([660,880],.06,.35),.35); save('descoberta',seq([523,784,1047,1319],.085),.45); save('nivel',seq([392,494,587,784,988,1175],.09,1.4),.5); save('combo',bell(880,.4),.35); save('ninho',seq([523,659,784,1047,784,1047],.12,1.3),.45); save('foco',np.sin(2*np.pi*np.cumsum(np.linspace(180,95,int(.35*SR)))/SR)*env(int(.35*SR),.03,.10),.35)
def music():
    def rev(x,s,d): n=int(3.6*SR);r=np.random.default_rng(s);ir=np.stack([lp(r.normal(size=n),5200)*np.exp(-np.arange(n)/SR/d) for _ in(0,1)],-1); ir/=np.sqrt((ir**2).sum(0)); return np.stack([fftconvolve(x[:,c],ir[:,c]) for c in(0,1)],-1)
    def track(name,root,chords,bpm,seed,tim,scale):
        r=np.random.default_rng(seed); beat=60/bpm; bar=beat*4; n=int(len(chords)*bar*SR); x=np.zeros((n+int(6*SR),2)); m=lambda s:root*2**(s/12)
        def add(sig,t,pan,a): i=max(0,int(t*SR)); s=sig*a; x[i:i+len(s),0]+=s*np.sqrt(1-pan); x[i:i+len(s),1]+=s*np.sqrt(pan)
        for b,ch in enumerate(chords):
            for v,s in enumerate(ch):
                d=bar*1.25; t=np.arange(int(d*SR))/SR; e=np.sin(np.pi*np.clip(t/d,0,1))**1.2; 
                for det in(-.12,.12): f=m(s)*2**(det/12*.5); add(sum(np.sin(2*np.pi*f*k*t+r.random()*6)/k**2.1 for k in range(1,6))*e*(1+.08*np.sin(2*np.pi*.21*t+v)),b*bar,.5+.35*np.sign(det),.085)
            f=m(ch[0]-12); t=np.arange(int(bar*1.1*SR))/SR; add(np.sin(2*np.pi*f*t)*np.minimum(t/.8,1)*np.clip((bar*1.1-t)/1.2,0,1),b*bar,.5,.13)
            for q in range(8):
                if r.random()<(.52 if q%2==0 else .27):
                    s=r.choice(ch)+12*r.choice([1,1,2]) if r.random()<.72 else r.choice(scale)+12; f=m(s); d=3.0; t=np.arange(int(d*SR))/SR; k=sum(a*np.sin(2*np.pi*f*h*t)*np.exp(-t*(1.1+.9*h)) for h,a in((1,1),(2,tim),(3,tim*.45),(4,tim*.2),(5.02,tim*.08)))*np.minimum(t/.006,1); add(k,b*bar+q*beat/2+r.normal(0,.012),r.uniform(.25,.75),r.uniform(.07,.15))
        w=rev(x,seed,1.15); y=np.zeros((len(w),2)); y[:len(x)]+=x*.7; y+=w*.42; y=hp(y.T,45).T; o=y[:n].copy(); tail=y[n:]; o[:min(len(tail),n)]+=tail[:n]  # cauda volta pro inicio: loop perfeito
        save(name,o,.7); subprocess.run(['ffmpeg','-y','-loglevel','error','-i',O+name+'.wav','-c:a','libvorbis','-q:a','3.5',O+name+'.ogg'],check=True); os.remove(O+name+'.wav')
    A=[(0,4,7,14),(-3,4,9,12),(5,9,12,16),(-5,2,7,11)]
    track('trilha_dia',146.83,[(0,7,14,16),(-3,4,12,16),(-7,5,9,16),(-5,2,7,14),(0,7,12,19),(4,11,14,19),(-7,0,9,16),(-5,2,9,14),(-3,4,11,16),(-7,5,12,16),(0,7,14,18),(-5,2,7,14)],62,5,.45,[0,2,4,7,9,11])
    track('trilha_noite',130.81,[(0,7,10,15),(-4,3,8,15),(3,10,14,19),(-2,5,10,14),(0,7,12,15),(-4,3,10,15),(-7,5,8,12),(-5,2,7,14)],50,9,.30,[0,2,3,7,8,10])
    track('trilha_menu',146.83,[(0,7,14,18),(-5,2,9,14),(-3,4,11,16),(-7,5,9,16),(0,7,12,16),(4,7,14,19),(-7,0,9,16),(-5,2,7,14)],54,14,.55,[0,2,4,7,9,11])
if __name__=='__main__':
    from multiprocessing import Process
    ps=[Process(target=f) for f in(loops,shots,music)]; [p.start() for p in ps]; [p.join() for p in ps]; print([p.exitcode for p in ps])
