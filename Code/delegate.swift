import AppKit
import ServiceManagement
import os

final class delegate: NSObject, NSApplicationDelegate{
  private let logger: Logger
  
  init(loggerAttach: Logger){
    self.logger = loggerAttach
    super.init()
  }
  
  func applicationDidFinishLaunching(_ notification: Notification){
    registerLaunchAtLogin()
  }
  
  func applicationWillTerminate(_ notification: Notification){
    appConfig.writeIDs(appCalendar.getIDs())
    appConfig.saveSettings()
    logger.info("saved \(appCalendar.getIDs().count) calendar IDs")
  }
  
  private func registerLaunchAtLogin(){
    let bundleID = Bundle.main.bundleIdentifier ?? "nil"
    let bundleURL = Bundle.main.bundleURL.path
    logger.info("bundle id: \(bundleID, privacy: .public), url: \(bundleURL, privacy: .public)")
    
    let status = SMAppService.mainApp.status
    logger.info("launch-at-login status: \(String(describing: status), privacy: .public)")
    
    switch status {
    case .notRegistered, .notFound:
      do {
        try SMAppService.mainApp.register()
        logger.info("registered for launch at login")
      } catch {
        logger.error("launch-at-login register failed: \(String(describing: error), privacy: .public)")
      }
      
    case .requiresApproval:
      logger.info("launch-at-login needs approval in System Settings")
      
    case .enabled:
      logger.info("launch-at-login already enabled")
      
    @unknown default:
      logger.error("launch-at-login unknown status")
    }
  }
}