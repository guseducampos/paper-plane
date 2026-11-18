import SwiftUI
struct ContentView: View {
    @State private var pending: [() -> Void] = []
    func later(_ f: @escaping () -> Void) { pending.append(f) }
    func now(_ g: () -> Void) { later { g() } }
    var body: some View { Button("Go") { now { print("g") } } }
}
