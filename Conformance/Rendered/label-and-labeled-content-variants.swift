import SwiftUI

struct ContentView: View {
    let title = "Inbox"
    let n = 7

    var body: some View {
        VStack(alignment: .leading) {
            LabeledContent(title, value: title)
            Label("Asset", image: "missing")
            Label(title, image: "missing")
            Text("\(n, specifier: "%-+ 0#5d")|")
        }
    }
}
