import SwiftUI

struct Tally {
    var total = 0

    mutating func add(_ value: Int) {
        total += value
    }
}

struct Row: View {
    @Binding var names: [String]
    @Binding var tally: Tally

    var body: some View {
        Button("Add") {
            names.append("x")
            tally.add(2)
        }
    }
}

struct ContentView: View {
    @State private var names: [String] = []
    @State private var tally = Tally()

    var body: some View {
        VStack {
            Text("\(names.count) \(tally.total)")
            Row(names: $names, tally: $tally)
        }
    }
}
