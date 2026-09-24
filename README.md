# headsUpv2

A macOS menu bar app that shows your current or upcoming class from Calendar.app.

## Features

- Menu bar text with a live countdown ("CS101 — in 15m", "Physics — ends in 45m")
- Reads directly from EventKit — no separate config file for events
- Runs as a background agent (no dock icon)
- Refresh every second, render every 100 ms for a smooth countdown

## Requirements

- macOS 14 (Sonoma) or later
- A calendar containing your class schedule

## Build & Run

    swift run

## Package as a .app

    ./build-app.sh
    open headsUpv2.app

Quit with:

    pkill headsUpv2

## Configuration

Edit `code/main.swift` and set the calendar name:

    let data = calendarDB(calendarName: "Calendar")

Use the exact calendar name from Calendar.app's left sidebar. If no calendar
matches, no events are queried.

## Structure

    code/
      main.swift             — entry point, object wiring
      bar.swift              — menu bar status item, text + color rendering
      calendar.swift         — EventKit wrapper, event fetching
      foundationTypes.swift  — event structs
      functions.swift        — free functions (sort, format, bar text)
      tick.swift             — two-rate ticker: 1 Hz data, 10 Hz render
      updater.swift          — bridges calendarDB → menuBar
      startDebug.swift       — background stdin loop for debug commands