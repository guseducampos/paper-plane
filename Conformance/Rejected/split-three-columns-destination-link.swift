import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationSplitView {
            List {
                NavigationLink("Inbox") {
                    Text("Inbox messages")
                }
            }
        } content: {
            Text("Pick a folder")
        } detail: {
            Text("Pick a message")
        }
    }
}
