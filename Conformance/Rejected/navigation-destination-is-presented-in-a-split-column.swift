import SwiftUI

struct ContentView: View {
    @State private var isShowing = false

    var body: some View {
        NavigationSplitView {
            Text("Sidebar")
        } detail: {
            Button("Show") { isShowing = true }
                .navigationDestination(isPresented: $isShowing) {
                    Text("Detail")
                }
        }
    }
}
