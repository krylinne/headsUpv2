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

//bar text
func computeBarText(_ periods: [eventPeriod]) -> String{
  let now = Date()
  
  for p in periods{
    if(now < p.end){
      if(now < p.start){
        let remaining = p.start.timeIntervalSince(now)
        return "\(p.name) — in \(formatDuration(remaining))"
      }
      else{
        let remaining = p.end.timeIntervalSince(now)
        return "\(p.name) — ends in \(formatDuration(remaining))"
      }
    }
  }
  
  return "nothing for now"
}

func formatDuration(_ seconds: Double) -> String{
  let total = Int(seconds)
  let days = total / 86400
  let hours = (total % 86400) / 3600
  let minutes = (total % 3600) / 60
  
  if(days > 0){ return "\(days)d \(hours)h \(minutes)m" }
  if(hours > 0){ return "\(hours)h \(minutes)m" }
  return "\(minutes)m"
}