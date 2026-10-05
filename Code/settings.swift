import AppKit
import EventKit
import ServiceManagement

final class settings: NSObject, NSWindowDelegate{
  private var window: NSWindow?
  private let configRef: config
  private let calendarRef: calendar

  // control references — populated in buildContent
  private var notifToggle: NSButton?
  private var clampLabel: NSTextField?
  private var clampStepper: NSStepper?
  private var skipLabel: NSTextField?
  private var skipStepper: NSStepper?
  private var calendarToggles: [String: NSButton] = [:]
  private var loginItemDot: NSTextField?
  private var calendarAccessDot: NSTextField?
  private var nextClassNameToggle: NSButton?
  private var countDownToggle: NSButton?
  private var aliasEditor: ListEditor?

  init(config: config, calendar: calendar){
    self.configRef = config
    self.calendarRef = calendar
    super.init()

    config.addRefresh { [weak self] in
      self?.populateControl()
    }

    self.window = buildWindow()
    populateControl()
  }

  func buildWindow() -> NSWindow{
    let w = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 440, height: 600),
      styleMask: [.titled, .closable, .resizable],
      backing: .buffered,
      defer: false
    )
    w.title = "headsUpv2 Settings"
    w.isReleasedWhenClosed = false
    w.minSize = NSSize(width: 440, height: 320)
    w.center()
    w.contentView = buildContent()
    w.delegate = self
    return w
  }

  func show(){
    NSApp.activate(ignoringOtherApps: true)
    window?.makeKeyAndOrderFront(nil)
  }

  // Called when the user returns from System Settings or the TCC prompt.
  func windowDidBecomeKey(_ notification: Notification){
    populateControl()
  }

  // MARK: - Sync

  // config → controls.
  // Called once from init, and again on every config.refresh.
  func populateControl(){
    notifToggle?.state = configRef.notificationEnabled ? .on : .off
    nextClassNameToggle?.state = configRef.nextClassNameVisible ? .on : .off
    countDownToggle?.state = configRef.countDownVisible ? .on : .off

    clampLabel?.stringValue = "Remind me \(configRef.clampThreshold) minutes early"
    clampStepper?.integerValue = configRef.clampThreshold
    clampStepper?.isEnabled = configRef.notificationEnabled

    skipLabel?.stringValue = "Skip events less than \(configRef.skipThreshold) minutes apart"
    skipStepper?.integerValue = configRef.skipThreshold
    skipStepper?.isEnabled = configRef.notificationEnabled

    let selected = Set(calendarRef.getIDs())
    for (id, toggle) in calendarToggles{
      toggle.state = selected.contains(id) ? .on : .off
    }

    updateDots()
    reloadAliasRows()
  }

  // Reads live system status; updates the two indicators.
  private func updateDots(){
    let loginOK = (SMAppService.mainApp.status == .enabled)
    loginItemDot?.textColor = loginOK ? .systemGreen : .systemRed

    let calStatus = EKEventStore.authorizationStatus(for: .event)
    let calOK = (calStatus == .fullAccess)
    calendarAccessDot?.textColor = calOK ? .systemGreen : .systemRed
  }

  // controls → config.
  // Called from every action handler. Only writes fields that actually changed,
  // so a single stepper drag doesn't churn the whole config.
  func syncControl(){
    if let t = notifToggle{
      let newValue = (t.state == .on)
      if newValue != configRef.notificationEnabled{
        configRef.setNotificationEnabled(newValue)
      }
    }

    if let t = nextClassNameToggle{
      let newValue = (t.state == .on)
      if newValue != configRef.nextClassNameVisible{
        configRef.setNextClassNameVisible(newValue)
      }
    }

    if let t = countDownToggle{
      let newValue = (t.state == .on)
      if newValue != configRef.countDownVisible{
        configRef.setCountDownVisible(newValue)
      }
    }

    if let s = clampStepper{
      let newValue = s.integerValue
      if newValue != configRef.clampThreshold{
        configRef.setClampThreshold(newValue)
      }
    }

    if let s = skipStepper{
      let newValue = s.integerValue
      if newValue != configRef.skipThreshold{
        configRef.setSkipThreshold(newValue)
      }
    }

    let selected = Set(calendarRef.getIDs())
    for (id, toggle) in calendarToggles{
      let shouldSelect = (toggle.state == .on)
      let isSelected = selected.contains(id)
      if shouldSelect && !isSelected{
        calendarRef.useID(id)
      }
      else if !shouldSelect && isSelected{
        calendarRef.removeID(id)
      }
    }
  }

  // MARK: - Build

  private func buildContent() -> NSView{
    notifToggle = nil
    clampLabel = nil
    clampStepper = nil
    skipLabel = nil
    skipStepper = nil
    calendarToggles = [:]
    loginItemDot = nil
    calendarAccessDot = nil
    nextClassNameToggle = nil
    countDownToggle = nil
    aliasEditor = nil

    let stack = NSStackView()
    stack.orientation = .vertical
    stack.alignment = .leading
    stack.spacing = 12
    stack.translatesAutoresizingMaskIntoConstraints = false
    stack.edgeInsets = NSEdgeInsets(top: 20, left: 20, bottom: 20, right: 20)

    // ---- School Account ----
    stack.addArrangedSubview(sectionHeader("School Account"))
    stack.addArrangedSubview(wrappingLabel(
      "Outlook calendars sync through macOS Internet Accounts. Sign in there once and the school calendar appears automatically."
    ))

    let openAccounts = NSButton(
      title: "Open Internet Accounts",
      target: self,
      action: #selector(openInternetAccounts(_:))
    )
    openAccounts.bezelStyle = .rounded
    stack.addArrangedSubview(openAccounts)

    stack.addArrangedSubview(separator())

    // ---- Launch on login ----
    stack.addArrangedSubview(sectionHeader("Launch on login"))
    stack.addArrangedSubview(wrappingLabel(
      "Please add launch on login manually through Settings -> Login Items"
    ))

    let openLoginItem = NSButton(
      title: "Open Login Items",
      target: self,
      action: #selector(showLoginItem(_:))
    )
    openLoginItem.bezelStyle = .rounded

    let loginDot = statusDot()
    loginItemDot = loginDot

    stack.addArrangedSubview(buttonStatusRow(button: openLoginItem, dot: loginDot))

    stack.addArrangedSubview(separator())

    // ---- Calendar Access ----
    stack.addArrangedSubview(sectionHeader("Calendar Access"))
    stack.addArrangedSubview(wrappingLabel(
      "Calendar Access is needed for the app to know your events \n Remember to click this button again after enabling headsUp in settings to refresh the app"
    ))

    let openCalendarAccess = NSButton(
      title: "Request Calendar Access",
      target: self,
      action: #selector(requestCalendarAccess(_:))
    )
    openCalendarAccess.bezelStyle = .rounded

    let calDot = statusDot()
    calendarAccessDot = calDot

    stack.addArrangedSubview(buttonStatusRow(button: openCalendarAccess, dot: calDot))

    stack.addArrangedSubview(separator())

    // ---- Calendars ----
    stack.addArrangedSubview(sectionHeader("Calendars"))
    stack.addArrangedSubview(wrappingLabel(
      "Select the calendars whose events should appear in the menu bar."
    ))

    let sources = calendarRef.store.sources.filter { !$0.calendars(for: .event).isEmpty }
    if sources.isEmpty{
      stack.addArrangedSubview(wrappingLabel("No calendars found."))
    }
    else{
      for source in sources{
        let cals = source.calendars(for: .event)
          .sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }

        let sourceLabel = NSTextField(labelWithString: source.title)
        sourceLabel.font = .systemFont(ofSize: NSFont.smallSystemFontSize, weight: .semibold)
        sourceLabel.textColor = .secondaryLabelColor
        stack.addArrangedSubview(sourceLabel)

        for cal in cals{
          let toggle = NSButton(
            checkboxWithTitle: cal.title,
            target: self,
            action: #selector(calendarToggled(_:))
          )
          toggle.identifier = NSUserInterfaceItemIdentifier(cal.calendarIdentifier)
          toggle.state = calendarRef.getIDs().contains(cal.calendarIdentifier) ? .on : .off
          calendarToggles[cal.calendarIdentifier] = toggle
          stack.addArrangedSubview(toggle)
        }
      }
    }

    stack.addArrangedSubview(separator())

    // ---- Reminders ----
    stack.addArrangedSubview(sectionHeader("Reminders"))

    let notif = NSButton(
      checkboxWithTitle: "Enable reminders",
      target: self,
      action: #selector(notificationToggled(_:))
    )
    notif.state = configRef.notificationEnabled ? .on : .off
    notifToggle = notif
    stack.addArrangedSubview(notif)

    // Clamp row
    let clampLbl = NSTextField(labelWithString: "Remind me \(configRef.clampThreshold) minutes early")
    clampLbl.font = .systemFont(ofSize: NSFont.systemFontSize)
    clampLabel = clampLbl

    let clampStp = NSStepper()
    clampStp.minValue = 1
    clampStp.maxValue = 30
    clampStp.increment = 1
    clampStp.integerValue = configRef.clampThreshold
    clampStp.target = self
    clampStp.action = #selector(clampStepperChanged(_:))
    clampStp.isEnabled = configRef.notificationEnabled
    clampStepper = clampStp

    let clampRow = NSStackView(views: [clampLbl, clampStp])
    clampRow.orientation = .horizontal
    clampRow.alignment = .centerY
    clampRow.spacing = 8
    stack.addArrangedSubview(clampRow)

    // Skip row
    let skipLbl = NSTextField(labelWithString: "Skip events less than \(configRef.skipThreshold) minutes apart")
    skipLbl.font = .systemFont(ofSize: NSFont.systemFontSize)
    skipLabel = skipLbl

    let skipStp = NSStepper()
    skipStp.minValue = 0
    skipStp.maxValue = 60
    skipStp.increment = 1
    skipStp.integerValue = configRef.skipThreshold
    skipStp.target = self
    skipStp.action = #selector(skipStepperChanged(_:))
    skipStp.isEnabled = configRef.notificationEnabled
    skipStepper = skipStp

    let skipRow = NSStackView(views: [skipLbl, skipStp])
    skipRow.orientation = .horizontal
    skipRow.alignment = .centerY
    skipRow.spacing = 8
    stack.addArrangedSubview(skipRow)

    stack.addArrangedSubview(separator())

    // ---- Label behaviour ----
    stack.addArrangedSubview(sectionHeader("Label behaviour"))
    stack.addArrangedSubview(wrappingLabel(
      "Choose what appears in the menu bar label."
    ))

    let nameToggle = NSButton(
      checkboxWithTitle: "Show next class name",
      target: self,
      action: #selector(nextClassNameVisibilityToggled(_:))
    )
    nameToggle.state = configRef.nextClassNameVisible ? .on : .off
    nextClassNameToggle = nameToggle
    stack.addArrangedSubview(nameToggle)

    let countDownBtn = NSButton(
      checkboxWithTitle: "Show countdown",
      target: self,
      action: #selector(countDownVisibilityToggled(_:))
    )
    countDownBtn.state = configRef.countDownVisible ? .on : .off
    countDownToggle = countDownBtn
    stack.addArrangedSubview(countDownBtn)

    stack.addArrangedSubview(separator())

    // ---- Event aliases ----
    stack.addArrangedSubview(sectionHeader("Event aliases"))
    stack.addArrangedSubview(wrappingLabel(
      "Rename events as they appear in the menu bar. Left column is the event's real name."
    ))

    let editor = ListEditor()
    editor.onValueEdited = { [weak self] key, value in
      if value.isEmpty{
        self?.configRef.setAlias(key, nil)
      }
      else{
        self?.configRef.setAlias(key, value)
      }
    }
    editor.onRemove = { [weak self] key in
      self?.configRef.setAlias(key, nil)
    }
    editor.onAdd = { [weak self] in
      // No obvious "add" for aliases — every event is already listed.
      // Optional: focus the selected row's alias field.
      self?.aliasEditor?.window?.makeFirstResponder(nil)
    }
    editor.constrainWidth(400)
    aliasEditor = editor
    stack.addArrangedSubview(editor)

    // ---- Scroll wrapper ----
    let document = FlippedView()
    document.translatesAutoresizingMaskIntoConstraints = false
    document.addSubview(stack)

    NSLayoutConstraint.activate([
      stack.topAnchor.constraint(equalTo: document.topAnchor),
      stack.leadingAnchor.constraint(equalTo: document.leadingAnchor),
      stack.trailingAnchor.constraint(equalTo: document.trailingAnchor),
      stack.bottomAnchor.constraint(equalTo: document.bottomAnchor),
    ])

    let scroll = NSScrollView()
    scroll.hasVerticalScroller = true
    scroll.drawsBackground = false
    scroll.borderType = .noBorder
    scroll.documentView = document
    scroll.translatesAutoresizingMaskIntoConstraints = false

    NSLayoutConstraint.activate([
      document.widthAnchor.constraint(equalTo: scroll.contentView.widthAnchor),
    ])

    return scroll
  }

  // MARK: - View helpers

  private func sectionHeader(_ text: String) -> NSTextField{
    let label = NSTextField(labelWithString: text)
    label.font = .boldSystemFont(ofSize: NSFont.systemFontSize + 1)
    return label
  }

  private func wrappingLabel(_ text: String) -> NSTextField{
    let label = NSTextField(wrappingLabelWithString: text)
    label.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
    label.textColor = .secondaryLabelColor
    label.preferredMaxLayoutWidth = 400
    return label
  }

  private func separator() -> NSBox{
    let box = NSBox()
    box.boxType = .separator
    box.translatesAutoresizingMaskIntoConstraints = false
    box.widthAnchor.constraint(equalToConstant: 400).isActive = true
    return box
  }

  private func statusDot() -> NSTextField{
    let dot = NSTextField(labelWithString: "●")
    dot.font = .systemFont(ofSize: NSFont.systemFontSize)
    dot.textColor = .systemRed
    return dot
  }

  private func buttonStatusRow(button: NSButton, dot: NSTextField) -> NSStackView{
    let row = NSStackView(views: [button, dot])
    row.orientation = .horizontal
    row.alignment = .centerY
    row.spacing = 8
    return row
  }

  private func reloadAliasRows(){
    var seen = Set<String>()
    var rows: [(key: String, value: String)] = []

    for p in calendarRef.eventPeriods where !seen.contains(p.name){
      seen.insert(p.name)
      rows.append((p.name, configRef.eventAliasDict[p.name] ?? ""))
    }
    for d in calendarRef.eventAllDays where !seen.contains(d.name){
      seen.insert(d.name)
      rows.append((d.name, configRef.eventAliasDict[d.name] ?? ""))
    }
    rows.sort { $0.key.localizedCaseInsensitiveCompare($1.key) == .orderedAscending }

    aliasEditor?.setRows(rows)
  }

  // MARK: - Actions
  // Each action just calls syncControl(). syncControl writes to config,
  // which fires config.refresh → populateControl, which reads config
  // and re-sets every control. No control touches its own value directly.

  @objc private func openInternetAccounts(_ sender: NSButton){
    if let url = URL(string: "x-apple.systempreferences:com.apple.preferences.internetaccounts"){
      NSWorkspace.shared.open(url)
    }
  }

  @objc private func showLoginItem(_ sender: NSButton){
    if let url = URL(string: "x-apple.systempreferences:com.apple.LoginItems-Settings.extension"){
      NSWorkspace.shared.open(url)
    }
    // windowDidBecomeKey will refresh the dot when the user returns.
  }

  @objc private func requestCalendarAccess(_ sender: NSButton){
    calendarRef.requestAccess()
    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars"){
      NSWorkspace.shared.open(url)
    }
    // The TCC prompt is async; refresh the dot after it settles.
    DispatchQueue.main.asyncAfter(deadline: .now() + 1.0){ [weak self] in
      self?.updateDots()
    }
  }

  @objc private func calendarToggled(_ sender: NSButton){
    syncControl()
  }

  @objc private func notificationToggled(_ sender: NSButton){
    syncControl()
  }

  @objc private func countDownVisibilityToggled(_ sender: NSButton){
    syncControl()
  }

  @objc private func nextClassNameVisibilityToggled(_ sender: NSButton){
    syncControl()
  }

  @objc private func clampStepperChanged(_ sender: NSStepper){
    syncControl()
  }

  @objc private func skipStepperChanged(_ sender: NSStepper){
    syncControl()
  }
}

final class FlippedView: NSView{
  override var isFlipped: Bool{ true }
}