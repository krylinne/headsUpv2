import AppKit

final class menuBar{
  //base vars
  
  //basic text
  private var text: String?
  private var color: NSColor?
  
  //flashing
  private var startFlash: Bool = false
  private var endFlash: Bool = false
  private var lastEventID: String? = nil
  
  //progress
  private var progress: Double?
  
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
  
  private var progressSafe: Double{
    progress ?? 0
  }
  
  var isFlashing: Bool{
    return flashTicker != nil
  }
  
  init(menu: NSMenu, text: String? = nil, color:NSColor? = nil){
    self.text = text ?? "menuBar is starting..."
    self.color = color
    self.progress = 0
    self.frameWork = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    self.frameWork.menu = menu
    fire()
  }
  
  func computeSetText(_ period : eventPeriod?){
    guard let periodSafe = period else{
      setText("nothing for now")
      // fire()
      return
    }
    
    if(periodSafe.ID != lastEventID){
      lastEventID = periodSafe.ID
      startFlash = false
      endFlash = false
    }
    
    let now = Date()
    
    if now <= periodSafe.start {
      let remaining = periodSafe.start.timeIntervalSince(now)
      if Int(remaining) <= 30 {
        setText("\(periodSafe.name) - starting in \(formatDuration(remaining))")
        if(!isFlashing && !startFlash && Int(remaining) <= 15){ 
          flash(15, .systemRed)
          startFlash = true
        }
      }
      else{
        setText("\(periodSafe.name) — starts in \(formatDuration(remaining))")
      }
    }
    else if now <= periodSafe.end {
      let remaining = periodSafe.end.timeIntervalSince(now)
      if Int(remaining) <= 30 {
        setText("\(periodSafe.name) - ending in \(formatDuration(remaining))")
        if(!isFlashing && !endFlash && Int(remaining) <= 15){ 
          flash(15, .systemGreen)
          endFlash = true
        }
      }
      else{
        setText("\(periodSafe.name) — ends in \(formatDuration(remaining))")
      }
    }
    else{
      setText("nothing for now")
    }
    // fire()
    return
  }
  
  func setProgress(_ newProgress: Double?){
    progress = max(0, min(1, newProgress ?? 0))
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
    let full = textSafe
    let filled = Int(progressSafe * Double(full.count))
    
    let head = String(full.prefix(filled))
    let tail = String(full.dropFirst(filled))
    
    let base: [NSAttributedString.Key: Any] = [.foregroundColor: colorSafe]
    var underlined: [NSAttributedString.Key: Any] = base
    underlined[.underlineStyle] = NSUnderlineStyle.single.rawValue
    
    let out = NSMutableAttributedString(string: head, attributes: underlined)
    out.append(NSAttributedString(string: tail, attributes: base))
    
    frameWork.button?.attributedTitle = out
  }
}