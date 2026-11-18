import SwiftUI
struct ContentView: View {
    @State private var saved: () -> Void = {}
    func keep(_ action: (() -> Void)) { saved = action }
    var body: some View { Button("Go") { keep { print("x") } } }
}
