import SwiftUI

struct SetEntry: Identifiable {
    let id = UUID()
    var reps: Int
    var weight: Double
}

struct Exercise: Identifiable {
    let id = UUID()
    var name: String
    var sets: [SetEntry]
}

struct ExerciseCard: View {
    @Binding var exercise: Exercise

    var body: some View {
        VStack(alignment: .leading) {
            Text(exercise.name).font(.headline)
            ForEach($exercise.sets) { $set in
                HStack {
                    Stepper("\(set.reps) reps", value: $set.reps, in: 1...30)
                    TextField("kg", value: $set.weight, format: .number)
                        .frame(width: 60)
                        .textFieldStyle(.roundedBorder)
                }
            }
            Button {
                exercise.sets.append(SetEntry(reps: 8, weight: 20))
            } label: {
                Label("Add set", systemImage: "plus")
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
    }
}

struct ContentView: View {
    @State private var exercises = [
        Exercise(name: "Bench press", sets: [SetEntry(reps: 8, weight: 60)]),
        Exercise(name: "Squat", sets: [SetEntry(reps: 5, weight: 80), SetEntry(reps: 5, weight: 80)])
    ]

    var totalVolume: Double {
        exercises.flatMap(\.sets).reduce(0) { $0 + Double($1.reps) * $1.weight }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Text("Volume: \(Int(totalVolume)) kg").font(.title2)
                ForEach($exercises) { $exercise in
                    ExerciseCard(exercise: $exercise)
                }
            }
            .padding()
        }
    }
}
