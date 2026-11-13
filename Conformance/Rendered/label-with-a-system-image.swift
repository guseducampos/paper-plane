import SwiftUI

struct ContentView: View {
    let count = 3
    let title = "Inbox"

    var body: some View {
        VStack(alignment: .leading) {
            Label("Favorites", systemImage: "star")
            Label("\(count) items", systemImage: "tray")
            Label(title, systemImage: "envelope")
            Label("Done", systemImage: "checkmark.circle")
                .font(.title2)
            LabeledContent("Owner", value: title)
            LabeledContent("Seats", value: "\(count)")
        }
    }
}
