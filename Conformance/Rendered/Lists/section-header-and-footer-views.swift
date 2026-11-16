import SwiftUI

struct ContentView: View {
    var body: some View {
        List {
            Section(header: Text("Header view").bold(), footer: Text("Footer view")) {
                Text("Row one")
                Text("Row two")
            }
            Section(header: Label("Labeled", systemImage: "star")) {
                Text("Row three")
            }
            Section(footer: Text("Only a footer")) {
                Text("Row four")
            }
        }
        .frame(width: 320, height: 360)
    }
}
