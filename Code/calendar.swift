import EventKit

final class calendar{
  let store = EKEventStore()
  private(set) var eventPeriods: [eventPeriod] = []
  var futurePeriods: [eventPeriod]{
    let now = Date()
    return eventPeriods.filter { $0.end >= now }
  }
  private(set) var eventAllDays: [eventAllDay] = []
  private var calendarIDList: [String] = []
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
  
  init(calendarIDList: [String] = []){
    self.calendarIDList = calendarIDList
    store.requestFullAccessToEvents(completion: errorHandle)
    refresh()
  }
  
  func replaceIDs(newIDList: [String] = []){
    calendarIDList = newIDList
    refresh()
  }
  
  func getIDs()-> [String]{
    return calendarIDList
  }
  
  func useID(_ ID: String){
    if(calendarIDListAll.contains(ID)){
      if(!calendarIDList.contains(ID)){
        calendarIDList.append(ID)
        refresh()
      }
      else{
        print("Calendar with ID \(ID) already selected")
      }
    }
    else{
      print("No calendar with ID \(ID)")
    }
  }
  
  func removeID(_ ID: String){
    if(calendarIDListAll.contains(ID)){
      if(calendarIDList.contains(ID)){
        calendarIDList.removeAll(where: {element in 
          element == ID
        })
        refresh()
      }
      else{
        print("Calendar with ID \(ID) not selected")
      }
    }
    else{
      print("No calendar with ID \(ID)")
    }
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
    writeEvents(periodList : &eventPeriods, allDayList: &eventAllDays, eventList: raw)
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
  
  func signature() -> String{
    var signature: String = ""
    
    for allDay in eventAllDays{
      signature += "A|\(allDay.name)|\(allDay.date.timeIntervalSince1970);"
    }
    for period in eventPeriods{
      signature += "PS|\(period.name)|\(period.start.timeIntervalSince1970);"
      signature += "PE|\(period.name)|\(period.end.timeIntervalSince1970)"
    }
    
    let next = nextEvent()
    signature += "N|\(next?.ID ?? "_")|\(next?.start.timeIntervalSince1970 ?? 0);"
    
    let prev = prevEvent()
    signature += "P|\(prev?.ID ?? "_")|\(prev?.start.timeIntervalSince1970 ?? 0)"
    
    return signature
  }
}