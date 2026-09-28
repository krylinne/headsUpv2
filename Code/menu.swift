import AppKit

final class menu{
  let main: mainMenu
  let sub: subMenu
  init(source: calendarDB){
    sub = subMenu(source)
    main = mainMenu(source, sub.frameWork)
    sub.onToggle = { [weak main] in main?.refresh() }
  }
}

final class mainMenu{
  private var lastSig: String = ""
  
  let frameWork = NSMenu()
  let source: calendarDB
  let headerAllDay = NSMenuItem(
      title: "---- All day events",
      action: #selector(openEvent(_:)),
      keyEquivalent: ""
    )
  let headerPeriod = NSMenuItem(
      title: "---- Upcoming events",
      action: #selector(openEvent(_:)),
      keyEquivalent: ""
    )
  let headerCalendars = NSMenuItem(
      title: "Calendars",
      action: nil,
      keyEquivalent: ""
    )
  let headerOpenCalendar = NSMenuItem(
      title: "Open Calendar",
      action: #selector(openCalendarApp(_:)),
      keyEquivalent: "o"
    )
  let headerQuit = NSMenuItem(
      title: "Quit",
      action: #selector(NSApplication.terminate(_:)),
      keyEquivalent: "q"
    )
  
  //initialization
  init(_ source: calendarDB, _ sub: NSMenu){
    //set the source
    self.source = source
    
    //attach the submenu
    headerCalendars.submenu = sub
    
    //add the icos
    headerCalendars.image = NSImage(systemSymbolName: "list.bullet", accessibilityDescription: nil)
    headerOpenCalendar.image = NSImage(systemSymbolName: "calendar", accessibilityDescription: nil)
    
    //make .target self for the click actions
    headerAllDay.target = self
    headerPeriod.target = self
    headerOpenCalendar.target = self
    
    //populate the menu
    refresh()
  }
  
  func refresh(){
    //check if its changed
    var sig = ""
    for d in source.eventAllDays{ sig += "A|\(d.name)|\(d.date.timeIntervalSince1970);" }
    for p in source.eventPeriods{ sig += "P|\(p.name)|\(p.start.timeIntervalSince1970);" }
    if(sig == lastSig){ return }
    lastSig = sig
    
    //clear
    frameWork.removeAllItems()
    
    //now add the components
    frameWork.addItem(headerCalendars)
    
    frameWork.addItem(headerAllDay)
    for currentAllDay in source.eventAllDays{
      var entryText:String = currentAllDay.name
      if let location = currentAllDay.location {
        entryText += " - \(location)"
      }
      let item = NSMenuItem(
        title: entryText,
        action: #selector(openEvent(_:)),
        keyEquivalent: ""
      )
      item.target = self
      item.representedObject = currentAllDay.ID
      frameWork.addItem(item)
    }
    
    frameWork.addItem(headerPeriod)
    for currentPeriod in source.eventPeriods{
      var entryText:String = "\(currentPeriod.name) - \(currentPeriod.startTime) to \(currentPeriod.endTime)"
      if let location = currentPeriod.location {
        entryText += " - \(location)"
      }
      let item = NSMenuItem(
        title: entryText,
        action: #selector(openEvent(_:)),
        keyEquivalent: ""
      )
      item.target = self
      item.representedObject = currentPeriod.ID
      frameWork.addItem(item)
    }
    
    frameWork.addItem(headerOpenCalendar)
    
    frameWork.addItem(headerQuit)
  }
  
  @objc private func openCalendarApp(_ sender: NSMenuItem){
    NSWorkspace.shared.open(URL(string: "ical://")!)
  }
  
  @objc private func openEvent(_ sender: NSMenuItem){
    guard let id = sender.representedObject as? String, !id.isEmpty else {
      // fallback: just open Calendar
      NSWorkspace.shared.open(URL(string: "ical://")!)
      return
    }
    
    let urlString = "ical://ekevent/\(id)?method=show&options=more"
    if let url = URL(string: urlString){
      NSWorkspace.shared.open(url)
    }
  }
}

final class subMenu{  //feature flag "no calendars selected / fiting criteria found"
  let frameWork = NSMenu()
  private let source: calendarDB
  var onToggle: (() -> Void)?
  
  init(_ source: calendarDB){
    self.source = source
    refresh()
  }
  
  func refresh(){
    frameWork.removeAllItems()
    
    var assign: Int = 0
    let selectedIDs = source.getIDs()
    
    for current in source.store.calendars(for: .event){
      var key: String = ""
      if assign < 10 {
        key = "\(assign)"
        assign = assign + 1
      }
      let item = NSMenuItem(
        title: current.title,
        action: #selector(toggle(_:)),
        keyEquivalent: key
      )
      item.target = self                          // ← new
      
      if(selectedIDs.contains(current.calendarIdentifier)){
        item.state = .on
      }
      
      item.representedObject = current.calendarIdentifier
      frameWork.addItem(item)
    }
  }
  
  @objc private func toggle(_ sender: NSMenuItem){    // ← new
    guard let id = sender.representedObject as? String else { return }
    
    if(source.getIDs().contains(id)){
      source.removeID(id)
    }
    else{
      source.useID(id)
    }
    
    refresh()
    onToggle?()
  }
}