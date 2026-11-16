import SwiftUI

enum SetupError: Error {
    case failed
}

struct ContentView: View {
    let title: String

    init() throws {
        if Bool.random() { throw SetupError.failed }
        title = "Hi"
    }

    var body: some View {
        Text(title)
    }
}
