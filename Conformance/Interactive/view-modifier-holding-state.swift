import SwiftUI

struct Expanding: ViewModifier {
    @State private var expanded = false
    let title: String

    func body(content: Content) -> some View {
        VStack {
            Button(expanded ? "Hide \(title)" : "Show \(title)") { expanded.toggle() }
            content
                .opacity(expanded ? 1 : 0.3)
            Text(expanded ? "\(title) open" : "\(title) closed")
        }
    }
}

struct Controls: ViewModifier {
    @State private var presses = 0
    let swap: () -> Void
    let bump: () -> Void

    func body(content: Content) -> some View {
        HStack {
            content
            Button("Swap") {
                presses += 1
                swap()
            }
            Button("Bump") {
                presses += 1
                bump()
            }
            Text("\(presses) presses")
        }
    }
}

extension View {
    func expanding(_ title: String) -> some View {
        modifier(Expanding(title: title))
    }
}

struct ContentView: View {
    @State private var total = 0
    @State private var order = ["A", "B"]

    var body: some View {
        VStack {
            ForEach(order, id: \.self) { name in
                Text("Row \(name)")
                    .expanding(name)
            }
            Text("total \(total)")
                .modifier(Controls(swap: { order = [order[1], order[0]] }, bump: { total += 1 }))
        }
    }
}
