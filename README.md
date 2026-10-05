# headsUpv2

A macOS menu bar app that shows your current or upcoming class from Calendar.app.

## Features

- Menu bar label with live countdown ("CS101 — in 15m", "Physics — ends in 45m")
- Progress underline that fills across the event duration
- Flashes red/green approaching event boundaries
- User notifications a configurable number of minutes before class
- Reads directly from EventKit — no separate config file for events
- Runs as a background agent (no Dock icon)

## Requirements

- macOS 14 (Sonoma) or later
- A calendar containing your class schedule

## Build & Install

    ./compile.sh

Installs to `/Applications/headsUpv2.app`. Self-signed, so first launch requires
right-click → Open. Add to Login Items manually via the Settings window.

## Configuration

All configuration is done through the Settings window (click the menu bar label,
then Calendars → Settings). Settings persist to `~/Library/Preferences/com.krylinne.headsupv2.plist`.

## Structure

    code/
      main.swift              — entry point, object wiring
      bar.swift               — menu bar status item, text + color rendering
      calendar.swift          — EventKit wrapper
      config.swift            — UserDefaults-backed settings + refresh fan-out
      delegate.swift          — app lifecycle, launch-at-login, onboarding
      foundationTypes.swift   — value structs
      functions.swift         — free functions
      menu.swift              — main menu + calendar select + hints submenus
      notification.swift      — UNUserNotificationCenter scheduling
      settings.swift          — AppKit settings window
      ticker.swift            — multi-rate timer loop
      startDebug.swift        — stdin debug commands