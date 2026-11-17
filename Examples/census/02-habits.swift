import SwiftUI

struct Habit: Identifiable {
    let id = UUID()
    let name: String
    let icon: String
    var streak: Int
    var doneToday: Bool
}

struct HabitRow: View {
    @Binding var habit: Habit

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: habit.icon)
                .font(.title2)
                .frame(width: 40, height: 40)
                .background(Color.accentColor.opacity(0.15))
                .clipShape(Circle())
            VStack(alignment: .leading) {
                Text(habit.name).font(.headline)
                Text("\(habit.streak) day streak")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
            Button {
                habit.doneToday.toggle()
                habit.streak += habit.doneToday ? 1 : -1
            } label: {
                Image(systemName: habit.doneToday ? "checkmark.circle.fill" : "circle")
                    .font(.title)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 4)
    }
}

struct ContentView: View {
    @State private var habits = [
        Habit(name: "Meditate", icon: "brain.head.profile", streak: 4, doneToday: false),
        Habit(name: "Read", icon: "book", streak: 12, doneToday: true),
        Habit(name: "Run", icon: "figure.run", streak: 2, doneToday: false),
        Habit(name: "Water", icon: "drop", streak: 7, doneToday: true)
    ]

    var completion: Double {
        Double(habits.filter(\.doneToday).count) / Double(habits.count)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Today").font(.largeTitle).bold()
            ProgressView(value: completion) {
                Text("\(Int(completion * 100))% complete")
            }
            List($habits) { $habit in
                HabitRow(habit: $habit)
            }
            .listStyle(.plain)
        }
        .padding()
    }
}
