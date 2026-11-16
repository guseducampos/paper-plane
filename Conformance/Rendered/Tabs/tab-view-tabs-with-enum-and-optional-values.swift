import SwiftUI

enum Section: String, CaseIterable {
    case inbox, sent, drafts
}

struct ContentView: View {
    @State private var section = Section.sent
    @State private var maybe: Section? = nil

    var body: some View {
        VStack {
            TabView(selection: $section) {
                Tab("Inbox", systemImage: "tray", value: Section.inbox) {
                    Text("Inbox list")
                }
                Tab("Sent", systemImage: "paperplane", value: Section.sent) {
                    Text("Sent list")
                }
                .badge(2)
                Tab("Drafts", systemImage: "doc", value: .drafts) {
                    Text("Drafts list")
                }
            }
            .frame(width: 360, height: 160)
            TabView(selection: $maybe) {
                Tab("Inbox", systemImage: "tray", value: Section.inbox) {
                    Text("Inbox again")
                }
                Tab("Drafts", systemImage: "doc", value: Section.drafts) {
                    Text("Drafts again")
                }
            }
            .frame(width: 360, height: 160)
        }
    }
}
