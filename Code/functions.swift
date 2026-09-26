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