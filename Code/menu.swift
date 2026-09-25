import AppKit

final class menu{
  let frameWork: NSMenu
  private var lastSig: String = ""
  
  func rebuild(source: calendarDB){
    let now = Date()
    let cal = Calendar.current
    
    //signature — skip rebuild if nothing changed
    var sig = ""
    for d in source.eventAllDays{ sig += "A|\(d.name)|\(d.date.timeIntervalSince1970);" }
    for p in source.eventPeriods{ sig += "P|\(p.name)|\(p.start.timeIntervalSince1970);" }
    if(sig == lastSig){ return }
    lastSig = sig
    
    //wipe and rebuild
    frameWork.removeAllItems()
    
    let formatter = DateFormatter()
    formatter.dateFormat = "HH:mm"
    
    //all-day events for today
    for d in source.eventAllDays{
      if(!cal.isDate(d.date, inSameDayAs: now)){ continue }
      let item = NSMenuItem(title: "• \(d.name)", action: nil, keyEquivalent: "")
      item.isEnabled = false
      frameWork.addItem(item)
    }
    
    //timed events still upcoming or in progress
    for p in source.eventPeriods{
      if(p.end < now){ continue }
      let item = NSMenuItem(
        title: "\(formatter.string(from: p.start))  \(p.name)",
        action: nil,
        keyEquivalent: ""
      )
      item.isEnabled = false
      frameWork.addItem(item)
    }
    
    //quit
    frameWork.addItem(.separator())
    frameWork.addItem(NSMenuItem(
      title: "Quit",
      action: #selector(NSApplication.terminate(_:)),
      keyEquivalent: "q"
    ))
  }
  
  init(){
    frameWork = NSMenu()
    frameWork.addItem(NSMenuItem(
      title: "Quit",
      action: #selector(NSApplication.terminate(_:)),
      keyEquivalent: "q"
    ))
  }
}