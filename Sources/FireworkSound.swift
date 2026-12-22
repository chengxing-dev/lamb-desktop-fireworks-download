import Foundation

extension Shell {
 var soundFamily:String {
  if carriesPortrait {return "cast"}
  if carriesText {return "ink"}
  switch style {
  case 1:return "gold"
  case 2:return "cluster"
  case 3:return ["heart","orbit","rings"][Int(seed%3)]
  default:return "peony"
  }
 }
}

final class SoundBank {
 static let families=["peony","gold","cluster","heart","orbit","rings","cast","ink","rise"]
 static func count(_ family:String)->Int {family=="rise" ? 6:4}
 private var bags=[String:[Int]](),previous=[String:Int]()
 private var lastBlast:Int?
 func pick(_ family:String)->String {
  var bag=bags[family] ?? []
  if bag.isEmpty {
   bag=Array(0..<Self.count(family)).shuffled()

  }
  // Different families share the recorded transients. Vary the base take too.
  let choice=bag.lastIndex { $0 != previous[family] && (family=="rise" || $0 != lastBlast) } ?? bag.count-1
  let i=bag.remove(at:choice)
  if family != "rise" {lastBlast=i}
  bags[family]=bag;previous[family]=i
  return family+String(i)
 }
 static func level(_ family:String)->Float {
  switch family {
  case "cluster":return 0.44
  case "rings","gold":return 0.42
  case "peony":return 0.52
  default:return 0.41
  }
 }
}
