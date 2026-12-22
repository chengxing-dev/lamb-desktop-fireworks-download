from trio import *
import sys
a=np.array(Image.open('Artwork/six.png'));a[:,:,3]=np.clip((a[:,:,3].astype(float)-40)*1.32,0,255)
sheet=Image.fromarray(a)
F,N,R,X,M,B=[sheet.crop((512*(i%3),y,512*(i%3+1),y+520)) for i,y in enumerate([0]*3+[520]*3)]
# separated components
R=Image.open("Artwork/red.png").convert("RGBA")
R.putalpha(R.getchannel("A").point(lambda a: max(0,min(255,(a-35)*1.25))))
lamp=split(R,[(877,566),(901,544),(926,558),(949,539),(1090,570),(1100,1050),(881,1040),(795,798),(787,706),(822,650),(874,613)])
R=R.resize((486,486),1);lamp=lamp.resize((486,486),1)
envelope=split(X,[(53,181),(155,200),(168,246),(182,280),(161,282),(154,301),(80,335)])
alto=split(M,[(20,0),(490,0),(487,280),(371,288),(362,259),(343,276),(302,287),(248,294),(195,290),(159,277),(133,261),(123,272),(36,273)])
def part(im,pts,fill):
 lay=split(im,pts);bg=Image.new('RGBA',im.size);ImageDraw.Draw(bg).polygon(pts,fill);bg.alpha_composite(im);im.paste(bg);return lay
hands=part(F,[(197,291),(215,285),(226,289),(241,263),(257,255),(276,257),(296,277),(299,286),(318,286),(333,299),(329,329),(316,342),(297,340),(282,328),(267,314),(251,328),(223,344),(206,342)],'#942329')
fruit=part(N,[(165,362),(176,343),(196,338),(210,321),(208,301),(279,300),(270,323),(279,341),(296,347),(301,377),(276,396),(250,388),(221,386),(191,396),(167,389)],'#c53958')
love=part(B,[(146,333),(159,324),(176,307),(196,301),(213,310),(227,303),(249,307),(262,327),(279,339),(274,366),(248,361),(210,364),(175,360),(150,365)],'#dd4870')
def pulse(t,*times,d=1):
 return sum(sin(pi*(t-s)/d)**2 for s in times if s<t<s+d)
def heart(out,x,y,r):
 if r<1:return
 pts=[(x+r*sin(i)**3,y-r*(13*cos(i)-5*cos(2*i)-2*cos(3*i)-cos(4*i))/16) for i in np.arange(0,6.3,.1)]
 ImageDraw.Draw(out).polygon(pts,'#ff5074','#fff0cd',2)
def scene(t):
 o=Image.new('RGBA',(1720,310));three=frame(t)
 layers=[]
 def put(x,base,sc,ground,angle=0,pivot=250,dy=0):
  o=Image.new('RGBA',(1720,310));layers.append(o)
  if angle:base=rot(base,angle,(pivot,ground))
  paste(o,base.resize((round(512*sc),round(520*sc)),Image.Resampling.LANCZOS),x-round(sc*pivot),293-round(ground*sc)+dy)
 def old(x,u,v,scale):
  o=Image.new('RGBA',(1720,310));layers.append(o)
  z=three.crop((u,0,v,352));paste(o,z.resize((round((v-u)*scale),round(352*scale)),1),x-round((v-u)*scale/2),293-round(332*scale))
 old(285,0,280,.74);old(682,289,565,.85);old(893,565,860,.85)
 f=F.copy()
 b=blink(t,[1.4,4.8,7.25,10.6])
 for xx,yy in [(211,172),(302,166)]:eyes(f,xx,yy,24,b,'#995835')
 h=pulse(t,.45,1.17,5.6,6.32,10.2,10.92,d=.7)
 paste(f,hands,0,-6*h)
 # greeting bow
 upper=f.crop((0,0,512,444))
 f.paste((0,0,0,0),(0,0,512,439))
 d=ImageDraw.Draw(f);d.ellipse((184,413,344,450),'#f4eee8')
 paste(f,upper.resize((512,444-round(h*18)),2),0,round(18*h))
 put(94,f,.43,506,.8*sin(t*pi),262)
 n=N.copy();k=pulse(t,2.3,6.8,10.1,d=1.45)
 paste(n,fruit,0,-14*k)
 put(486,n,.43,513,2.4*sin(t*pi*2/3),233)
 r=R.copy()
 paste(r,rot(lamp,7*sin(t*pi)+3*sin(t*pi*2),(359,215)))
 o=Image.new('RGBA',(1720,310));layers.append(o)
 paste(o,r.resize((244,244),1),981,54)
 z=X.copy();k=pulse(t,3.8,4.46,8.1,10.7,d=.65)
 for xx,yy in [(230,244),(324,255)]:eyes(z,xx,yy,28,blink(t,[1.2,4.1,6.4,9,11.76]),'#5c5555')
 paste(z,rot(envelope,7+10*sin(pi*2*t)*(.25+.75*k),(154,295)))
 put(1289,z,.379,467,-3*k,252,-round(13*k))
 m=M.copy();j=pulse(t,1.83,5.05,8.9,10.45,d=1.05)
 ImageDraw.Draw(m).ellipse((145,230,354,306),'#b52328')
 paste(m,rot(alto,3*j,(244,267)),0,10*j)
 put(1447,m,.432,481,0,247)
 v=B.copy();k=pulse(t,.2,4.7,7.6,10.15,d=1.3)
 for xx,yy in [(166,207),(258,221)]:eyes(v,xx,yy,25,blink(t,[1.92,4.3,6.54,8.98,11.15]),'#ffaeab')
 paste(v,love,0,-8*k)
 put(1628,v,.425,480,1.6*sin(pi*t),221)
 for s in [.5,5,7.9,10.45]:
  u=(t-s)/1.38
  if 0<u<1:heart(o,1631+72*min(1,u*3.3),224-180*u,14*sin(pi*u)**.65)
 return [layers[i] for i in (3,0,4,1,2,5,6,7,8)]
