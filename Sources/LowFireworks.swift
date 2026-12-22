import Foundation

// A line of small shells below the titles, independent of the large shells
// and the fan jets. Each firing position has overlapping, staggered volleys.
struct LowFireworks {
 struct Star {
  let vx,vy,life,heat,phase:Double
 }
 static let colors=[V(255,66,122),V(255,177,59),V(94,185,255),V(244,97,219),
                    V(255,117,57),V(106,255,191),V(182,106,255),V(255,201,101)]
 static let patterns:[[Star]]=(0..<12).map { k in
  var g=Rand(s:UInt64(k+315))
  var stars=[Star]()
  let count=k%3==1 ? 48:62
  for n in 0..<count {
   let unit=(Double(n)+g.r()*0.76)/Double(count)
   let theta=k%3==1 ? (unit-0.5)*3.55:unit*tau
   let speed=(0.78+0.26*g.r())*(n%4==0 ? 0.58:1)
   let vy=cos(theta)*speed
   stars.append(Star(vx:sin(theta)*speed,vy:vy,life:0.93+g.r()*0.40,
                     heat:0.6+g.r()*0.6,phase:g.r()*tau))
  }
  return stars
 }
 static func draw(in sky:Sky,at t:Double){
  guard t>0.84 && t<7.24 else{return}
  let half=max(7,Int((Double(sky.W)*0.44/81).rounded()))
  let spacing=Double(sky.W)*0.88/Double(half*2)
  let base=Double(sky.H)/2+205
  let strength=min(1,(t-0.84)*5,(7.24-t)*1.5)
  underlayer(sky,t,half,spacing,base,strength)
  for wave in 0..<7 {
   let beat=1.09+Double(wave)*0.795
   if t<beat-0.29 || t>beat+1.84 {continue}
   for k in -half...half {
    let u=Double(k)/Double(half)
    let offset:Double
    switch wave%4 {
    case 0: offset=abs(u)*0.24
    case 1: offset=(1-abs(u))*0.33
    case 2: offset=(1+u)*0.19
    default: offset=(1-u)*0.19
    }
    var g=Rand(s:UInt64(101+wave*311+k+half))
    let age=t-beat-offset-0.085*g.r()
    if age < -0.28 || age>1.33 {continue}
    let i=k+half
    let x=Double(sky.W)/2+Double(k)*spacing
    let drift=(g.r()-0.5)*43
    let high=(i+wave)%2==0
    let lift=(high ? 115.0:68.0)+g.r()*29
    let radius=(high ? 86.0:61.0)+g.r()*18
    let tint=colors[(3*i+wave*5+wave/2)%colors.count]
    let centerX=x+drift,centerY=base-lift
    // Short comets lift off only as far as the lower band.
    if age<0.19 {
     for h in 0..<23 {
      let behind=Double(h)/23
      let p=(age-behind*0.19)/0.28+1
      guard p>=0 && p<1 else{continue}
      let px=x+drift*p
      let py=base-lift*p*(1.45-0.45*p)
      let c=(tint+white*0.42)*(strength*(1-behind))
      sky.dot(px,py,c*2)
      if h%3==0 {sky.glow(px,py,5,c*0.41)}
     }
    }
    if age<0 {continue}
    let fade=strength*min(1,(1.33-age)*1.8)
    let flash=exp(-age*11)
    let color=tint*fade
    sky.glow(centerX,centerY,86,color*(0.11+flash*0.18))
    sky.glow(centerX,centerY,23,(tint+white)*(fade*flash*0.86))
    let variant=(i+wave*7)%patterns.count
    let stars=patterns[variant]
    // Integrate drag once per bloom, then project its stars onto the same time slices.
    let drag=variant%3==2 ? 2.5:3.35
    let gravity=variant%3==2 ? 88.0:61.0
    let d=radius*(1-exp(-drag*age))
    let fall=gravity*age*age
    let back=max(0,age-(variant%3==2 ? 0.46:0.27))
    let trail=d-radius*(1-exp(-drag*back))
    let drop=fall-gravity*back*back
    for (n,star) in stars.enumerated() where star.life>age {
     let light=star.heat*strength*min(1,(star.life-age)*2.25)*(0.88+0.25*sin(star.phase+age*18))
     let c=(n%6==0 ? white:(tint+white*0.16))*light
     let px=centerX+star.vx*d
     let py=centerY-star.vy*d+fall
     sky.dot(px,py,c*2.45)
     sky.glow(px,py,4,c*0.43)
     let dx=star.vx*trail
     let dy=drop-star.vy*trail
     let count=min(28,Int(max(abs(dx),abs(dy))*0.77)+1)
     for j in 1...count {
      let p=Double(j)/Double(count)
      let tail=c*((1-p)*0.91)
      let ax=px-p*dx, ay=py-p*dy-0.38*drop*p*(1-p)
      sky.dot(ax,ay,tail)
      if j%5==0 {sky.glow(ax,ay,3,tail*0.25)}
     }
    }
   }
  }
 }

 // Smaller counter-bursts break between the columns as the larger blooms fade.
 // Keep the middle active when the two outside waves trade places.
 private static func underlayer(_ sky:Sky,_ t:Double,_ half:Int,_ spacing:Double,_ base:Double,_ strength:Double) {
  for wave in 0..<7 {
   let beat=1.47+Double(wave)*0.795
   if t<beat || t>beat+1.31 {continue}
   for k in (1-half)..<half {
    let u=Double(abs(k))/Double(half)
    var g=Rand(s:UInt64(5001+wave*197+k+half))
    let shift=wave%2==0 ? 1-u:u
    let a=t-beat-0.22*shift-0.09*g.r()
    if a<0 || a>=1 {continue}
    let x=Double(sky.W)/2+(Double(k)+0.34*sin(Double(k+wave)*1.73))*spacing
    let y=base-26-49*pow(1-u,3)-g.r()*26
    let ink=colors[(k+half+5*wave+3)%colors.count]
    let color=ink*0.83+white*0.17
    let r=42+26*g.r()+20*pow(1-u,4)
    let power=strength*min(1,(1-a)*1.75)
    let flash=exp(-10*a)
    sky.glow(x,y,67,color*(power*(0.22+0.18*flash)))
    sky.glow(x,y,17,white*(power*flash*1.2))
    let stars=patterns[(k+half+wave*3)%12]
    let radius=r*(1-exp(-4.1*a))
    let drop=65*a*a
    for (n,star) in stars.enumerated() {
     let sparkle=sin(star.phase+26*a)
     let intensity=(0.84+0.44*sparkle)*power*star.heat
     let px=x+star.vx*radius
     let py=y-star.vy*radius+drop
     let c=(n%5==0 ? white:color)*intensity
     sky.dot(px,py,c*3)
     sky.glow(px,py,4,c*0.55)
     if sparkle>0.73 {sky.glow(px,py,8,c*0.17)}
     let path=min(radius,7+23*exp(-a*4))
     for j in 1...8 {
      let f=Double(j)/9
      sky.dot(px-star.vx*path*f,py+f*(star.vy*path-a*19),c*(1-f))
     }
    }
   }
  }
 }
}
