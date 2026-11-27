import SwiftUI

struct ContentView: View {
    @State private var showing = false

    var body: some View {
        NavigationStack {
            List {
                NavigationLink(value: 1) {
                    Text("Row")
                        .navigationDestination(isPresented: $showing) {
                            Text("Detail")
                        }
                }
            }
        }
    }
}
