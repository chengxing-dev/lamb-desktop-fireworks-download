import AppKit
import CoreText

// Sample the supplied cast and font silhouettes once. Each ember keeps its
// own phase and trajectory across frames, independent of display refresh.
struct Opening {
 static let ignition=1.11, burstY=487.0
 struct Ember {
  let x,y,phase,seed,heat,lag:Double
 }
 var groups=[[Ember]]()
 init(){
  var rng=Rand(s:20270101)
  func spark(_ x:Double,_ y:Double,_ gain:Double)->Ember {
   Ember(x:x,y:y,phase:rng.r()*tau,seed:rng.r(),heat:gain*(0.5+rng.r()),lag:rng.r())
  }
  for (n,ch) in "2027新年快乐".enumerated(){
   let c=CGContext(data:nil,width:256,height:256,bitsPerComponent:8,bytesPerRow:256,space:CGColorSpaceCreateDeviceGray(),bitmapInfo:0)!
   let face=NSFont(name:n<4 ? "AvenirNext-DemiBold":"STXingkaiSC-Bold",size:200) ?? NSFont.systemFont(ofSize:200,weight:.medium)
   let line=CTLineCreateWithAttributedString(NSAttributedString(string:String(ch),attributes:[.font:face,.foregroundColor:NSColor.white]))
   let b=CTLineGetImageBounds(line,c)
   c.translateBy(x:128,y:128)
   let k=n<4 ? 188/b.height:125/max(b.width,b.height)
   c.scaleBy(x:k,y:k)
   c.textPosition=CGPoint(x:-b.midX,y:-b.midY)
   CTLineDraw(line,c)
   let pixels=c.data!.assumingMemoryBound(to:UInt8.self)
   var group=[Ember]()
   for y in 1..<255 {for x in 1..<255 {
    let i=y*256+x
    guard pixels[i]>100 else{continue}
    let rim=min(pixels[i-1],pixels[i+1],pixels[i-256],pixels[i+256])<100
    if rng.r()>(rim ? 0.68:(n<4 ? 0.24:0.43)){continue}
    let spread=rng.r()<0.12 ? 12.0:2.5
    group.append(spark(Double(x-128)+(rng.r()-0.5)*spread,Double(y-128)+(rng.r()-0.5)*spread,rim ? 1.2:1))
   }}
   groups.append(group)
  }
  for id in 0...2 {
   var group=[Ember]()
   for m in sampleCast(id,0,0) where m.edge {
    group.append(spark(m.p.x,m.p.y,1.15))
    if rng.r()<0.47 {group.append(spark(m.p.x+rng.r()*4-2,m.p.y+rng.r()*4-2,0.66))}
   }
   groups.append(group)
  }
 }
}

extension Show {
 func openingShade(_ ctx:CGContext){
  let t=clock-reveal
  guard t>1 && t<titleEnd else{return}
  let strength=ease((t-1)/0.8)*ease((titleEnd-t)/0.8)
  let colors=[rgba(0x070916,0.36*strength),rgba(0x0b0e1e,0.24*strength),rgba(0x080a18,0)]
  let g=CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(),colors:colors as CFArray,locations:[0,0.49,1])!
  ctx.saveGState()
  ctx.translateBy(x:Double(sky.W)/2,y:Double(sky.H)/2-134)
  ctx.scaleBy(x:1.58+0.38*ease((t-3.5)/0.68),y:1)
  ctx.drawRadialGradient(g,startCenter:.zero,startRadius:0,endCenter:.zero,endRadius:462,options:[])
  ctx.restoreGState()
 }
 func festival(){
  let t=clock-reveal
  guard !finalCount && t>0.82 && t<titleEnd else{return}
  let ox=Double(sky.W)/2, oy=Double(sky.H)/2-450
  let blast=t-Opening.ignition
  if blast>=0 && blast<2.18 {titleBurst(blast,ox,oy+Opening.burstY)}
  fountains(t,ox,oy)
  for i in 0..<11 {
   let sheep=i>=8, digit=i<4
   if !digit && !sheep && !captions {continue}
   let j=Double(i%4)
   let start=sheep ? 3.72+0.24*j:(digit ? Opening.ignition:Opening.ignition+0.12+0.22*j)
   let age=t-start
   let release=t-(sheep ? 5.41:3.35)
   if age<=0 || release>0.84 {continue}
   let x=ox+(sheep ? [0.0,-386,386][i-8]:(j-1.5)*(digit ? 158:149))
   let bounce=sin(age*4.6)*12
   let y=oy+(sheep ? (i==8 ? 236:306)-bounce:(digit ? (captions ? 190:287):361))
   let size=sheep ? (i==8 ? 1.32:1.03):1
   let tone=digit ? V(255,183,73):(sheep ? [V(255,199,98),V(255,162,152),V(255,215,128)][i-8]:V(255,228,174))
   let duration=digit ? 0.54:0.34
   let lift=age/duration
   for (index,e) in opening.groups[i].enumerated() {
    let travel=min(1,max(0,(lift-e.lag*0.09)/(0.72+e.seed*0.19)))
    let progress=sheep ? ease((lift-e.lag*0.26)/0.74):1-pow(1-travel,2.45)
    if progress<=0 {continue}
    let fall=max(0,release-e.lag*0.17)*1.4
    let fade=1-ease((fall-0.09)/(0.42+0.41*e.seed))
    if fade<=0 {continue}
    let phase=e.phase+t*(3+6*e.seed)
    let flicker=sin(phase)
    let spread=1-progress
    let radius=spread*(sheep ? 132:0)*(0.5+e.seed)
    let dx=cos(e.phase)*radius+fall*(e.seed-0.5)*154
    let dy=sin(e.phase)*radius+fall*fall*(146+185*e.seed)-fall*36*e.lag
    let startY=oy+Opening.burstY
    let tx=x+size*e.x,ty=y+size*e.y
    let q=sheep ? 1:progress
    let u=ox+(tx-ox)*q+dx+flicker*0.75
    let v=startY+(ty-startY)*q-72*q*(1-q)+dy+cos(phase)*0.75
    if !sheep && spread>0.03 && index%5==0 {
     let length=0.24*spread
     for n in 1...10 {
      let w=Double(n)/10, back=min(q,length*w)
      sky.dot(u-(tx-ox)*back,v-(ty-startY)*back,gold*((1-w)*spread*0.82))
     }
    }
    let intensity=fade*sqrt(progress)*e.heat*(1.12+0.61*flicker)
    let color=tone*intensity
    sky.dot(u,v,color*2.25)
    sky.glow(u,v,2,color*(sheep ? 0.78:0.41))
    if index%6==0 {sky.glow(u,v,7,color*0.11)}
    if index%41==0 && flicker>0.67 {light(u,v,(flicker-0.67)*intensity*1.65)}
    if fall>0.05 || (sheep && spread>0.1) {
     for n in 1...3 {
      let l=Double(n)
      sky.dot(u+l*radius*cos(e.phase)*0.016,v-l*fall*3.4+l*radius*sin(e.phase)*0.016,color*(1-l*0.24))
     }
    }
   }
  }
 }
}

