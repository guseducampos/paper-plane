import SwiftUI

struct ContentView: View {
    @State private var showing = false

    var body: some View {
        NavigationStack {
            Button("Show screen") { showing = true }
                .navigationDestination(isPresented: $showing) {
                    Text("Screen")
                        .toolbar {
                            ToolbarItem {
                                NavigationLink("Row") { Text("Row screen") }
                            }
                        }
                }
        }
        .frame(width: 320, height: 400)
    }
}
