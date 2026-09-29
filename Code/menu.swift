import AppKit

final class menu{
  let main: mainMenu
  let sub: subMenu
  init(source: calendar){
    sub = subMenu(source)
    main = mainMenu(source, sub.frameWork)
    sub.onToggle = { [weak main] in main?.refresh() }
  }
  func refresh(){
    main.refresh()
    sub.refresh()
  }
}

final class mainMenu{
  private var lastSignature: String? = nil
  
  let frameWork = NSMenu()
  let calendarRef: calendar
  let headerAllDay: NSMenuItem = {
    let item = NSMenuItem()
    item.view = MenuHeaderView(title: "All day events")
    return item
  }()

  let headerPeriod: NSMenuItem = {
    let item = NSMenuItem()
    item.view = MenuHeaderView(title: "Upcoming events")
    return item
  }()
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
  let headerAllDaySeparator = NSMenuItem.separator()
  let headerPeriodSeparator = NSMenuItem.separator()
  let headerActionSeparator = NSMenuItem.separator()
  
  //initialization
  init(_ source: calendar, _ attach: NSMenu){
    //set the source
    calendarRef = source
    
    //attach the submenu
    headerCalendars.submenu = attach
    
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
    let signature = calendarRef.signature()
    if(signature == lastSignature){ return }
    lastSignature = signature
    
    //clear
    frameWork.removeAllItems()
    
    //now add the components
    frameWork.addItem(headerCalendars)
    
    frameWork.addItem(headerAllDaySeparator)
    frameWork.addItem(headerAllDay)
    var any: Bool = false
    for currentAllDay in calendarRef.eventAllDays{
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
      item.representedObject = iCalURLGenerate(currentAllDay.date, true, currentAllDay.ID)
      frameWork.addItem(item)
      any = true
    }
    
    if !any {
      let item = NSMenuItem(
        title: "No all-day events today",
        action: nil,
        keyEquivalent: ""
      )
      item.isEnabled = false
      frameWork.addItem(item)
    } 
    
    frameWork.addItem(headerPeriodSeparator)
    frameWork.addItem(headerPeriod)
    any = false
    for currentPeriod in calendarRef.eventPeriods{
      var entryText:String = "\(currentPeriod.name)"
      let currentStatus = periodStatus(currentPeriod)
      if(currentStatus == "current"){
        entryText += " - ends at \(currentPeriod.endTime)"
      }
      else if(currentStatus == "before"){
        entryText += " - ended"
      }
      else if(currentStatus == "after"){
        entryText += " - starts at \(currentPeriod.startTime)"
      }
      if let location = currentPeriod.location {
        entryText += " - \(location)"
      }
      let item = NSMenuItem(
        title: entryText,
        action: #selector(openEvent(_:)),
        keyEquivalent: ""
      )
      item.image = renderDotIcon(eventDotColor(currentPeriod, Date()))
      item.target = self
      item.representedObject = iCalURLGenerate(currentPeriod.start, false, currentPeriod.ID)
      frameWork.addItem(item)
      any = true
    }
    
    if !any {
      let item = NSMenuItem(
        title: "No upcoming period events now",
        action: nil,
        keyEquivalent: ""
      )
      item.isEnabled = false
      frameWork.addItem(item)
    } 
    
    frameWork.addItem(headerActionSeparator)
       
    frameWork.addItem(headerOpenCalendar)
    
    frameWork.addItem(headerQuit)
  }
  
  @objc private func openCalendarApp(_ sender: NSMenuItem){
    NSWorkspace.shared.open(URL(string: "ical://")!)
  }
  
  @objc private func openEvent(_ sender: NSMenuItem){
    guard let urlString = sender.representedObject as? String,
          !urlString.isEmpty,
          let url = URL(string: urlString) else {
      NSWorkspace.shared.open(URL(string: "ical://")!)
      return
    }
    NSWorkspace.shared.open(url)
  }
}

final class subMenu{  //feature flag "no calendars selected / fiting criteria found"
  let frameWork = NSMenu()
  private let calendarRef: calendar
  var onToggle: (() -> Void)?
  
  init(_ source: calendar){
    calendarRef = source
    refresh()
  }
  
  func refresh(){
    frameWork.removeAllItems()
    
    var assign: Int = 0
    let selectedIDs = calendarRef.getIDs()
    
    for current in calendarRef.store.calendars(for: .event){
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
    
    if(calendarRef.getIDs().contains(id)){
      calendarRef.removeID(id)
    }
    else{
      calendarRef.useID(id)
    }
    
    refresh()
    onToggle?()
  }
}


final class MenuHeaderView: NSView{
  private let label = NSTextField(labelWithString: "")
  
  init(title: String){
    super.init(frame: .zero)
    
    label.stringValue = title
    label.font = .boldSystemFont(ofSize: NSFont.systemFontSize)
    label.textColor = .labelColor
    label.sizeToFit()
    
    let padding: CGFloat = 8
    let height: CGFloat = 28
    let width = label.frame.width + padding * 2
    
    label.frame = NSRect(x: padding, y: (height - label.frame.height) / 2,
                         width: label.frame.width, height: label.frame.height)
    addSubview(label)
    
    self.frame = NSRect(x: 0, y: 0, width: width, height: height)
  }
  
  required init?(coder: NSCoder){ fatalError("not used") }
}