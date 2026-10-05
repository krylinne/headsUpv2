import Foundation
import UserNotifications

final class notification{
  private static var lastAuthCheck: Date = .distantPast
  
  let calendarRef: calendar
  let configRef: config
  var lastSignature: String?
  var lastEnd: Date? = nil
  var authorized: Bool = false
  
  // computed — always reflect the current config values
  var skipThreshold: TimeInterval{
    Double(configRef.skipThreshold) * 60   // gaps under this → no notification at all
  }
  var clampThreshold: TimeInterval{
    Double(configRef.clampThreshold) * 60  // gaps under this → clamp the fire time
  }
  var enabled: Bool{
    configRef.notificationEnabled
  }
  
  private var center: UNUserNotificationCenter?{
    guard Bundle.main.bundleIdentifier != nil else { return nil }
    return UNUserNotificationCenter.current()
  }
  
  init(source: calendar, config: config){
    calendarRef = source
    configRef = config
    config.addRefresh { [weak self] in
      self?.refresh()
    }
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
    
    guard enabled else {
      center?.removeAllPendingNotificationRequests()
      lastSignature = nil
      return
    }
    
    //we do no if no change — fold reminder config into the cache key
    let signature = "\(calendarRef.signatureEvents())|\(configRef.clampThreshold)|\(configRef.skipThreshold)"
    if(signature == lastSignature){ return }
    lastSignature = signature
    
    center?.removeAllPendingNotificationRequests()
    
    lastEnd = nil
    
    for event in calendarRef.futurePeriods {
      // skip events that come too quickly on the previous event's tail
      if let prevEnd = lastEnd {
        let gap = event.start.timeIntervalSince(prevEnd)
        if gap <= skipThreshold {
          lastEnd = max(prevEnd, event.end)
          continue
        }
      }
      
      // desired fire time: leadMinutes before start
      var fireDate = event.start.addingTimeInterval(-clampThreshold)
      
      // clamp: don't fire before the previous event ends
      if let prevEnd = lastEnd, fireDate < prevEnd {
        fireDate = prevEnd
      }
      
      // still in the past? skip
      guard fireDate > Date() else {
        if let le = lastEnd { lastEnd = max(le, event.end) } else { lastEnd = event.end }
        continue
      }
      
      // recompute actual lead time for the message
      let actualLead = Int(event.start.timeIntervalSince(fireDate) / 60)
      
      let content = UNMutableNotificationContent()
      content.title = event.displayName
      if let location = event.location {
        content.body = "Starts in \(actualLead) minutes, please proceed to \(location)"
      } else {
        content.body = "Starts in \(actualLead) minutes"
      }
      content.sound = .default
      
      let components = Calendar.current.dateComponents(
        [.year, .month, .day, .hour, .minute, .second],
        from: fireDate
      )
      let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
      
      let id = "\(event.ID)-\(Int(event.start.timeIntervalSince1970))"
      let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
      
      center?.add(request)
      
      if let le = lastEnd { lastEnd = max(le, event.end) } else { lastEnd = event.end }
    }
  }
}