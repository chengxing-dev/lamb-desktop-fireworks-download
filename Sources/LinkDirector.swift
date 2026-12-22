import AppKit
import QuartzCore

final class LinkDirector {
 let cast=[3,2,4,0,6,7,8,5,1]
 var sky:Show {view}
 let fx=Show(frame:.zero)
 let panel=NSPanel(contentRect:.zero,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
 let enabled=true,click=true,stories=true,photo=true,response=true,sparkle=true,countdown=true; var front=true
 var frozen=false,directing=false,assembled=false
 var lastBeat=11,dirty=false
 var caption="天天开心"
 var actor:Portrait {agent.view}
 func setSound(_ on:Bool,save:Bool=true){
  for layer in [sky,fx] {
   if layer.sound != on {layer.toggleSound()}
   layer.audioCheck.state=on ? .on:.off
  }
  if save && !CommandLine.arguments.contains("--link-test") {defaults.set(on,forKey:"effectsEnabled")}
 }
 func start(){
  panel.contentView=fx;panel.backgroundColor = .clear;panel.isOpaque=false
  panel.hasShadow=false;panel.hidesOnDeactivate=false;panel.ignoresMouseEvents=true
  panel.collectionBehavior=[.canJoinAllSpaces,.stationary,.ignoresCycle,.fullScreenNone]
  fx.auto=false;fx.live=true
  let legacy=(defaults.object(forKey:"showVolume") as? Int ?? 100)>0
  setSound(defaults.object(forKey:"effectsEnabled") as? Bool ?? legacy,save:false)
  sky.run()
  if CommandLine.arguments.contains("--link-test"){verify()}
 }
 func freeze(){
  frozen.toggle();agent.clearInput();agent.panel.ignoresMouseEvents=true
  if frozen {w.ignoresMouseEvents=true;panel.orderOut(nil)}
 }
 func align(){
  let level=front ? NSWindow.Level.floating:w.level
  if panel.level != level {panel.level=level}
  if panel.frame != w.frame {panel.setFrame(w.frame,display:false)}
 }
 func fire(_ i:Int,_ x:Double,_ y:Double,_ color:Int,_ style:Int,face:Bool=false,text:String=""){
  align()
  let p=agent.panel.frame
  let a=actor.pose(i)
  let origin=NSPoint(x:(p.minX+a.x*p.width/1720-w.frame.minX)*1440/w.frame.width,
   y:(w.frame.maxY-p.minY-(a.y+90)*p.width/1720)*900/w.frame.height)
  fx.serial+=1
  let time=fx.clock+1
  let showFace=face && sky.stickerOn, showText=sky.captions && !text.isEmpty
  fx.shots.append(Shell(carriesText:showText,carriesPortrait:showFace,time:time,x:x,y:y,id:color,style:style,seed:UInt64(fx.serial*3),origin:origin))
  if showFace {let id=cast[i];fx.stickers.append((time+0.12,id,x,y,fx.variantFor(id)))}
  if showText {fx.words.append((time+0.12,text,x,y,honey,sky.nextFace(text,sky.chosen>0 ? sky.chosen-1:0)))}
  if fx.shots.count>18 {fx.shots.removeFirst()}
 }
 func clicked(_ i:Int){
  guard enabled && click && !directing else{return}
  fire(i,360+centers[i]*720/1720,310,i%6,sky.mode==0 ? 0:sky.mode-1,face:true)
 }
 func poseTick(){
  guard enabled && !directing else{return}
  if stories && (!actor.spontaneous || sky.auto) {
   switch (actor.chapter,actor.tick) {
   case (0,18),(0,46):fire(3,945,292,0,0);fire(4,495,292,4,0)
   case (1,34):fire(2,510,300,2,1)
   case (2,12),(2,22),(2,32):fire(0,240+Double(actor.tick)*10,320,5,2)
   case (3,21):fire(5,930,280,5,1)
   case (3,48):fire(6,1110,370,5,0)
   case (4,38):fire(8,980,300,1,3,text:"有你真好")
   default:break
   }
  }
  if photo {
   switch actor.shot {
   case 4,44:fire(0,280,355,0,0);fire(8,1160,355,4,0)
   case 65:fire(3,720,295,2,1,text:caption)
   case 94:fire(2,420,300,1,3);fire(6,1020,300,1,3)
   case 116:for j in 0..<6 {fire(j,195+210*Double(j),j%2==0 ? 230:380,j,2)}
   default:break
   }
  }
 }
 func cheer(){for i in 0..<9 {actor.greet(i)}}
 func conduct(_ s:Show,_ old:Double){
  let available=enabled && !agent.hidden && !agent.paused
  let newYear=s.selected==0
  let inShow=s.finalCount || (newYear ? s.clock<s.finaleEnd : s.clock-s.reveal<5)
  if inShow && actor.performing {actor.stopPerformance();agent.clearInput()}
  directing=available && countdown && inShow
  if actor.holdGroup && !(newYear && inShow) {
   actor.holdGroup=false
   // Skip the ordinary photo's fireworks when a countdown is cancelled early.
   if actor.shot>=0 {actor.shot=actor.shot<80 ? -1 : 148}
  }
  if directing {
   if newYear && s.finalCount && s.remaining>5 {
    if actor.busy {actor.stopPerformance()}
    actor.holdGroup=false;assembled=false;agent.clearInput()
   } else if newYear && !actor.holdGroup {
    agent.clearInput()
    if actor.shot<0 || actor.shot>148 {actor.shot = -1;actor.gather()}
    actor.shot=16;actor.holdGroup=true;assembled=true
   } else if !newYear && !assembled && s.finalCount {
    actor.stopStory();actor.shot = -1;agent.clearInput()
    if s.remaining<=5 {actor.gather();assembled=true}
   }
   let beat=s.finalCount ? Int(ceil(s.remaining)):0
   if beat<=(newYear ? 5:3) && beat != lastBeat {cheer()}
   if newYear && !s.finalCount {
    if response {
     for (t,id,_,_,_) in s.stickers where t>old && t<=s.clock {
      if let i=cast.firstIndex(of:id) {actor.greet(i)}
     }
     for shell in s.shots where shell.time>old && shell.time<=s.clock && shell.style==3 && shell.seed%3==0 {actor.greet(8)}
    }
    if s.shots.contains(where:{$0.burstScale>1 && $0.time>old && $0.time<=s.clock}) {cheer()}
    for moment in [1.0,1.76,2.65,3.38,4.02,4.62,5.42] where old-s.reveal<moment && s.clock-s.reveal>=moment {cheer()}
   }
   lastBeat=beat
  } else {assembled=false;lastBeat=11}
  guard available && response && !actor.busy && !directing else{return}
  for (t,id,_,_,_) in s.stickers where t>old && t<=s.clock {
   if let i=cast.firstIndex(of:id){actor.greet(i)}
  }
  for (t,str,_,_,_,_) in s.words where t>old && t<=s.clock {
   if str.contains("下班"){actor.greet(1)}
   if str.contains("暴富"){actor.greet(4)}
  }
  let hits=s.shots.filter{$0.time>old && $0.time<=s.clock}
  if hits.count>=5 {cheer()} else if hits.contains(where:{$0.style==3 && $0.seed%3==0}) {actor.greet(8)}
 }
 func active(_ s:Show)->Bool {
  !s.shots.isEmpty || !s.queue.isEmpty || !s.stickers.isEmpty || !s.words.isEmpty || s.finalCount || s.clock-s.reveal<s.titleEnd+0.3
 }
 func frame(_ s:Show){
  let now=CACurrentMediaTime(),dt=min(s.runningNewYear ? 0.15:0.07,now-s.last);s.last=now
  guard !frozen && agent.blockers.isEmpty && !agent.idleStopped else{
   if panel.isVisible {panel.orderOut(nil)}
   w.ignoresMouseEvents=true;return
  }
  s.trackDesktop()
  if w.occlusionState.contains(.visible) && (s.auto || active(s) || s.deadline != nil || dirty || s.aiming || directing) {
   let old=s.clock
   s.advancePlayback(dt);conduct(s,old)
   let draw=s.aiming || active(s)
   if draw || dirty {s.needsDisplay=true};dirty=draw
  }
  if active(fx){
   align()
   if !panel.isVisible {panel.orderFrontRegardless();if front && agent.panel.isVisible {agent.panel.order(.above,relativeTo:panel.windowNumber)}}
   if fx.sound != s.sound {fx.toggleSound()}
   fx.advance(fx.clock+dt);fx.needsDisplay=true
  } else if panel.isVisible {panel.orderOut(nil)}
 }
 func verify(){
  precondition(agent.item.button?.image?.isTemplate==true && agent.item.button?.image?.size.width==18)
  precondition(!sky.auto && panel.ignoresMouseEvents && !panel.isOpaque)
  precondition(cast.map{castNames[$0]} == ["沸羊羊","懒羊羊","暖羊羊","喜羊羊","灰太狼","红太狼","小灰灰","慢羊羊","美羊羊"])
  sky.sound=false
  clicked(3);frame(sky)
  precondition(panel.isVisible && panel.level == .floating && panel.ignoresMouseEvents)
  fx.advance(1.66)
  let snap=fx.bitmapImageRepForCachingDisplay(in:fx.bounds)!
  fx.cacheDisplay(in:fx.bounds,to:snap)
  precondition(snap.hasAlpha && (0..<(fx.sky.W*fx.sky.H)).contains{fx.sky.data[$0] != 0})
  save(snap.cgImage!,"角色烟花.png")
  fx.advance(6);frame(sky);precondition(!panel.isVisible)
  for i in 0..<9 {clicked(i);precondition(fx.stickers.last?.1==cast[i])}
  actor.playStory(0);actor.spontaneous=true;actor.tick=18
  let oldCount=fx.shots.count;poseTick();precondition(fx.shots.count==oldCount)
  for i in 0..<5 {
   actor.playStory(i);fx.shots=[]
   for _ in 0..<120 {poseTick();actor.advance()}
   precondition(fx.shots.count==[4,1,3,2,1][i])
  }
  actor.gather();fx.shots=[]
  for _ in 0..<200 {poseTick();actor.advance()}
  precondition(fx.shots.count==13 && !actor.busy)
  // Exercise the same run loop mode AppKit uses while tracking a menu.
  let before=agent.ticks
  let stop=Date().addingTimeInterval(0.28)
  while Date()<stop {_ = RunLoop.main.run(mode:.eventTracking,before:stop)}
  precondition(agent.ticks>before)
  print("PASS: character timer advances during menu tracking")
  let t=Date();sky.sound=false;sky.arm(t.addingTimeInterval(10),t,trial:true)
  for i in 0...1596 {
   let old=sky.clock;sky.advance(Double(i)/20,t.addingTimeInterval(Double(i)/20));conduct(sky,old);actor.advance()
   if i<100 {precondition(actor.shot<0 && !actor.holdGroup && sky.shots.isEmpty)}
   if i<200 {precondition(sky.shots.isEmpty && sky.queue.isEmpty && fx.shots.isEmpty)}
   if i==100 {precondition(actor.holdGroup && actor.beat[0]>=0)}
   if i==200 {precondition(sky.shots.count==6 && sky.shots.allSatisfy{$0.time==11})}
   if (200...223).contains(i) {precondition(sky.showGlass && sky.parts(sky.displayStamp)==["00","00","00"])}
   if i==224 {precondition(!sky.showGlass)}
   if [80,100,120,180,200,220,225,232,242,260,270,276,280,290,300,310,316,324,230,238,249,255,266,284,304,320,329,339,346,358,370,384,394,402,410,418,295,312,352,362,365,375,440,492,538,540,548,568,580,935,1140,1190,1205,1212,1223,1232].contains(i){
    let rep=sky.bitmapImageRepForCachingDisplay(in:sky.bounds)!
    sky.cacheDisplay(in:sky.bounds,to:rep)
    save(rep.cgImage!,"clock-\(i).png")
   }
   if (180...1454).contains(i) {
    precondition(actor.holdGroup && directing)
    for j in 0..<9 {precondition(abs(actor.pose(j).x-actor.goals[j])<0.01)}
   }
   for (time,id,_,_,_) in sky.stickers where time>old && time<=sky.clock {
    precondition(actor.beat[cast.firstIndex(of:id)!]>=0)
   }
   for shell in sky.shots where shell.time>old && shell.time<=sky.clock {
    precondition(sky.exploded.contains(shell.seed))
   }
   if (338..<1386).contains(i) {
    precondition(sky.shots.contains{$0.time>sky.clock && $0.time<=sky.clock+1.0001})
   }
   if i==490 {precondition(actor.heldTicks>200)}
   if i==1596 {precondition(!actor.holdGroup && actor.shot == -1)}
  }
  precondition(!directing && !sky.auto && !active(sky))
  let menu=NSMenu()
  agent.menuNeedsUpdate(menu)
  precondition(menu.items.first?.tag==45 && menu.items.filter{!$0.isSeparatorItem}.count==9)
  precondition(menu.item(withTag:41)==nil && menu.item(withTag:49)?.title=="音效")
  setSound(false,save:false)
  for on in [true,false] {
   agent.action(menu.item(withTag:49)!)
   agent.menuNeedsUpdate(menu)
   precondition((menu.item(withTag:49)!.state == .on)==on && sky.sound==on && fx.sound==on)
  }
  agent.action(menu.item(withTag:9)!)
  precondition(sky.shots.count==6 && actor.encorePending)
  var chapters=[Int]()
  for _ in 0..<800 {
   if actor.chapter>=0 && actor.tick==0 {chapters.append(actor.chapter)}
   poseTick();actor.advance()
  }
  precondition(chapters==[0,1,2,3,4] && !actor.busy && !actor.performing)
  agent.action(menu.item(withTag:9)!);agent.action(menu.item(withTag:9)!)
  precondition(!actor.performing && !actor.busy)
  print("PASS: combined volley, five chapters, stop and sound toggle")
  let actors=menu.items.first{$0.submenu != nil}!.submenu!
  precondition(actors.items.filter{!$0.isSeparatorItem}.map{$0.tag} == [5,6,7,3,2,4])
  precondition(agent.auto && agent.dwellEnabled && agent.clickEnabled && enabled)
  for expected in [true,false] {
   agent.action(menu.item(withTag:42)!)
   agent.menuNeedsUpdate(menu)
   precondition(sky.auto==expected && (menu.item(withTag:42)!.state == .on)==expected)
  }
  agent.action(menu.item(withTag:9)!)
  sky.quickNewYear(trial:true);agent.menuNeedsUpdate(menu)
  precondition(sky.selected==0 && sky.finalCount && menu.items.first?.tag==47 && menu.item(withTag:48) != nil)
  agent.updateIdle(305);precondition(!agent.idleStopped)
  conduct(sky,sky.clock);precondition(!actor.holdGroup && !actor.performing)
  sky.cancelTimer();conduct(sky,sky.clock)
  precondition(sky.deadline==nil && !sky.auto && !actor.holdGroup)
  if Date()<sky.displayTarget {
   sky.quickNewYear(trial:false)
   precondition(sky.deadline==sky.displayTarget && sky.parts(sky.displayTarget)==["00","00","00"])
   let original=sky.deadline;sky.quickNewYear(trial:true);precondition(sky.deadline==original)
   sky.cancelTimer()
  }
  // Simulate passive viewing through 10 minutes, including gaps between rounds.
  sky.resetShow();sky.live=false;sky.sound=false
  fx.resetShow();fx.auto=false;actor.stopPerformance();dirty=false
  let start=sky.clock
  var bursts=Set<UInt64>()
  for i in 0...12000 {
   let elapsed=Double(i)/20
   if i%20==0 {
    agent.updateIdle(elapsed)
    precondition(!agent.idleStopped && agent.timer != nil)
   }
   sky.advance(start+elapsed)
   bursts.formUnion(sky.exploded)
  }
  precondition(bursts.count>800)
  sky.resetShow();sky.auto=false
  agent.updateIdle(601);precondition(agent.idleStopped)
  sky.launch(450,260,1)
  sky.queue=sky.shots;sky.shots=[]
  agent.updateIdle(602);precondition(!agent.idleStopped && agent.timer != nil)
  sky.advance(sky.clock+0.5)
  agent.updateIdle(603);precondition(!agent.idleStopped && sky.shots.count==1)
  sky.advance(sky.clock+0.6);precondition(sky.exploded.count==1)
  sky.advance(sky.clock+4);precondition(!active(sky))
  fx.launch(300,250,2)
  agent.updateIdle(604);precondition(!agent.idleStopped)
  fx.sound=false;fx.advance(fx.clock+5)
  agent.updateIdle(605);precondition(agent.idleStopped && agent.timer==nil)
  agent.updateIdle(0);precondition(!agent.idleStopped && agent.timer != nil)
  print("PASS: simulated 600s automatic show, queued, airborne, interaction and idle recovery",bursts.count)
  print("PASS: quick menu, timer, trial, idle and cancellation")
  print("PASS: cast, five stories, group show, timed choreography and quiet return")
  exit(0)
 }
}
