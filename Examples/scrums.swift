import SwiftUI

enum Theme: String, CaseIterable, Identifiable {
    case bubblegum, buttercup, lavender, orange, periwinkle, poppy, seafoam, sky, tan, teal

    var mainColor: Color {
        switch self {
        case .bubblegum: .pink
        case .buttercup: .yellow
        case .lavender: .purple
        case .orange: .orange
        case .periwinkle: .indigo
        case .poppy: .red
        case .seafoam: .mint
        case .sky: .cyan
        case .tan: .brown
        case .teal: .teal
        }
    }

    var accentColor: Color {
        switch self {
        case .poppy, .periwinkle, .lavender: .white
        default: .black
        }
    }

    var name: String { rawValue.capitalized }
    var id: String { rawValue }
}

struct Attendee: Identifiable, Hashable {
    let id: Int
    var name: String
}

struct DailyScrum: Identifiable, Hashable {
    let id: Int
    var title: String
    var attendees: [Attendee]
    var lengthInMinutes: Int
    var theme: Theme

    static let sampleData: [DailyScrum] = [
        DailyScrum(id: 1, title: "Design", attendees: [Attendee(id: 1, name: "Cathy"), Attendee(id: 2, name: "Daisy"), Attendee(id: 3, name: "Simon"), Attendee(id: 4, name: "Jonathan")], lengthInMinutes: 10, theme: .buttercup),
        DailyScrum(id: 2, title: "App Dev", attendees: [Attendee(id: 5, name: "Katie"), Attendee(id: 6, name: "Gray"), Attendee(id: 7, name: "Euna"), Attendee(id: 8, name: "Luis")], lengthInMinutes: 5, theme: .orange),
        DailyScrum(id: 3, title: "Web Dev", attendees: [Attendee(id: 9, name: "Chella"), Attendee(id: 10, name: "Chris"), Attendee(id: 11, name: "Eden")], lengthInMinutes: 5, theme: .poppy),
    ]
}

struct CardView: View {
    let scrum: DailyScrum

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(scrum.title)
                .font(.headline)
            HStack {
                Label("\(scrum.attendees.count)", systemImage: "person.3")
                Spacer()
                Label("\(scrum.lengthInMinutes) min", systemImage: "clock")
            }
            .font(.caption)
        }
        .padding()
        .foregroundStyle(scrum.theme.accentColor)
        .background(scrum.theme.mainColor, in: RoundedRectangle(cornerRadius: 10))
    }
}

struct DetailEditView: View {
    @Binding var scrum: DailyScrum
    @State private var newAttendeeName = ""

    var body: some View {
        Form {
            Section("Meeting Info") {
                TextField("Title", text: $scrum.title)
                Stepper("\(scrum.lengthInMinutes) minutes", value: $scrum.lengthInMinutes, in: 5...30)
                Picker("Theme", selection: $scrum.theme) {
                    ForEach(Theme.allCases) { theme in
                        Text(theme.name).tag(theme)
                    }
                }
            }
            Section("Attendees") {
                ForEach(scrum.attendees) { attendee in
                    Text(attendee.name)
                }
                .onDelete { indices in
                    scrum.attendees.remove(atOffsets: indices)
                }
                HStack {
                    TextField("New Attendee", text: $newAttendeeName)
                    Button("Add", systemImage: "plus.circle.fill") {
                        let next = (scrum.attendees.map(\.id).max() ?? 0) + 1
                        scrum.attendees.append(Attendee(id: next, name: newAttendeeName))
                        newAttendeeName = ""
                    }
                    .labelStyle(.iconOnly)
                    .disabled(newAttendeeName.isEmpty)
                }
            }
        }
    }
}

struct MeetingView: View {
    let scrum: DailyScrum
    @State private var secondsElapsed = 0
    @State private var speakerIndex = 0
    @State private var isRunning = false

    var totalSeconds: Int { scrum.lengthInMinutes * 60 }
    var secondsRemaining: Int { max(totalSeconds - secondsElapsed, 0) }

