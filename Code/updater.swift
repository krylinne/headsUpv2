import Foundation

final class barUpdater{
  private let barRef: menuBar
  private let DBSource: calendarDB
  private let menuRef: menu
  
  init(barTarget bar: menuBar, menuTarget dropdown: menu, DBSource DB: calendarDB){
    self.barRef = bar
    self.menuRef = dropdown
    self.DBSource = DB
  }
  
  func update(){
    // barRef.computeSetText(computeBarText(nextEvent()))
    barRef.computeSetText(nextEvent())
    barRef.fire()
    menuRef.main.refresh()
  }
  
  func nextEvent() -> eventPeriod?{
    let now = Date()
    for current in DBSource.eventPeriods {
      if now < current.end{
        return current
      }
    }
    return nil
  }
}