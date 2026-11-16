import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            Text("Plain views in a toolbar")
                .padding()
                .toolbar {
                    Button("Share") { }
                    Label("Star", systemImage: "star")
                }
        }
    }
}
