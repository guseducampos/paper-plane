import SwiftUI

struct Reminder: Identifiable, Hashable {
    let id = UUID()
    var title: String
    var notes: String = ""
    var dueDate: Date?
    var isCompleted = false
    var priority: Priority = .none

    enum Priority: String, CaseIterable, Identifiable {
        case none = "None"
        case low = "Low"
        case medium = "Medium"
        case high = "High"
        var id: Self { self }

        var marks: String {
            switch self {
            case .none: ""
            case .low: "!"
            case .medium: "!!"
            case .high: "!!!"
            }
        }
    }
}

struct ReminderList: Identifiable, Hashable {
    let id = UUID()
    var name: String
    var color: Color
    var symbol: String
    var reminders: [Reminder]
}

struct ReminderRow: View {
    @Binding var reminder: Reminder

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Button {
                withAnimation { reminder.isCompleted.toggle() }
            } label: {
                Image(systemName: reminder.isCompleted ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(reminder.isCompleted ? Color.accentColor : .secondary)
                    .font(.title3)
            }
            .buttonStyle(.plain)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    if reminder.priority != .none {
                        Text(reminder.priority.marks).foregroundStyle(.orange).bold()
                    }
                    TextField("Reminder", text: $reminder.title)
                        .textFieldStyle(.plain)
                        .strikethrough(reminder.isCompleted)
                        .foregroundStyle(reminder.isCompleted ? .secondary : .primary)
                }
                if let due = reminder.dueDate {
                    Text(due, format: .dateTime.month().day().hour().minute())
                        .font(.caption)
                        .foregroundStyle(due < .now && !reminder.isCompleted ? .red : .secondary)
                }
            }
        }
        .padding(.vertical, 2)
    }
}

struct NewReminderSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var notes = ""
    @State private var hasDueDate = false
    @State private var dueDate = Date().addingTimeInterval(3600)
    @State private var priority = Reminder.Priority.none
    let onAdd: (Reminder) -> Void

    var body: some View {
        Form {
            TextField("Title", text: $title)
            TextField("Notes", text: $notes, axis: .vertical)
                .lineLimit(2...4)
            Toggle("Due date", isOn: $hasDueDate)
            if hasDueDate {
                DatePicker("Date", selection: $dueDate, displayedComponents: [.date, .hourAndMinute])
            }
            Picker("Priority", selection: $priority) {
                ForEach(Reminder.Priority.allCases) { priority in
                    Text(priority.rawValue).tag(priority)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 380)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Add") {
                    onAdd(Reminder(title: title, notes: notes, dueDate: hasDueDate ? dueDate : nil, priority: priority))
                    dismiss()
                }
                .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }
}

struct ListDetailView: View {
    @Binding var list: ReminderList
    @State private var showCompleted = true
    @State private var isAdding = false

    var visibleIndices: [Int] {
        list.reminders.indices.filter { showCompleted || !list.reminders[$0].isCompleted }
    }

    var body: some View {
        List {
            ForEach($list.reminders) { $reminder in
                if showCompleted || !reminder.isCompleted {
                    ReminderRow(reminder: $reminder)
                }
            }
            .onDelete { list.reminders.remove(atOffsets: $0) }
            .onMove { list.reminders.move(fromOffsets: $0, toOffset: $1) }
        }
        .navigationTitle(list.name)
        .toolbar {
            Toggle(isOn: $showCompleted) {
                Label("Show Completed", systemImage: "checkmark.circle")
            }
            Button("New Reminder", systemImage: "plus") { isAdding = true }
        }
        .sheet(isPresented: $isAdding) {
            NewReminderSheet { list.reminders.append($0) }
        }
        .overlay {
            if list.reminders.isEmpty {
                ContentUnavailableView("No Reminders", systemImage: "checklist")
            }
        }
    }
}

struct ContentView: View {
    @State private var lists: [ReminderList] = [
        ReminderList(name: "Today", color: .blue, symbol: "calendar", reminders: [
            Reminder(title: "Call the dentist", dueDate: Date().addingTimeInterval(7200), priority: .high),
            Reminder(title: "Buy oat milk"),
            Reminder(title: "Water the plants", isCompleted: true),
        ]),
        ReminderList(name: "Work", color: .orange, symbol: "briefcase", reminders: [
            Reminder(title: "Review pull request", priority: .medium),
            Reminder(title: "Prepare slides for Friday", dueDate: Date().addingTimeInterval(86400 * 2)),
        ]),
        ReminderList(name: "Groceries", color: .green, symbol: "cart", reminders: []),
    ]
    @State private var selection: ReminderList.ID?

    var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                Section("My Lists") {
                    ForEach(lists) { list in
                        HStack {
                            Image(systemName: list.symbol)
                                .foregroundStyle(.white)
                                .frame(width: 24, height: 24)
                                .background(list.color, in: Circle())
                            Text(list.name)
                            Spacer()
                            Text("\(list.reminders.filter { !$0.isCompleted }.count)")
                                .foregroundStyle(.secondary)
                        }
                        .tag(list.id)
                    }
                }
            }
            .navigationTitle("Reminders")
        } detail: {
            if let index = lists.firstIndex(where: { $0.id == selection }) {
                ListDetailView(list: $lists[index])
            } else {
                Text("Select a list").foregroundStyle(.secondary)
            }
        }
        .onAppear { selection = lists.first?.id }
    }
}
