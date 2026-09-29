import Foundation

final class appTicker{
  private let calendarRef: calendar
  private let barRef: bar
  private let menuRef: menu
  
  private var ticker: Timer?
  private var tickCount: Int = 0
  
  init(_ barTarget: bar, _ menuTarget: menu, _ calendarTarget: calendar){
    calendarRef = calendarTarget
    barRef = barTarget
    menuRef = menuTarget
    start()
  }
  
  func start(){
    ticker = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true){ [weak self] _ in
      self?.tick()
    }
  }
  
  func tick(){
    tickCount += 1
    
    //calendar at 1 Hz
    if tickCount % 10 == 0 {
      calendarRef.refresh()
    }
    
    //menu at 5 Hz
    if tickCount % 2 == 0 {
      menuRef.refresh()
    }
    
    //bar at 10 Hz
    barRef.refresh()
  }
  
  func stop(){
    ticker?.invalidate()
    ticker = nil
    tickCount = 0
  }
}