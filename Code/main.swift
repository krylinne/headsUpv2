import AppKit

let app = NSApplication.shared
app.setActivationPolicy(.accessory)

//define some consts
let flashWindow: Int = 15
let leadMinutes: Int = 10
let calendarIDs: [String] = []

// initialize components
let appCalendar = calendar(calendarIDList: calendarIDs)
let appMenu = menu(source: appCalendar)
let appBar = bar(source: appCalendar, menu: appMenu.main.frameWork)
let appNotification = notification(source: appCalendar)

let appTicker = ticker(appBar,appMenu,appCalendar,appNotification)

startDebug()

app.run()