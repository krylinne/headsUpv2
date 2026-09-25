import Foundation

final class updater{
  private let barRef: menuBar
  private let DBSource: calendarDB
  
  init(barTarget bar: menuBar, DBSource DB: calendarDB){
    self.barRef = bar
    self.DBSource = DB
  }
  
  func update(){
    barRef.setText(computeBarText(DBSource.eventPeriods))
    barRef.fire()
  }
}