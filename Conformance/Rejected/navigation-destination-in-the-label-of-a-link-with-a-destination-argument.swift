import SwiftUI

struct ContentView: View {
    @State private var showing = false

    var body: some View {
        NavigationStack {
            List {
                NavigationLink(destination: Text("Next")) {
                    Text("Row")
                        .navigationDestination(isPresented: $showing) { Text("Detail") }
                }
            }
        }
    }
}
