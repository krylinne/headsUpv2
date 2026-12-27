import EventKit

final class calendar{
  let store = EKEventStore()
  weak var configRef: config!
  private var storeObserver: NSObjectProtocol?
  private(set) var eventPeriods: [eventPeriod] = []
  var futurePeriods: [eventPeriod]{
    let now = Date()
    return eventPeriods.filter { $0.end >= now }
  }
  private(set) var eventAllDays: [eventAllDay] = []

  var calendarIDListAll: [String] = []

  func refreshCalendarIDListAll(){
    calendarIDListAll = []
    for current in store.calendars(for: .event){
      calendarIDListAll.append(current.calendarIdentifier)
    }
  }

  var calendarIDNameDictionary: [String:String] = [:]

  private var componentRefresh: [() -> Void] = []

  func addRefresh(_ closure: @escaping () -> Void){
    componentRefresh.append(closure)
  }

  func refreshCalendarIDNameDictionary(){
    calendarIDNameDictionary = Dictionary(
      store.calendars(for: .event).map { closureCalendar in (closureCalendar.calendarIdentifier, closureCalendar.title) },
      uniquingKeysWith: { _, new in new }
    )
  }


  private var lastAuthorizationRequest: (granted: Bool, raw: EKAuthorizationStatus)?
  private var lastObservedAuthorizationStatus: EKAuthorizationStatus?

  var authorized: Bool{
    let raw = EKEventStore.authorizationStatus(for: EKEntityType.event)
    if raw != lastObservedAuthorizationStatus {
      lastObservedAuthorizationStatus = raw
      lastAuthorizationRequest = nil
    }
    if let last = lastAuthorizationRequest, last.raw == raw {
      return last.granted
    }
    return raw == .fullAccess
  }

  init(config: config){
    configRef = config
    config.addRefresh { [weak self] in
      self?.refresh()
    }
    requestAccess()
    refresh()

    storeObserver = NotificationCenter.default.addObserver(
        forName: .EKEventStoreChanged,
        object: store,
        queue: .main
    ) { [weak self] _ in
        self?.refresh()
    }
  }

  func requestAccess(){
    let raw = EKEventStore.authorizationStatus(for: EKEntityType.event)
    store.requestFullAccessToEvents { [weak self] granted, error in
      errorHandle(granted, error)
      DispatchQueue.main.async {
        guard let self else { return }
        self.lastAuthorizationRequest = (granted, raw)
        if granted {
          self.store.reset()
        }
        self.configRef?.refresh()
      }
    }
  }

  func refresh(){
    //so we have auth
    guard authorized else {
      eventPeriods = []
      eventAllDays = []
      return
    }

    //lets refresh our lists!
    refreshCalendarIDListAll()
    refreshCalendarIDNameDictionary()

    //find our date
    let now: Date = Date()

    //our search list(after confirming it exists in device calendar)
    var searchScope: [EKCalendar] = []
    searchScope = verifiedCalendars(allCalendars: store.calendars(for: EKEntityType.event), searchCalendars: configRef.calendarIDs)

    let raw = assembleEvents(now, searchScope, store)

    //time to move stuff in
    writeEvents(periodList : &eventPeriods, allDayList: &eventAllDays, eventList: raw, configRef: configRef)

    for closure in componentRefresh{
      closure()
    }
  }

  func nextEvent() -> eventPeriod?{
    let now = Date()
    for current in eventPeriods {
      if now < current.end{
        return current
      }
    }
    return nil
  }

  func prevEvent() -> eventPeriod?{
    let now = Date()
    for current in eventPeriods.reversed() {
      if now > current.start{
        return current
      }
    }
    return nil
  }

  func signatureEvents() -> String{
    var signature: String = ""

    for allDay in eventAllDays{
      signature += "A|\(allDay.displayName)|\(allDay.date.timeIntervalSince1970);"
    }
    for period in eventPeriods{
      signature += "PS|\(period.displayName)|\(period.start.timeIntervalSince1970);"
      signature += "PE|\(period.displayName)|\(period.end.timeIntervalSince1970)"
    }

    let next = nextEvent()
    signature += "N|\(next?.ID ?? "_")|\(next?.start.timeIntervalSince1970 ?? 0);"

    let prev = prevEvent()
    signature += "P|\(prev?.ID ?? "_")|\(prev?.start.timeIntervalSince1970 ?? 0)"

    return signature
  }

  func signatureCalendars() -> String{
    var signature: String = ""

    for appCalendar in configRef.calendarIDs{
      signature += "AC|\(appCalendar);"
    }
    for systemCalendar in store.calendars(for: .event){
      signature += "SC|\(systemCalendar.calendarIdentifier);"
    }

    return signature
  }
}