import Foundation
import AppKit

func startDebug(){
  DispatchQueue.global().async{
    while let line = readLine(){
      let parts = line.trimmingCharacters(in: .whitespaces).split(separator: " ").map(String.init)
      let head = parts.first ?? ""
      
      DispatchQueue.main.async{
        switch head{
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
        case "-progress":
          if parts.count >= 2, let val = Double(parts[1]){
            bar.setProgress(val)
            bar.fire()
            print("[debug] progress set to \(val)")
          }
          else{
            print("[debug] usage: -progress <0.0-1.0>")
          }
        default:
          print("unknown: \(head) — try -today, -all, -progress, -quit")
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