    var body: some View {
        VStack(spacing: 16) {
            ProgressView(value: Double(secondsElapsed), total: Double(totalSeconds))
            HStack {
                VStack(alignment: .leading) {
                    Text("Seconds Elapsed").font(.caption)
                    Label("\(secondsElapsed)", systemImage: "hourglass.tophalf.fill")
                }
                Spacer()
                VStack(alignment: .trailing) {
                    Text("Seconds Remaining").font(.caption)
                    Label("\(secondsRemaining)", systemImage: "hourglass.bottomhalf.fill")
                }
            }
            Circle()
                .strokeBorder(scrum.theme.accentColor.opacity(0.4), lineWidth: 20)
                .overlay {
                    VStack {
                        Text(scrum.attendees.isEmpty ? "No one" : scrum.attendees[speakerIndex].name)
                            .font(.title)
                        Text("is speaking")
                    }
                }
                .frame(height: 180)
            HStack {
                Button(isRunning ? "Pause" : "Start", systemImage: isRunning ? "pause.fill" : "play.fill") {
                    isRunning.toggle()
                }
                Button("Next Speaker", systemImage: "forward.fill") {
                    speakerIndex = (speakerIndex + 1) % max(scrum.attendees.count, 1)
                }
            }
        }
        .padding()
        .foregroundStyle(scrum.theme.accentColor)
        .background(scrum.theme.mainColor, in: RoundedRectangle(cornerRadius: 16))
        .padding()
        .navigationTitle(scrum.title)
        .task(id: isRunning) {
            while isRunning && secondsRemaining > 0 {
                try? await Task.sleep(for: .seconds(1))
                if isRunning {
                    secondsElapsed += 1
                }
            }
        }
    }
}

struct DetailView: View {
    @Binding var scrum: DailyScrum
    @State private var editingScrum = DailyScrum(id: 0, title: "", attendees: [], lengthInMinutes: 5, theme: .sky)
    @State private var isPresentingEditView = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Meeting Info").font(.headline)
                    Spacer()
                    Button("Edit") {
                        editingScrum = scrum
                        isPresentingEditView = true
                    }
                }
                NavigationLink {
                    MeetingView(scrum: scrum)
                } label: {
                    Label("Start Meeting", systemImage: "timer")
                        .font(.headline)
                }
                HStack {
                    Label("Length", systemImage: "clock")
                    Spacer()
                    Text("\(scrum.lengthInMinutes) minutes")
                }
                HStack {
                    Label("Theme", systemImage: "paintpalette")
                    Spacer()
                    Text(scrum.theme.name)
                        .padding(4)
                        .foregroundStyle(scrum.theme.accentColor)
                        .background(scrum.theme.mainColor, in: RoundedRectangle(cornerRadius: 4))
                }
                Divider()
                Text("Attendees").font(.headline)
                ForEach(scrum.attendees) { attendee in
                    Label(attendee.name, systemImage: "person")
                }
            }
            .padding()
        }
        .navigationTitle(scrum.title)
        .sheet(isPresented: $isPresentingEditView) {
            VStack {
                DetailEditView(scrum: $editingScrum)
                HStack {
                    Button("Cancel") { isPresentingEditView = false }
                    Spacer()
                    Button("Done") {
                        scrum = editingScrum
                        isPresentingEditView = false
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()
            }
            .frame(width: 420, height: 460)
        }
    }
}

struct ContentView: View {
    @State private var scrums = DailyScrum.sampleData

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    Button("New Scrum", systemImage: "plus") {
                        let next = (scrums.map(\.id).max() ?? 0) + 1
                        scrums.append(DailyScrum(id: next, title: "New Scrum", attendees: [], lengthInMinutes: 5, theme: .sky))
                    }
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    ForEach($scrums) { $scrum in
                        NavigationLink {
                            DetailView(scrum: $scrum)
                        } label: {
                            CardView(scrum: scrum)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding()
            }
            .navigationTitle("Daily Scrums")
        }
        .frame(minWidth: 520, minHeight: 600)
    }
}
