# headsUpv2

A macOS menu bar app that shows your current or upcoming class from Calendar.app.

## Features

- Menu bar label with the current or next class and a live countdown.
- Progress underline that fills across the current event.
- Menu bar flash near event boundaries.
- User notifications with configurable early-reminder and short-gap skipping.
- EventKit integration — reads directly from Calendar.app.
- AppKit Settings window:
  - Calendar access and Login Item status indicators.
  - Calendar selection.
  - Event aliases, with previous/current/next event name suggestions.
  - Reminder toggle and threshold steppers.
  - Next-class-name and countdown visibility toggles.
- Runs as a background agent (`LSUIElement`), with no Dock icon.

## Requirements

- macOS 14 (Sonoma) or later.
- Xcode command line tools (`swift`, `actool`, `codesign`).
- A calendar containing your class schedule.

## Build & Install

For a compile check:

```sh
swift build -c release
```

To build, sign, install, and launch the app:

```sh
./compile.sh
```

Useful flags:

```sh
./compile.sh --reset    # also reset defaults and Calendar/TCC permissions
./compile.sh --package  # also build headsUpv2.dmg
./compile.sh --reset --package
```

The app is installed to `/Applications/headsUpv2.app`. It is self-signed, so the
first launch may require right-click → Open.

## Permissions

Grant Calendar access and notification access when prompted. To launch at login,
enable `headsUpv2` in System Settings → General → Login Items. The Settings window
also reports Calendar and Login Item status and provides shortcuts to the relevant
System Settings panes.

## Configuration

Open Settings from the menu bar item:

- Click the menu bar label, then choose Calendars → Settings.
- Or open the menu and press `⌘S`.

Settings persist to
`~/Library/Preferences/com.krylinne.headsupv2.plist`.

Calendar access and Login Item status are refreshed by system change notifications
(TCC and Background Task Management), and the title-bar Refresh button can be used
to re-request Calendar access and refresh the status indicators.

## Structure

```text
Code/
  main.swift              entry point, object wiring
  bar.swift               menu bar status item, text, color, progress rendering
  calendar.swift          EventKit wrapper
  config.swift            UserDefaults-backed settings + refresh fan-out
  delegate.swift          app lifecycle, launch-at-login, onboarding
  foundationTypes.swift   value structs
  functions.swift         free functions
  menu.swift              main menu, calendar selection, hints
  notification.swift      UNUserNotificationCenter scheduling
  listEditor.swift        legacy alias list editor
  settings.swift          AppKit settings window and components
  ticker.swift            multi-rate timer loop
  startDebug.swift        stdin debug commands
```
