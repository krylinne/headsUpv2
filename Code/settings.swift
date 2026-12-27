import AppKit
import EventKit
import ServiceManagement
import notify

final class FlippedView: NSView {
  override var isFlipped: Bool { true }
}

class NSNumberedStepper: NSStepper {
  private let numberLabel = NSTextField(labelWithString: "0")
  private let labelSpacing: CGFloat = 4

  override init(frame frameRect: NSRect) {
    super.init(frame: frameRect)
    setup()
  }

  required init?(coder: NSCoder) {
    super.init(coder: coder)
    setup()
  }

  private func setup() {
    numberLabel.isEditable = false
    numberLabel.isSelectable = false
    numberLabel.isBezeled = false
    numberLabel.drawsBackground = false
    numberLabel.alignment = .right
    numberLabel.font = .monospacedDigitSystemFont(
      ofSize: NSFont.systemFontSize,
      weight: .regular
    )
    addSubview(numberLabel)
    updateNumberLabel()
  }

  override var integerValue: Int {
    didSet {
      updateNumberLabel()
    }
  }

  override var intrinsicContentSize: NSSize {
    let base = super.intrinsicContentSize
    let labelSize = numberLabel.intrinsicContentSize
    return NSSize(
      width: labelSize.width + labelSpacing + base.width,
      height: max(base.height, labelSize.height)
    )
  }

  override func layout() {
    super.layout()
    let labelSize = numberLabel.intrinsicContentSize
    let arrowWidth = super.intrinsicContentSize.width
    numberLabel.frame = NSRect(
      x: 0,
      y: (bounds.height - labelSize.height) / 2,
      width: max(0, bounds.width - arrowWidth - labelSpacing),
      height: labelSize.height
    )
  }

  override func draw(_ dirtyRect: NSRect) {
    let arrowWidth = super.intrinsicContentSize.width
    let arrowRect = NSRect(
      x: bounds.width - arrowWidth,
      y: 0,
      width: arrowWidth,
      height: bounds.height
    )
    cell?.draw(withFrame: arrowRect, in: self)
  }

  override func sendAction(_ action: Selector?, to target: Any?) -> Bool {
    updateNumberLabel()
    return super.sendAction(action, to: target)
  }

  private func updateNumberLabel() {
    numberLabel.stringValue = "\(integerValue)"
    invalidateIntrinsicContentSize()
    needsLayout = true
  }
}

class settings: refreshComponent {
  private var window: NSWindow?
  weak var configRef: config!
  weak var calendarRef: calendar!
  private var statusObservers: [NSObjectProtocol] = []
  private var tccNotifyToken: Int32 = 0

