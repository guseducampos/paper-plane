import SwiftUI
struct ContentView: View {
    func run<T>(_ value: T, then f: @escaping () -> Void) { print(value); f() }
    func relay(_ g: () -> Void) { run(1, then: g) }
    var body: some View { Button("Go") { relay { print("g") } } }
}
