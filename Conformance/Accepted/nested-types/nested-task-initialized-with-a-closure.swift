import SwiftUI

struct Runner {
    struct Task {
        init(_ body: () -> Void) {
            body()
        }
    }

    func start() {
        Task {
            print("ran")
        }
        print("after")
    }
}

Runner().start()
