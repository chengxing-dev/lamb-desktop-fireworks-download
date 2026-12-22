import CoreText
import AVFoundation
import AppKit
import ImageIO
typealias V = SIMD3<Double>
let gold = V(255,160,52), white = V(255,240,209)
let palette = [V(60,162,255),V(255,55,99),V(255,144,26),V(45,241,183),V(187,95,255),V(255,89,42)]
let tau = Double.pi*2
struct Rand {
 var s:UInt64
 mutating func r()->Double { s = s &* 6364136223846793005 &+ 1442695040888963407; return Double(s>>32)/4294967296 }
}
func pack(_ c:V)->UInt32 {
 let r=UInt32(min(255,max(0,c.x))),g=UInt32(min(255,max(0,c.y))),b=UInt32(min(255,max(0,c.z)))
 // Premultiplied BGRA. No light means no coverage of the desktop.
 return (max(r,g,b)<<24) | (r<<16) | (g<<8) | b
}
func unpack(_ p:UInt32)->V { V(Double((p>>16)&255),Double((p>>8)&255),Double(p&255)) }
let W=1440,H=900,sea=704
final class Sky {
 let W:Int,H:Int
 let data:UnsafeMutablePointer<UInt32>
 var sx:Double {Double(W)/1440}
 var sy:Double {Double(H)/900}
 deinit {data.deallocate()}
 @inline(__always) func add(_ x:Int,_ y:Int,_ c:V) {
  if x>=0 && x<W && y>=0 && y<H {
   let i=y*W+x
   data[i]=pack(unpack(data[i])+c)
  }
 }
 func dot(_ x:Double,_ y:Double,_ c:V) {
  let i=Int(floor(x)),j=Int(floor(y)),u=x-Double(i),v=y-Double(j)
  add(i,j,c*((1-u)*(1-v)));add(i+1,j,c*(u*(1-v)));add(i,j+1,c*((1-u)*v));add(i+1,j+1,c*(u*v))
 }
 func glow(_ x:Double,_ y:Double,_ r:Int,_ c:V) {
  let a=Int(x),b=Int(y),k=1/Double(r*r)
  for j in -r...r {
   let v=1-Double(j*j)*k
   for i in -r...r {
    let f=v-Double(i*i)*k
    if f>0 {add(a+i,b+j,c*(f*f*f))}
   }
  }
 }
 init(_ width:Int=1440,_ height:Int=900){
  W=width;H=height
  data=UnsafeMutablePointer<UInt32>.allocate(capacity:W*H)
  data.initialize(repeating:0,count:W*H)
 }
 func reset(){data.update(repeating:0,count:W*H)}
 func image()->CGImage {
  let d=Data(bytes:data,count:W*H*4)
  return CGImage(width:W,height:H,bitsPerComponent:8,bitsPerPixel:32,bytesPerRow:W*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:[.byteOrder32Little,CGBitmapInfo(rawValue:CGImageAlphaInfo.premultipliedFirst.rawValue)],provider:CGDataProvider(data:d as CFData)!,decode:nil,shouldInterpolate:true,intent:.defaultIntent)!
 }
}
struct Shell {
 var carriesText=false,carriesPortrait=false
 var time:Double
 let x:Double,y:Double,id:Int,style:Int,seed:UInt64
 var origin:NSPoint?=nil
 var burstScale=1.0
 var rapid=false
 var titleShell=false
 var start:Double { origin.map{Double($0.x)} ?? (540+72*Double(id)) }
 func flight(_ t:Double,_ sky:Sky)->(Double,Double){
  let u=max(0,min(1,t+1))
  if titleShell {return (Double(sky.W)/2,Double(sky.H)/2+y-450+(894-y)*pow(1-u,1.68))}
  return ((start+(x-start)*u)*sky.sx+sin(u*tau)*9,(y+((origin.map{Double($0.y)} ?? 894)-y)*pow(1-u,1.68))*sky.sy)
 }
 func paint(_ sky:Sky,_ now:Double){
  let t=now-time,color=palette[id]
  if t < -1 || t>3.4 {return}
  var g=Rand(s:seed)
  if t<0.65 {
   for i in 0..<340 {
    let age=Double(i)/480
    let a=t-age
    if a>0 || a < -1 {continue}
    let (u,v)=flight(a,sky)
    let dx=(g.r()-0.5)*age*82,dy=age*age*155*g.r()
    let c=(gold+color*0.45)*pow(1-age/0.71,2)*g.r()
    sky.dot(u+dx,v+dy,c*3)
    sky.glow(u+dx,v+dy,4,c*0.27)
   }
   if t<0 {
    let (u,v)=flight(t,sky)
    sky.glow(u,v,72,color*0.48);sky.glow(u,v,24,white*0.85)
    return
   }
  }
  if titleShell {return} // Opening draws the burst and its lettering together.
  g=Rand(s:seed &+ 223)
  let x=self.x*sky.sx,y=self.y*sky.sy
  let willow=style==1
  let base=willow ? gold : color
  let flash=exp(-t*11)
  if t<1.7 {sky.glow(x,y,260,base*min(1,burstScale)*(0.16*exp(-t*1.6)+0.37*flash))}
  if t<0.6 {sky.glow(x,y,86,white*(1.6*flash));sky.glow(x,y,32,white*(5*flash))}
  // 与表情共用烟花轨迹，焰字下方的内层火星稍淡，只调整新增光量。
  let outerGain=carriesPortrait ? (willow ? 0.43 : 0.64) : (carriesText ? 0.58 : 1.0)
  let particleCount=Int((willow ? 228.0:325.0)*burstScale*(rapid ? 0.63:1))
  for i in 0..<particleCount {
   let angle=g.r()*tau,z=g.r()*2-1
   let inner=i%5==0
   let nominalSpeed=style==3 ? (inner ? 204.0:341.0)*(0.975+0.05*g.r()) : (inner ? 155.0 : 362.0)*(0.77+0.32*g.r())*sqrt(1-z*z)
   let speed=nominalSpeed*burstScale
   var vx=cos(angle)*speed,vy=sin(angle)*speed
   if style==3 {
    let theta=tau*Double(i)/Double(particleCount)
    if seed%3==0 {
     let r=speed/16
     vx=16*pow(sin(theta),3)*r
     vy = -(13*cos(theta)-5*cos(2*theta)-2*cos(3*theta)-cos(4*theta)+2)*r
    } else if seed%3==1 && !inner {
     let u=vx,v=vy*0.37
     vx=u*0.90+v*0.43;vy=v*0.90-u*0.43
    }
   }
   let life=(willow ? 3.1 : 2.05)*(0.58+g.r()*0.52)
   let hue=g.r(),phase=g.r()*tau
   if t>life {continue}
   let tint=inner ? (willow ? color : gold) : base
   let c=tint*(1-hue*0.32)+white*(hue*0.32+flash)
   let fade=min(1,(life-t)*2.2)*(0.68+0.45*exp(-t))
   let flicker=0.82+0.18*sin(phase+t*21)
   let drag=willow ? 1.52 : 1.25
   let gravity=willow ? 45.0 : 31.0
   func pos(_ a:Double)->(Double,Double) {
    let d=(1-exp(-drag*a))/drag
    return (x+vx*d+a*a*5,y+vy*d+gravity*a*a)
   }
   let (u,v)=pos(t)
   let gain=inner && carriesPortrait ? 0.055 : ((carriesText && inner) ? 0.22 : outerGain)
   let bright=c*(fade*flicker*gain)
   sky.glow(u,v,8,bright*0.29);sky.glow(u,v,3,bright*0.8)
   sky.dot(u,v,(bright+white*(fade*0.55*gain))*2)
   let length=min(t,willow ? (carriesPortrait ? 0.39:0.77) : 0.34)
   let steps=Int(length*(speed*exp(-drag*(t-length))+gravity*2*t)*(rapid ? 0.65:1))+1
   for j in 1...steps {
    let p=Double(j)/Double(steps)
    let (a,b)=pos(t-length*p)
    let sparkle=sin(phase*25+Double(j)*7.83+sin(phase+Double(j)*3.3)*7+t*13)
    let light=(1-p)*(1-p)*(willow ? (sparkle>0.68 ? 2.6 : 0.42) : 0.86)
    sky.dot(a,b,bright*light)
    if j%4==0 {sky.glow(a,b,4,bright*(light*0.16))}
   }
   do {
    for n in 1...8 {
     let q=phase*7.31+Double(n)*83.87
     let born=(0.5+0.49*sin(q))*life*0.72
     let age=t-born
     if age<=0 || age>0.68 {continue}
     let (sx,sy)=pos(born)
     let px=sx+age*(sin(q*8)*24+vx*exp(-drag*born)*0.18)
     let py=sy+age*(cos(q*7)*22+45*age+born*30)
     let f=(1-age/0.68)*fade*gain*pow(abs(sin(q*12+age*9)),3)
     sky.dot(px,py,(gold+tint)*f*1.45)
     sky.glow(px,py,4,c*(f*0.26))
    }
   }
   if style==2 && i%11==0 {
    let age=t-0.68-hue*0.34
    if age>0 && age<0.62 {
     let (a,b)=pos(t-age)
     let shine=pow(1-age/0.62,2)*gain
     sky.glow(a,b,31,white*(shine*0.34))
     for n in 0..<14 {
      let theta=Double(n)*2.4+phase
      let r=(1-exp(-age*4))*Double(24+n)
      let px=a+cos(theta)*r,py=b+sin(theta)*r+age*age*64
      sky.glow(px,py,3,gold*shine);sky.dot(px,py,white*(shine*4))
     }
    }
   }
  }
 }
}
typealias P=SIMD2<Double>
let ice=V(91,220,255),pink=V(255,110,148),pearl=V(204,239,255),honey=V(255,193,111)
let castNames=["喜羊羊","美羊羊","懒羊羊","沸羊羊","暖羊羊","慢羊羊","灰太狼","红太狼","小灰灰"]
struct Mark {let p:P,c:V,edge:Bool}
struct Model {
 let left:Int,right:Int,top:Int,chin:Int
 let x:Int,half:Int,eye1:P,eye2:P
 init(_ a:Int,_ b:Int,_ h:Int,_ end:Int,_ center:Int,_ w:Int,_ l:P,_ r:P){
  left=a;right=b;top=h;chin=end;x=center;half=w;eye1=l;eye2=r
 }
}
let models=[
 Model(591,790,70,202,678,74,P(661,140),P(699,135)),
 Model(1545,1720,98,239,1630,83,P(1605,177),P(1645,180)),
 Model(190,397,124,242,285,76,P(258,192),P(284,185)),
 Model(12,180,84,205,94,68,P(72,149),P(111,148)),
 Model(399,585,72,232,486,78,P(469,165),P(503,165)),
 Model(1359,1543,81,234,1443,85,P(1428,161),P(1466,159)),
 Model(791,998,68,204,891,70,P(868,132),P(910,136)),
 Model(999,1204,50,178,1100,64,P(1078,124),P(1117,128)),
 Model(1206,1359,131,255,1299,56,P(1280,208),P(1315,212))
]
let castFrames:[CGContext] = {
 let url=Bundle.main.url(forResource:"Cast",withExtension:"webp")!
 let src=CGImageSourceCreateWithURL(url as CFURL,nil)!
 return (0...13).map { frame in
 let im=CGImageSourceCreateImageAtIndex(src,frame*2,nil)!
 let w=im.width,h=im.height
 precondition(w==1720 && h==310)
 let ctx=CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:1)!
 ctx.draw(im,in:CGRect(x:0,y:0,width:w,height:h))
 return ctx
 }
}()
func sampleCast(_ id:Int,_ style:Int,_ frame:Int)->[Mark] {
 let m=models[id],ctx=castFrames[frame],w=1720
 let bytes=ctx.data!.assumingMemoryBound(to:UInt8.self)

   let full=style==0, cute=style==2
   let bottom=full ? 300:m.chin+(cute ? 30:0)
   let mid=full ? Double(m.left+m.right)/2:Double(m.x)
   let cy=Double(m.top+bottom)/2
   let scale=min((full ? 256.0:222.0)/Double(bottom-m.top),(full ? 242:216)/(full ? Double(m.right-m.left):Double(2*m.half)))
   var out=[Mark](),rng=Rand(s:UInt64(19+id))
   func inside(_ x:Int,_ y:Int)->Bool {
    if x<m.left || x>=m.right || y<m.top || y>=bottom || bytes[4*(y*w+x)+3]<110{return false}
    if full {return true}
    let u=Double(x-m.x)/Double(m.half)
    if abs(u)>1.0 {return false}
    let cut=Double(bottom)-(cute ? 38.0:25.0)*u*u
    if Double(y)>cut {return false}
    if id==0 && y>126 && x>max(708,737-(y-126)/2) {return false}
    if id==0 && y>176 && x<650 {return false}
    if id==6 && y>151 && x<min(859,822+(y-151)) {return false}
    if id==7 && x>1135 && y>158 {return false}
    if id==8 && y>193 && x<1265 {return false}
    if id==5 && y>198 && x<1399 {return false}
    if id==8 && x<1254 && y>183 {return false}
    return true
   }
   // Separate luminous silhouette sparks from the finer, coloured interior points.
   let pitch=0.93/scale
   var occupied=Set<Int>()
   for fy in stride(from:Double(m.top),to:Double(bottom),by:pitch){
    for fx in stride(from:Double(m.left),to:Double(m.right),by:pitch){
     let sx=fx+(0.32*rng.r()+0.5*Double(Int((fy-Double(m.top))/pitch+0.5)%2))*pitch,sy=fy+0.32*rng.r()*pitch
     let x=Int(sx),y=Int(sy)
     if !inside(x,y) {continue}
     let k=(y*w+x)*4
     var c=V(Double(bytes[k]),Double(bytes[k+1]),Double(bytes[k+2]))
     let boundary = !inside(x-1,y) || !inside(x+1,y) || !inside(x,y-1) || !inside(x,y+1)
     let lum=max(c.x,c.y,c.z)
     if lum<55 {c *= 0.15}
     else if lum<140 {c *= 1.28}
     else {c *= V(1.02,0.94,0.95)}
     let pos=P(sx-mid,sy-cy)*scale
     let eye=Double(x)<(m.eye1.x+m.eye2.x)/2 ? m.eye1:m.eye2
     let d=P(Double(x),Double(y))-eye
     if cute && id != 5 && pow(d.x/12.5,2)+pow(d.y/11.5,2)<1 {
      let base=[V(255,185,139),V(255,170,165),V(255,191,146),V(146,83,49),V(255,180,133),pearl,V(93,84,84),V(90,81,88),V(94,84,86)]
      c=base[id]
      if id==1 || id==4 || id==7 {
       let a=d.x/7.2,b = -d.y/7.2
       if pow(a*a+b*b-1,3)-a*a*b*b*b<0 {c=V(253,4,54)}
      } else if id==2 || id==3 || id==6 {
       if abs(d.x)+abs(d.y)<10 && abs(d.x*d.y)<15 {c=V(255,205,18)}
       else if abs(d.x)+abs(d.y)<12 {c=V(60,23,10)}
      } else if abs(d.y-0.095*d.x*d.x+3)<2.3 && abs(d.x)<9 {c=V.zero}
     }
     // Keep the dark side of stroke transitions and light it with the adjacent pigment.
     var contrast=0.0, pigment=c
     let radius=max(1,Int(1.5/scale))
     for offset in [-radius,radius,-w*radius,w*radius] {
      let j=k+offset*4
      if j<0 || j+3>=w*310*4 || bytes[j+3]<120 {continue}
      let other=V(Double(bytes[j]),Double(bytes[j+1]),Double(bytes[j+2]))
      let delta=(other.x+other.y+other.z-c.x-c.y-c.z)/3
      if delta>contrast {contrast=delta;pigment=other}
     }
     let special=cute && id != 5 && abs(d.x)<12 && abs(d.y)<11
     let key=Int((pos.y+190)/2.25)*512+Int((pos.x+190)/2.25)
     let sparse=(key &* 2654435761)%101<2
     let edge=boundary || (special ? (c.y<70 || c.z<35) : contrast>67)
     if !edge && !sparse {continue}
     if !occupied.insert(key).inserted {continue}
     let accent=[ice,pink,honey,honey,pink,ice,V(175,132,255),pink,ice][id]
     var tint=boundary ? accent*0.64+pearl*0.44 : pigment
     if !boundary && c.x>c.y*1.65 && c.x>130 {tint=V(255,79,65)}
     if special {tint=id==1 || id==4 || id==7 ? pink:honey}
     if !edge {tint=c*0.26}
     out.append(Mark(p:pos,c:tint,edge:edge))
    }
   }
   return out
}
final class SettingsSurface:NSView {
 override func draw(_ dirtyRect:NSRect) {
  NSColor.windowBackgroundColor.setFill()
  dirtyRect.fill()
 }
}
final class DesktopWindow:NSWindow {
 override var canBecomeKey:Bool {true}
 override var canBecomeMain:Bool {true}
 var expanded=false
 func fitDesktop(){
  guard let monitor=NSScreen.screens.first ?? screen else{return}
  setFrame(expanded ? monitor.frame:monitor.visibleFrame,display:true)
 }
 func expand(){expanded.toggle();fitDesktop()}
}
final class Show:NSView {
 override var isOpaque:Bool {false}
 override func acceptsFirstMouse(for event:NSEvent?)->Bool {true}
 var aiming=false
 var canvasScale:CGFloat {max(0.01,min(bounds.width/1440,bounds.height/900))}
 func fitCanvas(){
  guard bounds.width>0 && bounds.height>0 else{return}
  let w=Int((bounds.width/canvasScale).rounded()),h=Int((bounds.height/canvasScale).rounded())
  if sky.W != w || sky.H != h {sky=Sky(w,h)}
 }
 func localPoint(_ p:NSPoint)->NSPoint {
  NSPoint(x:p.x*1440/bounds.width,y:p.y*900/bounds.height)
 }
 func wantsPointer(_ p:NSPoint,_ aim:Bool)->Bool {
  guard !finalCount && clock-reveal>titleEnd+0.2 else{return false}
  return (aim && p.y>=0 && p.y<900 && p.x>=0 && p.x<1440)
 }
 func trackDesktop(){
  guard let win=window as? DesktopWindow else{return}
  let p=localPoint(convert(win.mouseLocationOutsideOfEventStream,from:nil))
  let aim=NSEvent.modifierFlags.contains(.option)
  aiming=aim && win.attachedSheet==nil && wantsPointer(p,true)
  let active=win.attachedSheet != nil || wantsPointer(p,aim)
  if win.ignoresMouseEvents==active {win.ignoresMouseEvents = !active}
 }

