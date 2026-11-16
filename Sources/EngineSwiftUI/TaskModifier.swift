import EngineVM
import SwiftUI

let taskModifierAPI = -42
let refreshableAPI = -43

struct RefreshableModifier: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        let action = node.action(1)
        let start = tokens.startTask
        renderView(node.view(0), tokens).refreshable { await start(action) }
    }
}

struct TaskModifier: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        let action = node.action(1)
        let start = tokens.startTask
        let receiver = renderView(node.view(0), tokens)
        switch node.arguments.count > 2 ? node.arguments[2] : nil {
        case .string(let key)?:
            receiver.task(id: key) { await start(action) }
        case .int(let key)?:
            receiver.task(id: key) { await start(action) }
        default:
            receiver.task { await start(action) }
        }
    }
}
