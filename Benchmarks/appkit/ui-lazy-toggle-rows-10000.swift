import AppKit

@MainActor
private final class ToggleRowCell: NSTableCellView {
    let title = perfLabel("", font: .boldSystemFont(ofSize: 13))
    let status = perfLabel("")
    let toggle = PerfCheckbox("Done")

    static func make(_ identifier: NSUserInterfaceItemIdentifier) -> ToggleRowCell {
        let cell = ToggleRowCell()
        cell.identifier = identifier
        perfFill(cell, with: perfStack(.horizontal, alignment: .centerY, [cell.title, perfSpacer(), cell.toggle, cell.status]), inset: 4)
        return cell
    }

    func show(_ number: Int, isOn: Bool) {
        title.stringValue = "Row \(number)"
        toggle.state = isOn ? .on : .off
        status.stringValue = isOn ? "Done" : "Open"
        status.textColor = isOn ? .systemGreen : .systemBlue
    }
}

@MainActor
private final class ToggleRows: NSObject, NSTableViewDataSource, NSTableViewDelegate {
    var isOn = [Bool](repeating: false, count: 10000)
    var counter = 0
    let table = NSTableView()
    private let cellIdentifier = NSUserInterfaceItemIdentifier("row")

    func numberOfRows(in tableView: NSTableView) -> Int {
        isOn.count
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let cell = tableView.makeView(withIdentifier: cellIdentifier, owner: nil) as? ToggleRowCell ?? ToggleRowCell.make(cellIdentifier)
        cell.show(row, isOn: isOn[row])
        cell.toggle.onChange = { [unowned self, unowned cell] value in
            let shown = table.row(for: cell)
            guard shown >= 0 else { return }
            isOn[shown] = value
            cell.show(shown, isOn: value)
        }
        return cell
    }
}

@MainActor
func makeContentView() -> NSView {
    let rows = ToggleRows()
    let scroll = perfScrollingTable(rows.table, rowHeight: 30)
    rows.table.dataSource = rows
    rows.table.delegate = rows
    let counter = PerfButton("Counter 0")
    counter.onPress = { [unowned counter] in
        rows.counter += 1
        counter.title = "Counter \(rows.counter)"
    }
    let column = perfStack(.vertical, spacing: 0, alignment: .centerX, [counter, scroll])
    perfFillWidth(scroll, of: column)
    let root = PerfContainer()
    root.retained = [rows]
    perfFill(root, with: column)
    perfFixSize(root, width: 400, height: 520)
    return root
}
