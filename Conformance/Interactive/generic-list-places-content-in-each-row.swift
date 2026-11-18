import SwiftUI

struct Repeated<Content: View>: View {
    let names: [String]
    let content: () -> Content

    init(names: [String], @ViewBuilder content: @escaping () -> Content) {
        self.names = names
        self.content = content
    }

    var body: some View {
        VStack {
            ForEach(names, id: \.self) { name in
                HStack {
                    Text(name)
                    content()
                }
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
    @State private var names = ["Ada", "Bea"]

    var body: some View {
        VStack {
            Button("Add") { names.append("Cy") }
            Repeated(names: names) {
                Counter()
            }
        }
        .frame(width: 220, height: 160)
    }
}
