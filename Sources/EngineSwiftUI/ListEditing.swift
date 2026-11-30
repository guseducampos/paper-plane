import EngineBytecode
import EngineVM
import SwiftUI

let listEditingAPI = -36
private let listEditingDeleteArgument = 2
private let listEditingMoveArgument = 3

enum EditedRows {
    case eager([ViewNode])
    case lazy(LazyRowReferences)

    init(_ rows: ViewNode) {
        self = rows.api == lazyRowsViewAPI ? .lazy(LazyRowReferences(rows)) : .eager(rows.views(0))
    }

    var count: Int {
        switch self {
        case .eager(let rows): rows.count
        case .lazy(let references): references.count
        }
    }

    func key(at offset: Int) -> LazyRowKey {
        switch self {
        case .eager(let rows):
            if let text = rows[offset].string(0) { return .text(text) }
            return .number(rows[offset].int(0) ?? Int.min)
        case .lazy(let references):
            return references[offset].key
        }
    }
}

struct ListEditActions {
    let delete: Int?
    let move: Int?
    let rows: EditedRows
    let perform: @MainActor (ListEdit) -> Void

    var onDelete: ((IndexSet) -> Void)? {
        delete.map { commit in
            { offsets in
                guard let keys = keys(at: Array(offsets)) else { return }
                MainActor.assumeIsolated { perform(ListEdit(commit: commit, rows: keys)) }
            }
        }
    }

    var onMove: ((IndexSet, Int) -> Void)? {
        move.map { commit in
            { offsets, destination in
                guard let keys = keys(at: Array(offsets)), destination >= 0, destination <= rows.count else { return }
                let target: ListEditDestination = destination == rows.count ? .end : .row(rows.key(at: destination))
                MainActor.assumeIsolated { perform(ListEdit(commit: commit, rows: keys, destination: target)) }
            }
        }
    }

    private func keys(at offsets: [Int]) -> [LazyRowKey]? {
        guard offsets.allSatisfy({ $0 >= 0 && $0 < rows.count }) else { return nil }
        return offsets.map(rows.key(at:))
    }
}

struct EditableRows: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        let rowsNode = node.view(0)
        let actions = ListEditActions(
            delete: action(listEditingDeleteArgument), move: action(listEditingMoveArgument), rows: EditedRows(rowsNode), perform: tokens.performListEdit
        )
        if rowsNode.api == lazyRowsViewAPI {
            LazyRowsView(node: rowsNode, tokens: tokens, editing: actions)
        } else {
            let tokens = tokens
            ForEach(rowsNode.views(0), id: \.elementID) { row in
                ChildViews(nodes: row.views(1), tokens: tokens)
            }
            .onDelete(perform: actions.onDelete)
            .onMove(perform: actions.onMove)
        }
    }

    private func action(_ index: Int) -> Int? {
        guard node.arguments.count > index, node.arguments[index] != nil else { return nil }
        return node.action(index)
    }
}
