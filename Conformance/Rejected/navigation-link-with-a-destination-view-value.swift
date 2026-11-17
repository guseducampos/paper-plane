import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            NavigationLink("Settings", destination: Text("Settings page"))
        }
    }
}
