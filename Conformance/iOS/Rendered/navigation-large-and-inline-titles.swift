import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            List {
                Section("Today") {
                    Text("Walk")
                    Text("Read")
                }
            }
            .navigationTitle("Habits")
            .navigationSubtitle("Two left")
        }
    }
}
