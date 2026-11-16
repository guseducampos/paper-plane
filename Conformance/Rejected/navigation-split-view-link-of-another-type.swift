import SwiftUI

struct ContentView: View {
    @State private var selected: Int?
    var body: some View {
        NavigationSplitView {
            List(selection: $selected) {
                NavigationLink("Open", value: "one")
            }
        } detail: {
            Text("Detail")
        }
    }
}
