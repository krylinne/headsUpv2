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
    //bail if no auth
    guard authorized else {
      eventPeriods = []
      eventAllDays = []
      return
    }
    
    //find our date
    let now: Date = Date()
    let weekLater: Date = Calendar.current.date(byAdding: .day, value : 7, to: now) ?? now
    guard now != weekLater else {
      print("date failure --no events updated")
      return
    }
    
    //our search list(after confirming it exists in device calendar)
    var searchScope: [EKCalendar] = []
    
    let allCalendars = store.calendars(for: EKEntityType.event)
    for currentSearch in calendarIDList{
      for currentCalendar in allCalendars{
        if currentCalendar.calendarIdentifier == currentSearch{
          searchScope.append(currentCalendar)
        }
      }
    }
    
    if(searchScope.count == 0){
      print("No calendar found for IDs")
      return
    }
    
    //now we construct the filter to get events
    let filter = store.predicateForEvents(
      withStart: now,
      end: weekLater,
      calendars: searchScope
    )
    
    //we get the events, then sort it
    let raw = store.events(matching: filter)
    let sorted = raw.sorted(by: compareDate)
    
    //now we prepare two temp lists for periods and alldays
    var tempPeriods: [eventPeriod] = []
    var tempAllDays: [eventAllDay] = []
    for currentItem in sorted{
      if(currentItem.isAllDay){
        tempAllDays.append(eventAllDay(
          ID: currentItem.eventIdentifier ?? "",
          name: currentItem.title ?? "(untitled)",
          location: currentItem.location,
          date: currentItem.startDate
        ))
      }
      else{
        tempPeriods.append(eventPeriod(
          ID: currentItem.eventIdentifier ?? "",
          name: currentItem.title ?? "(untitled)",
          location: currentItem.location,
          start: currentItem.startDate,
          end: currentItem.endDate
        ))
      }
    }
    
    //now we copy eveyrthing in 
    eventPeriods = tempPeriods
    eventAllDays = tempAllDays
  }
}