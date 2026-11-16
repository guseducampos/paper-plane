import SwiftUI

struct ContentView: View {

    var body: some View {
        NavigationSplitView {
            List {
                NavigationLink("Open") { Text("Detail") }
            }
        } detail: {
            Text("Detail")
        }
    }
}
