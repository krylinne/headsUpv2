import AppKit

final class menuBar{
  //base vars
  private var text: String?
  private var color: NSColor?
  private let frameWork: NSStatusItem
  
  //computed vars
  private var textSafe: String{
    text ?? ""
  }
  
  private var colorSafe: NSColor{
    color ?? .labelColor
  }
  
  init(text: String? = nil, color:NSColor? = nil){
    self.text = text ?? "menuBar is starting..."
    self.color = color
    self.frameWork = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    fire()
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
  
  func fire(){
    var descriptor: [NSAttributedString.Key: Any] = [:]
    descriptor[.foregroundColor] = colorSafe
    frameWork.button?.attributedTitle = NSAttributedString(string: textSafe, attributes: descriptor)
  }
}