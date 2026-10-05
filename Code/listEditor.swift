import AppKit

final class ListEditor: NSView, NSTableViewDataSource, NSTableViewDelegate{

  // MARK: - Callbacks
  var onValueEdited: ((_ key: String, _ newValue: String) -> Void)?
  var onRemove: ((_ key: String) -> Void)?
  var onAdd: (() -> Void)?

  // MARK: - Data
  private var rows: [(key: String, value: String)] = []

  // MARK: - Subviews
  private let scroll = NSScrollView()
  private let table = NSTableView()
  private let plusMinus = NSSegmentedControl()

  // MARK: - Init
  init(height: CGFloat = 160){
    super.init(frame: .zero)
    build(height: height)
  }

  required init?(coder: NSCoder){ fatalError("not used") }

  // MARK: - Layout
  private func build(height: CGFloat){
    translatesAutoresizingMaskIntoConstraints = false

    // Columns
    let keyCol = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("key"))
    keyCol.title = "Event"
    keyCol.width = 200
    keyCol.isEditable = false
    table.addTableColumn(keyCol)

    let valueCol = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("value"))
    valueCol.title = "Alias"
    valueCol.width = 180
    valueCol.isEditable = true
    table.addTableColumn(valueCol)

    table.usesAlternatingRowBackgroundColors = true
    table.rowSizeStyle = .default
    table.allowsMultipleSelection = false
    table.headerView = NSTableHeaderView()
    table.dataSource = self
    table.delegate = self

    // Scroll wrapper
    scroll.documentView = table
    scroll.hasVerticalScroller = true
    scroll.borderType = .bezelBorder
    scroll.translatesAutoresizingMaskIntoConstraints = false

    // Plus / minus
    let minusImg = NSImage(systemSymbolName: "minus", accessibilityDescription: nil)!
    let plusImg  = NSImage(systemSymbolName: "plus",  accessibilityDescription: nil)!
    plusMinus.segmentCount = 2
    plusMinus.setImage(minusImg, forSegment: 0)
    plusMinus.setImage(plusImg,  forSegment: 1)
    plusMinus.trackingMode = .momentary
    plusMinus.segmentStyle = .smallSquare
    plusMinus.target = self
    plusMinus.action = #selector(plusMinusClicked(_:))
    plusMinus.translatesAutoresizingMaskIntoConstraints = false

    addSubview(scroll)
    addSubview(plusMinus)

    NSLayoutConstraint.activate([
      scroll.topAnchor.constraint(equalTo: topAnchor),
      scroll.leadingAnchor.constraint(equalTo: leadingAnchor),
      scroll.trailingAnchor.constraint(equalTo: trailingAnchor),
      scroll.heightAnchor.constraint(equalToConstant: height),

      plusMinus.topAnchor.constraint(equalTo: scroll.bottomAnchor, constant: 6),
      plusMinus.leadingAnchor.constraint(equalTo: leadingAnchor),
      plusMinus.bottomAnchor.constraint(equalTo: bottomAnchor),
    ])
  }

  // MARK: - Public API

  func constrainWidth(_ width: CGFloat){
    translatesAutoresizingMaskIntoConstraints = false
    widthAnchor.constraint(equalToConstant: width).isActive = true
  }

  // Replace rows. Skips reload if nothing changed — protects the
  // text cursor from being reset by a config.refresh fan-out.
  func setRows(_ newRows: [(key: String, value: String)]){
    if sameRows(newRows){ return }
    rows = newRows
    table.reloadData()
  }

  var selectedKey: String?{
    let i = table.selectedRow
    guard i >= 0, i < rows.count else { return nil }
    return rows[i].key
  }

  private func sameRows(_ other: [(key: String, value: String)]) -> Bool{
    guard other.count == rows.count else { return false }
    for i in 0..<other.count{
      if other[i].key != rows[i].key || other[i].value != rows[i].value{
        return false
      }
    }
    return true
  }

  // MARK: - Data source

  func numberOfRows(in tableView: NSTableView) -> Int{
    return rows.count
  }

  func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView?{
    guard row < rows.count else { return nil }
    let entry = rows[row]
    let colID = tableColumn?.identifier.rawValue ?? ""

    let field = NSTextField()
    field.isBezeled = false
    field.drawsBackground = false
    field.lineBreakMode = .byTruncatingTail

    if colID == "key"{
      field.isEditable = false
      field.textColor = .labelColor
      field.stringValue = entry.key
    }
    else{
      field.isEditable = true
      field.placeholderString = "alias"
      field.stringValue = entry.value
      field.identifier = NSUserInterfaceItemIdentifier(entry.key)
      field.target = self
      field.action = #selector(valueEdited(_:))
    }
    return field
  }

  // MARK: - Actions

  @objc private func plusMinusClicked(_ sender: NSSegmentedControl){
    if sender.selectedSegment == 0{
      // minus — remove/clear selected
      if let key = selectedKey{
        onRemove?(key)
      }
    }
    else{
      // plus — add
      onAdd?()
    }
  }

  @objc private func valueEdited(_ sender: NSTextField){
    guard let key = sender.identifier?.rawValue else { return }
    let newValue = sender.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)

    // Optimistic local update — keeps the "same rows" check happy when
    // config.refresh fans back into setRows, so we don't lose the cursor.
    for i in 0..<rows.count{
      if rows[i].key == key{
        rows[i] = (key, newValue)
        break
      }
    }

    onValueEdited?(key, newValue)
  }
}