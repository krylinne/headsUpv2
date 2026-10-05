import AppKit

final class menu{
  let main: mainMenu
  let calendarSelect: calendarSelectMenu
  let hints: hintsMenu
  init(source: calendar, settings appSettings: settings, config: config){
    calendarSelect = calendarSelectMenu(source, appSettings)
    hints = hintsMenu(config: config)
    main = mainMenu(source, calendarSelect.frameWork, hints.frameWork, appSettings)
    config.addRefresh { [weak self] in
      self?.refresh()
    }
  }
  func refresh(){
    main.refresh()
    calendarSelect.refresh()
    hints.refresh()
  }
}

final class mainMenu{
  private var lastSignature: String? = nil
  
  let frameWork = NSMenu()
  let calendarRef: calendar
  let settingsRef: settings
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
  let headerHints = NSMenuItem(
      title: "Hints",
      action: nil,
      keyEquivalent: ""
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
  init(_ source: calendar, _ calendarSelectAttachMenu: NSMenu, _ hintsAttachMenu: NSMenu, _ attachSettings: settings){
    //set the source
    calendarRef = source
    
    //set the ref for Settings
    settingsRef=attachSettings
    
    //attach the submenu
    headerCalendars.submenu = calendarSelectAttachMenu
    headerHints.submenu = hintsAttachMenu
    
    //open settings of long pressed
    headerCalendars.action = #selector(openSettings(_:))
    headerCalendars.target = self
    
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
    let signature = calendarRef.signatureEvents()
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
      var entryText:String = currentAllDay.displayName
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
      var entryText:String = currentPeriod.displayName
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
    
    frameWork.addItem(headerHints)
       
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
  
  @objc private func openSettings(_ sender: NSMenuItem){
    settingsRef.show()
  }
}

final class calendarSelectMenu{  //feature flag "no calendars selected / fiting criteria found"
  let frameWork = NSMenu()
  private let calendarRef: calendar
  let settingsRef: settings
  private var lastSignature: String? = nil
  
  private let settingsHeader = NSMenuItem(
    title: "Settings",
    action: #selector(openSettings(_:)),
    keyEquivalent: "s"
  )
  
  init(_ source: calendar, _ attachSettings: settings){
    calendarRef = source
    settingsRef = attachSettings
    settingsHeader.target = self
    settingsHeader.image = NSImage(systemSymbolName: "gear", accessibilityDescription: nil)
    refresh()
  }
  
  func refresh(){
    let signature = calendarRef.signatureCalendars()
    guard signature != lastSignature else{
      return
    }
    lastSignature = signature
    
    frameWork.removeAllItems()
    
    var assign: Int = 0
    let selectedIDs = calendarRef.getIDs()
    for currentAccount in calendarRef.store.sources.sorted(by: compareAccountTitleAscending){
      if(currentAccount.calendars(for: .event).isEmpty){
        continue
      }
      
      let headerAccount: NSMenuItem = {
        let item = NSMenuItem()
        item.view = MenuHeaderView(title: currentAccount.title)
        return item
      }()
      
      frameWork.addItem(headerAccount)
      
      for currentCalendar in currentAccount.calendars(for: .event).sorted(by: compareCalendarTitleAscending){
        var key: String = ""
        if assign < 10 {
          key = "\(assign)"
          assign = assign + 1
        }
        let item = NSMenuItem(
          title: currentCalendar.title,
          action: #selector(toggle(_:)),
          keyEquivalent: key
        )
        item.target = self
        
        if(selectedIDs.contains(currentCalendar.calendarIdentifier)){
          item.state = .on
        }
        
        item.representedObject = currentCalendar.calendarIdentifier
        frameWork.addItem(item)
      }
      frameWork.addItem(NSMenuItem.separator())
    }
    frameWork.addItem(settingsHeader)
  }
  
  @objc private func toggle(_ sender: NSMenuItem){
    guard let id = sender.representedObject as? String else { return }
    
    if(calendarRef.getIDs().contains(id)){
      calendarRef.removeID(id)
    }
    else{
      calendarRef.useID(id)
    }
    // config.writeIDs → config.refresh → menu.refresh → this submenu rebuilds.
    // mainMenu also refreshes because the event set changed.
  }
  
  @objc private func openSettings(_ sender: NSMenuItem){
    settingsRef.show()
  }
}

final class hintsMenu{
  let frameWork = NSMenu()
  var lastSignature: String? = nil
  var hintsList: [String] {
    configRef.hintsList
  }
  let configRef: config
  init(config: config){
    configRef = config
    refresh()
  }
  
  func refresh(){
    let signature: String = getSignature()
    guard signature != lastSignature else{
      return
    }
    lastSignature = signature
    
    frameWork.removeAllItems()
    for current in hintsList{
      let item = NSMenuItem()
      item.view = HintView(text: current)
      frameWork.addItem(item)
    }
  }
  
  private func getSignature() -> String{
    var signature: String = ""
    for current in hintsList{
      signature += current
    }
    return signature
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

final class HintView: NSView{
  private let label = NSTextField(wrappingLabelWithString: "")
  
  static let maxWidth: CGFloat = 220
  static let padding: CGFloat = 12
  
  init(text: String){
    super.init(frame: .zero)
    
    label.stringValue = text
    label.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
    label.textColor = .secondaryLabelColor
    label.isEditable = false
    label.isSelectable = false
    label.isBezeled = false
    label.drawsBackground = false
    label.usesSingleLineMode = false
    label.lineBreakMode = .byWordWrapping
    label.maximumNumberOfLines = 0
    
    // this is the line that makes intrinsicContentSize return wrapped height
    label.preferredMaxLayoutWidth = HintView.maxWidth
    
    let labelSize = label.intrinsicContentSize
    
    label.frame = NSRect(
      x: HintView.padding,
      y: 4,
      width: HintView.maxWidth,
      height: labelSize.height
    )
    addSubview(label)
    
    self.frame = NSRect(
      x: 0,
      y: 0,
      width: HintView.maxWidth + HintView.padding * 2,
      height: labelSize.height + 8
    )
  }
  
  required init?(coder: NSCoder){ fatalError("not used") }
}