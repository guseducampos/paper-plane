import SwiftUI

struct ContentView: View {
    @State private var done = true
    let count = 3
    let key: LocalizedStringKey = "**key**"

    var body: some View {
        VStack {
            Text(done ? "**Done**" : "Open")
            Text(!done ? "**Done**" : "_Open_")
            Text(done ? (count > 2 ? "**many**" : "few") : "none")
            Text(done ? "**\(count) left**" : "none")
            Text(!done ? "x" : count > 5 ? "*big*" : "**small**")
            Text(("**paren**"))
            Text(done ? key : "b")
            Text(done ? "_a_" : key)
            Button(done ? "**Pause**" : "Start") { }
            Label(done ? "**On**" : "Off", systemImage: "power")
            Toggle(done ? "**A**" : "B", isOn: $done)
        }
    }
}
