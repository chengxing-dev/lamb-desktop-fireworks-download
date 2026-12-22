import AppKit
import CoreText

extension Show {
 func light(_ x:Double,_ y:Double,_ level:Double){
  let a=V(255,175,68)*level
  sky.glow(x,y,21,a*0.21);sky.glow(x,y,6,a)
  for j in -22...22 {
   let v=white*(pow(1-abs(Double(j))/23,3)*level)
   sky.dot(x+Double(j),y,v);sky.dot(x,y+Double(j),v)
  }
 }
 // Reduce only emitted background light before painting the show overlays.
 func reserveContrast(){
  func soften(_ x:Double,_ y:Double,_ rx:Double,_ ry:Double,_ weight:Double) {
   let cx=x*sky.sx,cy=y*sky.sy
   let left=max(0,Int(cx-rx)),right=min(sky.W,Int(cx+rx))
   for row in max(0,Int(cy-ry))..<min(sky.H,Int(cy+ry)) {
    let dy=(Double(row)-cy)/ry
    for col in left..<right {
     let dx=(Double(col)-cx)/rx
     let strength=weight*min(1,max(0,(1-dx*dx-dy*dy)*1.75))
     let index=row*sky.W+col
     if strength>0 && sky.data[index] != 0 {sky.data[index]=pack(unpack(sky.data[index])*(1-strength))}
    }
   }
  }
  if clock-reveal<titleEnd {
   let a=clock-reveal
   let ox=Double(sky.W)/2,oy=Double(sky.H)/2-450
   let text=0.77*ease((a-1.05)/0.44)*ease((3.92-a)/0.55)
   if text>0 {
    soften(720,(oy+(captions ? 190:287))/sky.sy,460,171,text)
    if captions {soften(720,(oy+361)/sky.sy,380,114,text)}
   }
   let cast=0.74*ease((a-3.73)/0.62)*ease((6.02-a)/0.57)
   if cast>0 {
    soften(720,(oy+236)/sky.sy,230,231,cast)
    for side in [-1.0,1.0] {soften((ox+side*386)/sky.sx,(oy+306)/sky.sy,177,183,cast)}
   }
   return
  }
  for (t,_,x,y,_,_) in words {
   let a=clock-t
   if a>0 && a<2.85 {soften(x,y,205,90,0.85*ease(a/0.26)*ease((2.85-a)/0.95))}
  }
  for (t,_,x,y,_) in stickers {
   let a=clock-t
   if a>0 && a<2.2 {soften(x,y,162,178,0.78*ease(a/0.24)*ease((2.2-a)/0.66))}
  }
 }
 func stageText(){if showGlass {flipClock()}}
}