  init(config: config, calendar: calendar) {
    self.configRef = config
    self.calendarRef = calendar
    super.init(config)
    observeStatusNotifications()

    let tempWindow = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 440, height: 600),
      styleMask: [.titled, .closable, .resizable],
      backing: .buffered,
      defer: false
    )

    tempWindow.title = "headsUpv2 Settings"
    tempWindow.isReleasedWhenClosed = false
    tempWindow.minSize = NSSize(width: 440, height: 320)
    tempWindow.setContentSize(NSSize(width: 440, height: 600))
    tempWindow.center()

    let root = NSView()
    root.translatesAutoresizingMaskIntoConstraints = false
    tempWindow.contentView = root

    let scroll = NSScrollView()
    scroll.translatesAutoresizingMaskIntoConstraints = false
    scroll.hasVerticalScroller = true
    scroll.drawsBackground = false
    root.addSubview(scroll)

    NSLayoutConstraint.activate([
      scroll.topAnchor.constraint(equalTo: root.topAnchor),
      scroll.leadingAnchor.constraint(equalTo: root.leadingAnchor),
      scroll.trailingAnchor.constraint(equalTo: root.trailingAnchor),
      scroll.bottomAnchor.constraint(equalTo: root.bottomAnchor),
    ])

    let stack = settingsStack(self)
    stack.framework.translatesAutoresizingMaskIntoConstraints = false

    let document = FlippedView()
    document.translatesAutoresizingMaskIntoConstraints = false
    document.addSubview(stack.framework)
    scroll.documentView = document

    NSLayoutConstraint.activate([
      stack.framework.topAnchor.constraint(equalTo: document.topAnchor),
      stack.framework.leadingAnchor.constraint(equalTo: document.leadingAnchor),
      stack.framework.trailingAnchor.constraint(equalTo: document.trailingAnchor),
      stack.framework.bottomAnchor.constraint(equalTo: document.bottomAnchor),
      document.widthAnchor.constraint(equalTo: scroll.contentView.widthAnchor),
    ])

    self.window = tempWindow
    refresh()
  }

  private func observeStatusNotifications() {
    _ = notify_register_dispatch(
      "com.apple.tcc.access.changed",
      &tccNotifyToken,
      .main
    ) { [weak self] _ in
      guard let self else { return }
      self.calendarRef?.requestAccess()
      self.refresh()
    }

    let center = DistributedNotificationCenter.default()
    let names = [
      "com.apple.private.BackgroundItemsChangeNotification",
      "com.apple.private.backgroundtaskmanagement.user-data-changed"
    ]
    for name in names {
      statusObservers.append(
        center.addObserver(
          forName: Notification.Name(name),
          object: nil,
          queue: .main
        ) { [weak self] _ in
          self?.refresh()
        }
      )
    }
  }

  deinit {
    if tccNotifyToken != 0 {
      notify_cancel(tccNotifyToken)
    }
    statusObservers.forEach {
      DistributedNotificationCenter.default().removeObserver($0)
    }
  }

  func show() {
    NSApp.activate(ignoringOtherApps: true)
    window?.makeKeyAndOrderFront(nil)
  }
}

class settingsStack: refreshComponent {
  let framework = NSStackView()

  init(_ parent: settings) {
    super.init(parent)

    framework.orientation = .vertical
    framework.alignment = .leading
    framework.spacing = 12
    framework.edgeInsets = NSEdgeInsets(top: 20, left: 20, bottom: 20, right: 20)
    framework.translatesAutoresizingMaskIntoConstraints = false

    let title = settingsTitle(self)
    framework.addArrangedSubview(title.framework)

    let separator = settingsSeparator(self)
    framework.addArrangedSubview(separator.framework)

    let general = settingsHeader(self, "General", 1)
    framework.addArrangedSubview(general.framework)

    let calendarAccess = settingsStatus(self, "Calendar Access", settingsStatus.checkCalendarAuthorization)
    framework.addArrangedSubview(calendarAccess.framework)

    let loginItem = settingsStatus(self, "Login Item", settingsStatus.checkLoginItem)
    framework.addArrangedSubview(loginItem.framework)

    let schoolAccounts = settingsButton(self, "School Accounts", "Open",settingsButton.openSchoolAccounts)
    framework.addArrangedSubview(schoolAccounts.framework)

    let separator2 = settingsSeparator(self)
    framework.addArrangedSubview(separator2.framework)

    let calendars = settingsHeader(self, "Calendars", 1)
    framework.addArrangedSubview(calendars.framework)

    let calendarList = settingsCalendarList(self)
    framework.addArrangedSubview(calendarList.framework)

    let separator3 = settingsSeparator(self)
    framework.addArrangedSubview(separator3.framework)

    let aliases = settingsHeader(self, "Aliases", 1)
    framework.addArrangedSubview(aliases.framework)

    let aliasTable = settingsAliasTable(self)
    framework.addArrangedSubview(aliasTable.framework)

    let separator4 = settingsSeparator(self)
    framework.addArrangedSubview(separator4.framework)

    let reminders = settingsHeader(self, "Reminders", 1)
    framework.addArrangedSubview(reminders.framework)

    let remindersEnableSwitch = settingsSwitch(self, "Enable reminders")
    framework.addArrangedSubview(remindersEnableSwitch.framework)

    let remindersClampStepper = settingsStepper(self, "clampStepper", "Remind me", "minutes early")
    framework.addArrangedSubview(remindersClampStepper.framework)

    let remindersSkipStepper = settingsStepper(self, "skipStepper", "Skip events less than", "minutes apart")
    framework.addArrangedSubview(remindersSkipStepper.framework)

    let separator5 = settingsSeparator(self)
    framework.addArrangedSubview(separator5.framework)

    let visibility = settingsHeader(self, "Visibility", 1)
    framework.addArrangedSubview(visibility.framework)

    let nameVisible = settingsSwitch(self, "Enable name of class in menu bar")
    framework.addArrangedSubview(nameVisible.framework)


    let countdownVisible = settingsSwitch(self, "Enable countdown in menubar")
    framework.addArrangedSubview(countdownVisible.framework)

  }
}

