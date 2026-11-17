import SwiftUI

@MainActor final class Tally {
    static let shared = Tally()
    var total = 0
}

@MainActor @Observable final class Model {
    var text: String
    init(total: Int = Tally.shared.total) { text = "Total \(total)" }
}

struct ContentView: View {
    @State private var model = Model()
    var body: some View {
        Text(model.text)
    }
}
