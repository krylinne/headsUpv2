import AppKit
import ServiceManagement
import os

final class delegate: NSObject, NSApplicationDelegate{
  private let logger: Logger
  private let configRef: config
  
  init(loggerAttach: Logger, config: config){
    self.logger = loggerAttach
    self.configRef = config
    super.init()
  }
  
func applicationDidFinishLaunching(_ notification: Notification){
  //registerLaunchAtLogin()
  
  DispatchQueue.main.async { [weak self] in
    self?.onboardingCheck()
  }
}
  
  func applicationWillTerminate(_ notification: Notification){
    logger.info("saved \(appCalendar.getIDs().count) calendar IDs")
  }
  
  private func onboardingCheck(){
    guard !configRef.hasOnboarded else { return }
    configRef.setHasOnboarded(true)
    
    // Open the settings pane so the user sees where things live.
    appSettings.show()
    
    // Then drop a modal explaining the one non-obvious interaction.
    let alertWelcome = NSAlert()
    alertWelcome.messageText = "Welcome to headsUpv2"
    alertWelcome.informativeText = "Your current or next class appears in the menu bar. Click the label in the menu bar to open the full menu — upcoming events, calendar selection, and settings. \n Also remember to add this app to login items for it to appear every time on startup \n Please remember to select your calendars that you want to ssee the menubar by opening the drop down"
    alertWelcome.alertStyle = .informational
    alertWelcome.addButton(withTitle: "Got it")
    alertWelcome.runModal()
    
    appBar.showMenu()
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