import SwiftUI

struct Chore: Identifiable {
    let id: Int
    var title: String { "Chore \(id)" }
}

struct ContentView: View {
    @State private var chores = (0..<5000).map { Chore(id: $0) }

    var body: some View {
        List {
            ForEach(chores) { chore in
                HStack {
                    Text(chore.title)
                    Spacer()
                    Text("#\(chore.id)")
                        .foregroundStyle(.secondary)
                }
            }
            .onDelete { offsets in
                chores.remove(atOffsets: offsets)
            }
            .onMove { source, destination in
                chores.move(fromOffsets: source, toOffset: destination)
            }
        }
        .frame(width: 320, height: 360)
    }
}
