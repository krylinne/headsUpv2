import Foundation
import AppKit

func startDebug(){
  DispatchQueue.global().async{
    while let line = readLine(){
      let cmd = line.trimmingCharacters(in: .whitespaces)
      
      DispatchQueue.main.async{
        switch cmd{
        case "-today":
          dumpToday()
        case "-all":
          dumpAll()
        case "-quit":
          NSApp.terminate(nil)
        case "-cals":
            print("=== calendars ===")
            for c in data.store.calendars(for: .event){
                print("  \(c.title)")
                print("    id: \(c.calendarIdentifier)")
                print("    source: \(c.source.title)")
            }
        default:
          print("unknown: \(cmd) — try -today, -all, -quit")
        }
        
      }
    }
  }
}

func dumpToday(){
  let cal = Calendar.current
  let now = Date()
  
  print("=== today's events ===")
  
  print("--- all day events ---")
  var allDayCount = 0
  for d in data.eventAllDays{
    if(cal.isDate(d.date, inSameDayAs: now)){
      print("  • \(d.name)  @ \(d.date)")
      allDayCount += 1
    }
  }
  if(allDayCount == 0){ print("  (none)") }
  
  print("--- upcoming events ---")
  var periodCount = 0
  for p in data.eventPeriods{
    if(p.end < now){ continue }
    print("  \(p.start) — \(p.end)  \(p.name)")
    periodCount += 1
  }
  if(periodCount == 0){ print("  (none)") }
  
  print("=== total: \(allDayCount) all-day, \(periodCount) periods ===")
}

func dumpAll(){
  print("=== ALL events in DB ===")
  
  print("--- all day events (\(data.eventAllDays.count)) ---")
  for d in data.eventAllDays{
    print("  • \(d.name)  @ \(d.date)")
  }
  
  print("--- period events (\(data.eventPeriods.count)) ---")
  for p in data.eventPeriods{
    print("  \(p.start) — \(p.end)  \(p.name)")
  }
}