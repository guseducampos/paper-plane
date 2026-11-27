import SwiftUI

struct Row<Label: View>: View {
    let label: Label

    var body: some View {
        HStack {
            label
            Label("Star", systemImage: "star")
        }
    }
}

struct ContentView: View {
    var body: some View {
        Row(label: Text("a"))
    }
}
