import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            Text("Body")
                .navigationTitle(Text("Padded").padding())
        }
    }
}
