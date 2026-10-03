import AppKit

final class settings{
  private var window: NSWindow?
  
  func show(){
    if window == nil {
      let w = NSWindow(
        contentRect: NSRect(x: 0, y: 0, width: 400, height: 300),
        styleMask: [.titled, .closable, .miniaturizable],
        backing: .buffered,
        defer: false
      )
      w.title = "headsUpv2 Settings"
      w.isReleasedWhenClosed = false
      w.center()
      
      let label = NSTextField(labelWithString: "Settings go here someday")
      label.translatesAutoresizingMaskIntoConstraints = false
      w.contentView?.addSubview(label)
      NSLayoutConstraint.activate([
        label.centerXAnchor.constraint(equalTo: w.contentView!.centerXAnchor),
        label.centerYAnchor.constraint(equalTo: w.contentView!.centerYAnchor)
      ])
      
      window = w
    }
    
    // agent apps must activate before a window can come forward
    NSApp.activate(ignoringOtherApps: true)
    window?.makeKeyAndOrderFront(nil)
  }
}