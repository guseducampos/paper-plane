import SwiftUI

enum Theme: String, CaseIterable, Identifiable {
    case bubblegum, buttercup, lavender, orange, periwinkle, seafoam, sky

    var id: String { rawValue }
    var name: String { rawValue.capitalized }

    var mainColor: Color {
        switch self {
        case .bubblegum: .pink
        case .buttercup: .yellow
        case .lavender: .purple
        case .orange: .orange
        case .periwinkle: .indigo
        case .seafoam: .mint
        case .sky: .cyan
        }
    }

    var accentColor: Color {
        switch self {
        case .buttercup, .orange, .seafoam, .sky: .black
        case .bubblegum, .lavender, .periwinkle: .white
        }
    }
}

struct Attendee: Identifiable, Hashable {
    let id = UUID()
    var name: String
}

struct DailyScrum: Identifiable, Hashable {
    let id = UUID()
    var title: String
    var attendees: [Attendee]
    var lengthInMinutes: Int
    var theme: Theme

    var lengthInMinutesAsDouble: Double {
        get { Double(lengthInMinutes) }
        set { lengthInMinutes = Int(newValue) }
    }

    static var emptyScrum: DailyScrum {
        DailyScrum(title: "", attendees: [], lengthInMinutes: 5, theme: .sky)
    }

    static let sampleData: [DailyScrum] = [
        DailyScrum(title: "Design", attendees: ["Cathy", "Daisy", "Simon", "Jonathan"].map { Attendee(name: $0) }, lengthInMinutes: 10, theme: .buttercup),
        DailyScrum(title: "App Dev", attendees: ["Katie", "Gray", "Euna", "Luis", "Darla"].map { Attendee(name: $0) }, lengthInMinutes: 5, theme: .orange),
        DailyScrum(title: "Web Dev", attendees: ["Chella", "Chris", "Christina", "Eden", "Karla", "Lindsey"].map { Attendee(name: $0) }, lengthInMinutes: 5, theme: .periwinkle),
    ]
}

struct TrailingIconLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack {
            configuration.title
            configuration.icon
        }
    }
}

extension LabelStyle where Self == TrailingIconLabelStyle {
    static var trailingIcon: Self { Self() }
}

struct CardView: View {
    let scrum: DailyScrum

    var body: some View {
        VStack(alignment: .leading) {
            Text(scrum.title)
                .font(.headline)
            Spacer()
            HStack {
                Label("\(scrum.attendees.count)", systemImage: "person.3")
                Spacer()
                Label("\(scrum.lengthInMinutes)", systemImage: "clock")
                    .labelStyle(.trailingIcon)
            }
            .font(.caption)
        }
        .padding()
        .foregroundStyle(scrum.theme.accentColor)
    }
}

struct DetailEditView: View {
    @Binding var scrum: DailyScrum
    @State private var newAttendeeName = ""

    var body: some View {
        Form {
            Section(header: Text("Meeting Info")) {
                TextField("Title", text: $scrum.title)
                HStack {
                    Slider(value: $scrum.lengthInMinutesAsDouble, in: 5...30, step: 1) {
                        Text("Length")
                    }
                    Spacer()
                    Text("\(scrum.lengthInMinutes) minutes")
                }
                Picker("Theme", selection: $scrum.theme) {
                    ForEach(Theme.allCases) { theme in
                        Text(theme.name).tag(theme)
                    }
                }
            }
            Section(header: Text("Attendees")) {
                ForEach(scrum.attendees) { attendee in
                    Text(attendee.name)
                }
                .onDelete { indices in
                    scrum.attendees.remove(atOffsets: indices)
                }
                HStack {
                    TextField("New Attendee", text: $newAttendeeName)
                    Button {
                        withAnimation {
                            scrum.attendees.append(Attendee(name: newAttendeeName))
                            newAttendeeName = ""
                        }
                    } label: {
                        Image(systemName: "plus.circle.fill")
                    }
                    .disabled(newAttendeeName.isEmpty)
                }
            }
        }
    }
}

