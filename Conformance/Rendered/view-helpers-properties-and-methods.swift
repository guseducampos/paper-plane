import SwiftUI

struct ContentView: View {
    let title = "Inbox"
    let unread = 3

    var header: some View {
        Text(title).font(.title)
    }

    @ViewBuilder
    var badge: some View {
        if unread > 0 {
            Text("\(unread) new").foregroundStyle(.red)
        } else {
            Text("All read")
        }
    }

    func row(_ name: String, done: Bool) -> some View {
        HStack {
            Text(name)
            if done {
                Text("done").foregroundStyle(.secondary)
            } else {
                Text("open").foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    func section(_ show: Bool) -> some View {
        if show {
            self.row("Shown", done: true)
        }
    }

    var footer: some View {
        return Text("Footer").font(.caption)
    }

    var body: some View {
        VStack(alignment: .leading) {
            header
            self.badge
            row("One", done: true)
            row("Two", done: false)
            section(true)
            section(false)
            footer
            header
        }
        .padding()
    }
}
