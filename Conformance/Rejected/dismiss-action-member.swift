import SwiftUI

struct Detail: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Button("Close") { dismiss.action() }
    }
}

struct ContentView: View {
    var body: some View {
        NavigationStack {
            NavigationLink("Open") { Detail() }
        }
    }
}
