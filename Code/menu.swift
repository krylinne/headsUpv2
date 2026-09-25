import AppKit

final class menu{
  let frameWork: NSMenu
  var itemList: [NSMenuItem] = []
  
  func insert(_ item: NSMenuItem, _ index: Int = 0){
    frameWork.insertItem(item, at: index)
    itemList.insert(item, at: index)
  }
  
  func remove(_ index: Int){
    frameWork.removeItem(at: index)
    itemList.remove(at: index)
  }
  
  init(){
    frameWork = NSMenu()
    insert(NSMenuItem(
      title: "Quit",
      action: #selector(NSApplication.terminate(_:)),
      keyEquivalent: "q"
    ))
  }
}