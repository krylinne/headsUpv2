import Foundation
import AppKit

struct eventPeriod{
  var ID: String
  var name: String
  var displayName: String
  var location: String?
  var start: Date
  var end: Date
  
  var startTime: String{
    let formatter = DateFormatter()
    formatter.dateFormat = "H:mm"
    return formatter.string(from: start)
  }
  
  var endTime: String{
    let formatter = DateFormatter()
    formatter.dateFormat = "H:mm"
    return formatter.string(from: end)
  }
}

struct eventAllDay{
  var ID: String
  var name: String
  var displayName: String
  var location: String?
  var date: Date
}

struct range{
  var start: Int
  var end: Int
}

struct flashState{
  var color: NSColor
  var time: Int
}

struct progressState{
  var progress: Double
  var color: NSColor
}
