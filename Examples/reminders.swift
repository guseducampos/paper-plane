import SwiftUI

enum Priority: String, CaseIterable, Identifiable {
    case none = "None"
    case low = "Low"
    case medium = "Medium"
    case high = "High"

    var id: String { rawValue }

    var marks: String {
        switch self {
        case .none: ""
        case .low: "!"
        case .medium: "!!"
        case .high: "!!!"
        }
    }
}

struct Reminder: Identifiable, Hashable {
    let id: Int
    var title: String
    var dueDate: Date?
    var isCompleted = false
    var priority: Priority = .none
}

struct ReminderList: Identifiable, Hashable {
    let id: Int
    var name: String
    var color: Color
    var symbol: String
    var reminders: [Reminder]

    static let samples: [ReminderList] = [
        ReminderList(id: 1, name: "Today", color: .blue, symbol: "calendar", reminders: [
            Reminder(id: 1, title: "Call the dentist", dueDate: Date(timeIntervalSince1970: 1_700_000_000), priority: .high),
            Reminder(id: 2, title: "Buy oat milk"),
            Reminder(id: 3, title: "Water the plants", isCompleted: true),
        ]),
        ReminderList(id: 2, name: "Work", color: .orange, symbol: "briefcase", reminders: [
            Reminder(id: 4, title: "Review pull request", priority: .medium),
            Reminder(id: 5, title: "Prepare slides for Friday", dueDate: Date(timeIntervalSince1970: 1_700_200_000)),
        ]),
        ReminderList(id: 3, name: "Groceries", color: .green, symbol: "cart", reminders: []),
    ]
}

struct ReminderRow: View {
    @Binding var reminder: Reminder

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Button {
                reminder.isCompleted.toggle()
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
                    Text(reminder.title)
                        .strikethrough(reminder.isCompleted)
                        .foregroundStyle(reminder.isCompleted ? .secondary : .primary)
                }
                if let due = reminder.dueDate {
                    Text(due.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
        }
        .padding(.vertical, 2)
    }
}

struct NewReminderSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var hasDueDate = false
    @State private var dueDate = Date(timeIntervalSince1970: 1_700_000_000)
    @State private var priority = Priority.none
    let onAdd: (String, Date?, Priority) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("New Reminder").font(.headline)
            TextField("Title", text: $title)
                .textFieldStyle(.roundedBorder)
            Toggle("Due date", isOn: $hasDueDate)
            if hasDueDate {
                DatePicker("Date", selection: $dueDate, displayedComponents: [.date, .hourAndMinute])
            }
            Picker("Priority", selection: $priority) {
                ForEach(Priority.allCases) { priority in
                    Text(priority.rawValue).tag(priority)
                }
            }
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                Button("Add") {
                    onAdd(title, hasDueDate ? dueDate : nil, priority)
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding()
        .frame(width: 360)
    }
}

struct ListDetailView: View {
    @Binding var list: ReminderList
    @State private var showCompleted = true
    @State private var isAdding = false
    @State private var quickTitle = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(list.name)
                    .font(.largeTitle.bold())
                    .foregroundStyle(list.color)
                Spacer()
                Toggle("Show Completed", isOn: $showCompleted)
            }
            .padding()
            List {
                ForEach($list.reminders) { $reminder in
                    if showCompleted || !reminder.isCompleted {
                        ReminderRow(reminder: $reminder)
                    }
                }
                .onDelete { list.reminders.remove(atOffsets: $0) }
                .onMove { list.reminders.move(fromOffsets: $0, toOffset: $1) }
            }
            .overlay {
                if list.reminders.isEmpty {
                    Text("No Reminders").font(.title3).foregroundStyle(.secondary)
                }
            }
            HStack {
                TextField("Quick add", text: $quickTitle)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit { addQuick() }
                Button("Add", systemImage: "plus") { addQuick() }
                Button("Details…") { isAdding = true }
            }
            .padding()
        }
        .sheet(isPresented: $isAdding) {
            NewReminderSheet { title, due, priority in
                list.reminders.append(Reminder(id: nextID, title: title, dueDate: due, priority: priority))
            }
        }
    }

    var nextID: Int {
        (list.reminders.map(\.id).max() ?? 0) + 1
    }

    func addQuick() {
        guard !quickTitle.isEmpty else { return }
        list.reminders.append(Reminder(id: nextID, title: quickTitle))
        quickTitle = ""
    }
}

struct ContentView: View {
    @State private var lists = ReminderList.samples
    @State private var selection: Int? = 1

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
        } detail: {
            if let index = lists.firstIndex(where: { $0.id == selection }) {
                ListDetailView(list: $lists[index])
            } else {
                Text("Select a list").foregroundStyle(.secondary)
            }
        }
        .frame(minWidth: 760, minHeight: 520)
    }
}
