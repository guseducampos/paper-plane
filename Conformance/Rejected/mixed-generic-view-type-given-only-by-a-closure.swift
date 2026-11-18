import SwiftUI
struct Maker<Value, Label: View>: View {
    let make: (Value) -> Label
    let value: Value
    var body: some View { make(value) }
}
struct Wrapper<Value, Label: View>: View {
    let make: (Value) -> Label
    var body: some View { Text("wrapped") }
}
struct ContentView: View {
    var body: some View { Wrapper { (value: Int) in Text("\(value)") } }
}
