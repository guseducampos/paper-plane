import SwiftUI

struct ContentView: View {
    @State private var isShowing = false

    var body: some View {
        NavigationStack {
            NavigationLink("Open", destination: Text("Detail"), isActive: $isShowing)
        }
    }
}
