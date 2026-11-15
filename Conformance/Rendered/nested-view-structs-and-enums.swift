import SwiftUI

struct ContentView: View {
    struct Row: View {
        let title: String
        let mode: Mode

        var body: some View {
            HStack {
                Text(title)
                Spacer()
                Text(mode.rawValue)
            }
        }
    }

    enum Mode: String, CaseIterable, Identifiable {
        case compact, regular
        var id: Self { self }
    }

    struct Entry: Identifiable {
        let id = UUID()
        let title: String
    }

    let entries = [Entry(title: "Inbox"), Entry(title: "Archive")]
    @State private var mode: Mode = .regular

    var body: some View {
        VStack(alignment: .leading) {
            ForEach(entries) { entry in
                Row(title: entry.title, mode: mode)
            }
            ForEach(Mode.allCases) { option in
                HStack {
                    Label(option.rawValue, systemImage: "circle")
                    if option == mode {
                        Image(systemName: "checkmark")
                    }
                }
            }
        }
        .padding()
        .frame(width: 260)
    }
}
