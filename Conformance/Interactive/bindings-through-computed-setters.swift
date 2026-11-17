import SwiftUI

struct Meeting {
    var minutes = 15
    var title = "standup"

    var isLong: Bool {
        get { minutes > 30 }
        set {
            print("isLong set", newValue)
            minutes = newValue ? 60 : 15
        }
    }

    var loudTitle: String {
        get { title.uppercased() }
        set { title = newValue.lowercased() }
    }
}

struct MeetingEditor: View {
    @Binding var meeting: Meeting

    var body: some View {
        VStack {
            Toggle("Long (binding)", isOn: $meeting.isLong)
            Text("\(meeting.minutes) minutes")
        }
    }
}

struct ContentView: View {
    @State private var meeting = Meeting()

    var body: some View {
        VStack {
            Toggle("Long", isOn: $meeting.isLong)
            Text("\(meeting.title) \(meeting.minutes)")
            MeetingEditor(meeting: $meeting)
            Button("Shorten") {
                meeting.isLong = false
                meeting.loudTitle = "RETRO"
                print(meeting.minutes, meeting.title)
            }
        }
    }
}
