import SwiftUI

struct ContentView: View {
    @State private var items: [String] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(items, id: \.self) { item in
                Text(item)
            }
            Button("More") { items.append("Item \(items.count + 1)") }
        }
        .padding()
        .onAppear {
            items = ["Apples", "Pears"]
            print("loaded", items.count)
        }
    }
}