 override var isFlipped:Bool {true}
 override var acceptsFirstResponder:Bool {true}
 var sky=Sky()
 var shots=[Shell](),clock=0.0,next=0.0,serial=0,mode=0,auto=true,slow=false
 var last=CACurrentMediaTime(),timer:Timer?
 func launch(_ x:Double,_ y:Double,_ i:Int){
  shots.append(Shell(time:clock+1,x:x,y:y,id:i,style:mode==0 ? (serial+serial/6)%4 : mode-1,seed:UInt64(serial+781)))
  serial+=1
  if shots.count>14 {shots.removeFirst()}
 }
 var finaleEnd = -100.0
 var reveal = -100.0
 var deadline:Date?,remaining=0.0,finalCount=false,round=0
 var lines=[String](),captions=true
 var words=[(Double,String,Double,Double,V,Int)](),queue=[Shell]()
 let presets=["跨年倒计时","下班倒计时","自定义倒计时"]
 let themeMenu=NSPopUpButton(),styleMenu=NSPopUpButton()
 let styleNames=["混合轮换","焰字行楷","焰字圆体","焰字手写","无环焰字 · 默认"]
 var styleChoice=4,lastFace = -1,pool=[Int]()
 func nextFace(_ phrase:String,_ theme:Int)->Int {
  if styleChoice>0 {return styleChoice-1}
  if pool.isEmpty {pool=[0,1,2].shuffled()}
  let preferred:Int
  switch phrase {
  case "万事胜意","新年快乐","恭喜发财": preferred=0
  case "下班啦","暴富","好耶","开心就好": preferred=1
  case "人间值得","抱抱你","要幸福": preferred=2
  default: preferred=[0,2,0,1,1,2][theme]
  }
  let index=pool.firstIndex(where:{$0==preferred && $0 != lastFace}) ?? pool.firstIndex(where:{$0 != lastFace}) ?? 0
  lastFace=pool.remove(at:index)
  return lastFace
 }
 let stickerCheck=NSButton(checkboxWithTitle:"动态表情",target:nil,action:nil)
 var chosen=0,stickerOn=true,positions=[Int:Int]()
 var stickers=[(Double,Int,Double,Double,Int)]()
 var lastPortrait:Int?
 // 按关键词优先级分类，编号对应 castNames 中的角色。
 let moods:[([String],[Int])] = [
  (["热爱","不负","前程","未来","来日可期","起飞","冲鸭","太强","开挂","很棒","发光","生花","出发","星河","山海","梦想","成长","青春","开始","明天好","你好明天"],[3,0,5]),
  (["爱","喜欢","想你","浪漫","抱","亲","吻","陪","有你","幸福","长久","久久","比心","❤️","💕"],[1,4]),
  (["辛苦","平安","温柔","慢慢","别焦虑","我在","有我","好梦","无忧","安康","晚安","值得","来日方长","一切皆好","允许","做自己","永远年轻"],[4,5,2]),
  (["摸鱼","开溜","撤退","工位","逃离","加班","上班","明天再","走人","拿捏","笑","退散","内耗","哈哈","拜拜","烦恼","爽歪","赢麻","😂"],[2,6,7]),
  (["下班","自由","放假","收工","解放","回家","到点","工作","生活","带薪","好耶","芜湖","耶耶","万岁","加倍","快乐启动"],[0,2,8]),
  (["哇","绝了","酷","东西","可以啊","翻倍","暴富","爆棚","到账","惊","必中","锦鲤"],[6,3,8]),
  (["财","钱","斗金","好运","顺","福","吉","有余","考","欧气","愿","如意","如约","胜意","成","好事","美好","十八","美滋滋","好好好"],[7,6,5]),
  (["快乐","开心","喜","新年","生日","跨年","辞旧","明天见","开心","🎉"],[0,8,1])
 ]
 func candidates(_ phrase:String)->[Int] {
  moods.first { rule in rule.0.contains { phrase.contains($0) } }?.1 ?? Array(portraits.indices)
 }
 func choosePortrait(_ phrase:String)->Int {
  let choices=candidates(phrase).filter{$0 != lastPortrait}
  let pick=choices.randomElement()!
  lastPortrait=pick
  return pick
 }
 lazy var portraits=models.indices.map{ i in (0..<3).map{sampleCast(i,$0,0)} }
 var moving=[Int:(Int,[Mark])]()
 func particles(_ id:Int,_ style:Int,_ time:Double)->[Mark] {
  let f=min(13,Int(time*10))
  if style==2 || f==0 {return portraits[id][style]}
  let key=id*2+style
  if let cached=moving[key],cached.0==f {return cached.1}
  let result=sampleCast(id,style,f)
  moving[key]=(f,result)
  return result
 }
 var stylesLeft=Array(repeating:[Int](),count:9)
 var previousStyle=Array(repeating:-1,count:9)
 func variantFor(_ id:Int)->Int {
  if stylesLeft[id].isEmpty {
   var bag=[0,1,2].shuffled()
   if bag.last==previousStyle[id] {bag.swapAt(0,2)}
   stylesLeft[id]=bag
  }
  let n=stylesLeft[id].removeLast()
  previousStyle[id]=n
  return n
 }
 let library:[(String,[String])] = {
  let raw=try! String(contentsOf:Bundle.main.url(forResource:"Library",withExtension:"txt")!,encoding:.utf8)
  return raw.components(separatedBy:"【").dropFirst().map{ block in
   let pair=block.components(separatedBy:"】")
   return (pair[0].components(separatedBy:" · ")[0],pair[1].trimmingCharacters(in:.whitespacesAndNewlines).components(separatedBy:"｜"))
  }
 }()
 @objc func pickTheme(){
  entry.placeholderString=themeMenu.indexOfSelectedItem==0 ? "留空自动轮换主题":"留空使用所选主题"
 }
 func placeEffects(_ special:Bool, yearWords:[[Int]]=[], yearFaces:[Int]=[]){
  guard deadline==nil || special else{return}
  let year=special && selected==0
  let order = (reveal == -100 && !special) ? [1,2,4,3,0,5] : selected==0 ? [0,2,1,4,3,5] : selected==1 ? [3,4,2,1,5,0] : [1,2,4,5,3,0]
  let idx=chosen==0 ? order[round%order.count]:chosen-1
  let script=lines.isEmpty ? library[idx].1:lines
  let bucket=lines.isEmpty ? idx:library.count
  if year && script.first=="新年快乐" {positions[bucket]=1}
  func outerPair(_ base:Int)->[Int] {
   let ids=Array(base..<(base+6))
   let left=ids.min{queue[$0].x<queue[$1].x}!
   let right=ids.max{queue[$0].x<queue[$1].x}!
   return [left,right].sorted{queue[$0].time<queue[$1].time}
  }
  let pairs=special ? (year ? yearWords : [[17,18],[22,24],[32,33],[42,45]]) : [[1,3],outerPair(5),outerPair(11),[30,38]]
  let firstWord=words.count
  if captions {
   for pair in pairs {
    for i in pair {
     let b=queue[i]
     let str=script[positions[bucket,default:0]%script.count];positions[bucket,default:0]+=1
     queue[i].carriesText=true
     words.append((b.time+0.04,str,b.x,b.y,b.style==1 ? gold:palette[b.id],nextFace(str,idx)))
     if script.count==1 {break}
    }
   }
  }
  guard stickerOn else{return}
  let ids=special ? (year ? yearFaces : [0,6,12,20,26,34,37,43]):[0,8,16,19,24,33]
  let cues=ids.map { index -> Shell in
   var i=index
   if !special && (index==8 || index==16) {
    let base=index==8 ? 5:11
    i=(base..<(base+6)).min{ abs(queue[$0].x-720)<abs(queue[$1].x-720) }!
   }
   queue[i].carriesPortrait=true
   return queue[i]
  }.sorted{$0.time<$1.time}
  let current=words.dropFirst(firstWord)
  for b in cues {
   let start=b.time+0.12
   let phrase=current.min { abs($0.0-start)<abs($1.0-start) }?.1 ?? ""
   let who=choosePortrait(phrase)
   stickers.append((start,who,b.x,b.y,variantFor(who)))
  }
 }
 func fireline(_ x:Double,_ y:Double,_ dx:Double,_ dy:Double,_ c:V){
  let n=min(32,max(1,Int(hypot(dx,dy))))
  for j in 0...n {
   let a=Double(j)/Double(n)
   sky.dot(x-dx*a,y-dy*a,c*((1-a)*(1-a)))
  }
 }
 func drawPortrait(_ index:Int,_ x:Double,_ y:Double,_ t:Double,_ variant:Int=0) {
  let cx=x,cy=max(186,y)
  let spread=1-exp(-t*5.2),pulse=sin(9*t)
  let time=min(t,0.96)
  for m in particles(index,variant,time) {
   let p=m.p
   // Derive phases from the target position so a blink does not reseed the other sparks.
   var rng=Rand(s:UInt64((Int(p.x*5)+1024)*4096+Int(p.y*5)+1024) &* 982451653)
   let u=rng.r(),v=rng.r(),b=rng.r(),f=rng.r()
   let a=max(0,t-u*0.076)
   let d=max(0,a-0.89-0.52*v+0.24*pow(b,6))
   let opacity=ease(a/0.24)*ease((0.74-d)/0.6)*ease((2.19-t)/0.36)
   if opacity<0.008 {continue}
   let drag=4.7+1.3*f
   let grow=1-exp(-drag*a)
   let drift=(u-0.45)*49*d+9*d*d
   let xx=cx+p.x*(grow+0.18*d)+drift+(b-0.5)*1.25
   let yy=cy+p.y*(grow+0.18*d)+10*a*a+d*d*(92+145*b)+v
   let glint=pow(abs(sin(b*tau+t*(4+v*6))),8)
   let col=(m.c+gold*(0.4*d)+white*(0.19*glint))*(opacity*(0.56+0.57*f+0.61*glint))
   sky.dot(xx,yy,col*2.05)
   sky.glow(xx,yy,3,col*0.56)
   if b<0.45 {sky.glow(xx,yy,7,col*0.11)}
   if u<0.24 && (a<0.75 || d>0) {
    let tail=0.54*min(1,a*7)*exp(-drag*a)
    fireline(xx,yy,p.x*tail+drift*0.13,p.y*tail+d*(14+23*b),col*0.72)
   }
   if b<0.032 && glint>0.25 {
    for j in -8...8 {
     let h=Double(j),light=col*pow(1-abs(h)/9,3)*glint
     sky.dot(xx+h,yy,light);sky.dot(xx,yy+h,light)
    }
   }
  }
  guard variant==2 else{return}
  // Free sparks outside the face trace hearts, four-point stars or plum blossoms.
  for j in 0..<4 {
   let q=Double(j),s=j%2==0 ? -1.0:1.0
   let left=cx+s*(115+9*sin(t*5+q))*spread
   let top=cy+(j<2 ? -47:73)-30*t+12*sin(q+t*6)
   let r=(10+3*sin(q*3+t*9))*ease(t/0.38)
   let alpha=ease(t/0.42)*ease((2.08-t)/0.74)
   for n in 0..<52 {
    let z=tau*Double(n)/52
    var a=cos(z),b=sin(z),color=honey
    if [1,4,8].contains(index) {
     a=pow(sin(z),3);b = -(13*cos(z)-5*cos(2*z)-2*cos(3*z)-cos(4*z))/16;color=pink
    } else if [5,7].contains(index) {
     let f=0.74+0.24*cos(5*z+3*t);a*=f;b*=f;color=index==5 ? V(118,248,142):V(255,98,82)
    } else {a=a*a*a;b=b*b*b}
    let xx=left+a*r,yy=top+b*r+max(0,t-1.4)*Double(n%7)*8
    sky.dot(xx,yy,color*alpha*(1.4+0.3*pulse));sky.glow(xx,yy,4,color*(alpha*0.19))
   }
  }
 }
 func drawStickers(){
  for (start,index,x,y,style) in stickers where clock>=start && clock<start+2.20 {
   drawPortrait(index,x*sky.sx,y*sky.sy,clock-start,style)
  }
 }
 let popup=NSPopUpButton(),picker=NSDatePicker(),entry=NSTextField(),check=NSButton(checkboxWithTitle:"祝福文字",target:nil,action:nil)
 var selected=1
 func presetDate(_ kind:Int,_ now:Date)->Date {
  var cal=Calendar(identifier:.gregorian);cal.timeZone = .current
  if kind==0 {return cal.date(from:DateComponents(year:cal.component(.year,from:now)+1,month:1,day:1))!}
  if kind==1 {return cal.nextDate(after:now,matching:DateComponents(hour:18,minute:0,second:0),matchingPolicy:.nextTime)!}
  return now.addingTimeInterval(60)
 }
 @objc func changePreset(){
  let i=popup.indexOfSelectedItem
  picker.dateValue=presetDate(i,Date())
  if themeMenu.indexOfSelectedItem==0 {entry.placeholderString="按场景轮换 · 也可以输入自己的祝福"}
 }
 let pattern=NSPopUpButton()
 let audioCheck=NSButton(checkboxWithTitle:"烟花音效",target:nil,action:nil)
 let slowCheck=NSButton(checkboxWithTitle:"慢动作  0.4×",target:nil,action:nil)
 let coverCheck=NSButton(checkboxWithTitle:"延伸至屏幕边缘",target:nil,action:nil)
 let cancelButton=NSButton(title:"取消定时",target:nil,action:nil)
 let statusText=NSTextField(labelWithString:"")
 let timerText=NSTextField(labelWithString:"")
 var settings:NSWindow?
 func buildPanel(){preferences.build(self)}
 func updatePanel() {
  statusText.stringValue=auto ? "自动烟花已开启":"自动烟花已关闭"
  cancelButton.isEnabled=deadline != nil
  timerText.stringValue=deadline.map{"已定时  ·  "+DateFormatter.localizedString(from:$0,dateStyle:.medium,timeStyle:.medium)} ?? "未设置定时"
 }
 func options(){
  if settings==nil {buildPanel()};preferences.refresh()
  popup.selectItem(at:selected)
  picker.dateValue=deadline ?? presetDate(selected,Date())
  themeMenu.selectItem(at:chosen);styleMenu.selectItem(at:styleChoice)
  pattern.selectItem(at:mode);entry.stringValue=lines.joined(separator:"｜")
  stickerCheck.state=stickerOn ? .on:.off;check.state=captions ? .on:.off
  audioCheck.state=sound ? .on:.off;slowCheck.state=slow ? .on:.off
  coverCheck.state=(window as? DesktopWindow)?.expanded==true ? .on:.off
  updatePanel()
 }
 @objc func openPanel(){
  if settings?.isVisible != true {options()} else {updatePanel()}
  NSApp.activate(ignoringOtherApps:true)
  settings?.deminiaturize(nil);settings?.makeKeyAndOrderFront(nil)
 }
 @objc func pauseShow(){
  guard !finalCount else{return}
  auto.toggle();if selected==0 && clock<finaleEnd && round==1 {updatePanel();return};queue=[];words=[];stickers=[];next=clock;updatePanel()
 }
 func quickNewYear(trial:Bool){
  guard deadline==nil && !bridge.frozen else{return}
  let now=Date(),date=Calendar(identifier:.gregorian).date(from:DateComponents(year:2027,month:1,day:1))!
  guard trial || date>now else{openPanel();preferences.tabs.selectedSegment=0;preferences.switchPage();return}
  let previous=auto,patternIndex=mode,slowMotion=slow
  resetShow();auto=previous;mode=patternIndex;slow=slowMotion
  selected=0
  arm(trial ? now.addingTimeInterval(10):date,now,trial:trial)
  if settings != nil {popup.selectItem(at:0);picker.dateValue=deadline ?? date;updatePanel()}
  if trial {settings?.orderOut(nil)}
 }
 func showTimerStatus(){
  if agent.item?.button?.image != nil {agent.item?.button?.title=deadline==nil ? "":" ◷"}
  agent.item?.button?.toolTip=deadline.map{presets[selected]+" · "+DateFormatter.localizedString(from:$0,dateStyle:.medium,timeStyle:.medium)} ?? "小羊桌面烟花"
 }
 @objc func cancelTimer(){
  finaleEnd = -100
  defer {showTimerStatus()}
  auto=resumeAutomatic ?? auto;resumeAutomatic=nil;deadline=nil;finalCount=false;remaining=0;queue=[];shots=[];words=[];stickers=[];next=clock;updatePanel()
 }
 func volley(){
  if !finalCount {for i in 0..<6 {launch(190+Double(i)*212,i%2==0 ? 245:365,i)}}
 }
 @objc func handleSettings(_ sender:NSButton){
  let tag=sender.tag,now=Date()
  settings?.makeFirstResponder(nil)
  if tag==33 && picker.dateValue<=now {
   timerText.stringValue="请选择未来的日期和时间";return
  }
  preferences.apply()
  let newLines=entry.stringValue.split(whereSeparator:{$0=="｜" || $0=="|"}).map{String($0).trimmingCharacters(in:.whitespaces).prefix(4)}.filter{!$0.isEmpty}.map{String($0)}
  let changed=mode != pattern.indexOfSelectedItem || chosen != themeMenu.indexOfSelectedItem || styleChoice != styleMenu.indexOfSelectedItem || lines != newLines || captions != (check.state == .on) || stickerOn != (stickerCheck.state == .on)
  if tag==32 || tag==33 {
   let wasAuto=resumeAutomatic ?? auto;resetShow();auto=wasAuto;selected=popup.indexOfSelectedItem
  } else if changed && !finalCount && !(selected==0 && clock<finaleEnd) {
   positions.removeAll();queue=[];words=[];stickers=[];next=clock
  }
  mode=pattern.indexOfSelectedItem;chosen=themeMenu.indexOfSelectedItem
  lines=newLines;styleChoice=styleMenu.indexOfSelectedItem
  stickerOn=stickerCheck.state == .on;captions=check.state == .on
  if sound != (audioCheck.state == .on) {bridge.setSound(!sound)}
  slow=slowCheck.state == .on && !finalCount
  if let w=window as? DesktopWindow,w.expanded != (coverCheck.state == .on) {w.expand()}
  if tag==32 || tag==33 {arm(tag==32 ? now.addingTimeInterval(10):picker.dateValue,now,trial:tag==32)}
  if tag==2 {volley()}
  updatePanel();settings?.orderOut(nil)
 }
 func resetShow(){
  resumeAutomatic=nil;lastFace = -1;pool=[];positions.removeAll();lastPortrait=nil
  finaleEnd = -100;reveal = -100;lastTick = -1;deadline=nil;finalCount=false;auto=true;slow=false;mode=0;next=clock;round=0
  queue=[];words=[];stickers=[];shots=[]
 }
 var resumeAutomatic:Bool?
 var displayTarget=Date()
 var displayStamp:Date {
  displayTarget.addingTimeInterval(finalCount ? -max(0,remaining):0)
 }
 let midnightHold=1.16,mainShowStart=6.9

