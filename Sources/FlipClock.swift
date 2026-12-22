import AppKit
import CoreText

private enum FlipFace {
 static let digits:[CGPath] = (0...9).map { i in
  if i==0 {
   let zero=CGMutablePath()
   zero.addRoundedRect(in:CGRect(x:-51,y:-119,width:102,height:238),cornerWidth:51,cornerHeight:51)
   zero.addRoundedRect(in:CGRect(x:-17,y:-85,width:34,height:170),cornerWidth:17,cornerHeight:17)
   return zero
  }
  let font=CTFontCreateWithName("AvenirNextCondensed-Bold" as CFString,240,nil)
  var unit=UniChar(48+i), glyph=CGGlyph()
  CTFontGetGlyphsForCharacters(font,&unit,&glyph,1)
  let path=CTFontCreatePathForGlyph(font,glyph,nil)!
  let b=path.boundingBoxOfPath
  let sx=min(103/b.width,1.16), sy=238/b.height
  var t=CGAffineTransform(a:sx,b:0,c:0,d:-sy,tx:-b.midX*sx,ty:b.midY*sy)
  return path.copy(using:&t)!
 }
 static let card=CGPath(roundedRect:CGRect(x:-164,y:-164,width:328,height:328),cornerWidth:34,cornerHeight:34,transform:nil)
 // Rotate around the hinge and project the free edge toward the viewer.
 static func rotate(_ path:CGPath,_ angle:Double)->CGPath {
  if angle==0 {return path}
  let result=CGMutablePath(), co=cos(angle), depth=sin(angle)/1150
  path.applyWithBlock { element in
   let e=element.pointee
   func point(_ n:Int)->CGPoint {
    let p=e.points[n], k=1/(1-abs(p.y)*depth)
    return CGPoint(x:p.x*k,y:p.y*co*k)
   }
   switch e.type {
   case .moveToPoint: result.move(to:point(0))
   case .addLineToPoint: result.addLine(to:point(0))
   case .addQuadCurveToPoint: result.addQuadCurve(to:point(1),control:point(0))
   case .addCurveToPoint: result.addCurve(to:point(2),control1:point(0),control2:point(1))
   case .closeSubpath: result.closeSubpath()
   @unknown default: break
   }
  }
  return result
 }
}

extension Show {
 func calendarLine(_ date:Date)->String {
  var lunar=Calendar(identifier:.chinese)
  lunar.timeZone = .current
  let c=lunar.dateComponents([.month,.day,.weekday],from:date)
  let month=Array("正二三四五六七八九十冬腊")[c.month!-1]
  let d=c.day!
  let day=d==20 ? "二十":d==30 ? "三十":["初","十","廿"][(d-1)/10]+String(Array("一二三四五六七八九十")[(d-1)%10])
  let week=Array("日一二三四五六")[c.weekday!-1]
  return dateTitle(date)+"  "+(c.isLeapMonth == true ? "闰":"")+"\(month)月\(day) 周\(week)"
 }
 func flipClock(){
  let ctx=NSGraphicsContext.current!.cgContext
  let age=finalCount ? 0:max(0,clock-reveal)
  let opacity=selected==0 ? 1-ease((age-0.94)/0.22):ease((remaining-0.43)/0.49)
  guard opacity>0 else{return}
  let date=displayStamp, now=parts(date), old=parts(date.addingTimeInterval(-1))
  let elapsed=finalCount ? date.timeIntervalSince1970-floor(date.timeIntervalSince1970):age
  let phase=finalCount && remaining>9.5 ? 1:min(1,elapsed/0.42)
  ctx.saveGState()
  ctx.setAlpha(opacity)
  ctx.beginTransparencyLayer(auxiliaryInfo:nil)
  ctx.saveGState()
  ctx.setShadow(offset:CGSize(width:0,height:2),blur:8,color:rgba(0,0.95))
  label(calendarLine(date),720,180,31,0.95)
  if selected==0 {
   if finalCount {
    label(remaining<=5 ? "距离新年还有 \(Int(ceil(remaining))) 秒":"此刻，愿你幸福",720,650,30,0.96)
   } else {
    let text="Happy New Year" as NSString
    let attrs:[NSAttributedString.Key:Any]=[.font:NSFont.boldSystemFont(ofSize:33),.obliqueness:0.18,.foregroundColor:NSColor.white]
    text.draw(at:NSPoint(x:717-text.size(withAttributes:attrs).width/2,y:628),withAttributes:attrs)
    label("✧",545,650,26);label("✧",895,650,26)
   }
  }
  ctx.restoreGState()
  for i in 0..<3 {
   ctx.saveGState()
   ctx.translateBy(x:720+Double(i-1)*376,y:415)
   func leaf(_ pair:String,_ upper:Bool,_ angle:Double=0,_ shade:Double=0){
    ctx.saveGState()
    ctx.clip(to:CGRect(x:-200,y:upper ? -180:2,width:400,height:178))
    let panel=FlipFace.rotate(FlipFace.card,angle)
    ctx.addPath(panel)
    ctx.setFillColor(rgba(upper ? 0x1d2029:0x141720,angle>0 ? 0.98:0.62))
    ctx.fillPath()
    ctx.addPath(panel);ctx.clip()
    ctx.setFillColor(rgba(upper ? 0xf6f7fb:0xffffff))
    for (j,ch) in pair.utf8.enumerated() {
     var shift=CGAffineTransform(translationX:j==0 ? -61:61,y:0)
     let digit=FlipFace.digits[Int(ch)-48].copy(using:&shift)!
     ctx.addPath(FlipFace.rotate(digit,angle));ctx.fillPath(using:.evenOdd)
    }
    if shade>0 {ctx.setFillColor(rgba(0x040610,shade));ctx.fill(CGRect(x:-200,y:-180,width:400,height:360))}
    ctx.restoreGState()
   }
   if phase<1 && old[i] != now[i] {
    let first=phase<0.5
    let angle=Double.pi*(first ? phase:1-phase)
    leaf(now[i],true,0,first ? 0.42*cos(angle):0)
    leaf(old[i],false,0,first ? 0:0.55*cos(angle))
    if angle<Double.pi/2 {
     leaf(first ? old[i]:now[i],first,angle,0.49*sin(angle))
    }
   } else {leaf(now[i],true);leaf(now[i],false)}
   ctx.setFillColor(rgba(0x05060a,0.8));ctx.fill(CGRect(x:-164,y:-2,width:328,height:4))
   ctx.restoreGState()
  }
  ctx.endTransparencyLayer()
  ctx.restoreGState()
 }
}
