import Foundation

final class ticker{
  private weak var calendarRef: calendar!
  private weak var barRef: bar!
  private weak var menuRef: menu!
  private weak var notificationRef: notification!

  private var frameWork: Timer?
  private var tickCount: Int = 0

  init(_ barTarget: bar, _ menuTarget: menu, _ calendarTarget: calendar, _ notificationTarget: notification){
    calendarRef = calendarTarget
    barRef = barTarget
    menuRef = menuTarget
    notificationRef = notificationTarget
    start()
  }

  func start(){
    let temp = Timer(timeInterval: 0.1, repeats: true){ [weak self] _ in
      self?.tick()
    }
    RunLoop.current.add(temp, forMode: .common)
    frameWork = temp
  }

  func tick(){
    tickCount += 1

    //calendar and notification at 1 Hz
    if tickCount % 10 == 0 {
      calendarRef.refresh()
      notificationRef.refresh()
    }

    //menu at 5 Hz
    if tickCount % 2 == 0 {
      menuRef.refresh()
    }

    //bar at 10 Hz
    barRef.refresh()
  }

  func stop(){
    frameWork?.invalidate()
    frameWork = nil
    tickCount = 0
  }
}