 var showGlass:Bool {selected==0 && (finalCount || clock-reveal<midnightHold)}
 var titleEnd:Double {selected==0 ? 6.5:1.45}
 func arm(_ date:Date,_ now:Date,trial:Bool=false){
  if selected==0 {_ = opening}
  deadline=trial ? date:Date(timeIntervalSince1970:floor(date.timeIntervalSince1970))
  showTimerStatus();displayTarget=deadline!
  if trial && selected==0 {
   displayTarget=Calendar(identifier:.gregorian).date(from:DateComponents(year:2027,month:1,day:1))!
  }
  remaining=deadline!.timeIntervalSince(now)
  advance(clock,now)
 }
 func score(_ start:Double,_ special:Bool){
  let offset=round%6
  let flip=round%2==1
  func cue(_ beat:Double,_ x:Double,_ y:Double,_ id:Int,_ type:Int){
   serial+=1
   queue.append(Shell(time:start+beat,x:flip ? 1440-x:x,y:y,id:(id+offset)%6,style:mode==0 ? type:mode-1,seed:UInt64(serial+547)))
  }
  // Both shows use the same six-shell figures. Preserve the automatic
  // score's insertion order because its word and portrait cues use indices.
  func formation(_ scene:Int,_ b:Double,mirror:Bool=false,shade:Int=0){
   func emit(_ time:Double,_ x:Double,_ y:Double,_ color:Int,_ style:Int){
    cue(time,mirror ? 1440-x:x,y,(color+shade)%6,style)
   }
   for j in 0..<6 {
    let u=Double(j)
    switch scene {
    case 0:emit(b+u*0.32,190+212*u,202+24*pow(u-2.5,2),j,j%3)
    case 1:
     let r=Double(j/2)
     emit(b+r*0.76,720+(j%2==0 ? -1:1)*(510-181*r),350-73*r,5-j,2-j/2)
    case 2:emit(b+abs(u-2.5)*0.36,215+202*u,185+abs(u-2.5)*77,j,1)
    default:emit(b+u*0.42,[285,1120,480,930,610,790][j],[211,365,349,199,214,338][j],j,j%2==0 ? 2:0)
    }
   }
  }
  func sweepShot(_ j:Int,_ b:Double,mirror:Bool=false,step:Double=0.19){
   let x=180+Double(j)*216
   cue(b+Double(j)*step,mirror ? 1440-x:x,j%2==0 ? 348:210,j,2)
  }
  if special && selected==0 {
   // Cue times are burst times. The first six lift off at midnight.
   var faces=[Int](),pairs=[[Int]]()
   for j in 0..<6 {
    let u=Double(j)
    cue(1,135+234*u,132+42*abs(u-2.5),[1,2,0,4,2,1][j],[0,1,2,2,1,0][j])
   }
   // Keep launch tracks clear of the lettering. Burst times include flight.
   func accent(_ t:Double,_ x:Double,_ y:Double,_ color:Int,_ style:Int,_ scale:Double){
    cue(t,x,y,color,style)
    let i=queue.count-1
    queue[i].origin=NSPoint(x:720+(x-720)*0.83,y:894)
    queue[i].burstScale=scale;queue[i].rapid=true
   }
   accent(Opening.ignition,720,Opening.burstY,2,1,1.12)
   queue[queue.count-1].titleShell=true
   let pairsAt:[(Double,Double,Double,Double)]=[
    (1.26,188,272,0.98),(1.54,426,565,0.74),(1.76,593,603,0.59),
    (2.04,278,471,0.83),(2.32,118,360,0.78),(2.65,516,560,0.73),
    (3.03,203,228,1.00),(3.38,634,568,0.78),(3.72,336,464,0.81),
    (4.02,104,328,0.78),(4.33,552,566,0.70),(4.62,223,522,0.82),
    (5.02,175,180,0.87),(5.42,416,495,0.91),(5.86,248,304,1.08)]
   for (j,p) in pairsAt.enumerated() {
    accent(p.0,p.1,p.2,[1,2,4,0,1][j%5],[0,2,1,3][j%4],p.3)
    accent(p.0+0.06,1440-p.1,p.2,[4,0,2,1,4][j%5],[0,2,1,3][j%4],p.3)
   }
   accent(6.04,720,326,2,1,1.45)
   func solo(_ t:Double,_ x:Double,_ y:Double,_ color:Int,_ type:Int,_ scale:Double){
    cue(mainShowStart+t,x,y,color,type)
    let i=queue.count-1
    queue[i].origin=NSPoint(x:720+(queue[i].x-720)*0.56,y:894)
    queue[i].burstScale=scale
   }
   // The next figure starts as the previous answer fades. Two sweeps
   // accelerate into three-shell chords.
   let starts=[0.0,5.0,10.6,15.9,20.9,26.25,31.3,36.85,41.74]
   let figures=[0,1,3,2,3,1,0,2]
   let reverseFirst=Bool.random()
   for (j,scene) in figures.enumerated() {
    let t=starts[j], end=starts[j+1]
    let mirror=(j>=4) != reverseFirst
    let first=queue.count
    formation(scene,mainShowStart+t-(scene==2 ? 0.18:0),mirror:mirror,shade:j%6)
    let ids=Array(first..<queue.count)
    let across=ids.sorted{queue[$0].x<queue[$1].x}
    pairs.append([across.first!,across.last!].sorted{queue[$0].time<queue[$1].time})
    let center=ids.min{abs(queue[$0].x-720)<abs(queue[$1].x-720)}!
    faces.append(center)
    let last=ids.map{queue[$0].time}.max()!-(start+mainShowStart)
    let side=mirror ? -1.0:1.0
    if j==1 || j==6 {
     // The portrait rides the scan, away from the previous central face.
     solo(last+0.84,720-side*465,180,j%6,3,0.78)
     for k in 0..<4 {
      if k==2 {faces.append(queue.count)}
      sweepShot(k+1,mainShowStart+last+1.46,mirror:mirror,step:0.26)
     }
     let chord=end-0.84
     solo(chord,720,187,4,0,0.92)
     for wing in [-1.0,1.0] {solo(chord,720+wing*525,346,j%6,2,0.81)}
    } else {
     let count=(scene==0 || scene==3) ? 3:4
     let step=(end-last)/Double(count+1)
     for k in 0..<count {
      let portrait=k==1 && j != 7
      if portrait {faces.append(queue.count)}
      let x=720+side*[516.0,-178,-494,310][k]
      let y=(j%2==0 ? [184.0,384,225,339]:[355.0,211,398,179])[k]
      solo(last+step*Double(k+1),x,y,(j+k+2)%6,[2,0,3,1][k],portrait ? 1.0:[0.73,0.83,0.81,0.68][k])
     }
    }
   }
   // One central portrait surrounded by four smaller, staggered blooms.
   solo(41.74,213,360,0,2,0.56)
   solo(42.18,1185,162,1,0,0.59)
   faces.append(queue.count)
   solo(42.62,720,305,4,2,1.52)
   solo(43.02,285,151,1,0,0.59)
   solo(43.37,1240,383,0,2,0.56)
   lastFace = -1;pool=[];positions.removeAll();lastPortrait=nil

   // Fill gaps before spacing the second half, with
   // lower shells between the adjacent bursts, clear of the word/face cues.
   let primary=queue.sorted{$0.time<$1.time}
   var link=0
   for (left,right) in zip(primary,primary.dropFirst()) {
    let gap=right.time-left.time
    guard gap>0.60 else{continue}
    let beat=max(titleEnd+0.02,left.time-start+gap*0.5)
    let lanes=[245.0,495,720,945,1195]
    let x=lanes.max { a,b in
     min(abs(a-left.x),abs(a-right.x)) < min(abs(b-left.x),abs(b-right.x))
    }!
    let y=[448.0,385,472,409][link%4]
    accent(beat,x,y,[2,4,1,0,3,5][link%6],[2,0,1,0][link%4],link%3==0 ? 0.72:0.62)
    link+=1
   }
   // Integrate smoothstep so spacing grows from 1x to 1.75x by the
   // closing figure. Equal burst times stay equal. Flight stays one second.
   let pivot=start+mainShowStart+starts[4]
   let span=starts[8]-starts[4]
   for i in queue.indices where queue[i].time>pivot {
    let elapsed=queue[i].time-pivot
    let u=min(1,elapsed/span)
    queue[i].time += 0.75*(span*u*u*u*(1-0.5*u)+max(0,elapsed-span))
   }
   // Attach captions and reactions to the new times before sorting indices.
   placeEffects(true,yearWords:pairs,yearFaces:faces)
   queue.sort{$0.time<$1.time}
   let lastBurst=queue.last!.time
   finaleEnd=lastBurst+3.4
   next=lastBurst+0.45;round+=1
   return
  }
  if special {
   // Three opening bursts, sweeping arc, inward pairs, crossing fans, crown.
   cue(0,720,selected==0 ? 165:207,4,selected==0 ? 1:2)
   cue(0,selected==0 ? 220:305,320,0,3)
   cue(0,selected==0 ? 1220:1135,320,3,0)
   for j in 0..<6 {
    let u=Double(j)
    cue(0.85+u*0.16,194+211*u,188+28*pow(u-2.5,2),j,j%2==0 ? 0:3)
   }
   for j in 0..<3 {
    let r=Double(j)
    for side in [-1.0,1.0] {
     cue(2.32+r*0.44,720+side*(498-153*r),358-83*r,side<0 ? 5-j:j,[2,0,1][j])
    }
   }
   for j in 0..<6 {
    let u=Double(j)
    cue(4.2+u*0.22,[280,1150,470,975,620,720][j],j%2==0 ? 225:378,j,[3,2,0][j%3])
   }
   for j in 0..<5 {
    cue(6.12+abs(Double(j)-2)*0.21,225+248*Double(j),195+abs(Double(j)-2)*72,j,1)
   }
   for j in 0..<6 {
    cue(7.6+Double(j)*0.18,1230-204*Double(j),j%2==0 ? 233:370,5-j,j%2==0 ? 3:2)
   }
   for j in 0..<3 {
    cue(9.32+Double(j)*0.38,[390,1050,720][j],[272,272,192][j],j+2,3)
   }
   for j in 0..<6 {
    cue(10.86+Double(j)*0.15,185+214*Double(j),j%2==0 ? 342:214,j,2)
   }
   for j in 0..<6 {
    cue(12.58,190+212*Double(j),195+abs(Double(j)-2.5)*71,j,1)
   }
   lastFace = -1;pool=[];positions.removeAll();lastPortrait=nil;placeEffects(true)
   queue.sort{$0.time<$1.time}
   // Record this show only, before automatic fireworks enqueue the next round.
   finaleEnd=max(start+titleEnd,(queue.last?.time ?? start)+3.4)
   for word in words {finaleEnd=max(finaleEnd,word.0+3.9)}
   for face in stickers {finaleEnd=max(finaleEnd,face.0+2.2)}
   next=start+15.5;round+=1
   return
  }
  // Opening chord and answering pairs
  cue(0,720,207,4,2)
  for side in [0,1] {
   cue(0.45,260+920*Double(side),307,side*3,0)
   cue(1.6,446+548*Double(side),225,2+side,1)
  }
  let scenes=round==0 ? [0,1,2,3] : [0,1,2,3].shuffled()
  for (index,scene) in scenes.enumerated(){
   let b=4.3+Double(index)*4.65
   formation(scene,b)
  }
  for j in 0..<6 {
   sweepShot(j,23.2)
   cue(25.6,190+Double(j)*212,192+abs(Double(j)-2.5)*54,j,1)
  }
  placeEffects(false)
  queue.sort{$0.time<$1.time}
  next=start+29.6;round+=1
 }
 var runningNewYear:Bool {
  selected==0 && !finalCount && reveal>=0 && clock>=reveal && clock<finaleEnd
 }
 func advancePlayback(_ elapsed:Double,_ now:Date=Date()){
  advance(clock+elapsed*(slow ? 0.4:1),now)
 }
 func advance(_ t:Double,_ now:Date=Date()){
  clock=t;stamp=now
  if let date=deadline {
   remaining=date.timeIntervalSince(now)
   if remaining<=10 {
    if !finalCount {
     if selected==0 && self === view {
      for layer in [self,bridge.fx] {
       layer.players.forEach{$0.stop()};layer.players=[];layer.freshReports=[]
       layer.shots=[];layer.words=[];layer.stickers=[];layer.queue=[]
      }
      bridge.panel.orderOut(nil)
     }
     resumeAutomatic=auto;finalCount=true;slow=false;auto=true;if settings?.isVisible==true {slowCheck.state = .off;updatePanel()};queue=[];shots=[];words=[];stickers=[];round=0
    }
    if selected != 0 && remaining<=1 && queue.isEmpty && shots.isEmpty {
     score(clock+max(0,remaining),true)
    }
    if remaining<=0 {
     if selected==0 {
      score(clock,true)
     } else if !shots.isEmpty {
      let shift=clock-(shots.map{$0.time}.min() ?? clock)
      if abs(shift)>0.05 {queue=[];shots=[];words=[];stickers=[];round=0;score(clock,true)}
     }
     reveal=clock;deadline=nil;showTimerStatus();auto=resumeAutomatic ?? auto;resumeAutomatic=nil;finalCount=false;if settings?.isVisible==true {updatePanel()}
    }
   }
  }
  if !finalCount && auto && clock>=next {score(clock+1,false)}
  while let s=queue.first,s.time<=clock+1.0001 {shots.append(queue.removeFirst())}
  shots.removeAll {clock-$0.time>3.4}
  syncSound()
  stickers.removeAll {clock-$0.0>2.20}
  words.removeAll {clock-$0.0>3.9}
 }
 var stamp=Date()
 var sound=true,live=false,lastTick = -1
 var launched=Set<UInt64>(),exploded=Set<UInt64>()
 let bank=SoundBank()
 var players=[AVAudioPlayer]()
 // Only attenuate older tails when another burst actually arrives.
 var freshReports=[AVAudioPlayer]()
 var events=[String]()
 let art=NSFont(name:"XingkaiSC-Bold",size:52) ?? NSFont(name:"STXingkai-SC-Bold",size:52) ?? NSFont(name:"KaitiSC-Bold",size:52) ?? NSFont.systemFont(ofSize:52)
 func play(_ key:String,_ volume:Float,_ x:Double=720){
  guard sound else{return}
  let pan=Float((x-720)/1000)
  if !live {events.append("\(clock) \(key) \(volume) \(pan)");return}
  players.removeAll{!$0.isPlaying}
  guard let url=Bundle.main.url(forResource:key,withExtension:"wav"),let player=try? AVAudioPlayer(contentsOf:url) else{return}
  player.pan=pan
  let report=runningNewYear && !key.hasPrefix("rise") && key != "tick"
  if report {
   freshReports.removeAll { previous in
    guard previous.isPlaying else{return true}
    guard previous.currentTime>=0.34 else{return false}
    previous.setVolume(previous.volume*0.28,fadeDuration:0.48)
    return true
   }
  }
  let crowd=runningNewYear ? 0:max(0,players.count-5)
  player.volume=volume/(1+0.045*Float(crowd))
  if player.play() {
   players.append(player)
   if report {freshReports.append(player)}
  }
 }
 func syncSound(){
  if finalCount {
   let n=Int(ceil(remaining))
   if lastTick != n {play("tick",0.21);lastTick=n}
  } else {lastTick = -1}
  let ids=Set(shots.map{$0.seed})
  launched.formIntersection(ids);exploded.formIntersection(ids)
  for s in shots {
   if launched.insert(s.seed).inserted && s.time-clock>0.6 {
    let count=shots.filter{abs($0.time-s.time)<0.09}.count
    let lift:Float=runningNewYear ? 0.145:(finalCount ? 0.13:0.235)
    play(bank.pick("rise"),lift/sqrt(Float(count)),s.x)
   }
   if (!finalCount || selected==0) && clock>=s.time && exploded.insert(s.seed).inserted {
    let count=shots.filter{abs($0.time-s.time)<(runningNewYear ? 0.075:0.06)}.count
    let family=s.soundFamily
    let gain=runningNewYear ? max(0.76,min(1,s.burstScale)):min(1,s.burstScale)
    play(bank.pick(family),SoundBank.level(family)*Float(gain)/sqrt(Float(count)),s.x)
   }
  }
 }
 func parts(_ date:Date)->[String] {
  let c=Calendar(identifier:.gregorian).dateComponents([.hour,.minute,.second],from:date)
  return [c.hour!,c.minute!,c.second!].map{String(format:"%02d",$0)}
 }
 func dateTitle(_ date:Date)->String {
  var calendar=Calendar(identifier:.gregorian)
  calendar.timeZone = .current
  let c=calendar.dateComponents([.year,.month,.day],from:date)
  return "\(c.year!)年\(c.month!)月\(c.day!)日"
 }
 func ease(_ x:Double)->Double {
  let u=max(0,min(1,x))
  return u*u*(3-2*u)
 }
 func rgba(_ hex:Int,_ a:Double=1)->CGColor {
  CGColor(red:Double((hex>>16)&255)/255,green:Double((hex>>8)&255)/255,blue:Double(hex&255)/255,alpha:a)
 }
 lazy var opening=Opening()
 let faces:[CTFont]=zip(["STXingkaiSC-Bold","STYuanti-SC-Bold","HanziPenSC-W5"],[98.0,82.0,105.0]).map { name,sz in
  let font=NSFont(name:name,size:sz) ?? NSFont.systemFont(ofSize:sz,weight:.bold)
  return CTFontCreateWithName(font.fontName as CFString,sz,nil)
 }
 var outlines=[Int:CGPath]()
 func shape(_ unit:UInt16,_ k:Int,_ font:CTFont)->CGPath? {
  let key=(k<<16)+Int(unit)
  if let p=outlines[key] {return p}
  var u=unit,g=CGGlyph()
  guard CTFontGetGlyphsForCharacters(font,&u,&g,1),g != 0,let p=CTFontCreatePathForGlyph(font,g,nil) else{return nil}
  outlines[key]=p
  return p
 }
 typealias Point=SIMD2<Double>
 var masks=[String:[Point]]()
 func edgeMask(_ str:String,_ k:Int)->[Point] {
  let key=String(k)+str
  if let m=masks[key] {return m}
  var result=[Point]()
  for (j,ch) in str.enumerated() {
   let c=CGContext(data:nil,width:200,height:200,bitsPerComponent:8,bytesPerRow:800,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
   let face:CTFont = k==3 ? NSFont.systemFont(ofSize:162,weight:.bold) as CTFont : CTFontCreateCopyWithAttributes(faces[k],162,nil,nil)
   let text=NSAttributedString(string:String(ch),attributes:[.font:face,.foregroundColor:NSColor.white])
   let line=CTLineCreateWithAttributedString(text)
   let b=CTLineGetImageBounds(line,c)
   if b.isEmpty || b.isInfinite {continue}
   let fit=min(k==3 ? 1.0:1.25,156/max(b.width,b.height))
   c.translateBy(x:100,y:100);c.scaleBy(x:fit,y:fit)
   c.textPosition=CGPoint(x:-b.midX,y:-b.midY);CTLineDraw(line,c)
   let data=c.data!.assumingMemoryBound(to:UInt8.self)
   let offset=Double(j)-Double(str.count-1)/2
   for row in 1..<199 {for col in 1..<199 {
    let i=(row*200+col)*4+3
    if data[i]>120 && min(data[i-4],data[i+4],data[i-800],data[i+800])<=120 {
     result.append(Point(offset*172+Double(col-100),Double(row-100)))
    }
   }}
  }
  if masks.count>=512 {masks.removeAll(keepingCapacity:true)}
  masks[key]=result
  return result
 }
 func blessings(){
  for (start,str,bx,by,tint,k) in words where clock>start && clock<start+3.9 {
   let t=clock-start
   let x0=bx*sky.sx,y=by*sky.sy
   let edge=edgeMask(str,k)
   if edge.isEmpty {continue}
   // 焰字只叠加光效，避免压暗字框内的烟花和背景光。
 var rng=Rand(s:3546+UInt64(max(0,start)*100))
 let open=1-exp(-t*7.4)
 let power=ease((t-0.11)/0.34)*ease((2.7-t)/1.75)
 let drop=7*t*t/(1+0.32*t)
 for i in -2...2 {sky.glow(x0+Double(i)*12.5*Double(str.count)*open,y+drop,97,tint*(0.093*power))}
 for (i,p) in edge.enumerated(){
 let a=rng.r(),b=rng.r(),c=rng.r(),d=rng.r(),e=rng.r(),h=rng.r()
 let u=max(0,t-0.06*d)
 let scale=0.392*(1-exp(-u*(7.6+a*1.8)))
 let wave=0.13*sin(p.x*0.039+p.y*0.025)+0.07*cos(p.y*0.1-p.x*0.05)
 let release=0.95+wave-0.39*pow(h,7)-0.0018*p.y+0.55*b
 let age=max(0,t-release)
 let life=0.26+2.18*pow(d,2.6)
 let fade=ease((life-age)/(0.18+life*0.62))*ease((3.88-t)/0.55)
 if fade<=0 {continue}
 let drag=1.1+1.4*h
 let travel=(1-exp(-age*drag))/drag
 let gravity=58+59*e
 let fall=gravity/drag*(age-travel)
 let drift=(a-0.5)*47*travel+age*(3+7*sin(0.061*p.y+0.017*p.x+0.91*age))+age*10*cos(83*b)
 let xx=x0+p.x*scale+drift+(h-0.5)*1.35
 let yy=y+p.y*scale+drop+fall+travel*(c*13-2)+(e-0.5)*1.18
 let blink=pow(abs(sin(a*132+t*(4+4*b))),6)
 let born=ease((t-0.10-0.15*c)/0.23)
 let ember=ease(age/0.48)
 let energy=born*fade*(0.36+0.84*c)*(0.42+1.19*blink)*(0.82+ember*0.12)
 let hot=tint*(1-0.30*ember)+white*(0.18+0.45*blink)+gold*(0.32*ember)
 let col=hot*energy
 sky.dot(xx,yy,col*1.63)
 if i%3==0 {sky.glow(xx,yy,3,col*(0.24-0.12*ember))}
 if i%9==0 {sky.glow(xx,yy,8,col*0.115)}
 if i%24==0 {sky.glow(xx,yy,19,col*0.046)}
 if u<0.54 && i%7==0{
 for n in 1...10{
 let j=Double(n)/10,r=j*0.20*exp(-u*5)
 sky.dot(xx-p.x*r,yy-p.y*r,col*((1-j)*0.63))
 }
 }
 if age>0 && d>0.72 {
 let len=min(7.0,gravity*travel*0.064)
 for n in 1...6{
 let j=Double(n)/6
 sky.dot(xx-j*0.5,yy-j*len,col*((1-j)*0.39))
 }
 }
 }
 }
}

 func toggleSound(){
  sound.toggle()
  audioCheck.state=sound ? .on:.off
  if !sound {players.forEach{$0.stop()};players=[];freshReports=[]}
 }
 func run(){
  live=true;last=CACurrentMediaTime()
  let tick=Timer(timeInterval:1/60,repeats:true){[weak self] _ in
   guard let s=self else{return}
   bridge.frame(s)
  }
  timer=tick
  RunLoop.main.add(tick,forMode:.common)
 }
 func label(_ str:String,_ x:Double,_ y:Double,_ size:Double,_ alpha:Double=1){
  let attrs:[NSAttributedString.Key:Any]=[.font:NSFont.systemFont(ofSize:size,weight:.medium),.foregroundColor:NSColor.white.withAlphaComponent(alpha)]
  let s=str as NSString
  s.draw(at:NSPoint(x:x-s.size(withAttributes:attrs).width/2,y:y-s.size(withAttributes:attrs).height/2),withAttributes:attrs)
 }
 override func draw(_ dirtyRect:NSRect){
  let ctx=NSGraphicsContext.current!.cgContext
  ctx.saveGState()
  ctx.clear(bounds)
  fitCanvas()
  ctx.scaleBy(x:canvasScale,y:canvasScale)
  let ox=(sky.W-1440)/2,oy=(sky.H-900)/2
  if aiming,let win=window {
   let p=localPoint(convert(win.mouseLocationOutsideOfEventStream,from:nil))
   let ring=NSBezierPath(ovalIn:NSRect(x:p.x*sky.sx-11,y:p.y*sky.sy-11,width:22,height:22))
   NSColor.white.withAlphaComponent(0.12).setFill();ring.fill()
   NSColor.white.withAlphaComponent(0.85).setStroke();ring.stroke()
  }
  sky.reset()
  if selected==0 && !finalCount {openingShade(ctx)}
  for s in shots {s.paint(sky,clock)}
  if selected==0 {
   if runningNewYear {LowFireworks.draw(in:sky,at:clock-reveal)}
   if !finalCount && clock-reveal<titleEnd && !shots.isEmpty {reserveContrast()}
   festival()
  }
  if !finalCount && (selected != 0 || clock-reveal>titleEnd) {
   if selected==0 && clock<finaleEnd {reserveContrast()}
   drawStickers();blessings()
  }
  ctx.saveGState();ctx.translateBy(x:0,y:CGFloat(sky.H));ctx.scaleBy(x:1,y:-1)
  ctx.draw(sky.image(),in:CGRect(x:0,y:0,width:sky.W,height:sky.H));ctx.restoreGState()
  ctx.translateBy(x:CGFloat(ox),y:CGFloat(oy))
  if selected==0 {stageText()} else if finalCount {flipClock()}
  if finalCount {ctx.restoreGState();return}


  ctx.restoreGState()
 }
 override func mouseDown(with e:NSEvent){
  let p=localPoint(convert(e.locationInWindow,from:nil))
  if wantsPointer(p,e.modifierFlags.contains(.option)) {launch(p.x,p.y,serial%6)}
 }
 override func keyDown(with e:NSEvent){
  if e.isARepeat {return}
  switch e.keyCode {
  case 46:bridge.setSound(!sound)
  case 49:volley()
  case 53:if finalCount {cancelTimer();return};if let w=window as? DesktopWindow,w.expanded {w.expand()} else {openPanel()}
  default:super.keyDown(with:e)
  }
 }
}

SingleInstance.acquire()
let app=NSApplication.shared
let view=Show(frame:NSRect(x:0,y:0,width:1152,height:720))

let agent=Agent()
let bridge=LinkDirector()
let preferences=Preferences()
func save(_ image:CGImage,_ path:String){
 let dest=CGImageDestinationCreateWithURL(URL(fileURLWithPath:path) as CFURL,"public.png" as CFString,1,nil)!
 CGImageDestinationAddImage(dest,image,nil);precondition(CGImageDestinationFinalize(dest))
}
if CommandLine.arguments.contains("--burst-preview") {
 let n=202
 let dest=CGImageDestinationCreateWithURL(URL(fileURLWithPath:"星火演出.gif") as CFURL,"com.compuserve.gif" as CFString,n,nil)!
 CGImageDestinationSetProperties(dest,[kCGImagePropertyGIFDictionary:[kCGImagePropertyGIFLoopCount:0]] as CFDictionary)
 let sequence=[(1.0,720.0,302.0,0,0,0),(3.72,520,285,6,1,2),(4.16,920,275,1,2,1),(6.95,720,276,2,0,1)]
 for frame in 0..<n {autoreleasepool {
  let t=Double(frame)/20
  view.sky.reset()
  for (start,x,y,id,variant,style) in sequence {
   let age=t-start
   let shell=Shell(carriesPortrait:true,time:start,x:x,y:y,id:[0,1,2,3,4,5,4,1,0][id],style:style,seed:UInt64(167+id))
   shell.paint(view.sky,t)
   if age>=0.12 && age<2.32 {view.drawPortrait(id,x,y,age-0.12,variant)}
  }
  let im=view.sky.image().cropping(to:CGRect(x:180,y:0,width:1080,height:900))!
  if [25,37,52,98].contains(frame) {save(im,"phase-\(frame).png")}
  let ctx=CGContext(data:nil,width:720,height:600,bitsPerComponent:8,bytesPerRow:2880,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:1)!
  ctx.interpolationQuality = .high
  ctx.draw(im,in:CGRect(x:0,y:0,width:720,height:600))
  CGImageDestinationAddImage(dest,ctx.makeImage()!,[kCGImagePropertyGIFDictionary:[kCGImagePropertyGIFDelayTime:0.05]] as CFDictionary)
 }}
 precondition(CGImageDestinationFinalize(dest));exit(0)
}
if CommandLine.arguments.contains("--cast-preview") {
 let still=CommandLine.arguments.contains("--still")
 let n=still ? 3:150
 let dest=CGImageDestinationCreateWithURL(URL(fileURLWithPath:"新春羊村.gif") as CFURL,"com.compuserve.gif" as CFString,n,nil)!
 CGImageDestinationSetProperties(dest,[kCGImagePropertyGIFDictionary:[kCGImagePropertyGIFLoopCount:0]] as CFDictionary)
 for frame in 0..<n {autoreleasepool {
  let variant=still ? frame:frame/50
  let ctx=CGContext(data:nil,width:1080,height:1080,bitsPerComponent:8,bytesPerRow:4320,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:1)!
  for i in 0..<9 {
   let t=still ? 0.85:Double(frame%50)*0.05
   let x=Double(250+470*(i%3)),y=310.0
   view.sky.reset()
   let shell=Shell(carriesPortrait:true,time:0,x:x,y:y,id:[0,1,3,2,4,3,4,1,0][i],style:i%3,seed:UInt64(167+i))
   shell.paint(view.sky,t+0.12)
   view.drawPortrait(i,x,y,t,variant)
   let tile=view.sky.image().cropping(to:CGRect(x:x-180,y:y-180,width:360,height:360))!
   ctx.draw(tile,in:CGRect(x:360*(i%3),y:360*(2-i/3),width:360,height:360))
  }
  let im=ctx.makeImage()!
  if still || frame%50==17 {save(im,["全身","大头","萌趣"][variant]+".png")}
  let small=CGContext(data:nil,width:810,height:810,bitsPerComponent:8,bytesPerRow:3240,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:1)!
  small.interpolationQuality = .high
  small.draw(im,in:CGRect(x:0,y:0,width:810,height:810))
  CGImageDestinationAddImage(dest,small.makeImage()!,[kCGImagePropertyGIFDictionary:[kCGImagePropertyGIFDelayTime:0.05]] as CFDictionary)
 }}
 precondition(CGImageDestinationFinalize(dest));exit(0)
}
if CommandLine.arguments.contains("--test"){
 precondition(view.styleChoice==4)
 let testSky=Sky()
 for style in 0...3 {
  var shell=Shell(time:1,x:710,y:300,id:3,style:style,seed:13)
  testSky.reset()
  let base=style==1 ? gold:palette[3]
  let age=1.8-1.0
  testSky.glow(710,300,260,base*(0.16*exp(-age*1.6)+0.37*exp(-age*11)))
  let flashOnly=Array(UnsafeBufferPointer(start:testSky.data,count:W*sea))
  testSky.reset();shell.paint(testSky,1.8)
  precondition((0..<(W*sea)).contains{testSky.data[$0] != flashOnly[$0]})
  let full=Array(UnsafeBufferPointer(start:testSky.data,count:W*sea))
  testSky.reset();shell.carriesText=true;shell.paint(testSky,1.8)
  var added=0,softer=0
  for i in flashOnly.indices {
   let pixel=testSky.data[i]
   precondition(pixel>=flashOnly[i] && pixel<=full[i])
   if pixel>flashOnly[i] {added+=1}
   if pixel<full[i] {softer+=1}
  }
  precondition(added>1000 && softer>1000)
 }
 print("Text background bursts passed")
 let midnight=Calendar(identifier:.gregorian).date(from:DateComponents(year:2027,month:1,day:1))!
 precondition(view.dateTitle(midnight.addingTimeInterval(-1))=="2026年12月31日")
 precondition(view.dateTitle(midnight)=="2027年1月1日")
 var keys=["tick"]
 for family in SoundBank.families {
  var last=""
  for _ in 0..<4 {
   var round=Set<String>()
   for _ in 0..<SoundBank.count(family) {
    let key=view.bank.pick(family)
    precondition(key != last && round.insert(key).inserted);last=key
   }
   if !keys.contains(last) {keys+=Array(round)}
  }
 }
 precondition(Set(keys).count==39)
 for (i,family) in SoundBank.families.dropLast().enumerated(){
  let shell=Shell(carriesText:i==7,carriesPortrait:i==6,time:1,x:720,y:300,id:1,style:min(i,3),seed:UInt64(i))
  precondition(shell.soundFamily==family)
 }
 print("PASS: 8 sound families, 6 launches, no adjacent repeats")
 for key in keys {
  let player=try! AVAudioPlayer(contentsOf:Bundle.main.url(forResource:key,withExtension:"wav")!)
  precondition(player.duration>0.1)
 }
 view.toggleSound();view.play("tick",1);precondition(view.events.isEmpty)
 view.toggleSound();precondition(view.sound)
 let d=Date(timeIntervalSince1970:floor(Date().timeIntervalSince1970))
 for k in 0...2 {precondition(view.presetDate(k,d)>d)}
 view.arm(d.addingTimeInterval(120),d)
 precondition(view.words.isEmpty)
 view.resetShow()
 view.auto=false;view.slow=true
 view.arm(d.addingTimeInterval(60),d)
 view.advance(1,d.addingTimeInterval(50))
 precondition(view.finalCount && !view.slow && view.auto)
 view.advance(2,d.addingTimeInterval(63))
 precondition(view.deadline==nil && view.shots.filter{$0.time==2}.count==3)
 precondition(view.shots.count+view.queue.count==47)
 for word in view.words {
  precondition(word.1.count<=4 && (view.shots+view.queue).contains{ $0.carriesText && abs($0.time+0.04-word.0)<0.001 && $0.x==word.2 && $0.y==word.3})
 }
 precondition(!view.auto);view.auto=true
 for j in 0...6000 {view.advance(2+Double(j)/30,d.addingTimeInterval(63+Double(j)/30))}
 precondition(view.round>=7 && view.shots.count<20)
 let testWindow=NSWindow(contentRect:view.frame,styleMask:[.titled],backing:.buffered,defer:false)
 testWindow.contentView=view
 view.options()
 precondition(view.popup.numberOfItems==3)
 view.popup.selectItem(at:0);view.changePreset()
 precondition(view.themeMenu.numberOfItems==7 && view.picker.dateValue>d)
 for k in 0..<4 {
  for phrase in view.library.flatMap({$0.1})+["🥳","你好🌙","A＋B"] {
   precondition(!view.edgeMask(phrase,k).isEmpty)
  }
 }
 print("masks",view.masks.count)
 precondition(view.portraits.count==9)
 for i in castNames.indices {
  print(castNames[i],view.portraits[i].map{$0.count})
  precondition(view.portraits[i].count==3 && view.portraits[i].allSatisfy{$0.count>200 && $0.count<4300})
  view.stylesLeft[i]=[]
  let ids=(0..<9).map{_ in view.variantFor(i)}
  precondition(Set(ids.prefix(3)).count==3 && zip(ids,ids.dropFirst()).allSatisfy{$0 != $1})
 }
 for phrase in view.library.flatMap({$0.1}) {
  let choices=view.candidates(phrase)
  precondition(choices.count<9 && Set(choices).count>=2 && choices.allSatisfy(view.portraits.indices.contains),phrase)
 }
 for phrase in ["我爱你","下班啦","暴富","哈哈哈","未知",""] {
  view.resetShow()
  view.lines=[phrase];view.score(1,false)
  precondition(view.stickers.allSatisfy{view.candidates(phrase).contains($0.1)})
  precondition(zip(view.stickers,view.stickers.dropFirst()).allSatisfy{$0.1 != $1.1})
 }
 view.lines=[]
 for index in view.portraits.indices {for variant in 0..<3 {
  view.sky.reset()
  view.sky.glow(720,300,260,gold*0.4)
  let before=Array(UnsafeBufferPointer(start:view.sky.data,count:W*sea))
  view.drawPortrait(index,720,300,0.8,variant)
  precondition((0..<(W*sea)).allSatisfy{view.sky.data[$0]>=before[$0]})
 }
 }
 print("Portrait matching and lighting passed")
 precondition(view.library.map{$0.1.count}==[28,28,24,28,28,20] && view.library.allSatisfy{$0.1.allSatisfy{(1...4).contains($0.count)}})
 for kind in 0...2 {
  for p in 0...6 {
   view.resetShow();view.chosen=p;view.selected=kind
   view.score(1,true)
   if kind==0 {precondition(view.queue.count==168 && view.words.count==16 && view.stickers.count==16)
    precondition(view.finaleEnd-view.titleEnd-1>47 && view.finaleEnd>view.words.last!.0+3.9 && view.finaleEnd>view.stickers.last!.0+2.2)
    precondition(view.words.allSatisfy{$0.0>1+view.titleEnd} && view.stickers.allSatisfy{$0.0>1+view.titleEnd})
    precondition(Set(view.queue.filter{$0.style==3}.map{$0.seed%3}).count==3)
    precondition(view.queue.filter{$0.time<=1+view.titleEnd}.count==38)
    precondition(view.queue.first!.time==2)
    precondition(view.queue.filter{$0.titleShell}.count==1)
    let fromCrown=view.queue.dropFirst(37)
    precondition(zip(fromCrown,fromCrown.dropFirst()).allSatisfy{$1.time-$0.time<($1.time<=28.8 ? 0.49:0.858)})
    let tail=view.queue.dropFirst(38)
    let times=Array(Set(tail.map{$0.time})).sorted()
    precondition(zip(times,times.dropFirst()).allSatisfy{$1-$0<0.858})
    let groups=Dictionary(grouping:tail,by:{$0.time})
    precondition(groups.values.filter{$0.count==2}.count==12 && groups.values.filter{$0.count==3}.count==2)
    precondition(abs(view.finaleEnd-63.7075)<0.001)
    precondition(tail.allSatisfy{!($0.carriesPortrait && $0.carriesText)})
    let ending=Array(tail.suffix(5))
    precondition(abs(ending[2].time-58.995)<0.001)
    precondition(abs(ending[4].time-ending[3].time-0.6125)<0.001)
    precondition(abs(view.next-ending[4].time-0.45)<0.001)
    precondition(ending[2].carriesPortrait && ending[2].burstScale>1.5 && ending[2].x==720)
    precondition(ending.filter{$0.burstScale<0.6}.count==4)
    } else {precondition(view.words.count==8 && view.stickers.count>=5)}
   precondition(view.stickers.allSatisfy{view.portraits.indices.contains($0.1)})
  }
 }
 view.resetShow();view.captions=false;view.score(1,false);precondition(view.words.isEmpty && !view.stickers.isEmpty)
 view.resetShow();view.stickerOn=false;view.captions=true;view.score(1,true);precondition(view.stickers.isEmpty && view.words.count==8)
 view.captions=true;view.stickerOn=true
 for n in 1...6 {
  view.resetShow();view.chosen=n
  var seen=Set<String>()
  for j in 0..<4 {
   view.queue=[];view.words=[];view.stickers=[]
   view.score(Double(j)*32,false)
   seen.formUnion(view.words.map{$0.1})
  }
  precondition(seen==Set(view.library[n-1].1))
 }
 precondition(view.styleMenu.numberOfItems==5)
 for k in 0..<3 {
  print(CTFontCopyPostScriptName(view.faces[k]))
  for group in view.library {
   for phrase in group.1 {
    for unit in phrase.utf16 {precondition(view.shape(unit,k,view.faces[k]) != nil)}
   }
  }
 }
 for choice in 0...4 {
  view.resetShow();view.styleChoice=choice
  view.lines=["万事胜意","下班啦","人间值得","🥳","你好🌙","A＋B","恭喜发财","要幸福"]
  view.score(1,false)
  let ids=view.words.map{$0.5}
  if choice==0 {precondition(Set(ids).count==3 && zip(ids,ids.dropFirst()).allSatisfy{$0 != $1})}
  else {precondition(Set(ids)==Set([choice-1]))}
  for word in view.words {
   view.clock=word.0+0.78
   let rep=view.bitmapImageRepForCachingDisplay(in:view.bounds)!
   view.cacheDisplay(in:view.bounds,to:rep)
  }
 }
 view.resetShow();view.lines=[];view.styleChoice=0;view.selected=0
 precondition(view.opening.groups.count==11 && view.opening.groups.allSatisfy{$0.count>350})
 let origin=Date(timeIntervalSince1970:1800000000.72)
 view.clock=313.23
 view.arm(origin.addingTimeInterval(10),origin,trial:true)
 precondition(view.showGlass && view.parts(view.displayStamp)==["23","59","50"])
 view.advance(322.33,origin.addingTimeInterval(9.1))
 precondition(view.parts(view.displayStamp)==["23","59","59"])
 view.advance(323.23,origin.addingTimeInterval(10))
 precondition(view.parts(view.displayStamp)==["00","00","00"] && view.showGlass)
 view.advance(324.7,origin.addingTimeInterval(11.47))
 precondition(!view.showGlass)
 view.resetShow();view.arm(midnight,midnight.addingTimeInterval(-86400))
 precondition(!view.showGlass)
 view.advance(401,midnight.addingTimeInterval(-5))
 precondition(view.showGlass && view.parts(view.displayStamp)==["23","59","55"])
 view.events=[]
 view.advance(406,midnight)
 precondition(view.displayStamp==midnight && view.shots.filter{$0.time==407}.count==6 && view.queue.contains{$0.time>406})
 precondition(view.runningNewYear)
 let schedule=(view.shots+view.queue).sorted{$0.time<$1.time}
 precondition(schedule.count==168)
 view.auto=false
 for i in 1...3762 {
  view.advancePlayback(1.0/60,midnight.addingTimeInterval(Double(i)/60))
 }
 precondition(view.runningNewYear && abs(view.clock-view.reveal-62.7)<0.0001)
 view.advancePlayback(2.0/60,midnight.addingTimeInterval(3764.0/60))
 precondition(!view.runningNewYear && view.clock>=view.finaleEnd)
 let played=view.events.map{$0.split(separator:" ")}
 let reports=played.filter{!$0[1].hasPrefix("rise") && $0[1] != "tick"}
 let rises=played.filter{$0[1].hasPrefix("rise")}
 precondition(reports.count==168 && rises.count==168)
 for (i,shell) in schedule.enumerated(){
  let entry=reports[i],lag=Double(entry[0])!-shell.time
  precondition(lag >= -0.0001 && lag<0.017 && entry[1].hasPrefix(shell.soundFamily))
  precondition(Float(entry[2])!>0 && abs(Float(entry[3])!-Float((shell.x-720)/1000))<0.001)
  precondition(abs(Double(rises[i][0])!+1-shell.time)<0.017)
 }
 print("PASS: 168 launches and 168 original reports, family, time and pan")
 let resumed=view.clock
 view.advancePlayback(0.2)
 precondition(abs(view.clock-resumed-0.2)<0.0001)
 precondition(view.queue.isEmpty && view.shots.isEmpty)
 view.resetShow();view.selected=0;view.auto=true;view.clock=0
 view.arm(origin.addingTimeInterval(10),origin,trial:true)
 view.advance(10,origin.addingTimeInterval(10))
 let lastBurst=view.queue.last!.time
 for i in 1...3690 {view.advance(10+Double(i)/60,origin.addingTimeInterval(10+Double(i)/60))}
 precondition(view.round==2 && view.runningNewYear)
 let firstAuto=view.shots.filter{$0.time>lastBurst}.map{$0.time}.min()!
 precondition((1.449...1.467).contains(firstAuto-lastBurst))
 precondition(view.shots.contains{$0.time==lastBurst})
 print("PASS: 62.7075s show, automatic handoff gap",firstAuto-lastBurst)
 for width in [1440,1600] {
  let band=Sky(width,900)
  for i in 0...96 {
   band.reset()
   LowFireworks.draw(in:band,at:1.5+Double(i)/20)
   for section in 1...7 {
    let start=section*width/9,end=(section+1)*width/9
    var visible=0
    for y in stride(from:445,to:685,by:3) {
     for x in stride(from:start,to:end,by:3) where band.data[y*width+x]>>24>55 {visible+=1}
    }
    precondition(visible>10,"Empty lower band at frame \(i), section \(section)")
   }
  }
  for age in [0.0,0.81,7.25] {
   band.reset();LowFireworks.draw(in:band,at:age)
   precondition((0..<(width*900)).allSatisfy{band.data[$0]==0})
  }
 }
 print("PASS: continuous lower fireworks across 16:10 and 16:9")
 print("Particle opening / trials / midnight scheduling passed")
 print(view.art.fontName);print("passed",view.round,view.serial)
 exit(0)
}
if CommandLine.arguments.contains("--check-effects"){
 view.selected=1
 view.auto=true
 view.styleChoice=4
 view.lines=["新年快乐","心想事成","万事胜意","下班啦"]
 view.score(1,false)
 let epoch=Date()
 for i in 0...250 {
  let t=Double(i)/30
  view.advance(t,epoch.addingTimeInterval(t))
  if [50,60,82,181,199].contains(i) {
   let rep=view.bitmapImageRepForCachingDisplay(in:view.bounds)!
   view.cacheDisplay(in:view.bounds,to:rep)
   save(rep.cgImage!,"work/render11-\(i).png")
  }
 }
 exit(0)
}
if CommandLine.arguments.contains("--demo"){
 let epoch=Date()
 view.auto=true;view.selected=1;view.styleChoice=4
 view.lines=["新年快乐","心想事成","万事胜意","平安喜乐","顺风顺水","喜气洋洋"]
 view.score(1,false)
 for i in 0..<300 {
  autoreleasepool {
   let t=Double(i)/25
   view.advance(t,epoch.addingTimeInterval(t))
   let rep=view.bitmapImageRepForCachingDisplay(in:view.bounds)!
   view.cacheDisplay(in:view.bounds,to:rep)
   save(rep.cgImage!,"work/demo11/\(i).png")
  }
 }
 try! view.events.joined(separator:"\n").write(toFile:"work/demo11events",atomically:true,encoding:.utf8)
 exit(0)
}
if CommandLine.arguments.contains("--preview"){
 let start=CACurrentMediaTime()
 try! FileManager.default.createDirectory(atPath:"work/official11frames",withIntermediateDirectories:true)
 let epoch=Calendar(identifier:.gregorian).date(from:DateComponents(year:2026,month:12,day:31,hour:23,minute:59,second:50))!
 view.selected=0
 view.chosen=1
 view.arm(epoch.addingTimeInterval(10),epoch)
 var rendering=0.0, peak=0.0
 for i in 0..<750 {
  autoreleasepool {
   let t=Double(i)/25
   view.advancePlayback(i==0 ? 0:1.0/25,epoch.addingTimeInterval(t))
   if i==225 {precondition(view.shots.isEmpty)}
   if i==250 {precondition(view.deadline==nil && view.shots.filter{abs($0.time-t-1)<0.01}.count==6)}
   do {
    let rep=view.bitmapImageRepForCachingDisplay(in:view.bounds)!
    let before=CACurrentMediaTime()
    view.cacheDisplay(in:view.bounds,to:rep)
    if (270..<370).contains(i) {
     let cost=CACurrentMediaTime()-before
     rendering+=cost;peak=max(peak,cost)
    }
    save(rep.cgImage!,"work/official11frames/\(i).png")
   }
  }
 }
 try! view.events.joined(separator:"\n").write(toFile:"work/official11events",atomically:true,encoding:.utf8)
 print("opening draw mean/peak ms",rendering*10,peak*1000)
 print("export ms/frame",(CACurrentMediaTime()-start)*1000/750)
 exit(0)
}
class Delegate:NSObject,NSApplicationDelegate {
 func applicationDidFinishLaunching(_ note:Notification){
  SingleInstance.watch()
  agent.applicationDidFinishLaunching(note)
  if SingleInstance.testing {
   print("owner");fflush(stdout)
   DispatchQueue.main.asyncAfter(deadline:.now()+3){exit(0)}
  }
  bridge.start()
 }
 func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows flag:Bool)->Bool {view.openPanel();return false}
 func applicationShouldTerminateAfterLastWindowClosed(_ sender:NSApplication)->Bool {true}
}
let delegate=Delegate()
app.delegate=delegate
app.setActivationPolicy(.regular)
let menu=NSMenu(),item=NSMenuItem(),sub=NSMenu()
menu.addItem(item);item.submenu=sub
let settingsCommand=sub.addItem(withTitle:"小羊桌面烟花设置…",action:#selector(Show.openPanel),keyEquivalent:",")
settingsCommand.target=view
sub.addItem(NSMenuItem.separator())
sub.addItem(withTitle:"退出小羊桌面烟花",action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q")
let edit=NSMenu(title:"编辑"),editItem=NSMenuItem()
menu.addItem(editItem);editItem.submenu=edit
for (title,act,key) in [("剪切","cut:","x"),("复制","copy:","c"),("粘贴","paste:","v"),("全选","selectAll:","a")] {
 edit.addItem(withTitle:title,action:NSSelectorFromString(act),keyEquivalent:key)
}
app.mainMenu=menu
let w=DesktopWindow(contentRect:NSScreen.main?.visibleFrame ?? view.frame,styleMask:.borderless,backing:.buffered,defer:false)
w.isReleasedWhenClosed=false
w.isOpaque=false
w.backgroundColor = .clear
w.hasShadow=false
w.ignoresMouseEvents=true
w.level=NSWindow.Level(rawValue:NSWindow.Level.normal.rawValue-1)
w.collectionBehavior=[.canJoinAllSpaces,.stationary,.ignoresCycle]
w.title="小羊桌面烟花";w.contentView=view
w.acceptsMouseMovedEvents=true
w.fitDesktop()
let monitorToken=NotificationCenter.default.addObserver(forName:NSApplication.didChangeScreenParametersNotification,object:nil,queue:.main){_ in w.fitDesktop()}
if CommandLine.arguments.contains("--desktop-test") {
 view.selected=0;view.auto=false
 precondition(!w.isOpaque && !w.hasShadow && w.backgroundColor.alphaComponent==0 && w.ignoresMouseEvents)
 precondition(w.level.rawValue < NSWindow.Level.normal.rawValue)
 precondition(!view.wantsPointer(NSPoint(x:720,y:300),false))
 precondition(view.wantsPointer(NSPoint(x:720,y:300),true))
 precondition(!view.wantsPointer(NSPoint(x:540,y:802),false))
 precondition(!view.wantsPointer(NSPoint(x:322,y:52),false))
 view.options()
 let panel=view.settings!.contentView!
 let snap=panel.bitmapImageRepForCachingDisplay(in:panel.bounds)!
 panel.cacheDisplay(in:panel.bounds,to:snap)
 save(snap.cgImage!,"设置预览.png")
 for i in 1..<preferences.tabs.segmentCount {
  preferences.tabs.selectedSegment=i;preferences.switchPage()
  panel.cacheDisplay(in:panel.bounds,to:snap)
  save(snap.cgImage!,"设置预览-\(i).png")
 }
 preferences.tabs.selectedSegment=0;preferences.switchPage()
 for size in [NSSize(width:1920,height:1080),NSSize(width:2560,height:1080),NSSize(width:1080,height:1920),NSSize(width:1440,height:900)] {
  view.setFrameSize(size);view.fitCanvas()
  precondition(abs(CGFloat(view.sky.W)*view.canvasScale-size.width)<1 && abs(CGFloat(view.sky.H)*view.canvasScale-size.height)<1)
  let p=view.localPoint(NSPoint(x:size.width/2,y:size.height/2))
  precondition(p.x==720 && p.y==450)
 }
 view.setFrameSize(w.frame.size);view.fitCanvas()
 view.pattern.selectItem(at:2);view.entry.stringValue="你好｜小羊烟花"
 let action=NSButton();action.tag=1;view.handleSettings(action)
 precondition(view.mode==2 && view.lines==["你好","小羊烟花"])
 view.pauseShow();precondition(view.auto);view.pauseShow();precondition(!view.auto)
 view.options();action.tag=32;view.handleSettings(action)
 precondition(view.finalCount);view.cancelTimer();precondition(view.deadline==nil)
 view.resetShow()
 view.clock=1
 view.shots=[Shell(carriesPortrait:true,time:0,x:720,y:300,id:0,style:0,seed:123)]
 view.stickers=[(0.12,0,720,300,0)]
 let rep=view.bitmapImageRepForCachingDisplay(in:view.bounds)!
 view.cacheDisplay(in:view.bounds,to:rep)
 precondition(rep.hasAlpha && rep.colorAt(x:1,y:1)!.alphaComponent==0)
 save(rep.cgImage!,"透明桌面.png")
 view.shots=[];view.stickers=[]
 view.cacheDisplay(in:view.bounds,to:rep)
 precondition((0..<(view.sky.W*view.sky.H)).allSatisfy{view.sky.data[$0]==0})
 save(rep.cgImage!,"空闲桌面.png")
 print("Desktop alpha, reset and pointer routing passed")
 exit(0)
}
view.selected=0;view.auto=false
SingleInstance.check()
w.orderFrontRegardless();w.makeFirstResponder(view)
app.run()
