import Charts
import SwiftUI

enum Kind: String, CaseIterable {
    case run = "Run"
    case bike = "Bike"
    case swim = "Swim"
}

struct Session: Identifiable {
    let id: Int
    let day: String
    let minutes: Int
    let kind: Kind
}

struct StatTile: View {
    let label: String
    let value: String
    let icon: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: icon)
                .foregroundStyle(tint)
            Text(value)
                .font(.title2.bold())
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 12)
                .fill(tint.opacity(0.12))
        }
    }
}

struct ContentView: View {
    @State private var showRuns = true
    let sessions = [
        Session(id: 1, day: "Mon", minutes: 30, kind: .run),
        Session(id: 2, day: "Tue", minutes: 45, kind: .bike),
        Session(id: 3, day: "Wed", minutes: 20, kind: .swim),
        Session(id: 4, day: "Thu", minutes: 60, kind: .bike),
        Session(id: 5, day: "Fri", minutes: 35, kind: .run),
        Session(id: 6, day: "Sat", minutes: 50, kind: .run),
    ]

    var shown: [Session] {
        showRuns ? sessions : sessions.filter { $0.kind != .run }
    }

    var totalMinutes: Int {
        var total = 0
        for session in shown {
            total += session.minutes
        }
        return total
    }

    var longest: Int {
        shown.map { $0.minutes }.max() ?? 0
    }

    var average: Int {
        shown.isEmpty ? 0 : totalMinutes / shown.count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("This Week").font(.title.bold())
                Spacer()
                Toggle("Runs", isOn: $showRuns)
                    .toggleStyle(.switch)
            }
            Grid(horizontalSpacing: 12, verticalSpacing: 12) {
                GridRow {
                    StatTile(label: "Minutes", value: "\(totalMinutes)", icon: "timer", tint: .blue)
                    StatTile(label: "Sessions", value: "\(shown.count)", icon: "figure.run", tint: .green)
                }
                GridRow {
                    StatTile(label: "Longest", value: "\(longest) min", icon: "trophy", tint: .orange)
                    StatTile(label: "Average", value: "\(average) min", icon: "chart.bar", tint: .purple)
                }
            }
            Chart {
                ForEach(shown) { session in
                    BarMark(x: .value("Day", session.day), y: .value("Minutes", session.minutes))
                        .foregroundStyle(by: .value("Kind", session.kind.rawValue))
                }
                RuleMark(y: .value("Average", average))
                    .foregroundStyle(.gray)
            }
            .frame(height: 160)
        }
        .padding()
        .frame(width: 380)
    }
}
