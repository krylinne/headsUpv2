import EventKit

final class calendarDB{
  //real vals
  let store = EKEventStore()
  private(set) var eventPeriods: [eventPeriod] = []
  private(set) var eventAllDays: [eventAllDay] = []
  var calendarName: String? = nil
  
  //compute vals
  var authorized: Bool{
    return EKEventStore.authorizationStatus(for: EKEntityType.event) == .fullAccess
  }
  
  init(calendarName: String? = nil){
    self.calendarName = calendarName
    //fire the auth request
    store.requestFullAccessToEvents(completion: errorHandle)
    refresh()
  }
  
  func refresh(){
    //bail if no auth
    guard authorized else {
      eventPeriods = []
      eventAllDays = []
      return
    }
    
    //get the current date and date in 7 days
    let now: Date = Date()
    let weekLater: Date = Calendar.current.date(byAdding: .day, value : 7, to: now) ?? now
    guard now != weekLater else {
      print("date failure --no events updated")
      return
    }
    
    // find the calendar(s) to search in the store
    var searchScope: [EKCalendar] = []
    for currentCalendar in store.calendars(for: EKEntityType.event){
      if currentCalendar.title == calendarName{
        searchScope.append(currentCalendar)
      }
    }
    if(searchScope.count > 1){
      print("Warning, you've got \(searchScope.count) calendars, ya sure about this?")
    }
    else if(searchScope.count == 0){
      print("No calendar found")
      return
    }
    
    //our search filter
    let filter = store.predicateForEvents(
      withStart: now, 
      end: weekLater, 
      calendars: searchScope
    )
    
    //now we get a list of events, and sort it
    let raw = store.events(matching: filter)
    let sorted = raw.sorted(by: compareDate)
    
    //store it for move into their respective vars
    var tempPeriods: [eventPeriod] = []
    var tempAllDays: [eventAllDay] = []
    for currentItem in sorted{
      if(currentItem.isAllDay){
        tempAllDays.append(eventAllDay(
          name: currentItem.title ?? "(untitled)", 
          date: currentItem.startDate)
        )
      }
      else{
        tempPeriods.append(
          eventPeriod(name: currentItem.title ?? "(untitled)", 
          start: currentItem.startDate, 
          end: currentItem.endDate)
        )
      }
    }
    
    //move in the refreshed items
    eventPeriods=tempPeriods
    eventAllDays=tempAllDays
  }
}