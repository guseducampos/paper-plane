import SwiftUI
struct Selector<Value: Hashable, Label: View>: View {
    @Binding var selection: Value
    let options: [Value]
    @ViewBuilder let label: (Value) -> Label
    var body: some View { ForEach(options, id: \.self) { label($0) } }
}
struct ContentView: View {
    @State private var size = 1
    var body: some View { Selector(selection: $size, options: ["a", "b"]) { Text($0) } }
}
