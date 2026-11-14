import SwiftUI

struct Habit: Identifiable {
    let id: Int
    var name: String
    var streak: Int
    var doneToday: Bool
}

struct ContentView: View {
    @State private var habits = [
        Habit(id: 1, name: "Read", streak: 12, doneToday: true),
        Habit(id: 2, name: "Run", streak: 3, doneToday: false),
        Habit(id: 3, name: "Meditate", streak: 0, doneToday: false),
    ]

    var completed: Int { habits.filter { $0.doneToday }.count }

    func toggle(_ index: Int) {
        habits[index].doneToday.toggle()
        habits[index].streak += habits[index].doneToday ? 1 : -1
        print("\(habits[index].name): \(habits[index].doneToday)")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Today").font(.title.bold())
                Spacer()
                Text("\(completed)/\(habits.count)")
            }
            ProgressView(value: Double(completed), total: Double(habits.count))
            ForEach(habits.indices, id: \.self) { index in
                Button {
                    toggle(index)
                } label: {
                    HStack {
                        Image(systemName: habits[index].doneToday ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(habits[index].doneToday ? .green : .gray)
                        Text(habits[index].name)
                        Text("\(habits[index].streak) days")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            if completed == habits.count {
                Label("All done!", systemImage: "star.fill")
                    .foregroundStyle(.orange)
            }
        }
        .padding()
        .frame(width: 300)
    }
}
