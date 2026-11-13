import SwiftUI

struct ContentView: View {
    var label: some View {
        Text("a")
    }

    func row(_ action: @escaping () -> Void) -> some View {
        Button("Go", action: action)
    }
    var body: some View {
        row { _ = label }
    }
}
