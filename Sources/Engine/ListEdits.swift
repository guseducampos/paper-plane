import EngineBytecode
import EngineVM

extension ListEdit {
    func offsets(in tree: ViewNode) -> [Int]? {
        guard let rows = editedRows(in: tree) else { return nil }
        var finder = EditedRowFinder(rows: rows)
        var offsets: [Int] = []
        var taken: Set<Int> = []
        for row in self.rows {
            guard let offset = finder.offset(of: row, excluding: taken) else { return nil }
            offsets.append(offset)
            taken.insert(offset)
        }
        switch destination {
        case .row(let row)?:
            guard let offset = finder.offset(of: row, excluding: []) else { return nil }
            offsets.append(offset)
        case .end?:
            offsets.append(finder.count)
        case nil:
            break
        }
        return offsets
    }

    private func editedRows(in node: ViewNode) -> ViewNode? {
        if node.api == listEditingViewAPI, [listEditingDeleteArgument, listEditingMoveArgument].contains(where: { commits(node, at: $0) }) {
            return node.view(0)
        }
        for argument in node.arguments {
            switch argument {
            case .view(let child)?:
                if let found = editedRows(in: child) { return found }
            case .views(let children)?:
                for child in children {
                    if let found = editedRows(in: child) { return found }
                }
            default:
                continue
            }
        }
        return nil
    }

    private func commits(_ node: ViewNode, at index: Int) -> Bool {
        guard node.arguments.indices.contains(index), case .action(let id)? = node.arguments[index] else { return false }
        return id == commit
    }
}

private struct EditedRowFinder {
    let rows: ViewNode
    let count: Int
    private var positions: [LazyRowKey: [Int]]?

    init(rows: ViewNode) {
        self.rows = rows
        count = rows.editedRowCount
    }

    mutating func offset(of row: ListEditRow, excluding taken: Set<Int>) -> Int? {
        if row.offset >= 0, row.offset < count, rows.editedRowKey(at: row.offset) == row.key, !taken.contains(row.offset) {
            return row.offset
        }
        return keyPositions()[row.key]?.first { !taken.contains($0) }
    }

    private mutating func keyPositions() -> [LazyRowKey: [Int]] {
        if let positions { return positions }
        var found: [LazyRowKey: [Int]] = [:]
        for offset in 0..<count {
            found[rows.editedRowKey(at: offset), default: []].append(offset)
        }
        positions = found
        return found
    }
}
