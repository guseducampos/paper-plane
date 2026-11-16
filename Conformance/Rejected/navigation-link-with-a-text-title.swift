import SwiftUI

struct Detail: View {
    var body: some View { Text("Detail") }
}

struct ContentView: View {
    var body: some View {
        NavigationStack {
            NavigationLink(Text("Hi")) {
                Detail()
            }
        }
    }
}
