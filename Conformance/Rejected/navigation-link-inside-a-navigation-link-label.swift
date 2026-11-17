import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            NavigationLink {
                Text("Detail")
            } label: {
                NavigationLink("Inner") { Text("Other") }
            }
        }
    }
}
