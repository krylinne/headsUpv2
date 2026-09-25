import AppKit

//start the app
let app = NSApplication.shared
app.setActivationPolicy(.accessory)


//start the dropdown
let dropdown=menu()

//start the bar and the data server
let bar = menuBar(dropdown: dropdown) // also attach the dropdown
let data = calendarDB(calendarName: "Calendar")  // ######################### schema flag

//init the push
let push = updater(barTarget : bar, DBSource : data)

//start ticking
let ticker = masterTick(pushTarget : push, DBTarget : data)

print("headsUp.v2 is starting...")

//now we async to get a terminal entry point
startDebug()

//initiating handhoff
bar.fire()
app.run()