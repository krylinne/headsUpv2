import EventKit

final class calendarDB{
  let store = EKEventStore()
  private(set) var eventPeriods: [eventPeriod] = []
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
}