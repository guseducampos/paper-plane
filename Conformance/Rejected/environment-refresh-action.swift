import SwiftUI

struct Row: View {
    @Environment(\.refresh) private var refresh

    var body: some View {
        Button("Refresh") {
            Task { await refresh?() }
        }
    }
}

struct ContentView: View {
    var body: some View {
        List {
            Row()
        }
        .refreshable {
            print("refreshed")
        }
    }
}
