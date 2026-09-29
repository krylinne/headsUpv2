import Foundation
import UserNotifications

final class notification{
  private static var lastAuthCheck: Date = .distantPast
  
  let calendarRef: calendar
  var lastSignature: String?
  var authorized: Bool = false
  
  private var center: UNUserNotificationCenter?{
    guard Bundle.main.bundleIdentifier != nil else { return nil }
    return UNUserNotificationCenter.current()
  }
  
  init(source: calendar){
    calendarRef = source
    center?.requestAuthorization(options: [.alert, .sound], completionHandler: handleAuth)
  }
  
  private func refreshAuthorizationStatus(){
    guard Date().timeIntervalSince(notification.lastAuthCheck) > 60 else { return }
    notification.lastAuthCheck = Date()
    
    center?.getNotificationSettings{ settings in
      DispatchQueue.main.async {
        self.authorized = (settings.authorizationStatus == .authorized)
      }
    }
  }
  
  private func handleAuth(_ granted: Bool, _ error: Error?){
    authorized = granted
    if let e = error {
      print("notification permission error: \(e)")
    }
    else if !granted{
      print("notifications denied — headsUp will not send alerts")
    }
  }  
  
  func refresh(){
    //so we have auth
    refreshAuthorizationStatus()
    guard authorized else {
      return
    }
    
    //we do no if no change
    let signature = calendarRef.signature()
    if(signature == lastSignature){ return }
    lastSignature = signature
    
    center?.removeAllPendingNotificationRequests()
    for event in calendarRef.futurePeriods{
      let fireDate = event.start.addingTimeInterval(-Double(leadMinutes) * 60)
      
      // don't schedule notifications for the past
      guard fireDate > Date() else { continue }
      
      let content = UNMutableNotificationContent()
      content.title = event.name
      if let location = event.location{
        content.body = "Starts in \(leadMinutes) minutes, please proceed to \(location)"
      }
      else{
        content.body = "Starts in \(leadMinutes) minutes"
      }
      content.sound = .default
      
      let components = Calendar.current.dateComponents(
        [.year, .month, .day, .hour, .minute, .second],
        from: fireDate
      )
      let trigger = UNCalendarNotificationTrigger(
        dateMatching: components,
        repeats: false
      )
      
      let id = "\(event.ID)-\(Int(event.start.timeIntervalSince1970))"
      let request = UNNotificationRequest(
        identifier: id,
        content: content,
        trigger: trigger
      )
      
      center?.add(request)
    }
  }
}