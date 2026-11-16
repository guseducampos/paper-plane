import SwiftUI

struct ContentView: View {
    @State private var selected: Int?
    let title = Text("First")
    var body: some View {
        NavigationSplitView {
            List(selection: $selected) {
                NavigationLink(title, value: 1)
            }
        } detail: {
            Text("Detail \(selected ?? 0)")
        }
    }
}
