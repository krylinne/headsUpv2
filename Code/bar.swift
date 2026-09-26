import AppKit

final class menuBar{
  //base vars
  private var text: String?
  private var color: NSColor?
  private var startFlash: Bool = false
  private var endFlash: Bool = false
  private var lastEventID: String? = nil
  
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
  
  var isFlashing: Bool{
    return flashTicker != nil
  }
  
  init(menu: NSMenu, text: String? = nil, color:NSColor? = nil){
    self.text = text ?? "menuBar is starting..."
    self.color = color
    self.frameWork = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    self.frameWork.menu = menu
    fire()
  }
  
  func computeSetText(_ period : eventPeriod?){
    guard let periodSafe = period else{
      setText("nothing for now")
      fire()
      return
    }
    
    if(periodSafe.ID != lastEventID){
      lastEventID = periodSafe.ID
      startFlash = false
      endFlash = false
    }
    
    let now = Date()
    
    //event exists
    
    //time to event
    if(now < periodSafe.start){
      let remaining = periodSafe.start.timeIntervalSince(now)
      setText("\(periodSafe.name) — in \(formatDuration(remaining))")
      fire()
      return
    }
    else{
      let sinceStart = now.timeIntervalSince(periodSafe.start)
      let untilEnd = periodSafe.end.timeIntervalSince(now)
          
      
      if(sinceStart <= 30){ // first half minute after start
        setText("\(periodSafe.name) — starting")
        if(!isFlashing && !startFlash && sinceStart<=15){ 
          flash(15, .systemRed)
          startFlash = true
        }
      }
      else if(untilEnd <= 30){ // last half minute before end
      let remaining = periodSafe.end.timeIntervalSince(now)
        setText("\(periodSafe.name) — ending - in \(formatDuration(remaining))")
        if(!isFlashing && !endFlash && untilEnd<=15){ 
          flash(15, .systemGreen)
          endFlash = true
        }
      }   
      else{ // middle of the event
        setText("\(periodSafe.name) — ends in \(formatDuration(untilEnd))")
      }
      fire()
      return
    }
  }
  
  func setText(_ newText : String?){
    text = newText
  }
  
  func setColor(_ newColor : NSColor?){
    color = newColor
  }
  
  func fireText(_ newText : String?){
    text = newText
    fire()
  }
  
  func fireColor(_ newColor : NSColor?){
    color = newColor
    fire()
  }
  
  func flash(_ seconds : Int, _ color1 : NSColor , _ color2 : NSColor? = nil){
    var flashStep: Int = 1
    
    flashTicker?.invalidate()
    
    let first = color1
    let second = color2 ?? self.colorSafe
    
    flashTicker = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true){ [weak self] _ in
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
      }
    }
  }
  
  func fire(){
    var descriptor: [NSAttributedString.Key: Any] = [:]
    descriptor[.foregroundColor] = colorSafe
    frameWork.button?.attributedTitle = NSAttributedString(string: textSafe, attributes: descriptor)
  }
}