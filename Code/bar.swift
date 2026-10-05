import AppKit

final class bar{
  //base vars
  
  //basic property
  private var text: String?
  private var color: NSColor?
  
  //flash
  private var flashing: flashState?
  
  var flashWindow: Int{
    configRef.flashWindow
  }
  
  //progress
  private var progress: progressState?
    
  //references
  let calendarRef: calendar
  let configRef: config
  
  //objects
  private var flashTicker: Timer?
  private let frameWork: NSStatusItem
  
  //computed vars
  private var textSafe: String{
    text ?? ""
  }
  
  private var colorSafe: NSColor{
    color ?? .labelColor
  }
  
  private var progressSafe: progressState{
    progress ?? progressState(progress:0, color:.labelColor)
  }
  
  var isFlashing: Bool{
    return flashTicker != nil
  }
  
  init(source: calendar, menu: NSMenu, config: config){
    self.configRef=config
    self.calendarRef=source
    self.flashing = nil
    self.text = "menuBar is starting..."
    self.color = .labelColor
    self.progress = progressState(progress:0,color:.labelColor)
    self.frameWork = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    self.frameWork.menu = menu
    config.addRefresh { [weak self] in
      self?.refresh()
    }
    fire()
  }
  
  func refresh(){
    let prevPeriod: eventPeriod? = calendarRef.prevEvent()
    let nextPeriod: eventPeriod? = calendarRef.nextEvent()
    setText(computeText(nextPeriod,configRef))
    setFlash(computeFlash(nextPeriod, flashWindow))
    setProgress(progressStateCompute(prevPeriod, nextPeriod))
    fire()
    return
  }
  
  func setProgress(_ newProgress: progressState){
    progress = progressState(
      progress: max(0, min(1, newProgress.progress)),
      color: newProgress.color
    )
  }
  func setFlash(_ newFlash: flashState?){
    flashing = newFlash
  }
  
  func setText(_ newText : String?){
    text = newText
  }
  
  func setColor(_ newColor : NSColor?){
    color = newColor
  }
  
  func fireFlash(_ newFlash: flashState?){
    setFlash(newFlash)
    fire()
  }
  
  func fireText(_ newText : String?){
    setText(newText)
    fire()
  }
  
  func fireColor(_ newColor : NSColor?){
    setColor(newColor)
    fire()
  }
  
  func showMenu(){
    frameWork.button?.performClick(nil)
  }
  
  func flash(_ seconds : Int, _ color1 : NSColor , _ color2 : NSColor? = nil){
    var flashStep: Int = 1
    
    guard seconds >= 1 else{
      return
    }
    
    //close if already flashing.
    flashTicker?.invalidate()
    
    let restoreColor: NSColor? = color
    let first = color1
    let second = color2 ?? self.colorSafe
    
    let temp = Timer(timeInterval: 0.5, repeats: true){ [weak self] _ in
      guard let self = self else { return }
      
      if(flashStep % 2 == 1){
        self.fireColor(first)
      }
      else{
        self.fireColor(second)
      }
      flashStep += 1
      if(flashStep>seconds*2){
        self.flashTicker?.invalidate()
        self.flashTicker = nil
        self.setColor(restoreColor)
      }
    }
    RunLoop.current.add(temp, forMode: .common)
    flashTicker = temp
  }
  
  func fire(){
    frameWork.button?.attributedTitle = renderBarProgress(textSafe,progressSafe.progress,colorSafe,progressSafe.color)
    flashStateInterpret()
  }
  
  func flashStateInterpret(){
    guard !isFlashing else{
      return
    }
    if let flashingSafe = flashing {
      flash(flashingSafe.time, flashingSafe.color)
    }
  }
  
  // func refresh(){
  //   refresh(calendarRef.prevEvent(),calendarRef.nextEvent()) // for now we'll need to pass anyway when progress bar rolls around
  // }
}