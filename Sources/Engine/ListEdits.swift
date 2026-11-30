import EngineBytecode
import EngineVM

private let editedRowsAPI = -36
private let editedRowsDeleteArgument = 2
private let editedRowsMoveArgument = 3

extension ListEdit {
    func offsets(in tree: ViewNode) -> [Int]? {
        guard let rows = editedRows(in: tree) else { return nil }
        var positions: [LazyRowKey: Int] = [:]
        for (offset, key) in rows.enumerated().reversed() {
            positions[key] = offset
        }
        var offsets: [Int] = []
        for key in self.rows {
            guard let offset = positions[key] else { return nil }
            offsets.append(offset)
        }
        switch destination {
        case .row(let key)?:
            guard let offset = positions[key] else { return nil }
            offsets.append(offset)
        case .end?:
            offsets.append(rows.count)
        case nil:
            break
        }
        return offsets
    }

    private func editedRows(in node: ViewNode) -> [LazyRowKey]? {
        if node.api == editedRowsAPI, [editedRowsDeleteArgument, editedRowsMoveArgument].contains(where: { commits(node, at: $0) }) {
            return rowKeys(of: node.view(0))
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

func rowKeys(of rows: ViewNode) -> [LazyRowKey] {
    guard rows.api == lazyRowsViewAPI else {
        return rows.views(0).map { row in
            if let text = row.string(0) { return .text(text) }
            return .number(row.int(0) ?? Int.min)
        }
    }
    if let texts = rows.texts(4) { return texts.map { .text($0) } }
    if let numbers = rows.integers(4) { return numbers.map { .number($0) } }
    let lower = rows.int(0) ?? 0
    return (0..<max(rows.int(1) ?? 0, 0)).map { .number(lower &+ $0) }
}
