import Foundation

class masterTick{
  private let pushRef: barUpdater
  private let DBRef: calendarDB
  var pushTicker: Timer?
  var DBTicker: Timer?
  
  init(pushTarget push: barUpdater, DBTarget DB: calendarDB){
    self.pushRef = push
    self.DBRef = DB
    tick()
  }
  
  func tick(){
    if(pushTicker == nil){
      pushTicker = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true){ [weak self] _ in
        guard let self = self else { return }
        self.pushRef.update()
      }
    }
    if(DBTicker == nil){
      DBTicker = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true){ [weak self] _ in
        guard let self = self else { return }
        self.DBRef.refresh()
      }
    }
  }
  
  func stop(){
    pushTicker?.invalidate()
    pushTicker = nil
    DBTicker?.invalidate()
    DBTicker = nil
  }
}