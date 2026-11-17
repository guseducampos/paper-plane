import SwiftUI

struct Reminder: Identifiable, Hashable {
    let id = UUID()
    var title: String
    var notes = ""
    var dueDate: Date?
    var isFlagged = false
    var isCompleted = false
}

struct ReminderList: Identifiable, Hashable {
    let id = UUID()
    var name: String
    var color: Color
    var symbol: String
    var reminders: [Reminder]
}

enum SmartList: String, CaseIterable, Identifiable {
    case today = "Today"
    case scheduled = "Scheduled"
    case all = "All"
    case flagged = "Flagged"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .today: "calendar.circle.fill"
        case .scheduled: "calendar.badge.clock"
        case .all: "tray.circle.fill"
        case .flagged: "flag.circle.fill"
        }
    }

    var color: Color {
        switch self {
        case .today: .blue
        case .scheduled: .red
        case .all: .gray
        case .flagged: .orange
        }
    }
}

@MainActor
@Observable
final class RemindersStore {
    var lists: [ReminderList] = [
        ReminderList(name: "Groceries", color: .green, symbol: "cart.fill", reminders: [
            Reminder(title: "Oat milk"),
            Reminder(title: "Bananas", isFlagged: true),
            Reminder(title: "Sourdough loaf", isCompleted: true),
        ]),
        ReminderList(name: "Work", color: .blue, symbol: "briefcase.fill", reminders: [
            Reminder(title: "Send the weekly update", notes: "Include the chart from Monday", dueDate: Date(timeIntervalSince1970: 1_700_000_000)),
            Reminder(title: "Review the onboarding flow", dueDate: Date(timeIntervalSince1970: 1_700_000_000).addingTimeInterval(86_400 * 2)),
        ]),
        ReminderList(name: "Home", color: .orange, symbol: "house.fill", reminders: [
            Reminder(title: "Water the plants", dueDate: Date(timeIntervalSince1970: 1_700_000_000), isFlagged: true),
        ]),
    ]

    var allReminders: [Reminder] { lists.flatMap(\.reminders) }

    func count(for smart: SmartList) -> Int {
        let open = allReminders.filter { !$0.isCompleted }
        switch smart {
        case .today: return open.filter { $0.dueDate.map { Calendar.current.isDateInToday($0) } ?? false }.count
        case .scheduled: return open.filter { $0.dueDate != nil }.count
        case .all: return open.count
        case .flagged: return open.filter(\.isFlagged).count
        }
    }
}

struct SmartListTile: View {
    let smart: SmartList
    let count: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: smart.symbol)
                    .font(.title)
                    .foregroundStyle(smart.color)
                Spacer()
                Text("\(count)")
                    .font(.title.bold())
            }
            Text(smart.rawValue)
                .font(.headline)
                .foregroundStyle(.secondary)
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 12))
    }
}

struct ReminderRow: View {
    @Binding var reminder: Reminder
    let tint: Color

    var body: some View {
        HStack(alignment: .top) {
            Button {
                withAnimation { reminder.isCompleted.toggle() }
            } label: {
                Image(systemName: reminder.isCompleted ? "largecircle.fill.circle" : "circle")
                    .font(.title2)
                    .foregroundStyle(reminder.isCompleted ? tint : .secondary)
            }
            .buttonStyle(.plain)
            VStack(alignment: .leading, spacing: 2) {
                TextField("Title", text: $reminder.title, axis: .vertical)
                    .lineLimit(1...3)
                    .foregroundStyle(reminder.isCompleted ? .secondary : .primary)
                if !reminder.notes.isEmpty {
                    Text(reminder.notes)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                if let due = reminder.dueDate {
                    Text(due, format: .dateTime.month().day().hour().minute())
                        .font(.subheadline)
                        .foregroundStyle(due < .now ? .red : .secondary)
                }
            }
            Spacer()
            if reminder.isFlagged {
                Image(systemName: "flag.fill")
                    .foregroundStyle(.orange)
            }
        }
    }
}

struct ReminderDetailView: View {
    @Binding var reminder: Reminder
    @Environment(\.dismiss) private var dismiss
    @State private var hasDueDate = false
    @State private var dueDate = Date(timeIntervalSince1970: 1_700_000_000)

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Title", text: $reminder.title)
                    TextField("Notes", text: $reminder.notes, axis: .vertical)
                        .lineLimit(2...4)
                }
                Section {
                    Toggle(isOn: $hasDueDate) {
                        Label("Date", systemImage: "calendar")
                    }
                    if hasDueDate {
                        DatePicker("Due", selection: $dueDate)
                            .datePickerStyle(.graphical)
                    }
                    Toggle(isOn: $reminder.isFlagged) {
                        Label("Flag", systemImage: "flag.fill")
                    }
                }
            }
            .navigationTitle("Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        reminder.dueDate = hasDueDate ? dueDate : nil
                        dismiss()
                    }
                }
            }
            .onAppear {
                hasDueDate = reminder.dueDate != nil
                dueDate = reminder.dueDate ?? Date(timeIntervalSince1970: 1_700_000_000)
            }
        }
        .presentationDetents([.medium, .large])
    }
}

struct ListDetailView: View {
    @Binding var list: ReminderList
    @State private var editing: Reminder?
    @State private var newTitle = ""

    var body: some View {
        List {
            ForEach($list.reminders) { $reminder in
                ReminderRow(reminder: $reminder, tint: list.color)
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            list.reminders.removeAll { $0.id == reminder.id }
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                        Button {
                            reminder.isFlagged.toggle()
                        } label: {
                            Label("Flag", systemImage: "flag")
                        }
                        .tint(.orange)
                        Button {
                            editing = reminder
                        } label: {
                            Label("Details", systemImage: "info.circle")
                        }
                    }
            }
            .onMove { list.reminders.move(fromOffsets: $0, toOffset: $1) }
            HStack {
                Image(systemName: "plus.circle.fill")
                    .foregroundStyle(list.color)
                    .font(.title2)
                TextField("New Reminder", text: $newTitle)
                    .onSubmit {
                        guard !newTitle.isEmpty else { return }
                        list.reminders.append(Reminder(title: newTitle))
                        newTitle = ""
                    }
            }
        }
        .listStyle(.plain)
        .navigationTitle(list.name)
        .toolbar { EditButton() }
        .sheet(item: $editing) { selected in
            if let index = list.reminders.firstIndex(where: { $0.id == selected.id }) {
                ReminderDetailView(reminder: $list.reminders[index])
            }
        }
    }
}

struct ContentView: View {
    @State private var store = RemindersStore()

    var body: some View {
        NavigationStack {
            List {
                Section {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        ForEach(SmartList.allCases) { smart in
                            SmartListTile(smart: smart, count: store.count(for: smart))
                        }
                    }
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }
                Section("My Lists") {
                    ForEach($store.lists) { $list in
                        NavigationLink {
                            ListDetailView(list: $list)
                        } label: {
                            HStack {
                                Image(systemName: list.symbol)
                                    .foregroundStyle(.white)
                                    .frame(width: 30, height: 30)
                                    .background(list.color, in: .circle)
                                Text(list.name)
                                Spacer()
                                Text("\(list.reminders.filter { !$0.isCompleted }.count)")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .onDelete { store.lists.remove(atOffsets: $0) }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Reminders")
            .toolbar {
                ToolbarItem(placement: .bottomBar) {
                    Button("Add List") {
                        store.lists.append(ReminderList(name: "New List", color: .purple, symbol: "list.bullet", reminders: []))
                    }
                }
            }
        }
    }
}
