import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationSplitView {
            VStack {
                NavigationLink("Settings") {
                    Text("Settings page")
                }
            }
        } detail: {
            Text("Pick one")
        }
    }
}
