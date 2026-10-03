import AppKit

func loadCalendarIDs() -> [String]{
  return UserDefaults.standard.stringArray(forKey: "calendarIDs") ?? []
}

func saveCalendarIDs(_ ids: [String]){
  UserDefaults.standard.set(ids, forKey: "calendarIDs")
}