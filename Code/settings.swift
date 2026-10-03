import AppKit

final class settings: NSObject{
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
    return w
  }

  func show(){
    NSApp.activate(ignoringOtherApps: true)
    window?.makeKeyAndOrderFront(nil)
  }

  // MARK: - Sync

  // config → controls.
  // Called once from init, and again on every config.refresh.
  func populateControl(){
    notifToggle?.state = configRef.notificationEnabled ? .on : .off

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

  // MARK: - Actions
  // Each action just calls syncControl(). syncControl writes to config,
  // which fires config.refresh → populateControl, which reads config
  // and re-sets every control. No control touches its own value directly.

  @objc private func openInternetAccounts(_ sender: NSButton){
    if let url = URL(string: "x-apple.systempreferences:com.apple.preferences.internetaccounts"){
      NSWorkspace.shared.open(url)
    }
  }

  @objc private func calendarToggled(_ sender: NSButton){
    syncControl()
  }

  @objc private func notificationToggled(_ sender: NSButton){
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