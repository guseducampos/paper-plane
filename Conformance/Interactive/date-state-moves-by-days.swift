import SwiftUI

struct Entry: Identifiable {
    let id: Int
    let date: Date
}

struct ContentView: View {
    @State private var day = Date(timeIntervalSince1970: 1_700_000_000)
    @State private var entries: [Entry] = []
    @State private var visited: Set<Date> = []

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button("Next day") {
                day = Calendar.current.date(byAdding: .day, value: 1, to: day) ?? day
                visited.insert(Calendar.current.startOfDay(for: day))
            }
            Button("Log") {
                entries.insert(Entry(id: entries.count, date: day), at: 0)
            }
            Text(day.formatted(date: .complete, time: .omitted))
            Text("\(visited.count) visited, \(entries.count) logged")
            ForEach(entries.sorted { $0.date < $1.date }) { entry in
                Text(entry.date.formatted(.dateTime.day().month()))
            }
        }
        .padding()
        .onChange(of: day) { old, new in print(new.timeIntervalSince(old)) }
    }
}
