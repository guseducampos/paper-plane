import SwiftUI

struct Entry: Identifiable {
    let id: Int
}

struct ContentView: View {
    @State private var counter = 0
    @State private var entries = (0..<5000).map { Entry(id: $0) }

    var body: some View {
        VStack(spacing: 0) {
            Button("Counter \(counter)") { counter += 1 }
            Button("Delete first") { delete(at: IndexSet(integer: 0)) }
            List {
                ForEach(entries) { entry in
                    HStack {
                        Text("Entry \(entry.id)")
                        Spacer()
                        Text(entry.id.isMultiple(of: 2) ? "even" : "odd")
                    }
                }
                .onDelete(perform: delete)
            }
        }
        .frame(width: 400, height: 520)
    }

    func delete(at offsets: IndexSet) {
        entries.remove(atOffsets: offsets)
    }
}
