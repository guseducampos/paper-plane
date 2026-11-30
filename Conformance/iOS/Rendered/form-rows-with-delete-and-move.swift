import SwiftUI

struct Chore: Identifiable {
    let id: Int
    var title: String { "Chore \(id)" }
}

struct ContentView: View {
    @State private var chores = (0..<5000).map { Chore(id: $0) }
    @State private var reminders = true

    var body: some View {
        NavigationStack {
            Form {
                Section("Settings") {
                    Toggle("Reminders", isOn: $reminders)
                }
                Section("Chores") {
                    ForEach(chores) { chore in
                        HStack {
                            Image(systemName: "checkmark.circle")
                                .foregroundStyle(.white)
                                .frame(width: 28, height: 28)
                                .background(Color.green.gradient, in: .rect(cornerRadius: 6))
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
            }
            .navigationTitle("Chores")
        }
    }
}
