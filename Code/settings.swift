import AppKit
import SwiftUI

final class settings{
  private var window: NSWindow?
  private let configRef: config
  private let calendarRef: calendar

  init(config: config, calendar: calendar){
    self.configRef = config
    self.calendarRef = calendar
  }

  func show(){
    if window == nil {
      let hosting = NSHostingController(rootView: SettingsView(config: configRef, calendar: calendarRef))
      let w = NSWindow(contentViewController: hosting)
      w.title = "headsUpv2 Settings"
      w.styleMask = [.titled, .closable]
      w.isReleasedWhenClosed = false
      w.setContentSize(NSSize(width: 380, height: 480))
      w.center()
      window = w
    }
    NSApp.activate(ignoringOtherApps: true)
    window?.makeKeyAndOrderFront(nil)
  }
}

struct SettingsView: View{
  let config: config
  let calendar: calendar

  var body: some View{
    VStack(alignment: .leading, spacing: 16){
      accountSection
      Divider()
      calendarsSection
      Divider()
      reminderSection
    }
    .padding(20)
    .frame(width: 380)
  }

  private var accountSection: some View{
    VStack(alignment: .leading, spacing: 6){
      Text("School Account").font(.headline)
      Text("Outlook calendars sync through macOS Internet Accounts. Sign in there once and the school calendar appears automatically.")
        .font(.caption)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
      Button("Open Internet Accounts"){
        if let url = URL(string: "x-apple.systempreferences:com.apple.preferences.internetaccounts"){
          NSWorkspace.shared.open(url)
        }
      }
    }
  }

  private var calendarsSection: some View{
    VStack(alignment: .leading, spacing: 6){
      Text("Calendars").font(.headline)
      ForEach(calendar.store.sources, id: \.sourceIdentifier){ source in
        let cals = source.calendars(for: .event)
          .sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
        if !cals.isEmpty {
          Text(source.title)
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .padding(.top, 4)
          ForEach(cals, id: \.calendarIdentifier){ cal in
            Toggle(cal.title, isOn: Binding(
              get: { calendar.getIDs().contains(cal.calendarIdentifier) },
              set: { newValue in
                if newValue {
                  calendar.useID(cal.calendarIdentifier)
                } else {
                  calendar.removeID(cal.calendarIdentifier)
                }
              }
            ))
          }
        }
      }
    }
  }

  private var reminderSection: some View{
    VStack(alignment: .leading, spacing: 6){
      Text("Reminders").font(.headline)
      Toggle("Remind me before class", isOn: Binding(
        get: { config.notificationEnabled },
        set: { config.setNotificationEnabled($0) }
      ))
      Stepper("Remind me \(config.clampThreshold) minutes early",
              value: Binding(
                get: { config.clampThreshold },
                set: { config.setClampThreshold($0) }
              ),
              in: 1...30)
        .disabled(!config.notificationEnabled)
    }
  }
}