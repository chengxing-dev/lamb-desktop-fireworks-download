import AppKit
import Darwin

enum SingleInstance {
 static let bundle="local.startide.village"
 static let testing=CommandLine.arguments.contains("--instance-test")
 static let interactive=Set(CommandLine.arguments).isDisjoint(with:["--stage","--test","--desktop-test","--link-test","--village-test","--preview","--burst-preview","--cast-preview","--check-effects","--demo"])
 static var resolving=false
 static func acquire(){
  guard interactive else{return}
  // Keep this descriptor open until process exit. A stale file never holds a lock.
  let url=FileManager.default.temporaryDirectory.appendingPathComponent(bundle+".instance.lock")
  let fd=open(url.path,O_RDWR|O_CREAT|O_CLOEXEC|O_NOFOLLOW,0o600)
  guard fd>=0 else{perror("open instance lock");exit(1)}
  guard flock(fd,LOCK_EX|LOCK_NB)==0 else{
   if errno==EWOULDBLOCK {print("duplicate");exit(0)}
   perror("instance lock");exit(1)
  }
 }
 static func conflicts()->[NSRunningApplication] {
  let ids=[bundle:"Startide","local.startide.show":"Startide","local.dockfriends.Tales":"Tales"]
  return NSWorkspace.shared.runningApplications.filter { other in
   guard other.processIdentifier != getpid(), !other.isTerminated,
    let id=other.bundleIdentifier,let exe=ids[id],other.executableURL?.lastPathComponent==exe else{return false}
   if id==bundle,let url=other.bundleURL,let b=Bundle(url:url),
      let n=b.object(forInfoDictionaryKey:"CFBundleVersion") as? String, (Int(n) ?? 0)>=23 {return false}
   return true
  }
 }
 static func check(){
  guard interactive && !resolving else{return}
  let old=conflicts()
  guard !old.isEmpty else{return}
  if testing {print("legacy");exit(0)}
  resolving=true
  let paused=bridge.frozen
  bridge.frozen=true
  agent.panel.orderOut(nil);bridge.panel.orderOut(nil);w.orderOut(nil)
  let alert=NSAlert()
  alert.messageText="已有桌面动画正在运行"
  alert.informativeText=old.compactMap{$0.localizedName}.joined(separator:"、")+" 正在运行。切换到新版会退出旧版，旧版未完成的定时将失效。"
  alert.addButton(withTitle:"保留旧版，退出新版")
  alert.addButton(withTitle:"退出旧版，使用新版")
  NSApp.activate(ignoringOtherApps:true)
  guard alert.runModal() == .alertSecondButtonReturn else{exit(0)}
  for a in old where !a.isTerminated {_ = a.terminate()}
  let limit=Date().addingTimeInterval(4)
  while Date()<limit && old.contains(where:{!$0.isTerminated}) {
   RunLoop.main.run(until:Date().addingTimeInterval(0.05))
  }
  if !conflicts().isEmpty {
   let notice=NSAlert();notice.messageText="请先从旧版菜单退出，再打开小羊桌面烟花。";notice.runModal();exit(0)
  }
  bridge.frozen=paused;resolving=false
  w.orderFrontRegardless()
  if agent.timer != nil {agent.position()}
 }
 static func watch(){
  guard interactive else{return}
  NSWorkspace.shared.notificationCenter.addObserver(forName:NSWorkspace.didLaunchApplicationNotification,object:nil,queue:.main){_ in check()}
  check()
 }
}
