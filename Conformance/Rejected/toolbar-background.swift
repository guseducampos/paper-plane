import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            Text("Body")
                .toolbarBackground(.red, for: .windowToolbar)
        }
    }
}
