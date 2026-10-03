import AppKit
import os

let app = NSApplication.shared
app.setActivationPolicy(.accessory)

//load our consts
let appConfig = config()

// initialize components
let appCalendar = calendar(config: appConfig)
let appSettings = settings(config: appConfig, calendar: appCalendar)
let appMenu = menu(source: appCalendar, settings :appSettings, config: appConfig)
let appBar = bar(source: appCalendar, menu: appMenu.main.frameWork, config: appConfig)
let appNotification = notification(source: appCalendar,config: appConfig)

let appTicker = ticker(appBar,appMenu,appCalendar,appNotification)

let appLogger = Logger(subsystem: "com.krylinne.headsupv2", category: "general")

startDebug()


//-----------------------------
let appDelegate = delegate(loggerAttach: appLogger, config: appConfig)
app.delegate = appDelegate
app.run()