class settingsStepper: refreshComponent{
  let framework = NSStackView()
  let label1: NSTextField
  let label2: NSTextField
  let stepper: NSNumberedStepper
  let configRef: config?
  var writeStepperRef: ((_:Int) -> Void)?
  var getStepperRef: (() -> Int)?

  init(_ parent: settingsStack, _ template: String, _ primary: String, _ secondary: String){
    label1 = NSTextField(labelWithString: primary)
    label2 = NSTextField(labelWithString: secondary)
    stepper = NSNumberedStepper()

    let settingsRef = parent.parent as? settings
    configRef = settingsRef?.configRef

    super.init(parent)

    switch template{
      case "clampStepper":
        writeStepperRef = writeClampThreshold
        getStepperRef = getClampThreshold
      case "skipStepper":
        writeStepperRef = writeSkipThreshold
        getStepperRef = getSkipThreshold
      default:
        writeStepperRef = nil
        getStepperRef = nil
    }

    stepper.integerValue = getStepperRef?() ?? 0

    stepper.target = self
    stepper.action = #selector(write(_:))

    stepper.minValue = 0
    stepper.increment = 1
    stepper.autorepeat = true

    framework.orientation = .horizontal
    framework.alignment = .centerY
    framework.spacing = 8
    framework.addArrangedSubview(label1)
    framework.addArrangedSubview(stepper)
    framework.addArrangedSubview(label2)

  }

  @objc func write(_ sender: NSStepper){
    writeStepperRef?(sender.integerValue)
  }

  func writeClampThreshold(_ stepperState: Int){
    configRef?.setClampThreshold(stepperState)
  }

  func getClampThreshold() -> Int{
    return configRef?.clampThreshold ?? 0
  }

  func writeSkipThreshold(_ stepperState: Int){
    configRef?.setSkipThreshold(stepperState)
  }

  func getSkipThreshold() -> Int{
    return configRef?.skipThreshold ?? 0
  }

  override func refreshSelf(){
    stepper.integerValue = getStepperRef?() ?? 0
  }
}

class settingsSwitch: refreshComponent{
  let framework = NSStackView()
  let label: NSTextField
  let toggle: NSSwitch
  let configRef: config?
  var writeToggleRef: ((_:Bool) -> Void)?
  var getToggleRef: (() -> Bool)?

  init(_ parent: settingsStack, _ title: String){
    label = NSTextField(labelWithString: title)
    toggle = NSSwitch()

    let settingsRef = parent.parent as? settings
    configRef = settingsRef?.configRef

    super.init(parent)

    switch title{
      case "Enable reminders":
        writeToggleRef = writeNotificationEnabled
        getToggleRef = getNotificationEnabled
      case "Enable name of class in menu bar":
        writeToggleRef = writeNextClassNameVisible
        getToggleRef = getNextClassNameVisible
      case "Enable countdown in menubar":
        writeToggleRef = writeCountDownVisible
        getToggleRef = getCountDownVisible
      default:
        writeToggleRef = nil
        getToggleRef = nil
    }

    toggle.state = (getToggleRef?() ?? false) ? .on : .off

    toggle.target = self
    toggle.action = #selector(write(_:))

    framework.orientation = .horizontal
    framework.alignment = .centerY
    framework.spacing = 8
    framework.distribution = .equalSpacing
    framework.translatesAutoresizingMaskIntoConstraints = false
    framework.addArrangedSubview(label)
    framework.addArrangedSubview(toggle)
    framework.widthAnchor.constraint(equalToConstant: 400).isActive = true

  }

