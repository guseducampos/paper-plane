import SwiftUI

struct Runner {
    struct Task {
        static var isCancelled: String { "mine" }
    }

    func show() {
        print(Task.isCancelled)
    }
}

Runner().show()
