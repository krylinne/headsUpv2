import AppKit

let app = NSApplication.shared
app.setActivationPolicy(.accessory)

//create the DB first
let calendars: [String] = ["C2121C8D-5977-404D-8C09-C4015662B640","62B4A906-3A3B-46EF-A1E2-8A2083716244","456C0193-D518-4184-B22D-8A5CB1B76872"]
let data = calendarDB(calendarIDList: calendars)

//start the bar
let bar = menuBar()

//init the push
let push = updater(barTarget: bar, DBSource: data)

//start ticking
let ticker = masterTick(pushTarget: push, DBTarget: data)

print("headsUpv2 is starting...")

startDebug()

data.refresh()
bar.fire()
app.run()