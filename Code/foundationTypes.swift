import Foundation

struct eventPeriod{
  var ID: String
  var name: String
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
  var location: String?
  var date: Date
}

struct range{
  var start: Int
  var end: Int
}
