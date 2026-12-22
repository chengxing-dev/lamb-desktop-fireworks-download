from PIL import Image,ImageDraw,ImageFilter
import numpy as np, math
from math import sin,cos,pi
im=Image.open('Artwork/src.png')
a=np.array(im);a[:,:,3]=np.clip((a[:,:,3].astype(float)-45)*1.23,0,255);im=Image.fromarray(a)
def split(base,poly):
 m=Image.new('L',base.size);ImageDraw.Draw(m).polygon(poly,255)
 layer=Image.new('RGBA',base.size);layer.paste(base,mask=m);base.paste((0,0,0,0),mask=m);return layer
L=im.crop((40,0,730,720)); P=im.crop((720,0,1410,720));W=im.crop((1440,0,2130,720))
pair=np.array(Image.open('Artwork/pair.png'))
pair[:,:,3]=np.clip((pair[:,:,3].astype(float)-75)*1.42,0,255)
pair=Image.fromarray(pair)
P=pair.crop((0,0,900,887));W=pair.crop((900,0,1800,887))
arm=split(P,[(623,371),(660,341),(668,226),(842,211),(845,417),(678,422)])
paw=split(W,[(56,304),(163,303),(211,367),(260,417),(227,497),(76,486)])
tail=split(W,[(602,590),(696,476),(758,556),(754,791),(531,756),(532,723),(545,668),(566,681),(603,669),(623,646),(616,612)])
leg1=split(P,[(248,700),(380,678),(411,704),(455,712),(462,885),(217,884)])
leg2=split(P,[(500,709),(543,708),(586,681),(707,775),(713,880),(485,880)])
head=split(L,[(35,48),(610,50),(590,348),(553,367),(525,360),(505,351),(470,415),(433,466),(423,477),(392,489),(359,503),(335,495),(332,461),(259,470),(258,495),(226,513),(186,506),(169,483),(169,456),(130,433),(45,422)])
back=Image.new("RGBA",L.size);ImageDraw.Draw(back).polygon([(152,427),(409,415),(457,473),(417,507),(356,510),(336,487),(282,489),(250,519),(186,510),(169,487)],"#ffbb13");back.alpha_composite(L);L=back
def rot(x,d,p):
 return x.rotate(d,center=p,resample=Image.Resampling.BILINEAR) if d else x
def paste(dst,x,dx=0,dy=0):dst.alpha_composite(x,(round(dx),round(dy)))
def blank():return Image.new('RGBA',(900,887))
def wave(t,start,d):
 u=(t-start)/d
 return sin(u*6*pi)*min(1,5*u,5*(1-u)) if 0<u<1 else 0
def blink(t,ts):return max(max(0,1-abs(t-u)/.115) for u in ts)
def eyes(x,cx,cy,r,b,col):
 if b<=0:return
 d=ImageDraw.Draw(x);h=r*(1-b)
 d.ellipse((cx-r-3,cy-r-3,cx+r+3,cy+r+3),col)
 if h>7:
  d.ellipse((cx-r,cy-h,cx+r,cy+h),'white','#241919',3)
  d.ellipse((cx-r*.6,cy-h*.65,cx+r*.6,cy+h*.65),'#171416')
  d.ellipse((cx-12,cy-h*.5,cx-3,cy-h*.5+8),'white')
 else:d.arc((cx-r+2,cy-9,cx+r-2,cy+22),190,350,'#231818',6)
def frame(t):
 out=Image.new('RGBA',(2200,880));p=P.copy();w=W.copy();l=head.copy()
 b=blink(t,[.65,3.6,5.2,8,10.75])
 for x,y in [(389,282),(533,259)]:eyes(p,x,y,40,b,'#ffc8a6')
 b=blink(t,[1.5,4.8,6.85,9.4,11.6])
 for x,y in [(350,251),(511,260)]:eyes(w,x,y,45,b,'#5d5554')
 jump=0;prep=0
 for s in (2.15,7.8,8.52,10.55):
  u=(t-s)/.55
  if 0<u<1:jump=4*u*(1-u)
  prep+=max(0,1-abs(t-s+.085)/.105)+.6*max(0,1-abs(t-s-.60)/.09)
 k=sum(wave(t,s,1.65) for s in (.13,4.2,9.75))
 g=blank()
 paste(g,rot(leg1,-14*jump,(410,705)),0,-16*jump)
 paste(g,rot(leg2,14*jump,(553,702)),0,-16*jump)
 paste(g,p)
 def joint(dst,part,xy,r,col,line,ang):
  x,y=xy;d=ImageDraw.Draw(dst)
  bg=blank();ImageDraw.Draw(bg).ellipse((x-r,y-r,x+r,y+r),col,line,4);bg.alpha_composite(dst);dst.paste(bg)
  paste(dst,rot(part,ang,xy))
  r-=4;d.ellipse((x-r,y-r,x+r,y+r),col)
 joint(g,arm,(650,396),36,'#fec6a2','#451d13',13*k+4*jump)
 paste(out,g.resize((702,692),2),700,162-111*jump+9*prep)
 v=blank()
 paste(v,rot(tail,8*sin(t*pi*1.5),(579,675)))
 d=ImageDraw.Draw(v);d.ellipse((516,622,646,719),'#645b59')
 paste(v,w)
 q=sum(wave(t,s,1.85) for s in (2.7,6.1,9.85))
 joint(v,paw,(242,453),35,'#665c5b','#271d1b',14*q+8)
 paste(out,v.resize((702,692),2),1430,165)
 # sleep mouth and waking expression
 sleep=min(1,max(0,min((t-.3)*3,(6.1-t)*3)))
 if sleep:
  d=ImageDraw.Draw(l)
  d.polygon([(227,390),(275,384),(329,360),(339,411),(316,448),(270,454),(242,438)],'#ffc59e')
  r=8+6*sleep*(1+sin(t*pi))
  d.ellipse((281-r,410-r,281+r,410+r),'#692b20','#421d18',3)
 if 6.12<t<8.5:
  d=ImageDraw.Draw(l)
  for x,y in [(216,350),(319,323)]:
   d.ellipse((x-25,y-19,x+25,y+20),'#ffc59e')
   d.ellipse((x-15,y-17,x+15,y+18),'#301814')
   d.ellipse((x-9,y-11,x-1,y-3),'white')
 paste(out,L,45,150)
 paste(out,rot(l,1.4*sin(t*pi),(290,460)),45,144+6*cos(t*pi)-15*max(0,1-abs(t-6.24)/.22))
 d=ImageDraw.Draw(out)
 for s in [1,2.3,3.6,4.9]:
  u=(t-s)/1.25
  if 0<u<1:
   x=132-80*u;y=392-177*u;r=int(24*sin(pi*u))
   if r>1:d.line([(x-r,y-r),(x+r,y-r),(x-r,y+r),(x+r,y+r)],'#8ae2ff',max(3,r//3),joint='curve')
 for s,x,y in [(1,1340,300),(2.3,837,248),(3.3,1485,371),(6.22,550,277),(8,1340,258),(8.65,819,254),(10.6,1450,343),(10.65,625,350)]:
  u=(t-s)/.62
  if 0<u<1:
   r=35*sin(pi*u);y-=45*u
   d.polygon([(x+cos(i*pi/4)*r*(.29 if i%2 else 1),y+sin(i*pi/4)*r*(.29 if i%2 else 1)) for i in range(8)],'#ffd55c','white',3)
 return out.crop((0,0,2200,880)).resize((880,352),Image.Resampling.LANCZOS)
