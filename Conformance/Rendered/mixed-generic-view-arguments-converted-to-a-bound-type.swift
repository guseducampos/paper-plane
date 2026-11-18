import SwiftUI

struct Selector<Value: Hashable, Label: View>: View {
    @Binding var selection: Value
    let options: [Value]
    @ViewBuilder let label: (Value) -> Label

    var body: some View {
        VStack {
            ForEach(options.indices, id: \.self) { label(options[$0]) }
        }
    }
}

struct Pair<Value, Content: View>: View {
    let first: Value
    let second: Value
    @ViewBuilder let content: (Value, Value) -> Content

    var body: some View {
        content(first, second)
    }
}

struct ContentView: View {
    @State private var choice: Int? = nil
    let rating: Int? = 4
    let count = 7

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Selector(selection: $choice, options: [1, 2]) { Text("\($0 ?? 0)") }
            Pair(first: rating, second: 0) { Text("\($0 ?? -1) and \($1 ?? -1)") }
            Pair(first: rating, second: count) { Text("\($0 ?? -1) or \($1 ?? -1)") }
            Pair(first: 0, second: rating) { Text("\($0 ?? -1) then \($1 ?? -1)") }
            Pair(first: 1, second: 2.5) { Text("\($0) to \($1)") }
            Pair(first: [count], second: []) { Text("\($0.count) items, \($1.count) items") }
        }
        .frame(width: 220)
    }
}
