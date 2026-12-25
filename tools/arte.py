"""Icone e imagens do instalador a partir dos renders da propria aguia."""
import os; os.makedirs("_tmp",exist_ok=True)
from PIL import Image, ImageDraw, ImageFilter, ImageFont
import numpy as np, sys
S='_tmp/'; G='../game/'
def recorte(p):
    a=np.asarray(Image.open(p).convert('RGB')).astype(float); bg=a[4,4]; d=np.abs(a-bg).max(2); m=np.clip((d-7)/16,0,1); im=Image.fromarray(np.dstack([a,m*255]).astype('u1'),'RGBA'); return im.crop(im.getchannel('A').point(lambda v:255 if v>90 else 0).getbbox())
def grad(w,h,a,b): t=np.linspace(0,1,h)[:,None,None]; return Image.fromarray(np.broadcast_to(np.array(a)*(1-t)+np.array(b)*t,(h,w,3)).astype('u1')).convert('RGBA')
c=recorte(S+'icon_raw.png'); N=1024; ic=grad(N,N,(58,112,178),(16,38,74)); sun=Image.new('RGBA',(N,N),(0,0,0,0)); ImageDraw.Draw(sun).ellipse([150,120,874,844],fill=(246,184,60,255)); ic.alpha_composite(sun)
k=1.16*N/c.height; e=c.resize((int(c.width*k),int(c.height*k)),Image.LANCZOS); x=-24; ic.alpha_composite(e,(max(x,0),max(0,N-e.height+70)),(max(-x,0),0)) if False else ic.paste(e,(x,104),e)
m=Image.new('L',(N,N),0); ImageDraw.Draw(m).rounded_rectangle([0,0,N-1,N-1],200,fill=255); o=Image.new('RGBA',(N,N),(0,0,0,0)); o.paste(ic,(0,0),m); o.resize((256,256),Image.LANCZOS).save(G+'icon.png'); o.save(G+'icon.ico',sizes=[(s,s) for s in(16,24,32,48,64,128,256)]); o.resize((512,512),Image.LANCZOS).save(S+'icone.png')
s=recorte(S+'side_raw.png'); W,H=328,628; l=grad(W,H,(70,122,186),(188,206,222)); k=.70*H/s.height; e=s.resize((int(s.width*k),int(s.height*k)),Image.LANCZOS); l.paste(e,((W-e.width)//2+6,int(H*.22)),e); f=ImageFont.truetype(G+'fonts/AlegreyaSans-Black.ttf',84); d=ImageDraw.Draw(l); d.text((W/2,60),'ÁGUIA',font=f,fill=(246,241,232),anchor='mm'); l.convert('RGB').resize((164,314),Image.LANCZOS).save('../installer/lateral.bmp')
t=grad(300,114,(255,255,255),(255,255,255)); t.paste(o.resize((100,100),Image.LANCZOS),(190,7),o.resize((100,100),Image.LANCZOS)); t.convert('RGB').resize((150,57),Image.LANCZOS).save('../installer/topo.bmp'); l.convert('RGB').save(S+'lateral.png')
