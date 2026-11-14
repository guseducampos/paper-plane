import SwiftUI

struct ContentView: View {
    @State private var count = 0

    func row(_ title: String, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
    }

    var body: some View {
        VStack {
            row("Add") { count += 1 }
            row("Double") { count *= 2 }
            Text("Count \(count)")
        }
        .padding()
    }
}
