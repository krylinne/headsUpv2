import Foundation

final class config: refreshComponent {
  private(set) var calendarIDs: [String] = []
  private(set) var hintsList: [String] = ["Click calendar select to open settings","Outlook Calendars and Apple Calendars are not synced, please sign in your Outlook Account from Settings -> Internet Account","You can use shortcuts to quickly select/deselect calendars"]
  private(set) var flashWindow: Int = 15
  private(set) var clampThreshold: Int = 10
  private(set) var skipThreshold: Int = 5
  private(set) var notificationEnabled: Bool = true
  private(set) var hasOnboarded: Bool = false
  private(set) var nextClassNameVisible: Bool = true
  private(set) var countDownVisible: Bool = true
  private(set) var eventAliasDict: [String:String] = [:]

  init() {
    super.init(nil)
    loadSettings()
  }

  func addRefresh(_ closure: @escaping () -> Void) {
    _ = refreshClosure(self, closure)
  }

  private func loadSettings(){
    calendarIDs = UserDefaults.standard.stringArray(forKey: "calendarIDs") ?? []
    hintsList = UserDefaults.standard.stringArray(forKey: "hintsList") ?? ["Click calendar select to open settings","Outlook Calendars and Apple Calendars are not synced, please sign in your Outlook Account from Settings -> Internet Account","You can use shortcuts to quickly select/deselect calendars"]
    flashWindow = UserDefaults.standard.object(forKey: "flashWindow") as? Int ?? 15
    clampThreshold = UserDefaults.standard.object(forKey: "clampThreshold") as? Int ?? 10
    skipThreshold = UserDefaults.standard.object(forKey: "skipThreshold") as? Int ?? 5
    notificationEnabled = UserDefaults.standard.object(forKey: "notificationEnabled") as? Bool ?? true
    hasOnboarded = UserDefaults.standard.object(forKey: "hasOnboarded") as? Bool ?? false
    nextClassNameVisible = UserDefaults.standard.object(forKey: "nextClassNameVisible") as? Bool ?? true
    countDownVisible = UserDefaults.standard.object(forKey: "countDownVisible") as? Bool ?? true
    eventAliasDict = UserDefaults.standard.dictionary(forKey: "eventAliasDict") as? [String:String] ?? [:]
    refresh()
  }

  private func saveSettings(){
    UserDefaults.standard.set(calendarIDs, forKey: "calendarIDs")
    UserDefaults.standard.set(hintsList, forKey: "hintsList")
    UserDefaults.standard.set(flashWindow, forKey: "flashWindow")
    UserDefaults.standard.set(clampThreshold, forKey: "clampThreshold")
    UserDefaults.standard.set(skipThreshold, forKey: "skipThreshold")
    UserDefaults.standard.set(notificationEnabled, forKey: "notificationEnabled")
    UserDefaults.standard.set(hasOnboarded, forKey: "hasOnboarded")
    UserDefaults.standard.set(nextClassNameVisible, forKey: "nextClassNameVisible")
    UserDefaults.standard.set(countDownVisible, forKey: "countDownVisible")
    UserDefaults.standard.set(eventAliasDict, forKey: "eventAliasDict")
    refresh()
  }

  func reload(){
    loadSettings()
  }

  func writeIDs(_ IDs: [String] = []){
    calendarIDs = IDs
    saveSettings()
  }

  func useID(_ ID: String){
    var ids = calendarIDs
    guard !ids.contains(ID) else { return }
    ids.append(ID)
    writeIDs(ids)
  }

  func removeID(_ ID: String){
    var ids = calendarIDs
    guard ids.contains(ID) else { return }
    ids.removeAll { $0 == ID }
    writeIDs(ids)
  }

  func writeFlashWindow(_ value: Int){
    flashWindow = value
    saveSettings()
  }

  func writeClampThreshold(_ value: Int){
    clampThreshold = value
    saveSettings()
  }

  func writeSkipThreshold(_ value: Int){
    skipThreshold = value
    saveSettings()
  }

  // MARK: - Setters used by SettingsView
  func setNotificationEnabled(_ value: Bool){
    notificationEnabled = value
    saveSettings()
  }

  func setClampThreshold(_ value: Int){
    clampThreshold = value
    saveSettings()
  }

  func setSkipThreshold(_ value: Int){
    skipThreshold = value
    saveSettings()
  }

  func setHasOnboarded(_ value: Bool){
    hasOnboarded = value
    saveSettings()
  }

  func setNextClassNameVisible(_ value: Bool){
    nextClassNameVisible = value
    saveSettings()
  }

  func setCountDownVisible(_ value: Bool){
    countDownVisible = value
    saveSettings()
  }
  func setAlias(_ key: String, _ value: String?){
    if let valueSafe = value{
      eventAliasDict[key] = valueSafe
    }
    else{
      eventAliasDict.removeValue(forKey: key)
    }
    saveSettings()
  }

  func renameAlias(_ oldKey: String, to newKey: String){
    guard !newKey.isEmpty, newKey != oldKey else { return }
    guard eventAliasDict[newKey] == nil else { return }
    guard let alias = eventAliasDict.removeValue(forKey: oldKey) else { return }
    eventAliasDict[newKey] = alias
    saveSettings()
  }
}

private final class refreshClosure: refreshComponent {
  private let closure: () -> Void

  init(_ parent: refreshComponent,_ closure: @escaping () -> Void) {
    self.closure = closure
    super.init( parent)
  }

  override func refreshSelf() {
    closure()
  }
}
