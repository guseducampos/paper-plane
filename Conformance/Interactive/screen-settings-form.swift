import SwiftUI

enum Plan {
    case free
    case pro
    case team
}

struct SettingRow: View {
    let title: String
    let detail: String
    @State private var isOn = false
    @State private var note = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Toggle(title, isOn: $isOn)
                .font(.headline)
            Text(detail)
                .font(.caption)
                .foregroundStyle(.gray)
            if isOn {
                TextField("Note for \(title)", text: $note)
                if !note.isEmpty {
                    Text("Saved: \(note)")
                        .foregroundStyle(.green)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

struct SettingsSection: View {
    let name: String
    let first: Int
    let count: Int

    var body: some View {
        VStack(alignment: .leading) {
            Text(name)
                .font(.title2)
                .bold()
            ForEach(first..<(first + count), id: \.self) { number in
                SettingRow(title: "Option \(number)", detail: "Controls feature number \(number) of \(name)")
                Divider()
            }
        }
        .padding(8)
        .border(.gray)
    }
}

struct ContentView: View {
    @State private var plan = Plan.free
    @State private var displayName = ""
    @State private var email: String? = nil
    @State private var notifications = true

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Settings")
                    .font(.largeTitle)
                    .bold()
                TextField("Display name", text: $displayName)
                if displayName.isEmpty {
                    Text("Add a name so people recognize you")
                        .foregroundStyle(.orange)
                } else {
                    Text("Hello, \(displayName)")
                }
                Button("Next plan") {
                    switch plan {
                    case .free: plan = .pro
                    case .pro: plan = .team
                    case .team: plan = .free
                    }
                }
                switch plan {
                case .free:
                    Text("Free plan: 3 projects")
                case .pro:
                    HStack {
                        Image(systemName: "star.fill")
                            .foregroundStyle(.yellow)
                        Text("Pro plan: unlimited projects")
                    }
                case .team:
                    VStack(alignment: .leading) {
                        Text("Team plan")
                            .bold()
                        Text("Shared projects and roles")
                    }
                }
                Toggle("Notifications", isOn: $notifications)
                if let email {
                    Text("Email: \(email)")
                } else {
                    Button("Add email") { email = "ada@example.com" }
                }
                SettingsSection(name: "General", first: 0, count: 12)
                SettingsSection(name: "Privacy", first: 12, count: 12)
                SettingsSection(name: "Advanced", first: 24, count: 16)
            }
            .padding()
        }
        .frame(width: 480, height: 900)
    }
}
