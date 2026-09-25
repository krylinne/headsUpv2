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
  
  init(dropdown: menu, text: String? = nil, color:NSColor? = nil){
    self.text = text ?? "menuBar is starting..."
    self.color = color
    self.frameWork = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    self.frameWork.menu = dropdown.frameWork
    fire()
  }
  
  
  func setText(_ newText : String?){
    text = newText
  }
  
  func setColor(_ newColor: NSColor?){
    color = newColor
  }
  
  func fireText(_ newText : String?){
    text = newText
    fire()
  }
  
  func fireColor(_ newColor: NSColor?){
    color = newColor
    fire()
  }
  
  func fire(){ // fire will not be caled by setText and setColor, thats tick()'s job what we write later\
    var descriptor: [NSAttributedString.Key: Any] = [:] // so basically descriptor is a list(dictionary) containing values for each key that NSAS might have.
    descriptor[.foregroundColor] = colorSafe
    frameWork.button?.attributedTitle = NSAttributedString(string: textSafe, attributes: descriptor)
  }
}