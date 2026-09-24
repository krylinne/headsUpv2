import Foundation

final class updater{
  private let barRef: menuBar
  private let DBRef: calendarDB
  
  init(barTarget bar: menuBar, DBTarget DB: calendarDB){
    self.barRef = bar
    self.DBRef = DB
  }
  
  func update(){
    barRef.setText(computeBarText(DBRef.eventPeriods))
    barRef.fire()
  }
}