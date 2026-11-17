import SwiftUI

struct Drilldown: ViewModifier {
    func body(content: Content) -> some View {
        NavigationStack {
            NavigationLink {
                content
            } label: {
                Text("Open")
            }
        }
    }
}

struct Counter: View {
    @State private var count = 0

    var body: some View {
        Button("Count \(count)") { count += 1 }
    }
}

struct ContentView: View {
    var body: some View {
        Counter().modifier(Drilldown())
    }
}
