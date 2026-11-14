import SwiftUI

struct Habit: Identifiable {
    let id: Int
    var name: String
    var streak: Int
    var doneToday: Bool
    var icon: String
}

struct HabitRow: View {
    let habit: Habit

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: habit.doneToday ? "checkmark.circle.fill" : "circle")
                .font(.title2)
                .foregroundStyle(habit.doneToday ? .green : .gray)
            Image(systemName: habit.icon)
                .frame(width: 20)
            VStack(alignment: .leading) {
                Text(habit.name)
                    .strikethrough(habit.doneToday)
                Text("\(habit.streak) day streak")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if habit.streak >= 7 {
                Label("\(habit.streak)", systemImage: "flame.fill")
                    .foregroundStyle(.orange)
                    .font(.caption.bold())
            }
        }
        .padding(.vertical, 4)
    }
}

struct ContentView: View {
    @State private var habits = [
        Habit(id: 1, name: "Read", streak: 12, doneToday: true, icon: "book"),
        Habit(id: 2, name: "Run", streak: 3, doneToday: false, icon: "figure.run"),
        Habit(id: 3, name: "Meditate", streak: 0, doneToday: false, icon: "leaf"),
        Habit(id: 4, name: "Practice", streak: 8, doneToday: true, icon: "music.note"),
    ]

    var completed: Int { habits.filter { $0.doneToday }.count }
    var bestStreak: Int { habits.map { $0.streak }.max() ?? 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Today").font(.title.bold())
                Spacer()
                Text("\(completed)/\(habits.count)")
                    .font(.headline)
                    .monospacedDigit()
            }
            ProgressView(value: Double(completed), total: Double(habits.count))
                .tint(completed == habits.count ? .green : .accentColor)
            Text("Best streak: \(bestStreak) days")
                .font(.footnote)
                .foregroundStyle(.secondary)
            ForEach(habits) { habit in
                HabitRow(habit: habit)
                Divider()
            }
        }
        .padding()
        .frame(width: 320)
    }
}
