import AppKit
import os

let app = NSApplication.shared
app.setActivationPolicy(.accessory)

//define some consts
let flashWindow: Int = 15
let leadMinutes: Int = 10
let calendarIDs: [String] = loadCalendarIDs() 

//-----------------------------

let hintsListGlobal:[String] = ["Long-press calendar select to open settings","Outlook Calendars and Apple Calendars are not synced, please sign in your Outlook Account from Settings -> Internet Account","You can use shortcuts to quickly select/deselect calendars"]

// initialize components
let appCalendar = calendar(calendarIDList: calendarIDs)
let appSettings = settings()
let appMenu = menu(source: appCalendar, settings :appSettings)
let appBar = bar(source: appCalendar, menu: appMenu.main.frameWork)
let appNotification = notification(source: appCalendar)

let appTicker = ticker(appBar,appMenu,appCalendar,appNotification)

let appLogger = Logger(subsystem: "com.krylinne.headsupv2", category: "general")

startDebug()


//-----------------------------
let appDelegate = delegate(loggerAttach: appLogger)
app.delegate = appDelegate
app.run()