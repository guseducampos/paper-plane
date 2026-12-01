import AppKit

private struct Chore {
    let id: Int
    var title: String
    var done: Bool
}

@MainActor
private final class ChoreCell: NSTableCellView {
    let toggle = PerfCheckbox("")

    static func make(_ identifier: NSUserInterfaceItemIdentifier) -> ChoreCell {
        let cell = ChoreCell()
        cell.identifier = identifier
        perfFill(cell, with: cell.toggle, inset: 2)
        return cell
    }
}

@MainActor
private final class Chores: NSObject, NSTableViewDataSource, NSTableViewDelegate {
    var tasks = (0..<200).map { Chore(id: $0, title: "Task \($0)", done: $0 % 3 == 0) }
    var nextID = 200
    let table = NSTableView()
    private let cellIdentifier = NSUserInterfaceItemIdentifier("row")

    func numberOfRows(in tableView: NSTableView) -> Int {
        tasks.count
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let cell = tableView.makeView(withIdentifier: cellIdentifier, owner: nil) as? ChoreCell ?? ChoreCell.make(cellIdentifier)
        cell.toggle.title = tasks[row].title
        cell.toggle.state = tasks[row].done ? .on : .off
        cell.toggle.onChange = { [unowned self, unowned cell] value in
            let shown = table.row(for: cell)
            guard shown >= 0 else { return }
            tasks[shown].done = value
        }
        return cell
    }

    func add() {
        tasks.insert(Chore(id: nextID, title: "Task \(nextID)", done: false), at: 0)
        nextID += 1
        table.insertRows(at: IndexSet(integer: 0), withAnimation: [])
    }
}

@MainActor
func makeContentView() -> NSView {
    let chores = Chores()
    let scroll = perfScrollingTable(chores.table, rowHeight: 24)
    chores.table.dataSource = chores
    chores.table.delegate = chores
    let column = perfStack(.vertical, alignment: .leading, [PerfButton("Add task") { chores.add() }, scroll])
    perfFillWidth(scroll, of: column)
    let root = PerfContainer()
    root.retained = [chores]
    perfFill(root, with: column, inset: 16)
    perfFixSize(root, width: 360, height: 600)
    return root
}
