import SwiftUI

struct Item: Identifiable {
    let id: Int
    let title: String
    let detail: String
}

struct ContentView: View {
    @State private var expanded = false
    @State private var presses = 0
    @State private var items = (0..<60).map { Item(id: $0, title: "Item \($0)", detail: "Details for item \($0)") }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button(expanded ? "Collapse" : "Expand") {
                withAnimation(.easeInOut(duration: 0.3)) { expanded.toggle() }
                presses += 1
            }
            Text("Pressed \(presses) times")
                .font(.headline)
            ForEach(items) { item in
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(item.title)
                        Spacer()
                        Image(systemName: expanded ? "chevron.up" : "chevron.down")
                    }
                    if expanded {
                        Text(item.detail)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .transition(.opacity)
                    }
                }
                .padding(.vertical, 2)
            }
        }
        .padding()
        .frame(width: 360, alignment: .leading)
    }
}
