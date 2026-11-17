import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            Text("Root")
                .navigationDestination(for: Int.self) { Text("\($0) \($1)") }
        }
    }
}
