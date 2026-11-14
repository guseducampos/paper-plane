import Charts
import SwiftUI

struct Session: Identifiable {
    let id: Int
    let day: String
    let minutes: Int
    let isRun: Bool
}

struct ContentView: View {
    @State private var showRuns = true
    let sessions = [
        Session(id: 1, day: "Mon", minutes: 30, isRun: true),
        Session(id: 2, day: "Tue", minutes: 45, isRun: false),
        Session(id: 3, day: "Wed", minutes: 20, isRun: true),
        Session(id: 4, day: "Thu", minutes: 60, isRun: false),
    ]

    var shown: [Session] {
        showRuns ? sessions : sessions.filter { !$0.isRun }
    }

    var body: some View {
        VStack(alignment: .leading) {
            Toggle("Include runs", isOn: $showRuns)
            Text("\(shown.map { $0.minutes }.reduce(0, +)) minutes")
                .font(.title2.bold())
            Chart {
                ForEach(shown) { session in
                    BarMark(x: .value("Day", session.day), y: .value("Minutes", session.minutes))
                        .foregroundStyle(session.isRun ? Color.green : Color.blue)
                }
            }
            .frame(height: 120)
        }
        .padding()
        .frame(width: 280)
    }
}
