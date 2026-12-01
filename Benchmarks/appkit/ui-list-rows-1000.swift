import AppKit

@MainActor
private final class ListRowCell: NSTableCellView {
    let title = perfLabel("")
    let note = perfLabel("")

    static func make(_ identifier: NSUserInterfaceItemIdentifier) -> ListRowCell {
        let cell = ListRowCell()
        cell.identifier = identifier
        perfFill(cell, with: perfStack(.horizontal, alignment: .centerY, [cell.title, perfSpacer(), cell.note]), inset: 2)
        return cell
    }

    func show(_ number: Int) {
        title.stringValue = "Row \(number)"
        note.stringValue = number.isMultiple(of: 3) ? "third" : ""
    }
}

@MainActor
private final class ListRows: NSObject, NSTableViewDataSource, NSTableViewDelegate {
    var items = Array(0..<1000)
    var next = -1
    var counter = 0
    let table = NSTableView()
    private let cellIdentifier = NSUserInterfaceItemIdentifier("row")

    func numberOfRows(in tableView: NSTableView) -> Int {
        items.count
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let cell = tableView.makeView(withIdentifier: cellIdentifier, owner: nil) as? ListRowCell ?? ListRowCell.make(cellIdentifier)
        cell.show(items[row])
        return cell
    }

    func insert() {
        items.insert(next, at: 0)
        next -= 1
        table.insertRows(at: IndexSet(integer: 0), withAnimation: [])
    }

    func jump() {
        table.scrollRowToVisible(items.count - 1)
    }
}

@MainActor
func makeContentView() -> NSView {
    let rows = ListRows()
    let scroll = perfScrollingTable(rows.table, rowHeight: 24)
    rows.table.dataSource = rows
    rows.table.delegate = rows
    let counter = PerfButton("Counter 0")
    counter.onPress = { [unowned counter] in
        rows.counter += 1
        counter.title = "Counter \(rows.counter)"
    }
    let bar = perfStack(.horizontal, alignment: .centerY, [counter, PerfButton("Insert") { rows.insert() }, PerfButton("Jump") { rows.jump() }])
    let column = perfStack(.vertical, spacing: 0, alignment: .centerX, [bar, scroll])
    perfFillWidth(scroll, of: column)
    let root = PerfContainer()
    root.retained = [rows]
    perfFill(root, with: column)
    perfFixSize(root, width: 400, height: 520)
    return root
}
