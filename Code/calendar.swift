import EventKit

final class calendar{
  let store = EKEventStore()
  let configRef: config
  private(set) var eventPeriods: [eventPeriod] = []
  var futurePeriods: [eventPeriod]{
    let now = Date()
    return eventPeriods.filter { $0.end >= now }
  }
  private(set) var eventAllDays: [eventAllDay] = []
  
  private var calendarIDList: [String]{
    configRef.calendarIDs
  }
  private var calendarIDListAll: [String]{
    var out: [String] = []
    for current in store.calendars(for: .event){
      out.append(current.calendarIdentifier)
    }
    return out
  }
  
  var authorized: Bool{
    return EKEventStore.authorizationStatus(for: EKEntityType.event) == .fullAccess
  }
  
  init(config: config){
    configRef = config
    config.addRefresh { [weak self] in
      self?.refresh()
    }
    requestAccess()
    refresh()
  }
  
  func requestAccess(){
    store.requestFullAccessToEvents(completion: errorHandle)
  }
  
  func getIDs()-> [String]{
    return calendarIDList
  }
  
  func replaceIDs(newIDList: [String] = []){
    configRef.writeIDs(newIDList)
  }
  
  func useID(_ ID: String){
    guard calendarIDListAll.contains(ID) else {
      print("No calendar with ID \(ID)"); return
    }
    var ids = configRef.calendarIDs
    guard !ids.contains(ID) else {
      print("Calendar with ID \(ID) already selected"); return
    }
    ids.append(ID)
    configRef.writeIDs(ids)
  }
  
  func removeID(_ ID: String){
    guard calendarIDListAll.contains(ID) else {
      print("No calendar with ID \(ID)"); return
    }
    var ids = configRef.calendarIDs
    guard ids.contains(ID) else {
      print("Calendar with ID \(ID) not selected"); return
    }
    ids.removeAll { $0 == ID }
    configRef.writeIDs(ids)
  }
  
  func refresh(){
    //so we have auth
    guard authorized else {
      eventPeriods = []
      eventAllDays = []
      return
    }
    
    //find our date
    let now: Date = Date()
    
    //our search list(after confirming it exists in device calendar)
    var searchScope: [EKCalendar] = []
    searchScope = verifiedCalendars(allCalendars: store.calendars(for: EKEntityType.event), searchCalendars: calendarIDList)
    
    let raw = assembleEvents(now, searchScope, store)
    
    //time to move stuff in
    writeEvents(periodList : &eventPeriods, allDayList: &eventAllDays, eventList: raw, configRef: configRef)
  }
  
  func nextEvent() -> eventPeriod?{
    let now = Date()
    for current in eventPeriods {
      if now < current.end{
        return current
      }
    }
    return nil
  }
  
  func prevEvent() -> eventPeriod?{
    let now = Date()
    for current in eventPeriods.reversed() {
      if now > current.start{
        return current
      }
    }
    return nil
  }
  
  func signatureEvents() -> String{
    var signature: String = ""
    
    for allDay in eventAllDays{
      signature += "A|\(allDay.displayName)|\(allDay.date.timeIntervalSince1970);"
    }
    for period in eventPeriods{
      signature += "PS|\(period.displayName)|\(period.start.timeIntervalSince1970);"
      signature += "PE|\(period.displayName)|\(period.end.timeIntervalSince1970)"
    }
    
    let next = nextEvent()
    signature += "N|\(next?.ID ?? "_")|\(next?.start.timeIntervalSince1970 ?? 0);"
    
    let prev = prevEvent()
    signature += "P|\(prev?.ID ?? "_")|\(prev?.start.timeIntervalSince1970 ?? 0)"
    
    return signature
  }
  
  func signatureCalendars() -> String{
    var signature: String = ""
    
    for appCalendar in calendarIDList{
      signature += "AC|\(appCalendar);"
    }
    for systemCalendar in store.calendars(for: .event){
      signature += "SC|\(systemCalendar.calendarIdentifier);"
    }
    
    return signature
  }
}