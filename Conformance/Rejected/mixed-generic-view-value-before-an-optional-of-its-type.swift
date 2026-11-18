import SwiftUI
struct Pair<Value, Content: View>: View {
    let first: Value
    let second: Value
    @ViewBuilder let content: (Value, Value) -> Content
    var body: some View { content(first, second) }
}
struct ContentView: View {
    let rating: Int? = 4
    let count = 7
    var body: some View {
        Pair(first: count, second: rating) { Text("\($0 ?? -1) \($1 ?? -1)") }
    }
}
