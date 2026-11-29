import SwiftUI

struct Item: Identifiable {
    let id: Int
    let name: String
}

struct ContentView: View {
    @State private var selected = -1
    private let items = (0..<3000).map { Item(id: $0, name: "Item \($0)") }

    var body: some View {
        VStack(spacing: 0) {
            Text("Selected \(selected)")
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(items) { item in
                        HStack {
                            if item.id < 50 {
                                Text(item.name)
                            } else {
                                Button(item.name) { selected = item.id }
                            }
                            Spacer()
                            Text(selected == item.id ? "chosen" : "")
                        }
                        .frame(height: 30)
                    }
                }
            }
            .frame(height: 200)
        }
        .frame(width: 300)
    }
}
