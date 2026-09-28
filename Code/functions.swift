import Foundation
import EventKit

func errorHandle(_ clear: Bool, _ error: Error?){
  if error != nil{
    print("calendar access error: \(error!)")
  }
}

func compareDate(_ a:EKEvent, _ b: EKEvent) -> Bool {
  return a.startDate < b.startDate
}

func formatDuration(_ seconds: Double) -> String{
  let total = Int(seconds)
  let days = total / 86400
  let hours = (total % 86400) / 3600
  let minutes = (total % 3600) / 60
  let seconds = total % 60
  
  if(days > 0){ return "\(days)d \(hours)h \(minutes)m" }
  if(hours > 0){ return "\(hours)h \(minutes)m" }
  if(minutes > 0){ return "\(minutes)m \(seconds)s" }
  return "\(seconds)s"
}

func oneDayFilter(_ now: Date, _ searchScope: [EKCalendar], _ store: EKEventStore) -> NSPredicate{
  let cal = Calendar.current
  let startOfDay = cal.startOfDay(for: now)
  let startOfNextDay = cal.date(byAdding: .day, value: 1, to: startOfDay) ?? startOfDay
  return store.predicateForEvents(
    withStart: startOfDay,
    end: startOfNextDay,
    calendars: searchScope
  )
}

func verifiedCalendars(allCalendars store: [EKCalendar] , searchCalendars selected: [String]) -> [EKCalendar]{
  var searchScope: [EKCalendar] = []
  for currentSearch in selected{
    for currentCalendar in store{
     if currentCalendar.calendarIdentifier == currentSearch{
        searchScope.append(currentCalendar)
      }
    }
  }
  return searchScope
}

func writeEvents(periodList writePeriods: inout [eventPeriod], allDayList writeAllDays: inout [eventAllDay], eventList raw: [EKEvent]){
  
  writePeriods.removeAll()
  writeAllDays.removeAll()
  
  let sorted = raw.sorted(by: compareDate)
  for currentItem in sorted{
    if(currentItem.isAllDay){
      writeAllDays.append(eventAllDay(
        ID: currentItem.eventIdentifier ?? "",
        name: currentItem.title ?? "(untitled)",
        location: currentItem.location,
        date: currentItem.startDate
      ))
    }
    else{
      writePeriods.append(eventPeriod(
        ID: currentItem.eventIdentifier ?? "",
        name: currentItem.title ?? "(untitled)",
        location: currentItem.location,
        start: currentItem.startDate,
        end: currentItem.endDate
        ))
    }
  }
}

func getToday(_ now: Date, _ searchScope: [EKCalendar], _ store: EKEventStore) -> [EKEvent]{
  return store.events(matching: oneDayFilter(now, searchScope, store))
}

func lastEndBefore(_ now: Date, _ searchScope: [EKCalendar], _ store: EKEventStore) -> EKEvent?{
  let cal = Calendar.current
  let startOfDay = cal.startOfDay(for: now)
  guard let weekBack = cal.date(byAdding: .day, value: -7, to: startOfDay) else { return nil }
  
  let filter = store.predicateForEvents(
    withStart: weekBack,
    end: startOfDay,
    calendars: searchScope
  )
  let events = store.events(matching: filter)
  
  var latest: EKEvent? = nil
  for e in events{
    if e.endDate <= startOfDay{
      if latest == nil || e.endDate > latest!.endDate{
        latest = e
      }
    }
  }
  return latest
}

func firstStartAfter(_ now: Date, _ searchScope: [EKCalendar], _ store: EKEventStore) -> EKEvent?{
  let cal = Calendar.current
  let startOfDay = cal.startOfDay(for: now)
  guard let endOfDay = cal.date(byAdding: .day, value: 1, to: startOfDay),
        let weekForward = cal.date(byAdding: .day, value: 7, to: endOfDay) else { return nil }
  
  let filter = store.predicateForEvents(
    withStart: endOfDay,
    end: weekForward,
    calendars: searchScope
  )
  let events = store.events(matching: filter).sorted(by: compareDate)
  
  for e in events{
    if e.startDate >= endOfDay{
      return e
    }
  }
  return nil
}

func assembleEvents(_ now: Date, _ searchScope: [EKCalendar], _ store: EKEventStore) -> [EKEvent]{
  var returnList: [EKEvent] = getToday(now, searchScope, store)
  if let before = lastEndBefore(now, searchScope, store){
    returnList.append(before)
  }
  if let after = firstStartAfter(now, searchScope, store){
    returnList.append(after)
  }
  return returnList
}