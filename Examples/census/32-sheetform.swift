import SwiftUI

struct Event: Identifiable {
    let id = UUID()
    var title: String
    var date: Date
    var allDay: Bool
}

struct EventForm: View {
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var date = Date()
    @State private var allDay = false
    var onSave: (Event) -> Void

    var body: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $title)
                Toggle("All day", isOn: $allDay)
                DatePicker("Date", selection: $date, displayedComponents: allDay ? .date : [.date, .hourAndMinute])
            }
            .navigationTitle("New Event")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(Event(title: title, date: date, allDay: allDay))
                        dismiss()
                    }
                    .disabled(title.isEmpty)
                }
            }
        }
    }
}

struct ContentView: View {
    @State private var events: [Event] = []
    @State private var showingForm = false

    var body: some View {
        NavigationStack {
            List(events) { event in
                VStack(alignment: .leading) {
                    Text(event.title)
                    Text(event.date.formatted(date: .abbreviated, time: event.allDay ? .omitted : .shortened))
                        .font(.caption)
                }
            }
            .overlay {
                if events.isEmpty { Text("No events yet") }
            }
            .navigationTitle("Events")
            .toolbar {
                Button("Add", systemImage: "plus") { showingForm = true }
            }
            .sheet(isPresented: $showingForm) {
                EventForm { events.append($0) }
                    .presentationDetents([.medium])
            }
        }
    }
}
