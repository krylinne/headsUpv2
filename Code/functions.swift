import Foundation
import EventKit
import AppKit

func errorHandle(_ clear: Bool, _ error: Error?){
  if error != nil{
    print("access error: \(error!)")
  }
  if !clear{
    print("access denied, but no error sent")
  }
}

func compareStartDateAscending(_ a:EKEvent, _ b: EKEvent) -> Bool {
  return a.startDate < b.startDate
}

func compareEndDateDescending(_ a:EKEvent, _ b: EKEvent) -> Bool {
  return a.endDate > b.endDate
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

func computeText(_ period : eventPeriod?, _ configRef: config) -> String{
  
  let now = Date()
  
  var finalText: String = "▼"
  
  guard let periodSafe = period else{
    if configRef.nextClassNameVisible{
      finalText += " nothing for now"
    }
    return finalText
  }

  if configRef.nextClassNameVisible{
    finalText += " \(periodSafe.displayName)"
  }
  
  if(configRef.countDownVisible){
    if now <= periodSafe.start {
      let remaining = periodSafe.start.timeIntervalSince(now)
      if Int(remaining) == 0 {
        finalText+=" starting now"
      }
      else if Int(remaining) <= 30 {
        finalText+=" starting in \(formatDuration(remaining))"
      }
      else{
        finalText+=" starts in \(formatDuration(remaining))"
      }
    }
    else if now <= periodSafe.end {
      let remaining = periodSafe.end.timeIntervalSince(now)
      if Int(remaining) == 0 {
        finalText+=" ending now"
      }
      else if Int(remaining) <= 30 {
        finalText+=" ending in \(formatDuration(remaining))"
      }
      else{
        finalText+=" ends in \(formatDuration(remaining))"
      }
    }
  }
  return finalText
}

func computeFlash(_ period : eventPeriod?, _ flashWindow: Int) -> flashState?{
  guard let periodSafe = period else{
    return nil
  }
  
  let now = Date()
  
  if now <= periodSafe.start {
    let remaining = Int(periodSafe.start.timeIntervalSince(now))
    if remaining <= flashWindow && remaining != 0{
      return flashState(color: .systemRed, time:remaining)
    }
  }
  else if now <= periodSafe.end {
    let remaining = Int(periodSafe.end.timeIntervalSince(now))
    if remaining <= flashWindow && remaining != 0{
      return flashState(color: .systemGreen, time:remaining)
    }
  }
  
  return nil
}

func progressCalculate(_ elapsed: Double, _ total: Double) -> Double{
  let cap: Double = 4 * 3600
  
  let effectiveTotal: Double
  let effectiveElapsed: Double
  
  if total > cap {
    let offset = total - cap
    if elapsed <= offset {
      return 0
    }
    effectiveElapsed = elapsed - offset
    effectiveTotal = cap
  }
  else {
    effectiveElapsed = elapsed
    effectiveTotal = total
  }
  
  guard effectiveTotal > 0 else { return 0 }
  return effectiveElapsed / effectiveTotal
}

func progressStateEvaluate(_ value: Double, _ gap: Bool) -> progressState{
  if(gap){
    if(value <= 0.5){
      return progressState(progress: value, color: .systemGreen)
    }
    else if(value <= 0.75){
      return progressState(progress: value, color: .systemYellow)
    }
    else if(value <= 0.9){
      return progressState(progress: value, color: .systemOrange)
    }
    else{
      return progressState(progress: value, color: .systemRed)
    }
  }
  else{
    if(value <= 0.75){
      return progressState(progress: value, color: .labelColor)
    }
    else if(value <= 0.9){
      return progressState(progress: value, color: .systemBlue)
    }
    else{
      return progressState(progress: value, color: .systemGreen)
    }
  }
}

func progressStateCompute(_ prevPeriod : eventPeriod?, _ nextPeriod : eventPeriod?) -> progressState{
  let defaultState = progressState(progress: 0, color: .labelColor)
  
  guard var prev = prevPeriod, var next = nextPeriod else {
    return defaultState
  }
  
  //swap so the earlier-starting event is always `prev`
  if prev.start > next.start {
    swap(&prev, &next)
  }
  
  let now = Date()
  
  //same running event — fill across its duration
  if prev.start == next.start && prev.end == next.end {
    let total = next.end.timeIntervalSince(next.start)
    guard total > 0 else { return defaultState }
    let elapsed = now.timeIntervalSince(next.start)
    let value = progressCalculate(elapsed, total)
    return progressStateEvaluate(value, false)
  }
  
  //gap between two distinct events — fill from prev.end to next.start
  if prev.end <= next.start {
    let total = next.start.timeIntervalSince(prev.end)
    guard total > 0 else { return defaultState }
    let elapsed = now.timeIntervalSince(prev.end)
    let value = progressCalculate(elapsed, total)
    return progressStateEvaluate(value, true)
  }
  
  //overlapping distinct events — prev is the one being shown, fill its duration
  let total = prev.end.timeIntervalSince(prev.start)
  guard total > 0 else { return defaultState }
  let elapsed = now.timeIntervalSince(prev.start)
  let value = progressCalculate(elapsed, total)
  return progressStateEvaluate(value, false)
}

func daysFilter(_ from: Date, _ searchScope: [EKCalendar], _ store: EKEventStore, _ days: Int = 1) -> NSPredicate{
  let cal = Calendar.current
  let startOfDay = cal.startOfDay(for: from)
  let startOfNextDay = cal.date(byAdding: .day, value: days, to: startOfDay) ?? startOfDay
  return store.predicateForEvents(
    withStart: startOfDay,
    end: startOfNextDay,
    calendars: searchScope
  )
}

func getDays(_ from: Date, _ searchScope: [EKCalendar], _ store: EKEventStore, _ days: Int = 1) -> [EKEvent]{
  guard !searchScope.isEmpty else{
    return []
  }
  return store.events(matching: daysFilter(from, searchScope, store , days))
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

func writeEvents(periodList writePeriods: inout [eventPeriod], allDayList writeAllDays: inout [eventAllDay], eventList raw: [EKEvent], configRef: config){
  
  writePeriods.removeAll()
  writeAllDays.removeAll()
  
  let sorted = raw.sorted(by: compareStartDateAscending)
  for currentItem in sorted{
    let rawName = currentItem.title ?? "(untitled)"
    let displayName = configRef.eventAliasDict[rawName] ?? rawName
    
    if(currentItem.isAllDay){
      writeAllDays.append(eventAllDay(
        ID: currentItem.calendarItemIdentifier,
        name: rawName,
        displayName: displayName,
        location: currentItem.location,
        date: currentItem.startDate
      ))
    }
    else{
      writePeriods.append(eventPeriod(
        ID: currentItem.calendarItemIdentifier,
        name: rawName,
        displayName: displayName,
        location: currentItem.location,
        start: currentItem.startDate,
        end: currentItem.endDate
      ))
    }
  }
}

func lastEndBefore(_ now: Date, _ searchScope: [EKCalendar], _ store: EKEventStore) -> EKEvent?{
  let cal = Calendar.current
  guard let weekBack = cal.date(byAdding: .day, value: -7, to: now) else { return nil }
  
  let events = getDays(weekBack, searchScope, store, 7).sorted(by: compareEndDateDescending)
  let startOfToday = cal.startOfDay(for: now)
  
  for currentEvent in events{
    if !currentEvent.isAllDay && currentEvent.endDate <= startOfToday{
      return currentEvent
    }
  }
  return nil
}

func firstStartAfter(_ now: Date, _ searchScope: [EKCalendar], _ store: EKEventStore) -> EKEvent?{
  let cal = Calendar.current
  guard let tomorrow = cal.date(byAdding: .day, value: 1, to: now) else { return nil }
  
  let events = getDays(tomorrow, searchScope, store, 7).sorted(by: compareStartDateAscending)
  let startOfTomorrow = cal.startOfDay(for: tomorrow)
  
  for currentEvent in events{
    if !currentEvent.isAllDay && currentEvent.startDate >= startOfTomorrow{
      return currentEvent
    }
  }
  return nil
}

func assembleEvents(_ now: Date, _ searchScope: [EKCalendar], _ store: EKEventStore) -> [EKEvent]{
  var returnList: [EKEvent] = getDays(now, searchScope, store, 1)
  if let before = lastEndBefore(now, searchScope, store){
    returnList.append(before)
  }
  if let after = firstStartAfter(now, searchScope, store){
    returnList.append(after)
  }
  return returnList
}

func iCalURLGenerate(_ date: Date, _ allDay: Bool, _ id: String) -> String{
  let formatter = DateFormatter()
  formatter.dateFormat = "yyyyMMdd'T'HHmmss'Z'"
  
  if allDay {
    formatter.timeZone = TimeZone.current
  }
  else {
    formatter.timeZone = TimeZone(secondsFromGMT: 0)
  }
  
  let dateStr = formatter.string(from: date)
  let url = "ical://ekevent/\(dateStr)/\(id)?method=show&options=more"
  return url
}

func renderBarProgress(_ text: String, _ progress: Double, _ color: NSColor, _ underlineColor: NSColor) -> NSAttributedString{
  let monoFont = NSFont.monospacedSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
  
  let halfUnits = Int((progress * 2 * Double(text.count)).rounded())
  let filled = halfUnits / 2
  let halfStep = halfUnits % 2 == 1
  
  let head = String(text.prefix(filled))
  let tail = String(text.dropFirst(filled))
  
  let base: [NSAttributedString.Key: Any] = [.foregroundColor: color, .font: monoFont]
  
  var filledAttrs = base
  filledAttrs[.underlineStyle] = NSUnderlineStyle.thick.rawValue
  filledAttrs[.underlineColor] = underlineColor
  
  var halfAttrs = base
  halfAttrs[.underlineStyle] = NSUnderlineStyle.single.rawValue
  halfAttrs[.underlineColor] = underlineColor
  
  let out = NSMutableAttributedString(string: head, attributes: filledAttrs)
  
  if halfStep && !tail.isEmpty {
    let boundary = String(tail.prefix(1))
    let remainder = String(tail.dropFirst(1))
    out.append(NSAttributedString(string: boundary, attributes: halfAttrs))
    out.append(NSAttributedString(string: remainder, attributes: base))
  } else {
    out.append(NSAttributedString(string: tail, attributes: base))
  }
  
  return out
}

func eventDotColor(_ period: eventPeriod, _ now: Date) -> NSColor{
  if(now >= period.end){ return .systemGreen }
  if(now >= period.start){ return .systemYellow }
  return .systemRed
}

func renderDotIcon(_ color: NSColor) -> NSImage?{
  let config = NSImage.SymbolConfiguration(paletteColors: [color])
  return NSImage(systemSymbolName: "circle.fill", accessibilityDescription: nil)?
    .withSymbolConfiguration(config)
}

func periodStatus(_ event: eventPeriod) -> String{
  let now = Date()
  if(now>event.end){
    return "before"
  }
  else{
    if(now>event.start){
      return "current"
    }
    else{
      return "after"
    }
  }
}

func compareCalendarTitleAscending(_ a: EKCalendar, _ b: EKCalendar) -> Bool{
  return a.title.localizedCaseInsensitiveCompare(b.title) == .orderedAscending
}

func compareAccountTitleAscending(_ a: EKSource, _ b: EKSource) -> Bool{
  return a.title.localizedCaseInsensitiveCompare(b.title) == .orderedAscending
}