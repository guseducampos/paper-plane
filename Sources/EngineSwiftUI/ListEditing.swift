import EngineBytecode
import EngineVM
import SwiftUI

struct ListEditActions {
    let delete: Int?
    let move: Int?
    let rows: ViewNode
    let perform: @MainActor (ListEdit) -> Void

    var onDelete: ((IndexSet) -> Void)? {
        delete.map { commit in
            { offsets in
                guard let edited = editedRows(at: Array(offsets)) else { return }
                MainActor.assumeIsolated { perform(ListEdit(commit: commit, rows: edited)) }
            }
        }
    }

    var onMove: ((IndexSet, Int) -> Void)? {
        move.map { commit in
            { offsets, destination in
                let count = rows.editedRowCount
                guard let edited = editedRows(at: Array(offsets)), destination >= 0, destination <= count else { return }
                let target: ListEditDestination = destination == count ? .end : .row(rows.editedRow(at: destination))
                MainActor.assumeIsolated { perform(ListEdit(commit: commit, rows: edited, destination: target)) }
            }
        }
    }

    private func editedRows(at offsets: [Int]) -> [ListEditRow]? {
        let count = rows.editedRowCount
        guard offsets.allSatisfy({ $0 >= 0 && $0 < count }) else { return nil }
        return offsets.map(rows.editedRow(at:))
    }
}

struct EditableRows: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        let rowsNode = node.view(0)
        let actions = ListEditActions(
            delete: action(listEditingDeleteArgument), move: action(listEditingMoveArgument), rows: rowsNode, perform: tokens.performListEdit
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