extension Show {
 // Stagger low fan volleys under the main bursts. Sample each ballistic
 // trail analytically so its length stays stable when frames are skipped.
 func fountains(_ t:Double,_ ox:Double,_ oy:Double){
  for beat in 0..<9 {
   let age=t-0.96-Double(beat)*0.535
   if age<0 || age>1.62 {continue}
   let center=beat%3==0
   for side in (center ? [0.0]:[-1.0,1.0]) {
    var rng=Rand(s:UInt64(873+beat))
    let x=ox+side*(beat%3==1 ? 293:514)
    let y=oy+(center ? 651:681)
    let tone=center ? V(255,202,111):(beat%3==1 ? V(255,127,98):V(144,184,255))
    for i in -8...8 {
     let f=Double(i)/8
     let a=age-abs(f)*0.106
     let theta=f*(center ? 1.27:1.06)
     let speed=(center ? 601.0:476.0)*(0.81+0.24*rng.r())
     let vx=sin(theta)*speed, vy=cos(theta)*speed
     let fade=ease((1.36-a)/0.67)
     if a<0 || fade<=0 {continue}
     for n in 0..<88 {
      let k=Double(n)/88
      let u=a-k*0.58
      let scatter=rng.r()-0.5
      let heat=rng.r()
      if u<0 {continue}
      let d=(1-exp(-1.25*u))/1.25
      let px=x+vx*d+scatter*(2+k*17)
      let py=y-vy*d+134*u*u+scatter*13*k
      let c=(tone+white*heat*0.48)*(fade*(1-k)*(0.41+heat))
      sky.dot(px,py,c*2.4)
      if n%3==0 {sky.glow(px,py,5,c*0.29)}
      if n==0 {sky.glow(px,py,12,c*0.38)}
     }
    }
   }
  }
 }
}

extension Show {
 // One central shell: a pink peony, long gold spokes and a crown of
 // ballistic embers. The letter particles originate at this same point.
 func titleBurst(_ a:Double,_ x:Double,_ y:Double){
  var rng=Rand(s:202712)
  let flash=exp(-a*8)
  sky.glow(x,y,240,V(255,151,78)*(0.65*exp(-a*3)+flash))
  sky.glow(x,y,118,white*(flash*3.3))
  sky.glow(x,y,46,white*(flash*6))
  for i in 0..<452 {
   rng=Rand(s:UInt64(202712+i*13841))
   let ray=i<144
   let angle=ray ? Double(i)*tau/144+0.014*rng.r():rng.r()*tau
   let speed=ray ? 340+210*rng.r():72+120*rng.r()
   let vx=cos(angle)*speed
   let vy=sin(angle)*speed*(ray ? 0.46:0.92)
   let life=ray ? 1.26+0.9*rng.r():0.66+0.65*rng.r()
   if a>=life {continue}
   let tint=ray ? V(255,189+50*rng.r(),99+57*rng.r()):V(255,76+96*rng.r(),139)
   let c=(tint+white*flash)*(ease((life-a)/(life*0.70))*(0.62+rng.r()*0.59))
   let reach=1-exp(-a*(ray ? 2.82:3.65))
   let tail=max(0,a-(ray ? 0.47:0.23))
   let length=reach-1+exp(-tail*(ray ? 2.82:3.65))
   let px=x+vx*reach,py=y+vy*reach+53*a*a
   sky.glow(px,py,6,c*0.47)
   sky.dot(px,py,c*2.8)
   let steps=max(1,Int(speed*length))
   for k in 1...steps {
    let d=Double(k)/Double(steps)
    let u=px-vx*length*d
    let v=py-vy*length*d-53*(a*a-tail*tail)*d
    let heat=(1-d)*(0.34+1.12*rng.r())
    sky.dot(u,v,c*heat)
    if k%6==0 {sky.glow(u,v,4,c*(heat*0.23))}
   }
  }
 }
}
