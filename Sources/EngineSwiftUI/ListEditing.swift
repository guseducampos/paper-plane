import EngineVM
import SwiftUI

let listEditingAPI = -36

struct EditableRows: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        let rows = node.view(0).views(0)
        let marks = markActions(node.views(1))
        let tokens = tokens
        ForEach(rows, id: \.elementID) { row in
            ChildViews(nodes: row.views(1), tokens: tokens)
        }
        .onDelete(perform: action(2).map { commit in
            { offsets in
                guard let picked = marked(Array(offsets), marks) else { return }
                tokens.performAll(picked + [commit])
            }
        })
        .onMove(perform: action(3).map { commit in
            { offsets, destination in
                guard let picked = marked(Array(offsets) + [destination], marks) else { return }
                tokens.performAll(picked + [commit])
            }
        })
    }

    private func action(_ index: Int) -> Int? {
        guard node.arguments.count > index, node.arguments[index] != nil else { return nil }
        return node.action(index)
    }
}

func markActions(_ marks: [ViewNode]) -> [Int] {
    marks.flatMap { mark -> [Int] in
        if case .action(let id)? = mark.arguments.first { return [id] }
        return mark.views(0).flatMap { row in markActions(row.views(1)) }
    }
}

private func marked(_ offsets: [Int], _ marks: [Int]) -> [Int]? {
    guard offsets.allSatisfy(marks.indices.contains) else { return nil }
    return offsets.map { marks[$0] }
}
