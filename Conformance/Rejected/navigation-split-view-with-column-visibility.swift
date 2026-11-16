import SwiftUI

struct ContentView: View {
    @State private var visibility = NavigationSplitViewVisibility.all
    var body: some View {
        NavigationSplitView(columnVisibility: $visibility) {
            Text("Sidebar")
        } detail: {
            Text("Detail")
        }
    }
}
