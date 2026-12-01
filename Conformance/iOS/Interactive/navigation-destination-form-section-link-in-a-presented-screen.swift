import SwiftUI

struct ContentView: View {
    @State private var showing = false

    var body: some View {
        NavigationStack {
            Button("Show form") { showing = true }
                .navigationDestination(isPresented: $showing) {
                    Form {
                        Section("Group") {
                            Text("Above")
                            NavigationLink("Row") { Text("Row screen") }
                        }
                    }
                }
        }
        .frame(width: 320, height: 400)
    }
}
