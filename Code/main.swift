import AppKit

let app = NSApplication.shared
app.setActivationPolicy(.accessory)

//define some consts
let flashWindow: Int = 15

// initialize components
let calendarIDs: [String] = []
let appCalendar = calendar(calendarIDList: calendarIDs)
let appMenu = menu(source: appCalendar)
let appBar = bar(source: appCalendar, menu: appMenu.main.frameWork)

let ticker = appTicker(appBar,appMenu,appCalendar)
ticker.tick()

print("headsUpv2 is starting...")
startDebug()

appCalendar.refresh()
appBar.fire()
app.run()