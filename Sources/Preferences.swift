import AppKit

final class Preferences:NSObject {
 let tabs=NSSegmentedControl(labels:["倒计时","羊村","烟花","通用"],trackingMode:.selectOne,target:nil,action:nil)
 let scheduleHint=NSTextField(labelWithString:"点击「开启倒计时」即可定时，无需另外保存。")
 let pages=(0..<4).map{_ in NSView(frame:NSRect(x:28,y:75,width:504,height:366))}
 let size=NSPopUpButton()
 let caption=NSTextField()
 let visible=NSButton(checkboxWithTitle:"显示角色",target:nil,action:nil)
 let front=NSButton(checkboxWithTitle:"互动烟花覆盖普通窗口",target:nil,action:nil)
 var originalVisibility=true
 let mode=NSPopUpButton()
 func build(_ s:Show){
  let win=NSWindow(contentRect:NSRect(x:0,y:0,width:560,height:534),styleMask:[.titled,.closable,.miniaturizable],backing:.buffered,defer:false)
  win.title="小羊桌面烟花";win.isReleasedWhenClosed=false;s.settings=win
  win.contentView=SettingsSurface(frame:win.contentView!.bounds)
  let root=win.contentView!
  var box=root
  func place(_ v:NSView,_ x:Int,_ y:Int,_ width:Int,_ h:Int=28){
   v.frame=NSRect(x:x,y:y,width:width,height:h);box.addSubview(v)
  }
  func label(_ title:String,_ y:Int,_ big:Bool=false){
   let t=NSTextField(labelWithString:title)
   t.font = .systemFont(ofSize:big ? 19:13,weight:big ? .semibold:.regular)
   if !big {t.textColor = .secondaryLabelColor}
   place(t,4,y,500,big ? 28:22)
  }
  func button(_ title:String,_ tag:Int,_ x:Int,_ y:Int,_ width:Int){
   let b=NSButton(title:title,target:s,action:#selector(Show.handleSettings(_:)))
   b.tag=tag;b.bezelStyle = .rounded;if tag==1 {b.keyEquivalent="\r"};if tag==33 {b.bezelColor = .controlAccentColor}
   place(b,x,y,width,34)
  }
  tabs.target=self;tabs.action=#selector(switchPage);tabs.selectedSegment=0
  tabs.segmentStyle = .rounded
  for i in pages.indices {tabs.setWidth(118,forSegment:i);root.addSubview(pages[i])}
  place(tabs,35,476,490,32)
  let rule=NSBox();rule.boxType = .separator;place(rule,0,65,560,1)
  s.statusText.textColor = .secondaryLabelColor;place(s.statusText,32,17,210,23)
  button("应用并关闭",1,390,14,143)
  scheduleHint.textColor = .secondaryLabelColor;place(scheduleHint,32,17,492,23)
  box=pages[0];label("桌面陪伴",326,true)
  label("单击角色放烟花，双击让大家集合拍照。",291)
  place(visible,4,239,180)
  label("角色大小",189);size.addItems(withTitles:["迷你 · 300 pt","小号 · 410 pt","标准 · 510 pt","大号 · 630 pt","特大 · 780 pt","近看 · 940 pt"])
  place(size,129,187,369)
  label("合影祝福",137);place(caption,132,136,362,25);caption.placeholderString="天天开心"
  label("最多 4 个字，留空使用「天天开心」。",100)
  label("调整站位或开启鼠标穿透，请点菜单栏「小羊桌面烟花」→「人物与位置」。",32)
  box=pages[1];label("烟花与祝福",326,true)
  button("齐射一次",2,378,324,122)
  s.pattern.addItems(withTitles:["混合烟花","彩色牡丹","鎏金垂柳","星簇连爆","造型烟花"])
  label("烟花花型",275);place(s.pattern,128,273,370)
  place(s.audioCheck,4,230,145);place(s.slowCheck,160,230,163);place(s.coverCheck,330,230,174)
  place(s.check,4,188,160);place(s.stickerCheck,160,188,180)
  s.themeMenu.addItems(withTitles:["自动轮换 · 6 类"]+s.library.map{$0.0})
  s.themeMenu.target=s;s.themeMenu.action=#selector(Show.pickTheme)
  s.styleMenu.addItems(withTitles:s.styleNames)
  label("祝福主题",144);place(s.themeMenu,128,142,370)
  label("祝福字体",104);place(s.styleMenu,128,102,370)
  label("自定义文字",62);place(s.entry,131,61,364,25)
  s.entry.placeholderString="留空使用所选主题";s.entry.cell?.isScrollable=true
  label("每条最多 4 个字，用 ｜ 分隔。按住 ⌥ 点击桌面可指定爆点。",16)
  box=pages[2];label("倒计时烟花秀",326,true)
  label("倒计时类型",266);s.popup.addItems(withTitles:s.presets);s.popup.target=s;s.popup.action=#selector(Show.changePreset)
  place(s.popup,127,264,370)
  s.picker.datePickerStyle = .textFieldAndStepper;s.picker.datePickerElements=[.yearMonthDay,.hourMinuteSecond]
  s.picker.calendar=Calendar(identifier:.gregorian);place(s.picker,130,214,364)
  label("燃放时间",216);place(s.timerText,4,167,492)
  button("10 秒试演",32,0,110,136);button("开启倒计时",33,143,110,136)
  s.cancelButton.target=s;s.cancelButton.action=#selector(Show.cancelTimer);s.cancelButton.bezelStyle = .rounded
  place(s.cancelButton,369,110,130,34)
  label("跨年默认在 2027 年元旦零点燃放。试演会替换已有定时。",57)
  label("请保持应用运行、电脑唤醒、桌面可见。退出后定时失效。",22)
  box=pages[3];label("使用模式",326,true)
  mode.addItems(withTitles:["保留当前设置","日常陪伴 · 互动时燃放","纯净烟花 · 隐藏角色","角色陪伴 · 自动燃放","节日庆典 · 设置倒计时"])
  mode.target=self;mode.action=#selector(preset);place(mode,0,267,498)
  place(front,4,207,460);label("互动烟花不会拦截鼠标。关闭此项后只在桌面层显示。",174)
  label("菜单栏可暂停全部动画，或单独控制角色和自动烟花。",110)
  label("锁屏、休眠或空闲 5 分钟后暂停绘制。",72)
  label("角色大小、位置和鼠标穿透偏好保存在本机。",34)
  switchPage();win.center()
 }
 var desired:Bool?
 @objc func preset(){
  let i=mode.indexOfSelectedItem
  guard i>0 else{refresh();return}
  desired=i==2 || i==3;visible.state=i==2 ? .off:.on
  if i==4 {tabs.selectedSegment=0;switchPage()}
 }
 @objc func switchPage(){
  let timerPage=tabs.selectedSegment==0
  scheduleHint.isHidden = !timerPage
  for v in scheduleHint.superview?.subviews ?? [] where v.tag==1 || v === bridge.sky.statusText {v.isHidden=timerPage}
  for (i,p) in pages.enumerated(){p.isHidden=i != [2,0,1,3][tabs.selectedSegment]}}
 func refresh(){
  desired=nil;mode.selectItem(at:0)
  let b=bridge,a=agent
  size.selectItem(at:a.size);caption.stringValue=b.caption
  originalVisibility = !a.hidden
  visible.state=originalVisibility ? .on:.off
  front.state=b.front ? .on:.off
 }
 func apply(){
  let b=bridge,a=agent
  if let auto=desired,auto != b.sky.auto {b.sky.pauseShow()}
  if desired != nil || originalVisibility != (visible.state == .on) {a.hidden=visible.state != .on}
  a.size=size.indexOfSelectedItem
  b.front=front.state == .on
  b.caption=caption.stringValue.isEmpty ? "天天开心":String(caption.stringValue.prefix(4))
  defaults.set(a.size,forKey:"size")
  a.clearInput();if a.timer != nil {a.position()}
 }
}
