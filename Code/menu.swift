import AppKit

final class menu{
  let frameWork: NSMenu
  
  init(){
    frameWork = NSMenu()
    
    frameWork.addItem(NSMenuItem(
      title: "Quit",
      action: #selector(NSApplication.terminate(_:)),
      keyEquivalent: "q"
    ))
  }
}