  @objc func write(_ sender: NSSwitch){
    writeToggleRef?(sender.state == .on)
  }

  func writeNotificationEnabled(_ toggleState: Bool){
    configRef?.setNotificationEnabled(toggleState)
  }

  func getNotificationEnabled() -> Bool{
    return configRef?.notificationEnabled ?? false
  }

  func writeNextClassNameVisible(_ toggleState: Bool){
    configRef?.setNextClassNameVisible(toggleState)
  }

  func getNextClassNameVisible() -> Bool{
    return configRef?.nextClassNameVisible ?? false
  }

  func writeCountDownVisible(_ toggleState: Bool){
    configRef?.setCountDownVisible(toggleState)
  }

  func getCountDownVisible() -> Bool{
    return configRef?.countDownVisible ?? false
  }

  override func refreshSelf(){
    toggle.state = (getToggleRef?() ?? false) ? .on : .off
  }
}

class settingsTitle: refreshComponent {
  let framework = NSStackView()
  let title: NSTextField
  let refresh: NSButton

  init(_ parent: settingsStack) {
    title = NSTextField(labelWithString: "Settings")
    title.font = .boldSystemFont(ofSize: NSFont.systemFontSize + 3)

    refresh = NSButton()

    super.init(parent)

    refresh.title = "Refresh"
    refresh.target = self
    refresh.action = #selector(refreshClicked(_:))

    framework.orientation = .horizontal
    framework.alignment = .centerY
    framework.spacing = 8
    framework.distribution = .equalSpacing
    framework.translatesAutoresizingMaskIntoConstraints = false
    framework.addArrangedSubview(title)
    framework.addArrangedSubview(refresh)
    framework.widthAnchor.constraint(equalToConstant: 400).isActive = true
  }

  @objc private func refreshClicked(_ sender: NSButton) {
    guard let settingsRef = parent?.parent as? settings else { return }
    settingsRef.calendarRef?.requestAccess()
    settingsRef.refresh()
  }
}

class settingsHeader: refreshComponent {
  let framework: NSTextField

  init(_ parent: settingsStack, _ title: String, _ size: CGFloat = 0) {
    framework = NSTextField(labelWithString: title)
    framework.font = .boldSystemFont(ofSize: NSFont.systemFontSize + size)
    super.init(parent)
  }
}

class settingsSeparator: refreshComponent {
  let framework: NSBox

  init(_ parent: settingsStack) {
    let separator = NSBox()
    separator.boxType = .separator
    separator.translatesAutoresizingMaskIntoConstraints = false
    separator.widthAnchor.constraint(equalToConstant: 400).isActive = true
    self.framework = separator
    super.init(parent)
  }
}

class settingsStatus: refreshComponent {
  let framework = NSStackView()
  let dot = NSTextField(labelWithString: "●")
  let label: NSButton
  var clickActionRef: (() -> Void)?
  let checkStatusRef: () -> Bool

  init(_ parent: settingsStack, _ title: String, _ check: @escaping () -> Bool) {
    label = NSButton()
    label.title = title
    checkStatusRef = check

    super.init(parent)

    label.target = self
    label.action = #selector(clickAction)
    switch title {
      case "Login Item":
          clickActionRef = Self.openLoginItems
      case "Calendar Access":
          clickActionRef = Self.openCalendarAccess
      default:
          clickActionRef = nil
    }

    dot.font = .systemFont(ofSize: NSFont.systemFontSize)
    dot.textColor = .systemRed

    framework.orientation = .horizontal
    framework.alignment = .centerY
    framework.spacing = 8
    framework.addArrangedSubview(label)
    framework.addArrangedSubview(dot)
  }

