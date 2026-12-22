import IOKit
import AppKit
import ImageIO

let centers:[CGFloat] = [94,285,486,682,893,1100,1289,1447,1628]
let starts = [8,120,44,41,54,0,74,35,7]
let sizes:[CGFloat] = [300,410,510,630,780,940]
let defaults = UserDefaults.standard
final class Portrait:NSView {
 var tiles=[[CGImage]]()
 var index=[[Int]]()
 var phase=0, hover = -1
 var active=[Int](repeating:-1,count:9)
 var beat=[Int](repeating:-1,count:9)
 var react: ((Int,Int)->Void)?
 func load() throws {
  let dir=Bundle.main.resourceURL!
  index=try JSONDecoder().decode([[Int]].self,from:Data(contentsOf:dir.appendingPathComponent("frames.json")))
  for i in 0..<9 {
   let src=CGImageSourceCreateWithURL(dir.appendingPathComponent("\(i).png") as CFURL,nil)!
   let atlas=CGImageSourceCreateImageAtIndex(src,0,[kCGImageSourceShouldCacheImmediately:true] as CFDictionary)!
   tiles.append((0...index.map{$0[i]}.max()!).map { n in
    atlas.cropping(to:CGRect(x:n%10*170,y:n/10*186,width:170,height:186))!
   })
  }
 }
 func greet(_ i:Int){active[i]=0;beat[i]=0;needsDisplay=true}
 func advance(){
  if holdGroup && shot==148 {
   heldTicks+=1
  } else if shot>=0 {
   shot = shot>=199 ? -1 : shot+1
  }
  if encorePending && shot<0 {
   encorePending=false
   playStory(0,marathon:true)
  } else if chapter>=0 {
   tick+=1
   if tick==120 {
    if continuous && chapter<4 {playStory(chapter+1,marathon:true)}else{stopStory()}
   }
  }
  phase=(phase+1)%240
  for i in 0..<9 {
   if active[i]>=0 {active[i] = active[i]>=38 ? -1 : active[i]+1}
   if beat[i]>=0 {beat[i] = beat[i]>=14 ? -1 : beat[i]+1}
  }
  needsDisplay=true
 }
 static let chapters=["击个掌吧 · 喜羊羊和灰太狼","分你一瓣 · 暖羊羊和懒羊羊","起床啦 · 沸羊羊和懒羊羊","点亮花灯 · 红太狼和小灰灰","送你一颗心 · 美羊羊和慢羊羊"]
 let pairs=[[3,4],[2,1],[0,1],[5,6],[8,7]]
 var chapter = -1, tick=0, continuous=false
 var busy:Bool { chapter>=0 || shot>=0 }
 func stopStory(){chapter = -1;tick=0;continuous=false;needsDisplay=true}
 var spontaneous=false
 func playStory(_ n:Int, marathon:Bool=false) {
  spontaneous=false
  shot = -1;active=Array(repeating:-1,count:9);beat=active
  chapter=n;tick=0;continuous=marathon;needsDisplay=true
 }
 func bump(_ t:CGFloat,_ a:CGFloat,_ b:CGFloat)->CGFloat {
  if t<=a || t>=b {return 0}
  let k=sin(.pi*(t-a)/(b-a));return k*k
 }
 func talePose(_ i:Int,_ base:Pose)->Pose {
  guard chapter>=0 else{return base}
  let t=CGFloat(tick)/20
  var p=base
  guard pairs[chapter].contains(i) else {
   // Keep the supporting cast quiet while a story plays.
   let still=[phase,174+phase%64,phase,55+phase%92,phase,phase,phase,phase,phase]
   p.frame=still[i];return p
  }
  let first=pairs[chapter][0]==i
  let inoutBeat=smooth((t-0.24)/0.8)-smooth((t-4.65)/1.03)
  let k=inoutBeat
  let side:CGFloat=first ? 1:-1
  let dir:CGFloat=[1,-1,1,1,-1][chapter]
  p.x+=side*dir*k*[12,13,17,3,4][chapter]
  p.angle = -side*dir*k*[2,5,5,2,3][chapter]
  p.y=abs(p.angle)*0.8
  p.scale=1+0.045*k
  switch chapter {
  case 0:
   let hit=bump(t,1.18,2.62)+bump(t,2.64,3.96)
   let wind=bump(t,0.6,1.48)+bump(t,2.25,2.96)
   p.frame=first ? 39:70
   p.x+=side*(11*hit-10*wind)
   p.angle+=side*(5*wind-1*hit)
   p.y+=hit*(first ? 2:33)+bump(t,3.92,4.68)*(first ? 33:19)
   if t>4.7 {p.frame=first ? 61+Int((t-4.7)*20):104+Int((t-4.7)*20)}
  case 1:
   if first {
    p.frame=36+min(51,tick)
    p.angle+=6*bump(t,1.06,2.25)
    p.y+=8*bump(t,1.22,2.25)
   } else {
    p.frame=t<1 ? 85+tick : min(164,124+Int((t-1)*10))
    p.y+=16*bump(t,2.32,2.98)
    p.angle+=4*sin(17*t)*bump(t,2.9,4.15)
    p.scale+=0.047*bump(t,3,3.4)+0.047*bump(t,3.46,3.86)
   }
  case 2:
   if first {
    p.frame=(tick+12)%80
    p.angle-=6*(bump(t,0.6,1.55)+bump(t,1.7,2.45))
    p.y+=13*bump(t,1.68,2.3)
   } else {
    p.frame=t<2.36 ? 26+tick : min(168,123+Int((t-2.36)*18))
    p.y+=39*bump(t,2.34,3.04)+8*bump(t,3.04,3.42)
    p.angle+=8*sin(10*t)*bump(t,2.36,3.78)
   }
  case 3:
   if first {p.frame=(tick+4)%120;p.angle-=2*bump(t,1.3,2.3)}
   else {
    p.frame=56+min(48,tick)
    p.y+=19*bump(t,1.38,2.32)+23*bump(t,3.05,3.75)+14*bump(t,3.75,4.38)
    p.angle-=4*bump(t,2.9,4.4)
   }
  default:
   if first {p.frame=38+min(48,tick);p.angle+=3*bump(t,1.1,2)}
   else {
    p.frame=t<2.15 ? 14 : min(63,32+Int((t-2.15)*21))
    let bow=bump(t,2.32,3.18)+bump(t,3.16,4.02)
    p.angle-=5*bow;p.scale-=0.055*bow
   }
  }
  return p
 }
 func effects(_ c:CGContext){
  guard chapter>=0 else{return}
  let t=CGFloat(tick)/20
  let gold=NSColor(red:1,green:0.73,blue:0.10,alpha:1)
  let pink=NSColor(red:1,green:0.18,blue:0.38,alpha:1)
  func star(_ x:CGFloat,_ y:CGFloat,_ r:CGFloat){
   if r<1{return}
   let path=NSBezierPath()
   for j in 0..<8 {
    let a=CGFloat(j)*CGFloat.pi/4, length=j%2==0 ? r:r*0.29
    let pt=CGPoint(x:x+cos(a)*length,y:y+sin(a)*length)
    if j==0 {path.move(to:pt)}else{path.line(to:pt)}
   }
   path.close();gold.setFill();path.fill();NSColor.white.setStroke();path.lineWidth=2;path.stroke()
  }
  func heart(_ x:CGFloat,_ y:CGFloat,_ r:CGFloat){
   guard r>1 else{return}
   c.saveGState();c.setFillColor(pink.cgColor)
   let p=CGMutablePath();p.move(to:CGPoint(x:x,y:y-r))
   p.addCurve(to:CGPoint(x:x,y:y+r*0.55),control1:CGPoint(x:x-r*2.15,y:y+0.52*r),control2:CGPoint(x:x-r*0.52,y:y+1.53*r))
   p.addCurve(to:CGPoint(x:x,y:y-r),control1:CGPoint(x:x+r*0.52,y:y+1.53*r),control2:CGPoint(x:x+r*2.15,y:y+0.52*r))
   c.addPath(p);c.setStrokeColor(NSColor.white.cgColor);c.setLineWidth(2.6);c.drawPath(using:.fillStroke);c.restoreGState()
  }
  switch chapter {
  case 0:
   for hit:CGFloat in [1.9,3.3] {
    let u=(t-hit+0.06)/0.55
    if u>=0 && u<=1 {
     for j in 0..<5 {
      let angle=CGFloat(j)*0.58+0.41, rad=19+42*u
      star(789+cos(angle)*rad,128+sin(angle)*rad,10*sin(.pi*u))
     }
    }
   }
  case 1:
   let q=smooth((t-1.44)/1.25)
   let r=18*(smooth((t-1.22)/0.29)-smooth((t-2.51)/0.19))
   if r>0.1 {
    c.saveGState();c.translateBy(x:455-149*q,y:77+24*q+17*bump(t,2.32,2.98)+111*4*q*(1-q));c.rotate(by:0.9-2*q)
    c.setFillColor(gold.cgColor);c.setStrokeColor(NSColor.white.cgColor);c.setLineWidth(2.4)
    c.move(to:.init(x:-r,y:0));c.addArc(center:.zero,radius:r,startAngle:.pi,endAngle:2 * .pi,clockwise:false);c.closePath();c.drawPath(using:.fillStroke)
    for d:CGFloat in [-0.52,0,0.52] {c.move(to:.zero);c.addLine(to:.init(x:d*r,y:-0.82*r));c.strokePath()}
    c.restoreGState()
   }
   heart(308,171+22*(t-3.1),17*bump(t,3.1,4.9))
  case 2:
   if t>1.2 && t<2.52 {
    let a=bump(t,1.2,2.52)
    c.saveGState();c.setAlpha(min(1,a*4));c.setLineWidth(6);c.setStrokeColor(gold.cgColor);c.setLineCap(.round)
    for n:CGFloat in [-1,0,1] {c.move(to:.init(x:182,y:157+10*n));c.addLine(to:.init(x:196+13*a,y:157+24*n));c.strokePath()}
    c.restoreGState()
   }
   let r=bump(t,2.45,3.62)
   if r>0.01 {
    c.saveGState();c.setFillColor(gold.cgColor);c.setStrokeColor(NSColor.white.cgColor);c.setLineWidth(2)
    c.translateBy(x:298,y:231);c.scaleBy(x:r,y:r)
    c.addEllipse(in:CGRect(x:-5,y:0,width:10,height:10));c.addRect(CGRect(x:-5,y:16,width:10,height:28));c.drawPath(using:.fillStroke);c.restoreGState()
   }
   heart(189,200,13*bump(t,3.8,5.18))
  case 3:
   let a=smooth((t-1.65)/0.4)-smooth((t-4.12)/0.78)
   let p=pose(5)
   let theta=CGFloat(p.frame)/20*CGFloat.pi
   let x=p.x+64+5*sin(theta)+2*sin(2*theta)
   let y:CGFloat=100
   if a>0 {
    c.saveGState();c.setBlendMode(.screen)
    let grad=CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(),colors:[NSColor(red:1,green:0.70,blue:0.14,alpha:a*0.86).cgColor,NSColor(red:1,green:0.42,blue:0.03,alpha:0).cgColor] as CFArray,locations:[0,1])!
    c.drawRadialGradient(grad,startCenter:.init(x:x,y:y),startRadius:4,endCenter:.init(x:x,y:y),endRadius:62,options:.drawsBeforeStartLocation);c.restoreGState()
    for j in 0..<5 {let q=(t*0.54+CGFloat(j)*0.2).truncatingRemainder(dividingBy:1);star(x+20+23*sin(6*q+CGFloat(j)),y+153*q,10*a*sin(q * .pi))}
   }
  default:
   let u=smooth((t-1.32)/1.55)
   heart(1615-168*u,65+153*u+69*sin(.pi*u),18*(smooth((t-1.12)/0.45)-smooth((t-2.87)/0.35)))
   heart(1460+91*smooth((t-3.28)/1.0),218+24*bump(t,3.26,4.6),16*bump(t,3.2,5.17))
  }
 }
 // Hold the assembled pose just before the normal walk back.
 var encorePending=false
 var performing:Bool {encorePending || continuous}
 func stopPerformance(){
  encorePending=false
  stopStory()
  shot = -1
  heldTicks=0
 }
 var holdGroup=false,heldTicks=0
 var shot = -1
 var onGroup:(()->Void)?
 func gather(){
  guard shot < 0 else {return};stopStory()
  active=Array(repeating:-1,count:9);beat=active
  phase=0;shot=0;heldTicks=0;needsDisplay=true
 }
 func smooth(_ a:CGFloat)->CGFloat{
  let t=min(1,max(0,a));return t*t*(3-2*t)
 }
 struct Pose {
  var x:CGFloat,y:CGFloat,scale:CGFloat,angle:CGFloat,frame:Int
 }
 struct Motion {
  var travel:CGFloat=0, bounce:CGFloat=0, sway:CGFloat=0
  var lead=0
  var reach:CGFloat=0, lift:CGFloat=0, planted:CGFloat=0
 }
 let goals:[CGFloat]=[260,383,514,642,844,997,1136,1272,1404]
 let delays:[CGFloat]=[0.12,0.31,0.22,0,0.08,0.16,0.33,0.19,0.07]
 func motion(_ i:Int)->Motion {
  if shot<0 {return Motion()}
  let t=CGFloat(shot)/20
  let reverse=t>=8
  let delay=delays[i]
  let start=reverse ? 8.03+0.65*delay : 0.84+delay
  let duration:CGFloat=reverse ? 1.68 : 1.89
  let v=min(1,max(0,(t-start)/duration))
  let p=v-0.55*sin(2 * .pi*v)/(2 * .pi)
  var m=Motion()
  m.travel=reverse ? 1-p : p
  if p<=0 || p>=1 {return m}
  let distance=(goals[i]-centers[i])*(reverse ? -1 : 1)
  let count=[8,3,2,2,4,4,4,8,5][i]
  let k=p*CGFloat(count)
  let step=min(count-1,Int(k)),f=k-CGFloat(step)
  let arc=sin(.pi*f)
  let dir:CGFloat=distance<0 ? -1 : 1
  let foot=(step+(distance>0 ? 1 : 0))%2
  let sign:CGFloat=foot==0 ? -1 : 1
  let length=distance/CGFloat(count)
  if [1,2,6,8].contains(i) {
   let glide=smooth((f-0.08)/0.84)
   let fraction=(CGFloat(step)+glide)/CGFloat(count)
   m.travel=reverse ? 1-fraction : fraction
   m.bounce=[0,5,7,0,0,0,13,0,10][i]*arc*arc
   m.sway=sign*arc*2.2-dir*1.5*sin(2 * .pi*f)
  } else if i==5 {
   m.sway=sign*arc*1.9
   m.bounce=2*arc*arc
  } else {
   // Support stays still while the other foot crosses to the next foothold.
   let origin:CGFloat=step==0 ? 0 : -0.5
   let end:CGFloat=step==count-1 ? 1 : 1.5
   m.reach=length*(origin+(end-origin)*smooth(f)-f)
   m.planted=length*(0.5-f)
   if step==0 {m.planted=length*(0.5*smooth(f)-f)}
   if step==count-1 {m.planted=length*(0.5+0.5*smooth(f)-f)}
   m.lift=arc*arc*(i==7 ? 7 : 10)
   m.lead=foot
   m.bounce=3.6*arc*arc
   m.sway=sign*arc*1.4
  }
  return m
 }
 func drawCharacter(_ c:CGContext,_ tile:CGImage,_ i:Int,_ m:Motion,_ a:Pose) {
  let box=CGRect(x:-142,y:-17,width:284,height:310)
  guard [0,3,4,7].contains(i),m.lift>0.0001 else {c.draw(tile,in:box);return}
  let hip:CGFloat=[24,0,0,40,30,0,0,21,0][i]
  let ankle:CGFloat=[13,0,0,21,16,0,0,12,0][i]
  let splitX:CGFloat=i==4 ? -9 : 0
  let left:CGFloat=i==7 ? -55 : -142
  func piece(_ clip:CGRect,_ transform:CGAffineTransform){
   c.saveGState();c.concatenate(transform);c.clip(to:clip);c.draw(tile,in:box);c.restoreGState()
  }
  for side in 0...1 {
   let dx=(side==m.lead ? m.reach : m.planted)/a.scale
   let off:CGFloat=side==0 ? -30 : 30
   let dy=((side==m.lead ? m.lift : 0)-m.bounce)/a.scale-off*sin(a.angle * .pi/180)
   let lo=side==0 ? left : splitX, hi=side==0 ? splitX : 142
   let h=hip-ankle
   let shear=CGAffineTransform(a:1,b:0,c:-dx/h,d:1-dy/h,tx:dx*hip/h,ty:dy*hip/h)
   piece(CGRect(x:lo,y:-17,width:hi-lo,height:ankle+18),CGAffineTransform(translationX:dx,y:dy))
   piece(CGRect(x:lo,y:ankle-0.4,width:hi-lo,height:h+1.4),shear)
  }
  piece(CGRect(x:-142,y:hip-0.5,width:284,height:300),.identity)
  if i==7 {piece(CGRect(x:-142,y:-17,width:87,height:hip+18),.identity)}
 }
 func pose(_ i:Int)->Pose {
  let t=active[i]<0 ? phase : (starts[i]+active[i])%240
  let hop=beat[i]<0 ? 0 : sin(CGFloat(beat[i])*CGFloat.pi/14)
  let rest=Pose(x:centers[i],y:17*hop,scale:1+0.055*hop,angle:0,frame:t)
  if shot<0 {return talePose(i,rest)}
  let sec=CGFloat(shot)/20
  let d=delays[i]
  let m=motion(i)
  let progress=m.travel
  let poseTime=smooth((sec-2.85-d)/0.62)-smooth((sec-7.48-d*0.35)/0.53)
  let dest=goals
  let tilt:[CGFloat]=[-10,-3,-3,-2,0,3,1,4,9]
  let zoom:[CGFloat]=[1.13,1.04,1.16,1.22,1.23,1.11,1.04,1.12,1.10]
  let steps=m.bounce
  let bob=sin((sec+CGFloat(heldTicks)/20-3-d)*CGFloat.pi*0.9)*poseTime
  let lean=poseTime*tilt[i]+m.sway+bob*0.8
  var frame=t
  // Keep expressions moving during the long pose without restarting the walk.
  let shot=self.shot==148 && heldTicks>0 ? 88+abs(60-heldTicks%120) : self.shot
  if shot<19 && i==3 {frame=shot+3}
  else if shot<200 {
   switch i {
   case 0:frame=shot<55 ? 38+shot/3 : (shot-55)%100
   case 1:frame=shot>162 ? shot : shot<53 ? 63+shot : min(164,116+(shot-53)/2)
   case 2:frame=(shot+40)%210
   case 3:frame=shot>160 ? 112+min(36,(shot-160)) : shot<45 ? 20+shot/4 : 56+(shot-45)/2
   case 4:frame=shot+4
   case 5:frame=shot
   case 6:frame=shot>153 ? 125+(shot-153)/2 : shot
   case 7:frame=shot+12
   default:frame=shot
   }
  }
  let x=centers[i]+(dest[i]-centers[i])*progress
  let pop=sin(.pi*smooth((sec-2.83-d)/0.63))
  return Pose(x:x,y:steps+pop*6+(holdGroup ? 28*hop:0)+poseTime*[10,5,3,2,0,5,1,4,9][i],scale:1+(zoom[i]-1)*progress+0.018*pop+0.004*bob,angle:lean,frame:frame)
 }
 let order=[0,7,5,2,4,3,8,1,6]
 func target(_ p:NSPoint)->Int {
  let x=p.x*1720/bounds.width,y=p.y*1720/bounds.width
  guard bounds.contains(p),y>1 else{return -1}
  for i in order.reversed() {
   let a=pose(i), h=(y-a.y)/a.scale
   let dx=(x-a.x)/a.scale+h*sin(a.angle * .pi/180)
   if abs(dx)<[66,78,70,77,76,92,65,72,72][i] && h>0 && h<[202,157,209,220,218,237,147,204,186][i] {return i}
  }
  return -1
 }
 override func acceptsFirstMouse(for event:NSEvent?)->Bool {true}
 override func mouseDown(with event:NSEvent) {
  let i=target(event.locationInWindow)
  guard i>=0 else{return}
  react?(i,event.clickCount)
 }
 override func draw(_ dirtyRect:NSRect) {
  let c=NSGraphicsContext.current!.cgContext
  c.clear(bounds);c.interpolationQuality = .high
  let s=bounds.width/1720
  for i in order {
   let a=pose(i)
   c.saveGState()
   c.translateBy(x:a.x*s,y:a.y*s+1)
   c.rotate(by:a.angle * .pi/180)
   c.scaleBy(x:s*a.scale,y:s*a.scale)
   drawCharacter(c,tiles[i][index[a.frame][i]],i,motion(i),a)
   c.restoreGState()
  }
  c.saveGState();c.scaleBy(x:s,y:s)
  if bridge.sparkle && bridge.enabled && !busy {
   for i in 0..<9 where beat[i]>=0 {
    let t=CGFloat(beat[i])/15
    NSColor.systemYellow.withAlphaComponent(1-t).setFill()
    for j in -1...1 {
     let x=centers[i]+CGFloat(j)*(22+42*t), y=215+60*t-CGFloat(abs(j)*23)
     NSBezierPath(roundedRect:NSRect(x:x-3,y:y-11,width:6,height:22),xRadius:3,yRadius:3).fill()
     NSBezierPath(roundedRect:NSRect(x:x-10,y:y-3,width:20,height:6),xRadius:3,yRadius:3).fill()
    }
   }
  }
  effects(c);c.restoreGState()
 }
}
final class Agent:NSObject,NSApplicationDelegate,NSMenuDelegate {
 let panel=NSPanel(contentRect:.zero,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
 let view=Portrait()
 var item:NSStatusItem!
 var timer:Timer?
 var size=min(5,max(0,defaults.object(forKey:"size") as? Int ?? 2))
 var lift=min(200,max(0,defaults.integer(forKey:"lift")))
 var paused=false, hidden=false, through=defaults.bool(forKey:"through")
 var auto=true
 var remaining=Int.random(in:6000...18000), previous = -1
 func randomStory(){
  let n=(0...4).filter{$0 != previous}.randomElement()!
  view.playStory(n);previous=n;remaining=Int.random(in:6000...18000)
 }
 var dwellEnabled=true
 var clickEnabled=true
 var pending:(actor:Int, deadline:TimeInterval)?
 var since:TimeInterval=0
 var consumed=false
 var anchor=NSPoint.zero
 var lastActorStory=[Int](repeating:-1,count:9)
 func clearInput(){pending=nil;last = -1;consumed=false;since=0}
 func trigger(_ i:Int){
  let list=view.pairs.indices.filter{view.pairs[$0].contains(i)}
  guard let n=list.first(where:{$0 != lastActorStory[i]}) ?? list.first else{return}
  if n==view.chapter && view.tick<15 {return}
  lastActorStory[i]=n
  previous=n;remaining=Int.random(in:6000...18000)
  view.playStory(n)
 }
 func click(_ i:Int,_ count:Int,_ now:TimeInterval){
  guard !view.performing,!through,!hidden,!paused else{return}
  pending=nil;consumed=true
  if count==2 {view.onGroup?();return}
  guard count==1,view.shot<0 else{return}
  if clickEnabled || bridge.click {pending=(i,now+NSEvent.doubleClickInterval+0.03)}
  if !clickEnabled && !view.busy {view.greet(i)}
 }
 func track(_ point:NSPoint,now:TimeInterval,dragging:Bool){
  guard !view.performing && !paused && !hidden && !bridge.directing else{clearInput();panel.ignoresMouseEvents=true;return}
  let hit=view.target(point)
  let pass=through || hit<0
  if panel.ignoresMouseEvents != pass {panel.ignoresMouseEvents=pass}
  if let task=pending, now>=task.deadline {
   pending=nil
   if !through && view.shot<0 {bridge.clicked(task.actor);if clickEnabled {trigger(task.actor)}}
  }
  if view.busy {
   consumed=true;last=hit;anchor=point
   return
  }
  // An animated head can move away from a stationary pointer.
  let moved=hypot(point.x-anchor.x,point.y-anchor.y)
  if hit != last && (moved>2 || (last<0 && !consumed)) {
   last=hit;anchor=point;since=now;consumed=false
   if hit>=0 && !dragging && pending==nil {view.greet(hit)}
  }
  guard hit>=0 && last==hit else{return}
  if dragging || moved>6 {anchor=point;since=now}
  if dwellEnabled && pending==nil && !consumed && !dragging && now-since>=1.2 {
   consumed=true;trigger(hit)
  }
 }
 var ticks=0, last = -1
 func applicationDidFinishLaunching(_ note:Notification){
  do {try view.load()}catch {NSApp.terminate(nil);return}
  panel.backgroundColor = .clear;panel.isOpaque=false;panel.hasShadow=false
  panel.hidesOnDeactivate=false;panel.level = .floating
  panel.collectionBehavior=[.canJoinAllSpaces,.stationary,.ignoresCycle,.fullScreenNone]
  panel.isReleasedWhenClosed=false;panel.contentView=view;panel.ignoresMouseEvents=true
  view.react={ [weak self] i,count in self?.click(i,count,ProcessInfo.processInfo.systemUptime) }
  view.onGroup={ [weak self] in self?.pending=nil;self?.view.gather() }
  item=NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)
  if let image=NSImage(named:"LambTemplate"){
   image.size=NSSize(width:18,height:18);image.isTemplate=true
   item.button?.image=image
   item.button?.setAccessibilityLabel("小羊桌面烟花")
  } else {item.button?.title="小羊桌面烟花"}
  item.button?.toolTip="小羊桌面烟花"
  let m=NSMenu();m.delegate=self;item.menu=m
  guardScreen()
  if CommandLine.arguments.contains("--village-test") || CommandLine.arguments.contains("--link-test") {updateIdle(0)}
  if CommandLine.arguments.contains("--village-test"){
   through=false;clickEnabled=true;dwellEnabled=true
   func point(_ i:Int)->NSPoint {NSPoint(x:centers[i]*view.bounds.width/1720,y:80*view.bounds.width/1720)}
   func press(_ i:Int,_ count:Int){
    let e=NSEvent.mouseEvent(with:.leftMouseDown,location:point(i),modifierFlags:[],timestamp:ProcessInfo.processInfo.systemUptime,windowNumber:panel.windowNumber,context:nil,eventNumber:count,clickCount:count,pressure:1)!
    view.mouseDown(with:e)
   }
   for i in 0..<9 {
    clearInput();view.stopStory()
    track(point(i),now:1,dragging:false)
    track(point(i),now:2.1,dragging:false);precondition(!view.busy)
    track(point(i),now:2.25,dragging:false)
    precondition(view.pairs[view.chapter].contains(i))
    let first=view.chapter
    for _ in 0..<120 {view.advance()}
    track(point(i),now:12,dragging:false);precondition(!view.busy)
    press(i,1);precondition(!view.busy && pending != nil)
    track(point(i),now:pending!.deadline+0.1,dragging:false)
    precondition(view.pairs[view.chapter].contains(i))
    if i==1 {precondition(view.chapter != first)}
    view.stopStory();press(i,1);press(i,2)
    precondition(view.shot==0 && view.chapter == -1 && pending==nil)
    view.shot = -1
   }
   view.playStory(2);track(point(0),now:0,dragging:false);view.stopStory();track(point(0),now:4,dragging:false);precondition(!view.busy)
   clearInput();through=true;press(0,1);precondition(pending==nil)
   through=false;track(point(2),now:0,dragging:false);track(.init(x:-10,y:-10),now:0.6,dragging:false)
   track(point(2),now:1.3,dragging:false);precondition(!view.busy)
   track(point(2),now:2.6,dragging:false);precondition(view.chapter==1)
   track(point(4),now:5,dragging:false);precondition(view.chapter==1)
   view.stopStory();clearInput();paused=true;press(4,1);precondition(pending==nil)
   paused=false;dwellEnabled=false;track(point(0),now:8,dragging:false);track(point(0),now:20,dragging:false)
   precondition(!view.busy)
   print("PASS: all 9 hover, click, double click, replay lock, leave, pause, pass-through, switches")
   print("idle:",idleSeconds() as Any)
   paused=false;view.playStory(3)
   let f=view.tick
   func signal(_ event:String){screenEvent(Notification(name:Notification.Name(event)))}
   signal("com.apple.screensaver.didstart")
   position();step()
   precondition(timer==nil && !panel.isVisible && f==view.tick)
   signal("com.apple.screenIsLocked");signal("com.apple.screensaver.didstop")
   precondition(!panel.isVisible && !blockers.isEmpty)
   screenEvent(Notification(name:NSWorkspace.screensDidSleepNotification))
   signal("com.apple.screenIsUnlocked")
   precondition(timer==nil && !panel.isVisible)
   screenEvent(Notification(name:NSWorkspace.screensDidWakeNotification))
   updateIdle(0);precondition(panel.isVisible && timer != nil)
   updateIdle(301)
   precondition(!idleStopped && timer != nil)
   view.stopPerformance()
   // The earlier click tests left portrait shells in flight.
   precondition(bridge.active(bridge.fx))
   updateIdle(301);precondition(!idleStopped)
   bridge.fx.auto=false;bridge.fx.sound=false
   bridge.fx.advance(bridge.fx.clock+6)
   precondition(!bridge.active(bridge.fx))
   updateIdle(301);step()
   precondition(timer==nil && idleTimer != nil && idleStopped)
   updateIdle(0);precondition(timer != nil && idleTimer==nil)
   hidden=true;paused=true;signal("com.apple.screensaver.didstart");signal("com.apple.screensaver.didstop")
   precondition(!panel.isVisible && paused)
   print("PASS: simulated idle, screensaver, overlapping lock and display sleep, resume and hidden state")
   exit(0)
  }else{
   DispatchQueue.main.asyncAfter(deadline:.now()+1.2){[weak self] in
    guard let self,!self.hidden,!self.paused,!self.view.busy,CommandLine.arguments.contains("--demo") else{return}
    self.view.playStory(0,marathon:true)
   }
  }
 }
 var blockers=Set<String>()
 var idleTimer:Timer?
 var idleStopped=false
 func idleSeconds()->Double? {
  let service=IOServiceGetMatchingService(kIOMainPortDefault,IOServiceMatching("IOHIDSystem"))
  guard service != 0 else{return nil}
  defer {IOObjectRelease(service)}
  let value=IORegistryEntryCreateCFProperty(service,"HIDIdleTime" as CFString,kCFAllocatorDefault,0)?.takeRetainedValue() as? NSNumber
  return value.map{$0.doubleValue/1e9}
 }
 func guardScreen(){
  let notices=DistributedNotificationCenter.default()
  for key in ["com.apple.screensaver.didstart","com.apple.screensaver.didstop","com.apple.screenIsLocked","com.apple.screenIsUnlocked"] {
   notices.addObserver(self,selector:#selector(screenEvent(_:)),name:Notification.Name(key),object:nil,suspensionBehavior:.deliverImmediately)
  }
  for name in [NSWorkspace.willSleepNotification,NSWorkspace.didWakeNotification,NSWorkspace.screensDidSleepNotification,NSWorkspace.screensDidWakeNotification,NSWorkspace.sessionDidResignActiveNotification,NSWorkspace.sessionDidBecomeActiveNotification] {
   NSWorkspace.shared.notificationCenter.addObserver(self,selector:#selector(screenEvent(_:)),name:name,object:nil)
  }
  updateIdle(idleSeconds())
 }
 @objc func screenEvent(_ note:Notification){
  switch note.name {
  case NSWorkspace.willSleepNotification:blockers.insert("mac")
  case NSWorkspace.didWakeNotification:blockers.remove("mac")
  case NSWorkspace.screensDidSleepNotification:blockers.insert("display")
  case NSWorkspace.screensDidWakeNotification:blockers.remove("display")
  case NSWorkspace.sessionDidResignActiveNotification:blockers.insert("user")
  case NSWorkspace.sessionDidBecomeActiveNotification:blockers.remove("user")
  case Notification.Name("com.apple.screensaver.didstart"):blockers.insert("saver")
  case Notification.Name("com.apple.screensaver.didstop"):blockers.remove("saver")
  case Notification.Name("com.apple.screenIsLocked"):blockers.insert("lock")
  case Notification.Name("com.apple.screenIsUnlocked"):blockers.remove("lock");blockers.remove("saver")
  default:return
  }
  if blockers.isEmpty {updateIdle(idleSeconds())}
  else {
   idleTimer?.invalidate();idleTimer=nil
   stopDrawing()
   panel.orderOut(nil)
  }
 }
 func stopDrawing(){
  timer?.invalidate();timer=nil
  clearInput();panel.ignoresMouseEvents=true
 }
 func updateIdle(_ seconds:Double?){
  guard blockers.isEmpty else{return}
  let show=bridge.sky
  // Keyboard inactivity is normal while watching a show. Keep both layers
  // ticking through the next launch, the final clear and the cast's return.
  let nearShow=(show.deadline?.timeIntervalSinceNow ?? .infinity)<=15 || show.clock<show.finaleEnd
  let playing=show.auto || bridge.active(show) || bridge.active(bridge.fx)
     || bridge.dirty || bridge.directing || view.performing || view.busy
  idleStopped=(seconds ?? 0)>=300 && !nearShow && !playing
  if idleStopped {
   stopDrawing()
   if idleTimer==nil {
    idleTimer=Timer(timeInterval:1,repeats:true){[weak self] _ in
     guard let self else{return};self.updateIdle(self.idleSeconds())
    }
    if let idleTimer {RunLoop.main.add(idleTimer,forMode:.common)}
   }
   return
  }
  idleTimer?.invalidate();idleTimer=nil
  if timer==nil {
   position()
   let tick=Timer(timeInterval:0.05,repeats:true){[weak self] _ in self?.step()}
   timer=tick
   RunLoop.main.add(tick,forMode:.common)
  }
 }
 func position(){
  guard blockers.isEmpty && !idleStopped else{return}
  guard let screen=NSScreen.screens.first else{return}
  let f=screen.visibleFrame,w=min(sizes[size],f.width-16)
  let r=NSRect(x:round(f.midX-w/2),y:f.minY+CGFloat(lift),width:w,height:ceil(w*340/1720))
  if panel.frame != r {panel.setFrame(r,display:true)}
  if hidden {panel.orderOut(nil)} else if !panel.isVisible {panel.orderFrontRegardless()}
 }
 func step(){
  guard blockers.isEmpty && !idleStopped && !bridge.frozen else{return}
  ticks+=1
  if ticks%60==0 {updateIdle(idleSeconds());if idleStopped {return}}
  if ticks%15==0 {position()}
  if hidden || !panel.occlusionState.contains(.visible){clearInput();return}
  let point=panel.mouseLocationOutsideOfEventStream
  track(point,now:ProcessInfo.processInfo.systemUptime,dragging:NSEvent.pressedMouseButtons != 0)
  if !paused {
   bridge.poseTick()
   if auto && !bridge.directing && !view.busy && pending==nil && last<0 {
    remaining-=1
    if remaining<=0 {randomStory();view.spontaneous=true}
   }
   view.advance()
  }
 }
 func menuNeedsUpdate(_ m:NSMenu){
  m.removeAllItems()
  func add(_ title:String,_ id:Int,_ key:String="",_ check:Bool=false){
   let a=m.addItem(withTitle:title,action:#selector(action(_:)),keyEquivalent:key)
   a.tag=id;a.target=self;if check{a.state = .on}
  }
  let show=bridge.sky
  if let date=show.deadline {
   let stamp=DateFormatter();stamp.dateFormat="M月d日 HH:mm:ss"
   add(show.presets[show.selected]+" · "+stamp.string(from:date),47,"",true)
   add("取消倒计时",48)
  } else {
   add("开启跨年倒计时 · 2027",45)
   m.items.last?.image=NSImage(systemSymbolName:"clock",accessibilityDescription:nil)
   add("跨年试演 10 秒",46)
  }
  m.addItem(.separator())
  if !view.holdGroup {add(view.performing ? "结束烟花合影秀":"烟花合影秀",9)}
  add("自动烟花",42,"",show.resumeAutomatic ?? show.auto)
  add("音效",49,"",show.sound)
  let village=NSMenu()
  func extra(_ title:String,_ id:Int,_ checked:Bool=false){
   let a=village.addItem(withTitle:title,action:#selector(action(_:)),keyEquivalent:"")
   a.tag=id;a.target=self;if checked {a.state = .on}
  }
  extra("上移一点",5);extra("下移一点",6);extra("恢复默认位置",7)
  village.addItem(.separator())
  extra(hidden ? "显示角色":"隐藏角色",3)
  extra(paused ? "继续角色动画":"暂停角色动画",2)
  extra("鼠标穿透",4,through)
  let actors=m.addItem(withTitle:"人物与位置",action:nil,keyEquivalent:"")
  m.setSubmenu(village,for:actors)
  m.addItem(.separator())
  add(bridge.frozen ? "继续全部":"暂停全部",44)
  add("设置…",40,",")
  add("退出小羊桌面烟花",8,"q")
  if show.finalCount {m.item(withTag:42)?.action=nil}
  for a in m.items where [9,45,46].contains(a.tag) && (bridge.frozen || show.finalCount) {
   a.action=nil
  }

 }
 @objc func action(_ sender:NSMenuItem){
  clearInput()
  switch sender.tag {
  case 45,46:bridge.sky.quickNewYear(trial:sender.tag==46);return
  case 47:bridge.sky.openPanel();preferences.tabs.selectedSegment=0;preferences.switchPage();return
  case 48:bridge.sky.cancelTimer();return
  case 40:bridge.sky.openPanel();return
  case 49:bridge.setSound(!bridge.sky.sound);return
  case 42:bridge.sky.pauseShow();return
  case 44:bridge.freeze();return
  case 9:
   guard !view.holdGroup && !bridge.directing && !bridge.sky.finalCount && !bridge.frozen else{return}
   if view.performing {view.stopPerformance()}
   else {
    hidden=false;paused=false
    view.stopPerformance();view.gather();view.encorePending=true
    bridge.sky.volley()
   }
   position();return
  case 2:paused.toggle()
  case 3:hidden.toggle()
  case 4:through.toggle()
  case 5:lift=min(200,lift+5)
  case 6:lift=max(0,lift-5)
  case 7:lift=0
  case 8:NSApp.terminate(nil);return
  default:return
  }
  defaults.set(size,forKey:"size");defaults.set(lift,forKey:"lift");defaults.set(through,forKey:"through")
  position()
 }
 func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows flag:Bool)->Bool {hidden=false;paused=false;view.gather();position();return true}
}