struct MeetingView: View {
    let scrum: DailyScrum
    @State private var secondsElapsed = 0

    var totalSeconds: Int { scrum.lengthInMinutes * 60 }
    var secondsRemaining: Int { max(totalSeconds - secondsElapsed, 0) }

    var body: some View {
        VStack(spacing: 24) {
            ProgressView(value: Double(secondsElapsed), total: Double(totalSeconds))
                .tint(scrum.theme.accentColor)
            HStack {
                VStack(alignment: .leading) {
                    Text("Seconds Elapsed").font(.caption)
                    Label("\(secondsElapsed)", systemImage: "hourglass.tophalf.fill")
                }
                Spacer()
                VStack(alignment: .trailing) {
                    Text("Seconds Remaining").font(.caption)
                    Label("\(secondsRemaining)", systemImage: "hourglass.bottomhalf.fill")
                        .labelStyle(.trailingIcon)
                }
            }
            Circle()
                .strokeBorder(lineWidth: 24)
                .overlay {
                    Text(Duration.seconds(secondsRemaining), format: .time(pattern: .minuteSecond))
                        .font(.largeTitle.monospacedDigit())
                }
            Spacer()
        }
        .padding()
        .foregroundStyle(scrum.theme.accentColor)
        .background(scrum.theme.mainColor.gradient, in: .rect(cornerRadius: 16))
        .padding()
        .navigationBarTitleDisplayMode(.inline)
        .task {
            while secondsElapsed < totalSeconds {
                try? await Task.sleep(for: .seconds(1))
                if Task.isCancelled { return }
                secondsElapsed += 1
            }
        }
    }
}

struct DetailView: View {
    @Binding var scrum: DailyScrum
    @State private var editingScrum = DailyScrum.emptyScrum
    @State private var isPresentingEditView = false

    var body: some View {
        List {
            Section(header: Text("Meeting Info")) {
                NavigationLink(destination: MeetingView(scrum: scrum)) {
                    Label("Start Meeting", systemImage: "timer")
                        .font(.headline)
                        .foregroundStyle(Color.accentColor)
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
                        .background(scrum.theme.mainColor)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                }
            }
            Section(header: Text("Attendees")) {
                ForEach(scrum.attendees) { attendee in
                    Label(attendee.name, systemImage: "person")
                }
            }
        }
        .navigationTitle(scrum.title)
        .toolbar {
            Button("Edit") {
                isPresentingEditView = true
                editingScrum = scrum
            }
        }
        .sheet(isPresented: $isPresentingEditView) {
            NavigationStack {
                DetailEditView(scrum: $editingScrum)
                    .navigationTitle(scrum.title)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Cancel") { isPresentingEditView = false }
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") {
                                isPresentingEditView = false
                                scrum = editingScrum
                            }
                        }
                    }
            }
        }
    }
}

struct ContentView: View {
    @State private var scrums = DailyScrum.sampleData
    @State private var isPresentingNewScrumView = false
    @State private var newScrum = DailyScrum.emptyScrum

    var body: some View {
        NavigationStack {
            List($scrums) { $scrum in
                NavigationLink(destination: DetailView(scrum: $scrum)) {
                    CardView(scrum: scrum)
                }
                .listRowBackground(scrum.theme.mainColor)
            }
            .navigationTitle("Daily Scrums")
            .toolbar {
                Button {
                    isPresentingNewScrumView = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("New Scrum")
            }
            .sheet(isPresented: $isPresentingNewScrumView) {
                NavigationStack {
                    DetailEditView(scrum: $newScrum)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button("Dismiss") { isPresentingNewScrumView = false }
                            }
                            ToolbarItem(placement: .confirmationAction) {
                                Button("Add") {
                                    scrums.append(newScrum)
                                    newScrum = .emptyScrum
                                    isPresentingNewScrumView = false
                                }
                            }
                        }
                }
            }
        }
    }
}
