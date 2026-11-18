import SwiftUI
struct Pair<Leading: View, Trailing: View>: View {
    @ViewBuilder let leading: () -> Leading
    @ViewBuilder let trailing: () -> Trailing
    func show(_ view: Trailing) -> some View { view }
    var body: some View { show(leading()) }
}
struct ContentView: View {
    var body: some View { Pair { Text("a") } trailing: { Text("b") } }
}