  override func refreshSelf(){
    if checkStatusRef() {
      dot.textColor = .systemGreen
    }
    else{
      dot.textColor = .systemRed
    }
  }

  static func checkLoginItem() -> Bool{
    return SMAppService.mainApp.status == .enabled
  }

  static func checkCalendarAuthorization() -> Bool{
    return appCalendar.authorized
  }

  @objc func clickAction(){
    clickActionRef?()
  }

  static func openLoginItems(){
    if let url = URL(string: "x-apple.systempreferences:com.apple.LoginItems-Settings.extension") {
      NSWorkspace.shared.open(url)
    }
  }

  static func openCalendarAccess(){
    if let url = URL(string: "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_Calendars") {
      NSWorkspace.shared.open(url)
    }
  }
}

class settingsButton: refreshComponent {
  let framework = NSStackView()
  let button = NSButton()
  var clickActionRef: (() -> Void)?

  init(_ parent: settingsStack, _ primaryTitle: String, _ secondaryTitle: String, _ clickActionIn: (() -> Void)? = nil) {
    super.init(parent)

    let label = NSTextField(labelWithString: primaryTitle)
    label.font = .boldSystemFont(ofSize: NSFont.systemFontSize)
    button.title = secondaryTitle
    button.target = self
    button.action = #selector(clickAction)
    clickActionRef = clickActionIn

    framework.orientation = .horizontal
    framework.alignment = .centerY
    framework.spacing = 8
    framework.addArrangedSubview(label)
    framework.addArrangedSubview(button)
  }

  static func openSchoolAccounts(){
    if let url = URL(string: "x-apple.systempreferences:com.apple.preferences.internetaccounts") {
      NSWorkspace.shared.open(url)
    }
  }

  @objc func clickAction(){
    clickActionRef?()
  }
}

class settingsCalendarList: refreshComponent {
  let framework = NSStackView()
  private weak var calendarRef: calendar!
  private weak var configRef: config!

  private let calendarSelection: [Bool] = []

  init(_ parent: settingsStack) {
    super.init(parent)
    let settingsRef = parent.parent as? settings

    self.calendarRef = settingsRef?.calendarRef
    self.configRef = settingsRef?.configRef

    framework.orientation = .vertical
    framework.alignment = .leading
    framework.spacing = 6

    calendarRef.addRefresh { [weak self] in
      self?.refreshSelf()
    }
    calendarRef.refresh()
  }

  override func refreshSelf(){
    redraw()
  }

  func clear(){
    framework.arrangedSubviews.forEach{ view in
      framework.removeArrangedSubview(view)
      view.removeFromSuperview()
    }
  }

  func redraw(){
    clear()
    for currentCalendar in calendarRef.calendarIDListAll{
      framework.addArrangedSubview(settingsCalendarListRow(self,currentCalendar).framework)
    }
  }

  class settingsCalendarListRow: refreshComponent{
    let framework: NSStackView
    let ID: String
    let label: NSTextField
    let checkbox: NSButton

    init(_ parent: settingsCalendarList, _ CalendarID: String){
      ID = CalendarID
      let name = parent.calendarRef.calendarIDNameDictionary[ID] ?? "No Name"
      label = NSTextField(labelWithString: name)
      checkbox = NSButton(checkboxWithTitle: "", target: nil, action: nil)

      let tempFramework = NSStackView(views: [label, checkbox])
      tempFramework.orientation = .horizontal
      tempFramework.alignment = .centerY
      tempFramework.spacing = 8
      framework = tempFramework
      super.init(parent)

      checkbox.target = self
      checkbox.action = #selector(toggle)
      checkbox.state = parent.configRef.calendarIDs.contains(ID) ? .on : .off
    }

    @objc func toggle(){
      let parentList = parent as? settingsCalendarList
      if(checkbox.state == .on){
        parentList?.configRef.useID(ID)
      }
      else{
        parentList?.configRef.removeID(ID)
      }
    }
  }
}

