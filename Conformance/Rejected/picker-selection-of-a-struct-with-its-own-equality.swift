import SwiftUI

struct Choice: Hashable {
    let number: Int

    static func == (lhs: Choice, rhs: Choice) -> Bool {
        lhs.number % 2 == rhs.number % 2
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(number % 2)
    }
}

struct ContentView: View {
    @State private var choice = Choice(number: 1)
    var body: some View {
        Picker("Choice", selection: $choice) {
            Text("One").tag(Choice(number: 1))
        }
    }
}
