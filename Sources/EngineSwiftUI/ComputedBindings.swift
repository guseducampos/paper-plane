import EngineVM
import SwiftUI

let computedBindingAPI = -38

extension RenderContext {
    func committing(_ node: ViewNode) -> RenderContext {
        guard let index = node.int(2), let bound = node.view(0).argumentValue(index)?.bindingID else { return self }
        let commit = node.action(1)
        let commitsFirst = node.bool(3) == true
        let write = write
        let perform = perform
        let writeThenPerform = writeThenPerform
        var committing = self
        committing.commitKey = CommitKey(binding: bound, action: commit, commitsFirst: commitsFirst)
        committing.write = { id, value in
            guard id == bound else { return write(id, value) }
            if let writeThenPerform {
                writeThenPerform(id, value, commit, commitsFirst)
            } else if commitsFirst {
                perform(commit)
                write(id, value)
            } else {
                write(id, value)
                perform(commit)
            }
        }
        return committing
    }
}

struct CommitKey: Equatable {
    let binding: Int
    let action: Int
    let commitsFirst: Bool
}

extension ViewArgument {
    var bindingID: Int? {
        switch self {
        case .boolBinding(let id, _), .stringBinding(let id, _), .intBinding(let id, _), .doubleBinding(let id, _),
             .optionalIntBinding(let id, _), .optionalDoubleBinding(let id, _): id
        default: nil
        }
    }
}