class settingsAliasTable: refreshComponent, NSTableViewDataSource, NSTableViewDelegate {
  let framework = NSStackView()
  private let scroll = NSScrollView()
  private let table = NSTableView()
  let nameColumn: NSTableColumn
  let aliasColumn: NSTableColumn
  let configRef: config?
  let calendarRef: calendar?
  private var lastEventNames: [String] = []

  init(_ parent: settingsStack) {
    nameColumn = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("name"))
    nameColumn.title = "Event"
    nameColumn.width = 200

    aliasColumn = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("alias"))
    aliasColumn.title = "Alias"
    aliasColumn.width = 200

    let settingsRef = parent.parent as? settings
    configRef = settingsRef?.configRef
    calendarRef = settingsRef?.calendarRef
    super.init(parent)
    lastEventNames = eventNames()

    table.addTableColumn(nameColumn)
    table.addTableColumn(aliasColumn)
    table.headerView = NSTableHeaderView()
    table.style = .plain
    table.rowHeight = 22
    table.intercellSpacing = NSSize(width: 0, height: 0)
    table.usesAlternatingRowBackgroundColors = true
    table.allowsColumnReordering = false
    table.allowsColumnResizing = false
    table.columnAutoresizingStyle = .lastColumnOnlyAutoresizingStyle
    table.focusRingType = .none
    table.dataSource = self
    table.delegate = self

    scroll.translatesAutoresizingMaskIntoConstraints = false
    scroll.hasVerticalScroller = true
    scroll.autohidesScrollers = true
    scroll.borderType = .noBorder
    scroll.drawsBackground = false
    scroll.documentView = table
    scroll.widthAnchor.constraint(equalToConstant: 400).isActive = true
    scroll.heightAnchor.constraint(equalToConstant: 160).isActive = true

    let plusMinus = NSSegmentedControl()
    plusMinus.segmentCount = 2
    plusMinus.setImage(
      NSImage(systemSymbolName: "minus", accessibilityDescription: "Delete alias")!,
      forSegment: 0
    )
    plusMinus.setImage(
      NSImage(systemSymbolName: "plus", accessibilityDescription: "Add alias")!,
      forSegment: 1
    )
    plusMinus.trackingMode = .momentary
    plusMinus.segmentStyle = .smallSquare
    plusMinus.target = self
    plusMinus.action = #selector(plusMinusClicked(_:))

    framework.orientation = .vertical
    framework.alignment = .leading
    framework.spacing = 6
    framework.translatesAutoresizingMaskIntoConstraints = false
    framework.addArrangedSubview(scroll)
    framework.addArrangedSubview(plusMinus)

    calendarRef?.addRefresh { [weak self] in
      guard let self else { return }
      let names = self.eventNames()
      if names != self.lastEventNames {
        self.lastEventNames = names
        self.table.reloadData()
      }
    }
  }

  func numberOfRows(in tableView: NSTableView) -> Int {
    return configRef?.eventAliasDict.count ?? 0
  }

  private func eventNames() -> [String] {
    guard let calendarRef else { return [] }

    var names: [String] = []
    if let next = calendarRef.nextEvent() {
      names.append(next.name)
    }
    if let prev = calendarRef.prevEvent(), !names.contains(prev.name) {
      names.append(prev.name)
    }
    return names
  }

  func tableView(
    _ tableView: NSTableView,
    viewFor column: NSTableColumn?,
    row: Int
  ) -> NSView? {
    guard let configRef, row < configRef.eventAliasDict.count else { return nil }

    let entry = configRef.eventAliasDict[
      configRef.eventAliasDict.index(configRef.eventAliasDict.startIndex, offsetBy: row)
    ]

    if column?.identifier == NSUserInterfaceItemIdentifier("name") {
      let cell = NSTableCellView()
      let combo = NSComboBox()
      combo.controlSize = .small
      combo.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
      combo.isEditable = true
      combo.completes = true
      combo.numberOfVisibleItems = 8
      combo.hasVerticalScroller = true
      combo.translatesAutoresizingMaskIntoConstraints = false

      let names = eventNames()

      combo.addItems(withObjectValues: names)
      combo.selectItem(withObjectValue: entry.key)
      combo.stringValue = entry.key

      combo.identifier = NSUserInterfaceItemIdentifier(entry.key)
      combo.target = self
      combo.action = #selector(nameEdited(_:))
      combo.cell?.sendsActionOnEndEditing = true

      cell.addSubview(combo)
      NSLayoutConstraint.activate([
        combo.leadingAnchor.constraint(equalTo: cell.leadingAnchor),
        combo.trailingAnchor.constraint(equalTo: cell.trailingAnchor),
        combo.centerYAnchor.constraint(equalTo: cell.centerYAnchor),
      ])
      return cell
    }

    let cell = NSTableCellView()
    let field = NSTextField(string: entry.value)
    field.isEditable = true
    field.isBezeled = false
    field.drawsBackground = false
    field.focusRingType = .none
    field.lineBreakMode = .byTruncatingTail
    field.translatesAutoresizingMaskIntoConstraints = false
    field.identifier = NSUserInterfaceItemIdentifier(entry.key)
    field.target = self
    field.action = #selector(updateAlias(_:))
    (field.cell as? NSTextFieldCell)?.sendsActionOnEndEditing = true

    cell.addSubview(field)
    cell.textField = field
    NSLayoutConstraint.activate([
      field.leadingAnchor.constraint(equalTo: cell.leadingAnchor),
      field.trailingAnchor.constraint(equalTo: cell.trailingAnchor),
      field.centerYAnchor.constraint(equalTo: cell.centerYAnchor),
    ])

    return cell
  }

  @objc private func nameEdited(_ sender: NSComboBox){
    guard let configRef, let oldKey = sender.identifier?.rawValue else { return }
    let newKey = sender.stringValue

    guard !newKey.isEmpty else {
      sender.stringValue = oldKey
      return
    }

    guard newKey == oldKey || configRef.eventAliasDict[newKey] == nil else {
      NSSound.beep()
      sender.stringValue = oldKey
      return
    }

    configRef.renameAlias(oldKey, to: newKey)
    sender.identifier = NSUserInterfaceItemIdentifier(newKey)
    table.reloadData()
  }

  @objc private func updateAlias(_ sender: NSTextField){
    guard let configRef, let key = sender.identifier?.rawValue else { return }
    configRef.setAlias(key, sender.stringValue)
  }

  @objc private func plusMinusClicked(_ sender: NSSegmentedControl){
    if sender.selectedSegment == 0 {
      removeAlias()
    }
    else {
      addAlias()
    }
  }

  private func addAlias(){
    guard let configRef else { return }

    var name = "New Event"
    var suffix = 2
    while configRef.eventAliasDict[name] != nil {
      name = "New Event \(suffix)"
      suffix += 1
    }

    configRef.setAlias(name, "")
    table.reloadData()

    if let row = Array(configRef.eventAliasDict.keys).firstIndex(of: name) {
      table.selectRowIndexes(IndexSet(integer: row), byExtendingSelection: false)
      table.scrollRowToVisible(row)
    }
  }

  private func removeAlias(){
    guard let configRef else { return }

    let row = table.selectedRow
    guard row >= 0, row < configRef.eventAliasDict.count else {
      NSSound.beep()
      return
    }

    let entry = configRef.eventAliasDict[
      configRef.eventAliasDict.index(configRef.eventAliasDict.startIndex, offsetBy: row)
    ]

    configRef.setAlias(entry.key, nil)
    table.reloadData()
  }
}

class refreshComponent:NSObject {
  var children: [refreshComponent] = []
  var parent: refreshComponent?

  init(_ parent: refreshComponent? = nil) {
    super.init()
    parent?.addChild(self)
    self.parent = parent
  }

  func addChild(_ child: refreshComponent) {
    children.append(child)
    child.parent = self
  }

  final func refresh() {
    for child in children {
      child.refresh()
    }
    refreshSelf()
  }

  func refreshSelf() {}
}
