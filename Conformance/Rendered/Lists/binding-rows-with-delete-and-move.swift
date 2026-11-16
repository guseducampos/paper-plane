import SwiftUI

struct Chore: Identifiable {
    let id: Int
    var name: String
    var done: Bool
}

struct ContentView: View {
    @State private var chores = [Chore(id: 1, name: "Dishes", done: true), Chore(id: 2, name: "Laundry", done: false), Chore(id: 3, name: "Plants", done: true)]

    var body: some View {
        List {
            ForEach($chores) { $chore in
                Toggle(chore.name, isOn: $chore.done)
            }
            .onDelete { offsets in
                chores.remove(atOffsets: offsets)
            }
            .onMove { source, destination in
                chores.move(fromOffsets: source, toOffset: destination)
            }
        }
        .frame(width: 220, height: 140)
        .padding()
    }
}
