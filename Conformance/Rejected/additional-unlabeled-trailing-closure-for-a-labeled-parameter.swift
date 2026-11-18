import SwiftUI
struct Twin: View {
    let top: () -> Void
    let bottom: () -> Void
    var body: some View { Button("t", action: top) }
}
struct ContentView: View {
    var body: some View { Twin { print("a") } _: { print("b") } }
}
