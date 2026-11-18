import SwiftUI

struct Repeated<Name: Hashable, Content: View>: View {
    let names: [Name]
    let content: () -> Content

    init(names: [Name], @ViewBuilder content: @escaping () -> Content) {
        self.names = names
        self.content = content
    }

    var body: some View {
        VStack {
            ForEach(names, id: \.self) { name in
                HStack {
                    Text("Row \(names.firstIndex(of: name) ?? -1)")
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
