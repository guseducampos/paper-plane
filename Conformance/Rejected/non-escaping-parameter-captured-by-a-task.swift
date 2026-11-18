import SwiftUI
struct ContentView: View {
    func run(_ step: () -> Void) { Task { step() } }
    var body: some View { Button("Go") { run { print("s") } } }
}
